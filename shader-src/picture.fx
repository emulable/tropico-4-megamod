// Tropico 4 Megamod: ambient occlusion and sharpening.
// Written for this mod; nothing in it is taken from the game's own shaders. The engine fills in the values below by
// their names, as it does for its own effects.
//   shade, spread_x, spread_y   soft shade where little of the sky reaches. After "Scalable Ambient Obscurance"
//                               (McGuire, Mara, Luebke 2012): points on a spiral around each dot, weighed by how far
//                               they rise above the surface there, then blurred without crossing the edges of things.
//   sharpen1, 2, 3              contrast-adaptive sharpening, after the idea of AMD's FidelityFX CAS (MIT licence):
//                               strong on faint detail, weak where the contrast is high already, so no bright rims.

float4 data;					// x, y: size of the picture that is drawn, in dots
float4 TexParams0;				// x, y: size of one dot of tex0
float4 DepthLinearization;		// x, y: from the stored depth to the distance
float4 PostProcSSAOParams;		// y: hr.SSAORadius / 1000, in meters; z: the strength in the lighting set / 100
float3 EyeAt;
float3 EyePosWorld;
matrix ViewProjectionInverse;

texture tex0;
sampler points = sampler_state { Texture = <tex0>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
sampler smooth = sampler_state { Texture = <tex0>; MinFilter = Linear; MagFilter = Linear; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };

struct corner { float2 pos : POSITION0; float2 tc : TEXCOORD0; };
struct flat { float4 pos : POSITION; float2 tc : TEXCOORD0; };
struct deep { float4 pos : POSITION; float2 tc : TEXCOORD0; float3 ray : TEXCOORD1; float3 across : TEXCOORD2; float3 down : TEXCOORD3; };

flat Flat_vs(corner i)
{
	flat o;
	o.pos = float4(i.pos, 1, 1);
	o.tc = i.tc;
	return o;
}

// the way from the eye through a place on the screen, long enough to be one meter deep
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
	o.across = Ray(i.pos + float2(2, 0)) - o.ray;	// from the left edge of the picture to the right one
	o.down = Ray(i.pos - float2(0, 2)) - o.ray;
	return o;
}

#define FAR 600.0		// meters; the shade fades out toward it, and distances are kept up to it
#define SAMPLES 14
#define TURNS 5.0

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

// the middle of the dot at tc. The quarter: the shade is drawn at half size, so its dots lie exactly between four of the
// full picture, and rounding must not send one this way and the next one that way
float2 Middle(float2 tc) { return (floor(tc / TexParams0.xy + 0.25) + 0.5) * TexParams0.xy; }

// the place in the world, seen from the eye, of the dot whose middle is tc
float3 Place(deep i, float2 tc)
{
	return Distance(tc) * (i.ray + (tc.x - i.tc.x) * i.across + (tc.y - i.tc.y) * i.down);
}

float2 Pack(float k)		// 0..1 in two channels of eight bits
{
	float a = floor(k * 255);
	return float2(a / 255, k * 255 - a);
}
float Unpack(float2 c) { return c.x + c.y / 255; }

float4 Shade_ps(deep i, float2 dot_at : VPOS) : COLOR
{
	float2 at = Middle(i.tc), one = TexParams0.xy;
	float3 here = Place(i, at);
	float away = abs(dot(here, EyeAt));

	// the direction the surface faces, from the four dots around: of each pair the one that is nearer in depth, so
	// that the edge of a roof does not take its direction from the street below
	float3 r = Place(i, at + float2(one.x, 0)) - here, l = here - Place(i, at - float2(one.x, 0));
	float3 d = Place(i, at + float2(0, one.y)) - here, u = here - Place(i, at - float2(0, one.y));
	float3 h = dot(r, r) < dot(l, l) ? r : l, v = dot(d, d) < dot(u, u) ? d : u;
	float3 n = normalize(cross(h, v));
	n *= dot(n, here) > 0 ? -1 : 1;

	// the radius, wider from far away (or zoomed out there would be nothing to see), at most a tenth of the screen
	float2 meter = 1 / (away * float2(length(i.across), length(i.down)));
	float radius = min(max(PostProcSSAOParams.y, 0.05) * (1 + away / 150), 0.1 / meter.x);
	float2 reach = radius * meter;

	float turn = 6.2831853 * frac(52.9829189 * frac(dot(dot_at, float2(0.06711056, 0.00583715))));
	float sum = 0;
	for (int k = 0; k < SAMPLES; k++) {
		float a = (k + 0.5) / SAMPLES;
		float s, c;
		sincos(a * TURNS * 6.2831853 + turn, s, c);
		float3 w = (Place(i, Middle(at + float2(c, s) * a * reach)) - here) / radius;
		float ww = dot(w, w);
		float f = saturate(1 - ww);
		sum += f * f * max(dot(w, n) - 0.02 - 0.0006 * away / radius, 0) / (ww + 0.02);
	}
	// never quite black, and no hard end: twice the strength is not twice the shade, so the steps of the option stay apart
	float shade = 0.82 * (1 - exp(-sum * (3.6 / SAMPLES) * pow(max(PostProcSSAOParams.z, 0), 0.75)));
	shade = shade * saturate((FAR - away) / (FAR * 0.5));
	return float4(shade, Pack(saturate(away / FAR) * 0.999), 1);
}

float4 Spread(float2 tc, float2 way, uniform bool last)
{
	static const float weight[4] = { 0.20, 0.17, 0.12, 0.07 };
	float4 mid = tex2D(points, tc);
	float at = Unpack(mid.yz);
	float edge = 1 / (0.0004 + at * 0.02);		// how far apart in depth two dots may lie: a quarter of a meter and 2%
	float sum = mid.x * weight[0], all = weight[0];
	for (int k = 1; k < 4; k++) {
		for (int side = -1; side <= 1; side += 2) {
			float4 s = tex2D(points, tc + way * (k * side));
			float w = weight[k] * saturate(1.5 - abs(Unpack(s.yz) - at) * edge);
			sum += s.x * w;
			all += w;
		}
	}
	float shade = sum / all;
	return last ? float4(shade, shade, 0, 1) : float4(shade, mid.yz, 1);
}
float4 SpreadX_ps(flat i) : COLOR { return Spread(i.tc, float2(TexParams0.x, 0), false); }
float4 SpreadY_ps(flat i) : COLOR { return Spread(i.tc, float2(0, TexParams0.y), true); }

// THE MOON FADES TOWARD THE GROUND. The last step of the shade, done once more with the depth and a picture of the
// island's heights: the third number says how much of the moon and sky a dot loses, the most at the ground and none
// from 2 m above it. The game's own shading program, changed by one line, takes it off the moon and the sky only, so
// lamps keep their light. The fourth number is a floor: how bright the ground stays at least, as a part of what it would
// be without the fade. (Where the third number is 0, as every other effect leaves it, the fourth is not looked at.)
// hr.SSAODepthScale is how much of the night is on, 0 to 1000, plus 10000 times the floor in percent (t4gfx.lua, G.fade).
texture tex1;					// depth
texture tex2;					// red and green: the ground's height in centimeters; the first dot: the island's width in meters
sampler deeper = sampler_state { Texture = <tex1>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
sampler land = sampler_state { Texture = <tex2>; MinFilter = Point; MagFilter = Point; MipFilter = None;
	AddressU = Clamp; AddressV = Clamp; SRGBTexture = 0; };
#define LAND 1024.0
#define FADE 2.0		// meters
float Two(float2 cell) { return dot(floor(tex2Dlod(land, float4((cell + 0.5) / LAND, 0, 0)).rg * 255 + 0.5), float2(256, 1)); }
float4 Ground_ps(deep i) : COLOR
{
	float4 made = Spread(i.tc, float2(0, TexParams0.y), true);
	float4 s = tex2Dlod(deeper, float4(i.tc, 0, 0));
	#ifdef DEPTH_RAWZ
		float raw = dot(s.wxy, float3(0.99609381, 0.0038909914, 0.000015199185));
	#else
		float raw = s.x;
	#endif
	float3 world = EyePosWorld + i.ray / (raw * DepthLinearization.x + DepthLinearization.y);
	float2 p = world.xy / Two(float2(0, 0)) * LAND - 0.5;
	float2 a = floor(p), f = p - a;
	float ground = lerp(lerp(Two(a), Two(a + float2(1, 0)), f.x), lerp(Two(a + float2(0, 1)), Two(a + float2(1, 1)), f.x), f.y) / 100;
	float least = floor(PostProcSSAOParams.x / 10);
	made.z = (PostProcSSAOParams.x - 10 * least) * (1 - saturate((world.z - ground) / FADE));	// (no saturate on a constant: the game's compiler fails on it)
	made.w = least / 100;
	return made;
}

float4 Sharpen_ps(flat i, uniform float most, uniform float wide) : COLOR
{
	// how far away the neighbors are. From 4K on a dot of a texture covers several dots of the screen, so the stronger
	// steps look farther; and above 3840 dots across everything is a little farther still, or a picture that is drawn
	// larger than the screen and shrunk to fit would lose the effect again
	float2 one = TexParams0.xy * wide * max(1, data.x / 3840);
	float4 mid = tex2D(smooth, i.tc);
	float3 e = mid.xyz;
	float3 b = tex2D(smooth, i.tc + one * float2(0, -1)).xyz, h = tex2D(smooth, i.tc + one * float2(0, 1)).xyz;
	float3 d = tex2D(smooth, i.tc + one * float2(-1, 0)).xyz, f = tex2D(smooth, i.tc + one * float2(1, 0)).xyz;
	float3 a = tex2D(smooth, i.tc + one * float2(-1, -1)).xyz, c = tex2D(smooth, i.tc + one * float2(1, -1)).xyz;
	float3 g = tex2D(smooth, i.tc + one * float2(-1, 1)).xyz, j = tex2D(smooth, i.tc + one * float2(1, 1)).xyz;
	float3 low = min(e, min(min(b, h), min(d, f))), high = max(e, max(max(b, h), max(d, f)));
	low += min(low, min(min(a, c), min(g, j)));
	high += max(high, max(max(a, c), max(g, j)));
	float3 w = -most * sqrt(saturate(min(low, 2 - high) / max(high, 0.004)));
	return float4(saturate((e + (b + h + d + f) * w) / (1 + 4 * w)), mid.w);
}

#define PLAIN StencilEnable = False; ZEnable = False; ZWriteEnable = False; CullMode = None; FillMode = Solid; \
	AlphaTestEnable = False; AlphaBlendEnable = False; FogEnable = False;

technique t0 {
	pass shade { PLAIN VertexShader = compile vs_3_0 Deep_vs(); PixelShader = compile ps_3_0 Shade_ps(); }
	pass spread_x { PLAIN VertexShader = compile vs_3_0 Flat_vs(); PixelShader = compile ps_3_0 SpreadX_ps(); }
	pass spread_y { PLAIN VertexShader = compile vs_3_0 Flat_vs(); PixelShader = compile ps_3_0 SpreadY_ps(); }
	pass spread_ground { PLAIN ColorWriteEnable = 15; VertexShader = compile vs_3_0 Deep_vs(); PixelShader = compile ps_3_0 Ground_ps(); }
	pass sharpen1 { PLAIN ColorWriteEnable = 7; VertexShader = compile vs_3_0 Flat_vs(); PixelShader = compile ps_3_0 Sharpen_ps(0.15, 1.0); }
	pass sharpen2 { PLAIN ColorWriteEnable = 7; VertexShader = compile vs_3_0 Flat_vs(); PixelShader = compile ps_3_0 Sharpen_ps(0.175, 1.4); }
	pass sharpen3 { PLAIN ColorWriteEnable = 7; VertexShader = compile vs_3_0 Flat_vs(); PixelShader = compile ps_3_0 Sharpen_ps(0.2, 1.9); }
}
