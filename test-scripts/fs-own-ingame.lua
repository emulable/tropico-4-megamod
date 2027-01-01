-- The standard in-game check in REAL fullscreen at the saved settings of this PC (takes over the screen).
return {
	width = false, scenario = "game",   -- the game's own saved video mode and UI size
	steps = {            -- run in order by the game scenario
		function(h) -- what the game itself reports in real fullscreen
			local g = rawget(_G, "g_UI4K") or {}
			print("[UI4K] TEST: STATE screen " .. tostring(g.real_w) .. "x" .. tostring(g.real_h) .. ", fullscreen " .. tostring(IsFullScreen())
				.. ", window inactive " .. tostring(terminal.desktop.inactive) .. ", eye " .. tostring(camera.GetEye())
				.. ", text cache " .. tostring(hr.uiTextureWidth) .. "x" .. tostring(hr.uiTextureHeight) .. ", widest piece " .. tostring(g.max_text_w))
		end,
		function(h) -- select the palace by clicking it in the 3D view
			h.click_world(GetObjects{ class = "Palace" }[1]) Sleep(2000) h.shot("infopanel")
			CloseInfoPanel() Sleep(400)
		end,
		function(h) -- almanac, opened with its HUD button
			h.click_id("idAlmanac") Sleep(2500) h.shot("almanac") CloseAlmanac() Sleep(600)
		end,
		function(h) -- edicts
			h.click_id("idEdicts") Sleep(2000) h.shot("edicts") CloseEdictsDlg() Sleep(600)
		end,
		function(h) -- build menu: right-click on open ground
			h.rclick(point(800, 420)) Sleep(1800) h.shot("build") CloseBuildMenu() Sleep(600)
		end,
		function(h) -- tooltip: park the pointer on the treasury readout
			local w = h.by_id("idMoney")
			terminal.SetMousePos(w.box:Center()) Sleep(2500) h.shot("rollover")
		end,
	},
}
