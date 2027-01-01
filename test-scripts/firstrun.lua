-- First start: run with the settings file moved away (the test script does that and puts it back), no video mode
-- forced by the harness. Reports which resolution the game came up in.
return {
	windowed = false, scenario = "screens", native_mode = true,
	steps = {
		function(h)
			local o = DeveloperStorage.EngineOptions or {}
			local sz = UIL.GetScreenSize()
			print("[UI4K] TEST: saved options Width " .. tostring(o.Width) .. " Height " .. tostring(o.Height) .. " Preset " .. tostring(o.Preset) ..
				" | config " .. tostring(config.Width) .. "x" .. tostring(config.Height) .. " fullscreen " .. tostring(config.IsFullscreen) ..
				" | UI layout " .. tostring(sz))
			local info = EngineOptions.hardware_info
			print("[UI4K] TEST: desktop " .. tostring(info.desktop_x) .. "x" .. tostring(info.desktop_y) .. ", video memory " .. tostring(info.videomem) ..
				", modes listed " .. #EngineOptions.video_modes)
			Sleep(1500)
			h.shot("firstrun")
		end,
	},
}
