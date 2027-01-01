-- Rain without end (mod/t4rules.lua, "rain" and "rainshow") against the game's own DayNightCycle.lua: when it rains, what
-- a disaster does to it, and whether the sound goes on without a gap. There are no real threads here: our watcher
-- runs, and every time it sleeps the pretend world moves on by a tenth of a second.
dofile("offline/lib.lua")
io = { exists = function() return false end, createpath = function() end, listfiles = function() return {} end }
terminal = { AddTarget = function() end }
editor, objlist, empty = { Active = 0 }, { new = function(self, t) return t or {} end }, function() end
hr = { MipmapLodBias = 0, RTSCamera = { MaxZoom = 7500 }, RainIntensity = 0, RainOffset = 0 }
DeveloperStorage = { T4Rules = { paint = "off" } }	-- (its own thread would only confuse the pretend one here)
g_bSpawnInitCitizens, construction, building_construction = false, {}, {}
function SaveDeveloperStorage() end
YearLength, MonthLength = 540000, 45000
mapdata, cameraRTS = {}, { GetYaw = function() return 0 end }
function GlobalObj() end
function IsFlagSet() return false end
function SetPostProcPredicate() end
function GetObjects() return { ForEach = function() end, Destroy = function() end, Shuffle = function() end } end
function DoneObject() end
local game_ms, real_ms, speed, paused = 100000, 100000, 1, false
function GameTime() return game_ms end
function RealTime() return real_ms end
function IsPaused() return paused end
local dice = 11
function AsyncRand(n) dice = (dice * 7919 + 13) % 100003 return dice % n end
DataInstances = { Lightmodel = {}, ReverbParams = {} }
for _, k in ipairs{ "Morning", "Day", "Clouds", "Rainy", "Sunset", "Night", "Hurricane", "Drought", "Lightning" } do DataInstances.Lightmodel[k] = { name = k, fog_start = 45 } end
LightmodelManager = { FadeOut_Editor = function() end, FadeIn_Editor = function() end, SetBaseLightmodel = function() end }

-- the sound channels: a recording ends by itself, a pause holds it, a fade moves its volume
local LONG = { 17000, 16167, 14000, 18291, 15387 }
local channels, clock, tries, broken = {}, 0, 0, false
local function live() local t = {} for i = 1, #channels do local c = channels[i] if not c.over then t[#t + 1] = c end end return t end
function GetSoundLength(file) return LONG[tonumber(string.sub(file, -5, -5))] end
local function open(file, long)
	if broken then return -1 end
	channels[#channels + 1] = { file = file, ends = clock + long, volume = 100 }
	return #channels
end
function PlaySampleAsync(file, kind) same("kind of sound", kind, "Rain") tries = tries + 1 return open(file, GetSoundLength(file)) end
function PlaySound(name) return open("the game's " .. name, 16000) end
function IsChannelPlaying(id) return channels[id] ~= nil and not channels[id].over end
function StopChannel(id) if channels[id] then channels[id].over = true end end
function SetChannelVolume(id, v) local c = channels[id] c.volume, c.fade = v, nil end
function FadeChannelVolume(id, v, time, stop) local c = channels[id] c.fade = { from = c.volume, to = v, at = clock, time = time, stop = stop } end
local function hear(ms)
	if paused then return end
	clock = clock + ms
	for _, c in ipairs(live()) do
		if c.fade then
			local t = Min(clock - c.fade.at, c.fade.time)
			c.volume = c.fade.from + (c.fade.to - c.fade.from) * t / c.fade.time
			if t == c.fade.time then if c.fade.stop then c.over = true end c.fade = nil end
		end
		if clock >= c.ends then c.over = true end
	end
end
local function loudness() local sum, all = 0, live() for _, c in ipairs(all) do sum = sum + c.volume end return sum, #all end

dofile(GAME .. "Classes/DayNightCycle.lua")
local Class = classdefs.DayNightCycleClass
Class.UpdateHash = function() end
Class.Enable = function(self, on) self.enabled = on end
Class.Mists, Class.SetReverb = function() end, function() end
g_Classes.DayNightCycleClass = Class
local game_rain, watcher = false, false
function CreateGameTimeThread(f) game_rain = true return "the game's rain" end
function CreateRealTimeThread(f) watcher = f return "ours" end
function IsValidThread(t) return t == "ours" and watcher ~= false end
g_T4GFX = { lightning_flash = 30, lightning_every = 40, start_glow = function() end }
function GetInGameInterface() return true end
GameType = "Sandbox"
InGameMainMenu = {}
dofile("mod/t4rules.lua")
Msg("ClassesGenerate", classdefs)
PrintedLines(function() Msg("Autorun") end)
local G = g_T4RULES
local function new_city()
	DayNightCycle = setmetatable({}, { __index = Class })
	DayNightCycle.rain = { particles = {}, fade_interval = 5000, control = 0, thunder_cooldown = 1200, thunder_probability = 20, started = false, stop_time = 0 }
	DayNightCycle.forced, DayNightCycle.current, DayNightCycle.enabled = {}, "Day", true
	hr.RainIntensity, game_rain = 0, false
end
new_city()

-- one tick of the game's own rain routine (RainThread), as far as sound and strength go
local function games_tick()
	local c = DayNightCycle
	local rain = c.rain
	if not rain.thread then return end
	if not rain.music_channel or not IsChannelPlaying(rain.music_channel) then rain.music_channel = PlaySound("Rain") end
	if rain.music_channel ~= -1 then SetChannelVolume(rain.music_channel, c.enabled and hr.RainIntensity or 0) end
	if hr.RainIntensity ~= rain.fade_end_value then
		hr.RainIntensity = Clamp(rain.fade_start_value + (rain.fade_end_value - rain.fade_start_value) * (game_ms - rain.fade_start_time) / (rain.fade_end_time - rain.fade_start_time), 0, 100)
	end
	if hr.RainIntensity == 0 and game_ms > rain.fade_end_time + 3000 then c:RainStop() end
end
-- lets `ms` of real time go by; each(t) looks on after every step
local function run(ms, each)
	local left = ms
	local function step()
		if left <= 0 then error("time is up") end
		left, real_ms = left - 100, real_ms + 100
		hear(100)
		if not paused then
			for i = 1, speed do game_ms = game_ms + 100 games_tick() end
		end
		if each then each(ms - left) end
	end
	Sleep = step
	while left > 0 do
		local f = watcher
		if f then
			local ended = pcall(f)
			if ended then watcher = false G.rain_voice.thread = nil end
		else step() end
	end
end
local function choose(id, v) same("chosen " .. id .. " " .. tostring(v), T4RulesSet(id, v), true) end
local function raining() return DayNightCycle.rain.started and hr.RainIntensity == 100 end

-- as it comes: nothing of ours runs, the game's rain comes and goes with its own sound
run(1000)
same("game: no watcher", watcher, false)
DayNightCycle:RainFadeIn(100)
run(10000)
same("game: its rain", raining(), true)
same("game: its sound", live()[1].file, "the game's Rain")
same("game: at its volume", loudness(), 100)
DayNightCycle:RainFadeOut()
run(12000)
same("game: over", DayNightCycle.rain.started == false and hr.RainIntensity == 0, true)
same("game: silent", #live(), 0)

-- always, for four minutes at each speed
for _, s in ipairs{ 1, 8 } do
	speed = s
	choose("weather", "rain")
	run(8000)
	same("always: rains", raining(), true)
	same("always: the day is left alone", DayNightCycle.current .. #DayNightCycle.forced .. tostring(DayNightCycle.enabled), "Day0true")
	local least, most, crowd, again, last = 999, 0, 0, 0, false
	run(240000, function()
		local sum, n = loudness()
		least, most, crowd = Min(least, sum), Max(most, sum), Max(crowd, n)
	end)
	for i = 2, #channels do if channels[i].file == channels[i - 1].file and not string.find(channels[i].file, "game", 1, true) then again = again + 1 end end
	same("speed " .. s .. ": never silent (" .. least .. ")", least >= 95, true)
	same("speed " .. s .. ": never louder (" .. most .. ")", most <= 105, true)
	same("speed " .. s .. ": at most two at once", crowd <= 2, true)
	same("speed " .. s .. ": no recording twice in a row", again, 0)
	-- the day's own end of the rain does nothing
	local begun, thinnest = DayNightCycle.rain.fade_start_time, 100
	DayNightCycle:RainFadeOut()
	run(3000, function() thinnest = Min(thinnest, hr.RainIntensity) end)
	same("the clock does not end it", raining() and thinnest, 100)
	same("and it stays one and the same rain", DayNightCycle.rain.fade_start_time, begun)
	choose("weather", "game")
	run(10000)
	same("switched off: over", DayNightCycle.rain.started == false and hr.RainIntensity == 0, true)
	same("switched off: the day is back", DayNightCycle.current .. #DayNightCycle.forced .. tostring(DayNightCycle.enabled), "Day0true")
	same("switched off: silent", loudness(), 0)
	same("switched off: watcher gone", watcher, false)
	same("switched off: nothing kept", g_T4RulesData.rain, nil)
end
speed = 1

-- a pause: nothing starts while the game holds its sounds, and the sound goes on after it
choose("weather", "rain")
run(20000)
paused = true
local before = tries
run(60000)
same("pause: nothing started", tries, before)
paused = false
local least = 999
run(60000, function() least = Min(least, (loudness())) end)
same("pause: no gap after it", least >= 95, true)

-- the day goes by: the rain goes on, and lightning learns of the new sky once its light has settled
DayNightCycle:SetLightmodel("Sunset", 22500)
DayNightCycle:RainFadeOut()
run(15000)
same("sunset: rains on", raining(), true)
same("sunset: lightning waits for the light", DayNightCycle.rain.thunder_prev_lm, "Day")
run(12000)
same("sunset: lightning knows the sky", DayNightCycle.rain.thunder_prev_lm, "Sunset")
-- ready-made weather: rain clouds, and a morning of rain
choose("scene", "season")
run(3000)
same("rainy season", raining() and DayNightCycle.current, "Day")
choose("scene", "morningrain")
run(8000)
same("morning rain", raining() and DayNightCycle.current, "Morning")
same("morning rain: lightning knows the sky", DayNightCycle.rain.thunder_prev_lm, "Morning")
choose("scene", "season")
run(3000)

-- a drought asks for its own sky: "always" makes way and comes back
local function drought()
	if IsRaining() then DayNightCycle:RainFadeOut() end
	DayNightCycle:StartForcedLightmodel("idDisaster", "Drought", DayNightCycle.PriorityDisaster, 1000)
end
local function over() DayNightCycle:EndForcedLightmodel("idDisaster", 5000) end
drought()
run(12000)
same("drought: dry", DayNightCycle.rain.started == false and hr.RainIntensity == 0, true)
same("drought: silent", loudness(), 0)
over()
run(8000)
same("after the drought", raining() and DayNightCycle.current, "Day")
-- a hurricane brings its own rain and ends it
DayNightCycle:StartForcedLightmodel("idDisaster", "Hurricane", DayNightCycle.PriorityDisaster, 1000)
run(1000)
DayNightCycle:RainFadeIn(100)
run(20000)
same("hurricane: its rain", raining(), true)
same("hurricane: its sound", loudness() >= 95, true)
DayNightCycle:RainFadeOut()
over()
run(10000)
same("after the hurricane", raining() and DayNightCycle.current, "Day")
-- in disasters too
choose("weather", "storm")
drought()
local dry = 0
run(20000, function() if not DayNightCycle.rain.started then dry = dry + 1 end end)
same("storm: rains through a drought", raining() and dry, 0)
same("storm: under the drought's sky", DayNightCycle.current, "Drought")
over()
run(3000)
same("storm: afterwards", raining() and DayNightCycle.current, "Day")

-- under a sky of the player's own
choose("sky", "Night")
run(8000)
same("night: rains", raining() and DayNightCycle.current, "Night")
same("night: lightning knows the sky", DayNightCycle.rain.thunder_prev_lm, "Night")
choose("sky", "game")
run(8000)
same("back to the passing day", raining() and DayNightCycle.current .. tostring(DayNightCycle.enabled), "Sunsettrue")

-- only the sound: no drops, no clouds
choose("rainshow", "sound")
run(12000)
same("sound: no drops", hr.RainIntensity, 0)
same("sound: the day goes on", DayNightCycle.current .. tostring(DayNightCycle.enabled), "Sunsettrue")
least = 999
run(120000, function() least = Min(least, (loudness())) end)
same("sound: without a gap (" .. least .. ")", least >= 95, true)
-- only the picture
choose("rainshow", "picture")
run(8000)
same("picture: drops", raining() and #DayNightCycle.forced, 0)
same("picture: silent", loudness(), 0)
same("picture: no thunder", g_T4GFX.thunder_silent, true)
choose("rainshow", "both")
run(8000)
same("both: seen and heard", raining() and loudness() >= 95, true)
same("both: thunder", g_T4GFX.thunder_silent, false)

-- the game's own short rains with only the sound
choose("weather", "game")
run(12000)
choose("rainshow", "sound")
run(1000)
same("dry day: silent", loudness(), 0)
DayNightCycle:RainFadeIn(100)
run(10000)
same("its rain: heard and not seen", loudness() >= 95 and hr.RainIntensity, 0)
DayNightCycle:RainFadeOut()
run(4000)
same("its rain: over", loudness(), 0)
choose("rainshow", "both")
run(500)
same("nothing left running", watcher, false)

-- a save made in the endless rain, opened with the option off
choose("weather", "rain")
run(8000)
local saved = g_T4RulesData.rain
same("kept in the save", saved, true)
T4RulesSet("weather", "game")
new_city()
g_T4RulesData = { rain = true }
DayNightCycle:RainFadeIn(100)
DayNightCycle:StartForcedLightmodel("t4rules", "Rainy", 1, 0)
Msg("LoadGame")
run(12000)
same("opened with the option off: dry", DayNightCycle.rain.started == false and hr.RainIntensity == 0 and #DayNightCycle.forced, 0)
-- a city left in the rain, another one opened
choose("weather", "rain")
run(8000)
new_city()
Msg("LoadGame")
run(8000)
same("next city: rains", raining(), true)
same("next city: one sound", loudness() >= 95 and loudness() <= 105, true)

-- the sound cannot be played: the game's own rain sound comes back
choose("weather", "game")
run(12000)
local open_ok = PlaySampleAsync
PlaySampleAsync = function() return -1 end
choose("weather", "rain")
local said = PrintedLines(function() run(30000) end)
same("no sound of ours: said once", #said, 1)
same("no sound of ours: still rains", raining(), true)
PlaySampleAsync = open_ok
-- something breaks inside: three times, then the game's own rain
G.rain_voice.failed = 0
local held = Class.GetForcedLightmodel
Class.GetForcedLightmodel = function() local x return x.y end
said = PrintedLines(function() run(5000) end)
Class.GetForcedLightmodel = held
same("broken: three lines", #said, 3)
same("broken: stopped", G.rain_voice.stopped, true)
DayNightCycle:RainFadeOut()
run(10000)
same("broken: the game ends the rain", DayNightCycle.rain.started, false)
-- the drops: which copy each choice takes, in the game's own weather and in one of ours
do
	local system = { { class = "Emitter", max_live_count = 600, parts_per_sec = 600, alpha = { from = 60, to = 60 } },
		{ class = "Resize", start_size_min = 10, start_size_max = 10, end_size = 10, start_size2_min = 100, start_size2_max = 100, end_size2 = 100 } }
	local made, placed = {}, nil
	DataInstances.ParticleSystem = { RainNearLocal = system, RainNear = system, RainMiddle = system }
	g_Classes.Emitter = { new = function(_, t) return t end }
	g_Classes.Resize, g_Classes.ParticleBehaviorColorize = g_Classes.Emitter, g_Classes.Emitter
	RGB = RGB or function(r, g, b) return r * 65536 + g * 256 + b end
	ParticleSystem = { new = function(_, t) made[t.name] = t end }
	ParticleSystemGetCount = function() return 3 end
	PlaceParticles = function(name) placed = name end
	G.rain_voice.failed, G.rain_voice.stopped = 0, false
	new_city()
	PrintedLines(function() Msg("Autorun") end)
	ParticleSystemGetCount()
	local function drops(weather, look, amount)
		T4RulesSet("weather", weather) T4RulesSet("raindrops", look) T4RulesSet("rainamount", amount)
		PlaceParticles("RainNear")
		return placed
	end
	local function shape(name) local s = made[name] return s and (s[1].max_live_count .. " drops, strength " .. s[1].alpha.from .. ", length " .. s[2].end_size2) or "not made" end
	same("the game's rain, Default drops: its own", drops("game", "original", 100), "RainNear")
	same("the game's rain, Darker: a copy", drops("game", "darker", 100), "T4RainNear_game_darker_100")
	same("the game's rain, Darker: the shape", shape(placed), "600 drops, strength 42, length 100")
	same("the game's rain, Brighter: a copy", drops("game", "mod", 100), "T4RainNear_game_mod_100")
	same("the game's rain, Brighter: the shape", shape(placed), "600 drops, strength 120, length 100")
	same("the game's rain, Default, half the drops", drops("game", "original", 50), "T4RainNear_game_original_50")
	same("the game's rain, Default, half: the shape", shape(placed), "300 drops, strength 60, length 100")
	same("our rain, Default drops", drops("rain", "original", 100), "T4RainNear_rain_original_100")
	same("our rain, Default drops: the game's shape", shape(placed), "1320 drops, strength 60, length 100")
	same("our rain, Brighter drops", shape(drops("rain", "mod", 100)), "1320 drops, strength 120, length 140")
	same("our rain, Darker drops", shape(drops("rain", "darker", 100)), "1320 drops, strength 48, length 140")
	T4RulesSet("weather", "game") T4RulesSet("raindrops", "darker") T4RulesSet("rainamount", 100)
end
report("offline/rain")
