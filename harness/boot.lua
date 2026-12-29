-- UI4K dev harness, part 1: runs with the BASE script tree on first load.
-- run-test.ps1 copies this to Packs\boot\persist\Game\Game\core\ for one test run and removes it afterwards.
-- It (1) forces a windowed launch, (2) logs real mouse/keyboard input, (3) skips the logo and intro movies.

if not rawget(_G, "FirstLoad") then return end
if not os.getenv("T4_TEST") then return end	-- left behind by a test that was cut off: do nothing (run-test.ps1 sets it)

local params = { width = 1600, height = 900, windowed = true }
if io.exists("ui4k-dev/params.lua") then
	local ok, t = pdofile("ui4k-dev/params.lua")
	if ok and type(t) == "table" then
		for k, v in pairs(t) do params[k] = v end
	end
end
-- T4_QUIET_SIZE=3840x2160 (set for run-test.ps1 together with T4_QUIET=1): the off-screen test window gets a true
-- picture of that size. It starts as an ordinary window; harness/test.lua switches the size at the main menu.
-- T4_QUIET=1 alone: params.quiet, which keeps the test's clicks away from the real mouse pointer (harness/test.lua).
do
	params.quiet = os.getenv("T4_QUIET") == "1"
	-- T4_MUTE=1: a silent run that is NOT off-screen (a real full-screen check while nobody needs the sound)
	params.mute = params.quiet or os.getenv("T4_MUTE") == "1"
	local w, h = string.match(os.getenv("T4_QUIET_SIZE") or "", "^(%d+)x(%d+)$")
	if w and params.quiet then
		params.quiet_size = { tonumber(w), tonumber(h) }
		params.width, params.height, params.windowed = 1600, 900, true
	end
end
rawset(_G, "g_UI4KParams", params)

-- Quiet runs make no sound (T4_QUIET=1, or T4_MUTE=1 alone): every volume the game sets becomes 0 for this run. Nothing is saved, so
-- the player's own volume settings stay as they are. (The Windows volume mixer is not used: it would remember
-- the mute for the next real start of the game.)
if params.mute then
	local m = rawget(_G, "g_UI4KMute")
	if not m then
		m = { set_type = rawget(_G, "SetTypeVolume"), set_bink = UIL.SetBinkVolume }
		rawset(_G, "g_UI4KMute", m)
		if m.set_type then SetTypeVolume = function(id, volume) return m.set_type(id, 0) end end
		if m.set_bink then UIL.SetBinkVolume = function(volume) return m.set_bink(0) end end
		print("[UI4K] quiet run: sound muted (types " .. tostring(m.set_type ~= nil) .. ", movies " .. tostring(m.set_bink ~= nil) .. ")")
	end
	function OnMsg.Autorun()
		-- sound types that got their volume before this file ran, and the movie player's own volume call
		local s = rawget(_G, "sound")
		if m.set_type and s and s.types then
			for i = 1, #s.types do m.set_type(s.types[i].id, 0) end
		end
		local bp = rawget(_G, "BinkPlayer")
		if bp and bp.SetVolume and m.bink_class ~= bp.SetVolume then
			local orig = bp.SetVolume
			bp.SetVolume = function(self, volume) return orig(self, 0) end
			m.bink_class = bp.SetVolume
		end
	end
end

do
	local flush = rawget(_G, "FlushLogFile")
	if flush then
		local oprint = print
		print = function(...)
			oprint(...)
			flush()
		end
	end
end
print("[UI4K] boot harness loaded (base tree, first load)")

-- params.hr_early = { uiTextureWidth = 8192, ... }: engine variables set right here (first script load) and once
-- more just before the render engine starts, i.e. before any texture exists.
local function set_hr_early(when)
	if type(params.hr_early) ~= "table" then return end
	for k, v in pairs(params.hr_early) do
		local ok, err = pcall(function() hr[k] = v end)
		print("[UI4K] hr_early (" .. when .. "): hr." .. k .. " = " .. tostring(v) .. (ok and "" or (" failed: " .. tostring(err))))
	end
end
set_hr_early("first script load")
-- params.config_early = { LowGpuMemory = true, ... }: entries of `config` set before the mod files load
if type(params.config_early) == "table" then
	for k, v in pairs(params.config_early) do
		config[k] = v
		print("[UI4K] config_early: config." .. k .. " = " .. tostring(v))
	end
end

-- 1. Video mode. autorun.lua calls EngineOptions.Startup() and then InitRenderEngine();
--    we override the mode in between without touching the saved options.
local orig_init = InitRenderEngine
InitRenderEngine = function(...)
	InitRenderEngine = orig_init
	if params.width and params.height and not params.native_mode then	-- native_mode = true: leave the game's own video mode
		config.Width = params.width
		config.Height = params.height
		config.IsFullscreen = not params.windowed
		config.Frequency = 0
		print("[UI4K] video mode override: " .. params.width .. "x" .. params.height .. (params.windowed and " windowed" or " fullscreen"))
	end
	-- The game stands still while its window is not the active one (config.RunUnfocused = 0 in the game's config).
	-- A test must go on when the user clicks another window.
	config.RunUnfocused = 1
	set_hr_early("before the render engine starts")
	return orig_init(...)
end

-- 2. Real input logger (our own skips below do not pass through here).
terminal.AddTarget({
	OnLButtonDown = function(self, pt) print("[UI4K] INPUT: mouse button at " .. tostring(pt)) return "continue" end,
	OnMousePos = function(self, pt)
		self.moves = (self.moves or 0) + 1
		if self.moves <= 6 then print("[UI4K] INPUT: mouse move to " .. tostring(pt)) end
		return "continue"
	end,
	OnKbdKeyDown = function() print("[UI4K] REAL INPUT: key") return "continue" end,
}, 1000000, "ui4k_input_log")

-- 3. Skip logos and intro the same way a click would.
local function find_class(win, cls)
	local children = win.children
	if not children then return end
	for i = 1, #children do
		local c = children[i]
		if c.class == cls then return c end
		local r = find_class(c, cls)
		if r then return r end
	end
end

-- params.no_skip = true leaves the opening screens alone, for tests that click them for real.
if not params.no_skip then CreateRealTimeThread(function()
	local seen, idle = false, 0
	local pt = point(1, 1)
	for n = 1, 1200 do
		Sleep(100)
		local desktop = rawget(terminal, "desktop")
		if desktop then
			local logo = find_class(desktop, "PlayLogo")
			local intro = find_class(desktop, "PlayIntro")
			if logo then
				seen, idle = true, 0
				if rawget(_G, "s_bLogoPlaying") then
					print("[UI4K] skipping logo")
					logo:OnLButtonDown(pt)
				end
			elseif intro then
				seen, idle = true, 0
				Sleep(300)
				if not intro.destroying then
					print("[UI4K] skipping intro")
					intro:OnLButtonDown(pt)
				end
			elseif seen then
				idle = idle + 1
				if idle > 30 then break end
			end
		end
	end
	print("[UI4K] logo/intro skipper finished")
end) end
