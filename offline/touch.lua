-- Touchscreen mode (mod/t4touch.lua): what a finger does to the map, to the buttons and to a building that is being placed.
-- The camera here looks straight down on flat ground, 10 cm to a pixel, so that everything can be worked out by hand.
dofile("offline/walklib.lua")
local S, C = 10, point(960, 540)	-- cm per pixel, the middle of the screen (the interface is 1920 x 1080)
UIL = { GetScreenSize = function() return { size = function() return point(1920, 1080) end } end, DrawSolidRect = function() end, DrawSolidTriangle = function() end }
RGB = RGB or function() return 0 end RGBA = function() return 0 end
terrain.GetMapWidth, terrain.GetMapHeight = function() return 100000 end, function() return 100000 end
terrain.GetHeight = function() return 1000 end
eye, look = point(50000, 47000, 9000), point(50000, 50000, 1000)
-- the camera looks along the ground from `eye` to `look`: up on the screen is that way
local function axes() local fx, fy = look.X - eye.X, look.Y - eye.Y local n = point(fx, fy):Len() return fx * 1000 / n, fy * 1000 / n end
function GetTerrainCursorXY(p)
	local fx, fy = axes()
	local mx, my = (p.X - C.X) * S, (C.Y - p.Y) * S
	if p.Y < 60 then my = 900000 end	-- (the horizon)
	return point(look.X + (mx * fy + my * fx) / 1000, look.Y + (-mx * fx + my * fy) / 1000, 1000)
end
function GameToScreen(p)
	local fx, fy = axes()
	local dx, dy = p.X - look.X, p.Y - look.Y
	return point(C.X + (dx * fy - dy * fx) / 1000 / S, C.Y - (dx * fx + dy * fy) / 1000 / S)
end
local zoom, camera_locked, follow, stopped = 2000, false, false, 0
cameraRTS.GetZoom = function() return zoom end cameraRTS.SetZoom = function(z) zoom = z end cameraRTS.GetZoomLimits = function() return 500, 7500 end
camera.IsLocked = function() return camera_locked end
function IsFollowing() return follow end
function StopFollowing() follow, stopped = false, stopped + 1 end
editor = { Active = 0 }
function AreScreensXboxStyle() return false end
-- windows
function Window:destroy() self.destroying = true for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i) end end end
function Window:SendToBack() end function Window:Invalidate() end
T4TouchButtons = false
DefineClass = setmetatable({}, { __newindex = function(t, k, def) rawset(t, k, def) local c = setmetatable(def, Window) c.__index = c rawset(_G, k, c) end })
desk = { children = {}, mouse_capture = false, modal_window = false }
local ui = Window:new(desk) ui.dlgMiniMap = Window:new(ui) ui.dlgMiniMap:SetPos(point(0, 692)) ui.dlgMiniMap:SetSize(point(278, 388)) ui.hidden = false
local dialog = false	-- some window of the game that lies under the finger
function desk:GetMouseTarget(p)
	if dialog and p.X >= dialog.X and p.X < dialog.X + 200 and p.Y >= dialog.Y and p.Y < dialog.Y + 200 then return dialog end
	local w = g_T4TOUCH.window
	if w and p.X >= w.at.X and p.X < w.at.X + w.wide.X and p.Y >= w.at.Y and p.Y < w.at.Y + w.wide.Y then return w end
	return ui
end
terminal.desktop, terminal.named_targets = desk, {}
terminal.AddTarget = function(f, p, name) target = f terminal.named_targets[name] = f end
terminal.RemoveTarget = function(name) target = nil terminal.named_targets[name] = nil end
local finger = false
terminal.IsLRMMouseButtonPressed = function() return finger, false, false end
function GetInGameInterface() return ui end
local log = {}
local function said() local s = table.concat(log, " ") log = {} return s end
terminal.MouseEvent = function() error("the wrapper would scale the point a second time") end
g_UI4K = { mouse_inner = function(name, p) if target(name, p) == "break" then return "break" end log[#log + 1] = name .. "@" .. p.X .. "," .. p.Y if name == "LButtonDown" and construction.active then construction:PlaceAction() elseif name == "LButtonDown" and road_construction.active then road_construction:PlaceAction() end end }
-- the game's tools
local open = {}
for _, n in ipairs{ "BuildMenu", "EdictsDlg", "Almanac", "InfoPanel" } do rawset(_G, "Is" .. n .. "Opened", function() return open[n] or false end) end
function GetDialog(n) return open[n] or false end
function CloseInGameUITools() open = {} log[#log + 1] = "closed" return true end
function OpenBuildMenu(p) open.BuildMenu = true log[#log + 1] = "menu@" .. p.X .. "," .. p.Y end
DemolishTool, SecretPoliceTool = { enabled = false }, { enabled = false }
building_construction = { UpdatePos = function(self, force, p) p = p or GetTerrainCursorXY(terminal.GetMousePos()) self.asked = (self.asked or 0) + 1 self.last_update_pos = p self.pos = point((p.X + 50) / 100 * 100, (p.Y + 50) / 100 * 100) end,
	StepRotate = function(self, n) self.turned = (self.turned or 0) + n return true end, PlaceAction = function(self) log[#log + 1] = "built@" .. self.pos.X .. "," .. self.pos.Y self.active = false end }
building_construction.__index = building_construction
construction = setmetatable({ active = false, radius = 800, pos = point(-1, -1) }, building_construction)
road_construction = { active = false, cursor_objects = {}, UpdatePos = function(self, force, p) self.snap_pos = p or GetTerrainCursorXY(terminal.GetMousePos()) end,
	PlaceAction = function(self) log[#log + 1] = "road@" .. self.snap_pos.X .. "," .. self.snap_pos.Y self.cursor_objects = { 1 } end }
constructionTerminalTarget = { OnRButtonDown = function() construction.active, road_construction.active = false, false log[#log + 1] = "cancel" return "break" end }
-- frames
function Sleep() end
WaitNextFrame = function() end
CreateRealTimeThread = function(f) threads[#threads + 1] = f return f end
IsValidThread = function(t) return t ~= false end
dofile("mod/t4touch.lua")
Msg("Autorun")
local G = g_T4TOUCH
function pump(n) for i = 1, n or 1 do clock = clock + 16
	if construction.active then construction:UpdatePos() elseif road_construction.active then road_construction:UpdatePos() end
	if G.on then G.step() end
	run_threads() end end
local function event(name, p) return target and target(name, p) or "continue" end
local function down(x, y) finger = true pointer = point(x, y) local r = event("LButtonDown", pointer) pump(2) return r end
local function move(x, y, n) local fx, fy = pointer.X, pointer.Y n = n or 10 for i = 1, n do pointer = point(fx + (x - fx) * i / n, fy + (y - fy) * i / n) event("MousePos", pointer) pump() end end
local function up() finger = false local r = event("LButtonUp", pointer) pump(6) return r end
local function tap(x, y) down(x, y) return up() end
local function button(i) return 278 + 8 + (i - 1) * 80 + 36, 1080 - 80 + 36 end
local function hold(i, ms) local x, y = button(i) down(x, y) pump(ms / 16 - 2) return up() end

-- off: nothing of it is there
same("off: no listener", target, nil) same("off: no buttons", G.window, false)
construction.active = true pointer = point(1060, 540) construction:UpdatePos()
same("off: the preview follows the pointer", construction.pos.X, 51000) construction.active = false

G.switch(true) threads = {} pump(10)
same("on: a listener", target, G.events) same("on: the edge of the screen is quiet", hr.CameraRTSDisableMouseScroll, 1)
same("on: buttons beside the small map", G.window.at.X .. "," .. G.window.at.Y .. " " .. G.window.wide.X .. "x" .. G.window.wide.Y, "286,1000 392x72")
G.window.box = box(286, 1000, 678, 1072) G.window:Draw()
G.switch(true) same("on twice: still one", #threads, 0)

-- a tap goes to the game as a click, once, at the place it was
same("tap: held back", down(700, 300), "break") same("tap: nothing yet", said(), "")
same("tap: lifted", up(), "break") same("tap: a click", said(), "LButtonDown@700,300 LButtonUp@700,300")
down(700, 300) move(706, 295, 2) up() same("a shaky tap is a tap", said(), "LButtonDown@700,300 LButtonUp@700,300")
event("LButtonDoubleClick", point(700, 300)) pump(2) up() same("a second quick tap counts as well", said(), "LButtonDown@700,300 LButtonUp@700,300")
-- on a window it goes straight through
dialog = Window:new(ui) dialog.X, dialog.Y = 1000, 100
same("a window of the game: not ours", down(1050, 150) .. " " .. up(), "continue continue") same("nothing sent twice", said(), "") dialog:destroy() dialog = false

-- a drag moves the map: the ground stays under the finger
local held_ground = GetTerrainCursorXY(point(900, 500))
down(900, 500) move(1100, 700, 20) pump(12)
local now = GetTerrainCursorXY(point(1100, 700))
near("drag: the ground is under the finger, x", now.X, held_ground.X, 15) near("drag: and y", now.Y, held_ground.Y, 15)
same("drag: the finger goes right, the camera left", look.X < 48100 and look.X > 47900, true)
same("drag: the eye comes along", eye.X - look.X .. " " .. eye.Y - look.Y .. " " .. eye.Z, "0 -3000 9000")
up() same("drag: no click", said(), "")
local rest = look.X pump(20) same("drag: over", look.X, rest)
-- near the horizon: by the scale of the middle of the screen
look, eye = point(50000, 50000, 1000), point(50000, 47000, 9000)
down(900, 30) move(1000, 30, 10) up() near("horizon: 100 pixels are 10 meters, less the first one that told a drag from a tap", look.X, 49100, 60) same("horizon: not a leap", abs(look.Y - 50000) < 100, true)
-- locked by a film: not moved
camera_locked, rest = true, look.X down(900, 500) move(1100, 500) up() same("a held camera is not moved", look.X, rest) camera_locked = false
-- somebody is being followed: that ends
follow = true down(900, 500) move(1000, 500) up() same("drag: following ends", stopped, 1) said()
-- the finger leaves the window: no word of it
down(900, 500) move(1000, 500) finger = false pump(30) same("a lost finger is let go", G.press, false)
down(900, 500) event("SystemInactivate") same("another program in front: let go", G.press, false) finger = false

-- zoom
zoom = 2000 hold(1, 600) same("zoom in: about half after 0.6 s, " .. zoom, zoom > 950 and zoom < 1100, true)
zoom = 2000 hold(2, 600) same("zoom out: about double, " .. zoom, zoom > 3500 and zoom < 4200, true)
zoom = 2000 local x, y = button(1) down(x, y) up() pump(30) same("zoom: a short tap still does something, " .. zoom, zoom > 1450 and zoom < 1650, true)
rest = zoom pump(20) same("zoom: and stops", zoom, rest)
zoom = 7400 hold(2, 1000) same("zoom: not past the limit", zoom, 7500) same("zoom: no click for the city", said(), "")
zoom = 2000 down(x, y) finger = false pump(80) rest = zoom pump(20) same("zoom: a lost finger stops it", zoom, rest) same("zoom: let go", G.held, false)
-- turning: the picture goes clockwise with the right one. Something north of the middle must move to the right on the screen
look, eye = point(50000, 50000, 1000), point(50000, 47000, 9000)
local north = point(50000, 52000)
hold(4, 500)
local s = GameToScreen(north)
same("turn right: what was above goes to the right, " .. s.X .. "," .. s.Y, s.X > C.X + 80 and s.Y < C.Y, true)
same("turn: the middle stays", look.X .. " " .. look.Y .. " " .. eye.Z, "50000 50000 9000") near("turn: the distance stays", point(eye.X - look.X, eye.Y - look.Y):Len(), 3000, 10)
hold(3, 500) s = GameToScreen(north) same("turn left: back again, " .. s.X, abs(s.X - C.X) < 25, true)
hold(4, 250) s = GameToScreen(north) same("a tap turns by about 22 degrees, " .. s.X, s.X - C.X > 60 and s.X - C.X < 95, true)
-- mirrored maps (the game's y axis may go the other way): the same buttons, the same directions
look, eye = point(50000, 50000, 1000), point(50000, 47000, 9000)
local straight, back_again = GetTerrainCursorXY, GameToScreen
GetTerrainCursorXY = function(p) return straight(point(2 * C.X - p.X, p.Y)) end GameToScreen = function(p) local q = back_again(p) return point(2 * C.X - q.X, q.Y) end
hold(4, 500) s = GameToScreen(north) same("mirrored: turn right is right, " .. s.X, s.X > C.X + 80, true)
GetTerrainCursorXY, GameToScreen = straight, back_again
look, eye = point(50000, 50000, 1000), point(50000, 47000, 9000)

-- the last button
hold(5, 100) same("nothing open: the build menu", said(), "menu@960,540")
pump(10) same("it shows Back now", G.shows_back, true)
hold(5, 100) same("open: closes it, and does not open it again", said() .. tostring(open.BuildMenu), "closednil")
follow = true hold(5, 100) same("following: ends", tostring(follow) .. stopped .. said(), "false2") pump(10) same("the house again", G.shows_back, false)

-- a building in two steps
construction.active = true pointer = point(400, 900) pump(3)
same("building: starts in the middle, not under the finger", construction.pos.X .. " " .. construction.pos.Y, "50000 50000")
local asked = construction.asked pump(20) same("building: not worked out again each frame", construction.asked, asked)
tap(700, 540) same("a tap elsewhere: the preview goes there", construction.pos.X .. " " .. said(), "47400 ")
down(720, 540) move(920, 540, 10) up() same("dragged by its edge", construction.pos.X .. " " .. construction.pos.Y .. said(), "49400 50000")
rest = look.X same("the map stayed", rest, 50000)
down(1300, 200) move(1400, 200, 10) pump(5) up() same("a drag beside it moves the map", look.X < 49100 and construction.pos.X == 49400, true)
hold(4, 100) same("the button turns the building", construction.turned ~= nil and abs(construction.turned) == 1, true) same("not the map", eye.X, look.X)
local once = construction.turned hold(3, 100) same("and back", construction.turned, 0) hold(4, 900) same("held: goes on turning, " .. construction.turned, construction.turned / once, 4)
local at = GameToScreen(construction.pos) tap(at.X + 10, at.Y - 10)
same("a tap on it builds it, once", said(), "LButtonDown@" .. at.X + 10 .. "," .. at.Y - 10 .. " built@49400,50000 LButtonUp@" .. at.X + 10 .. "," .. at.Y - 10)
pump(10) same("the next one starts anew", G.spot, false)
construction.active = true pump(3) hold(5, 100) same("back: cancels", said(), "cancel") pump(10)
-- a road: the first point with one tap, the end with two
road_construction.active = true pump(3)
tap(700, 540) same("road: begins where the tap was", tostring(string.find(said(), "road@" .. GetTerrainCursorXY(point(700, 540)).X, 1, true) ~= nil) .. #road_construction.cursor_objects, "true1")
tap(900, 540) same("road: the end, first a look", said(), "") tap(900, 540) same("road: then built", string.find(said(), "road@", 1, true) ~= nil, true)
G.spot = point(99990, 50000) pump() same("road: ends 20 m before the edge of the map", road_construction.snap_pos.X, 98000)
road_construction.active = false pump(10)

-- a long touch is a right click: the city's goes to the game, on a button it is a press
same("long touch on the city: the game's", event("RButtonDown", point(700, 300)), "continue")
zoom = 2000 same("long touch on a button: ours", event("RButtonDown", point(button(1))), "break") pump(20) event("RButtonUp", point(button(1))) pump(20) same("zooms", zoom < 1600, true)

-- not while something else has the screen
ui.hidden = true pump(10) same("interface hidden: no buttons", G.window, false) same("and no holding back", down(700, 300), "continue") finger = false ui.hidden = false
g_T4WALK = { state = {} } pump(10) same("first person: no buttons", G.window, false) g_T4WALK = nil pump(10) same("they come back", G.window ~= false, true)
-- a save: the buttons are not in it
Msg("Presave") same("save: gone at once", G.window == false and #ui.children == 1, true) pump(20) same("save: and stay away", G.window, false)
Msg("Postsave", true) pump(10) same("after it: back", G.window ~= false, true)
-- off again
G.switch(false) same("off: everything back", tostring(target) .. tostring(G.window) .. hr.CameraRTSDisableMouseScroll .. #ui.children, "nilfalse01")
construction.active = true pointer = point(1060, 540) construction:UpdatePos() same("off: the preview follows the pointer again", construction.pos.X, (look.X + 1000 + 50) / 100 * 100)
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/touch")
