-- The larger mouse cursor (mod\t4cursor.lua): the pictures it makes and their click points for every size,
-- then the two options chosen with real clicks in Options > General and applied with OK.
-- Run tools\cursorshot.ps1 beside it: that reads the cursor Windows actually has for the game window.
-- NOTE: pressing OK saves the video options, so the settings file must be put back after this script (batch.sh does).
local function P(...)
	local t = { ... }
	for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
	print("[UI4K] TEST: CUR " .. table.concat(t, " "))
end
local function hold(label)
	local cur = GetMouseCursor()
	P("HOLD", os.date("%H:%M:%S"), label, "| engine has", cur, "| measures", UIL.MeasureImage(cur))
	Sleep(1700)
end
local function set(size, shadow)
	g_UI4KParams.cursor_size, g_UI4KParams.cursor_shadow = size, shadow
	g_T4CURSOR.refresh()
end
local function cycle(tag)
	SetAppMouseCursor("UI/cursor/Cursor.tga") hold(tag .. " arrow")
	SetAppMouseCursor("UI/cursor/DemolishCursor.tga") hold(tag .. " demolish")
	SetAppMouseCursor("UI/cursor/CancelDemolishCursor.tga") hold(tag .. " cancel-demolish")
	SetAppMouseCursor("UI/cursor/Cursor.tga")
	SetWaitMouseCursor(true) hold(tag .. " wait") SetWaitMouseCursor(false)
end
local function open_options(h)
	local wiz = GetDialog("MainMenuWizard")
	if not wiz then P("no MainMenuWizard") return end
	wiz:ActivateState("idOptions") Sleep(2500)
	local dlg = h.by_id("idOptions")
	local a, b = h.by_id("CursorSize"), h.by_id("CursorShadow")
	P("options dialog", dlg and dlg.class, "| CursorSize", a and a.class, a and a.box, "shows", a and a.combo and a.combo:GetText(),
		"| CursorShadow", b and b.class, b and b.box, "shows", b and b.combo and b.combo:GetText())
	return dlg, a, b
end
local function pick(h, ctl, row, rows, name)
	h.click(point(ctl.combo.box:Center():x(), ctl.combo.box:miny() + 13)) Sleep(1200)
	h.shot(name .. "_list")
	local list
	for i = 1, #terminal.desktop.children do
		local c = terminal.desktop.children[i]
		if c.class == "Window" and c.visible then list = c end
	end
	if not list then P("the list did not open") return end
	local row_h = list.box:sizey() / rows
	local at = point(list.box:Center():x() - 30, list.box:miny() + row_h * row - row_h / 2)
	terminal.SetMousePos(at) Sleep(500)
	h.click(at) Sleep(1000)
	P("picked row", row, "control shows", ctl.combo:GetText())
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens",
	steps = {
		function(h)
			local C = rawget(_G, "g_T4CURSOR")
			if not C then P("the cursor script is not loaded") return end
			local U = rawget(_G, "g_UI4K")
			P("start: interface scale", U and U.num, "/", U and U.den, "| game asked for", C.app, "wait", C.waitfile,
				"| saved CursorSize", DeveloperStorage.EngineOptions.CursorSize, "CursorShadow", DeveloperStorage.EngineOptions.CursorShadow)
			hold("as started")
			set(0, true) cycle("original")
			set(100, true) cycle("100% shadow")
			set(100, false) hold("100% plain arrow")
			set(200, true) hold("200% shadow arrow")
			SetAppMouseCursor("UI/cursor/DemolishCursor.tga") hold("200% shadow demolish")
			SetAppMouseCursor("UI/cursor/Cursor.tga")
			set(50, true) hold("50% shadow arrow")
			set(50, false) hold("50% plain arrow")
			set(nil, nil) hold("saved options again")
			local n = 0
			for k, v in pairs(C.made) do n = n + 1 P("made", k, "->", v) end
		end,
		function(h)
			local dlg, size, shadow = open_options(h)
			if not (dlg and size and shadow) then return end
			h.shot("general")
			local g = rawget(_G, "g_UI4K")
			-- the test run forced a windowed video mode: make the options agree with it, or OK would switch the mode
			-- (the saved options say full screen; an off-screen run must not take the screen)
			dlg.options_obj.Resolution = point(-1, -1)
			dlg.options_obj.WindowedResolution = point(g.real_w, g.real_h)
			dlg.options_obj.Vsync = "Off"
			pick(h, size, 6, 7, "size")       -- 150%
			pick(h, shadow, 2, 2, "shadow")   -- Off
			h.shot("general_chosen")
			P("option values", dlg.options_obj.CursorSize, dlg.options_obj.CursorShadow)
			h.click_id("idOK") Sleep(5000)
			P("after OK: saved CursorSize", DeveloperStorage.EngineOptions.CursorSize, "CursorShadow", DeveloperStorage.EngineOptions.CursorShadow,
				"| session", g_T4CURSOR.size, g_T4CURSOR.shadow)
			hold("after OK 150% plain")
		end,
		function(h)
			local dlg, size, shadow = open_options(h)
			if not dlg then return end
			h.shot("general_reopened")
			pick(h, size, 1, 7, "size_original")   -- Original
			h.click_id("idCancel") Sleep(2500)
			P("after Cancel: saved CursorSize", DeveloperStorage.EngineOptions.CursorSize, "| session", g_T4CURSOR.size, g_T4CURSOR.shadow)
			hold("after Cancel still 150% plain")
			-- tooltips keep clear of the cursor by its measured size, in interface units
			local U = rawget(_G, "g_UI4K")
			P("tooltip clearance", UIL.MeasureImage(GetMouseCursor()), "interface units at scale", U.num, "/", U.den)
		end,
	},
}
