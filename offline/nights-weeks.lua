-- Nights (mod/t4rules.lua, "nightfall"), the long run: with every share a couple of weeks go by in the game's own
-- DayNightCycle.lua. offline/nights.lua has the plan of a day and the single cases. The pretend world moves on by two and a
-- quarter seconds at a time, a tenth of an hour of the game's day.
dofile("offline/lib.lua")
io = { exists = function() return false end, createpath = function() end, listfiles = function() return {} end }
terminal = { AddTarget = function() end }
editor, objlist = { Active = 0 }, { new = function(self, t) return t or {} end }
hr = { MipmapLodBias = 0, RTSCamera = { MaxZoom = 7500 }, RainIntensity = 0, RainOffset = 0 }
DeveloperStorage = {}
g_bSpawnInitCitizens, construction, building_construction = false, {}, {}
function SaveDeveloperStorage() end
YearLength, MonthLength = 540000, 45000
mapdata, cameraRTS = { LightmodelSet = "desi" }, { GetYaw = function() return 0 end, GetZoom = function() return 1000 end }
function GlobalObj() end
function IsFlagSet() return false end
function SetPostProcPredicate() end
function GetObjects() return { ForEach = function() end, Destroy = function() end, Shuffle = function() end } end
function DoneObject() end
function LoadCameraSettings() end
local game_ms = 100000
function GameTime() return game_ms end
function RealTime() return game_ms end
function IsPaused() return false end
function AsyncRand(n) return 7 % n end
DataInstances = { Lightmodel = {}, ReverbParams = {} }
for _, k in ipairs{ "Morning", "Day", "Clouds", "Rainy", "Sunset", "Night", "Hurricane", "Morning(desi)", "Sunset(desi)", "Day(desi)" } do DataInstances.Lightmodel[k] = { name = k, fog_start = 45, fog_density = 0 } end
local skies = {}	-- every sky shown: { time, name, how long the change takes }
LightmodelManager = { FadeOut_Editor = function() end, FadeIn_Editor = function() end, SetBaseLightmodel = function(_, lm, time) skies[#skies + 1] = { game_ms, lm.name, time } end }
dofile(GAME .. "Classes/DayNightCycle.lua")
local Class = classdefs.DayNightCycleClass
Class.UpdateHash, Class.Mists, Class.SetReverb = function() end, function() end, function() end
Class.RainFadeIn, Class.RainFadeOut = function() end, function() end
Class.Enable = function(self, on) self.enabled = on end
local day = 0
Class.Random = function(self, n) day = day + 1 return day % n end
g_Classes.DayNightCycleClass = Class
local watcher = false
function CreateGameTimeThread() return "game" end
function CreateRealTimeThread(f) watcher = true return "ours" end
function IsValidThread(t) return t == "ours" and watcher end
g_T4GFX = { lightning_flash = 30, lightning_every = 40, start_glow = function() end }
function GetInGameInterface() return true end
GameType = "Sandbox"
InGameMainMenu = {}
dofile("mod/t4rules.lua")
Msg("ClassesGenerate", classdefs)
PrintedLines(function() Msg("Autorun") end)
local G, HOUR = g_T4RULES, 22500
local function new_city()
	g_T4RulesData = false
	DayNightCycle = setmetatable({}, { __index = Class })
	DayNightCycle.rain = { particles = {}, control = 0, started = false, stop_time = 0 }
	DayNightCycle.forced, DayNightCycle.enabled, DayNightCycle.day, DayNightCycle.tod = {}, true, 2, 1	-- morning 6, day 14, sunset 4
	DayNightCycle:SetLightmodel("Morning(desi)", 0)
	skies = {}
end
function Sleep(ms)
	for i = 1, ms / 2250 do
		game_ms = game_ms + 2250
		if watcher then if T4RulesGet("nightfall") == 0 then watcher = false else G.night_step() end end
	end
end
local function hours(n) for i = 1, n do DayNightCycle:Tick() end end	-- n skies of the day
local function shown() local t, from = {}, skies[1] and skies[1][1] or 0 for i, s in ipairs(skies) do t[i] = s[2] .. "@" .. (s[1] - from) * 2 / HOUR end return table.concat(t, " ") end
local function choose(id, v) same("chosen " .. id .. " " .. tostring(v), T4RulesSet(id, v), true) end

new_city()
local list = #DayNightCycle.Days
-- whole weeks: the share comes out right, no two changes of the sky at once, and the game's days keep their hours
for _, share in ipairs{ 10, 20, 30, 50, 70, 80, 90 } do
	new_city()
	day = 0
	choose("nightfall", share)
	same(share .. "%: the watcher runs", watcher, true)
	hours(4)	-- (to the start of a day; what the choice itself did is over)
	skies = { { game_ms, DayNightCycle.current, 0 } }
	local from = game_ms
	hours(38)
	local dark, close, kinds, before = 0, 0, {}, false
	for i, s in ipairs(skies) do
		local to = skies[i + 1] and skies[i + 1][1] or game_ms
		if s[2] == "Night" then dark = dark + to - s[1] end
		if i > 2 and s[1] - skies[i - 1][1] < HOUR - 2250 then close = close + 1 end
		if i > 1 and s[3] ~= HOUR then same(share .. "%: comes softly", s[3], HOUR) end
		if s[2] == before then same(share .. "%: no sky twice", s[2], "another") end
		before = s[2]
		kinds[string.gsub(s[2], "%(.+%)", "")] = true
	end
	local is = dark * 100 / (game_ms - from)
	same(share .. "%: that is how much of the time is night (" .. is .. ")", abs(is - share) <= 3, true)
	same(share .. "%: every change of light is over before the next", close, 0)
	same(share .. "%: a sunset, and a morning if there is time for one", kinds.Sunset and (kinds.Morning or share >= 90), true)
	same(share .. "%: the game's list of days is as it was", #DayNightCycle.Days, list)
	choose("nightfall", 0)
end
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/nights-weeks")
