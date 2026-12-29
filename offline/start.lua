-- A start of the game up to the moment its window opens, with the game's own EngineOptions.lua and GameOptions.lua and the
-- mod's files, for offline/borderless.lua and offline/firststart.lua. (lib.lua first.)
HGE = "../Packs/boot/persist/Game/HGE/"
local real_dofile = dofile
FRAME, NONE = 281935872, -1879048192
NATIVE = {}	-- the engine's side: screen, set (engine variables), asked (what it was told to do), stored (saves)
local function stub() return function() end end
P2 = getmetatable(point(0, 0))
P2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
local B = {}
B.__index = B
function box(a, b, c, d) return setmetatable({ a = a, b = b, c = c, d = d }, B) end
function B:maxx() return self.c end
function B:maxy() return self.d end
function B:minx() return self.a end
function B:miny() return self.b end
function B:sizex() return self.c - self.a end
function B:sizey() return self.d - self.b end
function B:size() return point(self.c - self.a, self.d - self.b) end
function IsBox(x) return getmetatable(x) == B end
function IsPoint(x) return getmetatable(x) == P2 end
CreateRealTimeThread = function() end

-- files: the mod's files, in the order the game would load them; patched: the exe has the patch; saved: the saved video
-- options; how: desk = the desktop's size, gpu, memory, modes, storage = other saved things, id = the card now
function start_game(files, patched, saved, how)
	how = how or {}
	local desk = how.desk or { 3840, 2160 }
	for _, name in ipairs{ "g_UI4K", "g_T4GFX", "g_T4START", "EngineOptions", "EngineOptionsData", "EngineOptionsClass" } do rawset(_G, name, nil) end
	classdefs = {}
	local heard = {}	-- (nothing of the start before this one may answer)
	OnMsg = setmetatable({}, { __newindex = function(_, name, f) heard[name] = heard[name] or {} table.insert(heard[name], f) end })
	Msg = function(name, ...) for _, f in ipairs(heard[name] or {}) do f(...) end end
	FirstLoad = true
	NATIVE.asked, NATIVE.stored = {}, 0
	local set = { ShowCollisionsRange = patched and FRAME or 100, EnablePostProcSSAO = 0 }
	NATIVE.set = set
	hr = setmetatable({ GetHardwareInfo = function() return { videomem = how.memory or 4095, gpu = how.gpu or "some card", desktop_x = desk[1], desktop_y = desk[2] } end,
		GetVideoModes = function() return how.modes or { { Width = 1920, Height = 1080, RefreshRate = 60 }, { Width = 3840, Height = 2160, RefreshRate = 60 }, { Width = 3840, Height = 2160, RefreshRate = 120 } } end,
		GetHardwareDeviceID = function() return how.id or "id" end, GetMode = function() return NATIVE.screen.w, NATIVE.screen.h, 60 end, VideoModeChangeStatus = function() return 0 end,
		ChangeVideoMode = function(w, h, refresh, full, vsync)
			-- a window with the size it has already stays as it is unless its style changes (exe, 00429AB0)
			local kind = full and "full" or set.ShowCollisionsRange == NONE and "bare" or "frame"
			NATIVE.asked[#NATIVE.asked + 1] = w .. "x" .. h .. " " .. kind
			NATIVE.screen = { w = w, h = h, kind = kind, vsync = vsync }
			gameTerminalTarget:OnSystemSize()
		end }, { __index = set, __newindex = set })
	set.RTSCamera = {}
	DTM, sound = {}, { group_volumes = {}, types = {} }
	config = {}
	DefaultAccountStorage = { GeneralOptions = { Sound = 1, Voice = 1, Music = 1, CameraMoveSpeed = 1 } }
	AccountStorage, cameraRTS = { GeneralOptions = {} }, { SetProperties = function() end }
	DeveloperStorage = { id_old_rect = {}, EngineOptions = saved }
	for k, v in pairs(how.storage or {}) do DeveloperStorage[k] = v end
	SaveDeveloperStorage = function() NATIVE.stored = NATIVE.stored + 1 end
	UIL = setmetatable({ GetScreenSize = function() return box(0, 0, NATIVE.screen.w, NATIVE.screen.h) end }, { __index = function() return function() end end })
	terminal = setmetatable({}, { __index = function() return function() end end })
	Translatef, Entangle, IsDemo = function(t, a, b) return a .. "x" .. b end, function(t) return t end, function() return false end
	GetProcessorDescription = function() return "cpu", 8 end
	SetTypeVolume, SetPostProcPredicate, SetupViews, WaitNextFrame, DoResourceFailed = stub(), stub(), stub(), stub(), stub()
	IsFullScreen = function() return NATIVE.screen.kind == "full" end
	IsVSync = function() return NATIVE.screen.vsync end
	-- the game's own two (Game/terminal.lua and HGE/UI/Controls/uiDesktop.lua), without the parts that need the rest of the game
	gameTerminalTarget = { OnSystemSize = function() if not IsFullScreen() then
		DeveloperStorage.EngineOptions.WindowedWidth, DeveloperStorage.EngineOptions.WindowedHeight = UIL.GetScreenSize():size():xy() end end }
	desktopTerminalTarget = { OnSystemSize = stub(), OnSystemSizeRequest = function(self, pt) ChangeVideoModeLatent(pt:x(), pt:y(), 0, false, "Off") end }
	InitRenderEngine = function()
		local kind = config.IsFullscreen and "full" or set.ShowCollisionsRange == NONE and "bare" or "frame"
		NATIVE.asked[#NATIVE.asked + 1] = "start " .. config.Width .. "x" .. config.Height .. " " .. kind .. (config.Align and " " .. config.Align or "")
		NATIVE.screen = { w = config.Width, h = config.Height, kind = kind }
	end
	local original = InitRenderEngine
	NATIVE.screen = { w = 0, h = 0, kind = "none" }
	local said = print
	NATIVE.said = {}
	print = function(t) NATIVE.said[#NATIVE.said + 1] = tostring(t) end
	dofile = function(name) return real_dofile((string.gsub(name, "^hge/", HGE))) end
	for _, name in ipairs(files) do real_dofile("mod/" .. name .. ".lua") end
	real_dofile(HGE .. "core/EngineOptions.lua")
	real_dofile(HGE .. "core/GameOptions.lua")
	EngineOptions.Startup()
	InitRenderEngine()
	same("the start routine is the game's own again", InitRenderEngine, original)
	Msg("ClassesGenerate", classdefs)
	Msg("Autorun")
	print = said
end
