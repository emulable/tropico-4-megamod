-- UI4K: resolution-independent UI scaling for Tropico 4.
--
-- The game lays out and draws its whole UI from Lua, in screen pixels, through the engine table UIL.
-- This file makes the Lua side believe the screen is smaller (1080 lines high by default) and converts
-- at the engine boundary:
--   * UIL.GetScreenSize reports the virtual size, so every dialog lays itself out as it does at 1080p
--   * rectangles and points passed to UIL drawing calls are multiplied by the scale
--   * fonts are swapped for the same font at the scaled size, so text is rasterised sharp, not stretched
--   * text measurements and mouse positions coming back from the engine are divided by the scale
--
-- It must load before hge/ui (it lives in <tree>/game/core), so nothing can cache an unwrapped UIL call.
-- The file runs once per Lua load (base scripts at startup, then again when the DLC scripts replace them).
--
-- Two engine facts shape the code:
--   * Lua numbers are 32-bit integers here, so the scale is kept as a fraction num/den.
--   * Some engine functions look at HOW MANY arguments they get, so every wrapper passes on exactly
--     the arguments it received and returns exactly what the engine returned.

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_UI4K")
if not G then
	G = {
		orig = {},            -- engine functions as they were before wrapping
		font_desc = {},       -- [font id] = description string it was created from
		setters = {},         -- one per loaded copy of this file, to keep their scale in step
		num = 1, den = 1,     -- current scale
		real_w = 0, real_h = 0,
		target_height = 1080, -- virtual screen height in use (the "UI Size" option, see ui_height below)
		ui_size = false,      -- UI size applied this session; false = take it from the saved video options
		max_font = 120,       -- largest font size the engine is asked for
		max_line = 64,        -- tallest line of text, in real pixels, the engine is asked to draw; set below from the exe
		max_text_w = 512,     -- widest piece of text, in real pixels, drawn in one go; false = no limit; set below
		force = false,        -- { num, den } to override the automatic scale
		keep_settings = true, -- a crash must not reset the video settings (see below)
		fix_housing_graph = true, -- the almanac's housing graph gets the right numbers (see "the almanac's housing graph")
		fix_graph_lines = true,   -- the almanac's graph lines sit where their numbers say (see "where the almanac's graph lines sit")
		fix_graph_history = true, -- the Top Import, Tourists and Threat Level graphs draw what their rows say (see "two almanac pages that draw something else")
		fix_graph_years = true,   -- in a city older than 40 years the graph lines sit under their own years (see "the years and the height of the almanac's graphs")
		fit_graphs = true,        -- a graph starts where its lines start and is as tall as its numbers need (same place)
		colorblind_charts = true, -- with the game's Colorblind Mode on, the graph lines get colors that can be told apart (see "graph lines in Colorblind Mode")
		colorblind_cursors = true, -- and building and road previews are orange and blue where the game has red and green
		fix_saved_lines = true,   -- lines a save stored in another language are written again (see "lines saved in another language")
	}
	rawset(_G, "g_UI4K", G)
end

-- The player's language: T(text) is the text in the language the game is set to, or in English if there is none for it. The
-- words stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
local function T(text)
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	local words = type(lang) == "string" and WORDS[string.lower(lang)]
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(lang, shown, text) or shown
end

---------------------------------------------------------------------------------------------------
-- translations of the player's own
--
-- Anybody may replace the mod's translated lines, without touching the mod's files: .txt files (any names, in folders or
-- not) in AppData/4K UI Scaling/Translations/<the game's name for the language: German, French, Koreana, ...>/.
-- A file holds pairs of lines with an empty line between pairs: first the old line, in English or as the mod shows it,
-- then the new one. Lines that start with # are notes. Read once, when a text is first wanted. Said in the readme only.
--   T4OwnWords(language, shown, english) -> the player's line for this one, or nothing
do
	local DIR = "AppData/4K UI Scaling/Translations/"
	local LARGEST = 2000000	-- bytes in one file
	local read = {}		-- language, in small letters -> { old line = new line }, or false for none

	local function take(path, words, count)
		local f = io.open(path, "r")
		if not f then return end
		local text = f:read("*a")
		f:close()
		if type(text) ~= "string" or #text > LARGEST then count.bad = count.bad + 1 return end
		text = string.gsub(text, "^\239\187\191", "")	-- (the mark Notepad may put in front)
		local block = {}
		for line in string.gmatch(text .. "\n\n", "([^\n]*)\n") do
			line = string.gsub(line, "[ \t\r]+$", "")	-- (not %s: it can eat half of a foreign letter)
			if line == "" then
				local old, new = block[1], block[2]
				if #block == 2 then
					-- a line may not ask the game to fill in something the old one did not
					for gap in string.gmatch(new, "{%w*}") do
						if not string.find(old, gap, 1, true) then new = false break end
					end
				end
				if #block == 2 and new then words[old] = new count.lines = count.lines + 1
				elseif #block > 0 then count.bad = count.bad + 1 end
				block = {}
			elseif string.sub(line, 1, 1) ~= "#" then
				block[#block + 1] = line
			end
		end
	end

	local function load(lang)
		local words, count = {}, { lines = 0, bad = 0 }
		local ok, err = pcall(function()
			local files = io.listfiles(DIR .. lang, "*.txt", "recursive")
			if type(files) ~= "table" or #files == 0 then return end
			table.sort(files)	-- (a later file wins)
			for i = 1, #files do take(files[i], words, count) end
			print("[UI4K] own translations, " .. lang .. ": " .. count.lines .. " lines, " .. count.bad .. " left out")
		end)
		if not ok then print("[UI4K] own translations, " .. lang .. ": " .. tostring(err)) end
		return count.lines > 0 and words or false
	end

	rawset(_G, "T4OwnWords", function(lang, shown, english)
		lang = type(lang) == "string" and lang ~= "" and string.lower(lang) or "english"
		local words = read[lang]
		if words == nil then
			words = load(lang)
			read[lang] = words
		end
		if not words then return end
		return words[shown] or words[english]
	end)
end

local dev = rawget(_G, "g_UI4KParams")
if dev and dev.scale then G.force = dev.scale end
if dev and dev.keep_settings ~= nil then G.keep_settings = dev.keep_settings end

---------------------------------------------------------------------------------------------------
-- keep the video settings after a crash
--
-- When the game did not shut down cleanly, the engine flags the next start as "safe mode". The startup
-- code then throws away the saved video options and SAVES the lowest ones in their place, so one crash
-- costs the player their resolution and every quality setting. This file runs after the engine has set
-- the flag and before the startup code reads it, so clearing the flag here is enough.
if G.keep_settings then
	local cfg = rawget(_G, "config")
	if cfg and cfg.IsSafeMode then
		cfg.IsSafeMode = false
		if rawget(_G, "FirstLoad") then
			G.safe_start = true	-- t4start.lua reads this
			print("[UI4K] unclean shutdown last time: safe mode skipped, video settings kept")
		end
	end
end

---------------------------------------------------------------------------------------------------
-- how large a letter the game can draw
--
-- The game draws each letter into a fixed buffer and never checks the letter against it (see scale_desc below).
-- Unpatched, the buffer is 64x64 pixels, so letters are drawn in lines of at most 64 pixels, and a line that should
-- be taller is stretched to its size as it goes on the screen (see "letters that are stretched" below), a little
-- softer than a letter drawn at that size. patch-exe.ps1 enlarges the buffer to 128 wide by 256 tall, which is more
-- than the largest font the engine accepts, and nothing is stretched. The exe is searched for the bytes of that
-- patch, see G.patched below.
--
-- The bytes of the enlarged buffer, as patch-exe.ps1 writes them. Each pattern must occur exactly once in the exe;
-- a pattern that is missing or doubled means the exe does not have the patch.
local GLYPH_FIX = {
	"55 8B EC B8 AC 80 00 00",                      -- frame size of the function
	"8D 95 D4 FE FF FF D9 54 24 04 D9 1C 24 6A 80", -- rasteriser buffer address and row width
	"6B D0 80 66 90 2B F0",                         -- first row offset
	"8D 94 15 D4 FE FF FF",                         -- copy buffer address
	"83 C2 80 FF 4D 10 75",                         -- next row step
}

-- "55 8B EC" -> the bytes they stand for
local function hex_bytes(hex)
	local s = string.gsub(hex, " ", "")
	local out = {}
	for i = 1, #s, 2 do
		out[#out + 1] = string.char(tonumber(string.sub(s, i, i + 1), 16))
	end
	return table.concat(out)
end

-- true if the bytes occur exactly once in data
local function found_once(data, bytes)
	local at = string.find(data, bytes, 1, true)
	return at ~= nil and string.find(data, bytes, at + 1, true) == nil
end

-- true if faultrep.dll (patch-dll) has made the changes in memory: it is there, and the window frame the patch gives
-- hr.ShowCollisionsRange as its first value is in it. It makes all of them or none.
local function patched_in_memory()
	local f = io.open("faultrep.dll", "rb")
	if not f then return false end
	f:close()
	local ok, first = pcall(function() return hr.ShowCollisionsRange end)
	return ok and (first == 281935872 or first == -1879048192)
end

-- reads the exe once: true if every pattern of the patch is in it, exactly once; no exe means false
local function glyph_fix_in_exe()
	if patched_in_memory() then return true end
	local f = io.open("Tropico4.exe", "rb")
	if not f then return false end
	local data = f:read("*a")
	f:close()
	-- Steam's exe is wrapped (a .bind section): nothing can be found in the file, so only the DLL can have patched it
	if string.find(string.sub(data, 1, 4096), ".bind\0", 1, true) then return false end
	for i = 1, #GLYPH_FIX do
		if not found_once(data, hex_bytes(GLYPH_FIX[i])) then return false end
	end
	return true
end

if not G.glyph_checked then
	G.glyph_checked = true
	local ok, patched = pcall(glyph_fix_in_exe)
	G.patched = ok and patched or false
	G.max_line = G.patched and 250 or 64
	print("[UI4K] letter buffer in the exe: " .. (G.patched and "enlarged (patch-exe.ps1), lines up to 250 pixels tall" or "original 64x64, taller text is stretched from 64 pixels"))
end
if dev and dev.max_line then G.max_line = dev.max_line end
if dev and dev.max_text_w ~= nil then G.max_text_w = dev.max_text_w end

---------------------------------------------------------------------------------------------------
-- how much text fits on screen
--
-- Every string on screen is drawn once into one shared texture, the text cache. Free room in it is tracked as
-- rectangles that only ever get cut smaller, so once a few strings are in there may be no piece left wide enough
-- for a long line, and that line is silently not drawn (seen at 4K: movie subtitles with their outline but no
-- letters). This file asks the engine for a bigger cache, 4096 x 2048 instead of the game's 2048 x 1024, which
-- gives the same room relative to the text as at 1080p. A cache of the small size draws long lines in pieces of
-- at most G.max_text_w pixels (see `pieces` below); so does the bigger cache on a screen with more pixels than
-- the cache has, such as 8K (see text_limit below).

local TEXT_W, TEXT_H = 4096, 2048 -- the size asked for

-- The engine creates the text cache when it starts, which is after the first script load, so the size is set there.
-- Never later (the DLC reload): the texture exists by then, and with other numbers all text comes out scrambled.
-- Not with config.LowGpuMemory either: config.lua then chooses a smaller cache of its own.
local function set_text_cache()
	if not rawget(_G, "FirstLoad") then return end
	local cfg = rawget(_G, "config")
	if cfg and cfg.LowGpuMemory then return end
	local ok = pcall(function()
		if hr.uiTextureWidth ~= TEXT_W then hr.uiTextureWidth = TEXT_W end
		if hr.uiTextureHeight ~= TEXT_H then hr.uiTextureHeight = TEXT_H end
	end)
	if not ok then print("[UI4K] could not set the text cache size") end
end
set_text_cache()

-- the size of the text cache the engine has, read at call time; the game's own 2048 x 1024 if it cannot be read
local function text_cache_size()
	local ok, w, h = pcall(function() return hr.uiTextureWidth, hr.uiTextureHeight end)
	if ok and type(w) == "number" and type(h) == "number" then return w, h end
	return 2048, 1024
end

-- Whether long lines are drawn in pieces, for a screen of w x h real pixels: always with a text cache smaller
-- than 4096 x 2048, and with a bigger one when the screen has more pixels than the cache.
local function text_limit(w, h)
	if dev and dev.max_text_w ~= nil then return dev.max_text_w end
	local cw, ch = text_cache_size()
	if cw * ch < TEXT_W * TEXT_H then return 512 end
	return w * h > cw * ch and 1024 or false
end

local orig = G.orig
local UIL, terminal = UIL, terminal
local point, box, IsPoint, IsBox = point, box, IsPoint, IsBox
local type, tostring, tonumber, select = type, tostring, tonumber, select

-- Engine (C) functions keep their identity across Lua reloads, so remember each one only once.
local function keep(tbl, prefix, name)
	local key = prefix .. name
	if orig[key] == nil then
		orig[key] = rawget(tbl, name) or false
	end
	return orig[key]
end

local num, den = G.num, G.den
local fmap = {} -- [virtual font id or description] = real (scaled) one, for the current scale
local rmap = {} -- [the same] = { wanted line height, drawn line height } when that one's letters are stretched
local cur = false -- the rmap entry of the font set last (UIL.SetFont), for calls that name no font

G.setters[#G.setters + 1] = function(n, d)
	num, den = n, d
	fmap, rmap, cur = {}, {}, false
end

---------------------------------------------------------------------------------------------------
-- conversions

local function SP(pt) -- virtual -> real point
	local x, y = pt:xy()
	return point(x * num / den, y * num / den)
end

local function SB(b) -- virtual -> real box
	return box(b:minx() * num / den, b:miny() * num / den, b:maxx() * num / den, b:maxy() * num / den)
end

local function UP(pt) -- real -> virtual point
	local x, y = pt:xy()
	return point(x * den / num, y * den / num)
end

local function UB(b) -- real -> virtual box, growing so the real box always fits inside
	return box(b:minx() * den / num, b:miny() * den / num,
		(b:maxx() * den + num - 1) / num, (b:maxy() * den + num - 1) / num)
end

-- result adapters: convert the first result, pass the rest through untouched
local function ret_box(b, ...)
	if b and IsBox(b) then return UB(b), ... end
	return b, ...
end

local function ret_point(pt, ...)
	if pt and IsPoint(pt) then return UP(pt), ... end
	return pt, ...
end

local function gcd(a, b)
	while b ~= 0 do
		a, b = b, a % b
	end
	return a
end

-- UI size. The UI is laid out for a screen this many lines tall and scaled up to the real one. 1080 gives the
-- size the game has at 1920x1080; fewer lines give a larger UI, the way the game itself looks larger at 1600x900
-- or 1366x768 (those are exactly the layouts used). 768 lines is the smallest screen the game was made for: its
-- tallest panels (build menu, edicts) are just under that. 720 and 675 go past it (3x and 3.2x at 3840x2160),
-- so there the tallest panels reach over the edge of the screen.
-- The names say how large the UI is next to the 1080 layout, so they need no translation.
-- It is an ordinary video option, "UI Size" under Options > Visuals, saved with the others as
-- DeveloperStorage.EngineOptions.UISize (see "the UI Size option" below).
local UI_SIZES = {
	{ value = 1080, text = "100%" },
	{ value = 900, text = "120%" },
	{ value = 768, text = "140%" },
	{ value = 720, text = "150%" },
	{ value = 675, text = "160%" },
}
local function valid_size(v)
	for i = 1, #UI_SIZES do
		if UI_SIZES[i].value == v then return v end
	end
end

local function ui_height()
	local v = dev and dev.ui_size or G.ui_size -- a test run can force a size
	if not v then
		local storage = rawget(_G, "DeveloperStorage")
		local options = type(storage) == "table" and storage.EngineOptions
		v = type(options) == "table" and options.UISize
	end
	return valid_size(v) or 1080
end

-- Scaling starts when the screen has over a ninth more lines than the layout (above 1200 lines for Normal). Someone who
-- picked a larger size gets it also when the step is small, as on the 800 lines of a Steam Deck.
local function update_scale(w, h)
	G.real_w, G.real_h = w, h
	G.max_text_w = text_limit(w, h)
	local target = ui_height()
	G.target_height = target
	local n, d = 1, 1
	if G.force then
		n, d = G.force[1], G.force[2]
	elseif h * 9 > target * 10 or target < 1080 and h > target then
		local g = gcd(h, target)
		n, d = h / g, target / g
		if w * d < 1024 * n then -- the game's screens need 1024 columns: on a narrow screen go by the width instead
			n, d = 1, 1
			if w * 9 > 1024 * 10 then
				g = gcd(w, 1024)
				n, d = w / g, 1024 / g
			end
		end
	end
	if n ~= G.num or d ~= G.den then
		G.num, G.den = n, d
		for i = 1, #G.setters do
			G.setters[i](n, d)
		end
	end
	print("[UI4K] screen " .. w .. "x" .. h .. ", UI scale " .. n .. "/" .. d ..
		", virtual " .. (w * d / n) .. "x" .. (h * d / n))
end

---------------------------------------------------------------------------------------------------
-- screen size

local oGetScreenSize = keep(UIL, "UIL.", "GetScreenSize")
UIL.GetScreenSize = function(...)
	local b = oGetScreenSize(...)
	local w, h = b:maxx(), b:maxy()
	if w ~= G.real_w or h ~= G.real_h or ui_height() ~= G.target_height then
		update_scale(w, h)
	end
	if num == den then return b end
	return box(0, 0, w * den / num, h * den / num)
end

-- Borderless full screen: a window without title bar and border that covers the whole desktop. The game knows only full
-- screen and a window with a frame, and both are written into Tropico4.exe. With the patch (patch-exe.ps1, "the
-- window's frame") the exe takes the style of a window from hr.ShowCollisionsRange, an engine variable nothing else
-- uses. Its first value is then the usual frame in place of 100, which is how this file knows that the patch is there.
-- What is saved: Borderless = true next to Width = Height = -1, the game's own mark for "a window". WindowedWidth and
-- WindowedHeight stay the size of the window WITH a frame, so without this file the game opens an ordinary window.
local FRAME, NO_FRAME = 281935872, -1879048192	-- 0x10CE0000 and 0x90000000, Windows' numbers for the two styles
local BORDERLESS = point(-2, -2)	-- its value in the list of resolutions ("Windowed" is -1, -1)
if G.window_fix == nil then
	local ok, first = pcall(function() return hr.ShowCollisionsRange end)
	G.window_fix = ok and first == FRAME or false
	print("[UI4K] window frame in the exe: " .. (G.window_fix and "can be switched off (patch-exe.ps1)" or "original, no borderless full screen"))
end
local function desktop_size()
	local EO = rawget(_G, "EngineOptions")
	local info = EO and EO.hardware_info or {}
	local w, h = tonumber(info.desktop_x) or 0, tonumber(info.desktop_y) or 0
	if w >= 1024 and h >= 720 then return w, h end
end
local function is_borderless(options)
	return type(options) == "table" and options.Borderless and options.Width == -1 and options.Height == -1 and desktop_size() and true or false
end
-- From now on a window gets a frame, or none. The engine looks when it opens the window and when the video mode changes.
local function set_frame(none)
	G.borderless = none
	hr.ShowCollisionsRange = none and NO_FRAME or FRAME
end

-- At start-up the game reads its video options and then opens the window (InitRenderEngine), with nothing in between.
local function start_borderless()
	local storage, cfg = rawget(_G, "DeveloperStorage"), rawget(_G, "config")
	local options = type(storage) == "table" and storage.EngineOptions
	if not is_borderless(options) then return end
	local w, h = desktop_size()
	cfg.Width, cfg.Height, cfg.Frequency = w, h, 0
	if G.window_fix then
		set_frame(true)
		cfg.IsFullscreen = false
		cfg.Align = "top left"	-- otherwise the window is centered in what a task bar at the top or left leaves free
		print("[UI4K] borderless full screen, " .. w .. "x" .. h)
	else -- chosen while the exe was patched, and the original is back
		cfg.IsFullscreen = true
		options.Width, options.Height, options.Refresh, options.Borderless = w, h, 0, nil
		SaveDeveloperStorage()
		print("[UI4K] borderless full screen needs the patched exe: starting in full screen, " .. w .. "x" .. h)
	end
end
if rawget(_G, "FirstLoad") and rawget(_G, "InitRenderEngine") then
	local init = InitRenderEngine
	InitRenderEngine = function(...)
		InitRenderEngine = init
		local ok, err = pcall(start_borderless)
		if not ok then print("[UI4K] borderless full screen: " .. tostring(err)) end
		return init(...)
	end
end

-- Into or out of a borderless window. The game's Apply opens a window in the size that stands in the saved options, so
-- the wanted size is put there while it works. WindowedWidth = -5 in the copy: not the present size, whatever it is, so
-- that the mode is changed even if only the frame is different.
local function apply_window(apply, options, none, ...)
	local saved = DeveloperStorage.EngineOptions
	local dw, dh = desktop_size()
	local w, h = saved.WindowedWidth, saved.WindowedHeight	-- of the window with a frame
	local copy = {}
	for k, v in pairs(options) do copy[k] = v end
	copy.WindowedWidth = -5
	set_frame(none)
	if none then
		saved.WindowedWidth, saved.WindowedHeight = dw, dh
	elseif dw and ((w or 1024) >= dw or (h or 720) >= dh) then	-- its title bar would be off the screen
		w, h = dw * 3 / 4, dh * 3 / 4
		saved.WindowedWidth, saved.WindowedHeight = w, h
		options.WindowedWidth, options.WindowedHeight = w, h
	end
	local a, b = apply(copy, ...)
	if none then saved.WindowedWidth, saved.WindowedHeight = w, h end
	return a, b
end

-- The video options code uses UIL.GetScreenSize as "the current video mode" and compares it with the mode
-- the player chose, in real pixels. Scaled, the two never match, so every press of OK in the options
-- dialog would look like a resolution change. When nothing about the mode is changing, hand the engine
-- a copy of the options with the size written in virtual pixels, so its own comparison comes out equal.
-- When something is changing, the options go through untouched and the real size is used.
-- (EngineOptions is loaded after this file, so this runs from OnMsg.Autorun at the end.)
local function patch_engine_options()
	local EO = rawget(_G, "EngineOptions")
	if not EO or not EO.Apply or G.apply_patched == EO.Apply then return end
	local oApply = EO.Apply
	EO.Apply = function(system_options, ...)
		-- a new UI size: rescale, then have every open screen lay itself out again, as after a resolution change
		-- (options saved before this option existed have no UISize: that is Normal)
		if type(system_options) == "table" then
			G.ui_size = valid_size(system_options.UISize) or 1080
			if ui_height() ~= G.target_height and G.real_w > 0 then
				update_scale(G.real_w, G.real_h)
				terminal.SysEvent("SystemSize")
			end
		end
		UIL.GetScreenSize()	-- (brings G.real_w and G.real_h up to date)
		local none = G.window_fix and is_borderless(system_options)
		if type(system_options) == "table" and (num ~= den or none or G.borderless) then
			local full = system_options.Width ~= -1 or system_options.Height ~= -1
			local w = full and system_options.Width or system_options.WindowedWidth
			local h = full and system_options.Height or system_options.WindowedHeight
			if none then w, h = desktop_size() end
			local same = w == G.real_w and h == G.real_h and full == (IsFullScreen() and true or false)
				and system_options.Vsync == (IsVSync() and "On" or "Off")
				and (full or none == (G.borderless or false))
			if same and full and system_options.Refresh ~= 0 then
				local _, _, refresh = hr.GetMode()
				same = refresh == system_options.Refresh
			end
			if same then
				local copy = {}
				for k, v in pairs(system_options) do copy[k] = v end
				local vw, vh = G.real_w * den / num, G.real_h * den / num
				if full then
					copy.Width, copy.Height = vw, vh
				else
					copy.WindowedWidth, copy.WindowedHeight = vw, vh
				end
				return oApply(copy, ...)
			end
			if not full and (none or G.borderless) then return apply_window(oApply, system_options, none, ...) end
			if G.borderless then set_frame(false) end	-- to full screen
		end
		return oApply(system_options, ...)
	end
	G.apply_patched = EO.Apply
end

---------------------------------------------------------------------------------------------------
-- fonts: Lua keeps the id of the normal-size font; the scaled one is substituted when drawing/measuring

local oGetFontID = keep(UIL, "UIL.", "GetFontID")
local oGetFontDescription = keep(UIL, "UIL.", "GetFontDescription")
local font_desc = G.font_desc

UIL.GetFontID = function(desc, ...)
	local id = oGetFontID(desc, ...)
	if type(desc) == "string" and type(id) == "number" then font_desc[id] = desc end
	return id
end

local oMeasureText = keep(UIL, "UIL.", "MeasureText")

-- Another typeface (t4fonts.lua): G.face(description) returns the description to use in its place and by how much its
-- size changes, as two numbers. Without it every font stays what it is. raw_... are the engine's own functions.
G.raw_font, G.raw_measure = oGetFontID, oMeasureText

-- "name, size, flags" -> the same with the size scaled.
-- The game draws each letter into a 64x64 pixel scratch buffer on the stack (Tropico4.exe 0x4F3730, GOG 1.06) and
-- never checks the letter against it: one that is taller than 64 pixels overwrites the variables next to the buffer
-- and the game dies. The unmodified game does this too once a font gets big enough (its loading screen at 4K).
-- So the size is brought down until a whole line of the font is no taller than G.max_line (64, or 250 with the
-- enlarged buffer of patch-exe.ps1, which no font reaches).
-- Returns the description and, when the size had to be brought down, { line height wanted, line height drawn }.
-- Measuring a font that is too large is safe; only drawing its letters is not.
local function scale_desc(desc)
	local fn, fd = 1, 1
	if G.face then desc, fn, fd = G.face(desc) end
	local parts = string.split(desc, ",")
	local at
	for i = 1, #parts do
		if tonumber(parts[i]) then at = i break end
	end
	if not at then return desc end
	local size = (tonumber(parts[at]) * num * fn + den * fd / 2) / (den * fd)
	if size > G.max_font then size = G.max_font end
	local function line_height(s) -- of the font this description gives at size s
		parts[at] = tostring(s)
		local id = oGetFontID(table.concat(parts, ","))
		return type(id) == "number" and oMeasureText("", id):sizey() or 0
	end
	local stretch = false
	local height = line_height(size)
	if height > G.max_line then
		-- line height does not grow evenly with size, so: jump close, step down until it fits, then up while it still does
		local wanted = size
		size = size * G.max_line / height
		while size > 8 and line_height(size) > G.max_line do size = size - 1 end
		while size < wanted and line_height(size + 1) <= G.max_line do size = size + 1 end
		stretch = { height, line_height(size) }
	end
	parts[at] = tostring(size)
	return table.concat(parts, ","), stretch
end

-- true when the game's own calls can be passed on as they come: nothing to scale, no other typeface, and an exe
-- that can draw letters of any size
local function untouched()
	return num == den and not G.face and G.patched
end

-- the font to hand the engine for this one, and its stretch (false: none)
local function F(font) -- a font id, or a font description string
	if untouched() then return font, false end
	local real = fmap[font]
	if real then return real, rmap[font] end
	local t, stretch = type(font), false
	if t == "number" then
		local desc = font_desc[font] or oGetFontDescription(font)
		if type(desc) == "string" then
			local d
			d, stretch = scale_desc(desc)
			real = oGetFontID(d)
		end
		if not real then real, stretch = font, false end
	elseif t == "string" then
		real, stretch = scale_desc(font)
	else
		return font, false
	end
	fmap[font], rmap[font] = real, stretch
	return real, stretch
end

local oSetFont = keep(UIL, "UIL.", "SetFont")
UIL.SetFont = function(font, ...)
	local real
	real, cur = F(font)
	return oSetFont(real, ...)
end

local oAreGlyphsValid = keep(UIL, "UIL.", "AreGlyphsValid")
G.raw_valid = oAreGlyphsValid
UIL.AreGlyphsValid = function(font, ...)
	return oAreGlyphsValid(F(font), ...)
end

---------------------------------------------------------------------------------------------------
-- letters that are stretched
--
-- On the original exe a font that is too large for the letter buffer is loaded at the largest size that fits (F),
-- and everything about it is worked out: its text is measured in that size and the answer multiplied up, and it is
-- drawn with a box of that grown size, which the engine fills by stretching the line. So the layout is the same as
-- with the large letters, and only their edges are softer.

-- a box the engine measured in the drawn size, grown to the wanted size; passes any further results through
local function grown(r, b, ...)
	if r and b and IsBox(b) then
		b = box(b:minx(), b:miny(), b:minx() + b:sizex() * r[1] / r[2], b:miny() + b:sizey() * r[1] / r[2])
	end
	return ret_box(b, ...)
end

UIL.MeasureText = function(text, ...) -- (text [, font, ...]); without a font it uses the one from SetFont
	if untouched() then return oMeasureText(text, ...) end
	if select("#", ...) == 0 then return grown(cur, oMeasureText(text)) end
	local f, r = F((...))
	return grown(r, oMeasureText(text, f, select(2, ...)))
end

-- The box to stretch a piece of text into, its top left corner at x, y in real pixels.
-- Without a font (f) the engine measures with the one set last.
local function stretch_box(r, x, y, text, f)
	local m
	if f then m = oMeasureText(text, f) else m = oMeasureText(text) end
	local w = m:sizex() * r[1] / r[2]
	-- At a factor that is not a whole number the engine rounds each letter's width down, so a stretched line ends about
	-- a fifth of a pixel short for every letter. The engine grows the letters a little more than the box, so the box is a
	-- sixth of a pixel wider for each: without it a long line that is drawn in pieces shows a double space where two
	-- pieces meet, and with a quarter the two words touch there.
	-- (Measured 2026-12-30: lines of 16 to 73 letters at 1.15 to 1.9, and the campaign journal at 6144x3240.)
	if r[1] % r[2] ~= 0 and type(text) == "string" then
		local _, letters = string.gsub(text, "[^\128-\191]", "")	-- (characters, not bytes)
		w = w + letters / 6
	end
	return box(x, y, x + w, y + m:sizey() * r[1] / r[2])
end

-- where text starts, when `where` gives only that: a point, or a box with no size (false for a box with a size,
-- into which the engine stretches the line by itself)
local function start_of(where)
	if IsPoint(where) then return where:x(), where:y() end
	if IsBox(where) and where:sizex() == 0 and where:sizey() == 0 then return where:minx(), where:miny() end
	return false
end

---------------------------------------------------------------------------------------------------
-- drawing

local function offs(v) -- shadow / outline thickness
	if type(v) ~= "number" or v == 0 then return v end
	local r = v * num / den
	return r ~= 0 and r or (v > 0 and 1 or -1)
end

local function box_first(name)
	local o = keep(UIL, "UIL.", name)
	if not o then return end
	UIL[name] = function(b, ...)
		if num ~= den and b and IsBox(b) then b = SB(b) end
		return o(b, ...)
	end
end

local function box_second(name)
	local o = keep(UIL, "UIL.", name)
	if not o then return end
	UIL[name] = function(a, b, ...)
		if num ~= den and b and IsBox(b) then b = SB(b) end
		return o(a, b, ...)
	end
end

box_first("DrawSolidRect")   -- (box, color)
box_first("DrawMinimap")     -- (box, angle)
box_first("DrawHRect")       -- (box, mode)
box_first("DrawSVRect")      -- (box, hue, value)
box_first("SetClipRect")     -- (box)

-- Frames (nine-slice images). The engine draws the border pieces, and the repeats in tile mode, at the
-- image's own pixel size whatever the destination is, so a frame cannot simply be handed a bigger box:
-- the borders would stay thin and a tiled background would show extra copies. It is drawn here instead,
-- piece by piece, with every piece magnified by the UI scale.
--
-- Engine rules, measured with harness/test.lua `frames` on the unmodified game:
--   * corners keep the source size; edges and centre fill the rest
--   * edges/centre are TILED from the top-left when stretch is false and scale is (1, 1); otherwise stretched
--     (any other `scale` value only switches to stretching - it never magnifies)
--   * transparent_center skips the centre piece
local oDrawFrame = keep(UIL, "UIL.", "DrawFrame")
local oMeasureImage = keep(UIL, "UIL.", "MeasureImage")
local oDrawImageRaw = keep(UIL, "UIL.", "DrawImage")
local MAX_TILES = 200        -- per axis; beyond this the piece is stretched instead
local second_texture = false -- a second texture is set for the next draw call

-- One axis of the nine-slice, written into scratch arrays: destination start/end (virtual), source
-- start/end (image pixels), and whether the segment belongs to the centre band. Returns the segment count.
local function slice(D1, D2, S1, S2, MID, d1, d2, size, c1, c2, tile)
	local lead, trail = c1, size - c2
	local len = d2 - d1
	local n = 0
	if lead + trail > len then
		-- destination smaller than the two borders: like the engine, draw both at full size, cut off at
		-- the far side, the second over the first
		if lead > len then lead = len end
		if trail > len then trail = len end
		if lead > 0 then
			n = n + 1
			D1[n], D2[n], S1[n], S2[n], MID[n] = d1, d1 + lead, 0, lead, false
		end
		if trail > 0 then
			n = n + 1
			D1[n], D2[n], S1[n], S2[n], MID[n] = d2 - trail, d2, size - trail, size, false
		end
		return n
	end
	if lead > 0 then
		n = n + 1
		D1[n], D2[n], S1[n], S2[n], MID[n] = d1, d1 + lead, 0, c1, false
	end
	local m1, m2, cs = d1 + lead, d2 - trail, c2 - c1
	if m2 > m1 and cs > 0 then
		if tile and (m2 - m1) / cs < MAX_TILES then
			local pos = m1
			while pos < m2 do
				local part = m2 - pos
				if part > cs then part = cs end
				n = n + 1
				D1[n], D2[n], S1[n], S2[n], MID[n] = pos, pos + part, c1, c1 + part, true
				pos = pos + part
			end
		else
			n = n + 1
			D1[n], D2[n], S1[n], S2[n], MID[n] = m1, m2, c1, c2, true
		end
	end
	if trail > 0 then
		n = n + 1
		D1[n], D2[n], S1[n], S2[n], MID[n] = d2 - trail, d2, c2, size, false
	end
	return n
end

local XD1, XD2, XS1, XS2, XMID = {}, {}, {}, {}, {}
local YD1, YD2, YS1, YS2, YMID = {}, {}, {}, {}, {}

UIL.DrawFrame = function(image, b, center, stretch, transparent, scale, ...)
	if num == den then
		second_texture = false
		return oDrawFrame(image, b, center, stretch, transparent, scale, ...)
	end
	local isz = image and image ~= "" and b and IsBox(b) and center and IsBox(center) and oMeasureImage(image)
	if not isz or second_texture or select("#", ...) > 0 then
		-- something this code does not model: let the engine draw it into the scaled box
		second_texture = false
		if b and IsBox(b) then b = SB(b) end
		return oDrawFrame(image, b, center, stretch, transparent, scale, ...)
	end
	local w, h = isz:sizex(), isz:sizey()
	local cx1, cy1, cx2, cy2 = center:minx(), center:miny(), center:maxx(), center:maxy()
	if cx1 < 0 then cx1 = 0 end
	if cy1 < 0 then cy1 = 0 end
	if cx2 > w then cx2 = w end
	if cy2 > h then cy2 = h end
	if cx2 < cx1 then cx2 = cx1 end
	if cy2 < cy1 then cy2 = cy1 end
	local tile = not stretch and (not scale or not IsPoint(scale) or (scale:x() == 1 and scale:y() == 1))
	local nx = slice(XD1, XD2, XS1, XS2, XMID, b:minx(), b:maxx(), w, cx1, cx2, tile)
	local ny = slice(YD1, YD2, YS1, YS2, YMID, b:miny(), b:maxy(), h, cy1, cy2, tile)
	for iy = 1, ny do
		local y1, y2 = YD1[iy] * num / den, YD2[iy] * num / den
		local sy1, sy2, ymid = YS1[iy], YS2[iy], YMID[iy]
		for ix = 1, nx do
			if not (transparent and ymid and XMID[ix]) then
				oDrawImageRaw(image, box(XD1[ix] * num / den, y1, XD2[ix] * num / den, y2), box(XS1[ix], sy1, XS2[ix], sy2))
			end
		end
	end
end

local oSetSecondTexture = keep(UIL, "UIL.", "SetSecondTexture")
UIL.SetSecondTexture = function(image, ...)
	second_texture = image and image ~= "" or false
	return oSetSecondTexture(image, ...)
end

UIL.DrawImage = function(image, b, ...) -- (image, dest, src, color, desaturation, angle); src is in image pixels
	second_texture = false
	if num ~= den and b and IsBox(b) then b = SB(b) end
	return oDrawImageRaw(image, b, ...)
end

box_second("DrawTexture")    -- (texture, dest)

-- Long lines, for when the text cache is too small for them (see "how much text fits on screen" above).
-- pieces(text, font) cuts a line that is wider than G.max_text_w real pixels into pieces between words and
-- returns { piece, x, piece, x, ... } with each piece's distance from the start of the line, or false when the
-- line is drawn whole. x is the width of everything before the piece, measured as one string, which is exactly
-- where the engine puts that letter when it draws the whole line. The spaces between two pieces belong to
-- neither: the engine draws a string that ends in a space slightly squeezed. The result is remembered per font
-- and text, because this runs for every string on every frame.
local piece_cache, piece_count = {}, 0

-- win[key], or nothing when the window has no such member: a plain read of one puts an "undefined member" report in
-- the game's log. Not every class holds what it inherits, so the parents are looked through too.
local function member(win, key)
	local t = win
	while type(t) == "table" do
		local v = rawget(t, key)
		if v ~= nil then return v end
		local meta = getmetatable(t)
		t = meta and rawget(meta, "__index")
	end
end

-- After a change of typeface: forget what was looked up and measured, and have every open window set its texts again.
G.refont = function()
	fmap, rmap, cur, piece_cache, piece_count = {}, {}, false, {}, 0
	local function again(win)
		if type(win) ~= "table" or win.destroying then return end
		local text, set = member(win, "text"), member(win, "__SetTextInternal")
		if type(text) == "string" and set then pcall(set, win, text) end
		local inside = win.children
		for i = 1, type(inside) == "table" and #inside or 0 do again(inside[i]) end
	end
	local top = rawget(_G, "terminal")
	again(top and top.desktop)
end
local function pieces(text, f)
	local limit = G.max_text_w
	if not limit or type(text) ~= "string" or type(f) ~= "number" then return false end
	local per = piece_cache[f]
	if not per then per = {} piece_cache[f] = per end
	local c = per[text]
	if c ~= nil then return c end
	piece_count = piece_count + 1
	if piece_count > 3000 then piece_cache, piece_count, per = {}, 0, {} piece_cache[f] = per end
	c = false
	if #text > 12 and oMeasureText(text, f):sizex() > limit then
		local list, n, start = {}, #text, 1
		while start <= n do
			start = string.find(text, "[^ ]", start) -- a piece starts at a word
			if not start then break end
			local x = start > 1 and oMeasureText(string.sub(text, 1, start - 1), f):sizex() or 0
			-- the longest run of words from `start` that fits; a single word wider than the limit stays whole
			local stop, word = nil, start
			while word do
				local sp = string.find(text, " ", word, true)
				local upto = sp and sp - 1 or n
				if stop and oMeasureText(string.sub(text, start, upto), f):sizex() > limit then break end
				stop = upto
				word = sp and string.find(text, "[^ ]", sp)
			end
			list[#list + 1] = string.sub(text, start, stop)
			list[#list + 1] = x
			start = stop + 1
		end
		if #list > 2 then c = list end
		if dev and dev.debug_pieces and string.find(text, dev.debug_pieces, 1, true) then
			local s = "[UI4K] PIECES whole " .. oMeasureText(text, f):sizex() .. ":"
			for i = 1, #list, 2 do s = s .. " [" .. list[i] .. "]@" .. list[i + 1] .. "w" .. oMeasureText(list[i], f):sizex() end
			print(s)
		end
	end
	per[text] = c
	return c
end

-- only text drawn at its natural size and unrotated is cut up: a point, or a box with no size
local function natural(where, angle)
	if angle and angle ~= 0 then return false end
	if IsPoint(where) then return true end
	return IsBox(where) and where:sizex() == 0 and where:sizey() == 0
end

local function moved(where, dx)
	if dx == 0 then return where end
	if IsPoint(where) then return point(where:x() + dx, where:y()) end
	local pt = point(where:minx() + dx, where:miny())
	return box(pt, pt)
end

-- The engine's StretchText as it stands: it draws every stretched line, those of DrawText too.
local oStretchRaw = keep(UIL, "UIL.", "StretchText")

-- (text, where, font, ...): `where` is a point for DrawText and a box for the Stretch calls
local function text_call(name, conv, is)
	local o = keep(UIL, "UIL.", name)
	if not o then return end
	UIL[name] = function(text, where, ...)
		if untouched() then return o(text, where, ...) end
		if where and is(where) then where = conv(where) end
		local f, r
		if select("#", ...) == 0 then r = cur else f, r = F((...)) end
		local x, y
		if r and where then x, y = start_of(where) end
		if not x then r = false end -- not stretched, or a box of the caller's own, into which the engine stretches
		if select("#", ...) == 0 then
			if r then return oStretchRaw(text, stretch_box(r, x, y, text)) end
			return o(text, where)
		end
		if G.max_text_w and where then
			local _, _, angle = ...
			local c = natural(where, angle) and pieces(text, f)
			if c then
				for i = 1, #c, 2 do
					if r then
						oStretchRaw(c[i], stretch_box(r, x + c[i + 1] * r[1] / r[2], y, c[i], f), f, select(2, ...))
					else
						o(c[i], moved(where, c[i + 1]), f, select(2, ...))
					end
				end
				return
			end
		end
		if r then return oStretchRaw(text, stretch_box(r, x, y, text, f), f, select(2, ...)) end
		return o(text, where, f, select(2, ...))
	end
end

text_call("DrawText", SP, IsPoint)   -- (text, point, font, color, angle)
text_call("StretchText", SB, IsBox)  -- (text, box, font, color, angle)

-- An outline for a line that is drawn in pieces. The engine lays the letters of outlined text out slightly
-- differently from plain text (measured: up to 2% narrower or wider, depending on the letters), so pieces of
-- engine-outlined text would not meet where MeasureText says. Plain text does land exactly, so the outline is
-- made from it: the same piece drawn in the outline colour at 8 points around its place, 16 for a thick outline,
-- and the letters on top. This also needs less of the text cache than the engine's outline, which keeps a second,
-- larger picture of every string.
local rings = {}
local function ring(thick)
	local r = rings[thick]
	if r then return r end
	r = {}
	local function around(d)
		for dy = -1, 1 do
			for dx = -1, 1 do
				if dx ~= 0 or dy ~= 0 then r[#r + 1] = dx * d r[#r + 1] = dy * d end
			end
		end
	end
	around(thick)
	if thick >= 3 then around(thick / 2) end -- so thin strokes leave no gaps between the copies
	rings[thick] = r
	return r
end

local oDrawTextRaw = keep(UIL, "UIL.", "DrawText")
local function outline_in_pieces(c, b, f, r, color, shadow_color, thick)
	local x, y = b:minx(), b:miny()
	local around = ring(thick < 0 and -thick or thick)
	local function piece(i, dx, dy, ink)
		local px, py = x + c[i + 1] + dx, y + dy
		if r then px = x + c[i + 1] * r[1] / r[2] + dx return oStretchRaw(c[i], stretch_box(r, px, py, c[i], f), f, ink) end
		return oDrawTextRaw(c[i], point(px, py), f, ink)
	end
	for i = 1, #c, 2 do
		for k = 1, #around, 2 do piece(i, around[k], around[k + 1], shadow_color) end
	end
	for i = 1, #c, 2 do piece(i, 0, 0, color) end
end

-- A shadow or outline thickness for a stretched line: the engine stretches it together with the letters.
local function thinner(v, r)
	if not r or type(v) ~= "number" or v == 0 then return v end
	local t = (v * r[2] + (v > 0 and r[1] or -r[1]) / 2) / r[1]
	return t ~= 0 and t or (v > 0 and 1 or -1)
end

-- (text, box, font, color, shadow_color, offset, ...): the offset is a thickness in pixels.
-- angle_at says which of the arguments after the offset is the angle.
local function shadow_call(name, angle_at, outline)
	local o = keep(UIL, "UIL.", name)
	if not o then return end
	UIL[name] = function(text, b, font, color, shadow_color, ...)
		if untouched() then return o(text, b, font, color, shadow_color, ...) end
		if b and IsBox(b) then b = SB(b) end
		local f, r = F(font)
		local c = G.max_text_w and b and natural(b, (select(angle_at, ...))) and pieces(text, f)
		local x, y
		local thin = r	-- (into a box of the caller's own the engine stretches too, shadow and all)
		if r and b then x, y = start_of(b) end
		if not x then r = false end
		if not c then
			if r then b = stretch_box(r, x, y, text, f) end
			if select("#", ...) == 0 then return o(text, b, f, color, shadow_color) end
			return o(text, b, f, color, shadow_color, thinner(offs((...)), thin), select(2, ...))
		end
		if outline and oDrawTextRaw then
			local thick = offs((...))
			if type(thick) == "number" and thick ~= 0 then
				return outline_in_pieces(c, b, f, r, color, shadow_color, thick)
			end
		end
		for i = 1, #c, 2 do
			local at
			if r then at = stretch_box(r, x + c[i + 1] * r[1] / r[2], y, c[i], f) else at = moved(b, c[i + 1]) end
			if select("#", ...) == 0 then
				o(c[i], at, f, color, shadow_color)
			else
				o(c[i], at, f, color, shadow_color, thinner(offs((...)), thin), select(2, ...))
			end
		end
	end
end

shadow_call("StretchTextShadow", 3)         -- (.., offset, direction, angle, extrude)
shadow_call("StretchTextOutline", 2, true)  -- (.., offset, angle)

local oDrawLine = keep(UIL, "UIL.", "DrawLine")
UIL.DrawLine = function(p1, p2, ...) -- (point, point, color)
	if num == den or not (p1 and p2 and IsPoint(p1) and IsPoint(p2)) then
		return oDrawLine(p1, p2, ...)
	end
	-- The engine only draws hairlines, which all but vanish at 4K (the almanac graphs use them). Draw
	-- as many side-by-side lines as the scale rounds to, stepped across the line's shorter direction.
	local x1, y1, x2, y2 = p1:x() * num / den, p1:y() * num / den, p2:x() * num / den, p2:y() * num / den
	local dx, dy = x2 - x1, y2 - y1
	if dx < 0 then dx = -dx end
	if dy < 0 then dy = -dy end
	local sx, sy = 0, 1
	if dy > dx then sx, sy = 1, 0 end
	for k = 0, (num + den / 2) / den - 1 do
		oDrawLine(point(x1 + sx * k, y1 + sy * k), point(x2 + sx * k, y2 + sy * k), ...)
	end
end

local oDrawSolidTriangle = keep(UIL, "UIL.", "DrawSolidTriangle")
if oDrawSolidTriangle then
	UIL.DrawSolidTriangle = function(p1, p2, p3, ...)
		if num ~= den then
			if p1 and IsPoint(p1) then p1 = SP(p1) end
			if p2 and IsPoint(p2) then p2 = SP(p2) end
			if p3 and IsPoint(p3) then p3 = SP(p3) end
		end
		return oDrawSolidTriangle(p1, p2, p3, ...)
	end
end

local function box_result(name)
	local o = keep(UIL, "UIL.", name)
	if not o then return end
	UIL[name] = function(...)
		if num == den then return o(...) end
		return ret_box(o(...))
	end
end

box_result("GetClipRect")
box_result("GetSafeArea")
box_result("GetTransitionRect")

-- transitions (fades / slides) carry rectangles inside their description table
local function scale_descr(descr)
	if num == den or type(descr) ~= "table" then return descr end
	local copy = {}
	for k, v in pairs(descr) do
		if type(v) == "userdata" and IsBox(v) then
			v = SB(v)
		end
		copy[k] = v
	end
	return copy
end

local oCreateTransition = keep(UIL, "UIL.", "CreateTransition")
UIL.CreateTransition = function(descr, ...)
	return oCreateTransition(scale_descr(descr), ...)
end

local oChangeTransition = keep(UIL, "UIL.", "ChangeTransition")
UIL.ChangeTransition = function(id, descr, ...)
	return oChangeTransition(id, scale_descr(descr), ...)
end

---------------------------------------------------------------------------------------------------
-- mouse and world <-> screen

-- terminal.MouseEvent is plain Lua that the engine scripts may assign again on every load,
-- so wrap whatever is there now - unless it is already our wrapper.
do
	local inner = terminal.MouseEvent
	if inner == G.mouse_wrapper then inner = G.mouse_inner end
	G.mouse_inner = inner
	G.mouse_wrapper = function(name, pt, ...)
		if num ~= den and pt and IsPoint(pt) then pt = UP(pt) end
		return inner(name, pt, ...)
	end
	terminal.MouseEvent = G.mouse_wrapper
end

local oGetMousePos = keep(terminal, "terminal.", "GetMousePos")
terminal.GetMousePos = function(...)
	if num == den then return oGetMousePos(...) end
	return ret_point(oGetMousePos(...))
end

local oSetMousePos = keep(terminal, "terminal.", "SetMousePos")
if oSetMousePos then
	terminal.SetMousePos = function(pt, ...)
		if num ~= den and pt and IsPoint(pt) then pt = SP(pt) end
		return oSetMousePos(pt, ...)
	end
end

local function point_in(name) -- global engine function taking a screen point first
	local o = keep(_G, "_G.", name)
	if not o then return end
	rawset(_G, name, function(pt, ...)
		if num ~= den and pt and IsPoint(pt) then pt = SP(pt) end
		return o(pt, ...)
	end)
end

local function point_out(name) -- global engine function returning a screen point first
	local o = keep(_G, "_G.", name)
	if not o then return end
	rawset(_G, name, function(...)
		if num == den then return o(...) end
		return ret_point(o(...))
	end)
end

point_in("GetTerrainCursorXY")
point_in("GetTerrainCursorObjXY")
point_in("GetTerrainCursorObjSelXY")
point_in("ScreenToGame")
point_out("GameToScreen")

---------------------------------------------------------------------------------------------------
-- class patches (applied to the class definitions before inheritance is resolved)

function OnMsg.ClassesGenerate(classdefs)
	-- the movie control hands its box straight to the movie object
	local bp = classdefs.BinkPlayer
	if bp and bp.Draw then
		local oDraw = bp.Draw
		bp.Draw = function(self)
			if num == den then return oDraw(self) end
			local vbox = self.box
			self.box = SB(vbox)
			oDraw(self)
			self.box = vbox
		end
	end
end

-- In a window, the game remembers the window size from UIL.GetScreenSize each time the window is resized.
-- Put the real size back, or the next launch would open a window of the virtual size.
local function patch_window_size_memory()
	local target = rawget(_G, "gameTerminalTarget")
	if not target or not target.OnSystemSize or G.window_memory_patched == target.OnSystemSize then return end
	local oOnSystemSize = target.OnSystemSize
	target.OnSystemSize = function(self, ...)
		local storage = rawget(_G, "DeveloperStorage")
		local options = storage and storage.EngineOptions
		local w, h = options and options.WindowedWidth, options and options.WindowedHeight
		local result = oOnSystemSize(self, ...)
		if options and G.borderless then	-- the size to remember is that of the window with a frame
			options.WindowedWidth, options.WindowedHeight = w, h
		elseif options and num ~= den and G.real_w > 0 and not IsFullScreen() then
			options.WindowedWidth, options.WindowedHeight = G.real_w, G.real_h
		end
		return result
	end
	G.window_memory_patched = target.OnSystemSize
	-- Windows tells a window its size when it comes back from the task bar, and the game answers with a change of the
	-- video mode, for players who drag the border. Without a border there is nothing to answer.
	local desktop = rawget(_G, "desktopTerminalTarget")
	if desktop and desktop.OnSystemSizeRequest then
		local request = desktop.OnSystemSizeRequest
		desktop.OnSystemSizeRequest = function(self, ...)
			if G.borderless then return end
			return request(self, ...)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- the UI Size option
--
-- The game's video options are properties of the class EngineOptionsClass; the options screen fills any control
-- whose id matches a property and writes the player's choice back (Dialog:BindControls). So the option is added
-- in three places, all before the classes are built:
--   the property itself, so the options object carries a UISize value;
--   Load and Save, which copy each option by name between the object and the saved table;
--   a combo box named "UISize" in the one free slot of the Visuals tab (third column, last row).
-- EngineOptions.Apply (wrapped above) then sees UISize in the options it is given and rescales.
local function add_size_control(dlg)
	local combo_class = rawget(_G, "TropicoLabeledComboBox")
	if not combo_class then return end
	local win = combo_class:new(dlg) -- set up exactly like its neighbours in uiOptionsTropico4.designer.lua
	win:SetId("UISize")
	win:SetPos(point(487, 645))
	win:SetSize(point(160, 175))
	win:SetRolloverStyle("Tropico")
	win:SetTab(4)
	win:SetLabelSize(point(150, 26))
	win:SetAutosizeLimit(#UI_SIZES) -- show every size without a scroll bar
	win:SetButtonImage("UI/combobutton.tga")
	win:SetEditFrameImage("")
	win:SetEditImgCenterRectangle(box(60, 0, 116, 35))
	win:SetListFrameImage("UI/dropmenu.tga")
	win:SetListImgCenterRectangle(box(60, 36, 116, 73))
	win:SetButtonPadding(3)
	win:SetItemsPadding(point(5, 5))
	win:SetFontStyle("Pregame18")
	win:SetScrollBar(true)
	win:SetScrollButtonImage("")
	win:SetScrollThumbImage("ui/scrollthumbvertical.tga")
	win:SetScrollBackImage("ui/scroll back vertical.tga")
	win:SetScrollAutohide(true)
	win:SetScrollPadding(3)
	win:SetLabelText("<center>" .. T("UI Size"))
	win:SetLabelFontStyle("Pregame20Bold")
	win:SetLabelColor(RGBA(1, 52, 78, 255))
	-- A list always opens downward, and this control is in the last row: at the larger UI sizes the list would
	-- run off the bottom of the screen. When it would, open it upward, ending where the control starts.
	local combo = win.combo
	local oOpen = combo.OnComboOpen
	combo.OnComboOpen = function(this, ...)
		this:SetDropdownPos() -- the usual place, below the control
		local list = this.drop_dialog
		if list.box:maxy() > UIL.GetScreenSize():maxy() then
			list:SetPos(point(list.box:minx(), this.box:miny() - list.box:sizey()))
		end
		return oOpen(this, ...)
	end
end

---------------------------------------------------------------------------------------------------
-- the almanac's housing graph
--
-- The Economy page of the almanac has a row "Open Housing Family Slots": homes that still have room for a
-- family. The number on the row is right; the graph behind it is not. Every month the game writes the number of
-- homeless people into its history twice, once under the name the Homeless graph reads and once under the name
-- this graph reads (UI/uiAlmanacPages.lua, OnMsg.NewMonth), so the graph is a second Homeless graph.
-- Here the number of open slots is written in its place. Months recorded without this file keep what the game
-- wrote, so a graph that reaches back before the file was installed starts with the wrong numbers.
-- Nothing else in a save game changes. G.fix_housing_graph = false leaves the game's record alone.
--
-- Three graphs of the Threat Level page have the same trouble in a milder form. The rows count every rebel, every
-- criminal and everybody in the army. What is recorded each month is the rebels and criminals who happen to be out
-- in the open, and the plain soldiers without generals, SWAT members and cadets. So a year with 26 rebels in hiding
-- was a year with none on the graph, which then jumped to the row's number at its last point. Here the row's own
-- number is recorded. Only the almanac reads these records. G.fix_graph_history = false leaves them alone.
local COUNTED = {
	rebels_count = function() return UIPlayer:CountRebels() end,
	criminals_count = function() return GetCriminalCount() end,
	soldiers_count = function() return GetSoldierCount() end,
}
local housing_hooked = false
local function wrap_housing_history()
	local player = rawget(_G, "Player")
	local add = type(player) == "table" and rawget(player, "AddHistory")
	if type(add) ~= "function" or housing_hooked == player then return end
	housing_hooked = player
	player.AddHistory = function(self, amount, building, kind, ...)
		if kind == "free_housing_rooms" and G.fix_housing_graph ~= false then
			local count = rawget(_G, "GetFreeHousingRooms")
			local ok, rooms = pcall(count)
			if ok and type(rooms) == "number" then amount = rooms end
		elseif COUNTED[kind] and G.fix_graph_history ~= false then
			local ok, n = pcall(COUNTED[kind])
			if ok and type(n) == "number" then amount = n end
		end
		return add(self, amount, building, kind, ...)
	end
end

---------------------------------------------------------------------------------------------------
-- where the almanac's graph lines sit
--
-- A graph in the almanac is cut into bands by the numbers on its left edge (0, 10, 20 ...). To place a point the
-- game finds the point's band and then works out how far up the band it goes, in whole numbers only
-- (HGE/UI/Controls/uiGraph.lua, GraphCtrl:FindPoint): a band 18 pixels tall that stands for 10 gives 18 / 10 = 1
-- pixel for each 1, where 1.8 would be right. So on a graph that runs from 0 to 50 a 9 is drawn at half the height
-- of a 10, and a line that climbs steadily is drawn as a staircase with a jump at every band. Other ranges are off
-- the other way: on a graph from -120 to 120 a point can land above the next band's line.
-- Here that last step is one multiplication and one division, rounded, so a point sits where its number says, to
-- the pixel. The band lines and the numbers beside them are the game's own and are not touched.
-- G.fix_graph_lines = false gives the game's placing back.
local graph_hooked = false
local function wrap_graph_points()
	local graph = rawget(_G, "GraphCtrl")
	local find = type(graph) == "table" and rawget(graph, "FindPoint")
	local muldiv = rawget(_G, "MulDivRound")
	if type(find) ~= "function" or type(muldiv) ~= "function" or graph_hooked == graph then return end
	graph_hooked = graph
	graph.FindPoint = function(self, val)
		local step, band, low, bands, rect = self.y_step, self.y_element, self.y_min, self.y_parts, self.graph_rect
		if G.fix_graph_lines == false or type(val) ~= "number" or type(step) ~= "number" or step <= 0
			or type(band) ~= "number" or type(low) ~= "number" or type(bands) ~= "number" or not rect then
			return find(self, val)
		end
		for i = 0, bands do
			if val >= low and val < low + step then
				return rect:maxy() - i * band - muldiv(val - low, band, step)
			end
			low = low + step
		end
		return find(self, val) -- outside the graph: the game's own answer (it draws no point)
	end
end

---------------------------------------------------------------------------------------------------
-- two almanac pages that draw something else
--
-- Economy, Top Import: a row says what a good cost to import this year and last year, and its graph draws what the
-- same good earned as an EXPORT, year by year, with this year's import as the last point (UI/uiAlmanacPages.lua,
-- ShowAlmanacEconomyTopImport: the rows were copied from Top Export and one word was left as it was). On an island
-- that imports what it does not sell, that is a line at zero with a fall at the end.
-- Overview, Tourists: the Overview page counts the tourists of the year. Its own Tourists page, one click on, shows
-- the average size of an arriving group under the same name (the tourists of the year divided by the number of
-- arrivals), in the row and in the graph.
-- Here both draw what they are called. The numbers were recorded all along, so old years are right too.
-- G.fix_graph_history = false gives the game's own back.
local function right_history(id, data)
	local player = UIPlayer
	if id ~= "idTopImport" and id ~= "idTourists" or type(data) ~= "table" then return end
	for i = 1, #data do
		for j = 1, #data[i] do
			local row = data[i][j]
			local graph = type(row) == "table" and row.graph_params
			local kind = type(graph) == "table" and graph.type
			if type(kind) == "table" then
				if id == "idTopImport" and kind[1] == "export" and kind[2] then
					graph.type = { "import", kind[2] }
				elseif id == "idTourists" and kind[1] == "tourism_rating" and kind[2] == "tourists_arrived" then
					graph.fn = function(...) return player:GetBalanceValue(...) end
					row.value1 = player:GetBalanceValue("yearly", kind[1], kind[2])
					if type(row.value2) == "number" then row.value2 = player:GetBalanceValue(GetYear() - 1, kind[1], kind[2]) end
				end
			end
		end
	end
end
local function wrap_page_data(classdefs)
	local page = classdefs and classdefs.AlmanacBasePage
	local set = type(page) == "table" and rawget(page, "SetData")
	if type(set) ~= "function" or rawget(page, "ui4k_history") then return end
	page.ui4k_history = true
	page.SetData = function(self, data, ...)
		if G.fix_graph_history ~= false then
			local ok, err = pcall(right_history, self.id, data)
			if not ok then print("[UI4K] almanac page left as it was: " .. tostring(err)) end
		end
		return set(self, data, ...)
	end
end

---------------------------------------------------------------------------------------------------
-- the years and the height of the almanac's graphs
--
-- The years written under a graph are the last forty (GetFirstAlmanacYear). The lines are drawn from the first year
-- of the city on (UI/uiAlmanacBasePage.lua, GetGraphVals), and the first of their points is put at the left edge all
-- the same. For forty years that is the same thing. After that every line sits under the wrong years, one year
-- further off with each year that passes, and the newest years fall off the right edge: in a city begun in 1950 the
-- graph that says 2003 at its end shows 1990 there. Here the years before the left edge are left out of the
-- lines, so each point sits over its year. G.fix_graph_years = false gives the game's own back.
--
-- G.fit_graphs, on top of that, makes room for the lines that are ticked:
-- * a graph starts a year before the first of its lines leaves zero, and shows ten years at least. Without this a
--   count begun in the city's fiftieth year is a stub at the right edge for years.
-- * its height fits its numbers: the game has 1000 and then 5000, so 1,340 people are drawn in the bottom quarter;
--   here that is 1500. Graphs of up to 100 stay as they are, since most of those are percentages, and every graph
--   keeps its zero line, so a small change is never made to look like a large one.
-- G.fit_graphs = false gives the game's own back.
local function only_years_shown(self, draw, ...)
	local skip, get = self.x_min - InitialYear, self.GetValues
	if G.fix_graph_years == false or skip <= 0 or type(get) ~= "function" then return draw(self, ...) end
	local cut = {}
	for i, line in ipairs(get(self)) do
		cut[i] = {}
		for j = skip + 1, #line do cut[i][j - skip] = line[j] end
	end
	local own = rawget(self, "GetValues")
	self.GetValues = function() return cut end
	local ok, a = pcall(draw, self, ...)
	self.GetValues = own
	if ok then return a end
	return draw(self, ...)
end
-- The smallest height that holds everything from low to high in at most five bands, zero included: the size of a
-- band, the top and the bottom. Nothing for numbers the game's own list serves as well.
local function graph_height(low, high)
	if low >= 0 and (high <= 5 or high > 50 and high <= 100) then return end
	local down, up = low < 0 and -low or 0, high > 0 and high or 0
	local base = 1
	while base <= 100000000 do
		for _, by in ipairs{ 10, 20, 25, 50 } do
			local step = base * by / 10
			if step * 10 == base * by then
				local below = down / step + (down % step > 0 and 1 or 0)
				local above = up / step + (up % step > 0 and 1 or 0)
				if below + above <= 5 and Max(below, above) < 2147483647 / step then return step, above * step, -below * step end
			end
		end
		base = base * 10
	end
end
local function fit_graph(self)
	local values = self:GetValues()
	local years, fit = G.fix_graph_years ~= false, G.fit_graphs ~= false
	local first, last = GetFirstAlmanacYear(), GetYear()
	local from = first
	if years and fit then
		local start
		for _, line in ipairs(values) do
			local at = line.starts	-- (t4people.lua says where its lines start)
			for j = Max(first - InitialYear, 0) + 1, #line do
				if at then break end
				if line[j] ~= 0 then at = j - 1 end
			end
			if at and (not start or at < start) then start = at end
		end
		if start then from = Max(first, Min(InitialYear + start - 1, last - 10)) end
	end
	if self.x_min ~= from then
		self.x_min = from
		local span = last - from
		self.x_step = span <= 5 and 1 or span <= 10 and 2 or span <= 25 and 5 or 10
		self:RecalcGraphRect()
	end
	if not fit then return end
	local low, high = 0, 0
	for _, line in ipairs(values) do
		for j = Max(years and self.x_min - InitialYear or 0, 0) + 1, #line do
			if type(line[j]) == "number" then low, high = Min(low, line[j]), Max(high, line[j]) end
		end
	end
	local step, top, bottom = graph_height(low, high)
	if step then self:SetY(step, top, bottom) end
end
local function wrap_graph_range(classdefs)
	local graph = classdefs and classdefs.TropicoGraphCtrl
	local update = type(graph) == "table" and rawget(graph, "UpdateYRange")
	if type(update) ~= "function" or rawget(graph, "ui4k_range") then return end
	graph.ui4k_range = true
	graph.UpdateYRange = function(self, ...)
		local a = update(self, ...)
		local ok, err = pcall(fit_graph, self)
		if not ok then print("[UI4K] almanac graph left as it was: " .. tostring(err)) end
		return a
	end
	graph.CalcValuesPos = function(self, ...) return only_years_shown(self, GraphCtrl.CalcValuesPos, ...) end
	graph.FindValue = function(self, ...) return only_years_shown(self, GraphCtrl.FindValue, ...) end
end

---------------------------------------------------------------------------------------------------
-- graph lines in Colorblind Mode
--
-- Options > General has a Colorblind Mode, but all it does is print the map overlays in gray. The almanac's graphs
-- keep their colors, and the first two lines of every page are a green and a red that look the same to somebody
-- who is red-green colorblind, as do the first and the eighth. With the mode on, the lines and their check marks
-- take the colors below. They were searched for by computer: seen with either kind of red-green blindness, any two of
-- the first eight are at least 10 apart (8 is a common target; the game's first two are 2.8 apart), and all of them
-- stand out from the almanac's paper by 3 to 1 or more. The last three are closer to the others, 6 and up.
-- G.colorblind_charts = false leaves the game's colors in every mode.
local TOLD_APART = {
	{ 0, 102, 0 }, { 204, 0, 238 }, { 0, 0, 68 }, { 102, 0, 136 }, { 204, 34, 102 }, { 102, 0, 0 }, { 34, 102, 170 }, { 0, 0, 204 },
	{ 68, 136, 0 }, { 34, 34, 102 }, { 136, 0, 68 },
}
local function wrap_line_colors()
	local color = rawget(_G, "GetColor")	-- (UI/ControlSets/uiGraph.lua: the color of the page's row number i)
	if type(color) ~= "function" or color == G.line_color then return end
	G.line_color = function(i, ...)
		local c = type(i) == "number" and TOLD_APART[i]
		if c and G.colorblind_charts ~= false then
			local account = rawget(_G, "AccountStorage")
			local options = type(account) == "table" and account.GeneralOptions
			if type(options) == "table" and options.Colorblind then return RGB(c[1], c[2], c[3]) end
		end
		return color(i, ...)
	end
	rawset(_G, "GetColor", G.line_color)
end

---------------------------------------------------------------------------------------------------
-- building and road previews in Colorblind Mode
--
-- The game shows what stands in the way of a building in red, and a road's preview in red or in green: the one pair a
-- red-green colorblind builder cannot tell apart. With Colorblind Mode on, "no" is orange and "yes" is blue.
-- G.colorblind_cursors = false leaves the game's colors in every mode.
local function orange_and_blue()
	if G.colorblind_cursors == false then return false end
	local account = rawget(_G, "AccountStorage")
	local options = type(account) == "table" and account.GeneralOptions
	return type(options) == "table" and options.Colorblind and true or false
end
local function wrap_build_colors()
	local base = rawget(_G, "base_construction")	-- (Game/construction.lua; the road tool looks here too)
	if type(base) == "table" and base.UpdateColorization and base.UpdateColorization ~= G.build_colors then
		local update, red = base.UpdateColorization, base.forbid_objects_color
		G.build_colors = function(self, can_place, ...)
			local ours = orange_and_blue()
			base.forbid_objects_color = ours and RGB(200, 110, 0) or red
			update(self, can_place, ...)
			if ours and can_place and self.user_activated and self.cursor_objects then
				self.cursor_objects:ForEach(function(o) self:Colorize(o, RGB(60, 100, 190)) end)
			end
		end
		base.UpdateColorization = G.build_colors
	end
	local road = rawget(_G, "road_construction")
	if type(road) == "table" and road.UpdatePlaceError and road.UpdatePlaceError ~= G.road_colors then
		local check = road.UpdatePlaceError
		G.road_colors = function(self, ...)
			check(self, ...)
			if orange_and_blue() and self.cursor then
				self.cursor:SetColorModifier(self.road_error and RGB(100, 55, 0) or RGB(0, 45, 100))
			end
		end
		road.UpdatePlaceError = G.road_colors
	end
end

---------------------------------------------------------------------------------------------------
-- lines saved in another language
--
-- The almanac's Foreign and Factions pages list what others like and dislike about El Presidente: "+Elected as
-- Capitalist", "-Same Sex Marriages". The game puts most of its words into a save as numbers and looks them up when
-- it draws them, but these lines are translated first and then stored (CharacterTraits.lua, InsertToQ). So a save
-- from a Russian copy shows them in Russian in every other copy, and where the letters are missing from the font,
-- as a row of question marks. The id of the trait or edict is stored beside each line. When a save is loaded, the
-- lines are made again from the ids, the way the game made them, in the language of this copy; a line whose id is
-- not known here stays as it is. In a save from the same language nothing changes.
-- G.fix_saved_lines = false leaves the lines alone.
local OTHER_LINES = {	-- the lines that belong to no trait and no edict: { with a plus, with a minus }
	LeaderRespect = { "[[17020][Faction leader happy][]]", "[[17021][Faction leader unhappy][]]" },
	Recicling = { "[[GarbageDump mode3_name][Recycling][GarbageDump name]]" },	-- (the game's spelling)
}
local function edict_names()
	local names, edict = {}, rawget(_G, "Edict")
	for _, class in pairs(rawget(_G, "g_Classes") or {}) do
		-- (first whether it is an edict at all: asking any other class for its id makes the game write a report to
		-- its log, and for all the classes there are that took seconds on every load)
		local ancestors = type(class) == "table" and class ~= edict and rawget(class, "__ancestors")
		if type(ancestors) == "table" and ancestors.Edict and type(class.id) == "string"
			and type(class.display_name) == "string" and class.display_name ~= "" then
			names[class.id] = class.display_name
		end
	end
	return names
end
local function write_lines_again(lists, name_of)
	local changed = 0
	for _, list in pairs(type(lists) == "table" and lists or {}) do
		for _, line in pairs(type(list) == "table" and list or {}) do
			local text = type(line) == "table" and line.text
			local sign = type(text) == "string" and string.sub(text, 1, 1)
			if line.id and (sign == "+" or sign == "-") then
				local name = name_of(line.id, sign == "-")
				if type(name) == "string" and name ~= "" then
					local new = Translatef(sign == "-" and "[[13860][-%s1][]]" or "[[13861][+%s1][]]", name)
					if type(new) == "string" and new ~= "" and new ~= text then
						line.text = new
						changed = changed + 1
					end
				end
			end
		end
	end
	return changed
end
local function fix_saved_lines()
	if G.fix_saved_lines == false then return 0 end
	local function trait_name(id)
		local trait = GetTraitById(id)
		return trait and trait.name
	end
	local edicts = edict_names()
	local function edict_name(id, minus)
		local other = OTHER_LINES[id]
		return other and other[minus and 2 or 1] or edicts[id]
	end
	return write_lines_again(rawget(_G, "g_TraitForeignRelationModifiers"), trait_name)
		+ write_lines_again(rawget(_G, "g_TraitFactionRespectModifiers"), trait_name)
		+ write_lines_again(rawget(_G, "g_PoliticEdicts"), edict_name)
end
function OnMsg.LoadGame()
	local ok, n = pcall(fix_saved_lines)
	if not ok then
		print("[UI4K] the lines saved in another language stay as they are: " .. tostring(n))
	elseif n > 0 then
		print("[UI4K] " .. n .. " almanac lines saved in other words than this copy uses were written again")
	end
end

function OnMsg.ClassesGenerate(classdefs)
	wrap_housing_history()
	wrap_graph_points()
	wrap_page_data(classdefs)
	wrap_graph_range(classdefs)
	wrap_line_colors()
	wrap_build_colors()
	local options = rawget(_G, "EngineOptionsClass")
	if options and options.properties and options.Load and options.Save then
		local have = false
		for i = 1, #options.properties do
			if options.properties[i].id == "UISize" then have = true end
		end
		if not have then
			options.properties[#options.properties + 1] = { id = "UISize", editor = "combo", default = 1080,
				items = function()
					local items = {}
					for i = 1, #UI_SIZES do items[i] = { value = UI_SIZES[i].value, text = UI_SIZES[i].text } end
					return items
				end,
			}
			for i = 1, #options.properties do
				local p = options.properties[i]
				if p.id == "Resolution" and G.window_fix and type(p.items) == "function" then
					local items = p.items
					p.items = function(...)
						local list = items(...)
						if desktop_size() then
							table.insert(list, Min(2, #list + 1), { Width = -1, Height = -1, fullscreen = false, value = BORDERLESS, text = T("Borderless") })
						end
						return list
					end
				end
			end
			local oLoad, oSave = options.Load, options.Save
			options.Load = function(self, system_options, ...)
				oLoad(self, system_options, ...)
				if G.window_fix and is_borderless(system_options) then self.Resolution = BORDERLESS end
				self.UISize = type(system_options) == "table" and valid_size(system_options.UISize) or ui_height()
			end
			options.Save = function(self, system_options, ...)
				oSave(self, system_options, ...)
				if type(system_options) == "table" and self.Resolution == BORDERLESS then
					system_options.Width, system_options.Height, system_options.Borderless = -1, -1, true
				end
				if type(system_options) == "table" then system_options.UISize = valid_size(self.UISize) or ui_height() end
			end
		end
	end
	local designer = rawget(_G, "OptionsTropico4Designer")
	if designer and designer.Init and not rawget(designer, "UI4KSizeControl") then
		local oInit = designer.Init
		designer.UI4KSizeControl = true
		designer.Init = function(self, ...)
			oInit(self, ...)
			add_size_control(self)
		end
	end
end

-- A desktop created before this file was loaded still has the real screen size.
function OnMsg.Autorun()
	patch_engine_options()
	patch_window_size_memory()
	local desktop = rawget(terminal, "desktop")
	local target = rawget(_G, "desktopTerminalTarget")
	if desktop and target and desktop:GetSize() ~= UIL.GetScreenSize():size() then
		target:OnSystemSize()
	end
end

print("[UI4K] UI scaling loaded")

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["UI Size"] = "ﺣﺠﻢ اﻟﻮاﺟﻬﺔ",
	["Borderless"] = "ﺑﻼ إﻃﺎر",
}
WORDS["chinese"] = {
	["UI Size"] = "界面大小",
	["Borderless"] = "无边框",
}
WORDS["french"] = {
	["UI Size"] = "Taille interface",
	["Borderless"] = "Sans bordure",
}
WORDS["german"] = {
	["UI Size"] = "UI-Größe",
	["Borderless"] = "Randlos",
}
WORDS["italian"] = {
	["UI Size"] = "Scala interfaccia",
	["Borderless"] = "Senza bordi",
}
WORDS["japanese"] = {
	["UI Size"] = "UIサイズ",
	["Borderless"] = "ボーダーレス",
}
WORDS["koreana"] = {
	["UI Size"] = "UI 크기",
	["Borderless"] = "테두리 없음",
}
WORDS["polish"] = {
	["UI Size"] = "Skala interfejsu",
	["Borderless"] = "Bez ramki",
}
WORDS["russian"] = {
	["UI Size"] = "Размер меню",
	["Borderless"] = "Без рамки",
}
WORDS["spanish"] = {
	["UI Size"] = "Escala de interfaz",
	["Borderless"] = "Sin bordes",
}
-- [words end]
