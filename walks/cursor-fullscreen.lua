-- The larger mouse cursor (mod\t4cursor.lua) in REAL full screen at the player's own saved settings.
-- Takes over the screen for about a minute and moves the pointer inside the game. Run it only when the screen
-- is free, with T4_MUTE=1, and with tools\screencur.ps1 running beside it: that reads from Windows which cursor
-- is on the real screen, whether Windows shows it, and saves a piece of the screen around the pointer.
-- Saves no option: the sizes are set through the test overrides.
local function P(...)
	local t = { ... }
	for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
	print("[UI4K] WALK: CUR " .. table.concat(t, " "))
end
local function hold(label, ms)
	local C = g_T4CURSOR
	P("HOLD", os.date("%H:%M:%S"), label, "| engine has", GetMouseCursor(), "| sixteenths", C.k16, "shadow", C.sh)
	Sleep(ms or 2600)
end
local function set(size, shadow)
	g_UI4KParams.cursor_size, g_UI4KParams.cursor_shadow = size, shadow
	g_T4CURSOR.refresh()
end
-- frames per second over ms; with sweep, the pointer is moved on every frame (a cursor Windows has to paint
-- itself could cost frames or tear while it moves)
local function fps(ms, sweep, at)
	local t0, n = RealTime(), 0
	while RealTime() - t0 < ms do
		WaitNextFrame() n = n + 1
		if sweep then terminal.SetMousePos(point(at:x() + (n * 3) % 300, at:y() + (n % 40))) end
	end
	return n * 1000 / (RealTime() - t0)
end
return {
	width = false, scenario = "game",   -- the game's own saved video mode and UI size
	steps = {
		function(h)
			local C, U = rawget(_G, "g_T4CURSOR"), rawget(_G, "g_UI4K") or {}
			if not C then P("the cursor script is not loaded") return end
			P("STATE screen", U.real_w, "x", U.real_h, "| full screen", IsFullScreen(), "| window inactive", terminal.desktop.inactive,
				"| interface scale", U.num, "/", U.den, "| saved CursorSize", DeveloperStorage.EngineOptions.CursorSize,
				"CursorShadow", DeveloperStorage.EngineOptions.CursorShadow)
			-- beside the HUD, over open ground: the pointer and something of known size are in one picture
			local at = point(300, terminal.desktop.box:maxy() - 250)
			terminal.SetMousePos(at) Sleep(600)
			hold("1 as the game starts: arrow")
			SetAppMouseCursor("UI/cursor/DemolishCursor.tga") hold("2 demolish")
			SetAppMouseCursor("UI/cursor/Cursor.tga")
			SetWaitMouseCursor(true) hold("3 wait") SetWaitMouseCursor(false)
			set(0, false) hold("4 the game's own arrow (Original, shadow Off)")
			set(0, true) hold("5 Original size with shadow")
			set(100, false) hold("6 automatic size, no shadow")
			set(200, true) hold("7 200% with shadow")
			set(50, true) hold("8 50% with shadow")
			set(nil, nil) hold("9 saved options again")
			-- does a large cursor cost frames? still, then moving on every frame
			for _, c in ipairs{ { 0, false, "the game's own" }, { 100, true, "automatic with shadow" }, { 200, true, "200% with shadow" } } do
				set(c[1], c[2]) Sleep(1200)
				local still = fps(2500)
				local moving = fps(2500, true, at)
				P("FPS", c[3], "| pointer still", still, "| pointer moving", moving)
				terminal.SetMousePos(at)
			end
			set(nil, nil) Sleep(500)
		end,
		function(h) -- a tooltip beside the large cursor
			local w = h.by_id("idMoney")
			if not w then P("no idMoney") return end
			terminal.SetMousePos(w.box:Center()) Sleep(600)
			hold("10 tooltip on the treasury readout", 3200)
			h.shot("rollover")
			P("cursor measures (interface units)", UIL.MeasureImage(GetMouseCursor()))
		end,
	},
}
