-- The remembered choices when a city starts or is loaded (mod/t4rules.lua, apply_all): everything once, and after the
-- game's own part of loading only what is about the sky, the light and the camera. Against the game's own
-- DayNightCycle.lua; what the game does between the two messages is played here as UI/uiLoadGameDlg.lua has it.
dofile("offline/lib.lua")
io = { exists = function() return false end, createpath = function() end, listfiles = function() return {} end }
terminal = { AddTarget = function() end }
editor, objlist, empty = { Active = 0 }, { new = function(self, t) return t or {} end }, function() end
hr = { MipmapLodBias = 0, PostProcDecolorize = 0, DisplayGamma = 1000, RTSCamera = { MaxZoom = 7500 }, RainIntensity = 0, RainOffset = 0 }
DeveloperStorage = { T4Rules = {} }
g_bSpawnInitCitizens, construction, building_construction = false, {}, {}
function SaveDeveloperStorage() end
YearLength, MonthLength, InitialYear = 540000, 45000, 1950
mapdata, cameraRTS = {}, { GetYaw = function() return 0 end, GetZoom = function() return 0 end, SetZoom = function() end }
function GlobalObj() end
function IsFlagSet() return false end
local predicates = {}
function SetPostProcPredicate(name, on) predicates[name] = on end
local listed = 0	-- times the buildings of the city were asked for
function GetObjects(what)
	if type(what) == "table" and what.classes == "Building" then listed = listed + 1 return {} end
	return { ForEach = function() end, Destroy = function() end, Shuffle = function() end }
end
function DoneObject() end
function IsPaused() return true end	-- (the game holds the city while it loads)
function IsGameSaving() return false end
function GetYear() return 1960 end
function GetMap() return "Maps/Test/" end
function GetRGB(c) return c / 65536 % 256, c / 256 % 256, c % 256 end
function LoadCameraSettings() end
function GetTimeFactor() return 1000 end
terrain = setmetatable({}, { __index = function() return function() end end })
UIPlayer = { balances = {}, money = 0 }
GameSettings = {}
DataInstances = { Lightmodel = {}, ReverbParams = {} }
for _, k in ipairs{ "Morning", "Day", "Clouds", "Rainy", "Sunset", "Night", "Hurricane", "Drought", "Lightning" } do DataInstances.Lightmodel[k] = { name = k, fog_start = 45 } end
local woken = 0
LightmodelManager = { FadeOut_Editor = function() end, FadeIn_Editor = function() end, SetBaseLightmodel = function(self, lm) self.base_lm = lm end,
	ForceUpdate = function() woken = woken + 1 end, threads = { "the game's" } }
-- the game's modifiers: who set what, and how often
local set, modifiers = {}, {}
function SetModifier(amount, what, class, source)
	set[source] = (set[source] or 0) + 1
	modifiers[source .. " " .. what .. " " .. class] = amount
end
function GetModifier() return 0 end
for _, name in ipairs{ "Building", "House", "Farm", "Palace" } do g_Classes[name] = { class = name, __ancestors = { Building = name ~= "Building" or nil } } end

dofile(GAME .. "Classes/DayNightCycle.lua")
local Class = classdefs.DayNightCycleClass
Class.UpdateHash = function() end
Class.Enable = function(self, on) self.enabled = on end
Class.Mists, Class.SetReverb = function() end, function() end
g_Classes.DayNightCycleClass = Class
function CreateGameTimeThread() return "the game's" end
function CreateRealTimeThread() return "ours" end
function IsValidThread(t) return t == "ours" end
local lit = {}	-- what t4gfx.lua was asked for
g_T4GFX = { lightning_flash = 30, lightning_every = 40, start_glow = function() end,
	building_lights = function(which, level, fewer) lit[#lit + 1] = which .. " " .. level .. " " .. tostring(fewer) end }
local city = false
function GetInGameInterface() return city end
GameType = "Sandbox"
InGameMainMenu = {}
dofile("mod/t4rules.lua")
local G = g_T4RULES
Msg("ClassesGenerate", classdefs)
PrintedLines(function() Msg("Autorun") end)
same("errors at the start " .. tostring(G.last_error), G.errors, 0)

-- every rule says when it is asked to make itself so
local asked = {}
for _, rule in ipairs(G.rules) do
	local own = rule.apply
	rule.apply = function(...) asked[#asked + 1] = rule.id return own(...) end
end
local function times(id) local n = 0 for i = 1, #asked do if asked[i] == id then n = n + 1 end end return n end
local function fresh() asked, set, lit, listed, woken = {}, {}, {}, 0, 0 end
local function new_city()
	DayNightCycle = setmetatable({ forced = {}, enabled = true, current = "Day", day = 1, tod = 1, rain = { started = false } }, { __index = Class })
	g_T4RulesData = false
	city = true
end
-- what the game does after OnMsg.LoadGame and before OnMsg.EnteringGameplay (UI/uiLoadGameDlg.lua, __DoLoad)
local function game_goes_on()
	LightmodelManager.base_lm = false	-- (its own routine for OnMsg.LoadGame starts the lighting afresh)
	DayNightCycle:SetLightmodel(DayNightCycle.current, 0)	-- "Forcefully restore the light model"
end
local function load_city(between)
	new_city()
	fresh()
	Msg("LoadGame")
	local first = { asked = asked, set = set, lit = lit, listed = listed }
	fresh()
	game_goes_on()
	if between then between() end
	Msg("EnteringGameplay", "LoadGame")
	return first
end

for id, v in pairs{ cost = 150, upkeep = 50, allcosts = 200, rampyears = "steady", sky = "h18", weather = "cloudy", zoom = 150, color = 120, dark = 82, lamps = "all", paint = "all" } do
	same("chosen: " .. id, T4RulesSet(id, v), true)
end
local every = 0
for _, rule in ipairs(G.rules) do if not rule.mix then every = every + 1 end end

-- a city is loaded
local applied, relit = G.applied, G.relit
local first = load_city()
same("load: every rule once at OnMsg.LoadGame", #first.asked, every)
same("load: the prices once", first.set.T4Scale, 2 * 3 + 2)	-- (upkeep and cost of three classes, blueprints, edicts)
same("load: the building lights once", table.concat(first.lit, ", "), "all medium off")
same("load: the buildings painted once", first.listed, 1)
local again = 0
for _, rule in ipairs(G.rules) do if rule.again then again = again + 1 same("entering: " .. rule.id .. " again", times(rule.id), 1) end end
same("entering: only those", #asked, again)
same("entering: sky, weather, picture and camera are among them", again, 13)
same("entering: no price is set again", next(set), nil)
same("entering: nor the lights, nor the paint", #lit .. " " .. listed, "0 0")
same("counted as one load", (G.applied - applied) .. " " .. (G.relit - relit), "1 1")
same("the sky is held", DayNightCycle.current .. " " .. #DayNightCycle.forced .. " " .. tostring(LightmodelManager.base_lm == DataInstances.Lightmodel.Sunset), "Sunset 1 true")
same("the prices are as chosen", modifiers["t4rules MoneyCost House"] .. " " .. modifiers["t4rules Upkeep Farm"] .. " " .. modifiers["T4Scale MoneyCost House"], "50 -50 " .. 150 * (200 * 150 / 100 - 100) / 100)	-- (ten years at 5% on top of 200%)
same("the camera", hr.RTSCamera.MaxZoom, 7500 * 150 / 100)
same("the colors", hr.PostProcDecolorize .. " " .. tostring(predicates.decolorize), "-200 true")

-- what the game's own loading may undo in between is there again
load_city(function()
	DayNightCycle.forced, DayNightCycle.enabled = {}, true	-- the sky of the hour
	DayNightCycle:SetLightmodel("Day", 0)
	hr.RTSCamera.MaxZoom = 7500	-- the camera's settings
	hr.PostProcDecolorize, predicates.decolorize = 1000, false	-- the gray of a pause menu that was open
end)
same("undone in between: the sky is held again", DayNightCycle.current .. " " .. #DayNightCycle.forced, "Sunset 1")
same("undone in between: the camera", hr.RTSCamera.MaxZoom, 7500 * 150 / 100)
same("undone in between: the colors", hr.PostProcDecolorize .. " " .. tostring(predicates.decolorize), "-200 true")

-- a city that is not loaded: a new game, a mission, the tutorial's map, the game's own quick start
for _, from in ipairs{ "MainMenu", "Autorun", "F5", "ChallengeTest", false } do
	new_city()
	fresh()
	if from then Msg("EnteringGameplay", from) else Msg("EnteringGameplay") end
	same("a new city (" .. tostring(from) .. "): every rule", #asked, every)
	same("a new city (" .. tostring(from) .. "): prices, lights and paint once", set.T4Scale .. " " .. #lit .. " " .. listed, "8 1 1")
end
-- a load that broke off after OnMsg.LoadGame, and a new game after it
new_city() Msg("LoadGame") fresh()
new_city() Msg("EnteringGameplay", "MainMenu")
same("a new game after a load that broke off: every rule", #asked, every)
fresh() Msg("EnteringGameplay", "LoadGame")
same("entered as loaded without having been: every rule", #asked, every)

-- outside all of this a rule still does its work at once
fresh() T4RulesSet("allcosts", 300)
same("one rule changed: the prices at once", set.T4Scale, 8)
same("and they are the new ones", modifiers["T4Scale MoneyCost House"], 150 * (300 * 150 / 100 - 100) / 100)
fresh() T4RulesSet("lampstrength", "low")
same("one light rule changed: the lights at once", table.concat(lit, ", "), "all low off")
-- an error in what was put off is said, and the rest is done
do
	local lights = g_T4GFX.building_lights
	g_T4GFX.building_lights = function() error("broken") end
	local errors = G.errors
	new_city() fresh()
	PrintedLines(function() Msg("EnteringGameplay", "MainMenu") end)
	same("the lights fail: said once", G.errors - errors, 1)
	same("the lights fail: the prices are set all the same", set.T4Scale, 8)
	g_T4GFX.building_lights = lights
	G.errors = errors
end
-- no city: the rules that need one wait
city = false fresh()
G.apply_all()
same("no city: no prices, no lights, no paint", tostring(set.T4Scale) .. " " .. #lit .. " " .. listed, "nil 0 0")
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/load")
