-- The mouse cursor at each UI Size inside a loaded city: over the ground, over the panels, in the pause menu's Options and after
-- Alt+Tab. REAL full screen, 3840x2160, started at 120%. Run through tools\savetest.sh with T4_QUIET=0 T4_MUTE=1 and
-- tools\cursorinfo.ps1 beside it (which reads what Windows shows). Saves nothing.
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens", ui_size = 900,
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: CUR " .. table.concat(t, " ")) FlushLogFile()
			end
			local C = g_T4CURSOR
			-- what reaches the engine
			for _, name in ipairs{ "SetAppMouseCursor", "SetUIMouseCursor", "SetWaitMouseCursorFile" } do
				local o, last = C.orig[name], false
				C.orig[name] = function(...)
					local p = tostring((...))
					if p ~= last then last = p P("ENGINE", os.date("%H:%M:%S"), name, p) end
					return o(...)
				end
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			local function at(x, y, label, ms)	-- in real dots; the pointer moves a little so that the game looks again
				terminal.SetMousePos(point(x, y)) Sleep(120)
				terminal.SetMousePos(point(x + 3, y + 2)) Sleep(ms or 1100)
				P("HOLD", os.date("%H:%M:%S"), label, "| engine has", GetMouseCursor(), "| sixteenths", C.k16, "| inactive", terminal.desktop.inactive)
			end
			local function size(v) g_UI4KParams.ui_size = v UIL.GetScreenSize() terminal.SysEvent("SystemSize") Sleep(300) end
			local function round(where)
				for _, v in ipairs{ 768, 900, 720, 675, 1080, 900 } do size(v) at(700, 600, where .. ", UI lines " .. v) end
			end
			at(700, 600, "city as loaded") at(120, 1700, "over the small map") at(1900, 2100, "bottom edge")
			round("city")
			h.click_id("idMainMenu") Sleep(1500)
			P(h.wizard_state("InGameMainMenuWizard"))
			at(700, 600, "pause menu")
			local wiz = GetDialog("InGameMainMenuWizard")
			if wiz then
				wiz:ActivateState("idOptions") Sleep(1500)
				h.click_id("idVisualsTab") Sleep(500)
				round("options open")
				wiz:ActivateState("idMenu") Sleep(800)
				h.click_id("idResume") Sleep(800)
			end
			P("ALTTAB now") Sleep(9000)	-- (tools\cursorinfo.ps1 -AltTab puts the game away and back)
			at(700, 600, "after Alt+Tab") round("after Alt+Tab")
		end,
	},
}
