-- Nights (mod/t4rules.lua, "nightfall") against the game's own DayNightCycle.lua: the plan of every kind of day with every
-- share of night, then days that go by, with disasters, a held sky, and the rule switched off and on in between. There are no real threads here: the
-- game's day runs, and whenever it sleeps the pretend world moves on by a quarter of a second and our watcher looks.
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
local paused = false
function IsPaused() return paused end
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
-- (the engine's two ways to the sky: how many values reach them matters, see the end)
local sky_calls = {}
SkyboxPrefetchStart = function(...) sky_calls[#sky_calls + 1] = "load " .. select("#", ...) .. " " .. tostring((...)) end
SetSkybox = function(...) sky_calls[#sky_calls + 1] = "show " .. select("#", ...) .. " " .. tostring((...)) end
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
local on_the_way	-- called every quarter second, may stop the day with an error
function Sleep(ms)
	for i = 1, ms / 250 do
		game_ms = game_ms + 250
		if watcher then if T4RulesGet("nightfall") == 0 then watcher = false else G.night_step() end end
		if on_the_way then on_the_way() end
	end
end
local function hours(n) for i = 1, n do DayNightCycle:Tick() end end	-- n skies of the day
local function shown() local t, from = {}, skies[1] and skies[1][1] or 0 for i, s in ipairs(skies) do t[i] = s[2] .. "@" .. (s[1] - from) * 2 / HOUR end return table.concat(t, " ") end
local function choose(id, v) same("chosen " .. id .. " " .. tostring(v), T4RulesSet(id, v), true) end

-- the plan of a day: all four of the game's days, every share
local days = 0
for d, slices in ipairs(Class.Days) do
	local long = 0
	for _, s in ipairs(slices) do long = long + s.duration end
	for share = 0, 100, 10 do
		local plan, dark, at, name = G.day_plan(slices, share, HOUR), 0, 0, "day " .. d .. " at " .. share .. "%"
		local list = {}
		for i, part in ipairs(plan) do
			if part[2] ~= at then same(name .. ": no gap before part " .. i, part[2], at) end
			at = part[3]
			list[i] = part[1] .. " " .. (part[3] - part[2]) * 10 / HOUR
			if part[1] == "Night" then dark = dark + part[3] - part[2]
			elseif part[3] - part[2] < HOUR then same(name .. ": " .. part[1] .. " is long enough", part[3] - part[2], HOUR) end
			if plan[i + 1] and plan[i + 1][1] == part[1] then same(name .. ": no sky twice", part[1], "another") end
		end
		if arg_show then print(name, table.concat(list, ", ")) end
		same(name .. ": to the end of the day", at, long)
		same(name .. ": the night has its share", dark, long / 100 * share)
		if share == 0 then
			local own = {}
			for i, s in ipairs(slices) do own[i] = s.lightmodel .. " " .. s.duration * 10 / HOUR end
			same(name .. ": the game's own day", table.concat(list, ", "), table.concat(own, ", "))
		elseif share < 100 then
			same(name .. ": night at both ends", plan[1][1] .. plan[#plan][1], "NightNight")
			same(name .. ": sunset before the night, or rain clouds", plan[#plan - 1][1] == "Sunset" or long * (100 - share) / 100 >= 5 * HOUR and plan[#plan - 1][1] == "Rainy", true)
			if #plan > 3 then same(name .. ": a morning after it, or rain clouds", plan[2][1] == "Morning" or plan[2][1] == "Rainy", true) end
		else
			same(name .. ": one night", #plan .. plan[1][1], "1Night")
		end
		days = days + 1
	end
end
same("days planned", days, 44)

-- as the game has it
new_city()
hours(4)
same("0%: the game's own skies", shown(), "Day(desi)@0 Sunset(desi)@28 Morning(desi)@36 Day(desi)@48")
same("0%: no watcher", watcher, false)
-- the watcher and the game's clock agree: the day goes on at the game's own pace
new_city() choose("nightfall", 50) local from = game_ms hours(3) same("50%: a day is no longer than before", (game_ms - from) / HOUR, 24)
choose("nightfall", 0)

-- always night
new_city() choose("nightfall", 100)
same("100%: night at once, in two seconds", skies[1][2] .. " " .. skies[1][3], "Night 2000")
hours(9) same("100%: and it stays", #skies .. DayNightCycle.current, "1Night")
choose("nightfall", 0)
same("back to 0%: the sky of the hour", DayNightCycle.current .. " " .. skies[#skies][3], "Morning(desi) 2000")

-- picked in a pause: the change takes no time, because no time goes by
new_city() paused = true
choose("nightfall", 100) same("paused: night at once", skies[#skies][2] .. " " .. skies[#skies][3], "Night 0")
choose("nightfall", 0) same("paused: and back", skies[#skies][2] .. " " .. skies[#skies][3], "Morning(desi) 0")
choose("sky", "Sunset") same("paused: a held sky", skies[#skies][2] .. " " .. skies[#skies][3], "Sunset 0")
choose("sky", "game") same("paused: and let go", skies[#skies][2] .. " " .. skies[#skies][3], "Morning(desi) 0")
paused = false

-- from one share to another
new_city() hours(1) same("by day", DayNightCycle.current, "Day(desi)")
choose("nightfall", 90) same("90%: seen at once", DayNightCycle.current, "Night")
choose("nightfall", 20) same("20%: day again", DayNightCycle.current, "Day(desi)")
choose("nightfall", 0) same("0%", DayNightCycle.current, "Day(desi)")

-- a save made at night and loaded again: the morning still comes
new_city() choose("nightfall", 20)
hours(2) Sleep(3 * HOUR + 1000)
same("at night", DayNightCycle.current, "Night")
local saved = g_T4RulesData
DayNightCycle:SetLightmodel(DayNightCycle.current, 10)	-- (the loading window does this)
Sleep(1000)
same("loaded: still night", DayNightCycle.current .. saved.sky_shown, "NightNight")
hours(1) Sleep(4 * HOUR)
same("loaded: morning comes", DayNightCycle.current, "Morning(desi)")
-- the same save without this file: the next part of the day brings its own sky
new_city() hours(3) G.set_sky(DayNightCycle, "Night", HOUR) choose("nightfall", 0)
watcher = false hours(1)
same("without it: day comes by itself", DayNightCycle.current, "Day(desi)")
-- a save from a version with "Short", "Medium" and "Long", made at night
new_city()
DeveloperStorage.T4Rules.nightfall = "medium"
same("older choice: medium is 20%", T4RulesGet("nightfall"), 20)
DeveloperStorage.T4Rules.nightfall = "off"
same("older choice: off is 0%", T4RulesGet("nightfall"), 0)
hours(1) DayNightCycle.current, g_T4RulesData.night, g_T4RulesData.sky_shown = "Night", { since = game_ms, on = true }, nil
choose("nightfall", 0) same("older save at night, 0%: day", DayNightCycle.current .. tostring(g_T4RulesData.night), "Day(desi)nil")

-- a disaster at night: its sky wins, and the night goes on after it, and ends
new_city() choose("nightfall", 20)
hours(2) Sleep(3 * HOUR)
same("night", DayNightCycle.current, "Night")
DayNightCycle:StartForcedLightmodel("storm", "Hurricane", 2, 3000)
same("disaster: its sky", DayNightCycle.current, "Hurricane")
Sleep(6 * HOUR)
same("disaster: nobody meddles", DayNightCycle.current, "Hurricane")
DayNightCycle:EndForcedLightmodel("storm", 3000)
same("disaster over: the sky from before", DayNightCycle.current, "Night")
Sleep(1000)
same("disaster over: still night, not sunset again", DayNightCycle.current, "Night")
hours(1) same("the game's next part of the day: night", DayNightCycle.current, "Night")
Sleep(3 * HOUR) same("and then the morning", DayNightCycle.current, "Morning(desi)")
-- a disaster at sunset, before the night began: the night follows it
new_city() choose("nightfall", 10)
hours(2) Sleep(HOUR) same("sunset", DayNightCycle.current, "Sunset(desi)")
DayNightCycle:StartForcedLightmodel("storm", "Hurricane", 2, 3000)
DayNightCycle:StartForcedLightmodel("bomb", "Rainy", 3, 3000)	-- (and a second thing on top of it)
Sleep(5 * HOUR)
DayNightCycle:EndForcedLightmodel("bomb", 3000)
Sleep(HOUR)
DayNightCycle:EndForcedLightmodel("storm", 3000)
Sleep(1000) same("sunset goes on after the disaster", DayNightCycle.current, "Sunset(desi)")
Sleep(5 * HOUR / 2) same("then the night", DayNightCycle.current, "Night")

-- the player holds a sky: no nights then, and the option says so
new_city() choose("nightfall", 30)
hours(3) same("night", DayNightCycle.current, "Night")
choose("sky", "Day")
same("held sky", DayNightCycle.current, "Day")
Sleep(9 * HOUR) same("held sky stays", DayNightCycle.current, "Day")
for _, r in ipairs(G.rules) do if r.id == "nightfall" then
	same("held sky: the option says so", r.note(30), "Has no effect while Time of day is set.") same("0%: it does not", r.note(0), nil)
	local all = {} for i, s in ipairs(r.steps) do all[i] = s[2] end same("the steps", table.concat(all, " "), "0% 10% 20% 30% 40% 50% 60% 70% 80% 90% 100%")
end end
choose("nightfall", 0)	-- (switched off while the sky is held: the night must not come back with the sky of before)
choose("sky", "game")
same("let go: the sky of the hour, no night", DayNightCycle.current, "Morning(desi)")

-- switched on in the middle of a sunset
new_city() hours(2)
choose("nightfall", 10) same("switched on at sunset: still sunset", DayNightCycle.current, "Sunset(desi)")
Sleep(5 * HOUR / 2 + 1000)
same("then night comes", DayNightCycle.current, "Night")
-- somebody else changes the sky at night (the game's own test tools): that is theirs until the game's next change
DayNightCycle:SetLightmodel("Clouds", 500)
Sleep(1000) same("another sky: left alone", DayNightCycle.current, "Clouds")
hours(1) same("until the next part of the day: night, and its morning", skies[#skies - 1][2] .. " " .. DayNightCycle.current, "Night Morning(desi)")
-- no city, or a game with rules of its own: nothing
GameType, watcher = "Tutorial", false new_city() hours(4) same("tutorial: the game's own skies", shown(), "Day(desi)@0 Sunset(desi)@28 Morning(desi)@36 Day(desi)@48") GameType = "Sandbox"
sky_calls = {}
SkyboxPrefetchStart("sky/day_sky") SetSkybox("sky/day_sky", 90, 500, 255) SkyboxPrefetchStart("sky/desert_night")
same("the sky is asked for with as many values as came (one more and it is black)", table.concat(sky_calls, ", "),
	"load 1 sky/day_sky, show 4 sky/day_sky, load 1 sky/desert_night")
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/nights")
