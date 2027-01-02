-- T4GFX: two extra top levels, "Extreme" and "Maximum", for the Visibility Distance and Shadows options of
-- Tropico 4 (Options > Visuals); two detail presets, "Ultra" and "Max"; smaller steps for Scene Resolution; high detail
-- on the first start (the game starts every card made after 2010 on Low); ambient occlusion ("shade" and "own_shade"
-- below); sharpening ("sharpen"); and softer, rarer lightning (the last part of this file; its settings are the
-- "lightning_" lines below).
--
-- Every level of a video option is plain data in the game's scripts (hge/core/GameOptionsData.lua):
--   EngineOptionsData.<Option>            the levels the drop-down list shows
--   EngineOptionsData.<Option>Overrides   for each level, the engine variables (hr.*) it sets
-- and EngineOptions.ApplyRenderConfig copies the chosen levels' variables into the engine. So a new level is
-- one more entry in each of the two tables; nothing in the exe changes.
--
-- What changes with distance in this game (measured: buildings have a single model, they do not change):
--   * trees and crops turn into flat sprites ("billboards")       BillboardDistanceModifier, LODDistanceModifier
--   * small objects fade out                                       DistanceModifier
--   * the ground switches to one blurry pre-baked texture          BakedBlendStart / BakedBlendEnd
--   * the ground mesh gets coarser                                 MaxTerrainLOD, TerrainLODDistanceModifier
--   * grass fades out                                              GrassFadeRangeMin / GrassFadeRangeMax
-- The distance numbers are percentages of the game's own distances; Ultra, the game's top level, is 150.
--
-- The file runs once per Lua load (base scripts at start-up, then again when the DLC scripts replace them).

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4GFX")
if not G then
	G = { wrapper = false }
	rawset(_G, "g_T4GFX", G)
end
local function default(k, v) if G[k] == nil then G[k] = v end end
default("shade", 0)	-- ambient occlusion, in percent of the game's own full strength; 0 = off, as the game ships (Mod Options sets it)
default("own_shade", true)	-- draw ambient occlusion with the mod's own effect (shader-src/picture.fx); false = with the game's
default("light_map", false)	-- true: the painted light map lights every building in the city (shader-src/glow.fx). It brightens the dark picture many times over, so the whole view looks filtered, and it is off
default("ground_fade", true)	-- at night the moon and sky fade over the bottom 2 m toward the ground (G.fade, needs a changed HR/DeferredShading.fx)
default("ground_floor", 70)	-- how bright the ground stays then at least, in percent of what it is without the fade: never black
default("sharpen", 0)	-- sharpening of the finished picture: 0 = none, 1 to 3 = low to high (Mod Options sets it)
default("ui_bright", 100)	-- brightness and contrast of the menus and panels, in percent of the game's own (Mod Options sets them)
default("ui_contrast", 100)
default("lightning_flash", 30)	-- how bright a flash of lightning is, in percent of the game's own (which turns the picture white); 100 = the game's own, on and off at once; below that it fades in and out; 0 = no flash, only thunder
default("lightning_every", 40)	-- seconds between two bursts of lightning, on average, by the clock on the wall; false = the game's own pace (about 6 seconds at normal speed, a second and a half at the fastest)
default("lightning_soft_up", 80)	-- thousandths of a second until a soft flash is at its brightest
default("lightning_soft_down", 220)	-- and until it has faded away: about a fifth of a second that one can see
default("lightning_glow", false)	-- true: no flashes at all. The light swells once and fades again, like a lamp switched on and off (the four lines below)
default("lightning_glow_light", 25)	-- how far the light rises, in percent of the way to the game's white flash
default("lightning_glow_up", 150)	-- thousandths of a second until it is at its brightest
default("lightning_glow_down", 450)	-- and until it has faded away
default("lightning_glow_every", 14)	-- seconds between two of them in the same rain, on average; never less than five
default("thunder_silent", false)	-- true: lightning without thunder
default("lightning_bursts", 0)	-- bursts of lightning started here
default("lightning_errors", 0)	-- times the lightning routine failed (the game's own was used); after three the game's own stays, or no light at all if flashes are off or a glow was asked for

-- The player's language: T(text) is the text in the language the game is set to, or in English if there is none for it. The
-- words stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
local function T(text)
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	local words = type(lang) == "string" and WORDS[string.lower(lang)]
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(lang, shown, text) or shown
end

-- `hr` are the variables the Visibility Distance level sets itself. `terrain` and `grass` multiply two
-- distances that belong to other options, Terrain (where the ground turns into the baked texture) and Grass
-- (where grass fades out), so those options keep their say: Grass "Off" stays off.
--
-- The ground distance must stay modest. The detailed ground costs memory with the square of the distance, and
-- past some point the game collapses. Measured at 3840x2160 on a new sandbox island, set before the map loads:
--   x1 (the game's High, 400)   1.2 GB of memory, 120 frames a second
--   x3                          1.3 GB, 120 frames a second, sharp ground across the whole view at full zoom-out
--   x8                          2.1 GB, 1 frame a second
-- Everything else in the two levels was measured the same way and cost nothing there, so "Maximum" raises
-- trees, objects, grass and the ground mesh further and leaves the ground texture at x3.
local VIEW = {
	{ value = "Extreme", terrain = 3, grass = 3,
		hr = { DistanceModifier = 300, BillboardDistanceModifier = 450, LODDistanceModifier = 450,
			MaxTerrainLOD = 1, TerrainLODDistanceModifier = 400 } },
	{ value = "Maximum", terrain = 3, grass = 8,
		hr = { DistanceModifier = 600, BillboardDistanceModifier = 3000, LODDistanceModifier = 3000,
			MaxTerrainLOD = 1, TerrainLODDistanceModifier = 1000 } },
}
-- A shadow level is the game's Ultra with a larger shadow map (Ultra: 2048 x 2048).
local SHADOWS = {
	{ value = "Extreme", size = 4096 },
	{ value = "Maximum", size = 8192 },
}

-- The detail preset "Max": every option at its top level. (The game's "High" stops one level short in Textures and
-- knows nothing of the levels above.) With it ambient occlusion is on, too: see shade_now.
local MAX = { ViewDistance = "Maximum", Shadows = "Maximum", Anisotropy = "High", Water = "High", Grass = "High", Postprocessing = "High",
	RenderSize = "High", Antialiasing = "Sharp", Terrain = "High", Clouds = "On", CloudsShadow = "On", Shading = "High", Textures = "Ultra" }

-- The detail preset "Ultra", which the first start uses: the game's own top level of everything, and the ground, trees and
-- small things in full detail out to where the camera reaches (Extreme: three times the game's distance for the ground;
-- it cost nothing that could be measured). The shadows stay at the game's own top, which is a quarter of Extreme's size.
local ULTRA = {}
for k, v in pairs(MAX) do ULTRA[k] = v end
ULTRA.ViewDistance, ULTRA.Shadows = "Extreme", "Ultra"

-- Scene Resolution: how large the 3D picture is drawn, in percent of the window. It is stretched to the window, and the
-- menus are drawn over it at full size, so they stay sharp. The game's three levels are 64, 80 and 100 percent and are
-- called Low, Medium and High; here the list says the number. The engine takes any percentage (exe 1.06 at 004A93F0:
-- size * percent / 100, rounded up to a multiple of 8) and follows the window when that changes.
local SCENE = { { "33%", 33 }, { "50%", 50 }, { "Low", 64 }, { "Medium", 80 }, { "High", 100 } }

local function find(list, value)
	for i = 1, #list do
		if list[i].value == value then return list[i] end
	end
end

-- Adds the levels to the game's tables. Safe to call again: the game rebuilds its tables when scripts reload.
local function register()
	local D = rawget(_G, "EngineOptionsData")
	if type(D) ~= "table" or not D.ViewDistance or not D.ViewDistanceOverrides or not D.Shadows or not D.ShadowOverrides then
		return false
	end
	for i = 1, #VIEW do
		local level = VIEW[i]
		if not find(D.ViewDistance, level.value) then
			D.ViewDistance[#D.ViewDistance + 1] = { value = level.value, text = "[[][" .. T(level.value) .. "][]]" }
		end
		D.ViewDistanceOverrides[level.value] = level.hr
	end
	local ultra = D.ShadowOverrides.Ultra
	if type(ultra) == "table" then
		for i = 1, #SHADOWS do
			local level = SHADOWS[i]
			if not find(D.Shadows, level.value) then
				D.Shadows[#D.Shadows + 1] = { value = level.value, text = "[[][" .. T(level.value) .. "][]]" }
			end
			local values = {}
			for k, v in pairs(ultra) do values[k] = v end
			values.ShadowmapSize = level.size
			D.ShadowOverrides[level.value] = values
		end
	end
	if type(D.Presets) == "table" and type(D.PresetValues) == "table" then
		if not find(D.Presets, "Max") then
			local at = #D.Presets + 1
			for i = 1, #D.Presets do if D.Presets[i].value == "High" then at = i + 1 end end
			table.insert(D.Presets, at, { value = "Max", text = "[[][" .. T("Max") .. "][]]" })
			local own = find(D.ViewDistance, "Ultra")	-- (the game's own word for it, in every language)
			table.insert(D.Presets, at, { value = "Ultra", text = own and own.text or "[[][Ultra][]]" })
		end
		D.PresetValues.Ultra, D.PresetValues.Max = ULTRA, MAX
		local auto = find(D.Presets, "Auto")	-- what the mod starts with on this card (card_level): the same word as in Mod Options
		if auto then auto.text = "[[][" .. T("Recommended") .. "][]]" end
	end
	if type(D.RenderSize) == "table" and type(D.RenderSizeOverrides) == "table" then
		for i = 1, #SCENE do
			local value, percent = SCENE[i][1], SCENE[i][2]
			local level = find(D.RenderSize, value)
			if not level then
				level = { value = value }
				table.insert(D.RenderSize, i, level)
				D.RenderSizeOverrides[value] = { SceneWidth = -percent, SceneHeight = -percent }
			end
			level.text = "[[][" .. percent .. "%][]]"
		end
	end
	return true
end

-- The part of a Visibility Distance level that belongs to other options: runs after the game has applied all
-- options, and pushes out the Terrain and Grass distances of whichever levels those two options are at.
local function push_out(options)
	local level = type(options) == "table" and find(VIEW, options.ViewDistance)
	if not level then return end
	local D = EngineOptionsData
	local ground = D.TerrainOverrides and D.TerrainOverrides[options.Terrain]
	if ground and ground.BakedBlendStart and ground.BakedBlendEnd then
		hr.BakedBlendStart = ground.BakedBlendStart * level.terrain
		hr.BakedBlendEnd = ground.BakedBlendEnd * level.terrain
	end
	local grass = D.GrassOverrides and D.GrassOverrides[options.Grass]
	if grass and grass.GrassFadeRangeMin and grass.GrassFadeRangeMax then
		hr.GrassFadeRangeMin = grass.GrassFadeRangeMin * level.grass
		hr.GrassFadeRangeMax = grass.GrassFadeRangeMax * level.grass
	end
end

-- Ambient occlusion: soft shade in corners, under ledges and where a wall meets the ground. The engine has all of it,
-- a shader, a place in the list of picture effects (Game/Postprocessing.lua) and a strength for each time of day in the
-- lighting sets (pp_ssao_strength: Morning and Sunset 100, Night 97, Clouds 39, Day and Rainy none). The game ships with
-- the switch off (config.lua). Its Postprocessing option was meant to turn it on, but the code that applies the options
-- asks for "PostProcessing" and the option is stored as "Postprocessing", so none of its levels does anything.
-- The switch alone works at once: the engine sees that it moved and builds its list of effects again. In two pictures of
-- one view, 3840x2160 in low sun, the edges under ledges and along walls came out up to 20 of 255 darker. What it
-- lacks is a strength for the middle of the day, so the lighting sets get one for as long as it is on.
-- Gray weather gets more of it. Under clouds light comes softly from the whole sky, so corners that see little of the
-- sky are darker, while in the open sun the shadows do that work. The game fades from one set to the next by itself
-- (LerpLmBuf blends every number in them), so the shade comes and goes with the weather.
local GRAY = { { "Clouds", 130 }, { "Rainy", 160 }, { "Hurricane", 160 }, { "Tornado", 160 }, { "Volcano", 160 },
	{ "Lightning", 160 } }	-- start of the set's name, percent. Lightning: as in rain, or the shade would jump with a flash
-- How far the number goes: the engine divides it by 100 and hands it to the shader as it is (exe 1.06 at 004BE00C), which
-- multiplies the shade with it and cuts it off at black. So a higher number makes corners darker and the dark part
-- wider, but not without end. Worked out with the shader's own formula for a house on open ground, 6144 pixels wide:
-- up to 500 the ground stays clean, at 700 a dirty pattern lies over it. Hence the levels of Mod Options (100, 170, 280,
-- 450) and the limit for gray weather. In play these levels all looked alike: the game's effect looks at six places
-- within 80 centimeters and is cut off at black, so more strength only made the same thin lines darker. The mod's own
-- effect (below) takes over from it and reaches farther with every level; the game's is still there if it cannot.
local function most(want) return Max(want, Max(220, Min(want * 5 / 4, 500))) end
local function strength(set, want)
	local name = rawget(set, "name")
	for i = 1, #GRAY do
		if type(name) == "string" and string.sub(name, 1, #GRAY[i][1]) == GRAY[i][1] then
			return Min(want * GRAY[i][2] / 100, most(want))
		end
	end
	return want
end

---------------------------------------------------------------------------------------------------
-- The mod's own picture effects: ambient occlusion that reaches meters, not centimeters, and sharpening.
--
-- The game builds its list of picture effects in Lua (Game/Postprocessing.lua, PP_Rebuild). The engine reads the list
-- (exe 1.06 at 004C1A10), opens each shader file by the path that stands in it and compiles it; any path will do, and so
-- will AppData. A file that is missing or broken makes the engine leave out that step and nothing else (004C05B0, 0054CF71).
-- So: the effects' text below is written to a file, PP_Rebuild is wrapped, and three steps of its list are pointed at that
-- file (shade, and two that spread it) and one is added at the end (sharpen). With both options off the list is the
-- game's own, line for line.
-- What the shader gets from here: hr.SSAORadius, the radius in thousandths of a meter (the game's own effect does not
-- read it), and pp_ssao_strength of the lighting set. The engine hands both over with every picture.
-- [picture begin] made by shader-src/build.py: change shader-src/picture.fx, not these lines
local PICTURE_NAME = "picture_ea7ce482.fx"
local PICTURE = [==[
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
]==]
-- [picture end]
-- [glow begin] made by shader-src/build.py: change shader-src/glow.fx, not these lines
local GLOW_NAME = "glow_5b7b14d7.fx"
local GLOW_FX = [==[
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
]==]
-- [glow end]
local DIR = "AppData/megamod/"	-- t4cursor.lua's folder
local function read(name)
	local f = io.exists(name) and io.open(name, "rb")
	if not f then return nil end
	local text = f:read("*a")
	f:close()
	return text
end
G.picture_file, G.glow_file = nil, nil	-- (looked for once in every load of the scripts)
local function effect_file(which, name, text)
	if G[which] == nil then
		name = DIR .. name
		local ok, there = pcall(function()
			if read(name) == text then return true end
			pcall(io.createpath, DIR)
			local f = io.open(name, "wb")
			if not f then return false end
			f:write(text)
			f:close()
			return read(name) == text
		end)
		G[which] = ok and there and name or false
		if not G[which] then print("[T4GFX] cannot write " .. name .. " (" .. tostring(there) .. "): " .. (which == "glow_file" and "no light map" or which == "picture_file" and "no sharpening, and the game's own ambient occlusion" or "no UI brightness or contrast")) end
	end
	return G[which]
end
local function picture_file() return effect_file("picture_file", PICTURE_NAME, PICTURE) end
local function wants_sharp() return type(G.sharpen) == "number" and Clamp(G.sharpen, 0, 3) or 0 end

-- Changes the list PP_Rebuild has just made.
local function put_in(effect)
	G.sharp_built, G.shade_built = 0, false
	local sharp = wants_sharp()
	local shade, across, down
	for i, stage in ipairs(effect.stages) do
		if stage.pass == "ssao_generate2" and stage.output == "ssao" then shade = i
		elseif stage.pass == "mix_ao" and stage.output == "hsao0" then across = i
		elseif stage.pass == "sqgauss" and stage.output == "hsao1" then down = i end
	end
	local sizes = {}
	for i, reg in ipairs(effect.registers) do
		if reg.name == "ssao" or reg.name == "hsao0" or reg.name == "hsao1" then sizes[#sizes + 1] = i end
	end
	local own = G.own_shade and shade and across and down and #sizes == 3
	if not own and sharp == 0 then return end
	local file = picture_file()
	if not file then return end
	if own then
		for _, i in ipairs(sizes) do	-- half the picture's size, all three, so that nothing is lost between them
			local reg = effect.registers[i]
			effect.registers[i] = { name = reg.name, id = reg.id, size = "0.5", format = "a8r8g8b8" }
		end
		effect.stages[shade] = { name = "T4 Shade", shader = file, inputs = { "#depth" }, output = "ssao", pass = "shade" }
		effect.stages[across] = { name = "T4 Shade spread 1", shader = file, inputs = { "ssao" }, output = "hsao0", pass = "spread_x" }
		effect.stages[down] = { name = "T4 Shade spread 2", shader = file, inputs = { "hsao0" }, output = "hsao1", pass = "spread_y" }
		local fade = G.fade
		if fade and fade.file then	-- (the moon fades toward the ground)
			effect.registers[#effect.registers + 1] = { name = "t4ground", texture = fade.file }
			effect.stages[down] = { name = "T4 Shade and ground", shader = file, inputs = { "hsao0", "#depth", "t4ground" }, output = "hsao1", pass = "spread_ground" }
		end
		G.shade_built = true
	end
	if sharp > 0 then
		effect.stages[#effect.stages + 1] = { name = "T4 Sharpen", shader = file, inputs = { "#scene" }, output = "#screen", pass = "sharpen" .. sharp }
		G.sharp_built = sharp
	end
end

-- Brightness and contrast for the menus and panels ("UI brightness" and "UI contrast" on the Visuals page). The game draws
-- them with Shaders/HR/UIL.fx; Setup puts the mod's copy of that file in place (tools/groundfade.py, "interface"), which
-- reads the two from constant register c31. This last step of every picture writes them there. It stands at 100% too, so
-- that nothing the engine left in the register reaches the menus. Without the mod's copy the options are not offered.
do	-- (in a block of its own: the file is near Lua's limit of 200 locals)
local TONE = [==[
float4 t4tone : register(c31) = float4((%d - 100) / 100.0, (%d - 100) / 100.0, 0, 0);
struct corner { float2 pos : POSITION0; float2 tc : TEXCOORD0; };
struct flat { float4 pos : POSITION; float2 tc : TEXCOORD0; };
texture tex0;
sampler points = sampler_state { Texture = <tex0>; };
flat vs(corner i) { flat o; o.pos = float4(i.pos, 1, 1); o.tc = i.tc; return o; }
float4 ps(flat i) : COLOR { return t4tone + tex2D(points, i.tc) * 0.001; }
technique t0 { pass tone { StencilEnable = False; ZEnable = False; ZWriteEnable = False; CullMode = None; FillMode = Solid;
	AlphaTestEnable = False; AlphaBlendEnable = False; FogEnable = False;
	VertexShader = compile vs_3_0 vs(); PixelShader = compile ps_3_0 ps(); } }
]==]
-- Does the game run the mod's copy of a shader? It reads loose files only while it has no ready-made shaders, so a
-- repair of the game, which brings Packs/ShaderCache.hpk back, switches them off while they still lie there.
function G.own_shader(name)
	local ok, runs = pcall(function()
		local f = io.open("Shaders/HR/" .. name, "rb")
		if not f then return false end
		local text = f:read("*a")
		f:close()
		if not string.find(text, "Tropico 4 Megamod", 1, true) then return false end
		local ready = io.open("Packs/ShaderCache.hpk", "rb")
		if not ready then return true end
		ready:close()
		print("[T4GFX] " .. name .. " is not in use, the game's ready-made shaders are back: run the mod's Setup again")
		return false
	end)
	return ok and runs
end
if G.own_shader("UIL.fx") then rawset(_G, "g_T4TONE", G) end	-- (what Mod Options asks for before it offers the two)
function G.tone_in(effect)
	G.tone_built = false
	if not rawget(_G, "g_T4TONE") then return end
	local name = "tone_" .. G.ui_bright .. "_" .. G.ui_contrast .. ".fx"
	local file = effect_file(name, name, string.format(TONE, G.ui_bright, G.ui_contrast))
	if not file then return end
	effect.registers[#effect.registers + 1] = { name = "t4tone", size_div = 256, format = "a8r8g8b8" }
	effect.stages[#effect.stages + 1] = { name = "T4 Interface tone", shader = file, inputs = { "#scene" }, output = "t4tone", pass = "tone" }
	G.tone_built = name
end
end

-- Has the engine read the list again. It does so when one of the switches of its picture effects has moved; this one
-- belongs to an effect that was never finished, and nothing in the program reads its value (8809F4, exe 1.06).
local function rebuild()
	local v = hr.EnablePostProcLUT or 0
	hr.EnablePostProcLUT = v == 0 and 1 or 0
	hr.EnablePostProcLUT = v
end
local function wrap_picture()
	local build = rawget(_G, "PP_Rebuild")
	if type(build) ~= "function" or build == G.picture_wrapper then return end
	G.picture_wrapper = function(...)
		build(...)
		local ok, err = pcall(put_in, rawget(_G, "pp_effect"))
		if not ok then
			G.sharp_built, G.shade_built = 0, false
			print("[T4GFX] picture effects: " .. tostring(err))
			build(...)	-- the game's own list
		end
		if G.map and G.map.put_in then
			ok, err = pcall(G.map.put_in, rawget(_G, "pp_effect"))
			if not ok then print("[T4GFX] light map: " .. tostring(err)) end
		end
		ok, err = pcall(G.tone_in, rawget(_G, "pp_effect"))
		if not ok then print("[T4GFX] interface tone: " .. tostring(err)) end
	end
	PP_Rebuild = G.picture_wrapper
	if rawget(_G, "g_T4TONE") or wants_sharp() > 0 or G.own_shade and (hr.EnablePostProcSSAO or 0) > 0 then rebuild() end
end
function G.apply_tone()
	wrap_picture()
	if rawget(_G, "g_T4TONE") and G.tone_built ~= "tone_" .. G.ui_bright .. "_" .. G.ui_contrast .. ".fx" then rebuild() end
end
local function apply_sharp()
	wrap_picture()
	if wants_sharp() ~= (G.sharp_built or 0) then rebuild() end
end
G.apply_sharp = apply_sharp	-- (for Mod Options)
-- The radius for a level: 1.3 meters at 100, 4.5 at 450.
local function set_radius(want)
	if G.game_radius == nil then G.game_radius = hr.SSAORadius or false end
	if not G.game_radius then return end
	local own = want > 0 and G.own_shade and picture_file()
	local radius = own and Clamp(1300 + (want - 100) * 64 / 7, 1000, 5000) or G.game_radius
	if hr.SSAORadius ~= radius then hr.SSAORadius = radius end
end

local shaded = {}	-- lighting set -> { the strength it had }
-- A saved city carries a copy of the lighting set it was saved under (LightmodelManager.base_lm is written into the save
-- with all its numbers), and that copy is what lights the city after loading, until the time of day moves on. Under a sky
-- held by Mod Options it never does, so a change of the sets was not to be seen. This puts the set itself back in its
-- place, as the game's own LightmodelsReloaded does.
local function own_set()
	local manager, data = rawget(_G, "LightmodelManager"), rawget(_G, "DataInstances")
	local base = type(manager) == "table" and manager.base_lm
	local name = type(base) == "table" and rawget(base, "name")
	local set = name and type(data) == "table" and type(data.Lightmodel) == "table" and data.Lightmodel[name]
	if set and set ~= base then manager.base_lm = set end
end
G.own_set = own_set	-- (for Mod Options)
local function shade_now()
	return Max(type(G.shade) == "number" and G.shade or 0, G.max_in_use and 100 or 0)
end
local function apply_shade()
	local want = shade_now()
	if want == 0 and not G.shade_on then return end	-- never touched
	local data = rawget(_G, "DataInstances")
	for _, set in pairs(type(data) == "table" and type(data.Lightmodel) == "table" and data.Lightmodel or {}) do
		if type(set) == "table" then
			if want > 0 then
				shaded[set] = shaded[set] or { rawget(set, "pp_ssao_strength") }
				set.pp_ssao_strength = Max(shaded[set][1] or 0, strength(set, want))
			elseif shaded[set] then
				set.pp_ssao_strength, shaded[set] = shaded[set][1], nil
			end
		end
	end
	own_set()
	wrap_picture()
	set_radius(want)
	local switch = want > 0 and 1 or 0
	if hr.EnablePostProcSSAO ~= switch then hr.EnablePostProcSSAO = switch end
	G.shade_on = want > 0
	local manager = rawget(_G, "LightmodelManager")
	if manager and manager.ForceUpdate then manager:ForceUpdate() end
end
G.apply_shade, G.shade_now = apply_shade, shade_now	-- (for Mod Options)

local function uses_new_level(options)
	if type(options) ~= "table" then return false end
	-- (Scene Resolution too: the game knows 64, 80 and 100 percent by itself, and at its start none of the others)
	local scene = options.RenderSize == "33%" or options.RenderSize == "50%"
	return not not (options.Preset == "Max" or find(VIEW, options.ViewDistance) or find(SHADOWS, options.Shadows) or scene)
end

-- What to start with on this computer. The game looks the card up in a list of names that ends in 2010 and calls every
-- other one Low: no shadows, no grass, small textures. That goes for the first start, for a new graphics card and for the
-- detail level "Auto". Asked with its own code: GeForce GTX 460 (2010) High, RTX 4080 SUPER, GTX 1070, RX 580 all Low.
-- Here a card is Ultra unless something speaks against it. Less than 1 GB of memory: the game's own answer. Graphics
-- built into an Intel processor: High. A phone's chip, or no graphics chip at all (the game run through Wine or in a
-- virtual machine): Medium.
local SMALL = { "adreno", "mali", "powervr", "xclipse", "virgl", "llvmpipe", "swiftshader", "basic render", "virtualbox", "vmware" }
local function card_level()
	local EO = rawget(_G, "EngineOptions")
	local info = type(EO) == "table" and EO.hardware_info or {}
	local name, memory = string.lower(tostring(info.gpu)), tonumber(info.videomem) or 0
	for i = 1, #SMALL do
		if string.find(name, SMALL[i], 1, true) then return "Medium" end
	end
	if string.find(name, "intel", 1, true) and not string.find(name, "arc", 1, true) then return "High" end
	if memory >= 0 and memory < 1024 then return end	-- (below zero: more than the number can hold)
	return "Ultra"
end

G.card_level = card_level	-- (t4rules.lua asks)

-- EngineOptions is loaded after this file, so this runs from the messages at the end.
local function install()
	local EO = rawget(_G, "EngineOptions")
	if type(EO) ~= "table" or not EO.ApplyRenderConfig or not register() then return false end
	if EO.ApplyRenderConfig ~= G.wrapper then
		local apply = EO.ApplyRenderConfig
		G.wrapper = function(options, ...)
			register()
			local a, b = apply(options, ...)
			if a then -- nil: the game skipped the options altogether
				push_out(options)
				G.max_in_use = type(options) == "table" and options.Preset == "Max"
				local ok, err = pcall(apply_shade)
				if not ok then print("[T4GFX] ambient occlusion: " .. tostring(err)) end
			end
			return a, b
		end
		EO.ApplyRenderConfig = G.wrapper
	end
	if EO.GetGpuClass and EO.GetGpuClass ~= G.card_wrapper then
		local own = EO.GetGpuClass
		G.card_wrapper = function(...) return card_level() or own(...) end
		EO.GetGpuClass = G.card_wrapper
	end
	return true
end

-- The first start, or the first one with another graphics card: the game has chosen its level by now and is about to open
-- its window (InitRenderEngine). A card that is not up to Ultra draws no more than about 1920 x 1200 dots of 3D picture,
-- however large the screen is; the menus are still drawn at the screen's full size.
local function first_start()
	local storage, cfg = rawget(_G, "DeveloperStorage"), rawget(_G, "config")
	local options = type(storage) == "table" and storage.EngineOptions
	if type(options) ~= "table" or cfg.IsSafeMode or not install() then return end
	local level = EngineOptions.GetGpuClass()
	options.Preset = level
	EngineOptions.ApplyPreset(options)
	local dots = (tonumber(cfg.Width) or 0) * (tonumber(cfg.Height) or 0)
	if level ~= "Ultra" and dots > 2400000 then
		for i = #SCENE, 1, -1 do
			options.Preset, options.RenderSize = "Custom", SCENE[i][1]
			if dots / 100 * SCENE[i][2] / 100 * SCENE[i][2] <= 2400000 then break end
		end
	end
	SaveDeveloperStorage()
	EngineOptions.ApplyRenderConfig(options)
	print("[T4GFX] first start with this graphics card: detail " .. level .. ", Scene Resolution " .. tostring(options.RenderSize))
end
if rawget(_G, "FirstLoad") and rawget(_G, "InitRenderEngine") then
	local storage = rawget(_G, "DeveloperStorage")
	local saved = type(storage) == "table" and storage.EngineOptions
	local ok, id = pcall(function() return hr.GetHardwareDeviceID() end)
	if not saved or ok and saved.HardwareDeviceID ~= id then	-- (the same question the game asks a moment later)
		local init = InitRenderEngine
		InitRenderEngine = function(...)
			InitRenderEngine = init
			local ok, err = pcall(first_start)
			if not ok then print("[T4GFX] first start: " .. tostring(err)) end
			return init(...)
		end
	end
end

-- The drop-down lists are sized for the game's own number of levels and always open downward. With two more
-- rows, show them all, and open the list upward when it would run off the bottom of the screen.
local function fit_list(dlg, id, rows)
	local function search(win)
		if rawget(win, "id") == id then return win end
		local children = rawget(win, "children") or {}
		for i = 1, #children do
			local found = search(children[i])
			if found then return found end
		end
	end
	local win = search(dlg)
	local combo = win and rawget(win, "combo")
	if not combo or not win.SetAutosizeLimit then return end
	win:SetAutosizeLimit(rows)
	local open = combo.OnComboOpen
	combo.OnComboOpen = function(this, ...)
		this:SetDropdownPos() -- the usual place, below the control
		local list = this.drop_dialog
		if list and list.box:maxy() > UIL.GetScreenSize():maxy() then
			list:SetPos(point(list.box:minx(), this.box:miny() - list.box:sizey()))
		end
		if open then return open(this, ...) end
	end
end

-- Textures are the one video option that a running city does not take over: the engine sets up its texture memory when a
-- map is loaded and asks for the size of it nowhere else (exe, DTM.VideoMemory has a single reader). So while the
-- choice differs from the one the city was loaded with, a line below the list says so.
local function texture_note(dlg)
	local class = rawget(_G, "TropicoStaticText")
	if not class then return end
	local note = class:new(dlg)
	note:SetPos(point(126, 521))	-- below the Textures list, which is at 126, 459
	note:SetSize(point(160, 24))
	note:SetTab(4)
	note:SetFontStyle("Pregame16")
	note:SetTextColor(RGBA(169, 18, 23, 255))
	note:SetText("")
	local function show(options)
		local city = rawget(_G, "GetInGameInterface")
		local other = G.textures_loaded and options and city and city() and options.Textures ~= G.textures_loaded
		note:SetText(other and "<center>" .. T("Reload to apply") or "")
	end
	local related, bind = dlg.RefreshRelatedProperties, dlg.BindControls
	dlg.RefreshRelatedProperties = function(self, options, ...)	-- (after every change on the screen)
		related(self, options, ...)
		pcall(show, options)
	end
	dlg.BindControls = function(self, options, ...)	-- (when it opens, and when a change was taken back)
		bind(self, options, ...)
		pcall(show, options)
	end
	G.show_texture_note = show	-- (for the tests)
end
local function map_loaded()
	local storage = rawget(_G, "DeveloperStorage")
	local options = type(storage) == "table" and storage.EngineOptions
	G.textures_loaded = type(options) == "table" and options.Textures or false
	pcall(apply_shade)
end
OnMsg.NewMapLoaded = map_loaded
function OnMsg.LoadGame(...)
	pcall(own_set)
	if G.fade then G.fade.start() end
	return map_loaded(...)
end
function OnMsg.PostNewMapLoaded() if G.fade then G.fade.start() end end

---------------------------------------------------------------------------------------------------
-- See-through buildings. Twenty times a second the game asks whether the camera is inside the box around a building
-- (the box its scaffolding is put up in) and below its top, and makes that building 30% solid. It asks with a line
-- from the camera straight up, IntersectRayWithScafHeight (HGE/CameraMakeTransparent.lua), and nothing else uses that
-- function. NEARER: only when the camera is this deep inside the box on every side and below its top. FARTHER: already
-- when it is this close to it. (100 = 1 m. The camera that follows a person has rules of its own; they stay.)

local NEARER, FARTHER = 400, 800
G.see_through = "game"	-- "game", "nearer", "farther", "never" (Mod Options)

local function around(d, dz) return { point(0, 0, dz), point(d, 0, dz), point(-d, 0, dz), point(0, d, dz), point(0, -d, dz) } end
local function see_through(own, from, to, ...)
	local how = G.see_through
	if how == "never" then return end
	if how == "nearer" then
		local at, first
		for i, by in ipairs(around(NEARER, NEARER)) do
			local there, o = own(from + by, to + by, ...)
			if not o or first and o ~= first then return end
			at, first = there, o
		end
		return at, first
	end
	local at, o = own(from, to, ...)
	if o or how ~= "farther" then return at, o end
	for i, by in ipairs(around(FARTHER, -FARTHER)) do
		at, o = own(from + by, to + by, ...)
		if o then return at, o end
	end
end
local function install_see_through()
	local own = rawget(_G, "IntersectRayWithScafHeight")
	if not own or own == G.ray_wrapper then return end
	G.ray_wrapper = function(from, to, ...)
		if G.see_through == "game" then return own(from, to, ...) end
		local ok, at, o = pcall(see_through, own, from, to, ...)
		if ok then return at, o end
		print("[T4GFX] building transparency: " .. tostring(at))
		G.see_through = "game"
		return own(from, to, ...)
	end
	IntersectRayWithScafHeight = G.ray_wrapper
end

---------------------------------------------------------------------------------------------------
-- Building lights: buildings are lit from the foot of their walls at sunset and at night, all that people use or only what
-- is there for them to enjoy: attractions, hotels, places to go out, landmarks, the airport. The engine can draw such lights and draws the avatar's office with them; the city has none.
--
-- A lamp is one of the game's PointLights. It stands a little outside the wall and half a meter BELOW the ground: the
-- ground turns its back to it and stays dark, the wall is brightest at its foot, and the roof gets nothing. The walls
-- are the sides of the boxes the building's scaffolding is put up in, so there is nothing to look up per building.
-- The runway of an airport has lamps too, along both edges and just above the ground, so that they light the planes.
-- An apartment house is the standard for how much light a wall gets: a taller building has the same bulbs, but more of them,
-- one level above the other, each for a stretch of wall about as high as an apartment house (tower_places). Open grounds, such as a zoo or a
-- water park, have lamps in even rows over the whole place (ground_places). All of it is worked out from the building's own
-- shape, once for each kind, so buildings that other mods add are lit too.
--
-- The game's own number of lamps is 150 (GetMaxLights). The engine collects up to 200 of the lights that are in view, sorts
-- them by how much they matter and draws the first 180 (hr.MaxLights); lights out of view cost nothing. The buildings nearest to
-- the spot the camera looks at come first. Lamps are objects on the map, and objects on the map go into saved games:
-- every lamp is taken away before the game starts to write one and comes back after it. Where that cannot be arranged,
-- there are no lamps.

local LAMPS, LAMPS_WITH_BEAMS = 160, 140	-- (the second when cars have headlights: there is room for 200 in all)
local ROOM = 200	-- the engine's list of lights has this many places and never takes more
-- The most lamps one building gets: at the foot of its walls, higher up, and on open ground. Fewer when all buildings are
-- lit, so that more of them get some; the attractions have more than the rest then too.
local MOST = { some = { foot = 8, up = 12, ground = 12 }, all = { foot = 4, up = 6, ground = 4 }, all_fun = { foot = 6, up = 8, ground = 9 } }
-- The engine's list is 10,000 places long with this mod's change to the program (patch-exe.ps1, part 7, or the same made in
-- memory by faultrep.dll). Then every building has its lamps: 1,569 in a city of 355 buildings, which at 6144x3240 took a
-- frame from 12.0 to 14.3 ms zoomed out and from 11.5 to 11.9 ms close up (2026-12-30). Lamps beyond the end of the list
-- are dropped in no order, so the program or the DLL's log has to say that the list is long, or it is taken to be short.
local MANY = 9500	-- the most lamps in the whole city then (and room is left for headlights)
local RING, RING_UP = 24, 16	-- the most for one building then: at the foot of its walls, and higher up
local LONG_LIST = { "\104\0\219\26\0\232", "\61\16\39\0\0\125" }	-- the changed bytes: the room for 10,000, "is it 10,000?"
local function long_list()
	local function read(name)
		local f = io.open(name, "rb")
		if not f then return false end
		local data = f:read("*a")
		f:close()
		return data or false
	end
	local ok, long = pcall(function()
		local exe = read("Tropico4.exe")
		if exe and string.find(exe, LONG_LIST[1], 1, true) and string.find(exe, LONG_LIST[2], 1, true) then return true end
		local dll = io.open("faultrep.dll", "rb")
		if not dll then return false end
		dll:close()
		return string.find(read("exe-patch.log") or "", "all changes made, lights 10000", 1, true) ~= nil
	end)
	return ok and long or false
end
if G.many_lamps == nil then G.many_lamps = long_list() and MANY or false end
local function many() return type(G.many_lamps) == "number" and G.many_lamps > 200 and G.many_lamps or false end
local LAMP_STRENGTH = { low = 70, mediumlow = 100, medium = 130, high = 200 }	-- (200 is the engine's most)
local LAMP_STEPS = 20	-- from dark to full light, in LAMP_TIME: quick enough to keep up with a camera that flies over the city
local LAMP_TIME = 400	-- milliseconds
local LAMP_MARK = 7741	-- their "shadow radius". They cast no shadows; it tells ours from any other light
local LIT_KINDS = { ["Tourist Attractions"] = true, ["Tourist Accommodations"] = true, ["Luxury Attractions"] = true, Entertainment = true, Landmarks = true }
local LIT_TOO = { Palace = true, Presidency = true, Cathedral = true, Church = true, CrystalCathedral = true, ColonialFort = true }
-- With all buildings lit: wherever people live or work, and what they use besides. Not what simply stands there and hums.
-- (Turbines, substations and solar plants have no workers and stay dark anyway.)
local LIT_ALL = { MetroStation = true, ForeignBaseUS = true, ForeignBaseUSSR = true, SpaceProgram = true }
local UNLIT = { GarbageDump = true, WaterTreatment = true, OilWell = true }
-- Old places: lit only while somebody works there, so that there is someone to see them by. The ruins themselves have
-- no staff and stay dark. So does the spot a tour office's flag marks, until the office has its guides.
local STAFFED = { Museum = true, ExcavationSite = true }
local FLAG_LAMP = { { x = 0, y = 0, up = 600, reach = 3500, part = 90, fixed = true } }	-- (high and wide: no dot on the ground)
local function staffed(bld) local w = bld.workers return w and #w > 0 and true or false end
-- THE RULE FOR EVERY LAMP on every building, the game's own and any that a player adds. Where lamps stand is read from
-- the model (lamp_places, tower_places, ground_places); how far each throws, how strong it is and how high it stands is
-- decided by `shaped` from the numbers here, and nowhere else. Change a number and the whole city follows.
local SHAPE = {
	-- A building's lamps far apart throw wider and a little stronger, so that the wall between them is still lit; close
	-- together they draw in. In hundredths. ("Apart": as far from the next one, at about its height, as it reaches.)
	reach_close = 85, reach_apart = 130, power_close = 80, power_apart = 105,
	-- so that the city does not look from the sky like one lamp many times over, in hundredths more or less: each
	-- building as a whole, then each of its lamps
	house = 12, reach = 12, power = 22,
	-- and in cm: how much higher or lower a lamp on a tower or in the open may stand; a lamp at the foot of a wall only
	-- goes down (higher up it left a round pool)
	tower = 200, open = 250, foot = 150,
	-- HOW MUCH OF A SHOW a building makes goes by how interesting it is to look at (`show`), after real towns at night.
	-- Homes and workplaces have only the soft lamps above, at `home` hundredths. Places people go to see (attractions,
	-- hotels, places to go out) have their lamps and a faint wash. The WASH is gentle cones on the ground all round,
	-- evenly spaced and each aimed up at the wall before it. A cone for every `every` cm of wall, `near` to `far` cm out
	-- from it, aimed at `height` hundredths of the building; `tall`: a place to see that is lower than this needs none.
	-- MONUMENTS (the palace, churches, tall landmarks) had the whole wash and their lamps under it until 2026-12-30. The
	-- owner: "I don't want them well lit. I want them dramatically lit ... from below ... not like well lit like a Star
	-- Trek set where there are no hard shadows", and "the light around them just bleeds everywhere and washes it to a
	-- solid brightness, and I want there to be variation ... where light is something special". The engine's lamps cast
	-- no shadows, so a cone from far out went through the building and lit what stood behind it, and the lamps in the
	-- air beside it lit its roof and the square. Now a monument has FLOODLIGHTS at the foot of its walls that point up
	-- them, and nothing else at its walls (SHAPE.uplights, `up` below): each makes a pool that is brightest a few meters
	-- up and fades toward the top, with dark between the pools and above them, and no two are quite alike.
	-- With the long list, wall lamps stand at least `between` cm apart: every lamp costs time in a big city, and a lamp with no close
	-- neighbor reaches wider anyway (above).
	between = 750,
	-- The lamps at the foot of the walls, and at the doors, are cones tipped toward their wall (2026-12-30; the owner: "lights
	-- need to be pointed at buildings", and people on the sidewalk lit less). `lean`: degrees from straight up, toward the
	-- wall. `cone`: how wide. `power`: their strength, in hundredths of a bare bulb's (a cone gives less). What reaches past the lamp, over the sidewalk, is the edge of the cone: cone / 2 - lean degrees.
	-- The engine casts no shadows and cannot light a person less than a wall, so where a lamp points is all there is.
	-- With the long list they hang `up` cm over the ground, above people's heads. What lights the street around them softly
	-- is one more lamp for the whole building (the owner's wish; a second lamp at every lamp was too much): `high` cm up,
	-- `out` before the front, `wide` cm far, `glow` hundredths of a bare bulb's strength, and out far away.
	aimed = { lean = 35, cone = 125, power = 165, far = 175, up = 230, glow = 20, high = 450, out = 200, wide = 2000 },
	-- (the lamps of a place to see are at `sight`, and those on open ground, many side by side, at `yard`)
	-- (inside the walls of a place in `walled` they are all the light there is, and are not turned down)
	home = 65, sight = 70, yard = 45, walled = { AquaPark = 280, Zoo = 280, Pool = 280 },
	drama = { yard = 60, sight = 30, power = 40, every = 900, near = 600, far = 2200, height = 65, cone = 90, tall = 800,
		-- A monument's floodlights: one for every `every` cm of wall and at most `most` at one wall and `all` at the whole
		-- building. Each stands `out` hundredths of the wall's height away from it (`near` to `far` cm), is `cone` degrees
		-- wide, and aims at `height` hundredths of the wall, `into` hundredths of its height in from it (or at the middle of
		-- a part thinner than that: a tower, a statue). It reaches `reach` hundredths of the wall's height, give or take
		-- `vary_reach`, and is `power` hundredths strong, give or take `vary`. A part lower than `low` cm has none. One that
		-- stands `rise` cm above the roof beside it has them on that roof as well: a cathedral's towers above its nave.
		-- (`yard`, above: what lamps stand on a monument's open ground, in hundredths. The floodlights are the show.)
		up = { every = 1100, most = 4, all = 40, out = 12, near = 150, far = 420, cone = 54, height = 80, into = 14, reach = 130, vary_reach = 20,
			power = 125, vary = 30, low = 500, rise = 700 } },
	gold = RGB(255, 182, 104),	-- the color of every cone, as on real buildings lit from below (never white: it glares)
	-- a monument's floodlights are not all alike: sodium, the gold above, and a paler bulb (all warm)
	floods = { RGB(255, 170, 86), RGB(255, 182, 104), RGB(255, 182, 104), RGB(255, 192, 122) },
	-- A monument's own stone: `power`, in hundredths of the strength above (white stucco glares, dark stone swallows
	-- light; at the High setting a lamp is at its ceiling already, so only less than 100 shows there). `deep`: where its walls stand far inside its box (the mausoleum, on its terrace), its floodlights aim that
	-- many hundredths of the box's depth in, not just behind the box's edge, where there is no wall.
	stone = { ChristStatue = { power = 180 }, GoldenStatue = { power = 190 }, Mausoleum = { power = 190, deep = 40 }, Church = { power = 55 }, Palace = { power = 70 },
		Ziggurat = { out = 2200, height = 40, deep = 20, reach = 9500 }, CrystalCathedral = { out = 1500, height = 55, reach = 8000 } },	-- (its faces lean away: farther out, aimed lower)
	-- ruins, old forts and museums are lit for drama too, but from below only, so that they darken toward the top, by cones
	-- that lean against their walls, each quite unlike the next
	old = { reach = 135, power = 150, vary = 30, cone = 100, lean = 20, yard = 70 },
	-- FEWER LAMPS ("Light detail: Low"; SHAPE.detail, further down). `time`: ms the change takes.
	-- At the walls: a part of a building whose long and short side have `two` lamps together or fewer keeps two, at
	-- opposite corners; a far lamp is `wide` hundredths of a near one, or `cover` hundredths of the wall it has to
	-- light if that is more, but never over `most`; two of them are no nearer than `between`. `power`: its strength,
	-- in hundredths of the near lamp's. On open ground with `yard_from` lamps or more every other one stays, `yard`
	-- hundredths as wide. `alone`: how much of the weakening for a neighbor's lamps (share_light) is taken back.
	lod = { time = 800, two = 3, wide = 125, cover = 100, most = 2800, between = 600, power = 100,
		yard = 140, yard_from = 6, alone = 70 },
}
local function old_site(class)
	if class == "ColonialFort" then return true end
	local def = g_Classes[class]
	return STAFFED[class] or def and def.IsKindOf and (def:IsKindOf("Museum") or def:IsKindOf("ExcavationSite")) or false
end
-- What kind of ornament a class is, if it is one: "statue", "water", "green" or "other" (the army's props).
function SHAPE.ornament(class)
	local def = g_Classes[class]
	if not def or not def.IsKindOf then return false end
	if class == "CityPark" then return "green" end
	if not def:IsKindOf("BeautyObject") then return false end
	if def:IsKindOf("Statues") or string.find(class, "Statue", 1, true) then return "statue" end
	if def:IsKindOf("Fountains") then return "water" end
	if def:IsKindOf("Gardens") or string.find(class, "Garden", 1, true) or string.find(class, "Trees", 1, true) then return "green" end
	return "other"
end
-- THE TALL MODERN ONES are a show as monuments are, whatever the game files them under (the glass pyramid is housing to
-- it). (The owner, 2027-01-01: "Keep the same dramatic looking lighting for tall structures like the space needle or the
-- ferris wheel".) Floodlights at the foot, darker toward the top.
SHAPE.towers = { Ziggurat = "slope", BabelTower = "crown", SkyscraperOffice = "crown", BankModern = "crown", SkyscraperHotel = "crown",
	SkyscraperHotelModern = "crown", CrystalCathedral = "crown" }
-- Their glass takes little light from a lamp at the foot, so the upright ones have rings of floodlights higher as well, as
-- the space needle has: one `from` cm up and one `every` cm above that, `out` cm from the wall, each aimed `rise` cm higher
-- up its wall, a `less` weaker ring by ring so that a very tall one still darkens toward the top.
-- A tower far taller than that throws farther (`tall`, `far`), and since it grows thinner as it goes up, each ring aims
-- `taper` cm farther in than the one below.
SHAPE.crown = { from = 3500, every = 5500, out = 1500, rise = 4500, reach = 6000, cone = 60, part = 200, less = 25,
	tall = 15000, far = 9000, taper = 450 }
function SHAPE.crown.add(class, boxes, places)
	local C, o = SHAPE.crown, boxes[1]
	if SHAPE.towers[class] ~= "crown" or not o then return end
	local walls = { { o.x, o.y, o.ux, o.uy, o.u, -o.vx, -o.vy, o.v }, { o.x + o.vx, o.y + o.vy, o.ux, o.uy, o.u, o.vx, o.vy, o.v },
		{ o.x, o.y, o.vx, o.vy, o.v, -o.ux, -o.uy, o.u }, { o.x + o.ux, o.y + o.uy, o.vx, o.vy, o.v, o.ux, o.uy, o.u } }
	local up, level = C.from, 0
	-- (under a roof that hangs out over its walls they aim lower and are weaker: its underside glared white)
	local D = SHAPE.decks[class]
	local below, full = o.h - (D and D.clear or 300), D and D.under or C.part
	while up < o.h - 2500 do
		for _, w in ipairs(walls) do
			local n = Clamp((w[5] + 1500) / 3000, 1, 3)
			local into = Min(w[8] / 2, 600 + C.taper * level)
			for k = 1, n do
				local wx, wy = w[1] + w[3] * (2 * k - 1) / (2 * n), w[2] + w[4] * (2 * k - 1) / (2 * n)
				places[#places + 1] = { x = wx + w[6] * C.out / w[8], y = wy + w[7] * C.out / w[8], up = up, high = true, fixed = true,
					flood = true, reach = o.h > C.tall and C.far or C.reach, part = full - C.less * level, tint = SHAPE.floods[4],
					beam = { aim = { wx - w[6] * into / w[8], wy - w[7] * into / w[8], Min(up + C.rise, below) }, cone = C.cone } }
			end
		end
		up, level = up + C.every, level + 1
	end
end
-- A ROOF PEOPLE SIT ON has lamps beyond both its long edges, each shining flat across to the other side, every other one
-- from the other edge. (The owner, 2027-01-01: "the tall hotel with a pool needs lights shining horizontally across each
-- other on the roof".) Beyond the edges, because a lamp standing on the deck left a round pool under itself. In the
-- model's own cm: `up` a few meters over the deck, `x0` and `x1` out past the two edges, `ys` along them.
SHAPE.decks = { SkyscraperHotelModern = { up = 7700, x0 = -4600, x1 = 4400, ys = { -2800, -900, 900, 2800 },
	reach = 8000, part = 85, pitch = 88, cone = 60, under = 70, clear = 2500 } }
function SHAPE.decks.add(class, places)
	local D = SHAPE.decks[class]
	if type(D) ~= "table" or not many() then return end
	for i, y in ipairs(D.ys) do
		local from, toward = i % 2 == 1 and D.x0 or D.x1, i % 2 == 1 and 1000 or -1000
		places[#places + 1] = { x = from, y = y, up = D.up, high = true, fixed = true, reach = D.reach, part = D.part,
			color = RGB(255, 204, 150), beam = { pitch = D.pitch, cone = D.cone, x = toward, y = 0 } }
	end
end
-- How much of the wash a building gets, in hundredths. `top`: how high the tallest part of it is.
function SHAPE.show(class, top)
	if old_site(class) then return 0 end	-- (their own way)
	local def = g_Classes[class]
	if SHAPE.towers[class] or LIT_TOO[class] or def and def.category == "Landmarks" and top >= 1000 then return 100 end
	return def and LIT_KINDS[def.category] and top >= SHAPE.drama.tall and SHAPE.drama.sight or 0
end
-- The wash, worked out from the boxes a building is made of: the same rule at each of its four sides.
function SHAPE.wash(boxes, out, much)
	local x0, x1, y0, y1 = 1000000, -1000000, 1000000, -1000000
	for _, o in ipairs(boxes) do
		for _, c in ipairs{ { o.x, o.y }, { o.x + o.ux, o.y + o.uy }, { o.x + o.vx, o.y + o.vy }, { o.x + o.ux + o.vx, o.y + o.uy + o.vy } } do
			x0, x1, y0, y1 = Min(x0, c[1]), Max(x1, c[1]), Min(y0, c[2]), Max(y1, c[2])
		end
	end
	local top, d = boxes[1].h, SHAPE.drama
	local away = Clamp(top / 2, d.near, d.far)
	local into = Clamp(Min(x1 - x0, y1 - y0) / 6, 100, 600)	-- (they aim a little way in from the wall)
	local height = top * d.height / 100
	-- half as far again as the top is: it gets there, and no further (longer ones lit the whole square and the next street)
	local reach = Clamp(point(away + into, 0, top):Len() * 3 / 2, 1500, 7500)
	local function side(nx, ny, from, to, wall)	-- (nx, ny: the way out of this side)
		local n = Clamp((to - from + d.every / 2) / d.every, 1, much == 100 and 2 or 1)
		for i = 1, n do
			local along = from + (to - from) * (2 * i - 1) / (2 * n)
			local wx, wy = nx ~= 0 and wall or along, ny ~= 0 and wall or along
			out[#out + 1] = { x = wx + nx * away, y = wy + ny * away, up = 40, reach = reach, part = d.power * much / 100,
				high = true, fixed = true, wash = true, beam = { aim = { wx - nx * into, wy - ny * into, height }, cone = d.cone } }
		end
	end
	side(1, 0, y0, y1, x1) side(-1, 0, y0, y1, x0) side(0, 1, x0, x1, y1) side(0, -1, x0, x1, y0)
end
G.wash, G.show = SHAPE.wash, SHAPE.show	-- (for the tests)
local function roll(p, salt) return (abs(p:x()) / 100 * 7 + abs(p:y()) / 100 * 13 + salt * 31) % 97 end	-- (by the spot: the same every night)
local function more_or_less(n, much) return much > 0 and n % (2 * much + 1) - much or 0 end
local measured = setmetatable({}, { __mode = "k" })
local function measure(places)	-- how far each lamp is from the next one of its building at about its height
	if measured[places] then return end
	for _, p in ipairs(places) do
		if p.x and not p.gap then
			local gap = 100000
			for _, q in ipairs(places) do
				if q ~= p and q.x and not q.glow and abs((q.up or 0) - (p.up or 0)) < 900 then gap = Min(gap, point(q.x - p.x, q.y - p.y):Len()) end
			end
			p.gap = gap
		end
	end
	measured[places] = true
end
-- reach, strength (in hundredths) and height (cm up or down) of the lamp at `place`, standing at `at` on the map
local function shaped(bld, place, at)
	local one = roll(at, 1)
	if place.fixed then return place.reach, place.part or 100, 0 end	-- (placed and measured by hand)
	local old = old_site(bld.class)
	local apart = Clamp((place.gap or place.reach * 6 / 10) * 100 / place.reach, 20, 100) - 20	-- (0 to 80)
	local reach = place.reach * (SHAPE.reach_close + (SHAPE.reach_apart - SHAPE.reach_close) * apart / 80) / 100
	local power = (place.part or 100) * (SHAPE.power_close + (SHAPE.power_apart - SHAPE.power_close) * apart / 80) / 100
	reach = reach * (100 + more_or_less(roll(bld:GetPos(), 3), SHAPE.house)) / 100
	reach = reach * (100 + more_or_less(one, old and SHAPE.old.vary or SHAPE.reach)) / 100
	power = power * (100 + more_or_less(one * 29 % 97, old and SHAPE.old.vary or SHAPE.power)) / 100
	if old then reach, power = reach * SHAPE.old.reach / 100, power * SHAPE.old.power / 100 end
	local n, up = one * 53 % 97, 0
	if place.high then up = more_or_less(n, SHAPE.tower)
	elseif place.dry then up = more_or_less(n, SHAPE.open)
	elseif not place.door and not place.level then up = -(n % (SHAPE.foot + 1)) end
	return reach, power, up
end
G.SHAPE, G.shaped, G.measure = SHAPE, shaped, measure	-- (for the tests)
-- Old bulbs: no two quite the same color, some of them weaker than others. A few places have a tint of their own, a faint one.
-- (Warm, a third of the way from the first colors toward white: those made the city look yellow to the user, 2026-12-30.)
local BULBS = { RGB(255, 206, 152), RGB(255, 196, 138), RGB(255, 214, 168), RGB(250, 200, 146), RGB(238, 216, 190) }
local LAMP_COLORS = { Nightclub = RGB(228, 150, 186), Cabaret = RGB(255, 150, 118), Casino = RGB(255, 188, 86), CosmicPin = RGB(255, 196, 132),
	AquaPark = RGB(196, 212, 186), Pool = RGB(196, 212, 186), RollerCoaster = RGB(255, 164, 104), FerrisWheel = RGB(255, 162, 122) }
-- Where buildings stand close together: a lamp that would come within SAME of a neighbor's lamp is left out, that one lights
-- both walls. Within CLOSE, both are weaker, down to a little over half.
local SAME, CLOSE = 500, 1400
local TALL, STANDARD = 2600, 1800	-- (apartment houses are 13 to 19 m high)
-- The runway of both airports lies along the building's own y axis (airport_trajectory.lua: planes land toward y = 2420
-- and take off from y = 6838, both at about x = 1340), and its ground plate goes from y = -7500 to 7721 and up to x = 2135.
local RUNWAYS = { Airport = true, AirportModern = true }
local RUNWAY = { x = 1340, half = 700, from = -7000, to = 7000, pairs = 8, up = 500, reach = 2600, part = 40,	-- (higher, they leave no dots)

	white = RGB(225, 235, 255), first = RGB(120, 255, 150), last = RGB(255, 90, 80) }	-- green where they come in, red at the end, as on real ones
local lamps = { strength = false, all = false, lit = {}, count = 0, errors = 0, hold = false, fewer = true, seen = {} }
G.lamps = lamps	-- (for the tests)

local function lamps_off(entry)
	for i = 1, #entry.lamps do
		if IsValid(entry.lamps[i]) then DoneObject(entry.lamps[i]) end
	end
	lamps.count = lamps.count - #entry.lamps + (entry.extra or 0)
	entry.extra = 0
	entry.lamps, entry.own, entry.part, entry.share, entry.left_out, entry.place = {}, {}, {}, {}, {}, {}
	entry.at, entry.reach, entry.far_at, entry.hid = {}, {}, nil, false
end
-- What flies is lit from below, as if by the city: a lamp hung under each balloon, blimp, plane and helicopter. It is
-- fixed to the thing, so it goes where the thing goes. On the ground it is out. Never saved (all_lamps_off).
local FLY = { classes = { "BaseBalloon", "Airplane", "Helicopter" }, color = RGB(255, 198, 138), lit = {},
	strength = 110, balloon = 220 }	-- (a balloon's cloth is a long way up and takes twice as much; a blimp washes out with it)
G.flyers = FLY
-- WHAT FLOATS has its own lamps, which travel with it (the owner: "any water vehicles", and nobody should dance on a
-- dark liner): warm ones over the deck and faint wide ones off both sides for the hull. Places are {x, y, z, reach,
-- strength in hundredths}, in cm from the ship's middle at the waterline, x toward the bow.
SHAPE.float = { lit = {}, classes = { "Ship", "LuxuryLiner" },
	-- (the liner's decks: the dance floor aft 11 m up, the fore deck 5 m. The five over them light the people there; at
	-- 80, 86, 60, 80 and 66 the decks were dim at the middle brightness. The owner, 2027-01-01: "The ship needs a bit of
	-- overhead light, or just a light shining across people on the deck".)
	LuxuryLiner = { { -3100, 0, 1550, 1200, 135 }, { -2000, 0, 1600, 1300, 145 }, { 0, 0, 2800, 1400, 95 }, { 1800, 0, 950, 1200, 135 }, { 2800, 0, 900, 1000, 110 },
		{ -3000, 1200, 600, 1700, 53 }, { -1000, 1200, 600, 1700, 53 }, { 1000, 1200, 600, 1700, 53 }, { 2800, 1100, 500, 1500, 53 },
		{ -3000, -1200, 600, 1700, 53 }, { -1000, -1200, 600, 1700, 53 }, { 1000, -1200, 600, 1700, 53 }, { 2800, -1100, 500, 1500, 53 } } }
-- Any other ship, by its size.
function SHAPE.float.places(box)
	local long, wide, top = box:sizex(), box:sizey() / 2, box:maxz()
	local mid = box:minx() + long / 2
	local n, list = Clamp((long + 900) / 2000, 1, 3), {}
	for i = 1, n do
		local x = mid + long * (2 * i - n - 1) / (2 * n + 1)
		list[#list + 1] = { x, 0, Clamp(top + 200, 180, 2100), Clamp(Max(long * 2 / (n + 1), top * 2), 450, 3000), long > 1500 and 110 or 70 }	-- (above the cargo and the cabins)
		if long > 1500 then
			list[#list + 1] = { x, wide + 300, Clamp(top / 3, 150, 450), Clamp(wide * 2, 800, 1500), 70 }
			list[#list + 1] = { x, -wide - 300, Clamp(top / 3, 150, 450), Clamp(wide * 2, 800, 1500), 70 }
		end
	end
	return list
end
function SHAPE.float.off(ship)
	for _, l in ipairs(ship) do
		if IsValid(l) then DoneObject(l) end
	end
end
function SHAPE.float.tick()	-- once a second: what is afloat
	local F = SHAPE.float
	for _, class in ipairs(F.classes) do
		for _, thing in ipairs(g_Classes[class] and GetObjects{ classes = class, area = "realm" } or {}) do
			if IsValid(thing) and thing:GetPos() ~= InvalidPos() and not F.lit[thing] then
				local entity = thing:GetEntity()
				local box = entity ~= "" and GetEntityBoundingBox(entity)
				local places = F[entity] or box and F.places(box)
				if places then
					local ship = { at = places }
					for i, p in ipairs(places) do
						local l = PlaceObject("PointLight")
						l:SetFlags(const.gofAlwaysRenderable)
						l:SetShadow(false)
						l:SetShadowRadius(LAMP_MARK)
						l:SetSpecular(false)
						l:SetColor(FLY.color)
						l:SetIntensity(0)
						l:SetRadius{ from = 0, to = p[4] }
						ship[i] = l
					end
					F.lit[thing] = ship
				end
			end
		end
	end
end
local function flyers_off()
	for _, ship in pairs(SHAPE.float.lit) do SHAPE.float.off(ship) end
	SHAPE.float.lit = {}
	for _, one in pairs(FLY.lit) do if IsValid(one.l) then DoneObject(one.l) end end
	FLY.lit = {}
end
local function all_lamps_off()
	for bld, entry in pairs(lamps.lit) do pcall(lamps_off, entry) end
	lamps.lit, lamps.count, lamps.seen = {}, 0, {}
	pcall(flyers_off)
end
G.all_lamps_off = all_lamps_off	-- (for the tests)

-- No save may hold a lamp or a headlight. The game says when it is about to write one and when it is done, whatever came of
-- it (ExecuteSaveGame, UI/uiSaveGameDlg.lua): in between, all lights are out. Should the second word never come, the end of
-- the "Saving" screen will do.
function OnMsg.Presave()
	lamps.hold = RealTime()
	pcall(all_lamps_off)
	pcall(G.all_beams_off)
end
local function save_done()
	if not lamps.hold then return end
	lamps.hold, lamps.back, lamps.next = false, true, nil	-- after a save they are simply there again
end
function OnMsg.Postsave() save_done() end
local function saving()
	if lamps.hold and RealTime() - lamps.hold > 30000 and not GetDialog("idSaveGameScreen") and not IsGameSaving() then save_done() end
	return lamps.hold and true or IsGameSaving()
end

-- The engine's own settings for lights, put back once neither the lamps nor the headlights need them.
local function light_settings(on, room)
	if on then
		if not G.lights_before then G.lights_before = { hr.EnableDeferredLight, hr.MaxLights } end
		if hr.EnableDeferredLight ~= 1 then hr.EnableDeferredLight = 1 end	-- (the avatar's office switches it off when it closes)
		if room and hr.MaxLights < room then hr.MaxLights = room end
	elseif G.lights_before and not lamps.strength and not (G.heads and G.heads.on) then
		hr.EnableDeferredLight, hr.MaxLights = G.lights_before[1], G.lights_before[2]
		G.lights_before = nil
	end
end

-- The parts a building is made of: the boxes its scaffolding is put up in, the tallest first. A box is three corners a, b
-- and c on the ground, c between the other two; the height is c's (Building.lua, PlaceScaffoldings).
local function read_boxes(corners)
	local boxes = {}
	for i = 1, #corners - 2, 3 do
		local a, b, c = corners[i], corners[i + 1], corners[i + 2]
		local one = { x = c:x(), y = c:y(), ux = a:x() - c:x(), uy = a:y() - c:y(), vx = b:x() - c:x(), vy = b:y() - c:y(), h = c:z() or 0 }
		one.u, one.v = point(one.ux, one.uy):Len(), point(one.vx, one.vy):Len()
		if one.u >= 200 and one.v >= 200 then boxes[#boxes + 1] = one end
	end
	return boxes
end
local function ground_of(entity, state)	-- the ground it is built on, one box without a height
	return read_boxes(GetSurfacesAsBoxes(entity, state, EntitySurfaces.Build) or {})[1]
end
local function parts_of(entity, state)
	local boxes = {}
	for _, one in ipairs(read_boxes(GetSurfacesAsBoxes(entity, state, EntitySurfaces.ScafHeight) or {})) do
		if one.h >= 300 then boxes[#boxes + 1] = one end
	end
	if #boxes == 0 then	-- a few have no scaffolding (the old fort): their ground, as high as the whole thing is
		local all, ground = GetEntityBoundingBox(entity), ground_of(entity, state)
		local h = all and all:sizez() or 0
		if ground and h >= 300 then
			ground.h = h
			boxes[1] = ground
		end
	end
	table.sort(boxes, function(p, q) return p.h > q.h end)
	return boxes
end
local function within(o, x, y, more)	-- is this spot inside the box, made larger by `more` on every side
	local dx, dy = x - o.x, y - o.y
	local pu, pv = (dx * o.ux + dy * o.uy) / o.u, (dx * o.vx + dy * o.vy) / o.v
	return pu > -more and pu < o.u + more and pv > -more and pv < o.v + more
end
-- A monument's floodlights (SHAPE.drama.up, above), worked out from the boxes it is made of: the same rule at every wall.
function SHAPE.uplights(boxes, out, class)
	local U, first, stone = SHAPE.drama.up, #out + 1, SHAPE.stone[class]
	local deep, much = stone and stone.deep, stone and stone.power or 100
	for bi, o in ipairs(boxes) do
		-- its four walls: where each starts, the way along it and how long it is, the way out of it and how deep the box is behind it
		local walls = { { o.x, o.y, o.ux, o.uy, o.u, -o.vx, -o.vy, o.v }, { o.x + o.vx, o.y + o.vy, o.ux, o.uy, o.u, o.vx, o.vy, o.v },
			{ o.x, o.y, o.vx, o.vy, o.v, -o.ux, -o.uy, o.u }, { o.x + o.ux, o.y + o.uy, o.vx, o.vy, o.v, o.ux, o.uy, o.u } }
		for wi, w in ipairs(o.h >= U.low and walls or {}) do
			local n = Clamp((w[5] + U.every / 2) / U.every, 1, U.most)
			for k = 1, n do
				local wx, wy = w[1] + w[3] * (2 * k - 1) / (2 * n), w[2] + w[4] * (2 * k - 1) / (2 * n)
				-- what it stands on: the ground, or the roof of a lower part before this wall. Behind a part about as high, there is no wall to light.
				local base, free = 0, true
				local px, py = wx + w[6] * U.near / w[8], wy + w[7] * U.near / w[8]
				for _, b in ipairs(boxes) do
					if b ~= o and within(b, px, py, 0) then
						if b.h > o.h - U.rise then free = false else base = Max(base, b.h) end
					end
				end
				local tall = o.h - base
				local away = stone and stone.out or Clamp(tall * U.out / 100, U.near, U.far)
				local x, y = wx + w[6] * away / w[8], wy + w[7] * away / w[8]
				for i = first, #out do	-- (two parts side by side: one floodlight where their walls meet)
					free = free and not (abs(out[i].x - x) + abs(out[i].y - y) < U.every / 2 and abs(out[i].up - base) < 400)
				end
				if free and #out - first + 1 < U.all then
					local chance = (bi * 31 + wi * 17 + k * 53 + abs(x) / 10 + abs(y) / 10 * 3) % 97
					-- (a part much higher than it is wide is a tower or a statue, often far thinner than its box: at its middle)
					local into = o.u < tall / 2 and o.v < tall / 2 and w[8] / 2 or deep and w[8] * deep / 100 or Min(w[8] / 2, tall * U.into / 100)
					out[#out + 1] = { x = x, y = y, up = base + 30, high = true, fixed = true, flood = true,
						reach = stone and stone.reach or Clamp(tall * U.reach / 100 * (100 + more_or_less(chance, U.vary_reach)) / 100, 700, 6000),
						part = U.power * (100 + more_or_less(chance * 29 % 97, U.vary)) / 100 * much / 100,
						tint = SHAPE.floods[chance % #SHAPE.floods + 1],
						beam = { aim = { wx - w[6] * into / w[8], wy - w[7] * into / w[8], base + tall * (stone and stone.height or U.height) / 100 }, cone = U.cone } }
				end
			end
		end
	end
end
G.uplights = SHAPE.uplights	-- (for the tests)

-- The way from a lamp at the foot of a wall into the wall (the building's own directions): square to the wall it stands
-- before, and on the slant at a corner. Nothing if it stands before none.
function SHAPE.inward(boxes, x, y)
	for _, o in ipairs(boxes) do
		local dx, dy = x - o.x, y - o.y
		local pu, pv = (dx * o.ux + dy * o.uy) / o.u, (dx * o.vx + dy * o.vy) / o.v
		if within(o, x, y, 450) then
			local su, sv = pu < 0 and 1 or pu > o.u and -1 or 0, pv < 0 and 1 or pv > o.v and -1 or 0
			local tx, ty = su * o.ux * 100 / o.u + sv * o.vx * 100 / o.v, su * o.uy * 100 / o.u + sv * o.vy * 100 / o.v
			if tx ~= 0 or ty ~= 0 then return tx * 10, ty * 10 end
		end
	end
end
-- The tipped lamps go up above people's heads.
function SHAPE.raise(places)
	for i = 1, #places do
		local p = places[i]
		if p.beam and p.beam.soft then p.up, p.level = SHAPE.aimed.up, true end
	end
end
-- And the building gets its one soft lamp, before the middle of its front (+x), if it has any tipped lamps.
function SHAPE.glow(places)
	local A, front, sum, n = SHAPE.aimed, false, 0, 0
	for i = 1, #places do
		local p = places[i]
		if p.beam and p.beam.soft and p.x then
			front, sum, n = Max(front or p.x, p.x), sum + p.y, n + 1
		end
	end
	if A.glow > 0 and n > 0 then
		places[#places + 1] = { x = front + A.out, y = sum / n, up = A.high, level = true, reach = A.wide, part = A.glow, glow = true, far = false }
	end
end
-- How many of these are faint all-round ones: they do not count toward the most lamps in the city.
function SHAPE.faint(places)
	local n = 0
	for i = 1, #places do n = n + (places[i].glow and 1 or 0) end
	return n
end
-- Where the lamps at the foot of the walls go: { x, y, reach } from the building's middle, as it stands before it is turned.
local function lamp_places(entity, state, round)	-- round: a lamp at every wall, however small the building
	local boxes, places = parts_of(entity, state), {}
	local apart = round and SHAPE.between or 400
	local function add(of, x, y, reach)
		for i = 1, #boxes do	-- not inside another part of the building
			if boxes[i] ~= of and within(boxes[i], x, y, 50) then return end
		end
		for i = 1, #places do	-- nor next to another lamp
			if abs(places[i].x - x) < apart and abs(places[i].y - y) < apart then return end
		end
		places[#places + 1] = { x = x, y = y, reach = reach }
	end
	for i = 1, #boxes do
		local o = boxes[i]
		local out = Clamp(o.h / 6, 150, 400)	-- how far from the wall
		local reach = Clamp(o.h * 9 / 10, 700, o.h >= TALL and 1900 or 2340)	-- (above that, tower_places)
		local oux, ouy, ovx, ovy = o.ux * out / o.u, o.uy * out / o.u, o.vx * out / o.v, o.vy * out / o.v
		if o.u + o.v < 1600 and not round then	-- small: two lamps at opposite corners reach all four walls
			add(o, o.x - oux - ovx, o.y - ouy - ovy, reach)
			add(o, o.x + o.ux + o.vx + oux + ovx, o.y + o.uy + o.vy + ouy + ovy, reach)
		else
			local step = Clamp(o.h, 900, 2000)
			local n = Clamp((o.u + step / 2) / step, 1, 3)
			for k = 1, n do
				local x, y = o.x + o.ux * (2 * k - 1) / (2 * n), o.y + o.uy * (2 * k - 1) / (2 * n)
				add(o, x - ovx, y - ovy, reach)
				add(o, x + o.vx + ovx, y + o.vy + ovy, reach)
			end
			n = Clamp((o.v + step / 2) / step, 1, 3)
			for k = 1, n do
				local x, y = o.x + o.vx * (2 * k - 1) / (2 * n), o.y + o.vy * (2 * k - 1) / (2 * n)
				add(o, x - oux, y - ouy, reach)
				add(o, x + o.ux + oux, y + o.uy + ouy, reach)
			end
		end
	end
	return places
end
-- `most` of them, as far from each other as they can be, and each reaching a little farther than it would among more.
local function spread(places, most)
	if #places <= most then return places end
	local some, free = {}, {}
	for i = 1, #places do free[i] = 1000000 end	-- how far each is from the nearest one taken
	local take = 1
	for n = 1, most do
		local p = places[take]
		some[n] = { x = p.x, y = p.y, reach = p.reach * 5 / 4 }
		take = 1
		for i = 1, #places do
			free[i] = Min(free[i], point(places[i].x - p.x, places[i].y - p.y):Len())
			if free[i] > free[take] then take = i end
		end
	end
	return some
end
G.spread = spread	-- (for the tests)
G.lamp_places = lamp_places	-- (for the tests)

-- Higher up at a tall building: lamps on one to five levels, some meters away from the walls. Towers that would need more
-- than five have them farther apart, and each reaches farther. Around a tower two on each level are enough, at opposite corners, and at the other two on the next level.
local function tower_places(boxes, most, round)
	local places = {}
	for i = 1, #boxes do
		local o = boxes[i]
		local levels, long = Clamp(o.h / STANDARD, 1, 5), Max(o.u, o.v)	-- (one ring for each height of an apartment)
		local n = long < 3000 and (round and 2 or 1) or Clamp(long / 2500, 2, 4)	-- for each long side (a thin tower: diagonals)
		local left = most - #places
		while n > 1 and 2 * n * levels > left do n = n - 1 end
		while levels > 1 and 2 * n * levels > left do levels = levels - 1 end
		if o.h < TALL or 2 * n * levels > left then break end
		local rise = o.h / (levels + 1)
		local out = Clamp(rise / 3, 500, 1200)
		local oux, ouy, ovx, ovy = o.ux * out / o.u, o.uy * out / o.u, o.vx * out / o.v, o.vy * out / o.v
		local mx, my = o.x + (o.ux + o.vx) / 2, o.y + (o.uy + o.vy) / 2
		local function add(x, y, up)
			for k = 1, #boxes do if boxes[k] ~= o and boxes[k].h > up and within(boxes[k], x, y, 100) then return end end
			-- (a tower or a statue is often much thinner than its box: the light has to get well past the middle)
			local reach = Clamp(Max(rise * 3 / 2, point(x - mx, y - my):Len() * 2), 2200, 6500)
			places[#places + 1] = { x = x, y = y, up = up, reach = reach, high = true, part = 95 - 20 * up / o.h }	-- (weaker toward the top)
		end
		for level = 1, levels do
			local up = rise * level
			for k = 1, n do
				local a, b = 2 * k - 1, 2 * n
				if long < 3000 and (level + k - 1) % 2 == 1 then
					add(o.x - oux - ovx, o.y - ouy - ovy, up)
					add(o.x + o.ux + o.vx + oux + ovx, o.y + o.uy + o.vy + ouy + ovy, up)
				elseif long < 3000 then
					add(o.x + o.ux + oux - ovx, o.y + o.uy + ouy - ovy, up)
					add(o.x + o.vx - oux + ovx, o.y + o.vy - ouy + ovy, up)
				elseif o.u >= o.v then
					add(o.x + o.ux * a / b - ovx, o.y + o.uy * a / b - ovy, up)
					add(o.x + o.ux * a / b + o.vx + ovx, o.y + o.uy * a / b + o.vy + ovy, up)
				else
					add(o.x + o.vx * a / b - oux, o.y + o.vy * a / b - ouy, up)
					add(o.x + o.vx * a / b + o.ux + oux, o.y + o.vy * a / b + o.uy + ouy, up)
				end
			end
		end
	end
	return places
end

-- Open ground: lamps in even rows, always one at each corner, more the larger the place is. A place is open when it is one
-- of the outdoor kinds, or when its buildings cover less than half of its ground.
local OUTDOORS = { ["Tourist Attractions"] = true, ["Luxury Attractions"] = true, Landmarks = true }
local OUTDOORS_TOO = { Zoo = true, SportsComplex = true, ColonialFort = true, Airport = true, AirportModern = true }
local function ground_places(ground, boxes, outdoors, most)
	local places = {}
	if not ground then return places end
	local covered, area = 0, ground.u * ground.v
	for i = 1, #boxes do covered = covered + boxes[i].u * boxes[i].v end
	if area < 4000000 or not outdoors and (covered >= area / 2 or area - covered < 5000000) then return places end
	-- a place with a wall around it (water park, pool): its lamps stand inside the wall
	local rim, wall = 250, boxes[1]
	for i = 2, #boxes do if boxes[i].u * boxes[i].v > wall.u * wall.v then wall = boxes[i] end end
	if outdoors and wall and wall.u * wall.v > area / 2 then ground, rim = wall, Min(500, wall.u / 4, wall.v / 4) end
	local step, nu, nv = 1600
	repeat
		step = step + 200
		nu, nv = Max(2, (ground.u - 2 * rim + step / 2) / step + 1), Max(2, (ground.v - 2 * rim + step / 2) / step + 1)
	until nu * nv <= Max(most, 4)
	for i = 0, nu - 1 do
		for k = 0, nv - 1 do
			local u, v = rim + (ground.u - 2 * rim) * i / (nu - 1), rim + (ground.v - 2 * rim) * k / (nv - 1)
			local x = ground.x + ground.ux * u / ground.u + ground.vx * v / ground.v
			local y = ground.y + ground.uy * u / ground.u + ground.vy * v / ground.v
			local free = true
			for b = 1, outdoors and 0 or #boxes do free = free and not within(boxes[b], x, y, 100) end
			-- (high, wide and faint, so that the light lies evenly: at the height of people's heads it left round pools on the ground)
			-- (`check`: one of the black squares of a chessboard, `grid`: how many squares there are; SHAPE.thin)
			if free then places[#places + 1] = { x = x, y = y, up = 600, reach = Clamp(step * 17 / 10, 3200, 4000), dry = true, part = 40, check = (i + k) % 2 == 0, grid = nu * nv } end
		end
	end
	return places
end
G.tower_places, G.ground_places, G.parts_of, G.ground_of, G.lamp_colors = tower_places, ground_places, parts_of, ground_of, LAMP_COLORS	-- (for the tests)

local place_cache = {}
-- A farm's fields have no walls, and on a dark night the plants went almost black. Each square that has plants gets one
-- faint lamp of moonlight's color, just above the crop when it is full grown and a little toward its farm: enough to see
-- the plants by, too little to look lit. The darker the chosen night, the more it takes. Only where the engine's list of
-- lights is long: in the short one they would take the buildings' places.
local FIELD_LIGHT = { [100] = 45, [91] = 60, [82] = 70, [78] = 76, [75] = 82 }	-- by "Night darkness" (Mod Options)
local function field_light()
	if G.field_test then return G.field_test end	-- (for the tests)
	local get = rawget(_G, "T4RulesGet")
	return FIELD_LIGHT[get and get("dark") or 100] or FIELD_LIGHT[100]
end
local crop_heights, field_at = {}, setmetatable({}, { __mode = "k" })
local function crop_height(field)	-- the tallest of the crop's looks, seedling to ripe
	local high = crop_heights[field.class]
	if not high then
		high = 100
		for _, stages in ipairs(field.plantClasses or {}) do
			for _, class in ipairs(stages) do
				local def = g_Classes[class]
				local box = GetEntityBoundingBox(def and def.entity or class)
				if box then high = Max(high, Min(box:sizez(), 700)) end
			end
		end
		crop_heights[field.class] = high
	end
	return high
end
local function field_places(field)
	if not field.plants or #field.plants == 0 then return {} end	-- (nothing is growing: no lamp, and asked again)
	local places = field_at[field]
	if not places then
		local at = field:GetPos()
		local farm = field.farm
		if farm and IsValid(farm) then
			local to = farm:GetPos()
			local far = at:Dist2D(to)
			if far > 0 then
				local step = Min(500, far / 2)
				at = point(at:x() + (to:x() - at:x()) * step / far, at:y() + (to:y() - at:y()) * step / far)
			end
		end
		places = { { at = at, up = crop_height(field) + 120, reach = 2200, color = RGB(190, 205, 230), fixed = true } }	-- (above its plants)
		field_at[field] = places
	end
	return places
end

local function is_field(class)
	local def = g_Classes[class]
	return def and def.IsKindOf and def:IsKindOf("Field") and true or false
end

-- THE GREEN AND THE ORNAMENTS one puts down to make a place pretty. The game calls them all landmarks, but most are too
-- low for wall lamps, so each kind has its own light: soft glows over greenery (a park of many gardens is lit all
-- over, faintly), a fountain lit from in the water, and small beams up a statue, which is the one worth a show.
function SHAPE.ornament_places(bld, kind)
	local entity, state = bld:GetEntity(), bld:GetState()
	local key = tostring(entity) .. " " .. tostring(state) .. " " .. kind
	if place_cache[key] then return place_cache[key] end
	local places, ground, all = {}, ground_of(entity, state), GetEntityBoundingBox(entity)
	local top = all and all:sizez() or 0
	if kind == "green" and ground then
		local nx, ny = Clamp((ground.u + 700) / 1400, 1, 3), Clamp((ground.v + 700) / 1400, 1, 3)
		for i = 1, nx do
			for j = 1, ny do
				places[#places + 1] = { x = ground.x + MulDivRound(ground.ux, 2 * i - 1, 2 * nx) + MulDivRound(ground.vx, 2 * j - 1, 2 * ny),
					y = ground.y + MulDivRound(ground.uy, 2 * i - 1, 2 * nx) + MulDivRound(ground.vy, 2 * j - 1, 2 * ny),
					up = 400, reach = 2000, part = 60, tint = RGB(226, 212, 150) }
			end
		end
	elseif kind == "water" then
		places[1] = { x = 0, y = 0, up = 60, reach = 1200, part = 60, fixed = true, tint = RGB(176, 208, 230), beam = { pitch = 180, cone = 120 } }
		places[2] = { x = 0, y = 0, up = 350, reach = 1400, part = 25, tint = RGB(190, 212, 222), far = false }	-- (far away the beam is enough)
	elseif kind == "statue" then
		-- One before and one behind, close to its foot and pointing up at its head: the light goes up it and ends a little
		-- above. (Until 2026-12-30 they stood 3.8 m away and shone across at its middle, stronger. A lamp casts no shadow,
		-- so that light went through the statue and onto the walls behind it, and from the street both glared white.)
		local away = Clamp(top / 2, 150, 500)
		for _, side in ipairs{ 1, -1 } do
			places[#places + 1] = { x = side * away, y = side * away / 2, up = 30, reach = Clamp(top * 17 / 10, 600, 2600), part = side > 0 and 50 or 28, high = true, fixed = true,
				beam = { aim = { 0, 0, Max(top * 9 / 10, 200) }, cone = 55 } }
		end
	end
	place_cache[key] = places
	return places
end

-- THE APARTMENT HOUSES WITH LIT WINDOWS. Where the glow picture is in the game folder (their windows then shine by
-- themselves), such a house has four lamps in place of its ring: one up each wall without much on it, and one box above
-- its foot with an oval mask, a little larger than the house, for the ground and the people who walk by.
SHAPE.flats = { Apartment_01 = true, Apartment_02 = true, Apartment_03 = true, Apartment_04 = true,
	glow = "textures/74340000000000000000000000000009.dds", mask = "textures/LightMasks/t4oval.tga",
	out = 450, wall_part = 55, lean = 22, cone = 110, wall = RGB(255, 190, 120), yard = RGB(255, 196, 130), box_part = 20, box_up = 450, box_deep = 700, box_wide = 150 }
function SHAPE.flats.on()
	local F = SHAPE.flats
	if F.found == nil then
		local exists = (rawget(_G, "io") or {}).exists
		F.found = exists and exists(F.glow) and exists(F.mask) and true or false
	end
	return F.found
end
function SHAPE.flats.places(bld)
	local F = SHAPE.flats
	local key = "flats " .. tostring(bld:GetEntity())
	if not place_cache[key] then
		local box = GetEntityBoundingBox(bld:GetEntity())
		local top, reach = box:sizez(), Min(box:sizez() * 13 / 10, 3000)
		local places = {}
		-- { a point on the wall, the way out of it }
		for _, w in ipairs{ { 0, box:maxy(), 0, 1 }, { 0, box:miny(), 0, -1 }, { box:minx(), 0, -1, 0 } } do
			places[#places + 1] = { x = w[1] + w[3] * F.out, y = w[2] + w[4] * F.out, up = -50, reach = reach, part = F.wall_part, fixed = true, color = F.wall,
				beam = { pitch = 180 - F.lean, cone = F.cone, x = -w[3] * 1000, y = -w[4] * 1000 } }
		end
		places[#places + 1] = { x = 0, y = 0, up = F.box_up, reach = top, part = F.box_part, fixed = true, color = F.yard,
			box = { Min(box:sizex() * F.box_wide / 100, 5000), Min(box:sizey() * F.box_wide / 100, 5000), F.box_deep } }
		place_cache[key] = places
	end
	return place_cache[key]
end

-- DRAB WORKS: factories, mines, farm buildings and power plants have two lamps each, just above head height, on two
-- opposite sides. (The owner, 2026-12-30: "Drab buildings that are not dwellings can do with little light ... one bright
-- lamp just above ped level shining up the building, or maybe two lights on the whole thing".) The docks stay as they
-- are: the owner likes them lit.
SHAPE.drab = { ElectricPowerPlant = true, NuclearPowerPlant = true, up = 250, part = 160,
	Industry = true, ["Farms & Mines"] = true }
function SHAPE.drab.is(class)
	local def = g_Classes[class]
	return class ~= "Dock" and class ~= "Docks" and (SHAPE.drab[class] == true or def and SHAPE.drab[def.category] == true) or false
end
function SHAPE.drab.places(bld)
	local D, F = SHAPE.drab, SHAPE.flats
	local key = "drab " .. tostring(bld:GetEntity())
	if not place_cache[key] then
		local box = GetEntityBoundingBox(bld:GetEntity())
		if not box then return end	-- (no model to measure: lamps as any building has)
		local def = g_Classes[bld.class]
		local works = def and def.category == "Industry"
		local reach = works and Clamp(box:sizez() * 17 / 10, 2200, 3500) or Clamp(box:sizez() * 13 / 10, 900, 3000)
		local places = {}
		-- (a factory has lamps at its front and back too, and two on a side that is long: the owner, 2027-01-01, "rum
		-- distilleries seem unlit")
		local function along(from, to) return works and to - from >= 5500 and { from + (to - from) / 4, to - (to - from) / 4 } or { (from + to) / 2 } end
		for _, side in ipairs{ { box:maxy(), 1 }, { box:miny(), -1 } } do
			for _, x in ipairs(along(box:minx(), box:maxx())) do
				places[#places + 1] = { x = x, y = side[1] + side[2] * F.out, up = D.up, reach = reach, part = D.part, fixed = true,
					color = F.wall, beam = { pitch = 180 - F.lean, cone = F.cone, x = 0, y = -side[2] * 1000 } }
			end
		end
		for _, side in ipairs(works and { { box:maxx(), 1 }, { box:minx(), -1 } } or {}) do
			for _, y in ipairs(along(box:miny(), box:maxy())) do
				places[#places + 1] = { x = side[1] + side[2] * F.out, y = y, up = D.up, reach = reach, part = D.part, fixed = true,
					color = F.wall, beam = { pitch = 180 - F.lean, cone = F.cone, x = -side[2] * 1000, y = 0 } }
			end
		end
		place_cache[key] = places
	end
	return place_cache[key]
end

-- OPEN PLACES with pools and yards: the lamps at their walls face outward, so what lies within stayed dark. (The owner,
-- 2026-12-30: "high light detail isn't lighting the buildings that have like pools and are open. I want those attractions
-- lit.") A few high, wide, faint lamps over the middle, in rows, at every detail.
SHAPE.courts = { Pool = true, Spa = true, Hotel = true, LuxuryHotel = true, BeachSite = true, BeachVilla = true,
	EthnicEnclave = true, CocktailBar = true, ColonialMuseum = true, up = 800, part = 30, apart = 1800 }
function SHAPE.court(places, ground)
	local C = SHAPE.courts
	if not ground then return end
	local nu, nv = Clamp(ground.u / C.apart + 1, 1, 3), Clamp(ground.v / C.apart + 1, 1, 3)
	local reach = Clamp(Max(ground.u / nu, ground.v / nv) * 17 / 10, 2200, 3400)
	for i = 0, nu - 1 do
		for k = 0, nv - 1 do
			local u, v = ground.u * (2 * i + 1) / (2 * nu), ground.v * (2 * k + 1) / (2 * nv)
			places[#places + 1] = { x = ground.x + ground.ux * u / ground.u + ground.vx * v / ground.v,
				y = ground.y + ground.uy * u / ground.u + ground.vy * v / ground.v,
				up = C.up, reach = reach, part = C.part, fixed = true, court = true, color = RGB(255, 196, 130) }
		end
	end
end

-- THE SPACE NEEDLE (the game's CosmicPin) is lit from below, as a New York tower is, and darkens toward its top. (The
-- owner: "Lit up like a star trek set. I wanted something with light pointing upward.") Four cones on the round house at
-- its foot point up the shaft; a faint lamp at each wall of that house; nothing else. Its windows are the game's own.
SHAPE.needle = { CosmicPin = true, up = 500, out = 30, cone = 46, aim = 45, reach = 82, part = 240, foot = 60,
	top = { out = 1700, up = 66, aim = 85, cone = 54, reach = 3200, part = 200 } }
function SHAPE.needle.places(boxes, foot)
	local N, o, places = SHAPE.needle, boxes[1], {}
	if not o then return end
	for i = 2, #boxes do if boxes[i].h > o.h then o = boxes[i] end end
	local x, y = o.x + (o.ux + o.vx) / 2, o.y + (o.uy + o.vy) / 2
	local away, tall = Max(o.u, o.v) * N.out / 100, o.h - N.up
	for _, way in ipairs{ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		places[#places + 1] = { x = x + way[1] * away, y = y + way[2] * away, up = N.up, high = true, fixed = true, flood = true,
			reach = Clamp(tall * N.reach / 100, 900, 6000), part = N.part, tint = SHAPE.floods[2],
			beam = { aim = { x, y, N.up + tall * N.aim / 100 }, cone = N.cone } }
	end
	local T = N.top	-- and four around its head, from below, so that the top is not lost in the dark
	for _, way in ipairs{ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
		places[#places + 1] = { x = x + way[1] * T.out * 7 / 10, y = y + way[2] * T.out * 7 / 10, up = tall * T.up / 100, high = true,
			fixed = true, flood = true, reach = T.reach, part = T.part, tint = SHAPE.floods[4], beam = { aim = { x, y, tall * T.aim / 100 }, cone = T.cone } }
	end
	for _, p in ipairs(foot) do
		places[#places + 1] = { x = p.x, y = p.y, reach = p.reach, part = N.foot, fixed = true, color = RGB(255, 196, 130) }
	end
	return places
end

-- THE FERRIS WHEEL is lit from the ground and from nowhere else, by four cones (the owner, 2027-01-01: "Two at the
-- ends, pointing in toward the wheel, one at the front lighting the entrance pointing up at the wheel, one at the back
-- doing the same"). The wheel stands across the building, in its y-z plane (the model is 5 m thick, 49 m wide and 52 m
-- high), +x is the front and the platform ends near y = 2850. The front and back ones stand far enough out that their
-- cones take in the booth and the entrance too. `aim`: the height they point at, above the middle.
SHAPE.wheel = { FerrisWheel = true,
	lamps = { { 1600, 0, 90 }, { -1600, 0, 90 }, { 0, 3100, 70 }, { 0, -3100, 70 } },	-- x, y, cone
	up = 60, aim = 2700, reach = 6000, part = 200 }
function SHAPE.wheel.places()
	local W, places = SHAPE.wheel, {}
	for _, one in ipairs(W.lamps) do
		places[#places + 1] = { x = one[1], y = one[2], up = W.up, reach = W.reach, part = W.part, high = true, fixed = true, flood = true,
			beam = { aim = { 0, 0, W.aim }, cone = one[3] } }
	end
	return places
end

-- THE ROLLER COASTER has lamps of its own on the ground, beside its soft ones, so that the track is lit from below like
-- the Ferris wheel (the owner, 2027-01-01: "one at the coaster entrance shining up and one inside the park shining up at
-- the coaster"). The gate is at +y (about 2200), the track runs down both long sides and loops at the far end (-y).
-- The first stands outside the gate, lights its sign and reaches into the park; the second points steeply up under the
-- loop (flatter, it went over the fence and lit the building behind); the third lights the long run of track on the -x side.
-- { x, y, aim x, aim y, aim height, cone }
SHAPE.coaster = { RollerCoaster = true,
	lamps = { { 0, 2500, 0, 200, 900, 70 }, { 500, -1500, 900, -2300, 1500, 90 }, { 0, -200, -1000, -1300, 900, 100 } },
	up = 60, reach = 5000, part = 180 }
G.coaster = SHAPE.coaster	-- (for the tests)
function SHAPE.coaster.add(places)
	local C = SHAPE.coaster
	for _, one in ipairs(C.lamps) do
		places[#places + 1] = { x = one[1], y = one[2], up = C.up, reach = C.reach, part = C.part, high = true, fixed = true, flood = true,
			tint = SHAPE.floods[2], beam = { aim = { one[3], one[4], one[5] }, cone = one[6] } }
	end
end

local function places_at(bld)
	local entity, state, class = bld:GetEntity(), bld:GetState(), bld.class
	if is_field(class) then return field_places(bld) end
	if SHAPE.wheel[class] == true and not G.map.works() then
		place_cache.wheel = place_cache.wheel or SHAPE.wheel.places()
		return place_cache.wheel
	end
	if SHAPE.flats[class] == true and many() and not lamps.max and SHAPE.flats.on() and not G.map.works() then return SHAPE.flats.places(bld) end
	local two = SHAPE.drab.is(class) and not G.map.works() and SHAPE.drab.places(bld)
	if two then return two end
	if SHAPE.needle[class] == true and not G.map.works() then
		local key = "needle " .. tostring(entity)
		place_cache[key] = place_cache[key] or SHAPE.needle.places(parts_of(entity, state), lamp_places(entity, state, many() and true or false))
		if place_cache[key] then return place_cache[key] end
	end
	local kind = SHAPE.ornament(class)
	if kind and many() then return SHAPE.ornament_places(bld, kind) end
	local def = g_Classes[class]
	local fun = LIT_TOO[class] or def and LIT_KINDS[def.category]
	local key = tostring(entity) .. " " .. tostring(state) .. " " .. tostring(class) .. (lamps.all and " all" or "") .. (G.map.works() and " map" or "")
	if not place_cache[key] then
		local most, places = lamps.all and (fun and MOST.all_fun or MOST.all) or MOST.some, {}
		local boxes = parts_of(entity, state)
		-- With the long list every building keeps its whole ring, the same at every side. Picking the few spots farthest apart
		-- left one side of a house lit and the opposite one dark.
		local round = many() and true or false
		local much = boxes[1] and many() and SHAPE.show(class, boxes[1].h) or 0
		local grand = much == 100	-- a monument: floodlights at the foot of its walls, and no other lamp at them
		local foot = grand and {} or lamp_places(entity, state, round)
		local old = old_site(class)
		for _, p in ipairs(spread(foot, round and RING or most.foot)) do
			p.wall = not old	-- (an old site's are cones that lean on its walls: they stay as they are)
			places[#places + 1] = p
		end
		for _, p in ipairs(tower_places(boxes, (old or grand) and 0 or round and RING_UP or most.up, round)) do places[#places + 1] = p end
		if old then	-- cones that stand at the walls and point up them, leaning in
			for _, p in ipairs(places) do
				local x, y, near = -p.x, -p.y	-- (from the lamp to the middle of the part of the building it stands at)
				for _, o in ipairs(boxes) do
					local dx, dy = o.x + (o.ux + o.vx) / 2 - p.x, o.y + (o.uy + o.vy) / 2 - p.y
					local far = abs(dx) + abs(dy)
					if within(o, p.x, p.y, 150) and (not near or far < near) then x, y, near = dx, dy, far end
				end
				if x == 0 and y == 0 then x = 1 end	-- (nothing to lean toward: any way will do)
				p.beam = { pitch = 180 - SHAPE.old.lean, cone = SHAPE.old.cone, x = x, y = y }
			end
		end
		local runway = RUNWAYS[class]
		for i = 1, runway and RUNWAY.pairs or 0 do
			local y = RUNWAY.from + (RUNWAY.to - RUNWAY.from) * (i - 1) / (RUNWAY.pairs - 1)
			local color = i == 1 and RUNWAY.first or i == RUNWAY.pairs and RUNWAY.last or RUNWAY.white
			for side = -1, 1, 2 do
				places[#places + 1] = { x = RUNWAY.x + side * RUNWAY.half, y = y, up = RUNWAY.up, reach = RUNWAY.reach, color = color, part = RUNWAY.part, fixed = true }
			end
		end
		local outdoors = OUTDOORS_TOO[class] or def and OUTDOORS[def.category]
		-- (an open place gets more of them where the list of lights is long)
		for _, p in ipairs(ground_places(ground_of(entity, state), boxes, outdoors, outdoors and many() and lamps.all and 16 or most.ground)) do
			local free = true
			for i = 1, #places do free = free and (places[i].high or abs(places[i].x - p.x) + abs(places[i].y - p.y) > 700) end
			if old then p.up, p.dry, p.part = -80, false, SHAPE.old.yard end	-- (in a ruin's yard: under the floor, lighting the walls around)
			if free then places[#places + 1] = p end
		end
		-- homes and workplaces are softer than the places worth seeing, and so is what stands on a monument's open ground
		local soft = grand and SHAPE.drama.yard or old and 100 or fun and SHAPE.sight or SHAPE.home
		for _, p in ipairs(places) do
			if not p.color then p.part = (p.part or 100) * soft / 100 * (p.dry and (SHAPE.walled[class] or SHAPE.yard) or 100) / 100 end
		end
		if grand then SHAPE.uplights(boxes, places, class) elseif much > 0 then SHAPE.wash(boxes, places, much) end
		SHAPE.decks.add(class, places)
		SHAPE.crown.add(class, boxes, places)
		if SHAPE.coaster[class] == true and not G.map.works() then SHAPE.coaster.add(places) end
		for _, p in ipairs(places) do
			if p.wall then
				local x, y = SHAPE.inward(boxes, p.x, p.y)
				if x then p.beam = { pitch = 180 - SHAPE.aimed.lean, cone = SHAPE.aimed.cone, x = x, y = y, soft = true }
					p.part = (p.part or 100) * SHAPE.aimed.power / 100
				end
			end
		end
		if round then SHAPE.raise(places) SHAPE.glow(places) end
		if round then SHAPE.thin(places, boxes, class) end	-- (far away it stands in fewer lamps)
		if SHAPE.courts[class] == true and many() and not G.map.works() then SHAPE.court(places, ground_of(entity, state)) end
		if G.map.works() then	-- the walls have their light already: only the lights of a runway
			for i = #places, 1, -1 do if not places[i].color then table.remove(places, i) end end
		end
		place_cache[key] = places
	end
	return place_cache[key]
end

-- TALL BUILDINGS have a lamp out in front as well, about half way up, that points up and back: it takes the top of the
-- building and leaves the lower front as it was. (The owner, 2027-01-01. Before that every building with lamps had a soft
-- one above it, for the roofs; at 44 in hundredths the city read as "too Star Trek-like", and they want "a darker old
-- world feel". Then: lamps only over buildings 24 m and up, "just pointing from the front of the thing on back", "pointed
-- up and backward", and a drawing of it: the beam starts out in front at about half the height, its lower edge crosses
-- the front a little above the middle, its upper edge clears the top.) It goes by the model's own measures, so a building
-- that a player adds has it too. +x is a building's front.
-- `tall`: from that height, to the highest part of the model. `part`: strength (0: none at all). `out` and `up`: how far
-- before the front and how high the lamp stands, in hundredths of the building's height. `rise`: how steeply its middle
-- points up and back (100: 45 degrees). `cone`: how wide, so the lower edge is `rise`'s angle less half of it (18 degrees,
-- as drawn). `apart`: one lamp for that much width, in hundredths of the height.
-- `rear`: a fainter beam the other way, from high up behind, over the roof and down toward the front (their second
-- drawing: "not as heavy and bright as the one i want fixed", "in opposition to the front lights but is still above the
-- roof"). `down`: degrees its middle points below level; the rest as above. Off (part 0) until the owner has seen it.
SHAPE.fill = { part = 100, tall = 2400, out = 31, up = 50, rise = 160, cone = 80, apart = 70,
	rear = { part = 0, out = 41, up = 158, down = 36, cone = 28, apart = 35 } }
function SHAPE.fill.over(bld, places)
	local F, class = SHAPE.fill, bld.class
	if not places or #places == 0 or F.part <= 0 or not many() or G.map.works() then return places end
	if is_field(class) or SHAPE.ornament(class) or SHAPE.needle[class] == true or SHAPE.wheel[class] == true or SHAPE.courts[class] == true or RUNWAYS[class] then return places end
	F.made = F.made or setmetatable({}, { __mode = "k" })
	if F.made[places] then return F.made[places] end
	local entity, state = bld:GetEntity(), bld:GetState()
	local boxes = parts_of(entity, state)
	local top, back, front, left, right = 0, 1000000, -1000000, 1000000, -1000000
	for i = 1, boxes and #boxes or 0 do
		local o = boxes[i]
		top = Max(top, o.h)
		for _, c in ipairs{ { o.x, o.y }, { o.x + o.ux, o.y + o.uy }, { o.x + o.vx, o.y + o.vy }, { o.x + o.ux + o.vx, o.y + o.uy + o.vy } } do
			back, front, left, right = Min(back, c[1]), Max(front, c[1]), Min(left, c[2]), Max(right, c[2])
		end
	end
	if top < F.tall or not ground_of(entity, state) then
		F.made[places] = places
		return places
	end
	local all = {}
	for i = 1, #places do all[i] = places[i] end
	local step = top * F.apart / 100
	local n = Clamp((right - left + step - 1) / step, 1, 4)
	local x, up, mid = front + Max(top * F.out / 100, 600), top * F.up / 100, (back + front) / 2
	local reach = Clamp(point(x - mid, top - up):Len() * 16 / 10, 2500, 12000)
	for i = 1, n do
		local y = left + (right - left) * (2 * i - 1) / (2 * n)
		all[#all + 1] = { x = x, y = y, up = up, high = true, reach = reach, part = F.part, fixed = true, fill = true,
			color = RGB(255, 204, 150), beam = { aim = { x - 1000, y, up + 10 * F.rise }, cone = F.cone } }
	end
	local R = F.rear
	if R.part > 0 then
		local wide = Max(top * R.apart / 100, 1)
		local m = Clamp((right - left + wide - 1) / wide, 1, 4)
		for i = 1, m do
			all[#all + 1] = { x = back - Max(top * R.out / 100, 600), y = left + (right - left) * (2 * i - 1) / (2 * m), up = top * R.up / 100,
				high = true, reach = Clamp(top * 28 / 10, 3000, 14000), part = R.part, fixed = true, fill = true, rear = true,
				color = RGB(255, 204, 150), beam = { pitch = 90 - R.down, x = 1000, y = 0, cone = R.cone } }
		end
	end
	F.made[places] = all
	return all
end
-- LAMPS 20 M UP, being tried (the owner, 2027-01-01: "the freed lamps at 20m with wide beams pointing toward the tops.
-- At various brightnesses. If the moon can handle making the rooftops visible"). One out in front of each building that
-- is not tall enough for the front beam above, aimed at the middle of its top. Off (part 0) until the owner has chosen.
SHAPE.over = { part = 0, up = 2000, cone = 70, apart = 2200 }
function SHAPE.over.add(bld, places)
	local O, class = SHAPE.over, bld.class
	if O.part <= 0 or not places or #places == 0 or not many() or G.map.works() then return places end
	if is_field(class) or SHAPE.ornament(class) or SHAPE.needle[class] == true or SHAPE.wheel[class] == true or SHAPE.courts[class] == true or RUNWAYS[class] then return places end
	O.made = O.made or setmetatable({}, { __mode = "k" })
	if O.made[places] then return O.made[places] end
	local entity, state = bld:GetEntity(), bld:GetState()
	local boxes = parts_of(entity, state)
	local top, back, front, left, right = 0, 1000000, -1000000, 1000000, -1000000
	for i = 1, boxes and #boxes or 0 do
		local o = boxes[i]
		top = Max(top, o.h)
		for _, c in ipairs{ { o.x, o.y }, { o.x + o.ux, o.y + o.uy }, { o.x + o.vx, o.y + o.vy }, { o.x + o.ux + o.vx, o.y + o.uy + o.vy } } do
			back, front, left, right = Min(back, c[1]), Max(front, c[1]), Min(left, c[2]), Max(right, c[2])
		end
	end
	if top == 0 or top >= SHAPE.fill.tall or not ground_of(entity, state) then
		O.made[places] = places
		return places
	end
	local all = {}
	for i = 1, #places do all[i] = places[i] end
	local n = Clamp((right - left + O.apart - 1) / O.apart, 1, 3)
	local x, mid = front + Max((O.up - top) * 9 / 10, 600), (back + front) / 2
	local reach = Clamp(point(x - mid, O.up - top):Len() * 17 / 10, 2200, 6000)
	for i = 1, n do
		local y = left + (right - left) * (2 * i - 1) / (2 * n)
		all[#all + 1] = { x = x, y = y, up = O.up, high = true, reach = reach, part = O.part, fixed = true, fill = true,
			color = RGB(255, 204, 150), beam = { aim = { mid, y, top }, cone = O.cone } }
	end
	O.made[places] = all
	return all
end
-- SCHOOLS stand empty at night, so their lamps are faint. (The owner, 2026-12-30: "the school is lit up a bit brightly".
-- The game has no opening hours: its day of light lasts a year. So it goes by the kind of building.)
SHAPE.closed = { GradeSchool = true, HighSchool = true, College = true, part = 30, tint = RGB(255, 168, 108) }
local function places_of(bld)
	local C, places = SHAPE.closed, SHAPE.over.add(bld, SHAPE.fill.over(bld, places_at(bld)))
	if C[bld.class] ~= true or not places then return places end
	C.made = C.made or setmetatable({}, { __mode = "k" })
	if not C.made[places] then
		local faint = {}
		for i, p in ipairs(places) do
			local q = {}
			for k, v in pairs(p) do q[k] = v end
			q.part = (p.part or 100) * C.part / 100
			q.tint = C.tint	-- (a deep orange: on the green walls of the high school, white bulbs looked "radioactive")
			if type(q.far) == "table" then
				local f = {}
				for k, v in pairs(q.far) do f[k] = v end
				f.part, q.far = (f.part or 100) * C.part / 100, f
			end
			faint[i] = q
		end
		C.made[places] = faint
	end
	return C.made[places]
end
-- (for the test scripts: change a number in `SHAPE`, call `forget`, and switch the lamps off and on)
function G.forget() place_cache, SHAPE.fill.made, SHAPE.over.made, SHAPE.closed.made = {}, nil, nil, nil end

local function lamp_at(l) local p = l:GetPos() return p:x(), p:y(), p:z() end

-- The lamp of another building that lights this spot already, if there is one.
local function shared(entry, x, y, z)
	if many() then return end	-- (looking at every other lamp is too slow with thousands; share_light dims close ones)
	for _, other in pairs(lamps.lit) do
		if other ~= entry and other.want then
			for i = 1, #other.lamps do
				if IsValid(other.lamps[i]) and not other.own[i] then
					local ox, oy, oz = lamp_at(other.lamps[i])
					if abs(ox - x) < SAME and abs(oy - y) < SAME and abs(oz - z) < SAME then return other end
				end
			end
		end
	end
end

-- How high the deck is that people stand on at this spot, over the ground. The water park and the pool are built on a base
-- of one and a half to four meters, and a lamp that hangs over the ground there lights the base from inside. What tells the
-- height: the building's own marks for its loungers, tables and visitors, the nearest one to the lamp.
local ON_DECK = { Autoattach = true, Visit = true, Useposition = true, Enter = true, Exit = true, Play = true, Sightsee = true }
local function deck_at(bld, at)
	local base, best, deck = terrain.GetHeight(bld:GetPos()), 100000000, 0
	for i = 0, 300 do
		local name = bld:GetSpotName(i)
		if not name or name == "" then break end
		if ON_DECK[name] then
			local p = bld:GetSpotPos(i)
			local z = (p:z() or base) - base
			local dx, dy = (p:x() - at:x()) / 10, (p:y() - at:y()) / 10
			if z < 600 and dx * dx + dy * dy < best then best, deck = dx * dx + dy * dy, z end
		end
	end
	return deck > 50 and deck or 0
end

-- Where the lamp of `place` stands at this building, how far it reaches and how strong it is (in hundredths). Nothing
-- if there is no ground for it.
function SHAPE.stand(bld, place)
	local at = place.at or bld:GetRelativePoint(point(place.x, place.y, 0))	-- (a door's spot is known on the map itself)
	if not terrain.IsPointInBounds(at) or place.dry and terrain.IsPointUnderWater(at) then return end
	local z = terrain.GetHeight(place.high and bld:GetPos() or at)	-- (the lamps higher up go by where the building stands)
	if terrain.IsPointUnderWater(at) then z = Max(z, terrain.GetWaterHeight(at) or z) end	-- (docks and ships)
	z = z + (place.up or -50)
	if place.dry then
		local ok, deck = pcall(deck_at, bld, at)
		if ok then z = z + Min(deck, 160) end	-- (not up on top of the slides)
	end
	local reach, power, higher = place.reach, place.part, 0	-- (the soft one is as it says)
	if not place.glow then reach, power, higher = shaped(bld, place, at) end
	return at:SetZ(z + higher), reach, power
end
local function lamp_on(bld, entry, place)
	local at, reach, power = SHAPE.stand(bld, place)
	if not at then return end
	local z = at:z()
	local own = place.color or place.glow or place.beam and not place.beam.soft	-- (a runway's, a field's and a cone are neither left out nor weakened for a neighbor's sake)
	local other = not own and shared(entry, at:x(), at:y(), z)
	if other then
		entry.left_out[#entry.left_out + 1] = { place = place, by = other }
		return
	end
	local chance = roll(at, 0)
	local l = PlaceObject(place.box and "BoxLight" or place.beam and "SpotLight" or "PointLight")
	local i = #entry.lamps + 1
	entry.lamps[i] = l
	entry.own[i] = own and true or false	-- (a runway's, a field's: as it is)
	entry.part[i] = power
	entry.place[i] = place
	entry.at[i], entry.reach[i] = at, reach	-- (where it stands and how far it reaches with all lamps on: SHAPE.light moves it)
	entry.share[i] = 100
	if place.glow then entry.extra = (entry.extra or 0) + 1 else lamps.count = lamps.count + 1 end
	l:SetFlags(const.gofAlwaysRenderable)	-- (else it could go out when only its wall is still on the screen)
	l:SetPos(at)
	l:SetShadow(false)
	l:SetShadowRadius(LAMP_MARK)
	l:SetSpecular(false)
	l:SetColor(place.color or place.tint or LAMP_COLORS[bld.class] or place.beam and not place.beam.soft and SHAPE.gold or BULBS[chance % #BULBS + 1])
	l:SetIntensity(0)
	if not place.box then l:SetRadius{ from = 0, to = reach } end -- (a box has its own measures)
	if place.box then
		l:SetBoxWidth(place.box[1])
		l:SetBoxHeight(place.box[2])
		l:SetBoxDepth(place.box[3])
		l:SetAngle(bld:GetAngle())
		l:SetMask("t4oval")
		l:SetScaleMask(true)
	end
	if place.beam then	-- (it looks straight down until it is turned: toward the front, or toward `beam.x, beam.y`)
		local to = place.beam.way or bld:GetRelativePoint(point(place.beam.x or 1000, place.beam.y or 0, 0)) - bld:GetPos()
		local far = Max(point(to:x(), to:y()):Len(), 1)
		local pitch = place.beam.pitch and place.beam.pitch * 60
		if place.beam.aim then	-- (at a spot: so many cm above the building's ground)
			local aim = place.beam.aim
			to = bld:GetRelativePoint(point(aim[1], aim[2], 0)) - at
			far = Max(point(to:x(), to:y()):Len(), 1)
			pitch = 180 * 60 - atan(far, terrain.GetHeight(bld:GetPos()) + aim[3] - z)
		end
		l:SetAxis(point(MulDivRound(to:y(), 4000, far), -MulDivRound(to:x(), 4000, far), 0))
		l:SetAngle(pitch)
		l:SetSpotAngle(place.beam.cone)
	end
	entry.shown = false
end
local function lamps_on(bld, entry, places)
	measure(places)
	for i = 1, #places do lamp_on(bld, entry, places[i]) end
end

-- After the lit buildings have changed: lamps left out for a neighbor that has gone out come on, and every lamp is made
-- weaker by how close the next building's nearest lamp is.
local function share_light()
	for bld, entry in pairs(lamps.lit) do
		local again = {}
		for i = #entry.left_out, 1, -1 do
			local one = entry.left_out[i]
			if not one.by.want then
				table.remove(entry.left_out, i)
				again[#again + 1] = one.place
			end
		end
		if entry.want and lamps.count + #again <= (many() or LAMPS) + 20 then
			for i = 1, #again do lamp_on(bld, entry, again[i]) end
		end
	end
	local cells = {}	-- squares as wide as CLOSE, so that only the lamps in nine of them have to be looked at
	local function cell(x, y) return x / CLOSE * 10000 + y / CLOSE end
	local all = {}
	for _, entry in pairs(lamps.lit) do
		for i = 1, entry.want and #entry.lamps or 0 do
			if IsValid(entry.lamps[i]) and not entry.own[i] then
				local x, y, z = lamp_at(entry.lamps[i])
				if entry.at[i] then x, y, z = entry.at[i]:x(), entry.at[i]:y(), entry.at[i]:z() end	-- (not where it has gone for a far view)
				local one, key = { entry = entry, i = i, x = x, y = y, z = z }, cell(x, y)
				all[#all + 1] = one
				cells[key] = cells[key] or {}
				table.insert(cells[key], one)
			end
		end
	end
	for _, one in ipairs(all) do
		local near = CLOSE
		for dx = -1, 1 do
			for dy = -1, 1 do
				for _, two in ipairs(cells[cell(one.x + dx * CLOSE, one.y + dy * CLOSE)] or {}) do
					if two.entry ~= one.entry and abs(two.z - one.z) < CLOSE then
						near = Min(near, point(two.x - one.x, two.y - one.y):Len())
					end
				end
			end
		end
		local share = 55 + 45 * near / CLOSE
		if share ~= one.entry.share[one.i] then
			one.entry.share[one.i] = share
			one.entry.shown = false	-- (to be set once more)
		end
	end
end
G.share_light = share_light	-- (for the tests)

local function lit_kind(class)
	local def = g_Classes[class]
	if not def or SHAPE.float[class] then return false end	-- (the liner has its own lamps, as what floats)
	local kind = SHAPE.ornament(class)
	if kind == "statue" then return true end
	if kind then return kind ~= "other" and not not (many() and lamps.all) end
	if STAFFED[class] or LIT_TOO[class] or LIT_KINDS[def.category] then return true end
	if def:IsKindOf("Field") then return lamps.all and many() and true or false end
	return lamps.all and not UNLIT[class] and not not (LIT_ALL[class] or def:IsKindOf("Workplace") or def:IsKindOf("Home"))
end
-- Every building has at least a lamp at its door, the ones that are otherwise dark too: the game knows where the doors are,
-- as the way people walk in and out. (Where the list of lights is long, and with all buildings lit.) A lamp of the foot of
-- the walls that would stand beside it is left out.
local DOORS = { "Door", "Visitdoor", "Cardoor", "Cardoorenter" }
local doors_of, with_doors, NONE = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), {}
local function has_doors(class)
	local def = g_Classes[class]
	return lamps.all and many() and not SHAPE.drab.is(class) and def and def.IsKindOf and not def:IsKindOf("Scaffolding") and not def:IsKindOf("Field") and true or false
end
local function door_places(bld)
	local list = doors_of[bld]
	if list then return list end
	-- (gardens, fountains and the like are no buildings: asking one for its ways writes an error and a stack trace to the
	-- log, hundreds of times a second in a city, which took a third of a second of every second)
	if bld.HasMember and not bld:HasMember("entrances") then
		doors_of[bld] = NONE
		return NONE
	end
	local entrances = bld.entrances
	if not entrances or #entrances == 0 then return NONE end	-- (not worked out yet: asked again)
	list = {}
	for _, name in ipairs(DOORS) do
		for _, one in ipairs(entrances) do
			if #list < 2 and one.name == name then
				local way = one.waypoints
				local at = bld:GetSpotPos(way[#way])	-- (the end of the way, just outside)
				if #list == 0 or list[1].spot:Dist2D(at) > 600 then
					-- (under the pavement, a little way out from the door: it lights the door's wall from below, as the lamps at
					-- the foot of the walls do. Above the pavement it left a round pool there.)
					local c = bld:GetPos()
					local dx, dy = at:x() - c:x(), at:y() - c:y()
					local far = Max(point(dx, dy, 0):Len2D(), 1)
					list[#list + 1] = { spot = at, at = point(at:x() + dx * 200 / far, at:y() + dy * 200 / far), up = -150, reach = 1600, part = 65 * SHAPE.aimed.power / 100, door = true,
							beam = { pitch = 180 - SHAPE.aimed.lean, cone = SHAPE.aimed.cone, way = point(-dx, -dy), soft = true } }
				end
			end
		end
		if #list > 0 then break end
	end
	if many() then SHAPE.raise(list) end
	doors_of[bld] = list
	return list
end
-- The palace has one storey set back above a ledge 13 m up, and the walls' own lamps do not reach past the ledge. So it
-- has lamps of its own just under the ledge's floor, where they light the storey above and leave nothing on the floor. The
-- places were measured on the model (test scripts: level views from its four sides), in its own directions: x is to the front.
local PALACE_PORCHES = {}	-- (the balcony and roof lamps below are by hand; its wash is the rule's, `wash`)
for _, q in ipairs{ { -600, 1550, 1400, 40 }, { 200, 1550, 1400, 40 }, { -600, -1550, 1400, 40 }, { 200, -1550, 1400, 40 },	-- the sides
	{ -1650, 1350, 1700, 30 }, { -1650, -1350, 1700, 30 } } do	-- the back, held further off: close in, they made two bright spots
	PALACE_PORCHES[#PALACE_PORCHES + 1] = { x = q[1], y = q[2], up = q[5] or 1300, reach = q[3], part = q[4], high = true, fixed = true }
end
-- And two that shine in a cone (SpotLight), so they leave nothing on the floor they stand on. One on the balcony over the
-- front door, where El Presidente speaks (the model's "Avatar" spot): just in front of who stands there, pointed up and a
-- little back, so it lights that person at night and climbs on up the middle of the front. One at the back of the roof, by
-- the umbrellas, pointed forward at the two domes. `pitch`: degrees from straight down (over 180: up and backward);
-- `cone`: how wide it opens.
PALACE_PORCHES[#PALACE_PORCHES + 1] = { x = 1150, y = 0, up = 960, reach = 2400, part = 35, high = true, fixed = true, beam = { pitch = 200, cone = 120 } }
PALACE_PORCHES[#PALACE_PORCHES + 1] = { x = -1300, y = 0, up = 2500, reach = 3800, part = 45, high = true, fixed = true, beam = { pitch = 108, cone = 90 } }
local on_porches = setmetatable({}, { __mode = "k" })
local function lamps_of(bld)
	if bld.class == "Flag" then return FLAG_LAMP end
	local base = lit_kind(bld.class) and places_of(bld) or NONE
	if base ~= NONE and bld:GetEntity() == "Palace" and many() then
		local kept = on_porches[bld]
		if not kept or kept.base ~= base then
			kept = { base = base }
			for _, p in ipairs(base) do kept[#kept + 1] = p end
			for _, p in ipairs(PALACE_PORCHES) do kept[#kept + 1] = p end
			on_porches[bld] = kept
		end
		base = kept
	end
	local doors = has_doors(bld.class) and door_places(bld) or NONE
	if #doors == 0 then return base end
	local kept = with_doors[bld]
	if not kept or kept.base ~= base then
		kept = { base = base }
		for _, p in ipairs(base) do kept[#kept + 1] = p end
		for _, door in ipairs(doors) do
			-- (where a lamp at the foot of the wall stands by the door already, that one is the door's lamp: the door's own is
			-- weaker, and in its place it looked like a bulb that was out)
			local near = false
			for _, p in ipairs(base) do
				if not p.color and not p.high and not p.dry then
					near = near or bld:GetRelativePoint(point(p.x, p.y, 0)):Dist2D(door.spot) < 600
				end
			end
			if not near then kept[#kept + 1] = door end
		end
		with_doors[bld] = kept
	end
	return kept
end

local function is_dark()
	local now = DayNightCycle.current
	return type(now) == "string" and not not (string.find(now, "Night", 1, true) or string.find(now, "Sunset", 1, true))
end
-- Dusk and dawn. While the sky changes, which takes an hour of the game's day (22.5 seconds at normal speed), the lights of
-- the buildings come up as the sun goes down, all of them together, and go down again as it comes up. The drivers switch
-- their headlights on and off meanwhile, each at a moment of their own. If the sky changed in a pause (the player picked
-- it), or nobody was looking for a while (a load, a save, the option was off), there is nothing to wait for.
local dusk = { dark = nil, turned = false, wait = {}, on = {}, seen = 0, from = 0 }
G.dusk = dusk	-- (for the tests)
local function night_level(now)	-- how much of the night's light is on: 0 to 1000
	local goal = dusk.dark and 1000 or 0
	if not dusk.turned then return goal end
	return dusk.from + (goal - dusk.from) * Clamp(now - dusk.turned, 0, DayNightCycle.transition_interval) / DayNightCycle.transition_interval
end
G.night_level = function() return night_level(GameTime()) end
local function watch_dusk()	-- true if any light may be on
	local dark, now = is_dark(), GameTime()
	if RealTime() - dusk.seen > 5000 or RealTime() < dusk.seen then dusk.dark, dusk.turned = nil, false end
	if dusk.dark ~= nil and dark ~= dusk.dark then
		-- (it may turn again before everybody is through, when a storm is short: then each stays as it is until its moment)
		dusk.from = night_level(now)
		if not dusk.turned then dusk.on = setmetatable({}, { __mode = "k" }) end
		dusk.turned = not IsPaused() and now or false
		dusk.wait = setmetatable({}, { __mode = "k" })
	end
	dusk.dark, dusk.seen = dark, RealTime()
	if dusk.turned and (now < dusk.turned or now - dusk.turned >= DayNightCycle.transition_interval) then dusk.turned = false end
	return dark or dusk.turned and true or false
end
local function burns(who)	-- is this one on, or should it be?
	if not dusk.turned then return dusk.dark end
	local wait = dusk.wait[who]
	if not wait then
		wait = AsyncRand(DayNightCycle.transition_interval)
		dusk.wait[who] = wait
	end
	if GameTime() - dusk.turned >= wait then
		dusk.on[who] = dusk.dark
	elseif dusk.on[who] == nil then
		dusk.on[who] = not dusk.dark
	end
	return dusk.on[who]
end

local function city_there()
	return rawget(_G, "GetInGameInterface") and GetInGameInterface() and rawget(_G, "DayNightCycle") and IsValid(DayNightCycle) and
		rawget(_G, "ClassBuildingsLists") and true or false
end

-- The spot that the lights are wanted around, and where the eye is.
local function looked_at()
	local eye, spot = cameraRTS.GetPosLookAt()
	local other = rawget(_G, "cameraMax")
	if other and other.IsActive and other.IsActive() then	-- first person (t4walk.lua), or a film: the lights around the eye itself
		eye = other.GetPosLookAt()
		spot = eye
	end
	return spot, eye
end

---------------------------------------------------------------------------------------------------
-- The light map. The engine has room for 200 lights in view, a city needs thousands. So the light at the foot of all
-- buildings is painted once, as a picture of the island from above, and an effect of the mod's own (shader-src/glow.fx) puts
-- it on the finished 3D picture: it knows where in the world each dot of the screen lies, looks up how much light there is
-- and how high the building stands, and brightens the wall, from over the heads of people upward. It costs none of the 200
-- lights and is the same near and far, so nothing fades in or out. The picture is painted anew, a little in every frame,
-- when the city has changed. Where this cannot work, the lamps above do it alone.

-- A picture of the island from above, painted without any engine function. One dot is one cell of ground; its four bytes:
--   blue   the height of the ground at the building this cell belongs to, in steps of `zstep` above `z0`
--   green  how high that building is, in half meters
--   red    light on the ground: 0 inside buildings, strongest at the foot of the walls, neighbors added, 255 at most
--   alpha  light for the walls: the building's own strength under its roof and 1.5 m around it, 0 elsewhere
-- How it stays cheap: a stamp for each (shape, kind, angle, half-cell position) is worked out once, row by row, and kept
-- as a string of one byte per cell: light 0..127, +128 within the wall zone; exactly 128 is "under a roof". The picture is
-- cut into tiles, and only tiles a change touches are done again. All work goes through map:work(units).
-- Lengths: the caller's are the game's (100 = 1 m). Inside, decimeters, so that no product comes near 2^31.
local function make_painter()
local P = {}
local byte, char, concat, rep = string.byte, string.char, table.concat, string.rep

local T = 32	-- cells along the side of a tile
local WALL_ZONE = 15 * 15	-- (dm, squared) how far from a wall the alpha byte still carries the building's strength
local MOST_CELLS = 200	-- a stamp is never wider or longer than this (an airport with its runway is about 170)
local EMPTY = char(0, 0, 0, 0)
local BLANK = rep(EMPTY, T)
local CH = {}
for i = 0, 255 do CH[i] = char(i) end

-- level: light on the ground at the foot of the wall (0..254, of one building alone); reach: how far it falls (dm);
-- wall: light on its own walls (0..255); open: no roof, the ground inside is lit with `fill`.
P.KINDS = {
	dark  = { level = 0,   reach = 0,  wall = 0 },	-- its roof still keeps the neighbors' light off
	shack = { level = 60,  reach = 30, wall = 90 },
	house = { level = 100, reach = 45, wall = 140 },
	flats = { level = 130, reach = 60, wall = 170 },
	work  = { level = 100, reach = 50, wall = 130 },
	hotel = { level = 180, reach = 70, wall = 215 },
	fun   = { level = 200, reach = 80, wall = 235 },
	park  = { level = 170, reach = 60, wall = 190, open = true, fill = 150 },	-- zoo, water park, pool
}

for name, kind in pairs(P.KINDS) do kind.name = name end	-- (a kind of the caller's own needs a name too)

local function isqrt(n)
	if n < 2 then return n end
	local x = n < 65536 and 256 or 46341	-- (never below the root)
	if x > n then x = n end
	while true do
		local y = (x + n / x) / 2
		if y >= x then return x end
		x = y
	end
end
P.isqrt = isqrt

local function fdiv(a, b)	-- rounds down for negative numbers too (b > 0)
	if a >= 0 then return a / b end
	return -((b - 1 - a) / b)
end

-- how much of the wall's light is left at a distance: [d * d / 8] -> 0..level/2, for d in dm
local falls = {}
local function fall_of(level, reach)
	local key = level * 1000 + reach
	local f = falls[key]
	if not f then
		f = {}
		local half_level = level / 2
		for k = 0, reach * reach / 8 do
			local left = reach - isqrt(8 * k + 4)
			f[k] = left > 0 and half_level * left * left / (reach * reach) or 0	-- (127 * 100^2 at most)
		end
		falls[key] = f
	end
	return f
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Stamps

local stamps = {}
P.stamps = stamps

-- Begins a stamp: turns the boxes and finds how many cells it takes. cell_dm: a cell's side; half: 0 or 1, which half of
-- its cell the building's middle lies in, for x and for y.
local function stamp_begin(shape, kind, c, s, cell_dm, half_x, half_y)
	local ox, oy = half_x * cell_dm / 2 + cell_dm / 4, half_y * cell_dm / 2 + cell_dm / 4
	local reach = kind.reach
	local job = { kind = kind, n = 0, ox = ox, oy = oy, cell = cell_dm, row = 0, rows = {}, fall = reach > 0 and fall_of(kind.level, reach) or false }
	local x0, y0, x1, y1
	for i = 1, #shape do
		local o = shape[i]
		-- turned, then in decimeters (15,000 * 4,096 at most before the division)
		local bx, by = (o.x * c - o.y * s) / 40960, (o.x * s + o.y * c) / 40960
		local ux, uy = (o.ux * c - o.uy * s) / 40960, (o.ux * s + o.uy * c) / 40960
		local vx, vy = (o.vx * c - o.vy * s) / 40960, (o.vx * s + o.vy * c) / 40960
		local lu, lv = isqrt(ux * ux + uy * uy), isqrt(vx * vx + vy * vy)
		if lu >= 5 and lv >= 5 then
			local k = job.n * 8
			job[k + 1], job[k + 2], job[k + 3], job[k + 4], job[k + 5], job[k + 6], job[k + 7], job[k + 8] = bx, by, ux, uy, vx, vy, lu, lv
			job.n = job.n + 1
			for corner = 0, 3 do
				local x = bx + (corner % 2 == 1 and ux or 0) + (corner >= 2 and vx or 0)
				local y = by + (corner % 2 == 1 and uy or 0) + (corner >= 2 and vy or 0)
				if not x0 or x < x0 then x0 = x end
				if not x1 or x > x1 then x1 = x end
				if not y0 or y < y0 then y0 = y end
				if not y1 or y > y1 then y1 = y end
			end
		end
	end
	if job.n == 0 then return { i0 = 0, j0 = 0, w = 0, h = 0, cells = "" } end
	local pad = reach + cell_dm	-- one cell more, so that the cells around the light know whose they are
	job.i0, job.j0 = fdiv(x0 - pad + ox, cell_dm), fdiv(y0 - pad + oy, cell_dm)
	job.w, job.h = fdiv(x1 + pad + ox, cell_dm) - job.i0 + 1, fdiv(y1 + pad + oy, cell_dm) - job.j0 + 1
	if job.w > MOST_CELLS then job.i0, job.w = job.i0 + (job.w - MOST_CELLS) / 2, MOST_CELLS end
	if job.h > MOST_CELLS then job.j0, job.h = job.j0 + (job.h - MOST_CELLS) / 2, MOST_CELLS end
	return nil, job
end

local buf = {}	-- one row of one-letter strings, used again and again
-- One row of a stamp. Returns the cells it looked at.
local function stamp_row(job)
	local kind, fall, n, w, cell = job.kind, job.fall, job.n, job.w, job.cell
	local r2 = kind.reach * kind.reach
	local inside = kind.open and (128 + (kind.fill or kind.level) / 2) or 128
	if inside == 128 and kind.open then inside = 129 end
	local y = (job.j0 + job.row) * cell + cell / 2 - job.oy
	local x = job.i0 * cell + cell / 2 - job.ox
	for i = 1, w do
		local best = 1000000000
		for k = 0, n * 8 - 8, 8 do
			local dx, dy, lu, lv = x - job[k + 1], y - job[k + 2], job[k + 7], job[k + 8]
			local pu, pv = (dx * job[k + 3] + dy * job[k + 4]) / lu, (dx * job[k + 5] + dy * job[k + 6]) / lv
			local eu = pu < 0 and -pu or (pu > lu and pu - lu or 0)
			local ev = pv < 0 and -pv or (pv > lv and pv - lv or 0)
			local d2 = eu * eu + ev * ev
			if d2 < best then best = d2 end
		end
		local v
		if best == 0 then v = inside
		elseif best < r2 then
			v = fall[best / 8]
			if best <= WALL_ZONE then v = v + 128 end
		else v = 0 end
		buf[i] = CH[v]
		x = x + cell
	end
	for i = w + 1, #buf do buf[i] = nil end
	job.row = job.row + 1
	job.rows[job.row] = concat(buf)
	return w * n
end
local function stamp_end(job)
	return { i0 = job.i0, j0 = job.j0, w = job.w, h = job.h, cells = concat(job.rows) }
end

-- ---------------------------------------------------------------------------------------------------------------------
-- The map

local Map = {}
Map.__index = Map

-- x0, y0: the corner of the picture in the world; cell: a cell's side (100 = 1 m; a multiple of 20); w, h: cells, both a
-- multiple of 32, 4096 at most; z0, zstep: the height that is written as 0, and what one step is (50 = half a meter).
function P.new(o)
	local m = setmetatable({}, Map)
	m.x0, m.y0, m.cell, m.w, m.h = o.x0 or 0, o.y0 or 0, o.cell or 100, o.w, o.h
	m.z0, m.zstep = o.z0 or 0, o.zstep or 50
	assert(m.w % T == 0 and m.h % T == 0 and m.cell % 20 == 0, "size")
	m.tw, m.th = m.w / T, m.h / T
	m.recs, m.gen = {}, 0	-- id -> what was painted for it
	m.waiting, m.first = {}, 1	-- buildings whose stamp is not in the picture yet
	m.bucket, m.tiles = {}, {}	-- tile -> the buildings that reach into it; tile -> its T rows, or nil for an empty one
	m.dirty, m.queue, m.next = {}, {}, 1
	m.L, m.PRI, m.OWN = {}, {}, {}	-- one tile's worth of cells, used again for every tile
	m.version, m.painted, m.made = 0, 0, 0	-- (painted: tiles done; made: stamps worked out)
	m.pieces = {}
	return m
end

function Map:touch(rec)	-- every tile its stamp reaches is to be done again
	local st = rec.stamp
	if st.w == 0 then return end
	local ta, tb = fdiv(rec.ci + st.i0, T), fdiv(rec.ci + st.i0 + st.w - 1, T)
	local ua, ub = fdiv(rec.cj + st.j0, T), fdiv(rec.cj + st.j0 + st.h - 1, T)
	if ta < 0 then ta = 0 end
	if ua < 0 then ua = 0 end
	if tb > self.tw - 1 then tb = self.tw - 1 end
	if ub > self.th - 1 then ub = self.th - 1 end
	for ty = ua, ub do
		for tx = ta, tb do
			local t = ty * self.tw + tx
			local list = self.bucket[t]
			if rec.dead then
				for i = 1, list and #list or 0 do
					if list[i] == rec then
						list[i] = list[#list]
						list[#list] = nil
						break
					end
				end
			else
				if not list then
					list = {}
					self.bucket[t] = list
				end
				list[#list + 1] = rec
			end
			if not self.dirty[t] then
				self.dirty[t] = true
				self.queue[#self.queue + 1] = t
			end
		end
	end
end

-- The buildings as they are now: { id =, x =, y =, z =, c, s = the turn's cos and sin times 4096, shape = a list of boxes
-- { x, y, ux, uy, vx, vy } as they are before the building is turned, the same table for every building of the same kind
-- and state, shape_key = a name for it, high = how high it is, kind = a name in P.KINDS, dark = true for one without light }.
-- Finds what is new, gone or changed; makes no garbage when nothing changed.
function Map:update(list)
	local gen = self.gen + 1
	self.gen = gen
	local recs = self.recs
	for n = 1, #list do
		local b = list[n]
		local rec = recs[b.id]
		local kind = P.KINDS[b.dark and "dark" or b.kind] or P.KINDS.dark
		local z = fdiv((b.z or 0) - self.z0, self.zstep)
		z = z < 0 and 0 or z > 255 and 255 or z
		if rec and rec.x == b.x and rec.y == b.y and rec.c == b.c and rec.s == b.s and rec.shape == b.shape and rec.kind == kind and rec.z == z then
			rec.gen = gen
		else
			if rec then
				rec.dead = true
				if rec.stamp then self:touch(rec) end
			end
			rec = { id = b.id, x = b.x, y = b.y, c = b.c, s = b.s, shape = b.shape, shape_key = b.shape_key, kind = kind, z = z, g = Clamp(b.high / 50, 1, 255), gen = gen }
			recs[b.id] = rec
			self.waiting[#self.waiting + 1] = rec
		end
	end
	for id, rec in pairs(recs) do
		if rec.gen ~= gen then
			rec.dead = true
			if rec.stamp then self:touch(rec) end
			recs[id] = nil
		end
	end
end

function Map:busy()
	return self.job ~= nil or self.tile ~= nil or self.first <= #self.waiting or self.next <= #self.queue
end

-- A building that waits: finds its stamp, or begins one. Returns the cells looked at.
local function place(m, rec)
	local cell = m.cell
	local rx, ry = rec.x - m.x0, rec.y - m.y0
	rec.ci, rec.cj = fdiv(rx, cell), fdiv(ry, cell)
	local hx, hy = (rx - rec.ci * cell) * 2 / cell, (ry - rec.cj * cell) * 2 / cell
	local c, s = rec.c, rec.s
	local key = tostring(rec.shape_key or rec.shape) .. "|" .. tostring(rec.kind.name) .. "|" .. cell .. "|" .. c .. "|" .. s .. "|" .. hx .. hy
	rec.key = key
	local st = stamps[key]
	if st then
		rec.stamp = st
		m:touch(rec)
		return 8
	end
	local ready, job = stamp_begin(rec.shape, rec.kind, c, s, cell / 10, hx, hy)
	if ready then
		stamps[key] = ready
		rec.stamp = ready
		return 8
	end
	job.key = key
	m.job = job
	return 8
end

local function tile_begin(m, t)
	local L, PRI, OWN = m.L, m.PRI, m.OWN
	for i = 1, T * T do L[i], PRI[i], OWN[i] = 0, 0, false end
	m.tile, m.k = t, 1
	m.dirty[t] = nil	-- (a change that comes while it is being put together puts it in the line again)
	return T * T / 4
end
-- One building's stamp into the tile that is being put together.
local function tile_add(m, rec)
	local st = rec.stamp
	local tx, ty = m.tile % m.tw * T, m.tile / m.tw * T	-- the tile's first cell
	local sx, sy, w = rec.ci + st.i0, rec.cj + st.j0, st.w
	local xa, xb = sx > tx and sx or tx, sx + w - 1
	local ya, yb = sy > ty and sy or ty, sy + st.h - 1
	if xb > tx + T - 1 then xb = tx + T - 1 end
	if yb > ty + T - 1 then yb = ty + T - 1 end
	if xa > xb or ya > yb then return 4 end
	local cells, L, PRI, OWN = st.cells, m.L, m.PRI, m.OWN
	for y = ya, yb do
		local k = (y - sy) * w + xa - sx + 1
		local i = (y - ty) * T + xa - tx + 1
		for x = xa, xb do
			local v = byte(cells, k)
			local p = PRI[i]
			if v >= p then	-- whose cell this is: the wall zone first, then the strongest light, then whoever is near
				PRI[i] = v + 1
				OWN[i] = rec
			elseif v + 1 == p then	-- two alike: always the same one, in whatever order they come
				local o = OWN[i]
				if rec.x < o.x or rec.x == o.x and (rec.y < o.y or rec.y == o.y and rec.g < o.g) then OWN[i] = rec end
			end
			if v == 128 then L[i] = -100000	-- under a roof: no light on the ground, whatever the neighbors add
			elseif v > 128 then L[i] = L[i] + v - 128
			else L[i] = L[i] + v end
			k, i = k + 1, i + 1
		end
	end
	return (xb - xa + 1) * (yb - ya + 1)
end
local function tile_end(m)
	local L, PRI, OWN = m.L, m.PRI, m.OWN
	local rows, any = m.tiles[m.tile], false
	if not rows then rows = {} end
	local i = 1
	for y = 1, T do
		local some = false
		for x = 1, T do
			local own = OWN[i]
			if own then
				local l = L[i] * 2
				buf[x] = char(own.z, own.g, l < 0 and 0 or l > 255 and 255 or l, PRI[i] > 128 and own.kind.wall or 0)
				some = true
			else buf[x] = EMPTY end
			i = i + 1
		end
		for x = T + 1, #buf do buf[x] = nil end
		rows[y] = some and concat(buf) or BLANK
		any = any or some
	end
	m.tiles[m.tile] = any and rows or nil
	m.tile = nil
	m.version, m.painted = m.version + 1, m.painted + 1
	return T * T
end

-- Does some of what is waiting, at least one step and then until `units` cells have been looked at (a step is one row of a
-- stamp, one building into one tile, or one tile's rows: about a thousand cells at most). Returns whether more is left
-- and what was used.
function Map:work(units)
	local used = 0
	repeat
		local job = self.job
		if job then
			used = used + stamp_row(job)
			if job.row >= job.h then
				stamps[job.key] = stamp_end(job)
				self.made = self.made + 1
				self.job = nil
			end
		elseif self.first <= #self.waiting then
			local rec = self.waiting[self.first]
			if rec.dead then self.first = self.first + 1
			elseif stamps[rec.key or ""] then	-- the stamp begun for it is done
				rec.stamp = stamps[rec.key]
				self:touch(rec)
				self.first = self.first + 1
			else
				used = used + place(self, rec)
				if rec.stamp then self.first = self.first + 1 end
			end
			if self.first > #self.waiting then self.waiting, self.first = {}, 1 end
		elseif self.tile then
			local list = self.bucket[self.tile]
			if list and self.k <= #list then
				used = used + tile_add(self, list[self.k])
				self.k = self.k + 1
			else used = used + tile_end(self) end
		elseif self.next <= #self.queue then
			used = used + tile_begin(self, self.queue[self.next])
			self.next = self.next + 1
			if self.next > #self.queue then self.queue, self.next = {}, 1 end
		else return false, used end
	until used >= units
	return self:busy(), used
end

-- ---------------------------------------------------------------------------------------------------------------------
-- The file: an uncompressed A8R8G8B8 .dds, the rows from the top; the top row is y0.

function P.dds_header(w, h)
	local function n4(n) return char(n % 256, n / 256 % 256, n / 65536 % 256, n / 16777216) end
	local z = n4(0)
	return "DDS " .. n4(124) .. n4(4111) .. n4(h) .. n4(w) .. n4(w * 4) .. z .. z .. rep(z, 11)
		.. n4(32) .. n4(65) .. z .. n4(32) .. n4(16711680) .. n4(65280) .. n4(255) .. char(0, 0, 0, 255)
		.. n4(4096) .. z .. z .. z .. z
end

function Map:write_begin() return { version = self.version, y = 0 } end
-- Writes `n` more rows to `file` (anything with :write). Returns true when the last row is out; nil and "changed" when
-- the picture was painted on in between, and the file has to be begun again.
function Map:write_rows(state, file, n)
	if state.version ~= self.version then return nil, "changed" end
	local pieces, tw, tiles, lines = self.pieces, self.tw, self.tiles, {}
	for _ = 1, n do
		if state.y >= self.h then break end
		local y = state.y
		local base, row = y / T * tw, y % T + 1
		for tx = 1, tw do
			local rows = tiles[base + tx - 1]
			pieces[tx] = rows and rows[row] or BLANK
		end
		if y == 0 and self.head then pieces[1] = self.head .. string.sub(pieces[1], #self.head + 1) end
		lines[#lines + 1] = concat(pieces)
		state.y = state.y + 1
	end
	file:write(concat(lines))	-- (in one go: the game's files are slow with many small pieces)
	return state.y >= self.h
end

-- One cell's four numbers: light on the ground, how high the building is, height of the ground, light on the walls (for the tests).
function Map:at(cx, cy)
	local rows = self.tiles[cy / T * self.tw + cx / T]
	if not rows then return 0, 0, 0, 0 end
	local k = cx % T * 4
	local b, g, r, a = byte(rows[cy % T + 1], k + 1, k + 4)
	return r, g, b, a
end

return P
end

local MAP = { side = 1024, kinds = {}, shapes = {}, turn = 0 }
G.map, MAP.make_painter = MAP, make_painter	-- (for the tests)
MAP.SHARE = { low = 600, mediumlow = 800, medium = 1000, high = 1500 }

-- The mod's effect in the game's list, between what draws the city and the bloom, so that the glow blooms too.
function MAP.put_in(effect)
	MAP.built = false
	if not MAP.file or not MAP.wanted then return end
	local file = effect_file("glow_file", GLOW_NAME, GLOW_FX)
	if not file then return end
	local at
	for i, stage in ipairs(effect.stages) do
		if stage.pass == "bright_pass_and_down_4x" then at = i - 1 break end	-- (the line before it names its file)
		if stage.pass == "decolorize" then at = i break end
	end
	if not at then return end
	effect.registers[#effect.registers + 1] = { name = "t4light", texture = MAP.file }
	table.insert(effect.stages, at, { name = "T4 Light Map", shader = file, inputs = { "#scene", "#depth", "t4light" }, output = "#screen",
		pass = "glow", predicates = "t4light" })
	MAP.built = MAP.file
end

function MAP.night(level)	-- 0 to 1000, times the strength
	local v = MAP.built and level * (MAP.SHARE[MAP.level] or 1000) / 1000 or 0
	local rules = rawget(_G, "g_T4RULES")
	if v > 0 and rules and rules.light_boost then
		-- (two numbers in one: the darker night's stronger lamps, above the 0 to 1000 of the night)
		v = v - v % 1 + 10000 * rules.light_boost()
	end
	if v ~= MAP.shown and (v > 0 or MAP.shown) then	-- (never used: nothing is touched)
		MAP.shown = v
		hr.SSAODepthScale = v	-- (its only reader in the game is an effect that ours replaces)
		SetPostProcPredicate("t4light", v > 0)
	end
end

function MAP.kind_of(class)
	if MAP.kinds[class] == nil then
		local def = g_Classes[class]
		local kind = false
		if lit_kind(class) then
			local fun = LIT_TOO[class] or def and LIT_KINDS[def.category]
			if RUNWAYS[class] then kind = "work"
			elseif def and OUTDOORS[def.category] or OUTDOORS_TOO[class] then kind = "park"
			elseif def and def.category == "Tourist Accommodations" then kind = "hotel"
			elseif fun then kind = "fun"
			elseif string.find(class, "Shack", 1, true) then kind = "shack"
			elseif def and def:IsKindOf("Home") then kind = "house"
			else kind = "work" end
		end
		MAP.kinds[class] = kind
	end
	return MAP.kinds[class]
end
function MAP.shape_of(bld, class, kind)
	local entity, state = bld:GetEntity(), bld:GetState()
	local key = tostring(entity) .. " " .. tostring(state) .. " " .. tostring(kind)
	local shape = MAP.shapes[key]
	if shape == nil then
		local boxes = parts_of(entity, state)
		local high = boxes[1] and boxes[1].h or 400
		if kind == "park" then boxes = { ground_of(entity, state) or boxes[1] } end
		shape = #boxes > 0 and { boxes = boxes, key = key, high = high } or false
		if shape and kind == "house" and high >= 1200 then shape.flats = true end
		MAP.shapes[key] = shape
	end
	return shape
end

function MAP.list()
	local list = {}
	for class, all in pairs(ClassBuildingsLists) do
		local kind = MAP.kind_of(class)
		for i = 1, kind and #all or 0 do
			local bld = all[i]
			local at = IsValid(bld) and bld:GetPos()
			if at and terrain.IsPointInBounds(at) then
				local shape = MAP.shape_of(bld, class, kind)
				if shape then
					local x, y = at:x(), at:y()
					local to = bld:GetRelativePoint(point(4096, 0, 0))
					list[#list + 1] = { id = bld, x = x, y = y, z = terrain.GetHeight(at), c = to:x() - x, s = to:y() - y,
						shape = shape.boxes, shape_key = shape.key, high = shape.high, kind = shape.flats and "flats" or kind }
				end
			end
		end
	end
	return list
end

-- The piece of the island the picture covers: the city with room to grow. One meter to a dot if that is enough, else two.
function MAP.begin(list)
	local x0, y0, x1, y1, low
	for i = 1, #list do
		local b = list[i]
		x0, y0, x1, y1, low = Min(x0 or b.x, b.x), Min(y0 or b.y, b.y), Max(x1 or b.x, b.x), Max(y1 or b.y, b.y), Min(low or b.z, b.z)
	end
	if not x0 then return end
	local side = MAP.side
	local cell = Max(x1 - x0, y1 - y0) + 24000 <= side * 100 and 100 or 200
	local width, height = terrain.GetMapSize()
	local function corner(a, b, size) return Max(0, Min((a + b) / 2 - side * cell / 2, size - side * cell)) / 100 * 100 end
	local x, y, z = corner(x0, x1, width), corner(y0, y1, height or width), (low - 3000) / 50 * 50
	MAP.painter = MAP.painter or make_painter()
	local m = MAP.painter.new{ x0 = x, y0 = y, cell = cell, w = side, h = side, z0 = z, zstep = 50 }
	local function number(n) return string.char(n / 65536 % 256, n / 256 % 256, n % 256, 255) end
	m.head = number(x / 10) .. number(y / 10) .. number(cell / 10) .. number(z / 50 + 1000)
	m.area = { x + 3000, y + 3000, x + side * cell - 3000, y + side * cell - 3000 }
	MAP.map = m
end
function MAP.outside(list)	-- the city has grown past the picture
	local a = MAP.map.area
	for i = 1, #list do
		local b = list[i]
		if (b.x < a[1] or b.y < a[2] or b.x > a[3] or b.y > a[4]) and MAP.map.cell == 100 then return true end
	end
end

-- The file: begun, then a few rows in each frame (no waiting in here: this runs inside a pcall, which cannot be left).
function MAP.write_end()
	if MAP.out then MAP.out.file:close() MAP.out = nil end
end
function MAP.write()
	local m, out = MAP.map, MAP.out
	if not out then
		-- Never the one the engine has: it would go on showing what it read before. So the turn changes when a file is
		-- finished, not when it is begun: a choice in Mod Options can stop one half way.
		out = { map = m, name = DIR .. "light_" .. (1 - MAP.turn) .. ".dds", state = m:write_begin() }
		pcall(io.createpath, DIR)
		out.file = io.open(out.name, "wb")
		if not out.file then MAP.failed = "cannot write " .. out.name return end
		out.file:write(MAP.painter.dds_header(m.w, m.h))
		MAP.out = out
	end
	if out.map ~= m then MAP.write_end() return end
	if not m:write_rows(out.state, out.file, 64) then return end
	MAP.write_end()
	MAP.file, MAP.version, MAP.turn = out.name, m.version, 1 - MAP.turn
	-- The engine keeps a picture under its name after it is no longer used, and would show that one again. ReloadTexture does
	-- not help; UnloadTexture does, and it gives the memory back. (It is not the one in use now.)
	if rawget(_G, "UnloadTexture") then pcall(UnloadTexture, out.name) end
	wrap_picture()
	rebuild()
	MAP.shown = nil
end

function MAP.tick()
	if not city_there() then MAP.map = nil MAP.night(0) return 500 end
	if saving() then return 250 end
	local dark = watch_dusk()
	if not dark and MAP.built then MAP.night(0) return 250 end
	if MAP.out then
		MAP.write()
		return 0
	end
	if MAP.map and MAP.map:busy() then
		MAP.map:work(4000)
		MAP.night(night_level(GameTime()))
		return 0
	end
	local now = RealTime()
	if not MAP.looked or now - MAP.looked > 2000 or now < MAP.looked then
		MAP.looked = now
		local list = MAP.list()
		if not MAP.map or MAP.outside(list) then MAP.begin(list) end
		if MAP.map then MAP.map:update(list) end
	elseif MAP.map and MAP.map.version ~= MAP.version and (not MAP.written or now - MAP.written > 6000 or now < MAP.written) then
		MAP.written = now
		MAP.write()
	end
	MAP.night(MAP.version and night_level(GameTime()) or 0)
	return dusk.turned and 0 or 50
end
function MAP.forget() MAP.write_end() MAP.map, MAP.version, MAP.looked, MAP.written = nil, nil, nil, nil MAP.kinds, MAP.shapes = {}, {} end
function OnMsg.PostDoneMap() MAP.forget() pcall(MAP.night, 0) end

function MAP.works() return MAP.wanted and MAP.built and not MAP.failed end

-- THE MOON FADES TOWARD THE GROUND (the owner, 2027-01-01: "tops get full moon and pretty much everying down to like 2m
-- gets the full moon and it tapers to zero from there to the ground"; then, having seen it: "too dark. I want it to
-- reach the ground but maybe at a low level. avoiding those black blotches"). So from 2 m down the moon and sky are
-- taken away little by little, and under it all lies a floor ("something that keeps a floor so we don't have these
-- blotches"): no dot goes below G.ground_floor percent of the brightness it has without the fade, counted above the
-- night look's black point, which is where the black patches came from. Lamps are not touched. It needs the mod's own
-- shade (picture.fx, Ground_ps) and a changed HR/DeferredShading.fx; without that file nothing shows.
do
	-- rows: the island's heights, one text a row, as they go into the picture. first, later: rows looked at in one pass,
	-- while the picture is new and afterwards.
	local FADE = { side = 1024, turn = 0, level = 0, writes = 0, first = 8, later = 2 }
	if G.fade_thread and rawget(_G, "IsValidThread") and IsValidThread(G.fade_thread) then DeleteThread(G.fade_thread) end
	G.fade = FADE
	function FADE.row_of(j, width)
		local char, step = string.char, width / (FADE.side * 2)
		local y, row = step * (2 * j + 1), {}
		for i = 0, FADE.side - 1 do
			local h = Clamp(terrain.GetHeight(point(step * (2 * i + 1), y)), 0, 65535)
			row[i + 1] = char(0, h % 256, h / 256, 255)
		end
		if j == 0 then local m = width / 100 row[1] = char(0, m % 256, m / 256, 255) end
		return table.concat(row)
	end
	local function strength(v)	-- (hr.SSAODepthScale is read only by effects that the mod puts in place of the game's)
		if v ~= FADE.shown and (v > 0 or FADE.shown) then FADE.shown = v hr.SSAODepthScale = v end
	end
	local function stop()
		if FADE.out then FADE.out.file:close() FADE.out = nil end
		FADE.rows, FADE.file, FADE.goal = nil, nil, nil
		strength(0)
	end
	-- A few rows at a time, over and over, so that the picture follows what is built: building flattens the ground.
	local function look_at_ground()
		local width = terrain.GetMapSize()
		if not FADE.rows then FADE.rows, FADE.at, FADE.done, FADE.dirty = {}, 0, 0, false end
		local rows = FADE.rows
		for _ = 1, FADE.done < FADE.side and FADE.first or FADE.later do
			local row = FADE.row_of(FADE.at, width)
			if rows[FADE.at + 1] ~= row then rows[FADE.at + 1], FADE.dirty = row, RealTime() end
			FADE.at = (FADE.at + 1) % FADE.side
			if FADE.done < FADE.side then FADE.done = FADE.done + 1 end
		end
	end
	local function write_ground()	-- 128 rows a pass
		local out = FADE.out
		if not out then
			-- (the name the engine does not have in use; it keeps a picture under its name, so that one is unloaded after)
			out = { name = DIR .. "ground_" .. (1 - FADE.turn) .. ".dds", y = 0 }
			pcall(io.createpath, DIR)
			out.file = io.open(out.name, "wb")
			if not out.file then FADE.failed = "cannot write " .. out.name return end
			MAP.painter = MAP.painter or make_painter()
			out.file:write(MAP.painter.dds_header(FADE.side, FADE.side))
			FADE.out, FADE.dirty = out, false
		end
		out.file:write(table.concat(FADE.rows, "", out.y + 1, out.y + 128))
		out.y = out.y + 128
		if out.y < FADE.side then return end
		out.file:close()
		FADE.out, FADE.file, FADE.turn = nil, out.name, 1 - FADE.turn
		FADE.writes = FADE.writes + 1
		if rawget(_G, "UnloadTexture") then pcall(UnloadTexture, out.name) end
		wrap_picture()
		rebuild()
	end
	local function tick()
		if not G.ground_fade or not city_there() then stop() return 500 end
		if saving() then return 250 end
		if MAP.wanted then return 500 end	-- (the light map has the number then)
		if not G.shade_built then strength(0) return 500 end	-- (ambient occlusion is off)
		local now, whole = GameTime(), DayNightCycle.transition_interval
		local goal = type(DayNightCycle.current) == "string" and string.find(DayNightCycle.current, "Night", 1, true) and 1000 or 0
		if goal ~= FADE.goal then	-- (as the lamps do: over the hour in which the sky changes)
			FADE.from, FADE.turned = FADE.goal and FADE.level or goal, now
			FADE.goal = goal
		end
		local passed = now - FADE.turned
		if IsPaused() or passed < 0 or passed >= whole then FADE.from, passed = goal, whole end
		FADE.level = FADE.from + (goal - FADE.from) * passed / whole
		if goal == 0 and FADE.level == 0 then strength(0) return 250 end
		look_at_ground()
		if FADE.out or FADE.done >= FADE.side and FADE.dirty and (not FADE.file or RealTime() - FADE.dirty > 1500) then write_ground() end
		strength(FADE.file and FADE.level > 0 and FADE.level + 10000 * Clamp(G.ground_floor, 0, 100) or 0)
		return (FADE.done < FADE.side or FADE.out) and 0 or 50
	end
	FADE.shaded = G.own_shader("DeferredShading.fx")	-- (without it the work would show nothing)
	function FADE.start()
		if not G.ground_fade or not FADE.shaded or FADE.failed or G.fade_thread and IsValidThread(G.fade_thread) then return end
		G.fade_thread = CreateRealTimeThread(function()
			while not FADE.failed do
				local ok, wait = pcall(tick)
				if not ok then FADE.failed = tostring(wait) break end
				if wait > 0 then Sleep(wait) else WaitNextFrame() end
			end
			pcall(stop)
			print("[T4GFX] ground fade: " .. FADE.failed)
		end)
	end
	function OnMsg.PostDoneMap() pcall(stop) end
end
function MAP.switch(on, level)
	MAP.level = level
	MAP.wanted = on and not MAP.failed
	if not MAP.wanted or MAP.all ~= lamps.all then MAP.forget() end	-- (another brightness needs no other picture)
	MAP.all = lamps.all
	if MAP.wanted and MAP.hold_screen then MAP.hold_screen() end
	if not MAP.wanted then
		MAP.night(0)
		if MAP.built then MAP.file = nil rebuild() end
		return
	end
	if IsValidThread(MAP.thread) then return end
	MAP.thread = CreateRealTimeThread(function()
		while MAP.wanted do
			local ok, wait = pcall(MAP.tick)
			if not ok or MAP.failed then
				print("[T4GFX] light map: " .. tostring(MAP.failed or wait) .. "; the lamps do it alone")
				MAP.failed, MAP.wanted = MAP.failed or "error", false
				MAP.file = nil
				pcall(MAP.night, 0)
				rebuild()
				break
			end
			if wait > 0 then Sleep(wait) else WaitNextFrame() end
		end
		MAP.thread = false
	end)
end

-- A city loaded at night is shown when its lights are there: the loading screen stays up while the light map is
-- painted, instead of the lights coming on all at once a few seconds later. Never longer than MAP.HOLD, so nothing
-- that goes wrong with the lights can keep anybody at a black screen.
MAP.HOLD = 10000	-- milliseconds
function MAP.ready()
	if not MAP.wanted or MAP.failed or not city_there() or dusk.dark == false then return true end
	return dusk.dark and MAP.built and MAP.version ~= nil and MAP.map ~= nil and MAP.map.version == MAP.version
		and not MAP.out and not MAP.map:busy() and (MAP.shown or 0) > 0 and true or false
end
local function hold_loading_screen()
	local close = rawget(_G, "LoadingScreenClose")
	if type(close) ~= "function" or close == G.close_screen then return end
	G.close_screen = function(id, reason, ...)
		if id == "idLoadingScreen" and MAP.wanted and coroutine.running() then
			local from = RealTime()
			while RealTime() >= from and RealTime() - from < MAP.HOLD do
				local ok, ready = pcall(MAP.ready)
				if not ok or ready then break end
				Sleep(50)
			end
			if RealTime() - from > 500 then print("[T4GFX] loading screen held " .. (RealTime() - from) .. " ms for the night lights") end
		end
		return close(id, reason, ...)
	end
	rawset(_G, "LoadingScreenClose", G.close_screen)
end
MAP.hold_screen, G.hold_loading_screen = hold_loading_screen, hold_loading_screen

-- FEWER LAMPS FAR AWAY ("Fewer lights far away" in Mod Options; only where the list of lights is long). A lamp costs
-- time in every frame it is in the picture: the 5,558 of the biggest test city took a frame from 21 to 28 ms zoomed all
-- the way out, and next to nothing close up, where few are in view (2026-12-30). So a building far from the eye keeps its
-- light and gives up lamps. None of its walls goes dark: the lamps stand in another formation, fewer and wider.
--   * The lamps at the foot of the walls gather at the corners: two at opposite corners of a small part of a building,
--     where each lights the two walls that meet there, all four of a larger part, and one more in the middle of a very
--     long wall. So the building is lit from all sides alike, as it is close up.
--   * A door's own lamp goes out if the building has wall lamps.
--   * On a large open place every other lamp stays, like the black squares of a chessboard.
--   * A fountain keeps the beam in its water and loses the glow over it.
-- The washes, the rings higher up on tall buildings, statues, old sites, runways, fields, gardens and all that is placed
-- by hand stay as they are (with every other one of those out, the towers went dark, measured the same day).
-- The lamps that stay slide to their new places and grow wider while the others fade, and all go back the same way when
-- the eye comes closer. In first person every building has all its lamps.

-- Where the wall lamps of a far building stand: { x, y, reach } from its middle, as lamp_places gives them.
function SHAPE.far_walls(boxes)
	local L, far = SHAPE.lod, {}
	local function free(of, x, y)
		for i = 1, #boxes do	-- not inside another part of the building
			if boxes[i] ~= of and within(boxes[i], x, y, 50) then return false end
		end
		for i = 1, #far do	-- nor next to another lamp
			if point(far[i].x - x, far[i].y - y):Len() < L.between then return false end
		end
		return true
	end
	for i = 1, #boxes do
		local o = boxes[i]
		local out = Clamp(o.h / 6, 150, 400)	-- (as lamp_places has it)
		local reach = Clamp(o.h * 9 / 10, 700, o.h >= TALL and 1900 or 2340)
		local oux, ouy, ovx, ovy = o.ux * out / o.u, o.uy * out / o.u, o.vx * out / o.v, o.vy * out / o.v
		local step = Clamp(o.h, 900, 2000)
		local nu, nv = Clamp((o.u + step / 2) / step, 1, 3), Clamp((o.v + step / 2) / step, 1, 3)	-- (lamps at each side, close up)
		-- the four corners, each a little way out from both of its walls; 1 and 2 are opposite, and so are 3 and 4
		local c = { { o.x - oux - ovx, o.y - ouy - ovy }, { o.x + o.ux + o.vx + oux + ovx, o.y + o.uy + o.vy + ouy + ovy },
			{ o.x + o.ux + oux - ovx, o.y + o.uy + ouy - ovy }, { o.x + o.vx - oux + ovx, o.y + o.vy - ouy + ovy } }
		local few, first = nu + nv <= L.two, 1
		if few then	-- (two will do: the pair with more room)
			local a = (free(o, c[1][1], c[1][2]) and 1 or 0) + (free(o, c[2][1], c[2][2]) and 1 or 0)
			local b = (free(o, c[3][1], c[3][2]) and 1 or 0) + (free(o, c[4][1], c[4][2]) and 1 or 0)
			if b > a then first = 3 end
		end
		-- a lamp at a corner lights its walls from one end: all of a wall where there are two, half of it where there are four
		local span = Max(nu == 3 and o.u / 4 or o.u / (few and 1 or 2), nv == 3 and o.v / 4 or o.v / (few and 1 or 2))
		local wide = Clamp(Max(reach * L.wide / 100, span * L.cover / 100), reach, Max(reach, L.most))
		for k = first, few and first + 1 or 4 do
			if free(o, c[k][1], c[k][2]) then far[#far + 1] = { x = c[k][1], y = c[k][2], reach = wide } end
		end
		for side = 1, 2 do	-- the middle of a very long wall, on both sides
			local n, ax, ay, bx, by = nu, o.ux, o.uy, o.vx, o.vy
			local outx, outy = ovx, ovy
			if side == 2 then n, ax, ay, bx, by, outx, outy = nv, o.vx, o.vy, o.ux, o.uy, oux, ouy end
			if n == 3 then
				local x, y = o.x + ax / 2, o.y + ay / 2
				if free(o, x - outx, y - outy) then far[#far + 1] = { x = x - outx, y = y - outy, reach = wide } end
				if free(o, x + bx + outx, y + by + outy) then far[#far + 1] = { x = x + bx + outx, y = y + by + outy, reach = wide } end
			end
		end
	end
	return far
end
-- For every place in a building's list: where its lamp is when the building is far away. place.far = false: it is out;
-- a place of its own: it stands there; nothing: it stays as it is.
function SHAPE.thin(places, boxes, class)
	local L, walls, stay = SHAPE.lod, {}, {}
	for _, p in ipairs(places) do
		if p.wall then walls[#walls + 1] = p end
	end
	local far = SHAPE.far_walls(boxes)
	if #far > 0 and #far < #walls then	-- (else nothing is won, and they stay where they are)
		local taken = {}
		for _, to in ipairs(far) do	-- each far place takes the nearest lamp that is still free
			local best, near
			for _, p in ipairs(walls) do
				local d = point(p.x - to.x, p.y - to.y):Len()
				if not taken[p] and (not best or d < near) then best, near = p, d end
			end
			taken[best] = to
			to.part = (best.part or 100) * L.power / 100
		end
		for _, p in ipairs(walls) do p.far = taken[p] or false end
	end
	-- open ground (not inside the walls of a water park or a zoo: there they are all the light there is)
	local grid = 0
	for _, p in ipairs(places) do
		if p.dry and p.grid then grid = grid + 1 end
	end
	if L.yard and grid >= L.yard_from and not SHAPE.walled[class] then
		for _, p in ipairs(places) do
			if p.dry and p.grid then
				p.far = p.check and { x = p.x, y = p.y, up = p.up, dry = true, part = p.part, reach = p.reach * L.yard / 100 } or false
			end
		end
	end
	-- how far each lamp that stays is from the next one, as `measure` has it for the near ones
	for _, p in ipairs(places) do
		if p.far then stay[#stay + 1] = p.far elseif p.far == nil and p.x then stay[#stay + 1] = p end
	end
	for _, p in ipairs(places) do
		local to = p.far
		if to then
			local gap = 100000
			for _, q in ipairs(stay) do
				if q ~= to and abs((q.up or 0) - (to.up or 0)) < 900 then gap = Min(gap, point(q.x - to.x, q.y - to.y):Len()) end
			end
			to.gap = gap
		end
	end
end
G.far_walls, G.thin = SHAPE.far_walls, SHAPE.thin	-- (for the tests)
-- The far formation of one building, worked out when it is first wanted: for each of its lamps the spot on the map, the
-- reach and the strength (entry.far_at[i] = false: this one is out).
function SHAPE.plan(bld, entry)
	local far, has_walls = {}, false
	entry.far_at, entry.far_reach, entry.far_part = far, {}, {}
	for i = 1, #entry.lamps do
		local place = entry.place[i] or NONE
		has_walls = has_walls or place.wall or false
		if place.far then
			local at, reach, power = SHAPE.stand(bld, place.far)
			if at then far[i], entry.far_reach[i], entry.far_part[i] = at, reach, power end	-- (no ground there: it stays)
		elseif place.far == false then
			far[i] = false
		end
	end
	for i = 1, has_walls and #entry.lamps or 0 do
		if (entry.place[i] or NONE).door then far[i] = false end
	end
end
-- The strength of every lamp of a building, `shown` being the building's own. `moved`: its lamps are on their way
-- between the two formations (entry.lod: 0 with all lamps, LAMP_STEPS in the far one), so their places, their reach and
-- which of them are hidden are set too.
function SHAPE.light(entry, shown, moved)
	local far, t, L = entry.far_at, entry.lod or 0, SHAPE.lod
	if not far then t = 0 end
	local hide = t >= LAMP_STEPS
	for i = 1, #entry.lamps do
		local l = entry.lamps[i]
		if IsValid(l) then
			local part, share = entry.part[i], entry.share[i]
			local to = far and far[i]
			if to == false then	-- (one that is out far away)
				part = part * (LAMP_STEPS - t) / LAMP_STEPS
				if moved and hide ~= entry.hid then
					if hide then l:ClearEnumFlags(const.efVisible) else l:SetEnumFlags(const.efVisible) end
				end
			elseif to then	-- (one that stays: wider, stronger, and not weakened as much for the neighbors' sake)
				part = part + (entry.far_part[i] - part) * t / LAMP_STEPS
				share = share + (100 - share) * L.alone / 100 * t / LAMP_STEPS
				if moved then
					local at = entry.at[i]
					l:SetPos(point(at:x() + (to:x() - at:x()) * t / LAMP_STEPS, at:y() + (to:y() - at:y()) * t / LAMP_STEPS, at:z() + (to:z() - at:z()) * t / LAMP_STEPS))
					l:SetRadius{ from = 0, to = entry.reach[i] + (entry.far_reach[i] - entry.reach[i]) * t / LAMP_STEPS }
						local beam = entry.place[i].beam
						if beam and beam.soft then	-- (straight up and wide open: it stands at a corner, for two walls)
							l:SetAngle((180 - SHAPE.aimed.lean * (LAMP_STEPS - t) / LAMP_STEPS) * 60)
							l:SetSpotAngle(beam.cone + (SHAPE.aimed.far - beam.cone) * t / LAMP_STEPS)
						end
				end
			end
			l:SetIntensity(Min(shown * part / 100 * share / 100, 200))
		end
	end
	if moved then entry.hid = hide end
end
-- Which buildings stand in few lamps: all of them or none, the same at every zoom. ("Light detail" in Mod Options: low
-- is the few. Until 2026-12-30 it went by each building's distance, and the lamps at the foot of the walls went out and
-- came on again as the camera came closer. The owner: "Can we have one consistent lighting system, even if it's cheap
-- and uses fewer lights?") On foot, in first person, every building has all its lamps.
function SHAPE.detail()
	local L, low = SHAPE.lod, false
	if many() and lamps.fewer then
		local walk = rawget(_G, "g_T4WALK")
		low = not (walk and walk.state)
	end
	if not lamps.detail_due and low == L.low then return end
	L.low, lamps.detail_due = low, false
	for bld, entry in pairs(lamps.lit) do
		if low and not entry.far_at then SHAPE.plan(bld, entry) end
		if entry.lod == nil then	-- (new: nothing to see of the change)
			entry.lod, entry.moved, entry.shown = low and LAMP_STEPS or 0, low, false
		end
		entry.far = low
	end
end
G.detail = SHAPE.detail	-- (for the tests)

-- THE LOOK AT EVERY BUILDING (choose, below) goes through the whole city and sorts it: a hitch of some milliseconds, and
-- once a second it nearly always found nothing changed. So first a cheap count: was anything built or torn down, did a
-- place get or lose its staff or a field its plants, did night come or an option change? true: something did.
function SHAPE.changed()
	local seen, diff = lamps.seen, false
	local function note(key, value)
		if seen[key] ~= value then seen[key], diff = value, true end
	end
	note("dark", watch_dusk())
	note("map", G.map.works() and true or false)
	note("all", lamps.all)
	note("many", many() and true or false)
	note("heads", G.heads.on)
	if not many() then	-- (the lamps under what is in the air take places in the short list)
		local n = 0
		for _ in pairs(FLY.lit) do n = n + 1 end
		note("flyers", n)
	end
	local classes = 0
	for class, list in pairs(ClassBuildingsLists) do
		local n = #list
		classes = classes + 1
		note(list, n)	-- (how many, and the newest)
		note(class, list[n] or false)
		local staff, office, field = STAFFED[class], class == "IslandTourOffice", is_field(class)
		if staff or office or field then
			local sum = 0	-- (which of them have staff, a flag, plants)
			for i = 1, n do
				local b = list[i]
				if IsValid(b) and (staff and staffed(b) or office and staffed(b) and b.flag and IsValid(b.flag)
					or field and b.plants and #b.plants > 0) then sum = sum + i end
			end
			note(class .. " with", sum)
		end
	end
	note("classes", classes)
	for bld in pairs(lamps.lit) do diff = diff or not IsValid(bld) end
	return diff
end
-- Is it time to choose anew? Also when it was asked for (lamps.next = nil), when a building still waits for room, when the
-- camera has moved and not all buildings fit in the list, and after half a minute whatever the count says.
function SHAPE.due(spot)
	local changed = SHAPE.changed()
	local moved = lamps.short and spot and lamps.from and lamps.from:Dist2D(spot) > 600
	local age = RealTime() - (lamps.looked or 0)
	return changed or not lamps.next or lamps.pending or moved or age >= 30000 or age < 0
end

-- Which buildings are lit from now on.
local function choose()
	lamps.short, lamps.pending, lamps.looked, lamps.from = false, false, RealTime(), looked_at()
	local gone = false	-- a lit building was torn down: its neighbors have to do without its lamps
	for bld, entry in pairs(lamps.lit) do
		entry.want = false
		local whole = IsValid(bld)
		for i = 1, #entry.lamps do whole = whole and IsValid(entry.lamps[i]) end
		if not whole then
			lamps_off(entry)
			lamps.lit[bld] = nil
			gone = true
		end
	end
	if not watch_dusk() then return end
	if (G.map.works() and true or false) ~= (lamps.by_map or false) then	-- the map has taken over, or given up
		all_lamps_off()
		lamps.by_map = G.map.works() and true or false
	end
	local spot = looked_at()
	local near = {}
	local by_map = lamps.by_map	-- (then only a runway has lamps, places_of: the other buildings need not be looked at)
	for class, list in pairs(ClassBuildingsLists) do
		if (not by_map or RUNWAYS[class]) and (lit_kind(class) or has_doors(class)) then
			for i = 1, #list do
				local bld = list[i]
				if IsValid(bld) and (not STAFFED[class] or staffed(bld)) then
					local far = bld:GetPos():Dist2D(spot)
					if lamps.lit[bld] then far = far / 5 * 4 end	-- (so that two at the edge do not take turns)
					near[#near + 1] = { bld = bld, far = far }
				end
			end
		end
	end
	for _, office in ipairs(not by_map and ClassBuildingsLists.IslandTourOffice or {}) do
		local flag = IsValid(office) and staffed(office) and office.flag
		if flag and IsValid(flag) then near[#near + 1] = { bld = flag, far = flag:GetPos():Dist2D(spot) } end
	end
	table.sort(near, function(a, b) return a.far < b.far end)
	local most = many()
	if not most then	-- (the lamps under what is in the air take places in the short list too)
		most = G.heads.on and LAMPS_WITH_BEAMS or LAMPS
		for _ in pairs(FLY.lit) do most = most - 1 end
	end
	local left, before = most, 0
	for _, entry in pairs(lamps.lit) do before = before + (entry.wanted and 1 or 0) end
	local new, still = false, 0
	for i = 1, #near do
		local bld = near[i].bld
		local places, entry = lamps_of(bld), lamps.lit[bld]
		local need = entry and #entry.lamps - (entry.extra or 0) or #places - SHAPE.faint(places)
		if entry and entry.field and #places == 0 then need, entry = 0, false end	-- (a square gone bare: its lamp goes out)
		if need > left then lamps.short = true break end
		left = left - need
		if entry then
			entry.want = true
			if entry.wanted then still = still + 1 else new = true end
		elseif #places > 0 and lamps.count + need <= most + 20 then	-- (else once the ones going out are gone)
			entry = { lamps = {}, own = {}, part = {}, share = {}, left_out = {}, place = {}, at = {}, reach = {}, hid = false, now = 0, shown = 0, want = true,
				field = is_field(bld.class) }
			lamps.lit[bld] = entry
			lamps_on(bld, entry, places)
			new = true
			lamps.detail_due = true	-- (it comes in the way its distance asks for: SHAPE.detail)
		elseif #places > 0 then
			lamps.pending = true
		end
	end
	for _, entry in pairs(lamps.lit) do entry.wanted = entry.want end
	if new or gone or still < before then share_light() end
end

-- One step of coming on and going out, which is quick, for the buildings the camera comes to or leaves; and the level of the
-- evening, which is slow and the same for all. True while something moves.
local function fade_lamps(at_once)
	local moving, now = false, RealTime()
	local level = night_level(GameTime())
	-- (at dusk and dawn the level moves all the time: the lamps follow it four times a second)
	if dusk.turned and lamps.level and now >= lamps.level_at and now - lamps.level_at < 250 then
		level = lamps.level
	else
		lamps.level, lamps.level_at = level, now
	end
	local step = Clamp(LAMP_STEPS * Clamp(now - (lamps.faded or now), 0, LAMP_TIME) / LAMP_TIME, 1, LAMP_STEPS)
	local slide = Clamp(LAMP_STEPS * Clamp(now - (lamps.faded or now), 0, SHAPE.lod.time) / SHAPE.lod.time, 1, LAMP_STEPS)
	for bld, entry in pairs(lamps.lit) do
		local on = entry.want
		entry.now = at_once and on and LAMP_STEPS or Clamp(entry.now + (on and step or -step), 0, LAMP_STEPS)
		-- (far away it stands in fewer lamps, SHAPE.detail: one step of the way there or back)
		local goal, moved = entry.far and LAMP_STEPS or 0, entry.moved
		if entry.lod and entry.lod ~= goal then
			entry.lod, moved = at_once and goal or entry.lod + Clamp(goal - entry.lod, -slide, slide), true
		end
		-- (a field's lamp has its own strength, which "Light brightness" does not move)
		local shown = (entry.field and field_light() or lamps.strength) * entry.now * level / (LAMP_STEPS * 1000)
		if shown ~= entry.shown or moved then
			entry.shown, entry.moved = shown, false
			SHAPE.light(entry, shown, moved)
		end
		if entry.now == 0 and not entry.want then
			lamps_off(entry)
			lamps.lit[bld] = nil
		elseif entry.now ~= (on and LAMP_STEPS or 0) or (entry.lod or goal) ~= goal then
			moving = true
		end
	end
	lamps.faded = moving and now or nil	-- (the first step after a rest is a small one)
	return moving
end

-- (The buildings are chosen anew once a second, and four times a second while the camera travels.)
-- A ship or a balloon can be off the map, and so can its lamps. The game takes no object there: a lamp put there is
-- reported to the log with a whole stack trace, every frame, and the picture crawls. It stays where it was, dark.
local function lamp_at(l, to, strength)
	if terrain.IsPointInBounds(to) then
		l:SetPos(to)
		l:SetIntensity(strength)
	else
		l:SetIntensity(0)
	end
end
-- The lamps go where their ship goes, and are written only when something has changed.
function SHAPE.float.move()
	local F, level = SHAPE.float, night_level(GameTime()) * (lamps.strength or 0) / 200	-- (Light brightness holds for ships too)
	for thing, ship in pairs(F.lit) do
		local at = IsValid(thing) and thing:GetVisualPos()
		if not at or at == InvalidPos() then
			F.off(ship)
			F.lit[thing] = nil
		else
			local angle, sea = thing:GetVisualAngle(), at:z()
			if not sea then sea = terrain.IsPointInBounds(at) and terrain.GetWaterHeight(at) or GetSeaLevel() end
			if at:x() ~= ship.x or at:y() ~= ship.y or sea ~= ship.z or angle ~= ship.angle or level ~= ship.level then
				ship.x, ship.y, ship.z, ship.angle, ship.level = at:x(), at:y(), sea, angle, level
				local c, s = cos(angle), sin(angle)
				for i, l in ipairs(ship) do
					local p = ship.at[i]
					local to = point(at:x() + (p[1] * c - p[2] * s) / 4096, at:y() + (p[1] * s + p[2] * c) / 4096, sea + p[3])
					lamp_at(l, to, Min(FLY.strength * p[5] / 100 * level / 1000, 200))
				end
			end
		end
	end
end
-- Each lamp goes where its flyer goes, every frame. It grows as the flyer leaves the ground.
local function flyers_move()
	local level = night_level(GameTime())
	for thing, one in pairs(FLY.lit) do
		local at = IsValid(thing) and thing:GetVisualPos()
		if not at or at == InvalidPos() or not IsValid(one.l) then
			if IsValid(one.l) then DoneObject(one.l) end
			FLY.lit[thing] = nil
		else
			-- (balloons come in from outside the map, where there is no ground to ask about)
			local ground = terrain.IsPointInBounds(at) and Max(terrain.GetHeight(at), terrain.GetWaterHeight(at) or 0) or GetSeaLevel()
			local z = at:z() or ground
			-- never far enough to reach the ground: else a low flyer drags a round pool of light across the roofs
			local reach = Clamp((z + one.drop - ground - 200) / 100 * 100, 1, one.reach)
			if reach ~= one.to then one.to = reach one.l:SetRadius{ from = 0, to = reach } end
			lamp_at(one.l, at:SetZ(z + one.drop), (one.balloon and FLY.balloon or FLY.strength) * level / 1000 * Clamp((z - ground - 500) / 10, 0, 100) / 100)
		end
	end
end
local function flyers_tick()	-- once a second: who is in the air
	if not lamps.strength or night_level(GameTime()) <= 0 then flyers_off() return end
	for _, class in ipairs(FLY.classes) do
		for _, thing in ipairs(g_Classes[class] and GetObjects{ classes = class, area = "realm" } or {}) do
			if IsValid(thing) and thing:GetPos() ~= InvalidPos() and not FLY.lit[thing] then
				local box = GetEntityBoundingBox(thing:GetEntity())
				local low, tall = box and box:minz() or 0, box and box:sizez() or 1500
				local l = PlaceObject("PointLight")
				l:SetFlags(const.gofAlwaysRenderable)
				l:SetShadow(false)
				l:SetShadowRadius(LAMP_MARK)
				l:SetSpecular(false)
				l:SetColor(FLY.color)
				l:SetIntensity(0)
				l:SetRadius{ from = 0, to = 1 }
				FLY.lit[thing] = { l = l, balloon = thing:IsKindOf("BaseBalloon") and not thing:IsKindOf("Blimp"), reach = Clamp(tall * 2, 2000, 5000), drop = low - Clamp(tall / 4, 300, 900) }	-- (under it)
			end
		end
	end
	SHAPE.float.tick()
	if (next(FLY.lit) or next(SHAPE.float.lit)) and not IsValidThread(FLY.thread) then
		FLY.thread = CreateRealTimeThread(function()
			while next(FLY.lit) or next(SHAPE.float.lit) do
				local ok, why = pcall(flyers_move)
				if ok then ok, why = pcall(SHAPE.float.move) end
				if not ok then print("[T4GFX] flying lamps: " .. tostring(why)) flyers_off() break end
				WaitNextFrame()
			end
		end)
	end
end

-- LIGHTS WAIT FOR A SMOOTH GAME. After a city is loaded or begun, the first frames can take seconds: with the night
-- shading in, the game builds its shaders as it goes. Lamps put up then crashed it in about one load in four, on the
-- thread that draws the smoke, and none did in 13 loads without them (2027-01-01). So no lamp and no headlight is lit
-- until CALM.frames pictures in a row have come quickly, or CALM.most milliseconds have passed.
do
	local CALM = { frames = 60, quick = 100, least = 3000, most = 60000 }
	G.calm_rule = CALM
	function G.wait_for_calm()
		if not rawget(_G, "WaitNextFrame") then return end
		G.unsettled = (G.unsettled or 0) + 1
		local mine = G.unsettled
		CreateRealTimeThread(function()
			local start, good = RealTime(), 0
			while mine == G.unsettled and RealTime() - start < CALM.most and (good < CALM.frames or RealTime() - start < CALM.least) do
				local before = RealTime()
				WaitNextFrame()
				local loading = rawget(_G, "IsGameLoading")	-- (the pictures of the loading screen come quickly and say nothing)
				good = not (loading and loading()) and RealTime() - before < CALM.quick and good + 1 or 0
			end
			if mine ~= G.unsettled then return end	-- (another city has been loaded since)
			G.unsettled = false
			print("[T4GFX] lights wait over after " .. (RealTime() - start) .. " ms")
		end)
	end
end

local function lamps_tick()	-- true: come back soon, else in a quarter of a second
	if not city_there() then all_lamps_off() return end
	if saving() then return end
	local spot = looked_at()
	local traveled = lamps.spot and spot and lamps.spot:Dist2D(spot) > 1200
	if not lamps.next or RealTime() - lamps.next >= (traveled and -750 or 0) then
		light_settings(true, many() and many() + ROOM)	-- (room for the lamps and the headlights)
		if SHAPE.due(spot) then choose() end
		if not FLY.next or RealTime() - FLY.next >= 0 then	-- (once a second, also while the camera travels)
			FLY.next = RealTime() + 1000
			local ok, why = pcall(flyers_tick)
			if not ok and not FLY.told then FLY.told = true print("[T4GFX] flying lamps: " .. tostring(why)) end
		end
		lamps.next, lamps.spot = RealTime() + 1000, spot
	end
	watch_dusk()
	SHAPE.detail()
	local moving = fade_lamps(lamps.back)
	lamps.back = false
	return moving
end
G.lamps_tick = lamps_tick	-- (for the tests)

-- which: "all" buildings, "some" (attractions and the like), or anything else for none. level: "low", "mediumlow",
-- "medium", "high". fewer: "Light detail": "on" (low), "off" (high) or "max"; nothing: as it was.
local function building_lights(which, level, fewer)
	local strength = (which == "all" or which == "some") and (LAMP_STRENGTH[level] or LAMP_STRENGTH.medium)
	local max = lamps.max
	if fewer ~= nil then lamps.fewer, max = fewer == "on", fewer == "max" end
	lamps.detail_due = true
	local all = which == "all"
	if all ~= lamps.all or max ~= lamps.max then	-- (each building gets another number of them)
		all_lamps_off()
		lamps.all, lamps.max = all, max
	end
	if strength and lamps.errors >= 3 then
		if not lamps.told then print("[T4GFX] building lights: not in this game") end
		lamps.told, strength = true, false
	end
	lamps.strength = strength
	lamps.next = nil
	G.map.switch(strength and G.light_map and not G.no_map, level)
	if not strength then
		all_lamps_off()
		light_settings(false)
		return
	end
	if IsValidThread(lamps.thread) then return end
	lamps.thread = CreateRealTimeThread(function()
		while lamps.strength do
			local ok, soon = true, false
			if not G.unsettled then ok, soon = pcall(lamps_tick) end
			if not ok then
				lamps.errors = lamps.errors + 1
				print("[T4GFX] building lights: " .. tostring(soon))
				all_lamps_off()
				if lamps.errors >= 3 then lamps.strength = false end
			end
			Sleep(ok and soon and 40 or 250)
		end
		light_settings(false)
		lamps.thread = false
	end)
end
G.building_lights = building_lights	-- (for Mod Options)

-- Headlights. The engine has a light that shines in a cone (SpotLight), which the game itself never uses. It points straight
-- down until it is turned, and it cannot be fastened to a car at any place but the car's own few, so it is put in front of the
-- car again in every frame. A car drives toward its own -x.
--
-- A car close by has two beams. A car so far away that nobody can tell has one. The one becomes the other in half a second.
-- A beam begins where the lamps are, a little behind the end of the bumper. Farther back (165 was tried) it shines on the hood
-- from inside the car. The cars nearest to the spot the camera looks at come first. Like the lamps, all of it is gone while a
-- save is written.
local BEAMS, BEAMS_ALONE, BEAMS_MAP = 60, 120, 160	-- how many: beside the lamps at buildings, without them, and with the light map, which needs none (the rest is for runways)
local BEAM = { mark = 7742, color = RGB(255, 214, 150), reach = 2300, fade = 500, near = 7000,	-- (near: closer to the eye than this, a car has both)
	up = 90, down = 72 * 60, apart = 70, wide = 56, wide_alone = 62, wide_low = 68, back = 60, back_alone = 70, power = 200, power_two = 170 }
local heads = { on = false, lit = {}, count = 0, errors = 0, next = false, thread = false }
G.heads = heads
local bumper = {}	-- how far in front of a car's middle its bumper is, for each kind
local function bumper_of(car)
	local kind = car:GetEntity()
	if not bumper[kind] then
		local all = GetEntityBoundingBox(kind)
		bumper[kind] = all and Clamp(-all:minx(), 150, 600) or 290
	end
	return bumper[kind]
end

local function new_beam(class, reach)
	local l = PlaceObject(class)
	l:SetFlags(const.gofAlwaysRenderable)
	l:SetShadow(false)
	l:SetShadowRadius(BEAM.mark)
	l:SetSpecular(false)
	l:SetColor(BEAM.color)
	l:SetIntensity(0)
	l:SetRadius{ from = 0, to = reach }
	heads.count = heads.count + 1
	return l
end
local function beam_away(l)
	if not l then return end
	heads.count = heads.count - 1
	if IsValid(l) then DoneObject(l) end
end
local function beams_off(car)
	local entry = heads.lit[car]
	if not entry then return end
	heads.lit[car] = nil
	beam_away(entry.one)
	beam_away(entry.two)
end
local function all_beams_off()
	for car in pairs(heads.lit) do beams_off(car) end
	heads.next = false
end
G.all_beams_off = all_beams_off

-- Which cars have their lights on from now on: whatever is on the map with somebody at the wheel.
local function choose_cars()
	for _, entry in pairs(heads.lit) do entry.want = false end
	if not watch_dusk() then return end
	local spot, eye = looked_at()
	local near = {}
	for _, car in ipairs(GetObjects{ classes = "RoadVehicle", area = "realm" }) do
		if IsValid(car) and IsValid(car.driver) and car:GetPos() ~= InvalidPos() then
			local far = car:GetPos():Dist2D(spot)
			if heads.lit[car] then far = far / 5 * 4 end	-- (so that two at the edge do not take turns)
			near[#near + 1] = { car = car, far = far }
		end
	end
	table.sort(near, function(a, b) return a.far < b.far end)
	local left = G.map.works() and BEAMS_MAP or lamps.strength and BEAMS or BEAMS_ALONE
	local high = eye:z() and Max(eye:z() - (spot:z() or terrain.GetHeight(spot)), 0) or 0
	if spot == eye then high = 0 end
	for i = 1, #near do
		local car = near[i].car
		local entry = heads.lit[car]
		local away = Max(car:GetPos():Dist2D(eye), high)
		local close = not lamps.fewer and away < (	-- ("Light detail: Low": one wide cone from the middle of the bumper)
			entry and entry.pair and BEAM.near / 8 * 9 or BEAM.near)
		local need = close and 2 or 1
		if need > left then break end
		left = left - need
		local on = burns(car)
		if on and not entry then
			entry = { one = new_beam("SpotLight", BEAM.reach), two = false, now = 0, split = close and BEAM.fade or 0 }
			heads.lit[car] = entry
		end
		if entry then entry.want, entry.pair = on, close end
	end
end

local function toward(now, want, by) return want and Min(now + by, BEAM.fade) or Max(now - by, 0) end
local function aim(car, entry, passed)	-- false: this car's lights are done
	if not IsValid(car) or car:GetPos() == InvalidPos() then return false end
	if not IsValid(entry.one) or entry.two and not IsValid(entry.two) then return false end
	entry.now, entry.split = toward(entry.now, entry.want, passed), toward(entry.split, entry.pair, passed)
	if entry.now == 0 and not entry.want then return false end
	if entry.split > 0 and not entry.two then
		entry.two = new_beam("SpotLight", BEAM.reach)
		entry.shown = false
	elseif entry.split == 0 and entry.two then
		beam_away(entry.two)
		entry.two, entry.shown = false, false
	end
	local at, angle = car:GetVisualPos(), car:GetVisualAngle()
	local x, y, z = at:x(), at:y(), at:z() or terrain.GetHeight(at)
	local alone = lamps.fewer and BEAM.wide_low or BEAM.wide_alone
	local shown = entry.now * 100000 + entry.split * 100 + alone
	if entry.shown ~= shown then
		entry.shown = shown
		local wide = alone + (BEAM.wide - alone) * entry.split / BEAM.fade
		entry.one:SetIntensity((BEAM.power + (BEAM.power_two - BEAM.power) * entry.split / BEAM.fade) * entry.now / BEAM.fade)
		entry.one:SetSpotAngle(wide)
		if entry.two then
			entry.two:SetIntensity(BEAM.power_two * entry.split / BEAM.fade * entry.now / BEAM.fade)
			entry.two:SetSpotAngle(wide)
		end
	elseif x == entry.x and y == entry.y and z == entry.z and angle == entry.angle then
		return true	-- (it stands still)
	end
	entry.x, entry.y, entry.z, entry.angle = x, y, z, angle
	local f = Rotate(point(-1000, 0), angle)
	local fx, fy = f:x(), f:y()
	local function put(l, out, side, up)	-- so far before the middle of the car, so far to the side, so high
		l:SetPos(point(x + (fx * out - fy * side) / 1000, y + (fy * out + fx * side) / 1000, z + up))
	end
	local side = BEAM.apart * entry.split / BEAM.fade
	local out = bumper_of(car) - BEAM.back_alone + (BEAM.back_alone - BEAM.back) * entry.split / BEAM.fade
	local axis = point(fy * 4, -fx * 4, 0)
	put(entry.one, out, side, BEAM.up)
	entry.one:SetAxis(axis)
	entry.one:SetAngle(BEAM.down)
	if entry.two then
		put(entry.two, out, -side, BEAM.up)
		entry.two:SetAxis(axis)
		entry.two:SetAngle(BEAM.down)
	end
	return true
end

local function beams_tick(passed)	-- true: come back in the next frame, else in half a second
	if not city_there() or saving() then all_beams_off() return end
	if not heads.next or RealTime() - heads.next >= 0 then
		if is_dark() then light_settings(true, ROOM) end
		choose_cars()
		heads.next = RealTime() + 700
	end
	for car, entry in pairs(heads.lit) do
		if not aim(car, entry, passed) then beams_off(car) end
	end
	return next(heads.lit) and true or false
end
G.beams_tick, G.BEAM = beams_tick, BEAM	-- (for the tests)

local function headlights(on)
	if on and heads.errors >= 3 then
		if not heads.told then print("[T4GFX] headlights: not in this game") end
		heads.told, on = true, false
	end
	if (on and true or false) ~= heads.on then lamps.next = nil end	-- (the buildings have more lamps without them)
	heads.on = on and true or false
	if not on then
		all_beams_off()
		light_settings(false)
		return
	end
	if IsValidThread(heads.thread) then return end
	heads.thread = CreateRealTimeThread(function()
		local last = RealTime()
		while heads.on do
			local now = RealTime()
			local ok, soon = true, false
			if not G.unsettled then ok, soon = pcall(beams_tick, Clamp(now - last, 0, 200)) end
			last = now
			if not ok then
				heads.errors = heads.errors + 1
				print("[T4GFX] headlights: " .. tostring(soon))
				pcall(all_beams_off)
				if heads.errors >= 3 then heads.on = false end
			end
			if ok and soon then WaitNextFrame() else Sleep(500) end
		end
		light_settings(false)
		heads.thread = false
	end)
end
G.headlights = headlights	-- (for Mod Options)

---------------------------------------------------------------------------------------------------
-- Smoke over burning buildings
-- The game puts a little smoke ("SmokeFire", Game/Particles) on every place of a building that burns: 5 to 6 seconds of
-- it, no higher than a palm. The plume is a second stream in the same definition, larger, slower to go and carried off to
-- one side. So there is nothing new in the city or in a save, a fierce fire smokes more than a small one, and when the
-- fire is out the plume thins and drifts away like the rest.
local PLUME = "megamod: plume"	-- the label by which its parts are known
local function plume_parts()
	local parts = {}
	local function add(class, t)
		local c = rawget(_G, class) or g_Classes[class]
		t.label, t.bins, t.mask, t.override_props, t.stored_values = PLUME, { "B" }, {}, {}, {}
		t.time_period, t.time_start, t.time_stop, t.randomize_period = 0, 0, -1000, 0
		parts[#parts + 1] = c:new(t)
	end
	add("ParticleEmitter", { behavior_type = "Emitter", enabled = true, shader = "Blend", texture = "Textures/particles/clouds.tga",
		normalmap = "Textures/Particles/clouds4.norm.tga", frames = point(2, 2), alpha = { from = 200, to = 255 }, alpha_test = 0,
		angle = { from = 0, to = 360 }, drawing_order = 0, emit_fade = { from = 0, to = 2000 }, lifetime_min = 13000, lifetime_max = 17000,
		max_live_count = 26, parts_per_sec = 170, parts_per_meter = 0, position = point(0, 0, 500), presim_time = 1000, simul_fps = 20,
		size_min = 15, size_max = 20, softness = 400, velocity_min = 0, velocity_max = 0, world_space = true })
	add("ParticleBehaviorPickFrame", { behavior_type = "Texture: Pick frame", anim_type = "Random", world_space = true })
	add("DisplacerCircle", { behavior_type = "Displacer: Circle", inner_radius = 100, outer_radius = 2500, world_space = false })
	add("ParticleBehaviorRandomSpeedSpray", { behavior_type = "Random Speed: Spray", spread_angle = 1800, vel_min = 2500, vel_max = 4500, world_space = false })
	add("ParticleBehaviorGravityWind", { behavior_type = "Gravity Wind", direction = point(300, 160, 1000), acceleration = 350, max_vel = 8000, world_space = true })
	add("ParticleBehaviorResize", { behavior_type = "Resize", start_size_min = 3000, start_size_max = 5000, mid_size = 15000, mid_point = 450,
		end_size = 30000, start_size2_min = 500, start_size2_max = 500, mid_size2 = 500, mid_point2 = -1000, end_size2 = 500 })
	add("ParticleBehaviorFadeInOut", { behavior_type = "Fade In/Out", fade_in_alpha = 210, fade_in_time = 1500, fade_out_alpha = 90, fade_out_time = 6000 })
	add("ParticleBehaviorRotate", { behavior_type = "Rotate", start_rpm_min = -150, start_rpm_max = 150, end_rpm_min = -60, end_rpm_max = 60 })
	add("ParticleBehaviorColorize", { behavior_type = "Colorize", type = "Interpolate through mid", middle_pos = 400,
		start_color_min = RGB(14, 13, 12), start_color_max = RGB(28, 26, 24), mid_color = RGB(52, 49, 46), end_color = RGB(104, 100, 96), world_space = false })
	return parts
end
-- The engine takes the definitions out of the script once, while the game starts: it asks ParticleSystemGetCount how many
-- there are, reads them one by one and has ParticleSystemCleanup empty them. The plume is put in when it asks.
local plume = { on = G.plume_at_start, asked = 0 }
G.plume = plume
local function plume_in()
	local all = rawget(_G, "DataInstances")
	local smoke = all and all.ParticleSystem and all.ParticleSystem.SmokeFire
	if not smoke then return end
	for i = #smoke, 1, -1 do
		if smoke[i].label == PLUME then table.remove(smoke, i) end
	end
	if not plume.on then return end
	for _, part in ipairs(plume_parts()) do smoke[#smoke + 1] = part end
end
local function wrap_count()
	local count = rawget(_G, "ParticleSystemGetCount")
	if not count or count == plume.wrapper then return end
	plume.wrapper = function(...)
		plume.asked = plume.asked + 1
		plume.read = plume.on and true or false
		local ok, err = pcall(plume_in)
		if not ok then print("[T4GFX] smoke: " .. tostring(err)) end
		return count(...)
	end
	rawset(_G, "ParticleSystemGetCount", plume.wrapper)
end
function T4Plume(on)
	plume.on = on and true or false
	plume.stale = plume.asked > 0 and plume.on ~= plume.read	-- (else the engine has still to come, or knows it already)
	return not plume.stale
end
-- Reading them again takes all of them, and not while there is smoke in a city: a change waits until the map is gone
-- (every city that is loaded or begun throws the one before it away first).
function OnMsg.PostDoneMap()
	if not plume.stale then return end
	plume.stale = false
	local ok, err = pcall(function()
		ParticleSystemCleanup()
		dofolder_files("Game/Particles")
		ParticlesReload()
	end)
	if not ok then print("[T4GFX] smoke: " .. tostring(err)) end
end

-- No save should hold a lamp or a headlight. If one does, it goes out here.
function OnMsg.NewMapLoaded() G.wait_for_calm() end
function OnMsg.LoadGame()
	G.wait_for_calm()
	lamps.lit, lamps.count, lamps.next, lamps.seen = {}, 0, nil, {}
	heads.lit, heads.count, heads.next = {}, 0, false
	dusk.dark, dusk.turned = nil, false	-- (another city, another hour: nothing to wait for)
	for _, class in ipairs{ "PointLight", "SpotLight" } do
		pcall(function()
			local all = GetObjects{ classes = class }
			for i = #all, 1, -1 do
				local mark = IsValid(all[i]) and all[i]:GetShadowRadius()
				if mark == LAMP_MARK or mark == BEAM.mark then DoneObject(all[i]) end
			end
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Lightning. While the rain is at its heaviest, the game throws a die every 1.2 seconds of game time and starts
-- a burst of one to three flashes one time in five: a burst about every six seconds at normal speed and every
-- second and a half at the fastest. For a flash it swaps the whole scene to a lighting set of its own,
-- "Lightning" (a white sun, full gain, heavy bloom), which turns the picture white.
-- (Classes/DayNightCycle.lua, ThunderLightning; data/Lightmodel.lua.)
--
-- thunder() below is that routine with two changes:
--   * a flash is the brightness of the rain's own lighting moved lightning_flash percent of the way to "Lightning"
--     and back again, a little with each picture (start_glow, below; the game's is on in one picture and off in
--     another). It is laid over the rain's lighting the way the game lays its flash (the lighting manager's "Editor"
--     layer). The sky, the sun's place and the shadows are left as they are;
--   * bursts are spaced by the clock on the wall, between half and one and a half times lightning_every, so
--     the game's speed does not multiply them. Thunder follows a burst as before.
-- Lightning is only a picture and a sound: nothing in the game's rules reads it, and nothing is saved.
local next_burst, last_look, drawn_for = false, 0, false

local function flash_on()	-- the game's own flash
	local lightning = DataInstances.Lightmodel.Lightning
	LightmodelManager:SetBaseLightmodel(lightning)
	LightmodelManager:FadeIn_Editor(lightning, 0)
end

local function flash_off(cycle)
	local rainy = DataInstances.Lightmodel[cycle.rain.thunder_prev_lm]
	if not rainy then return end
	LightmodelManager:SetBaseLightmodel(rainy)
	LightmodelManager:FadeIn_Editor(rainy, 0)
end
G.flash_on, G.flash_off = flash_on, flash_off	-- (for the test scripts)

-- The glow (lightning_glow), for people whom flashes disturb. One soft swell of light and nothing else:
--   * only the brightness rises (GLOWS). The blend above also moves the sun, and shadows would sweep over the ground;
--   * its clock is the one on the wall, so the game's speed does not make a flash of it, and one picture never takes
--     it further than a quarter of the way up, so a stutter does not either;
--   * one swell, then at least GLOW_REST of quiet. A rain is at its full for about 27 seconds of the game's clock,
--     three or four at 8x speed, so the first comes soon after the light of the rain has settled;
--   * before that it waits: the clouds take ten more seconds of game time to close when the rain begins, and a glow
--     that starts from the finished rain look would begin with a jump.
local GLOWS = { "gain", "sun_color", "sunback_color" }
local GLOW_REST = 5000
local glowing, next_glow, glow_rain, last_glow, rain_since = false, 0, false, false, 0

-- 0 to 1024 and back to 0: slow at the start, at the top and at the end
local function glow_level(clock, up, down)
	local x = clock < up and clock * 256 / up or Max(256 - (clock - up) * 256 / down, 0)
	return x * x * (768 - 2 * x) / 16384
end

-- `strength` (of 102400) of the way from one color to the other, but never more than a fifth brighter (a soft flash: a
-- half): a night sky would otherwise light up far more than a rainy one
local function raised(from, to, strength, light, brighter)
	local r0, g0, b0 = GetRGB(from)
	local r1, g1, b1 = GetRGB(to)
	local most = strength / brighter
	local function part(a, b) return a + Clamp((b - a) * strength / 102400, 0, a * most / Max(light, 1) / 1024) end
	return RGB(part(r0, r1), part(g0, g1), part(b0, b1))
end

local function glow_light(cycle, level, kind)
	local light = Clamp(G[kind.light], 0, 50)
	local rainy, lightning = DataInstances.Lightmodel[cycle.rain.thunder_prev_lm], DataInstances.Lightmodel.Lightning
	local buf = rainy:ToBuf()
	for _, k in ipairs(GLOWS) do
		if buf[k] and lightning[k] then buf[k] = raised(buf[k], lightning[k], light * level, light, kind.brighter) end
	end
	LightmodelManager:FadeIn_Editor(buf, 0)
end

-- Has the change to the rain's light come to its end? By the game's clock, and by the fog the engine is drawing: it
-- has the rain's number, or it has stood still for three seconds.
local fog_seen, fog_since = false, 0
local function light_settled(cycle)
	local rain, rainy = cycle.rain, DataInstances.Lightmodel[cycle.rain.thunder_prev_lm]
	if not rainy or GameTime() < (rain.fade_start_time or 0) + (cycle.advance_notify_interval or 10000) + 300 then return false end
	local get = rawget(_G, "GetSceneParam")
	local ok, fog = pcall(get or error, "FogStart")
	if not ok or type(fog) ~= "number" or type(rainy.fog_start) ~= "number" or abs(fog - rainy.fog_start) <= 1 then return true end
	if fog ~= fog_seen then fog_seen, fog_since = fog, RealTime() end
	return RealTime() - fog_since >= 3000
end

-- The other use of the same swell: the quick, soft flash (Mod Options, "Soft"). Up in lightning_soft_up, down in
-- lightning_soft_down, one to three of them close together. No more than three begin in a second.
local GLOW = { up = "lightning_glow_up", down = "lightning_glow_down", light = "lightning_glow_light", least = 100, brighter = 5 }
local SOFT = { up = "lightning_soft_up", down = "lightning_soft_down", light = "lightning_flash", least = 30, brighter = 2, frame = 40, flashes = 3 }

local function start_glow(cycle, kind)
	kind = kind or GLOW
	local look, manager = cycle.rain.thunder_prev_lm, LightmodelManager
	glowing, last_glow = true, RealTime()
	G.lightning_bursts = G.lightning_bursts + 1
	CreateRealTimeThread(function()
		local up, down = Max(G[kind.up], kind.least), Max(G[kind.down], kind.least)
		local clock, before = 0, RealTime()
		local left = kind.flashes and AsyncRand(kind.flashes) + 1 or 1
		local function pause() return left > 1 and Max(340 - up - down, 0) + AsyncRand(200) or 0 end
		local rest = pause()
		while true do
			WaitNextFrame()
			local now = RealTime()
			clock, before = clock + Clamp(now - before, 1, kind.frame or up / 4), now
			-- another map, another save, or the day has moved on and its own change of light has begun: hands off
			if rawget(_G, "LightmodelManager") ~= manager or rawget(_G, "DayNightCycle") ~= cycle or cycle.current ~= look or cycle.rain.thunder_prev_lm ~= look then break end
			local over = clock >= up + down + rest
			if over and left > 1 then	-- the next flash of the burst
				left, clock, over = left - 1, 0, false
				rest = pause()
			end
			local ok, err = pcall(over and flash_off or glow_light, cycle, glow_level(clock, up, down), kind)
			if not ok then
				G.lightning_errors, G.lightning_error = G.lightning_errors + 1, tostring(err)
				pcall(flash_off, cycle)
			end
			if over or not ok then break end
		end
		glowing, last_glow = false, RealTime()
	end)
end
G.start_glow, G.glow_light, G.glow_level, G.soft_flash_kind = start_glow, glow_light, glow_level, SOFT	-- (for the tests)

local function glow_thunder(self)
	local rain, now, real = self.rain, GameTime(), RealTime()
	if rain.thunder_prev_lm and self.current ~= "Lightning" and self.current ~= rain.thunder_prev_lm then return end	-- (as in thunder, below)
	if rain.thunder_on then	-- a burst of flashes was under way when the glow was chosen, or in the save: end it
		flash_off(self)
		rain.thunder_on = false
	end
	if rain.thunder_sound_waiting and rain.thunder_sound_time < now then
		rain.thunder_sound_waiting = false
		rain.thunder_sound = PlaySound("Thunder")
	end
	if glowing and real - last_glow > 10000 then glowing = false end	-- (its thread went with a map that was left)
	if hr.RainIntensity ~= 100 or glowing or not light_settled(self) then return end
	if glow_rain ~= rain.fade_start_time then	-- a new rain
		glow_rain, next_glow, rain_since = rain.fade_start_time, real + 300 + AsyncRand(1500), real
	end
	if real < next_glow or last_glow and real - last_glow < GLOW_REST then return end
	local every = Max(G.storm or G.lightning_glow_every, 5) * 1000
	if real - rain_since > 60000 then every = every * 3 end	-- a rain that does not end (Mod Options, "Rain")
	next_glow = real + Max(every / 2 + AsyncRand(every), GLOW_REST)
	start_glow(self)
	if not rain.thunder_sound_waiting then
		rain.thunder_sound_waiting = true
		rain.thunder_sound_time = now + 1000 + AsyncRand(2000)
	end
end

local function thunder(self, strength, every)
	local rain = self.rain
	if rain.thunder_prev_lm and self.current ~= "Lightning" and self.current ~= rain.thunder_prev_lm then
		return	-- the time of day has moved on and its own change of lighting is under way: left alone, as in the game
	end
	local now = GameTime()
	if rain.thunder_sound_waiting and rain.thunder_sound_time < now then
		rain.thunder_sound_waiting = false
		rain.thunder_sound = PlaySound("Thunder")
	end
	local soft = strength < 100
	if soft and rain.thunder_on then	-- a burst of hard flashes was under way when the setting was changed, or in the save: end it
		flash_off(self)
		rain.thunder_on = false
	end
	if glowing and RealTime() - last_glow > 10000 then glowing = false end	-- (its thread went with a map that was left)
	if hr.RainIntensity == 100 and not rain.thunder_on and not glowing and now > rain.thunder_current_cooldown and (not soft or light_settled(self)) then
		rain.thunder_current_cooldown = now + rain.thunder_cooldown
		local start
		if every and every > 0 then
			local real = RealTime()
			if not next_burst or drawn_for ~= every or real - last_look > 10000 then	-- a new rain, a changed setting, or the first look after a long pause
				next_burst, drawn_for = real + every * 500 + AsyncRand(every * 1000), every
			end
			last_look = real
			start = real >= next_burst
		else
			start = AsyncRand(100) > 100 - rain.thunder_probability	-- the game's die
		end
		if start and soft then
			start_glow(self, SOFT)
			next_burst = false
			if not rain.thunder_sound_waiting then
				rain.thunder_sound_waiting = true
				rain.thunder_sound_time = now + 1000 + AsyncRand(2000)
			end
		elseif start then
			rain.thunder_count = AsyncRand(3) + 1
			rain.thunder_on = true
			rain.thunder_lightning_on = true
			rain.thunder_time = now
			G.lightning_bursts = G.lightning_bursts + 1
		end
	elseif rain.thunder_on then
		if rain.thunder_lightning_on then
			flash_on()
			if not rain.thunder_sound_waiting then
				rain.thunder_sound_waiting = true
				rain.thunder_sound_time = now + 1000 + AsyncRand(2000)
			end
		else
			flash_off(self)
			rain.thunder_count = rain.thunder_count - 1
			if rain.thunder_count < 1 then
				rain.thunder_on = false
				rain.thunder_current_cooldown = now + rain.thunder_cooldown
				if every and every > 0 then
					last_look = RealTime()
					next_burst, drawn_for = last_look + every * 500 + AsyncRand(every * 1000), every
				end
			end
		end
		if AsyncRand(2) == 0 then
			rain.thunder_lightning_on = not rain.thunder_lightning_on
		end
	end
end

local function wrap_thunder(orig)
	return function(self, ...)
		local strength, every = G.lightning_flash, G.storm or G.lightning_every
		local quiet = G.lightning_glow or strength == 0	-- whoever chose this must not get the white flash because something failed
		if G.thunder_silent then self.rain.thunder_sound_waiting = false end	-- (Mod Options, "Only the picture")
		if quiet and G.lightning_errors >= 3 then return end
		local games_flash = type(strength) ~= "number" or strength >= 100
		local games_pace = type(every) ~= "number" or every <= 0
		if G.lightning_errors >= 3 or (games_flash and games_pace and not quiet) then
			return orig(self, ...)	-- the game's own lightning
		end
		local ok, err
		if G.lightning_glow then ok, err = pcall(glow_thunder, self)
		else ok, err = pcall(thunder, self, games_flash and 100 or strength, not games_pace and every) end
		if not ok then
			G.lightning_errors, G.lightning_error = G.lightning_errors + 1, tostring(err)
			if G.lightning_errors == 3 then
				print("[T4GFX] lightning: failed three times, " .. (quiet and "none" or "the game's own lightning") .. " from here on (" .. tostring(err) .. ")")
			end
			if not quiet then return orig(self, ...) end
		end
	end
end

local function install_lightning()
	local classes = rawget(_G, "g_Classes")
	local C = type(classes) == "table" and classes.DayNightCycleClass or rawget(_G, "DayNightCycleClass")
	if type(C) ~= "table" or type(C.ThunderLightning) ~= "function" then return false end
	if not rawget(C, "T4GFXLightning") then
		C.ThunderLightning = wrap_thunder(C.ThunderLightning)
		C.T4GFXLightning = true
	end
	return true
end

function OnMsg.ClassesGenerate()
	wrap_count()
	pcall(wrap_picture)
	pcall(install_see_through)
	install()
	-- A light fades out 200 to 230 m from the camera; a lit building should be seen from farther away than that.
	local light = rawget(_G, "Light")
	if type(light) == "table" and light.fade_distance_min == 20000 then light.fade_distance_min, light.fade_distance_max = 60000, 70000 end
	local designer = rawget(_G, "OptionsTropico4Designer")
	if designer and designer.Init and not rawget(designer, "T4GFXLists") then
		local init = designer.Init
		designer.T4GFXLists = true
		designer.Init = function(self, ...)
			init(self, ...)
			local D = rawget(_G, "EngineOptionsData")
			if type(D) == "table" and D.ViewDistance and D.Shadows then
				pcall(fit_list, self, "ViewDistance", #D.ViewDistance)
				pcall(fit_list, self, "Shadows", #D.Shadows)
				if type(D.Presets) == "table" then pcall(fit_list, self, "Preset", #D.Presets) end
				if type(D.RenderSize) == "table" then pcall(fit_list, self, "RenderSize", #D.RenderSize) end
			end
			local ok, err = pcall(texture_note, self)
			if not ok then print("[T4GFX] options screen: " .. tostring(err)) end
		end
	end
end

-- The game applies the saved options once at start-up, possibly before the new levels were in its tables.
-- If a saved option uses one of them, apply the saved options again now that they are.
function OnMsg.Autorun()
	local ok, there = pcall(install_lightning)
	if ok and there then
		print("[T4GFX] lightning: " .. (G.lightning_glow and "a glow; without it: " or "") .. "flash " .. tostring(G.lightning_flash) .. "% of the game's, a burst about every " ..
			tostring(G.lightning_every) .. " s (false = the game's own pace)")
	elseif rawget(_G, "DayNightCycleClass") then
		print("[T4GFX] lightning: left as the game has it (" .. tostring(there) .. ")")
	end
	pcall(wrap_picture)
	pcall(install_see_through)
	if not install() then return end
	local storage = rawget(_G, "DeveloperStorage")
	local options = type(storage) == "table" and storage.EngineOptions
	if uses_new_level(options) then
		EngineOptions.ApplyRenderConfig(options)
		print("[T4GFX] saved options applied again: Visibility Distance " .. tostring(options.ViewDistance) ..
			", Shadows " .. tostring(options.Shadows) .. ", Scene Resolution " .. tostring(options.RenderSize))
	end
end

install()
print("[T4GFX] extra Visibility Distance and Shadows levels loaded")

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["Extreme"] = "ﻓﺎﺋﻖ",
	["Maximum"] = "أﻗﺼﻰ ﺣﺪ",
	["Max"] = "اﻷﻗﺼﻰ",
	["Reload to apply"] = "أﻋﺪ اﻟﺘﺤﻤﻴﻞ ﻟﻠﺘﻄﺒﻴﻖ",
	["Recommended"] = "اﻟﻤﻮﺻﻰ ﺑﻪ",
}
WORDS["chinese"] = {
	["Extreme"] = "极高",
	["Maximum"] = "最高",
	["Max"] = "最高",
	["Reload to apply"] = "重新加载后生效",
	["Recommended"] = "推荐",
}
WORDS["french"] = {
	["Extreme"] = "Extrême",
	["Reload to apply"] = "Recharger la partie",
	["Recommended"] = "Recommandé",
}
WORDS["german"] = {
	["Extreme"] = "Extrem",
	["Reload to apply"] = "Neu laden nötig",
	["Recommended"] = "Empfohlen",
}
WORDS["italian"] = {
	["Extreme"] = "Estremo",
	["Maximum"] = "Massimo+",
	["Reload to apply"] = "Ricarica la partita",
	["Recommended"] = "Consigliato",
}
WORDS["japanese"] = {
	["Extreme"] = "エクストリーム",
	["Maximum"] = "最高",
	["Max"] = "最大",
	["Reload to apply"] = "再ロードで反映",
	["Recommended"] = "推奨",
}
WORDS["koreana"] = {
	["Extreme"] = "극한",
	["Maximum"] = "최대",
	["Max"] = "최대",
	["Reload to apply"] = "다시 불러오면 적용",
	["Recommended"] = "권장",
}
WORDS["polish"] = {
	["Extreme"] = "Ekstremalnie",
	["Maximum"] = "Maksimum",
	["Reload to apply"] = "Wczytaj ponownie",
	["Recommended"] = "Zalecane",
}
WORDS["russian"] = {
	["Extreme"] = "Экстрим",
	["Maximum"] = "Максимум",
	["Max"] = "Макс.",
	["Reload to apply"] = "Загрузите заново",
	["Recommended"] = "Оптимальные",
}
WORDS["spanish"] = {
	["Extreme"] = "Extremo",
	["Maximum"] = "Máximo+",
	["Max"] = "Máximo",
	["Reload to apply"] = "Recarga la partida",
	["Recommended"] = "Recomendado",
}
-- [words end]
