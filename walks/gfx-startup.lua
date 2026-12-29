-- Run after gfx-levels (which leaves Visibility Distance "Maximum" and Shadows "Maximum" saved): are the saved
-- levels in effect after a fresh start, in the menu and in a game? Also frames per second at full zoom-out.
local HR = { "DistanceModifier", "BillboardDistanceModifier", "LODDistanceModifier", "MaxTerrainLOD", "TerrainLODDistanceModifier",
	"BakedBlendStart", "BakedBlendEnd", "GrassFadeRangeMin", "GrassFadeRangeMax", "ShadowmapSize", "ShadowCSMCascades", "ShadowTaps" }
local function state(label)
	local o = DeveloperStorage.EngineOptions
	local t = {}
	for i = 1, #HR do t[i] = HR[i] .. "=" .. tostring(hr[HR[i]]) end
	print("[UI4K] WALK: " .. label .. ": saved ViewDistance " .. tostring(o.ViewDistance) .. ", Shadows " .. tostring(o.Shadows) ..
		", Preset " .. tostring(o.Preset))
	print("[UI4K] WALK: " .. label .. ": " .. table.concat(t, " "))
end
local function fps(ms)
	local t0, n = RealTime(), 0
	while RealTime() - t0 < ms do WaitNextFrame() n = n + 1 end
	return n * 1000 / (RealTime() - t0)
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "game", ui_size = 1080,
	steps = {
		function(h)
			state("after start in game")
			local zmin, zmax = cameraRTS.GetZoomLimits()
			cameraRTS.SetZoom(zmax, 0) Sleep(5000)
			print("[UI4K] WALK: after start in game: fps at full zoom-out " .. fps(3000))
			h.shot("far")
			cameraRTS.SetZoom((zmin + zmax) / 4, 0) Sleep(4000)
			print("[UI4K] WALK: after start in game: fps closer " .. fps(3000))
			h.shot("mid")
		end,
	},
}
