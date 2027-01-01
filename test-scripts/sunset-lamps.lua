-- Building lights under every sky that has them, with drifting clouds and without: the light shader has a version for each. Saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 3) then return end
			local L = g_T4GFX.lamps
			T4RulesSet("lamps", "all")
			for _, shade in ipairs{ 0, 170 } do
				local a = T4RulesSet("shade", shade)
				for _, sky in ipairs{ "Clouds", "Sunset", "Rainy", "Sunset", "Night" } do
					P("shade", shade, a, "ambient", hr.EnablePostProcSSAO, "sky", sky, T4RulesSet("sky", sky))
					Sleep(3500)
					P("now", DayNightCycle.current, "clouds", hr.EnableClouds, "lamps", L.count, "errors", L.errors)
				end
			end
			h.shot("night")
		end,
	},
}
