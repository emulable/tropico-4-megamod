-- The look rules of the game rules menu in a built city (the downloaded "Heaven Island 2"): how far each Zoom out
-- step goes and what it costs in frames, with the game's haze and without; the Texture sharpness steps side by
-- side; and a first look at what the engine says about its own ambient shadows (SSAO). Loads the save and saves
-- nothing (run with tools/savetest.sh).
local function say(s) print("[UI4K] TEST: LOOK " .. s) FlushLogFile() end
local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
local function fps(ms)
	local r0, frames = RealTime(), 0
	while RealTime() - r0 < ms do WaitNextFrame() frames = frames + 1 end
	return MulDivRound(frames, 1000, RealTime() - r0)
end
local function read(name)
	local ok, v = pcall(function() return hr[name] end)
	return ok and tostring(v) or "(no such setting)"
end
return {
	scenario = "screens",
	ui_size = 675,
	steps = {
		function(h)
			if not load("Heaven Island 2", say, 2) then return end
			local zmin, zmax = cameraRTS.GetZoomLimits()
			say("as loaded: zoom limits " .. tostring(zmin) .. ".." .. tostring(zmax) .. ", zoom " .. tostring(cameraRTS.GetZoom()) .. ", hr.RTSCamera.MaxZoom " ..
				tostring(hr.RTSCamera.MaxZoom) .. ", hr.MipmapLodBias " .. read("MipmapLodBias") .. ", hr.Anisotropy " .. read("Anisotropy") ..
				", choices set in a game " .. tostring(g_T4RULES.applied) .. " times, errors " .. tostring(g_T4RULES.errors))
		end,
		function(h) -- zoom out
			if not rawget(_G, "dlgInGameInterface") then return end
			for _, v in ipairs{ 100, 125, 150, 200 } do
				T4RulesSet("zoom", v)
				local zmin, zmax = cameraRTS.GetZoomLimits()
				cameraRTS.SetZoom(zmax, 0) Sleep(4000)
				local _, look = cameraRTS.GetPosLookAt()
				local eye = camera.GetEye()
				say("ZOOM " .. v .. "%: limit " .. tostring(zmax) .. ", camera at " .. tostring(cameraRTS.GetZoom()) .. ", eye " .. (eye:z() - terrain.GetHeight(eye:SetZ(0))) / 100 ..
					" m above the ground, " .. eye:Dist(look) / 100 .. " m from where it looks, " .. fps(2500) .. " frames a second")
				h.shot("zoom_" .. v)
			end
			T4RulesSet("haze", 0) Sleep(2500)
			h.shot("zoom_200_nohaze")
			say("ZOOM 200% with haze 0%: " .. fps(2000) .. " frames a second")
			T4RulesSet("zoom", 150)
			Sleep(1500)
			say("ZOOM back to 150% while the camera was at 200%: camera now at " .. tostring(cameraRTS.GetZoom()))
			Sleep(2500)
			h.shot("zoom_150_nohaze")
			T4RulesSet("haze", 100)
			T4RulesSet("zoom", 100) Sleep(1500)
			local zmin, zmax = cameraRTS.GetZoomLimits()
			say("ZOOM back to 100%: limit " .. tostring(zmax) .. ", camera now at " .. tostring(cameraRTS.GetZoom()))
		end,
		function(h) -- texture sharpness
			if not rawget(_G, "dlgInGameInterface") then return end
			cameraRTS.SetZoom(4500, 0) Sleep(3000)
			for _, v in ipairs{ 0, -500, -1000, 500 } do
				T4RulesSet("sharp", v) Sleep(2500)
				say("SHARPNESS " .. v .. ": hr.MipmapLodBias " .. read("MipmapLodBias") .. ", " .. fps(2000) .. " frames a second")
				h.shot("sharp_" .. (v < 0 and ("minus" .. -v) or v))
			end
			T4RulesSet("sharp", 0)
			say("SHARPNESS back: hr.MipmapLodBias " .. read("MipmapLodBias"))
		end,
		function(h) -- what the engine says about its ambient shadows
			if not rawget(_G, "dlgInGameInterface") then return end
			local t = {}
			for _, n in ipairs{ "EnablePostProcSSAO", "EnablePostProcHFAO", "EnablePostProcLUT", "EnablePostProcBloom", "EnablePostProcSunBeams", "EnablePostProcDOF",
				"SSAORadius", "SSAODepthScale", "ShadowDarkness", "SoftShadows", "FxaaSharpness", "ForceTerrainAmbientOcclusionOff", "TerrainAORes" } do
				t[#t + 1] = n .. " " .. read(n)
			end
			say("SSAO settings: " .. table.concat(t, ", "))
			local ok, depth = pcall(function() return DepthTextureType() end)
			say("SSAO DepthTextureType " .. tostring(ok and depth or ("failed: " .. tostring(depth))) .. "; options: Postprocessing " ..
				tostring(DeveloperStorage.EngineOptions and DeveloperStorage.EngineOptions.Postprocessing) .. ", PostProcessing " ..
				tostring(DeveloperStorage.EngineOptions and DeveloperStorage.EngineOptions.PostProcessing))
			local pp = rawget(_G, "pp_effect")
			if type(pp) == "table" and type(pp.stages) == "table" then
				local names = {}
				for i = 1, #pp.stages do
					local st = pp.stages[i]
					names[#names + 1] = tostring(st.name or st.shader or st[1]) .. (st.predicate and ("[" .. tostring(st.predicate) .. "]") or "")
				end
				say("SSAO post-process stages (" .. #pp.stages .. "): " .. table.concat(names, " > "))
			else
				say("SSAO no pp_effect table in reach (" .. type(pp) .. ")")
			end
			local lm = DataInstances and DataInstances.Lightmodel
			if lm then
				local s = {}
				for _, n in ipairs{ "Morning", "Day", "Clouds", "Rainy", "Sunset", "Night" } do
					local ok, v = pcall(function() return lm[n].pp_ssao_strength end)
					s[#s + 1] = n .. " " .. tostring(ok and v)
				end
				say("SSAO strength in the lighting sets: " .. table.concat(s, ", ") .. "; lighting now " .. tostring(DayNightCycle.current))
			end
			say("END errors " .. tostring(g_T4RULES.errors) .. " (" .. tostring(g_T4RULES.last_error) .. ")")
		end,
	},
}
