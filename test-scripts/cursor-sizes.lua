-- Which cursor does Windows hold at each UI Size? In REAL full screen at 3840x2160, main menu, sizes set through the test
-- override and laid out again as the Options screen does it. Run with T4_QUIET=0 T4_MUTE=1 and tools\cursorinfo.ps1 beside it.
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: CUR " .. table.concat(t, " "))
			end
			local C = g_T4CURSOR
			local function hold(label)
				terminal.SetMousePos(point(900, 1100)) Sleep(150)
				terminal.SetMousePos(point(903, 1103)) Sleep(2200)
				P("HOLD", os.date("%H:%M:%S"), label, "| engine has", GetMouseCursor(), "| sixteenths", C.k16, "| inactive", terminal.desktop.inactive)
			end
			hold("as started")
			for _, v in ipairs{ 900, 1080, 900, 768, 900, 720, 675, 900 } do
				g_UI4KParams.ui_size = v
				UIL.GetScreenSize()
				terminal.SysEvent("SystemSize")
				Sleep(300)
				hold("UI lines " .. v)
			end
		end,
	},
}
