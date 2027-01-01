-- The mouse cursor at 120% in a loaded city before and after the screen was really given to another program and back. REAL full screen, 3840x2160, started at 120%. Run through tools\savetest.sh with T4_QUIET=0 T4_MUTE=1 and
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
			P("ALTTAB now")	-- (a script beside this run takes the screen for three seconds and gives it back)
			Sleep(9000)
			for i = 1, 3 do at(700 + i * 40, 600, "after Alt+Tab, look " .. i, 1500) end
			round("after Alt+Tab")
		end,
	},
}
