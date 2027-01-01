-- The standard in-game check at 4K with the UI size forced to the 1080-line layout (100%).
return {
	width = 3840, height = 2160, windowed = false, scenario = "game", ui_size = 1080,
	steps = {            -- run in order by the game scenario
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
			h.rclick(point(1150, 700)) Sleep(1800) h.shot("build") CloseBuildMenu() Sleep(600)
		end,
		function(h) -- tooltip: park the pointer on the treasury readout
			local w = h.by_id("idMoney")
			terminal.SetMousePos(w.box:Center()) Sleep(2500) h.shot("rollover")
		end,
	},
}
