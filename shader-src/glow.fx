// Tropico 4 Megamod: the light of the buildings at night, from a map of the island.
// Written for this mod; nothing in it is taken from the game's own shaders. The script paints the map (see "The light
// map" in t4gfx.lua). One dot of it is one cell of ground:
//   blue   height of the ground at the building, in steps of half a meter over the map's zero
//   green  how high the building is, in half meters
//   red    light on the ground
//   alpha  light for the building's own walls; 0 away from buildings
// The four dots in the first corner hold no light but the map's own numbers (see Numbers).
// PostProcSSAOParams.x is hr.SSAODepthScale, which the engine hands over and no effect of ours or the game's uses while
// our own shade is on: here it says how much of the night's light is on and how much stronger the lamps are on a darker
// night.

float4 TexParams0;				// x, y: size of one dot of tex0
float4 DepthLinearization;		// x, y: from the stored depth to the distance
float4 PostProcSSAOParams;
float3 EyeAt;
float3 EyePosWorld;				// meters
matrix ViewProjectionInverse;

#define GAIN 6.7				// times what the night left of the surface, under full light
#define FLOOR 0.003				// and this much on top, so that black things are not holes
#define SODIUM 0.25				// how much of its own color a surface loses under these lamps
#define WALL_FILL 0.0012			// a lit wall counts as this much brighter, or dark stone stays black (more is a milky veil)
#define LAMP_AT 2.6				// meters: the lamps hang over the heads of people
#define HAZE 2600.0				// meters after which the air has taken two thirds of the light
#define SKY 6000.0
#define SOFT 2.6				// meters: how far the light on the ground is smeared
#define BEND 3.6				// meters: how far its outline strays from the building's

texture tex0;	// the scene
texture tex1;	// depth
texture tex2;	// the map
sampler picture = sampler_state { Texture = <tex0>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
sampler points = sampler_state { Texture = <tex1>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
sampler cells = sampler_state { Texture = <tex2>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
sampler light = sampler_state { Texture = <tex2>; MinFilter = Linear; MagFilter = Linear; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };

struct corner { float2 pos : POSITION0; float2 tc : TEXCOORD0; };
struct deep { float4 pos : POSITION; float2 tc : TEXCOORD0; float3 ray : TEXCOORD1; float3 across : TEXCOORD2; float3 down : TEXCOORD3; };

float3 Ray(float2 pos)
{
	float4 p = mul(float4(pos, 0, 1), ViewProjectionInverse);
	float3 v = p.xyz / p.w - EyePosWorld;
	return v / dot(v, EyeAt);
}
deep Deep_vs(corner i)
{
	deep o;
	o.pos = float4(i.pos, 0, 1);
	o.tc = i.tc;
	o.ray = Ray(i.pos);
	o.across = Ray(i.pos + float2(2, 0)) - o.ray;
	o.down = Ray(i.pos - float2(0, 2)) - o.ray;
	return o;
}
float Distance(float2 tc)
{
	float4 s = tex2Dlod(points, float4(tc, 0, 0));
	#ifdef DEPTH_RAWZ
		float raw = dot(s.wxy, float3(0.99609381, 0.0038909914, 0.000015199185));
	#else
		float raw = s.x;
	#endif
	return 1 / (raw * DepthLinearization.x + DepthLinearization.y);
}
float3 Place(deep i, float2 tc)
{
	return Distance(tc) * (i.ray + (tc.x - i.tc.x) * i.across + (tc.y - i.tc.y) * i.down);
}
// a number written into one dot: r + 256 g + 65536 b
float Number(float n, float side) { return dot(floor(tex2Dlod(cells, float4((n + 0.5) / side, 0.5 / side, 0, 0)).rgb * 255 + 0.5), float3(1, 256, 65536)); }

// A number between 0 and 1 for each place, changing gently from one to the next
float Hash(float2 p) { p = frac(p * 0.3183099 + float2(0.1, 0.17)); p *= 17; return frac(p.x * p.y * (p.x + p.y)); }
float Drift(float2 p)
{
	float2 i = floor(p), f = frac(p);
	f = f * f * (3 - 2 * f);
	return lerp(lerp(Hash(i), Hash(i + float2(1, 0)), f.x), lerp(Hash(i + float2(0, 1)), Hash(i + float2(1, 1)), f.x), f.y);
}

// The light on the ground. The map has it as the distance from each building's walls, so taken as it is it draws every
// building's outline once more, in squares of the map's cells. So it is taken from a ring around the place, the ring
// itself is put a little aside, differently everywhere, and the light comes out stronger in some spots than in others.
// The ground's height is the mean of the buildings found, never that of one cell.
float Ground(float3 world, float2 from, float span, float zero, float side)
{
	static const float2 ring[9] = { float2(0, 0), float2(1, 0), float2(0.71, 0.71), float2(0, 1), float2(-0.71, 0.71),
		float2(-1, 0), float2(-0.71, -0.71), float2(0, -1), float2(0.71, -0.71) };
	float2 middle = world.xy + (float2(Drift(world.xy / 6.5), Drift(world.xy / 6.5 + 31.7)) - 0.5) * BEND;
	float sum = 0, weight = 0, height = 0, owners = 0;
	for (int k = 0; k < 9; k++) {
		float2 at = (middle + ring[k] * SOFT - from) / span;
		float w = k == 0 ? 2 : 1;
		if (at.y * side < 2) w = 0;		// (the map's own numbers)
		float4 there = tex2Dlod(cells, float4(at, 0, 0));
		float own = there.g > 0 ? w : 0;
		height += there.b * own;
		owners += own;
		sum += tex2Dlod(light, float4(at, 0, 0)).r * w;
		weight += w;
	}
	if (owners <= 0 || weight <= 0) return 0;
	float above = world.z - (height / owners * 127.5 + zero);
	return sum / weight * 1.25 * saturate(1.5 - abs(above) * 0.4) * (0.45 + 1.1 * Drift(world.xy / 8.5 + 7.3));
}

float4 Glow_ps(deep i, float2 dot_at : VPOS, uniform float side) : COLOR
{
	float4 scene = tex2Dlod(picture, float4(i.tc, 0, 0));
	float code = PostProcSSAOParams.x;				// 10 for each quarter more light, plus how much is on
	float quarters = floor(code / 10);
	float night = code - quarters * 10, boost = 1 + quarters / 4;
	if (night <= 0) return scene;
	float3 here = Place(i, i.tc);
	float away = dot(here, EyeAt);
	float3 world = EyePosWorld + here;
	// the map's corner and the size of a cell in decimeters, and its zero height in half meters
	float cell = Number(2, side) / 10;
	float2 from = float2(Number(0, side), Number(1, side)) / 10;
	float2 uv = (world.xy - from) / (cell * side);
	if (away > SKY || any(abs(uv - 0.5) > 0.499) || uv.y * side < 2)	// no lamps reach there
		return scene;
	float4 lay = tex2Dlod(cells, float4(uv, 0, 0));

	float2 one = TexParams0.xy;
	float3 r = Place(i, i.tc + float2(one.x, 0)) - here, l = here - Place(i, i.tc - float2(one.x, 0));
	float3 d = Place(i, i.tc + float2(0, one.y)) - here, u = here - Place(i, i.tc - float2(0, one.y));
	float3 h = dot(r, r) < dot(l, l) ? r : l, v = dot(d, d) < dot(u, u) ? d : u;
	float3 n = normalize(cross(h, v) + 1e-12);
	n *= dot(n, here) > 0 ? -1 : 1;

	float lying = smoothstep(0.55, 0.85, n.z);			// 1: ground or roof; 0: wall
	float zero = (Number(3, side) - 1000) / 2;
	float above = world.z - (lay.b * 127.5 + zero);
	float tall = max(lay.g * 127.5, 4);
	float walls = tex2Dlod(light, float4(uv, 0, 0)).a;		// (blended, so it does not end in a square)

	// the ground: a soft, uneven pool, gone a little above it
	float ground = 0;
	[branch] if (lying > 0) ground = Ground(world, from, cell * side, zero, side) * 0.28;

	// a wall: soft at the street, full from over the heads, then weaker all the way up. Lamps hang every few meters, and
	// near them the light lies in pools
	float2 along = normalize(float2(-n.y, n.x) + 1e-5);
	float at = dot(world.xy, along);
	float pool = 0.5 + 0.5 * cos(at * 6.2831853 / 7.0);
	float height = saturate(above / tall);
	// (the taller the building, the farther up its lamps reach)
	float up = lerp(0.35, 1, smoothstep(0.3, LAMP_AT, above)) * lerp(1 / (1 + max(above - LAMP_AT, 0) / max(4.5, tall * 0.6)), 1 - height, 0.15);
	up *= lerp(0.72 + 0.4 * pool, 1, saturate((above - LAMP_AT) / 9));
	float wall = walls * up * saturate(1.5 + above) * saturate(2 - above / tall * 1.4);

	// old bulbs: no two buildings quite the same color
	float which = frac(dot(floor(lay.bg * 255 + 0.5), float2(0.377, 0.619)));
	which = lerp(which, Drift(world.xy / 14), lying);		// (on the ground the colors run into each other)
	float3 bulb = lerp(float3(1.0, 0.87, 0.68), float3(1.0, 0.93, 0.80), which);	// white with a little yellow

	float shine = lerp(wall, ground, lying) * night * exp(-away / HAZE);
	float bright = dot(scene.rgb, float3(0.299, 0.587, 0.114));
	shine *= 1 - smoothstep(0.45, 0.95, bright);			// nothing is lit twice
	float grain = frac(52.9829189 * frac(dot(dot_at, float2(0.06711056, 0.00583715)))) - 0.5;	// against bands
	// (the light multiplies what the night left of a surface, so every color and every detail of it stays. Anything added
	// on top, or a curve that lifts the dark parts, lies over black windows and doors like milk)
	float3 body = max(lerp(scene.rgb, bright, SODIUM), 0) + (1 - lying) * WALL_FILL;
	float3 more = shine * bulb * (body * GAIN * boost + FLOOR) * (1 + grain * 0.12);
	more /= 1 + 0.9 * dot(more, float3(0.299, 0.587, 0.114));	// pale walls must not wash out
	float3 lit = scene.rgb + more;
	return float4(saturate(lit), scene.w);
}

#define PLAIN StencilEnable = False; ZEnable = False; ZWriteEnable = False; CullMode = None; FillMode = Solid; \
	AlphaTestEnable = False; AlphaBlendEnable = False; FogEnable = False; ColorWriteEnable = 7;
technique t0 {
	pass glow { PLAIN VertexShader = compile vs_3_0 Deep_vs(); PixelShader = compile ps_3_0 Glow_ps(1024); }
}
