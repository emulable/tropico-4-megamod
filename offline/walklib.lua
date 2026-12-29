-- Stand-ins for the engine, for the tests of mod/t4walk.lua (walk.lua and walksoft.lua): the ground, a camera, windows, people
-- and cars, time by hand. Everything here is global, so that both tests can have it.
dofile("offline/lib.lua")
-- points with three coordinates, whole-number turns
P = getmetatable(point(0, 0))
function root(n) local x = Min(n, 46340) while x * x > n do x = (x + n / x) / 2 end return x end
P.__add = function(a, b) return point(a.X + b.X, a.Y + b.Y, a.Z and b.Z and a.Z + b.Z or a.Z) end
P.__sub = function(a, b) return point(a.X - b.X, a.Y - b.Y, a.Z and b.Z and a.Z - b.Z or nil) end
P.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
TURN = 21600
-- a sine for a Lua without one: Bhaskara's formula, right to about 0.2 percent
function sin(a)
	a = a % TURN
	if a < 0 then a = a + TURN end
	local sign = 1
	if a >= TURN / 2 then a, sign = a - TURN / 2, -1 end
	local d = a / 15	-- quarters of a degree: 0 to 720
	local q = d * (720 - d)	-- 0 to 129600
	return sign * (16 * q * 64 / ((5 * 720 * 720 - 4 * q) / 64))
end
function cos(a) return sin(a + TURN / 4) end
function P:Len()
	local x, y = abs(self.X), abs(self.Y)
	local by = Max(x, y) > 30000 and 64 or 1
	x, y = x / by, y / by
	if x + y == 0 then return 0 end
	if x == 0 or y == 0 then return (x + y) * by end
	return root(x * x + y * y) * by
end
function part(v, s) if v < 0 then return -part(-v, s) end return v / 4096 * s + v % 4096 * s / 4096 end
function Rotate(p, a) local s, c = sin(a), cos(a) return point(part(p.X, c) - part(p.Y, s), part(p.X, s) + part(p.Y, c)) end
function SetLen(p, n) local l = p:Len() if l == 0 then return p end return point(p.X * 1000 / l * n / 1000, p.Y * 1000 / l * n / 1000) end
function CalcOrientation(a, b)	-- (searched for, not calculated)
	local x, y = b.X - a.X, b.Y - a.Y
	while abs(x) > 4000 or abs(y) > 4000 do x, y = x / 2, y / 2 end
	if x == 0 and y == 0 then return 0 end
	local from = (y > 0 or (y == 0 and x > 0)) and 0 or TURN / 2
	if from > 0 then x, y = -x, -y end
	local low, high = 0, TURN / 2	-- the direction is in the upper half: the side the point lies on says which way to go
	while high - low > 1 do
		local t = (low + high) / 2
		if y * cos(t) - x * sin(t) >= 0 then low = t else high = t end
	end
	return from + low
end
function IsPoint(p) return getmetatable(p) == P end
NOWHERE = point(-1, -1)
function InvalidPos() return NOWHERE end
function box(a, b, c, d) return { minx = function() return a end, miny = function() return b end, maxx = function() return c end, maxy = function() return d end } end

-- time: threads run when the clock is moved on
clock, paused, rows = 100000, false, {}
function RealTime() return clock end
function GameTime() return clock end
function IsPaused() return paused end
threads, waiting = {}, {}
CreateRealTimeThread = function(f) threads[#threads + 1] = f return f end
IsValidThread = function() return false end
-- the frame loop of the file is replaced by calls from here (the interpreter has no coroutines)
function run_threads(which) local t = threads threads = {} for i, f in ipairs(t) do if not which or which == i then f() end end end
WaitNextFrame = function() error("one frame is enough") end

-- the city: 1 km of flat ground at 10 m, a wall at x = 52000 to 53000, a ramp to the north
function ground(p) return p.Y > 60000 and 1000 + (p.Y - 60000) / 5 or 1000 end
terrain = {
	GetHeight = ground, IsPointInBounds = function(p) return p.X >= 0 and p.Y >= 0 and p.X < 100000 and p.Y < 100000 end,
	IsPassable = function(p) return not (p.X >= 52000 and p.X < 53000 and p.Y < 58000) end,
	IsPointUnderWater = function() return false end, GetWaterHeight = function() return 0 end,
}
-- the buildings: what stands at x = 52000 to 53000 is an apartment house
EntitySurfaces = { ScafHeight = 1 }
SURFACES = { flats = { point(500, -10000, 900), point(-500, 8000, 900), point(-500, -10000, 900) } }
function GetSurfacesAsBoxes(entity) return SURFACES[entity] end
g_Classes = rawget(_G, "g_Classes") or {}
g_Classes.Apartment, g_Classes.AquaPark, g_Classes.Shack = { category = "Housing" }, { category = "Luxury Attractions" }, { category = "Housing" }
g_Classes.Field, g_Classes.Plantation, g_Classes.Museum = { category = false }, { category = "Farms & Mines" }, { category = "Tourist Attractions" }
function house(class, entity, x, y, radius, turned)
	return { class = class, at = point(x, y), GetPos = function(self) return self.at end, GetRadius = function() return radius end, GetEntity = function() return entity end, GetState = function() return "idle" end,
		GetRelativePoint = function(self, p) if turned then return point(x - p.Y, y + p.X) end return point(x + p.X, y + p.Y) end }
end
ClassBuildingsLists = { Apartment = { house("Apartment", "flats", 52500, 50000, 10000) } }
GetPassablePointNearby = function(p) return point(53100, p.Y) end
GetWalkableZ = function(p) if p.X > 40000 and p.X < 41000 then return 1080 end if p.X > 30000 and p.X < 31000 then return 5000 end return ground(p) end
-- cameras
using, eye, look = "rts", point(50000, 40000, 9000), point(50000, 50000, 1000)
seen = nil
cameraRTS = { IsActive = function() return using == "rts" end, Activate = function() using = "rts" end, GetPosLookAt = function() return eye, look end, SetCamera = function(a, b) eye, look = a, b end }
cameraMax = { IsActive = function() return using == "max" end, Activate = function() using = "max" end, SetCamera = function(a, b) seen = { eye = a, look = b } end, GetPosLookAt = function() return seen.eye, seen.look end }
-- (in thousandths of a centimeter)
cameraMax.SetCameraPrecise = function(a, b) seen = { fine = a, eye = point(a.X / 1000, a.Y / 1000, a.Z / 1000), look = point(b.X / 1000, b.Y / 1000, b.Z / 1000), way = point((b.X - a.X) / 1000, (b.Y - a.Y) / 1000, (b.Z - a.Z) / 1000) } end
camera = { GetViewCount = function() return 1 end }
hr = { NearZ = "1.5" }
mirror = 1
function GameToScreen(p) return point(p.X / 100 * mirror, 0) end
locked = {}
function LockCamera(who) locked[who] = true end
function UnlockCamera(who) locked[who] = nil end
-- windows
pointer, pointer_shown, held = point(1920, 1080), true, {}
target = nil
desk = { children = {}, inactive = false, destroying = false }
modal = false
function desk:GetModalWindow() return modal or desk end
terminal = {
	desktop = desk, GetMousePos = function() return pointer end, SetMousePos = function(p) pointer = p end, IsKeyPressed = function(k) return held[k] end,
	AddTarget = function(f, priority, name) target = f end, RemoveTarget = function() target = nil end,
}
UIL = { GetScreenSize = function() return { size = function() return point(3840, 2160) end } end }
function engineHideMouseCursor() pointer_shown = false end
function engineShowMouseCursor() pointer_shown = true end
Window = { visible = true }
Window.__index = Window
function Window:new(parent)
	local w = setmetatable({ children = {}, at = point(0, 0), wide = point(0, 0), parent = parent, visible = true }, self)
	table.insert(parent.children, w)
	if w.Init then w:Init() end
	return w
end
function Window:SetPos(p) self.at = p self.box = box(p.X, p.Y, p.X + self.wide.X, p.Y + self.wide.Y) end
function Window:GetPos() return self.at end
function Window:SetSize(p) self.wide = p self.box = box(self.at.X, self.at.Y, self.at.X + p.X, self.at.Y + p.Y) end
function Window:GetSize() return self.wide end
function Window:SetVisible(on) self.visible = on end
function Window:IsVisible() return self.visible end
function Window:SetText(t) self.words = t end
function Window:SetEnabled(on) self.enabled = on end
function Window:SetHint(t) self.hint = t end
function Window:MeasureText(t, _, _, _, wide) local lines = #t / 40 + 1 for _ in string.gmatch(t, "\n") do lines = lines + 1 end return Min(#t * 8, wide), lines * 20 end
function Window:Center() self:SetPos(point((3840 - self.wide.X) / 2, (2160 - self.wide.Y) / 2)) end
function Window:SetModal() modal = self end
function Window:CreateTransition(t) self.fades = t end
function Window:CancelTransition() self.fades = false end
function Window:destroy() self.destroying = true if modal == self then modal = false end for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i) break end end end
for _, n in ipairs{ "HorizontalResize", "VerticalResize", "FrameCenterRectangle", "BackgroundImage", "FontStyle", "TextPrefix", "TextColor", "ShadowColor", "Focus" } do Window["Set" .. n] = function() end end
function class(name) local c = setmetatable({ kind = name }, Window) c.__index = c rawset(_G, name, c) end
class("TropicoFrameWindow") class("TropicoStaticText") class("SelectionStaticText") class("LinkStaticText")
utf8 = { upper = string.upper }
-- the interface of the game
ui = setmetatable({ children = {}, parent = desk, visible = true, shows = 0 }, Window)
function ui:Show(on) self.visible = on if on then self.shows = self.shows + 1 end end
function GetInGameInterface() return ui end
function ShowInGameInterface(on) ui:Show(on) end
notes, sign = Window.new(Window, ui), Window.new(Window, ui)
sign.visible = false
message = false
function AreKeybindingsEnabled() return not message end
mode = "Game"
UserActions = { GetMode = function() return mode end, SetMode = function(m) mode = m end, Actions = {}, AddActions = function(t) for k, v in pairs(t) do UserActions.Actions[k] = v end end }
g_NotificationsSuspendReasons = {}
function PopupNotificationsSuspend(r) g_NotificationsSuspendReasons[r] = true end
function PopupNotificationsResume(r) g_NotificationsSuspendReasons[r] = nil end
ActiveGameSpeedIdx = 4
function SetActiveSpeedIdx(i) ActiveGameSpeedIdx = i return true end
selected = nil
function Select(o) selected = o sel = { o } end
sel = {}
function IsFollowing() return false end
function XPlayerGetActive() return 1 end
function XPlayerPlayWithoutStorage() return false end
function IsDemo() return false end
function GetDateTranslated() return "Mar 1955" end
saves, save_ok = {}, true
function ExecuteSaveGame(file, name) saves[#saves + 1] = file .. "|" .. name return save_ok end
boxes = {}
function ShowMessage(title, text) boxes[#boxes + 1] = text end
question = nil
function TropicoQuestion(title, text, answer) question = { text, answer } end
GameType = "Sandbox"
InGameCutscene, InGameCutsceneReserved = false, false
const.vkEsc = 27
-- people and cars
dead = {}
function IsValid(o) return type(o) == "table" and not o.done end
function IsDead(o) return dead[o] or false end
Thing = {}
Thing.__index = Thing
function Thing:GetPos() return self.at end
function Thing:GetVisualPos() return self.at end
function Thing:GetVisualAngle() return self.angle end
function Thing:HasSpot() return self.head and true or false end
function Thing:GetSpotBeginIndex() return 1 end
function Thing:GetSpotPos() return point(self.at.X, self.at.Y, self.at.Z + self.head) end
function Thing:SetViewOpacity(_, n) self.opacity = n end
function Thing:GetAttaches() return self.parts end
function Thing:IsKindOf(c) return self.class == c end
function Thing:GetThought(i) return self.thinks and self.thinks[i] end
function Thing:GetInfoPanelTitle() return self.name, "idview_unit", self.work end
function thing(class, x, y, more) local t = more or {} t.class, t.at, t.angle, t.opacity = class, point(x, y, 1000), t.angle or 0, 100 return setmetatable(t, Thing) end
classdefs.InfoPanel = { SetTabSize = function(self) self.sized = (self.sized or 0) + 1 end }
classdefs.VolcanoDisaster = { SetCam = function() volcano_film = (volcano_film or 0) + 1 end }
classdefs.InGameInterface = { OnLButtonDown = function() return "own answer" end }
function GetTerrainCursorXY() return point(51000, 50500) end

dofile("mod/t4walk.lua")
for _, n in ipairs{ "T4WalkMind", "T4WalkMenu" } do local c = classdefs[n] setmetatable(c, TropicoFrameWindow) c.__index = c end
Msg("ClassesGenerate", classdefs) Msg("ClassesGenerate", classdefs) Msg("Autorun")
G = g_T4WALK
G.test_language = "English"

-- the helper numbers of this test, or nothing below means anything
same("sine", sin(0) .. " " .. sin(5400) .. " " .. sin(16200), "0 4096 -4096")
same("a quarter turn", Rotate(point(1000, 0), 5400).X .. " " .. Rotate(point(1000, 0), 5400).Y, "0 1000")
for a = 0, 21000, 1500 do local got = CalcOrientation(point(0, 0), Rotate(point(10000, 0), a)) same("direction " .. a, abs(got - a) < 30 or abs(got - a) > TURN - 30, true) end

-- frames by hand
function go(ms, step) local n = 0 while n < ms do clock = clock + (step or 20) n = n + (step or 20) if not G.state then return end G.frame() end end
function start(who, how) local ok = G.begin(who, how) threads = {} return ok end
function near(what, got, want, by) same(what .. " (" .. tostring(got) .. ")", abs(got - want) <= by, true) end
function restored(what, speed)
	same(what .. ": over", G.state, false)
	same(what .. ": camera, pointer, keys, near plane", using .. " " .. tostring(pointer_shown) .. " " .. mode .. " " .. tostring(target) .. " " .. hr.NearZ, "rts true Game nil 1.5")
	same(what .. ": nothing locked or held back", next(locked) or next(g_NotificationsSuspendReasons), nil)
	same(what .. ": the interface", tostring(ui.visible) .. " " .. tostring(notes.visible) .. " " .. tostring(sign.visible), "true true false")
	same(what .. ": its own functions are back", rawget(notes, "SetVisible"), nil)
	same(what .. ": no window of ours is left", #desk.children, 0)
	same(what .. ": speed", ActiveGameSpeedIdx, speed or 4)
	same(what .. ": errors", G.errors, 0)
	same(what .. ": the last error", G.last_error, nil)
end

