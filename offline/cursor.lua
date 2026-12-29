-- The cursor (mod/t4cursor.lua): that the engine always has the picture in the right size, whatever happened in between.
dofile("offline/lib.lua")
local given, waited, over = {}, {}, {}
SetAppMouseCursor = function(p) given[#given + 1] = p end
SetWaitMouseCursorFile = function(p) waited[#waited + 1] = p end
SetUIMouseCursor = function(p) over[#over + 1] = tostring(p) end
SetAppMouseCursor("") given = {}
UIL = { GetScreenSize = function() return { maxy = function() return 2160 end } end, MeasureImage = function() return "own" end }
DeveloperStorage = { EngineOptions = {} }
g_UI4K = { num = 1, den = 1, real_h = 2160, setters = {} }
local threads = {}
CreateRealTimeThread = function(f) threads[#threads + 1] = f end
dofile("mod/t4cursor.lua")
local C = g_T4CURSOR
-- the pictures are "made": every size the interface can have at 3840 x 2160 (UI Size 100, 120, 140, 150 and 160%)
local SCALES = { { 2, 1, 32 }, { 12, 5, 38 }, { 45, 16, 45 }, { 3, 1, 48 }, { 16, 5, 51 } }
for _, k in ipairs{ 16, 32, 38, 45, 48, 51 } do for _, n in ipairs{ "cursor", "wait", "demolish" } do C.made["ui/" .. n .. ".tga|" .. k .. "s"] = n .. k end end
local function last(t) return t[#t] end
SetAppMouseCursor("UI/cursor.tga") SetWaitMouseCursorFile("UI/wait.tga")
same("before the scale is known", last(given), "cursor16")
for _, s in ipairs(SCALES) do
	g_UI4K.num, g_UI4K.den = s[1], s[2]
	SetUIMouseCursor(nil)	-- (the next move of the mouse)
	same("scale " .. s[1] .. "/" .. s[2], last(given) .. " " .. last(waited), "cursor" .. s[3] .. " wait" .. s[3])
	local n = #given SetUIMouseCursor(nil) same("and only once", #given, n)
	SetAppMouseCursor("UI/demolish.tga") same("another cursor", last(given), "demolish" .. s[3])
	SetAppMouseCursor("UI/cursor.tga")
end
-- through the listener of ui4k.lua
g_UI4K.num, g_UI4K.den = 2, 1 for _, f in ipairs(g_UI4K.setters) do f(2, 1) end
same("told by ui4k.lua", last(given), "cursor32")
-- the game sets its cursor while the scale is another one for a moment, as when a screen is set up anew
g_UI4K.num = 1 SetAppMouseCursor("UI/cursor.tga") g_UI4K.num = 2
same("handed over too small", last(given), "cursor16")
SetUIMouseCursor(nil) same("put right by the next move of the mouse", last(given), "cursor32")
-- back from another program
given, waited, threads = {}, {}, {}
Msg("SystemActivate") for _, f in ipairs(threads) do f() end
same("back in the game: handed over again, three times, the game's own picture first", #given .. " " .. #waited .. " " .. given[1] .. " " .. last(given), "6 6 UI/cursor.tga cursor32")
given, threads = {}, {}
Msg("SystemActivate") Msg("SystemActivate") threads[1]() same("twice in a row: the first one stops", #given, 0) threads[2]() same("the second one works", #given, 6)
-- no cursor in use: nothing is given
SetAppMouseCursor("") given, threads = {}, {}
Msg("SystemActivate") threads[1]() same("none in use", #given, 0)
-- the two options: a preset picked on the screen changes nothing yet, OK does, and Cancel brings back what was stored
EngineOptionsClass = { properties = {}, Load = function() end, Save = function() end }
EngineOptionsClass.SetPreset = function(self) local a = {} self:Save(a, {}) self:Load(a, {}) end
DeveloperStorage.EngineOptions = { CursorSize = 100, CursorShadow = "On" }
C.size, C.shadow = 100, true	-- (as after the start of the game)
io = { createpath = function() end, open = function() end, exists = function() return false end }	-- (no picture can be made here: the game's own stay)
Msg("ClassesGenerate")
do
	local screen = setmetatable({}, { __index = EngineOptionsClass })
	screen:Load(DeveloperStorage.EngineOptions)
	screen.CursorSize = 200
	screen:SetPreset("High")
	same("a preset: the size on the screen stays", screen.CursorSize, 200)
	same("a preset: the cursor in use does too", C.size, 100)
	local kept = {} screen:Save(kept, {})
	same("OK: stored and in use", kept.CursorSize .. " " .. C.size, "200 200")
	screen:Load(DeveloperStorage.EngineOptions)
	same("taken back", screen.CursorSize .. " " .. C.size, "100 100")
end
report("offline/cursor")
