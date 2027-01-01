-- Dev test scenarios, run in the live (DLC) script tree once the main menu is up.
-- Chosen with `scenario = "..."` in ui4k-dev/params.lua:  menu | mouse | game
if not os.getenv("T4_TEST") then return end	-- left behind by a test that was cut off: do nothing (run-test.ps1 sets it)
print("[UI4K] test harness loaded (live DLC tree)")
if rawget(_G, "UI4KDevTrace") then UI4KDevTrace() end
-- keep running and drawing when the window is not the active one (see harness/boot.lua)
pcall(function()
	if rawget(_G, "ForceRunUnfocused") then ForceRunUnfocused(true) end
	hr.RenderUnfocused = 1
	-- a minimised game pauses itself (GameLib.lua, OnMsg.SystemMinimize); in a test the pause is taken back
	function OnMsg.SystemMinimize()
		CreateRealTimeThread(function() Sleep(200) Resume("minimized") print("[UI4K] window was minimised: pause taken back") end)
	end
	print("[UI4K] run unfocused: config " .. tostring(config.RunUnfocused) .. ", forced " .. tostring(rawget(_G, "ForceRunUnfocused") ~= nil))
end)

local params = rawget(_G, "g_UI4KParams") or {}
local shots = 0

local function shot(name)
	shots = shots + 1
	hr.InterfaceInScreenshot = 1
	WriteScreenshot("AppData/ui4k_shot_" .. shots .. "_" .. name .. ".tga")
	Sleep(800) -- the frame is grabbed a little later
	print("[UI4K] screenshot " .. shots .. " " .. name)
end

-- window tree walking -----------------------------------------------------------------------------

local function win_text(win)
	local t = rawget(win, "text")
	if type(t) == "string" and t ~= "" then return t end
end

local function dump(win, depth, max_depth, budget)
	if budget[1] <= 0 or depth > max_depth then return end
	budget[1] = budget[1] - 1
	local t = win_text(win)
	print("[UI4K] " .. string.rep("  ", depth) .. tostring(win.class) .. " id=" .. tostring(rawget(win, "id") or "") ..
		" box=" .. tostring(win.box) .. (win.visible and "" or " HIDDEN") .. (t and (" text=" .. string.sub(t, 1, 40)) or ""))
	for i = 1, #win.children do
		dump(win.children[i], depth + 1, max_depth, budget)
	end
end

local function find(win, pred)
	if pred(win) then return win end
	for i = 1, #win.children do
		local r = win.visible and find(win.children[i], pred)
		if r then return r end
	end
end

local function real(pt) -- virtual UI point -> real screen pixels (what the engine hands to terminal.MouseEvent)
	local g = rawget(_G, "g_UI4K")
	if not g then return pt end
	local p = point(pt:x() * g.num / g.den, pt:y() * g.num / g.den)
	local r = rawget(_G, "g_T4RTL")	-- (the right-to-left test turns the screen round)
	return r and r.mirror and r.MP(p) or p
end

local function click(pt) -- pt in virtual UI coordinates; goes in where the engine's own mouse events go in
	local desktop = terminal.desktop
	local target = (desktop.modal_window or desktop):GetMouseTarget(pt)
	print("[UI4K] click at " .. tostring(pt) .. " -> " .. tostring(target and target.class) .. " id=" .. tostring(target and rawget(target, "id")) ..
		(desktop.modal_window and (" (modal: " .. tostring(desktop.modal_window.class) .. ")") or "") ..
		(desktop.mouse_capture and (" (capture: " .. tostring(desktop.mouse_capture.class) .. ")") or ""))
	terminal.MouseEvent("MousePos", real(pt))
	Sleep(150)
	local r1 = terminal.MouseEvent("LButtonDown", real(pt))
	Sleep(80)
	local r2 = terminal.MouseEvent("LButtonUp", real(pt))
	print("[UI4K] click results: down=" .. tostring(r1) .. " up=" .. tostring(r2))
end

local function rclick(pt)
	terminal.MouseEvent("MousePos", real(pt))
	Sleep(150)
	terminal.MouseEvent("RButtonDown", real(pt))
	Sleep(80)
	terminal.MouseEvent("RButtonUp", real(pt))
end

local function by_id(id)
	return find(terminal.desktop, function(w) return rawget(w, "id") == id and w.visible end)
end

local function click_id(id)
	local w = by_id(id)
	if not w then print("[UI4K] click_id: no visible control " .. id) return false end
	click(w.box:Center())
	return true
end

-- move the real pointer (so the engine's own cursor picking sees it), then click
local function click_world(obj_or_pos)
	if params.quiet then -- the real pointer belongs to whoever is using the PC: select from script instead
		if not IsPoint(obj_or_pos) then print("[UI4K] click_world (quiet): selecting " .. tostring(obj_or_pos.class)) Select(obj_or_pos) end
		return
	end
	local pos = IsPoint(obj_or_pos) and obj_or_pos or obj_or_pos:GetPos()
	local pt = GameToScreen(pos)
	print("[UI4K] click_world: " .. tostring(pos) .. " is at UI point " .. tostring(pt))
	terminal.SetMousePos(pt)
	Sleep(400)
	click(pt)
end

-- the first visible window whose text contains s (capitals ignored)
local function find_text(s, root)
	s = string.upper(s)
	return find(root or terminal.desktop, function(w)
		local t = win_text(w)
		return t and w.visible and string.find(string.upper(t), s, 1, true) and true
	end)
end

local function click_text(s)
	local w = find_text(s)
	if not w then print("[UI4K] click_text: nothing shows '" .. s .. "'") return false end
	click(w.box:Center())
	return true
end

-- list what a screen offers: every visible window that has a text or an id, with its box
local function texts(label, limit)
	local n, max = 0, limit or 70
	print("[UI4K] ---- screen: " .. tostring(label))
	local function walk(w, depth)
		if n >= max or not w.visible then return end
		local t, id = win_text(w), rawget(w, "id")
		if t or (id and id ~= "") then
			n = n + 1
			print("[UI4K]   " .. string.rep(" ", depth) .. tostring(w.class) .. " " .. tostring(id or "") .. " " .. tostring(w.box) ..
				(t and (" '" .. string.gsub(string.sub(t, 1, 60), "\n", " ") .. "'") or ""))
		end
		for i = 1, #w.children do walk(w.children[i], depth + 1) end
	end
	walk(terminal.desktop, 0)
end

local function wait_dialog(name, ms) -- until the dialog is open; returns it
	local waited = 0
	while waited < (ms or 30000) do
		local d = GetDialog(name)
		if d then return d end
		Sleep(250)
		waited = waited + 250
	end
	print("[UI4K] wait_dialog: " .. name .. " did not open")
end

local function wizard_state(name) -- where a wizard is: "<state name> / <open dialog class>"
	local w = GetDialog(name)
	if not w then return "(not open)" end
	local info = w.state_index and w[w.state_index]
	return tostring(info and info[1]) .. " / " .. tostring(w.dialog and w.dialog.class)
end

local helpers = { shot = shot, click = click, rclick = rclick, find = find, dump = dump, win_text = win_text, by_id = by_id,
	click_id = click_id, click_world = click_world, find_text = find_text, click_text = click_text, texts = texts,
	wait_dialog = wait_dialog, wizard_state = wizard_state }

-- scenarios ---------------------------------------------------------------------------------------

local scenarios = {}

function scenarios.menu()
	Sleep(4500)
	shot("menu")
end

-- Go through screens: waits for the main menu, then runs params.steps (functions taking the helpers).
function scenarios.screens()
	Sleep(4500)
	local steps = params.steps or {}
	for i = 1, #steps do
		steps[i](helpers)
	end
end

function scenarios.mouse()
	Sleep(4500)
	dump(terminal.desktop, 0, params.dump_depth or 5, { 140 })
	local target = find(terminal.desktop, function(w)
		local t = win_text(w)
		return t and string.find(string.upper(t), "OPTIONS", 1, true)
	end)
	if not target then
		print("[UI4K] MOUSE TEST: no OPTIONS control found")
		shot("menu")
		return
	end
	local c = point(target.box:minx() + 30, target.box:Center():y()) -- the entry only reacts on its (left-aligned) text
	print("[UI4K] MOUSE TEST: OPTIONS at " .. tostring(target.box) .. ", aiming at " .. tostring(c))
	-- 1. move the real pointer there: the position must come back through the engine as the same virtual point
	terminal.SetMousePos(c)
	Sleep(700)
	print("[UI4K] MOUSE TEST: engine reports pointer at " .. tostring(terminal.GetMousePos()) ..
		" (want " .. tostring(c) .. "), raw " .. tostring(g_UI4K and g_UI4K.orig["terminal.GetMousePos"] and g_UI4K.orig["terminal.GetMousePos"]()))
	shot("hover")
	-- 2. click it
	click(c)
	Sleep(2500)
	shot("clicked")
	dump(terminal.desktop, 0, 3, { 60 })
end

function scenarios.game()
	Sleep(3000)
	local map = params.map
	if not map then
		for i = 1, #MapsDescription do
			local m = MapsDescription[i]
			if m.map ~= "RandomMap" and not m.DLC and not m.no_sandbox then map = m.map break end
		end
	end
	print("[UI4K] GAME TEST: starting sandbox on map " .. tostring(map))
	local menu = GetDialog("MainMenuWizard")
	if menu then
		StoreMainMenuState(menu)
		menu:destroy()
	end
	local P = rawget(_G, "g_UI4KParams")
	if P and P.trace_game and rawget(_G, "UI4KDevTrace") then -- trace engine UI calls from here on
		P.trace = P.trace_game
		UI4KDevTrace()
	end
	if params.loading_text then -- every loading-screen tip becomes this text, so a run does not depend on which tip comes up
		local t = rawget(_G, "tips")
		local was = t and t.GetNextTip
		print("[UI4K] GAME TEST: loading tip forced to: " .. params.loading_text .. " (tips table " .. tostring(t ~= nil) ..
			", sample of a real tip: " .. tostring(was and was()) .. ")")
		-- the loading screen keeps asking until a tip differs from the one before it, so alternate two forms
		local n = 0
		if t then t.GetNextTip = function() n = n + 1 return params.loading_text .. (n % 2 == 0 and " " or "") end end
	end
	if params.loading_shot then -- try to catch the loading screen itself
		CreateRealTimeThread(function()
			Sleep(params.loading_shot)
			shot("loading")
		end)
	end
	OpenDialog("RestartMapWizard", {
		map = map,
		game_type = "Sandbox",
		game_settings = params.game_settings or {},
		avatar_description = PredefinedAvatars[2],
	})
	WaitMsg("EnteringGameplay", 90000)
	print("[UI4K] GAME TEST: in game, map " .. tostring(GetMap()))
	-- keep the view still: the real pointer is usually outside the test window, which would edge-scroll
	hr.CameraRTSDisableMouseScroll = 1
	local palace = GetObjects{ class = "Palace" }[1]
	local function look()
		if palace then cameraRTS.SetCamera(palace:GetRelativePoint(point(2800, 2800, 4000)), palace:GetPos()) end
	end
	look()
	Sleep(1500)
	-- A window that is not the active one (quiet mode) draws from a view that follows the camera only when a script
	-- CHANGES the camera: after a map start it can stay at point zero, looking at the sky. Move it away and back.
	local eye = camera.GetEye()
	if palace and eye:x() == 0 and eye:y() == 0 then
		ViewObject(palace) Sleep(300)
		look() Sleep(300)
		print("[UI4K] GAME TEST: the view had not followed the camera (window not active); set again, eye now " .. tostring(camera.GetEye()))
	end
	Sleep(3900)
	shot("hud")
	if params.dump_depth then dump(terminal.desktop, 0, params.dump_depth, { 200 }) end
	local steps = params.steps
	if steps then
		for i = 1, #steps do
			steps[i](helpers)
		end
	end
end

-- Draws one image through UIL.DrawFrame with many parameter combinations, to learn the engine's rules.
-- Meant for a run WITHOUT the shim (run-test.ps1 -NoShim).
-- Switch video mode while running, the way the options dialog does, then look at the menu and the options dialog.
function scenarios.resize()
	Sleep(4000)
	local o = rawget(_G, "DeveloperStorage") and DeveloperStorage.EngineOptions or {}
	print("[UI4K] RESIZE TEST: saved options: fullscreen " .. tostring(o.Width) .. "x" .. tostring(o.Height) ..
		", window " .. tostring(o.WindowedWidth) .. "x" .. tostring(o.WindowedHeight) .. ", refresh " .. tostring(o.Refresh))
	shot("before")
	if not IsFullScreen() then -- the window size the game remembers must be the real one
		gameTerminalTarget:OnSystemSize()
		print("[UI4K] RESIZE TEST: remembered window size " .. tostring(DeveloperStorage.EngineOptions.WindowedWidth) ..
			"x" .. tostring(DeveloperStorage.EngineOptions.WindowedHeight))
	end
	local to = params.resize_to or { 3840, 2160 }
	local listed = false
	for _, mode in ipairs(EngineOptions.video_modes or {}) do
		if mode.Width == to[1] and mode.Height == to[2] then listed = true end
	end
	print("[UI4K] RESIZE TEST: " .. #(EngineOptions.video_modes or {}) .. " video modes offered, " .. to[1] .. "x" .. to[2] .. " listed: " .. tostring(listed))
	-- build the options the way the dialog does, apply them the way its OK button does, but save nothing
	local obj = EngineOptionsClass:new()
	obj:Load(DeveloperStorage.EngineOptions, AccountStorage.GeneralOptions)
	obj:SetResolution(point(to[1], to[2]))
	local sys, acc = {}, {}
	obj:Save(sys, acc)
	print("[UI4K] RESIZE TEST: applying " .. tostring(sys.Width) .. "x" .. tostring(sys.Height) .. " refresh " .. tostring(sys.Refresh) .. " vsync " .. tostring(sys.Vsync))
	local r1 = EngineOptions.Apply(sys, acc)
	print("[UI4K] RESIZE TEST: first apply returned " .. tostring(r1) .. " (a mode change answers 'ask')")
	Sleep(1500)
	local r2 = EngineOptions.Apply(sys, acc)
	print("[UI4K] RESIZE TEST: second apply returned " .. tostring(r2) .. " (no change should answer true)")
	Sleep(2500)
	local dw, dh = terminal.desktop:GetSize():xy()
	print("[UI4K] RESIZE TEST: desktop is now " .. dw .. "x" .. dh)
	shot("after")
	local w = find(terminal.desktop, function(c)
		local text = win_text(c)
		return text and string.find(string.upper(text), "OPTIONS", 1, true)
	end)
	if w then
		click(point(w.box:minx() + 30, w.box:Center():y()))
		Sleep(2500)
		shot("options")
		local tab = find(terminal.desktop, function(c)
			local text = win_text(c)
			return text and string.find(string.upper(text), "VISUALS", 1, true)
		end)
		if tab then
			click(tab.box:Center())
			Sleep(2000)
			shot("visuals")
		end
	else
		print("[UI4K] RESIZE TEST: OPTIONS entry not found")
	end
	local o2 = rawget(_G, "DeveloperStorage") and DeveloperStorage.EngineOptions or {}
	print("[UI4K] RESIZE TEST: saved options now: fullscreen " .. tostring(o2.Width) .. "x" .. tostring(o2.Height) ..
		", window " .. tostring(o2.WindowedWidth) .. "x" .. tostring(o2.WindowedHeight))
end

-- Does the ENGINE's own tiled frame drawing survive many tiles? (run with -NoShim)
-- Tiles an 8x8 centre piece across a growing area and logs the count before each step, so the last
-- line in the log names the tile count that killed the game.
function scenarios.tiles()
	Sleep(4000)
	local img = params.frame_image or "UI/loadinganimation.tga"
	local isz = UIL.MeasureImage(img)
	local iw, ih = isz:sizex(), isz:sizey()
	local cx, cy = iw / 2, ih / 2
	local center = box(cx, cy, cx + 8, cy + 8)
	local sw, sh = UIL.GetScreenSize():size():xy()
	local cols, rows = 1, 1
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0))
	win:SetSize(point(sw, sh))
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGB(40, 40, 60))
		UIL.SetColor(RGB(255, 255, 255))
		UIL.DrawFrame(img, box(0, 0, iw - 8 + cols * 8, ih - 8 + rows * 8), center, false, false, point(1, 1))
	end
	win:BringToFront()
	local max_cols, max_rows = (sw - iw) / 8, (sh - ih) / 8
	local steps = { { 4, 1 }, { 16, 1 }, { 64, 1 }, { 128, 1 }, { max_cols, 1 }, { max_cols, 2 }, { max_cols, 4 }, { max_cols, 8 },
		{ max_cols, 16 }, { max_cols, 32 }, { max_cols, 64 }, { max_cols, 128 }, { max_cols, max_rows } }
	for i = 1, #steps do
		local c, r = steps[i][1], steps[i][2]
		if c > max_cols then c = max_cols end
		if r > max_rows then r = max_rows end
		print("[UI4K] TILE TEST: about to draw " .. c .. " x " .. r .. " = " .. (c * r) .. " centre tiles (dest " ..
			(iw - 8 + c * 8) .. "x" .. (ih - 8 + r * 8) .. ")")
		cols, rows = c, r
		win:Invalidate()
		Sleep(700)
	end
	print("[UI4K] TILE TEST: survived every step")
	shot("tiles")
end

-- How large can text get before the engine's text renderer dies? (run with -NoShim: sizes are real pixels)
-- Draws long, glyph-rich lines the way the loading screen draws its quotes, at growing font sizes, and logs
-- each size before drawing it, so the last line in the log names the size that killed the game.
function scenarios.bigtext()
	Sleep(4000)
	local words = { "There", "cannot", "be", "a", "crisis", "next", "week.", "My", "schedule", "is", "already", "full.",
		"Politics", "is", "the", "art", "of", "looking", "for", "trouble,", "finding", "it", "everywhere." }
	-- cases: { font size, target line width in pixels }, drawn in order
	local cases = params.bigtext_cases or { { 40, 1700 }, { 60, 2600 }, { 80, 3400 } }
	local face = params.bigtext_face or "GnuolaneRg, %d, aa, bold"
	local mode = params.bigtext_mode or "both" -- stretch | draw | both
	local sw, sh = UIL.GetScreenSize():size():xy()
	local font, label, text = false, "", ""
	local small = UIL.GetFontID("droid, 14, bold")
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0))
	win:SetSize(point(sw, sh))
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGB(40, 40, 60))
		UIL.DrawText(label, point(10, 4), small, RGB(255, 255, 0))
		if not font then return end
		local h = UIL.MeasureText("", font):sizey()
		if mode ~= "draw" then
			UIL.SetFont(font)
			UIL.SetColor(RGB(255, 255, 255))
			UIL.StretchTextShadow(text, box(10, 40, 10, 40), font, RGB(255, 255, 255), RGB(5, 37, 55), 0, point(1, 1), 0, true, 0)
		end
		if mode ~= "stretch" then
			UIL.DrawText(text, point(10, 60 + h), font, RGB(200, 255, 200))
		end
	end
	win:BringToFront()
	for i = 1, #cases do
		local id = UIL.GetFontID(string.format(face, cases[i][1]))
		local s, n = params.bigtext_text or "", 0
		while not params.bigtext_text and UIL.MeasureText(s, id):sizex() < cases[i][2] and n < 2000 do
			n = n + 1
			s = s .. (n > 1 and " " or "") .. words[(n - 1) % #words + 1]
		end
		local m = UIL.MeasureText(s, id)
		label = "size " .. cases[i][1] .. ": line " .. m:sizex() .. " x " .. m:sizey() .. " px, " .. #s .. " chars, mode " .. mode ..
			", widths W " .. UIL.MeasureText("W", id):sizex() .. " M " .. UIL.MeasureText("M", id):sizex() ..
			" @ " .. UIL.MeasureText("@", id):sizex() .. " % " .. UIL.MeasureText("%", id):sizex()
		print("[UI4K] BIGTEXT: about to draw " .. label)
		font, text = id, s
		win:Invalidate()
		Sleep(700)
		if params.bigtext_shots then shot("bigtext" .. cases[i][1]) end
	end
	print("[UI4K] BIGTEXT: survived every case")
	shot("bigtext")
end

-- Writes video settings through the game's own options code, the way its Options dialog does on OK.
-- (The saved file, AppData\Tropico 4\DeveloperStorage.lua, is compressed, so it is not edited by hand.)
-- params.settings = { Preset = "High", Shadows = "Ultra", ..., Width = 3840, Height = 2160 }
function scenarios.settings()
	Sleep(4000)
	local want = params.settings or {}
	local function show(label, o)
		local keys = {}
		for k in pairs(o) do keys[#keys + 1] = tostring(k) end
		table.sort(keys)
		local s = ""
		for i = 1, #keys do s = s .. keys[i] .. "=" .. tostring(o[keys[i]]) .. " " end
		print("[UI4K] SETTINGS " .. label .. ": " .. s)
	end
	show("before", DeveloperStorage.EngineOptions or {})
	local obj = EngineOptionsClass:new()
	obj:Load(DeveloperStorage.EngineOptions, AccountStorage.GeneralOptions)
	if want.Preset then obj:SetPreset(want.Preset) end
	for k, v in pairs(want) do
		if k ~= "Preset" and k ~= "Width" and k ~= "Height" then
			local set = obj["Set" .. k]
			if set then set(obj, v) else obj[k] = v end
		end
	end
	if want.Width and want.Height then obj:SetResolution(point(want.Width, want.Height)) end
	local sys, acc = {}, {}
	obj:Save(sys, acc)
	show("wanted", sys)
	local res = EngineOptions.Apply(sys, acc)
	print("[UI4K] SETTINGS: apply returned " .. tostring(res))
	if res then
		DeveloperStorage.EngineOptions = sys
		SaveDeveloperStorage()
		print("[UI4K] SETTINGS: saved")
	else
		print("[UI4K] SETTINGS: the game refused these options, nothing saved")
	end
	Sleep(3000)
	show("after", DeveloperStorage.EngineOptions or {})
	shot("settings")
end

-- When does outlined text stop being drawn properly? One screenshot per font size; on each, white text with a
-- black outline for several outline thicknesses and line widths. Every line is logged with its place on screen so
-- tools/outline_check.py can read the screenshots and say what was actually drawn.
-- (Run with -NoShim so thickness and sizes are exactly the numbers given.)
local function cache_usage()
	local ok, a, b, c = pcall(UIL.GetTextCacheUsage)
	return ok and (tostring(a) .. " " .. tostring(b) .. " " .. tostring(c)) or ("error " .. tostring(a))
end

function scenarios.outline()
	Sleep(4000)
	print("[UI4K] OUTLINE text cache usage at the main menu: " .. cache_usage())
	local offs = params.outline_offs or { 2, 4 }
	local widths = params.outline_widths or { 400, 600, 700, 800, 1000, 1400, 2000, 2400 }
	local sizes = params.outline_sizes or { 16, 20, 30, 40, 60 }
	local sw, sh = UIL.GetScreenSize():size():xy()
	local filler = "the quick brown fox jumps over the lazy dog and keeps on running through the palm trees "
	local lines = {}
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0))
	win:SetSize(point(sw, sh))
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGB(70, 110, 160))
		for i = 1, #lines do
			local l = lines[i]
			UIL.SetFont(l.font)
			UIL.SetColor(RGB(255, 255, 255))
			if l.off > 0 then
				UIL.StretchTextOutline(l.text, box(l.pt, l.pt), l.font, RGB(255, 255, 255), RGB(0, 0, 0), l.off, 0)
			else
				UIL.DrawText(l.text, l.pt, l.font, RGB(255, 255, 255))
			end
		end
	end
	win:BringToFront()
	for p = 1, #sizes do
		local font = UIL.GetFontID(string.format(params.outline_face or "GnuolaneRg, %d, aa", sizes[p]))
		local h = UIL.MeasureText("", font):sizey()
		lines = {}
		local y = 12
		for i = 1, #offs do
			for j = 1, #widths do
				local text, n = "", 0
				while UIL.MeasureText(text, font):sizex() < widths[j] and n < 3000 do
					n = n + 1
					text = text .. string.sub(filler, (n - 1) % #filler + 1, (n - 1) % #filler + 1)
				end
				local w = UIL.MeasureText(text, font):sizex()
				lines[#lines + 1] = { text = text, pt = point(20, y), font = font, off = offs[i] }
				print("[UI4K] OUTLINE case page " .. p .. " size " .. sizes[p] .. " off " .. offs[i] .. " chars " .. #text ..
					" x 20 y " .. y .. " w " .. w .. " h " .. h)
				y = y + h + 2 * 6 + 4
			end
		end
		win:Invalidate()
		Sleep(900)
		shot("outline" .. p)
		print("[UI4K] OUTLINE page " .. p .. " size " .. sizes[p] .. " text cache usage: " .. cache_usage())
	end
end

-- How wide the engine says pieces of a line are, to see whether widths add up.
function scenarios.measure()
	Sleep(3000)
	local font = UIL.GetFontID(params.measure_font or "GnuolaneRg, 40, aa")
	local list = params.measure_texts or { "", " ", "  ", "a", "a ", " a", "a a", "aa", "over", "over ", "the", "over the", "jumps over ", "jumps over the", "jumps", " over " }
	for i = 1, #list do
		local sz = UIL.MeasureText(list[i], font)
		print("[UI4K] MEASURE '" .. list[i] .. "' = " .. sz:sizex() .. " x " .. sz:sizey())
	end
end

-- Where the engine really puts letters, compared with what MeasureText says: draws each test string in white
-- and logs its measured width; tools/ink.py reads the screenshot for where the ink starts and ends.
function scenarios.ink()
	Sleep(3000)
	local font = UIL.GetFontID(params.ink_font or "GnuolaneRg, 40, aa")
	local list = params.ink_texts
	local sw, sh = UIL.GetScreenSize():size():xy()
	local h = UIL.MeasureText("", font):sizey()
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0))
	win:SetSize(point(sw, sh))
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGB(70, 110, 160))
		for i = 1, #list do
			local pt = point(20, 10 + (i - 1) * (h + 4))
			local where = box(pt, pt)
			if params.ink_box then -- a box of the measured size plus this much on every side
				local sz = UIL.MeasureText(list[i], font)
				where = box(pt:x() - params.ink_box, pt:y() - params.ink_box, pt:x() + sz:sizex() + params.ink_box, pt:y() + sz:sizey() + params.ink_box)
			end
			if params.ink_mode == "outline" then
				UIL.StretchTextOutline(list[i], where, font, RGB(255, 255, 255), RGB(0, 0, 0), params.ink_off or 4, 0)
			elseif params.ink_mode == "shadow" then
				UIL.StretchTextShadow(list[i], where, font, RGB(255, 255, 255), RGB(0, 0, 0), params.ink_off or 4, point(1, 1), 0)
			elseif params.ink_mode == "stretch" then
				UIL.StretchText(list[i], where, font, RGB(255, 255, 255), 0)
			else
				UIL.DrawText(list[i], pt, font, RGB(255, 255, 255))
			end
		end
	end
	win:BringToFront()
	for i = 1, #list do
		print("[UI4K] INK line " .. i .. " y " .. (10 + (i - 1) * (h + 4)) .. " h " .. h .. " measured " .. UIL.MeasureText(list[i], font):sizex() .. " text '" .. list[i] .. "'")
	end
	Sleep(1200)
	shot("ink")
end

function scenarios.frames()
	Sleep(4000)
	local img = params.frame_image or "UI/loadinganimation.tga"
	local isz = UIL.MeasureImage(img)
	local iw, ih = isz:sizex(), isz:sizey()
	print("[UI4K] FRAME TEST: image " .. img .. " is " .. iw .. "x" .. ih)
	local whole = box(0, 0, iw, ih)
	local inner = box(iw / 4, ih / 4, iw * 3 / 4, ih * 3 / 4)
	local bw, bh = iw * 11 / 8, ih * 3 / 2 -- "larger" destination: 1.75 centre tiles across, 2 down
	local cases = {
		-- label, dest w, dest h, center rect, stretch, transparent center, scale
		{ "1 whole same-size tile", iw, ih, whole, false, false, point(1, 1) },
		{ "2 whole smaller tile", iw * 3 / 4, ih * 3 / 4, whole, false, false, point(1, 1) },
		{ "3 whole larger tile", bw, bh, whole, false, false, point(1, 1) },
		{ "4 whole larger STRETCH", bw, bh, whole, true, false, point(1, 1) },
		{ "5 whole smaller STRETCH", iw * 3 / 4, ih * 3 / 4, whole, true, false, point(1, 1) },
		{ "6 inner same-size tile", iw, ih, inner, false, false, point(1, 1) },
		{ "7 inner larger tile", bw, bh, inner, false, false, point(1, 1) },
		{ "8 inner larger STRETCH", bw, bh, inner, true, false, point(1, 1) },
		{ "9 inner larger tile TRANSP", bw, bh, inner, false, true, point(1, 1) },
		{ "10 inner tiny tile", iw * 3 / 8, ih * 3 / 8, inner, false, false, point(1, 1) },
		{ "11 inner larger tile scale2", bw, bh, inner, false, false, point(2, 2) },
		{ "12 inner larger STRETCH scale100", bw, bh, inner, true, false, point(100, 100) },
		{ "13 whole larger tile scale2", bw, bh, whole, false, false, point(2, 2) },
		{ "14 inner larger STRETCH TRANSP", bw, bh, inner, true, true, point(1, 1) },
		{ "15 inner narrow tile", iw * 5 / 8, bh, inner, false, false, point(1, 1) },
	}
	local font = UIL.GetFontID("droid, 14, bold")
	local sw, sh = UIL.GetScreenSize():size():xy()
	local cols = 3
	local cw, ch = 640, 180 -- fixed cells: the same layout at any resolution with a 1920x1080 UI space
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0))
	win:SetSize(point(sw, sh))
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGB(40, 40, 60))
		for i = 1, #cases do
			local c = cases[i]
			local x = ((i - 1) % cols) * cw + 20
			local y = ((i - 1) / cols) * ch + 22
			local dest = box(x, y, x + c[2], y + c[3])
			UIL.DrawSolidRect(box(x - 3, y - 3, x + c[2] + 3, y + c[3] + 3), RGB(255, 0, 255))
			UIL.DrawSolidRect(dest, RGB(0, 90, 0))
			UIL.SetColor(RGB(255, 255, 255))
			UIL.DrawFrame(img, dest, c[4], c[5], c[6], c[7])
			UIL.DrawText(c[1] .. "  dest " .. c[2] .. "x" .. c[3], point(x, y - 21), font, RGB(255, 255, 0))
		end
	end
	win:BringToFront()
	Sleep(1500)
	shot("frames")
end

if params.fontlog and rawget(_G, "UI4KDevFontLog") then UI4KDevFontLog() end

function OnMsg.DlcLoaded()
	CreateRealTimeThread(function()
		-- Lua 5.1 cannot Sleep inside pcall, so the scenario gets its own thread; if it dies we still quit cleanly.
		local name = params.scenario or "menu"
		local done = false
		do -- what the game has saved as its video options (the harness only overrides the video mode)
			local saved = rawget(_G, "DeveloperStorage") and DeveloperStorage.EngineOptions or {}
			local keys = {}
			for k in pairs(saved) do keys[#keys + 1] = tostring(k) end
			table.sort(keys)
			local s = ""
			for i = 1, #keys do s = s .. keys[i] .. "=" .. tostring(saved[keys[i]]) .. " " end
			print("[UI4K] saved options: " .. s)
			print("[UI4K] safe mode flag: " .. tostring(config.IsSafeMode))
		end
		local thread = CreateRealTimeThread(function()
			if params.quiet then
				-- the real pointer stays where it is; the game's own idea of it can still be set
				local fake = false
				local get = terminal.GetMousePos
				terminal.SetMousePos = function(pt) fake = pt terminal.MouseEvent("MousePos", real(pt)) end
				terminal.GetMousePos = function(...) if fake then return fake end return get(...) end
				hr.CameraRTSDisableMouseScroll = 1 -- the real pointer is outside the window, which would scroll the view away
				-- An off-screen run must never take the screen. On 2026-12-25 a test script pressed OK in the options screen while
				-- the saved options said full screen, and the game switched the real display for some 15 seconds.
				local change = ChangeVideoModeLatent
				ChangeVideoModeLatent = function(w, h, refresh, fullscreen, ...)
					if fullscreen then
						print("[UI4K] quiet run: a switch to full screen (" .. tostring(w) .. "x" .. tostring(h) .. ") was asked for and refused")
						return false
					end
					return change(w, h, refresh, fullscreen, ...)
				end
			end
			if params.quiet_size then
				local qw, qh = params.quiet_size[1], params.quiet_size[2]
				Sleep(1500)
				local ok = ChangeVideoModeLatent(qw, qh, 0, false, "Off")
				local g = rawget(_G, "g_UI4K")
				Sleep(1000)
				print("[UI4K] quiet size: asked for " .. qw .. "x" .. qh .. ", mode change " .. tostring(ok) .. ", the picture is now " ..
					(g and (g.real_w .. "x" .. g.real_h) or tostring(UIL.GetScreenSize():size())))
			end
			(scenarios[name] or scenarios.menu)()
			done = true
		end)
		while not done and IsValidThread(thread) do Sleep(200) end
		if not done then print("[UI4K] scenario " .. name .. " FAILED (see the error above)") end
		local g = rawget(_G, "g_UI4K")
		local w, h = UIL.GetScreenSize():size():xy()
		print("[UI4K] UI space " .. w .. "x" .. h .. (g and (", real " .. g.real_w .. "x" .. g.real_h .. ", scale " .. g.num .. "/" .. g.den) or " (no shim)") ..
			", fullscreen=" .. tostring(IsFullScreen()))
		Sleep(700)
		print("[UI4K] quitting")
		quit()
	end)
end

-- params.options_override = { Shadows = "Maximum", ... }: at the end of script loading, apply the saved video
-- options with these levels swapped in, as if they had been saved. A copy is used; nothing is written to disk.
if params.options_override then
	function OnMsg.Autorun()
		local storage = rawget(_G, "DeveloperStorage")
		local saved = type(storage) == "table" and storage.EngineOptions
		if type(saved) ~= "table" then print("[UI4K] options_override: no saved options at Autorun") return end
		local o, said = {}, {}
		for k, v in pairs(saved) do o[k] = v end
		for k, v in pairs(params.options_override) do o[k] = v said[#said + 1] = k .. "=" .. tostring(v) end
		EngineOptions.ApplyRenderConfig(o)
		print("[UI4K] options_override applied at Autorun: " .. table.concat(said, " "))
	end
end

-- params.hr_override = { GrassFadeRangeMax = 4800, ... }: engine variables set at the end of script loading,
-- after the options (and options_override) were applied, so they are in place before any map loads.
if params.hr_override then
	function OnMsg.Autorun()
		local said = {}
		for k, v in pairs(params.hr_override) do hr[k] = v said[#said + 1] = k .. "=" .. tostring(v) end
		print("[UI4K] hr_override set at Autorun: " .. table.concat(said, " "))
	end
end

-- params.dtm_override = { VideoMemory = 2000, ... }: texture pool variables (DTM.*), set at the end of script
-- loading and once more shortly after, so that nothing that applies the options at Autorun puts them back.
if params.dtm_override then
	local function set()
		local said = {}
		for k, v in pairs(params.dtm_override) do DTM[k] = v said[#said + 1] = k .. "=" .. tostring(v) end
		return table.concat(said, " ")
	end
	function OnMsg.Autorun()
		print("[UI4K] dtm_override set at Autorun: " .. set())
		CreateRealTimeThread(function() Sleep(300) set() end)
	end
end

