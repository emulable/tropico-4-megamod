-- Frames per second for each candidate setting on its own, in game at 4K, at full zoom-out. Saves nothing.
local function say(s) print("[UI4K] TEST: " .. s) end
local function fps(ms)
	local t0, n = RealTime(), 0
	while RealTime() - t0 < ms do WaitNextFrame() n = n + 1 end
	return n * 1000 / (RealTime() - t0)
end
local ULTRA = { LODDistanceModifier = 150, BillboardDistanceModifier = 150, DistanceModifier = 150, MaxTerrainLOD = 2,
	TerrainLODDistanceModifier = 200, GrassFadeRangeMin = 500, GrassFadeRangeMax = 600, BakedBlendStart = 400, BakedBlendEnd = 440,
	ShadowmapSize = 2048 }
local function case(name, values)
	for k, v in pairs(ULTRA) do hr[k] = v end
	for k, v in pairs(values) do hr[k] = v end
	Sleep(2500)
	say(name .. ": fps " .. fps(2500))
end
local EXTREME = { DistanceModifier = 300, BillboardDistanceModifier = 450, LODDistanceModifier = 450, MaxTerrainLOD = 1,
	TerrainLODDistanceModifier = 400, BakedBlendStart = 1200, BakedBlendEnd = 1320, GrassFadeRangeMin = 1500, GrassFadeRangeMax = 1800 }
local function with(t, more) local r = {} for k, v in pairs(t) do r[k] = v end for k, v in pairs(more) do r[k] = v end return r end
return {
	width = 3840, height = 2160, windowed = false, scenario = "game", ui_size = 1080,
	steps = {
		function(h)
			local zmin, zmax = cameraRTS.GetZoomLimits()
			cameraRTS.SetZoom(zmax, 0) Sleep(4000)
			case("1 ultra (game's top level)", {})
			case("2 shadow map 4096", { ShadowmapSize = 4096 })
			case("3 shadow map 8192", { ShadowmapSize = 8192 })
			case("4 view extreme", EXTREME)
			case("5 view extreme, grass 3000/3500", with(EXTREME, { GrassFadeRangeMin = 3000, GrassFadeRangeMax = 3500 }))
			case("6 view extreme, grass 4000/4800", with(EXTREME, { GrassFadeRangeMin = 4000, GrassFadeRangeMax = 4800 }))
			case("7 view extreme, baked 3200/3520", with(EXTREME, { BakedBlendStart = 3200, BakedBlendEnd = 3520 }))
			case("8 view extreme, objects 600/3000/3000", with(EXTREME, { DistanceModifier = 600, BillboardDistanceModifier = 3000, LODDistanceModifier = 3000 }))
			case("9 view extreme, terrain lod 1000", with(EXTREME, { TerrainLODDistanceModifier = 1000 }))
			case("10 view extreme + shadow 4096", with(EXTREME, { ShadowmapSize = 4096 }))
			case("11 ultra again", {})
		end,
	},
}
