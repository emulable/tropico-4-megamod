-- Test-run settings read by harness/boot.lua (video mode), harness/dev.lua (trace), harness/test.lua (scenario)
-- and mod/ui4k.lua (scale override).
return {
	width = 2560, height = 1440, windowed = true, -- windowed = false with 3840x2160 for the real thing
	scenario = "menu",   -- menu | mouse | game | frames | resize | tiles | bigtext | settings | screens | outline | ink | measure
	-- width = false,        -- no video override: start from the game's own saved settings
	-- loading_text = "...", -- game scenario: every loading-screen tip becomes this text
	-- keep_settings = false, -- switch off the mod's safe-mode override (run-test.ps1 -CrashMarker tests it)
	-- settings = { Preset = "High", Width = 3840, Height = 2160 }, -- settings scenario: saved through the game's options code
	-- dump_depth = 4,   -- log the window tree this deep after entering the game
	-- scale = { 2, 1 }, -- force a UI scale; leave out to get screen height / 1080
	-- trace = 1500,     -- log the first N engine UI calls (see harness/dev.lua)
	-- trace_game = 300000, -- same, but starting when the game scenario begins loading its map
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
