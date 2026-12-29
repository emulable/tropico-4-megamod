-- Borderless full screen (mod/ui4k.lua): the entry in the list of resolutions, what is saved, what the engine is asked
-- for, against the game's own EngineOptions.lua and GameOptions.lua. The exe's side is tested elsewhere:
-- tools/test_patcher.py (the bytes) and tools/windowtest (what the patched code does with a window).
dofile("offline/lib.lua")
dofile("offline/start.lua")
local function start(patched, saved, desk) start_game({ "ui4k" }, patched, saved, { desk = desk }) end
local function options(more)
	local o = { Width = 3840, Height = 2160, WindowedWidth = 1600, WindowedHeight = 900, HardwareDeviceID = "id", Preset = "High", Vsync = "Off", Refresh = 0 }
	for k, v in pairs(more or {}) do o[k] = v end
	return o
end
local function log() local t = table.concat(NATIVE.asked, ", ") NATIVE.asked = {} return t end
-- the options screen: open it, choose a resolution, press OK (Game/UI/uiOptionsTropico4.lua, ApplyVisuals)
local function choose(value, keep)
	local obj = setmetatable({}, { __index = classdefs.EngineOptionsClass })
	obj:Load(DeveloperStorage.EngineOptions, AccountStorage.GeneralOptions)
	if value then obj:SetResolution(value) end
	local system, account = {}, {}
	obj:Save(system, account)
	local res = EngineOptions.Apply(system, account)
	if keep == false then
		EngineOptions.Apply(DeveloperStorage.EngineOptions, AccountStorage.GeneralOptions)
	elseif res then
		DeveloperStorage.EngineOptions = system
	end
	return res
end
local function now()
	local o = DeveloperStorage.EngineOptions
	return o.Width .. " " .. o.Height .. " " .. tostring(o.Borderless) .. " " .. tostring(o.WindowedWidth) .. "x" .. tostring(o.WindowedHeight)
end
local function names()
	local t = {}
	for i, p in ipairs(classdefs.EngineOptionsClass.properties) do
		if p.id == "Resolution" then for j, item in ipairs(p.items()) do t[j] = item.text end end
	end
	return table.concat(t, " ")
end
local BARE, WINDOW = point(-2, -2), point(-1, -1)

-- the exe without the patch: nothing is offered and nothing is touched
start(false, options())
same("no patch: the list", names(), "[[28551][Windowed][Options dialog resolution setting]] 1920x1080 3840x2160")
same("no patch: start", log(), "start 3840x2160 full")
same("no patch: into a window", choose(WINDOW), "ask")
same("no patch: the game's own way", log() .. " " .. now(), "1600x900 frame -1 -1 nil 1600x900")
same("no patch: the variable is left alone", NATIVE.set.ShowCollisionsRange, 100)

-- with it
for _, size in ipairs{ 1080, 675 } do	-- (the menus at 100% and at 160%, where the game sees another size than the real one)
	local at = "UI " .. size .. ": "
	start(true, options{ UISize = size })
	same(at .. "the list", names(), "[[28551][Windowed][Options dialog resolution setting]] Borderless 1920x1080 3840x2160")
	same(at .. "start in full screen", log(), "start 3840x2160 full")
	same(at .. "OK without a change", choose(), true)
	same(at .. "no mode change", log(), "")
	same(at .. "full screen to borderless", choose(BARE), "ask")
	same(at .. "one change", log(), "3840x2160 bare")
	same(at .. "saved", now(), "-1 -1 true 1600x900")
	same(at .. "OK again", choose(), true)
	same(at .. "no mode change", log(), "")
	desktopTerminalTarget:OnSystemSizeRequest(point(3840, 2160))
	same(at .. "a size message from Windows is left alone", log(), "")
	gameTerminalTarget:OnSystemSize()
	same(at .. "the window's size is still remembered", now(), "-1 -1 true 1600x900")
	same(at .. "borderless to a window", choose(WINDOW), "ask")
	same(at .. "its own size, with a frame", log(), "1600x900 frame")
	same(at .. "saved", now(), "-1 -1 nil 1600x900")
	same(at .. "OK without a change", choose(), true)
	same(at .. "no mode change", log(), "")
	desktopTerminalTarget:OnSystemSizeRequest(point(1500, 800))
	same(at .. "dragging the border still works", log() .. " " .. now(), "1500x800 frame -1 -1 nil 1500x800")
	same(at .. "a window to borderless", choose(BARE), "ask")
	same(at .. "one change", log() .. " " .. now(), "3840x2160 bare -1 -1 true 1500x800")
	same(at .. "borderless to full screen", choose(point(3840, 2160)), "ask")
	same(at .. "full screen, frame back", log() .. " " .. now() .. " " .. NATIVE.set.ShowCollisionsRange, "3840x2160 full 3840 2160 nil 1500x800 " .. FRAME)
	-- tried and taken back in the game's "keep this resolution?" box
	choose(BARE, false)
	same(at .. "taken back", log() .. " " .. now() .. " " .. NATIVE.set.ShowCollisionsRange, "3840x2160 bare, 3840x2160 full 3840 2160 nil 1500x800 " .. FRAME)
	choose(BARE) log()
	choose(WINDOW, false)
	same(at .. "taken back the other way", log() .. " " .. now() .. " " .. NATIVE.set.ShowCollisionsRange, "1500x800 frame, 3840x2160 bare -1 -1 true 1500x800 " .. NONE)
end
-- the next start
start(true, options{ Width = -1, Height = -1, Borderless = true })
same("start: borderless at the desktop's size", log(), "start 3840x2160 bare top left")
same("start: OK without a change", tostring(choose()) .. log(), "true")
same("start: to a window", tostring(choose(WINDOW)) .. " " .. log(), "ask 1600x900 frame")
start(true, options{ Width = -1, Height = -1, Borderless = true }, { 2560, 1440 })
same("start: the desktop has another size now", log(), "start 2560x1440 bare top left")
start(true, options{ Width = -1, Height = -1 })
same("start: a window has its frame", log(), "start 1600x900 frame")
-- a remembered window as large as the desktop would have its title bar off the screen
start(true, options{ Width = -1, Height = -1, Borderless = true, WindowedWidth = 3840, WindowedHeight = 2160 })
log()
choose(WINDOW)
same("a window that would not fit", log() .. " " .. now(), "2880x1620 frame -1 -1 nil 2880x1620")
-- the exe's original came back
start(false, options{ Width = -1, Height = -1, Borderless = true })
same("patch gone: real full screen", log() .. " " .. now() .. " " .. NATIVE.stored, "start 3840x2160 full 3840 2160 nil 1600x900 1")
-- no desktop size known
start(true, options(), { 0, 0 })
same("desktop unknown: not offered", names(), "[[28551][Windowed][Options dialog resolution setting]] 1920x1080 3840x2160")
start(true, options{ Width = -1, Height = -1, Borderless = true }, { 0, 0 })
same("desktop unknown: a window", log(), "start 1600x900 frame")
report("borderless")
