-- T4START: three start-up fixes for Tropico 4.
--
-- 1. Opening screens. The publisher logo, the developer logo and the title movie each wait for a click or a
--    key. This file answers each of them the way a click would, so the game goes straight to the main menu.
--
-- 2. Saved shaders. A shader is a small program for the graphics card; the game builds ("compiles") each one
--    the first time something that needs it comes into view, which freezes the picture for a moment (about
--    16 ms each, sometimes over 100 ms). On exit the game saves what it built to
--    AppData/ShaderCache/shaders.<build>.hpk so that the next session does not have to build it again.
--    With DLC installed that file never survives: the game loads its scripts twice at start-up (base scripts,
--    then the DLC scripts), and the second load takes the "game is running" marker of this very session for a
--    crash of the last one, prints "Start in Safe mode, deleting the shader cache" and deletes the file. Every
--    session then starts from nothing (measured: 240 shaders built again in one 7 minute session).
--    The fix: copy the file aside during the first load and put it back after the second load deleted it.
--    After a real crash the copy is not put back, so the game still gets the fresh start it wanted.
--
-- 3. First-start resolution. With no saved settings the game uses the desktop resolution only when the desktop
--    is smaller than 1920x1200; on any larger display (2560x1440, 4K) it falls back to its smallest mode,
--    1024x768. Here it starts at the desktop's resolution, whatever that is, or at 1920x1080 if the desktop's is
--    unknown or not in the display's list. If that start never gets as far as drawing a picture, the next one tries
--    the next smaller size. A resolution chosen in the options is never touched.
--
-- The file runs once per Lua load (base scripts at start-up, then again when the DLC scripts replace them).

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4START")
if not G then
	G = {
		skip_opening = true,	-- false: leave the opening screens alone
		keep_shaders = true,	-- false: leave the shader cache alone
		default_mode = true,	-- false: leave the first-start resolution alone
		crashed = false,		-- the last session did not close cleanly
		kept = false,			-- names of the cache files copied aside in the first load
	}
	rawset(_G, "g_T4START", G)
end

local first_load = rawget(_G, "FirstLoad") and true or false

---------------------------------------------------------------------------------------------------
-- 1. opening screens
--
-- PlayLogo and PlayIntro are the game's dialogs for the logos and for the title movie (UI/uiMainMenu.lua).
-- Both have a click handler; calling it is exactly what a click does, including stopping a movie that plays.
-- PlayLogo only accepts a click once s_bLogoPlaying is set, two frames after each logo starts.
local function wrap_opening()
	if not G.skip_opening then return end
	local logo, intro = rawget(_G, "PlayLogo"), rawget(_G, "PlayIntro")
	if logo and logo.Init and not rawget(logo, "T4StartWrapped") then
		local init = logo.Init
		logo.T4StartWrapped = true
		logo.Init = function(self, ...)
			init(self, ...)
			CreateRealTimeThread(function()
				local pt = point(1, 1)
				for n = 1, 400 do		-- gives up after 20 s; a click still works then
					if self.destroying then return end
					if rawget(_G, "s_bLogoPlaying") then self:OnLButtonDown(pt) end
					Sleep(50)
				end
			end)
		end
	end
	if intro and intro.Init and not rawget(intro, "T4StartWrapped") then
		local init = intro.Init
		intro.T4StartWrapped = true
		intro.Init = function(self, ...)
			init(self, ...)
			CreateRealTimeThread(function()
				Sleep(300)
				if not self.destroying then self:OnLButtonDown(point(1, 1)) end
			end)
		end
	end
end

function OnMsg.ClassesGenerate()
	wrap_opening()
end

---------------------------------------------------------------------------------------------------
-- 2. saved shaders
local DIR = "AppData/ShaderCache/"

local function cache_files(mask)
	local names = {}
	local ok, list = pcall(io.listfiles, DIR, mask, "")
	if not ok or type(list) ~= "table" then return names end
	for i = 1, #list do
		local name = string.match(tostring(list[i]), "([^/\\]+)$")
		if name then names[#names + 1] = name end
	end
	return names
end

local function copy(from, to)
	local ok, result = pcall(CopyFile, from, to)
	return ok and result and true or false
end

if G.keep_shaders and rawget(_G, "CopyFile") then
	if first_load then
		-- A real crash of the last session shows as safe mode in this first load. ui4k.lua clears that flag
		-- (to keep the video settings) and notes it in g_UI4K.safe_start, whichever of the two files runs first.
		local ui4k = rawget(_G, "g_UI4K")
		local cfg = rawget(_G, "config")
		G.crashed = not not (cfg and cfg.IsSafeMode or ui4k and ui4k.safe_start)
		G.kept = {}
		if G.crashed then
			print("[T4START] the last session did not close cleanly: shaders start fresh this time")
		else
			for _, name in ipairs(cache_files("shaders.*.hpk")) do
				if string.match(name, "^shaders%.%d+%.hpk$") and copy(DIR .. name, DIR .. name .. ".keep") then
					G.kept[#G.kept + 1] = name
				end
			end
		end
	elseif G.kept then
		local back = 0
		for _, name in ipairs(G.kept) do
			if not io.exists(DIR .. name) and io.exists(DIR .. name .. ".keep") and copy(DIR .. name .. ".keep", DIR .. name) then
				back = back + 1
			end
		end
		if back > 0 then print("[T4START] saved shaders put back after the game deleted them (" .. back .. " file)") end
		G.kept = false
	end
end

---------------------------------------------------------------------------------------------------
-- 3. first-start resolution
--
-- At start-up the game reads or chooses its video options (EngineOptions.Startup) and then opens the screen
-- (InitRenderEngine). This file runs before both, so it wraps InitRenderEngine and puts the resolution in between the two.
-- DeveloperStorage.T4FirstStart is the place in the list of sizes that is being tried. It is saved before the screen
-- opens and taken away once pictures are drawn, so if it is still there at the next start, that size did not work.
local function first_sizes()
	local eo = rawget(_G, "EngineOptions") or {}
	local info, modes = eo.hardware_info or {}, eo.video_modes or {}
	local dx, dy = tonumber(info.desktop_x) or 0, tonumber(info.desktop_y) or 0
	local sizes = {}
	local function add(w, h)
		if dx > 0 and dy > 0 and (w > dx or h > dy) then return end
		for i = 1, #sizes do if sizes[i][1] == w and sizes[i][2] == h then return end end
		for i = 1, #modes do
			if modes[i].Width == w and modes[i].Height == h then
				sizes[#sizes + 1] = { w, h }
				return
			end
		end
	end
	add(dx, dy)
	if dx > 0 and dx * 10 == dy * 16 then add(1920, 1200) end
	add(1920, 1080)
	add(1280, 720)
	sizes[#sizes + 1] = { 0, 0 }	-- the engine's own smallest: it tries 1024x768, 1280x720 and 1280x800 by itself
	return sizes
end

local function first_mode()
	local cfg, storage = rawget(_G, "config"), rawget(_G, "DeveloperStorage")
	local options = type(storage) == "table" and storage.EngineOptions
	if not cfg or type(options) ~= "table" or not cfg.IsFullscreen then return end
	local failed = tonumber(storage.T4FirstStart)
	if not (failed or G.fresh or cfg.Width == 0 and cfg.Height == 0) then return end
	local sizes = first_sizes()
	local try = Min((failed or 0) + 1, #sizes)
	local w, h = sizes[try][1], sizes[try][2]
	cfg.Width, cfg.Height = w, h
	options.Width, options.Height = w, h
	storage.T4FirstStart = try
	SaveDeveloperStorage()
	print("[T4START] " .. (failed and "the last start did not get as far as a picture: now trying " or "first start: ") ..
		(w == 0 and "the engine's own smallest size" or w .. "x" .. h))
end

if G.default_mode and first_load and rawget(_G, "InitRenderEngine") then
	local storage = rawget(_G, "DeveloperStorage")
	local saved = type(storage) == "table" and storage.EngineOptions
	local ok, id = pcall(function() return hr.GetHardwareDeviceID() end)
	G.fresh = not saved or ok and saved.HardwareDeviceID ~= id	-- (the same question the game asks a moment later)
	local init = InitRenderEngine
	InitRenderEngine = function(...)
		InitRenderEngine = init
		local ok, err = pcall(first_mode)
		if not ok then print("[T4START] first-start resolution left alone: " .. tostring(err)) end
		return init(...)
	end
end

-- Pictures are being drawn: the size works.
function OnMsg.Autorun()
	local storage = rawget(_G, "DeveloperStorage")
	if type(storage) ~= "table" or not storage.T4FirstStart then return end
	CreateRealTimeThread(function()
		WaitNextFrame(5)
		storage = DeveloperStorage
		if storage.T4FirstStart then
			storage.T4FirstStart = nil
			SaveDeveloperStorage()
		end
	end)
end

wrap_opening()
print("[T4START] start-up fixes loaded")
