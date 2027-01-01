-- What the mod files make of the exe, and which text cache size the engine has. Changes and saves nothing.
return {
	width = false, scenario = "screens", config_early = { LowGpuMemory = true },
	steps = {
		function(h)
			local g, r = rawget(_G, "g_UI4K") or {}, rawget(_G, "g_T4ROADS") or {}
			print("[UI4K] TEST: STATE letter patch " .. tostring(g.patched) .. ", tallest line " .. tostring(g.max_line) .. ", widest piece " .. tostring(g.max_text_w)
				.. ", text cache " .. tostring(hr.uiTextureWidth) .. "x" .. tostring(hr.uiTextureHeight) .. ", LowGpuMemory " .. tostring(rawget(config, "LowGpuMemory")))
			print("[UI4K] TEST: STATE road switch " .. tostring(r.patched) .. ", RoadWidth " .. tostring(const.RoadWidth) .. ", tilt limit " .. tostring(const.RoadMaxTiltAngle)
				.. ", screen " .. tostring(g.real_w) .. "x" .. tostring(g.real_h) .. ", fullscreen " .. tostring(IsFullScreen()))
			h.shot("state")
		end,
	},
}
