-- T4RULES: a menu for the cheats, and one for everything this mod can change.
--
-- Two new entries in the pause menu (Esc), in its two empty places:
--   CHEATS       opens a list of the game's own cheats. The game has had a Cheats window all along, with every
--                cheat named and explained, but on a PC nothing opened it: only a gamepad did (both thumbsticks
--                held for two seconds). That window shows six cheats at a time, on six pages, and asks about
--                achievements first. The one here shows all of them on one page, and the note about achievements
--                stands at the foot of it. With a gamepad the game's own window still opens as it did.
--   MOD OPTIONS  opens a window of this file: rules in groups (game rules, building, city, graphics, weather, comfort, music,
--                fixes), each one a drop-down list, and presets that set many of them with one click. "Default"
--                always means: as the game shipped (or "Off", where the game has no such thing). What the mod starts
--                with is the preset "Recommended": the game's own rules, the fixes on, and a few better defaults
--                for the picture and the building tool (std, below).
--
-- The rules use what the game already has, so each is a number the game itself reads:
--   building upkeep, building cost, blueprint cost    the game's "modifiers" (Modifier.lua), the same table
--                                                     edicts and traits write to; 0% is free
--   edict cost, construction time, export prices,     modifiers as well, each one number for the whole island;
--   foreign aid, tourist spending, immigration,       all of them can go both ways, to make a game easier or
--   election support, rebel attacks                   harder
--   fastest speed                                     the last of the game's four speed steps (const.GameSpeeds)
--   god mode                                          GameSettings.GodMode, the option of the sandbox screen
--   cheats and the mission score                      the game shows a score of 0 once a cheat was used; here
--                                                     the score can stay (never for an online challenge)
--   road slopes                                       the road tool's two limits, climb and tilt
--   where you may build                               every map has closed land, painted by its designers, where
--                                                     nobody walks and nothing is built: about half of most
--                                                     islands. The rule lifts it, and the steps above "More
--                                                     land" also raise the height difference the game allows
--                                                     under a building (const.PlaceMaxHeightDiversionPer), only
--                                                     for what the player places
--   placing, rotating                                 the 3 m grid a building snaps to, and how far it turns
--   police and robbers                                the game rolls a die: a quarter get away, a quarter turn
--                                                     into a shootout, half are arrested
--   wind turbine power                                the turbine's own answer, multiplied
--   sky and time of day                               the game's forced lighting (DayNightCycle), below a
--                                                     disaster's own sky
--   nights                                            the game's own night sky, put between sunset and morning
--   brightness, contrast                              two numbers every look of the sky carries (gain, gamma)
--   color                                             the pause menu's gray, run the other way
--   bloom                                             the strength of the glow in every look (pp_bloom_strength)
--   colorful nights                                   how gray the look "Night" makes things (diffuse_desat)
--   UI brightness, UI contrast                        two numbers the mod's copy of the menus' shader reads (t4gfx.lua)
--   haze                                              the fog density of whatever lighting the game is showing
--   zoom out                                          the camera's own limit (hr.RTSCamera.MaxZoom)
--   sharpening                                        an effect of our own over the finished picture (t4gfx.lua)
--   ambient occlusion                                 the engine's own effect, by way of t4gfx.lua
--   pollution, contentment                            two more of the game's modifiers, for the whole island
--   getting around                                    how much walking a car trip must save (UseCarThreshold), the
--                                                     metro before the car, and the price of a station
--   disasters                                         the one routine that starts them (CEDisaster.Exec)
--   housing looks                                     the look the building tool holds, changed after each house
--   soundtrack                                        the game's list of songs (Playlists), shorter or longer
--   fixes                                             the settings of this mod's other files, on or off
--   camera shake, lightning, message time             for comfort: earthquakes without the shaking, no flashes
--                                                     (t4gfx.lua draws them), messages that stay longer
--
-- A choice takes effect when it is picked and is remembered from then on: it is written to the game's own
-- settings file (DeveloperStorage, where the graphics options are) and set again in every game that is started
-- or loaded. There is nothing to apply or save. Each of the game's player profiles has its own choices, and on the
-- page "My Presets" can save them under names, load them again, save over them and delete them. The tutorial and online challenges are left as the game made
-- them. Using a rule does not mark a game as cheated; using a cheat does, as always.
--
-- One thing to know before taking this file out: the game writes its modifiers and its forced lighting into
-- saved games, and the opened land too. A save made while a rule was on keeps it without this file, so set the
-- rules back to their first entries, load the save and save it again, and only then remove the file.
--
-- Other mods can put options of their own into Mod Options: see T4RulesExtra below.
--
-- Settings: the lines that start with "default(".

if rawget(_G, "const") and const.XBOX then return end

g_T4RULES = rawget(_G, "g_T4RULES") or {}
local G = g_T4RULES
local function default(k, v) if G[k] == nil then G[k] = v end end
default("cheats_entry", true)	-- false: no CHEATS entry in the pause menu
default("one_page_cheats", true)	-- false: CHEATS opens the game's own window of six pages
default("rules_entry", true)	-- false: no MOD OPTIONS entry in the pause menu
default("remember", true)	-- false: choices last until the game program is closed
default("changes", 0)		-- rules changed since the game program started
default("orders", 0)		-- robbers the police rule decided about
default("applied", 0)		-- times the remembered choices were set in a started or loaded game
default("relit", 0)		-- times only those about sky, light and camera were set again, after a load
default("errors", 0)		-- times something here failed (the game went on without it); last_error says how

local SOURCE = "t4rules"	-- our name in the game's modifier table and forced-lighting list

-- What this file changed in the game being played and has to put back, saved with that game and emptied when a
-- new map starts (HGE/core/lib.lua, GlobalVar).
if rawget(_G, "GlobalVar") and type(rawget(_G, "PersistableGlobals")) == "table" then
	if not PersistableGlobals.g_T4RulesData then GlobalVar("g_T4RulesData", false) end
elseif rawget(_G, "g_T4RulesData") == nil then
	rawset(_G, "g_T4RulesData", false)
end
-- A save made without this file has no such table: the one of the game played before must not stay.
function OnMsg.PersistLoad(data)
	if type(data) == "table" and data.g_T4RulesData == nil then rawset(_G, "g_T4RulesData", false) end
end

local function game_data()
	local d = rawget(_G, "g_T4RulesData")
	if type(d) ~= "table" then
		d = {}
		rawset(_G, "g_T4RulesData", d)
	end
	return d
end

local function failed(what, err)
	G.errors, G.last_error = G.errors + 1, what .. ": " .. tostring(err)
	print("[T4RULES] " .. G.last_error)
end

-- The player's language. The texts of this file are written in English where they are used; T(text) gives the same in the
-- language the game is set to (GetLanguage: "German", "Koreana", ...), or the English one if there is none. The words
-- stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
local words	-- those of this game; nil until asked, false = none
local function language()
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	return type(lang) == "string" and string.lower(lang) or "english"
end
local function T(text)
	if words == nil then words = WORDS[language()] or false end
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(language(), shown, text) or shown
end
G.T, G.WORDS, G.ask_language = T, WORDS, function() words = nil end	-- (for the tests)

-- Each of the game's player profiles (the main menu's "New Profile") has choices and saved presets of its own. All of
-- it stays in the settings file, one entry to a player: T4Players[i] = { name, rules = {...}, presets = {...} }.
-- T4Rules, where everybody's choices were before, stays for what goes with the computer (SHARED) and for a game with
-- no profile yet. When the list is first made, the players who are there already each get a copy of those choices;
-- a player made later starts as the mod starts.
do
	local SHARED = { touch = true }	-- (the language is not here: its choice is in a file of its own, t4_lang.lua)

	-- the profile in use; before the main menu has picked one, the one it is about to pick. Nil: there is none.
	function G.player()
		local users = rawget(_G, "g_UsersPC")
		if type(users) ~= "table" then return end
		for _, name in ipairs({ rawget(_G, "g_CurrentUserPC") or false, users.last_user or false }) do
			if name and table.find(users, "name", name) then return name end
		end
	end

	local function copy(t)
		local out = {}
		for k, v in pairs(t) do out[k] = type(v) == "table" and copy(v) or v end
		return out
	end

	-- the entry of the player in use, made if there is none yet
	function G.player_entry()
		local storage, name = rawget(_G, "DeveloperStorage"), G.player()
		if not name or type(storage) ~= "table" then return end
		if type(storage.T4Players) ~= "table" then
			storage.T4Players = {}
			for i, user in ipairs(g_UsersPC) do
				local rules = type(storage.T4Rules) == "table" and copy(storage.T4Rules) or {}
				for id in pairs(SHARED) do rules[id] = nil end
				storage.T4Players[i] = { name = user.name, rules = rules, presets = {} }
			end
		end
		local list = storage.T4Players
		local entry = list[table.find(list, "name", name) or #list + 1]
		if not entry then
			entry = { name = name }
			list[#list + 1] = entry
		end
		if type(entry.rules) ~= "table" then entry.rules = {} end
		if type(entry.presets) ~= "table" then entry.presets = {} end
		return entry
	end

	function G.shared(id) return SHARED[id] == true end
	-- (a deleted profile takes its choices and presets with it: a new one of the same name starts clean)
	function G.forget_player(name)
		local storage = rawget(_G, "DeveloperStorage")
		local list = type(storage) == "table" and storage.T4Players
		local i = type(list) == "table" and table.find(list, "name", name)
		if i then
			table.remove(list, i)
			if rawget(_G, "SaveDeveloperStorage") then pcall(SaveDeveloperStorage) end
		end
	end
end

-- The remembered choices of a rule: in the player's table, or in the one everybody shares.
local function choices(id)
	local storage = rawget(_G, "DeveloperStorage")
	if G.remember and type(storage) == "table" then
		if type(storage.T4Rules) ~= "table" then storage.T4Rules = {} end
		local entry = not G.shared(id) and G.player_entry()
		local kept = entry and entry.rules or storage.T4Rules
		if kept.sharp == -1000 then kept.sharp = 2 elseif kept.sharp == -2000 then kept.sharp = 3 end	-- "Sharper" and "Sharpest" of older versions
		if type(kept.nightfall) == "string" then kept.nightfall = ({ short = 10, medium = 20, long = 30 })[kept.nightfall] end	-- (nights before the percentages)
		G.older_weather(kept)
		return kept, true
	end
	G.choices = G.choices or {}
	return G.choices, false
end
-- Up to v7 the sky, with its weather, was one option, and rain another.
local OLD_SKY = { Morning = "h8", Day = "h12", Sunset = "h18", Night = "h0" }
G.OLD_SKY = OLD_SKY
function G.older_weather(kept)
	if kept.sky == "Clouds" or kept.sky == "Rainy" then kept.sky, kept.weather = "h12", kept.weather or "cloudy" end
	if OLD_SKY[kept.sky or false] then kept.sky = OLD_SKY[kept.sky] end
	if kept.rain == "always" or kept.rain == "storm" then kept.weather = kept.rain == "storm" and "storm" or "rain" end
	kept.rain = nil
end

local function remember()
	local _, kept = choices()
	if kept and rawget(_G, "SaveDeveloperStorage") then
		local ok, err = pcall(SaveDeveloperStorage)
		if not ok then failed("settings file", err) end
	end
end

-- Is a city being played that the rules may touch?
local function playing()
	local game = rawget(_G, "GameType")
	if game == "Tutorial" or game == "ChallengeOnline" or rawget(_G, "g_ObserverMode") then return false end
	return rawget(_G, "GetInGameInterface") and GetInGameInterface() and rawget(_G, "DayNightCycle") and true or false
end

---------------------------------------------------------------------------------------------------
-- Rain. The game's rain is a picture and a sound and nothing else: no rule of the game reads it. It comes with the
-- "Rainy" hours of some days (Classes/DayNightCycle.lua), and while a sky is held the game turns its sound off.
--   "weather"   one of the kinds with rain: it rains all year, under the passing day or at the time the player holds. While a
--               disaster or a mission shows a sky of its own the rain stops for it, or goes on ("storm").
--   "rainshow"  only the sound: no drops, no rain clouds, and the days go by as they do. Only the picture: no sound,
--               and no thunder either.
-- The sound is the game's five recordings one after another, each blended into the next, by a player of our own
-- that is at work whenever one of the two is not at its first step.

local RAIN_FADE = 2000
G.rain_voice = G.rain_voice or { channel = false, clock = 0, next = 0, last = 0, n = 0, failed = 0 }
local V = G.rain_voice

-- The kinds of weather. rain: how strong its sound and mist are (100 also brings thunder); drops: how the drops look (DROPS);
-- look, share: the game's look it goes toward, and how far; night: how much dimmer it makes the night (a quarter of this, percent).
local WEATHER = {
	clear = { dry = true },
	cloudy = { dry = true, look = "Clouds", share = 100, night = 15 },
	light = { rain = 45, drops = "light", look = "Clouds", share = 100, night = 25 },
	rain = { rain = 100, drops = "rain", look = "Rainy", share = 100, dim = 92, night = 40 },
	heavy = { rain = 100, drops = "heavy", look = "Rainy", share = 100, dim = 78, night = 80 },
	storm = { rain = 100, drops = "storm", look = "Rainy", share = 100, dim = 60, night = 90, thunder = 12, slant = 60 },
}
local function weather() return WEATHER[T4RulesGet("weather")] or false end
-- "game": the game's own rain; "always": it rains, but not in a disaster; "storm": it always rains
local function rain_rule()
	local w = weather()
	if not (w and w.rain) then return "game" end
	return T4RulesGet("weather") == "storm" and "storm" or "always"
end
local function rain_level() local w = weather() return w and w.rain or 100 end
local function rain_is_ours()
	return (weather() or T4RulesGet("rainshow") ~= "both" or T4RulesGet("rainamount") == 0) and V.failed < 3 and playing()
end

-- the sky somebody else holds: a disaster, a bomb, a mission
local function event_sky(cycle)
	local held = cycle:GetForcedLightmodel()
	return held and held.id ~= SOURCE and held or false
end
local function rain_goes_on(cycle)
	local rule = rain_rule()
	return rule == "storm" or rule == "always" and not event_sky(cycle)
end

-- the sky the player holds, or none
-- How long a sky takes that the player just picked. One sky turns into the next in the game's time, so in a pause (and the
-- options are usually open in one) it would not be seen until the game goes on: then it changes at once.
local function soon() return IsPaused() and 0 or 2000 end

-- The times of day, every two hours. on: the game's look that is held (its name is what the lamps, the rain and the saves
-- know); to, share: how far it is on the way to another; sun: how high it stands (at night the moon), in degrees; dim: percent.
-- (The owner, 2027-01-01: "a sharper dropoff to dark after 8PM" and "fairly night feeling until around whenever sun shadows
-- start appearing". So 8 PM is still dusk, 10 PM is already full night, and 6 AM is night with the first light in it, the
-- lamps still on. Sun shadows come at 8 AM. 2 AM is the darkest.)
local HOURS = {
	h0 = { on = "Night", sun = 53, dim = 76 }, h2 = { on = "Night", sun = 44, dim = 71 }, h4 = { on = "Night", sun = 34, dim = 76 },
	h6 = { on = "Night", to = "Morning", share = 28, sun = 22, dim = 84 }, h8 = { on = "Morning", sun = 36 }, h10 = { on = "Morning", to = "Day", share = 60, sun = 52 },
	h12 = { on = "Day", sun = 72 }, h14 = { on = "Day", to = "Sunset", share = 10, sun = 58 }, h16 = { on = "Day", to = "Sunset", share = 42, sun = 40 },
	h18 = { on = "Sunset", sun = 25 }, h20 = { on = "Night", to = "Sunset", share = 48, sun = 30, dim = 85 }, h22 = { on = "Night", sun = 48, dim = 76 },
}
G.hours, G.weathers = HOURS, WEATHER	-- (for the tests)

local function hold_sky()
	local cycle, want, now = DayNightCycle, T4RulesGet("sky"), nil
	want = HOURS[want] and HOURS[want].on or "game"
	for i = 1, #cycle.forced do
		if cycle.forced[i].id == SOURCE then now = cycle.forced[i].lightmodel end
	end
	if want == "game" then
		if now then cycle:EndForcedLightmodel(SOURCE, soon()) end
	elseif now ~= want then
		cycle:StartForcedLightmodel(SOURCE, want, cycle.PrioritySequenceAction or 1, 2000)
		local top = cycle:GetForcedLightmodel()	-- (the game loses the time given here and takes half a second)
		if IsPaused() and G.set_sky and top and top.id == SOURCE then G.set_sky(cycle, want, 0) end
	end
end

-- The drops. The game has three layers of them that hang on the camera (Particles/RainNearLocal, RainNear, RainMiddle): white
-- bars up to 8 cm wide. The engine reads all such descriptions once, while the game starts, and has the script empty them
-- (HGE/Classes/Particles/ParticleSystem.lua). So when it asks how many there are, each layer gets a copy for every kind of rain
-- here, and the rain takes the copy in place of the game's own. count, wide, long, alpha: percent of the game's numbers.
-- "rainamount" is a percent of the kind's own number of drops (0: none, see layers()). "raindrops": "darker" grays the
-- drops and lets more of the city through them, more the farther off the layer is, as real rain turns to haze;
-- "original" is the game's own (the option calls it Default), "mod" the brighter drops of the kinds above.
local set_drops
do
	local wrap_drops
	local DROPS = {
		light = { count = 100, wide = 45, long = 100, alpha = 150 },
		rain = { count = 220, wide = 60, long = 140, alpha = 200 },
		heavy = { count = 380, wide = 60, long = 180, alpha = 210 },
		storm = { count = 500, wide = 65, long = 215, alpha = 230 },
	}
	local LAYERS = { RainNearLocal = true, RainNear = true, RainMiddle = true }
	local GAME_DROPS = { count = 100, wide = 100, long = 100, alpha = 100 }
	local BRIGHT = { count = 100, wide = 100, long = 100, alpha = 200 }	-- "mod" in the game's own weather
	local DIMMED = { count = 100, wide = 100, long = 100, alpha = 175 }	-- "darker" there: the game's drops are faint already
	local AMOUNTS = { 25, 50, 75, 100, 125, 150, 200 }	-- the steps of "rainamount", without 0
	local FAINT = { RainNearLocal = 45, RainNear = 40, RainMiddle = 32 }	-- "darker": percent of a drop's strength,
	local GRAY = { 150, 160, 176 }	-- and its color (the drops are white, and a transparent white still shines at night)
	local drops_now, look_now, amount_now, known = "game", "original", 100, false
	local function changed(value, percent) return type(value) == "number" and Max(value * percent / 100, 1) or value end
	-- the copy a layer takes for a kind of rain, a look and an amount; false: the game's own will do
	local function copy_name(layer, kind, look, amount)
		if kind == "game" and look == "original" and amount == 100 then return false end
		return "T4" .. layer .. "_" .. kind .. "_" .. look .. "_" .. amount
	end
	local function add_copy(system, name, shape, count, strength, color)
		local copy = { name = name }
		for i = 1, #system do
			local part, own = system[i], {}
			for k, v in pairs(part) do own[k] = v end
			if own.max_live_count then
				own.max_live_count, own.parts_per_sec = changed(own.max_live_count, count), changed(own.parts_per_sec, count)
				local function solid(a) return Max(Min(changed(a, shape.alpha), 255) * strength / 100, 1) end
				own.alpha = { from = solid(part.alpha.from), to = solid(part.alpha.to) }
			elseif own.start_size2_max then
				for _, field in ipairs{ "start_size_min", "start_size_max", "end_size" } do own[field] = changed(own[field], shape.wide) end
				for _, field in ipairs{ "start_size2_min", "start_size2_max", "end_size2" } do own[field] = changed(own[field], shape.long) end
			end
			copy[i] = (rawget(_G, part.class) or g_Classes[part.class]):new(own)
		end
		if color then
			local ink = RGB(color[1], color[2], color[3])
			copy[#copy + 1] = (rawget(_G, "ParticleBehaviorColorize") or g_Classes.ParticleBehaviorColorize):new{
				active = true, behavior_type = "Colorize", bins = { "A" }, mask = {}, override_props = {}, stored_values = {},
				start_color_min = ink, start_color_max = ink, mid_color = ink, end_color = ink, middle_pos = 1000,
				randomize_period = 0, time_period = 0, time_start = 0, time_stop = -1000, world_space = false,
			}
		end
		ParticleSystem:new(copy)
	end
	local function add_kinds()
		local systems = DataInstances.ParticleSystem
		for layer in pairs(LAYERS) do
			local system = systems[layer]
			for _, kind in ipairs{ "game", "light", "rain", "heavy", "storm" } do
				local want = DROPS[kind] or GAME_DROPS
				for _, look in ipairs{ "mod", "darker", "original" } do
					local shape = look == "original" and GAME_DROPS or DROPS[kind] or look == "mod" and BRIGHT or look == "darker" and DIMMED or GAME_DROPS
					for _, amount in ipairs(AMOUNTS) do
						local name = copy_name(layer, kind, look, amount)
						if system and name and not rawget(systems, name) then
							add_copy(system, name, shape, want.count * amount / 100,
								look == "darker" and FAINT[layer] or 100, look == "darker" and GRAY)
						end
					end
				end
			end
		end
		known = true
	end
	-- the drops that are there go; the rain puts up new ones at its next step
	local function clear_drops()
		local rain = rawget(_G, "DayNightCycle") and DayNightCycle.rain
		for i = 3, 5 do
			local drops = rain and rain.particles and rain.particles[i]
			if drops then
				if IsValid(drops) then DoneObject(drops) end
				rain.particles[i] = false
			end
		end
	end
	function set_drops(kind)
		local look, amount = T4RulesGet("raindrops"), T4RulesGet("rainamount")
		if kind == drops_now and look == look_now and amount == amount_now then return end
		drops_now, look_now, amount_now = kind, look, amount
		clear_drops()
	end
	-- (The game's own files define both again after this one has run, so this is called whenever a set of files is done.)
	function wrap_drops()
		for name, wrapper in pairs{
			ParticleSystemGetCount = function(own) return function(...)
				local ok, err = pcall(add_kinds)
				if not ok then failed("raindrops", err) end
				return own(...)
			end end,
			PlaceParticles = function(own) return function(name, ...)
				if known and LAYERS[name] and amount_now ~= 0 then name = copy_name(name, drops_now, look_now, amount_now) or name end
				return own(name, ...)
			end end,
		} do
			local own = rawget(_G, name)
			if own and own ~= G["our_" .. name] then
				G["our_" .. name] = wrapper(own)
				rawset(_G, name, G["our_" .. name])
			end
		end
	end
	OnMsg.ClassesGenerate, OnMsg.ClassesBuilt, OnMsg.Autorun = wrap_drops, wrap_drops, wrap_drops
	function OnMsg.Presave()	-- (none of ours in a save)
		if drops_now ~= "game" or look_now ~= "original" or amount_now ~= 100 then pcall(clear_drops) end
	end
	G.set_drops, G.drops = set_drops, DROPS	-- (for the test scripts)
	wrap_drops()
end

-- Which of the game's five layers are there: mist 1, rings on the water 2, the three of drops 4, 8 and 16.
local ALL_LAYERS, NO_DROPS = 127, 3
local function layers() return (T4RulesGet("rainshow") == "nodrops" or T4RulesGet("rainamount") == 0) and NO_DROPS or ALL_LAYERS end
function OnMsg.Presave()	-- (a save must not keep it: without this file there would never be drops again)
	local cycle = rawget(_G, "DayNightCycle")
	if cycle and cycle.rain and cycle.rain.control == NO_DROPS then cycle.rain.control = ALL_LAYERS end
end

local function rain_sound(cycle, wanted)
	if IsPaused() then V.last = RealTime() return end	-- the game holds its sounds in a pause; a new one would start on top of them
	local now = RealTime()
	V.clock, V.last = V.clock + Clamp(now - V.last, 0, 500), now
	if V.channel and not IsChannelPlaying(V.channel) then V.channel = false end
	if not wanted then
		if V.channel then FadeChannelVolume(V.channel, 0, RAIN_FADE, true) end
		if V.channel and cycle.rain.music_channel == V.channel then cycle.rain.music_channel = nil end
		V.channel = false
		return
	end
	if V.channel and V.clock < V.next or not V.channel and V.clock < (V.again or 0) then return end
	V.n = (V.n + 1 + AsyncRand(4)) % 5	-- never the same recording twice in a row
	local file = "Sounds/Particles/Rain_" .. V.n + 1 .. ".wav"
	local ok, long = pcall(GetSoundLength, file)
	if not ok or type(long) ~= "number" or long < 5000 then long = 15000 end
	local channel = PlaySampleAsync(file, "Rain")
	if type(channel) ~= "number" or channel == -1 then	-- (all channels taken: again in three seconds)
		V.failed, V.next, V.again = V.failed + 1, V.clock + 3000, V.clock + 3000
		if V.failed == 3 then failed("rain", "its sound cannot be played; the game's own is used") end
		return
	end
	V.failed = 0
	SetChannelVolume(channel, 0)
	FadeChannelVolume(channel, rain_rule() ~= "game" and Clamp(rain_level(), 0, 100) or 100, RAIN_FADE, false)
	if V.channel then FadeChannelVolume(V.channel, 0, RAIN_FADE, true) end
	-- the game's routine starts a recording whenever its own channel is silent: it gets ours to look at
	local games = cycle.rain.music_channel
	if games and games ~= V.channel and IsChannelPlaying(games) then FadeChannelVolume(games, 0, RAIN_FADE, true) end
	if cycle.rain.thread then cycle.rain.music_channel = channel end
	V.channel, V.next = channel, V.clock + long - RAIN_FADE - 300
end

local function rain_look()	-- ten times a second
	local cycle, d = DayNightCycle, game_data()
	local rain, show, goes_on = cycle.rain, T4RulesGet("rainshow"), rain_goes_on(cycle)
	local w, level = weather(), rain_level()
	if goes_on then
		if not rain.started or show ~= "sound" and rain.thread and (rain.fade_end_value or 0) > 0 and rain.fade_end_value ~= level then cycle:RainFadeIn(level) end
		d.rain = true
	elseif d.rain then	-- ours, and not wanted any more
		d.rain = nil
		if rain.started then cycle:RainFadeOut() end
	elseif w and rain.started and not event_sky(cycle) then	-- the game's own rainy hour, in weather that is always dry
		cycle:RainFadeOut()
	end
	if (rain.control == NO_DROPS or layers() == NO_DROPS) and rain.control ~= layers() and rain.control ~= 0 then rain.control = layers() end
	if goes_on and w.slant and type(rain.offset_end_value) == "number" and abs(rain.offset_end_value) < w.slant then
		rain.offset_end_value = rain.offset_end_value < 0 and -w.slant or w.slant
	end
	local falls = rain.thread and (rain.fade_end_value or 0) > 0
	if rain.started and falls and show == "sound" then	-- the drops go, the rain stays
		G.rain_out(cycle)
		rain.started, rain.stop_time = true, false
	elseif rain.started and not falls and show ~= "sound" then
		G.rain_in(cycle, goes_on and level or 100)
	end
	-- Lightning asks whether the sky is still the one the rain began under. In a rain that outlasts the sky it is told
	-- about the new one, once the change of light is over (an hour of the day when the day passes by itself).
	if V.sky ~= cycle.current then V.sky, V.sky_since, V.sky_from = cycle.current, RealTime(), GameTime() end
	if rain.started and rain.thunder_prev_lm ~= cycle.current then
		local held = cycle:GetForcedLightmodel()
		local change = held and 2000 or cycle.transition_interval or 22500
		if (held and held.id == SOURCE or not held and goes_on) and RealTime() - V.sky_since > 4000 and GameTime() - V.sky_from > change + 1000 then
			rain.thunder_on, rain.thunder_prev_lm = false, cycle.current
		end
	end
	rain_sound(cycle, rain_is_ours() and rain.started and show ~= "picture")
end

local function watch_rain()
	if V.thread and IsValidThread(V.thread) then return end
	V.thread = CreateRealTimeThread(function()
		while playing() and not V.stopped and (rain_is_ours() or V.channel or game_data().rain) do
			local ok, err = pcall(rain_look)
			if not ok then
				failed("rain", err)
				V.errors = (V.errors or 0) + 1
				if V.errors >= 3 then V.stopped = true end	-- the game's own rain until the next start
			end
			Sleep(100)
		end
		if V.channel then pcall(StopChannel, V.channel) end
		V.channel, V.thread = false, nil
	end)
end

local function rain_chosen()
	hold_sky()
	local w = weather()
	if rawget(_G, "g_T4GFX") then
		g_T4GFX.thunder_silent = T4RulesGet("rainshow") == "picture"
		g_T4GFX.storm = w and w.thunder or false	-- (seconds between bursts)
	end
	local ok, err = pcall(set_drops, w and w.drops or "game")
	if not ok then failed("raindrops", err) end
	watch_rain()
	if DayNightCycle.rain and DayNightCycle.rain.control == NO_DROPS then DayNightCycle.rain.control = layers() end
	if G.light_again then G.light_again() end
end

-- (at Autorun, where t4gfx.lua takes hold of the same class)
local function wrap_rain()
	local C = rawget(_G, "g_Classes") and g_Classes.DayNightCycleClass
	if type(C) == "table" and C.RainFadeIn and C.RainFadeOut and not rawget(C, "T4RulesRain") then
		local rain_in, rain_out = C.RainFadeIn, C.RainFadeOut
		C.T4RulesRain = true
		G.rain_in, G.rain_out = rain_in, rain_out
		C.RainFadeIn = function(self, ...)
			if not V.stopped and playing() and self == DayNightCycle then
				if event_sky(self) then game_data().rain = nil end	-- the disaster's own rain: it ends when the disaster says so
				if T4RulesGet("rainshow") == "sound" then
					self.rain.started, self.rain.stop_time = true, false
					watch_rain()
					return
				end
				if rain_is_ours() then watch_rain() end
			end
			return rain_in(self, ...)
		end
		C.RainFadeOut = function(self, ...)
			if not V.stopped and playing() and self == DayNightCycle and rain_goes_on(self) then return end
			return rain_out(self, ...)
		end
	end
	local set = rawget(_G, "SetChannelVolume")
	if type(set) == "function" and set ~= G.volume_set then
		G.volume_set = function(channel, volume, ...)
			local cycle = rawget(_G, "DayNightCycle")
			if channel and cycle and cycle.rain and channel == cycle.rain.music_channel and not V.stopped and rain_is_ours() then
				if channel == V.channel then return end	-- (its volume is ours to move)
				volume = 0
			end
			return set(channel, volume, ...)
		end
		rawset(_G, "SetChannelVolume", G.volume_set)
	end
end

-- Ready-made weather: each sets the sky, the rain and what there is of it. 
local SCENES = {
	morningrain = { sky = "h8", weather = "rain", rainshow = "both", text = "Always morning, always raining." },
	season = { sky = "h12", weather = "rain", rainshow = "both", text = "Always cloudy, always raining." },
	rainday = { sky = "game", weather = "rain", rainshow = "both", text = "Always raining, but the time of day still changes." },
	nightrain = { sky = "h0", weather = "rain", rainshow = "both", text = "Always night, always raining." },
	sound = { sky = "game", weather = "rain", rainshow = "sound", text = "The sound of rain, with the normal weather." },
	morning = { sky = "h8", weather = "clear", rainshow = "both", text = "Always morning, no rain." },
	day = { sky = "h12", weather = "clear", rainshow = "both", text = "Always daytime, no rain." },
	sunset = { sky = "h18", weather = "clear", rainshow = "both", text = "Always sunset, no rain." },
	night = { sky = "h0", weather = "clear", rainshow = "both", text = "Always night, no rain." },
}
local SCENE_PARTS = { "sky", "weather", "rainshow" }
G.scenes = SCENES	-- (for the tests)
local function scene_now()
	local sky, kind, show = T4RulesGet("sky"), T4RulesGet("weather"), T4RulesGet("rainshow")
	if sky == "game" and kind == "game" and show == "both" then return "game" end
	for id, scene in pairs(SCENES) do
		if scene.sky == sky and scene.weather == kind and scene.rainshow == show then return id end
	end
	return "own"
end

---------------------------------------------------------------------------------------------------
-- Nights. The game has a night sky (the volcano and the missions use it), but its days go from sunset straight to
-- morning. This rule gives the night a share of every day, in percent. A day is one of the game's four lists of skies,
-- 19 to 24 hours of 22.5 seconds each at normal speed, and one sky takes an hour to turn into the next
-- (Classes/DayNightCycle.lua). Those lists and the game's clock stay as they are, so rain, seasons and years do not move:
-- only the sky that is shown is ours (day_plan). A city saved at night is therefore an ordinary save: without this file
-- the game's own sky comes back with its next change. In the save (game_data()): sky_clock = how far the present part of
-- the day has come, sky_shown = the sky we showed last; a sky that is neither ours nor the hour's was set by somebody
-- else, and is left alone until the game's next change.

local function sky_kind(name) return type(name) == "string" and (string.gsub(name, "%(.+%)", "")) or false end
local function night_share() local v = T4RulesGet("nightfall") return type(v) == "number" and v or 0 end
local function nights_on() return night_share() > 0 and playing() and G.set_sky and true or false end
local function free_sky(cycle) return cycle.enabled and #cycle.forced == 0 end

-- One of the game's days with a night that takes "share" percent of it, as a list of { sky, from, to } in milliseconds
-- since the day began. The night lies around the end of the day: from late in the sunset until some time after the
-- morning should have come. Whatever is left of the day begins with a morning and ends with a sunset, except in the
-- hours the game keeps for rain (if there are five hours of light or more), and no sky is shorter than the hour it takes to appear.
local function day_plan(slices, share, hour)
	local long = 0
	for i = 1, #slices do long = long + slices[i].duration end
	if share >= 100 then return { { "Night", 0, long } } end
	if share <= 0 then share = 0 end
	local night = long / 100 * share
	local evening = share > 0 and Max(3 * hour / 2, night / 5 * 2) or 0	-- the part of it before the game's day is over
	local first, last = Max(night - evening, 0), long - evening	-- it is light in between
	local light = last - first
	local edge = light < 3 * hour and light / 2 or Clamp(light / 4, hour, 2 * hour)	-- how long the morning and the sunset are at least
	if share == 0 then edge = 0 end

	local cuts, at = { first, first + edge, last - edge, last }, 0
	for i = 1, #slices do
		at = at + slices[i].duration
		if at > first and at < last then cuts[#cuts + 1] = at end
	end
	table.sort(cuts)
	local plan = {}
	local function join(i)	-- the same sky twice in a row is one
		if plan[i] and plan[i + 1] and plan[i][1] == plan[i + 1][1] then plan[i][3] = plan[i + 1][3] table.remove(plan, i + 1) end
	end
	for c = 1, #cuts - 1 do
		local from, to = cuts[c], cuts[c + 1]
		if to > from then
			local slice, start = 1, 0
			while slice < #slices and start + slices[slice].duration <= from do start = start + slices[slice].duration slice = slice + 1 end
			local sky = slices[slice].lightmodel
			if share > 0 and (light < 5 * hour or not slices[slice].rain) then
				if light < 2 * hour or from >= last - edge then sky = "Sunset" elseif from < first + edge then sky = "Morning" end
			end
			plan[#plan + 1] = { sky, from, to }
			join(#plan - 1)
		end
	end
	local i = 1
	while share > 0 and #plan > 1 and i <= #plan do	-- too short to be seen: its neighbor takes the time
		local part = plan[i]
		if part[3] - part[2] < hour then
			if plan[i + 1] then plan[i + 1][2] = part[2] else plan[i - 1][3] = part[3] end
			table.remove(plan, i)
			join(i - 1)
			i = 1
		else
			i = i + 1
		end
	end
	if first > 0 then table.insert(plan, 1, { "Night", 0, first }) end
	if last < long then plan[#plan + 1] = { "Night", last, long } end
	return plan
end
G.day_plan = day_plan	-- (for the tests)

-- How far the present part of the game's day has come, in milliseconds. The game does not keep that itself. A disaster
-- or a sky the player holds stops its day, and afterwards it waits for the whole part again, less the hour of change:
-- "from" is where we were, "left" how long it will still take (false while it stands).
local function sky_clock(cycle)
	local d, long = game_data(), cycle.Days[cycle.day][cycle.tod].duration
	local clock = d.sky_clock
	if type(clock) ~= "table" or clock.day ~= cycle.day or clock.tod ~= cycle.tod or GameTime() < clock.at then
		clock = { day = cycle.day, tod = cycle.tod, at = GameTime(), from = 0, left = cycle.enabled and long or false }
		d.sky_clock = clock
	end
	if not clock.left then return clock.from, clock, long end
	if clock.left <= 0 then return long, clock, long end
	-- (in tenths of a second: the numbers of this game end at two billion)
	return Min(long, clock.from + (long - clock.from) / 100 * (Min(GameTime() - clock.at, clock.left) / 100) / Max(clock.left / 100, 1) * 100), clock, long
end

-- The sky this moment should have.
local plan_now = {}	-- (the last plan made, and what for)
local function planned_sky(cycle)
	local slices, at = cycle.Days[cycle.day], sky_clock(cycle)
	for i = 1, cycle.tod - 1 do at = at + slices[i].duration end
	local share = night_share()
	if plan_now.slices ~= slices or plan_now.share ~= share then
		plan_now = { slices = slices, share = share, plan = day_plan(slices, share, cycle.transition_interval) }
	end
	local plan = plan_now.plan
	local sky = plan[#plan][1]
	for i = 1, #plan do
		if at < plan[i][3] then sky = plan[i][1] break end
	end
	local set = rawget(_G, "mapdata") and mapdata.LightmodelSet	-- (some islands have their own mornings: "Morning(desi)")
	if set and set ~= "" and DataInstances.Lightmodel[sky .. "(" .. set .. ")"] then sky = sky .. "(" .. set .. ")" end
	return sky
end

local function night_step(time)
	local cycle, d = DayNightCycle, game_data()
	if not free_sky(cycle) then return end	-- (a disaster, a mission, or the sky the player holds)
	if d.sky_shown and cycle.current ~= d.sky_shown then return end
	local sky = planned_sky(cycle)
	d.sky_shown, d.night = sky, nil	-- (night: from versions before the percentages)
	if cycle.current ~= sky then G.set_sky(cycle, sky, time or cycle.transition_interval) end
end
G.night_step = night_step	-- (for the tests)

-- No nights any more: the sky of the hour comes back.
local function no_more_nights()
	local cycle, d = DayNightCycle, game_data()
	local shown = d.sky_shown or type(d.night) == "table" and d.night.on and "Night"
	d.sky_shown, d.night = nil, nil
	if not (shown and G.set_sky) then return end
	local by_day = cycle:GetLightmodel()
	if not free_sky(cycle) then
		if cycle.lm_before_force == shown then cycle.lm_before_force = by_day end
	elseif cycle.current == shown and shown ~= by_day then
		G.set_sky(cycle, by_day, soon())
	end
end

local function nights_chosen()
	if not nights_on() then
		if playing() then no_more_nights() end
		return
	end
	night_step(soon())	-- what was picked is seen at once
	if G.night_thread and IsValidThread(G.night_thread) then return end
	G.night_thread = CreateRealTimeThread(function()
		while nights_on() do
			local ok, err = pcall(night_step)
			if not ok then failed("nights", err) break end
			Sleep(250)
		end
		G.night_thread = false
	end)
end

-- The look "Night" asks for a sky picture that is in none of the game's packs ("sky/desert_night"), so at night the sky of
-- the evening stays. There is one: Night_sky in Packs/dirs/Sky.hpk, which nothing in the game asks for.
local MISSING_SKY, NIGHT_SKY = "sky/desert_night", "sky/night_sky"
local function night_sky()
	local instead	-- (looked up when it is first asked for: the packs are not all open yet when the game starts)
	for _, name in ipairs{ "SkyboxPrefetchStart", "SetSkybox" } do
		local own = rawget(_G, name)
		if own and G["own_" .. name] == nil then
			G["own_" .. name] = own
			rawset(_G, name, function(sky, ...)	-- (exactly what came goes on: one empty value more, and SkyboxPrefetchStart loads nothing, the sky is black)
				if name == "SetSkybox" then G.sky_there = sky end
				if sky ~= MISSING_SKY then return own(sky, ...) end
				if instead == nil then instead = not io.exists(MISSING_SKY .. ".dds") and io.exists(NIGHT_SKY .. ".dds") and NIGHT_SKY or MISSING_SKY end
				return own(instead, ...)
			end)
		end
	end
end

local function wrap_sky()
	local C = rawget(_G, "g_Classes") and g_Classes.DayNightCycleClass
	if type(C) ~= "table" or not C.SetLightmodel or not C.Enable or rawget(C, "T4RulesSky") then return end
	local set, enable = C.SetLightmodel, C.Enable
	C.T4RulesSky = true
	G.set_sky = set
	local function ours(cycle) return cycle == rawget(_G, "DayNightCycle") and playing() end
	C.SetLightmodel = function(self, model, time, ...)
		-- the next part of the day asks for its sky (Tick); everybody else gets what they ask for
		if time == self.transition_interval and ours(self) and free_sky(self) then
			local ok, sky = pcall(function()
				local d = game_data()
				d.sky_clock, d.sky_shown = nil, nil
				sky_clock(self)
				if not nights_on() then return model end
				d.sky_shown = planned_sky(self)
				return d.sky_shown
			end)
			if not ok then
				failed("nights", sky)
			elseif sky ~= model then
				if sky == self.current then return end
				model = sky
			elseif sky == self.current and nights_on() then
				return	-- (it came earlier already)
			end
		end
		return set(self, model, time, ...)
	end
	C.Enable = function(self, on, ...)	-- the game's day stands still, or goes on
		if ours(self) then
			local ok, err = pcall(function()
				local gone, clock, long = sky_clock(self)
				clock.at, clock.from, clock.left = GameTime(), gone, on and Max(long - self.transition_interval, 0) or false
			end)
			if not ok then failed("nights", err) end
		end
		return enable(self, on, ...)
	end
end

---------------------------------------------------------------------------------------------------
-- the rules

-- The steps of a rule in percent: the game's own first, then from the lowest to the highest.
local function percent_steps(...)
	local steps = { { 100, "100%" } }
	for _, v in ipairs{ ... } do steps[#steps + 1] = { v, v .. "%" } end
	return steps
end
local function cost_steps() return percent_steps(0, 25, 50, 75, 125, 150, 200, 300) end

-- A percentage as the game's modifier: the change in percent. "0%" is set far below -100 so that the game's own
-- surcharges, which are added to it, cannot bring a price back.
local function change(percent)
	return percent <= 0 and -1000 or percent - 100
end

local function building_classes()
	local list = {}
	for name, class in pairs(g_Classes) do
		local ancestors = type(class) == "table" and rawget(class, "__ancestors")
		if type(ancestors) == "table" and ancestors.Building then list[#list + 1] = name end
	end
	table.sort(list)
	return list
end

local set_songs	-- (written further down)

local GAME_FASTEST = 4000	-- const.GameSpeeds[4] as the game ships it
local GAME_CLIMB, GAME_TILT = 1800, 1200	-- const.RoadMaxSlopeAngle and RoadMaxTiltAngle, in sixtieths of a degree
local SLOPES = { bit = { GAME_CLIMB, 1500 }, steeper = { 2100, 1800 }, steep = { 2700, 2700 }, any = { 5340, 5340 } }	-- 30/25, 35/30, 45/45 and 89/89 degrees
-- Where you can build: each of these opens the closed land, and allows this many times the game's own height
-- difference under a building the player places. The game's is 6 m between the highest and the lowest point (12 m
-- for the largest buildings). Of 600 places tried on DoroDoro a house could stand on 201 under the game's rule and
-- on 257, 414 and 503 with these; no limit at all gave 504. Without the closed land opened, the slopes alone gave 217.
local GROUND = { more = 1, much = 2, all = 4 }
local LAND_DIR = "AppData/megamod/"	-- t4cursor.lua's folder; the empty mask is written there
local GRID = { finer = 100, free = 10 }	-- the invisible grid a building snaps to, in centimetres; the game's is 300
local GAME_ZOOM = 7500		-- hr.RTSCamera.MaxZoom as the game ships it (Game/config/config.lua)

-- The player's own building tool is one table, "construction"; what scripts place (shacks, the tenements of a new
-- island, the test "would it fit here?") goes through others. All of them look up their routines in the table
-- behind them (building_construction), so a routine put into "construction" itself changes the player's tool and
-- nothing else. Never in the tutorial or an online challenge.
local function placing(id)
	local game = rawget(_G, "GameType")
	if game == "Tutorial" or game == "ChallengeOnline" then return "game" end
	return T4RulesGet(id)
end
local function game_routine(tool, name) return getmetatable(tool).__index[name] end

-- GetObstructObjects asks the engine for the height a building would stand at. The engine looks up
-- const.PlaceMaxHeightDiversionPer.<class> each time it is asked, so the larger number is there for that one
-- question only. (The extra building time for rough ground is worked out from the game's own number.)
local function judge_ground(self, ...)
	local game = game_routine(self, "GetObstructObjects")
	local per, name, times = const.PlaceMaxHeightDiversionPer, self.class and self.class.class, GROUND[placing("ground")]
	if not times or type(per) ~= "table" or type(name) ~= "string" then return game(self, ...) end
	local was = per[name]
	per[name] = (was or const.PlaceMaxHeightDiversion) * times
	local ok, found = pcall(game, self, ...)
	per[name] = was
	if ok then return found end
	failed("where you may build", found)
	return game(self, ...)
end

-- The closed land is a mask the engine keeps apart from the ground itself; every map has its own as a file
-- (impassable.grid) and a saved game holds the one in use. An empty one is made from the first 24 bytes of the one in
-- use (a mark, width, height, then the blocks across, the blocks down and their size) and one zero for each block.
-- The land is closed again by loading the map's own file. Steep rock and water stay closed to walkers either way:
-- the engine works that out from the ground (RebuildPassability, about half a second).
local function closed_land_file()
	local file = GetMap() .. "impassable.grid"
	return io.exists(file) and file
end
local function use_mask(file)
	terrain.LoadForcedImpassableMap(file)
	terrain.CreateImpassableGuardingArea()	-- the closed strip along the edge of the map, as after every load
	terrain.RebuildPassability()
end
local function int32(s, at)
	local a, b, c, d = string.byte(s, at, at + 3)
	return a + b * 256 + c * 65536 + d * 16777216
end
-- With the map's own mask in force: does something the player built stand on closed land? Its doors would be shut and
-- its people cut off. (What the map came with was made at time 0.)
local function built_on_closed_land()
	local function closed(at) return at and terrain.IsForcedImpassable(at) end
	local list = GetObjects{ class = "Building" }
	for i = 1, #list do
		local b = list[i]
		if (b.creation_time or 0) > 0 then
			if closed(b:GetPos()) then return true end
			for k = 1, #(b.entrances or "") do
				local way = b.entrances[k].waypoints
				if way and #way > 0 and closed(b:GetSpotPos(way[#way])) then return true end
			end
		end
	end
	list = rawget(_G, "ClassBuildingsLists") and ClassBuildingsLists.Scaffolding or {}	-- building sites
	for i = 1, #list do if closed(list[i]:GetPos()) then return true end end
	return false
end
-- error() does not stop anything in this game: it prints, and the next line runs. This does stop, up to the next pcall.
local function give_up(why)
	print("[T4RULES] " .. why)
	local nothing
	return nothing.here
end
-- an empty mask for the map being played, written anew each time (the file of another map would have another size)
local function empty_mask_file()
	pcall(io.createpath, LAND_DIR)
	local name = LAND_DIR .. "open-land.grid"
	terrain.SaveForcedImpassableMap(name)
	local f = io.open(name, "rb")
	local head = f and f:read(24)
	if f then f:close() end
	if type(head) ~= "string" or #head < 24 or string.sub(head, 1, 4) ~= "rgrt" then give_up("closed land: the map's file is not understood") end
	local across, down = int32(head, 13), int32(head, 17)
	if across < 1 or down < 1 or across * int32(head, 21) ~= int32(head, 5) or down * int32(head, 21) ~= int32(head, 9) then
		give_up("closed land: the size in the map's file is not understood")
	end
	f = io.open(name, "wb")
	f:write(head .. string.rep("\0", across * down * 4))
	f:close()
	return name
end
local function open_land(open)
	local d = game_data()
	local own = closed_land_file()
	if not own or (d.land and true or false) == open then	-- (no file: no way back, so leave the land as it is)
		if open then d.land_kept = nil end
		return
	end
	if not open and d.land_kept and G.loading then return end	-- looked at when it was chosen; not again at every load
	local name = empty_mask_file()
	if open then
		use_mask(name)
		d.land, d.land_kept = true, nil
	else
		use_mask(own)
		local ok, stands = pcall(built_on_closed_land)
		if not ok then failed("closed land", stands) end
		if not ok or stands then	-- this city keeps its land open; the slopes are the game's again
			use_mask(name)
			d.land_kept = true
		else
			d.land, d.land_kept = nil, nil
		end
	end
end

-- Turning. The game turns a small building by 45 degrees and a large one by 15, always to a multiple of that, and it
-- counts in whole degrees. Half of 45 is not one, so here a full circle is divided into places (16 for a small
-- building) and the place is counted instead: 0, 22, 45, 67, 90. Every second place is the game's own, and two
-- buildings a quarter turn apart are exactly that.
local FINE_TURN = 5
local function turn_places(self)
	local rule, step = placing("turning"), game_routine(self, "GetRotationStep")(self, self.class)
	if type(step) ~= "number" or step < 1 or step > 180 then return end
	if rule == "double" then return 360 / step * 2 elseif rule == "fine" then return 360 / Min(step, FINE_TURN) end
end
-- With a step of one degree the game's routine goes exactly where it is sent, and the tool does not fall back to a
-- multiple of 45 when it is picked up again.
local function turn_step(self, ...)
	if self.class and turn_places(self) then return 1 end
	return game_routine(self, "GetRotationStep")(self, ...)
end
local function turn(self, steps, ...)
	local game, was = game_routine(self, "StepRotate"), self.last_angle
	local places = type(steps) == "number" and type(was) == "number" and self.class and turn_places(self)
	if not places then return game(self, steps, ...) end
	local place = (was * places + 180) / 360 + steps
	while place < 0 do place = place + places end
	while place >= places do place = place - places end
	self.last_angle = place * 360 / places - steps	-- (the game adds the steps, of one degree each)
	local done = game(self, steps, ...)
	if not done then self.last_angle = was end
	return done
end

-- Building colors. Every object on the map has a tint, its "color modifier": 100, 100, 100 is the picture as it was painted.
-- Each home or public building draws a number at random when it is first seen and keeps it (the save holds the number,
-- never the tint: tints are off while a save is written, so a game without the mod shows its own colors). Only what has no
-- tint of its own is painted, and only our tints are taken off again (a building that sinks into the ground is darkened by
-- the game, cars and people have their own).
-- Apartments: with Setup's "Painted apartments" part their materials have a color mask, the kind the game's cars have, so
-- the tint lands on the wall bands only and windows and roof stay. Without it they are left as they are: a tint over a
-- whole apartment block looked like an Easter egg.
local paint_chosen
do
	local PLAIN = { 100, 100, 100 }
	local function T3(r, g, b) return RGBA(r, g, b, 0) end	-- (as the engine gives them back: RGB() would say 255 for the fourth)
	-- whole buildings: cream, rose, sky blue, sage, butter, terracotta, plain, sea green, lilac
	local COLORS = { { 115, 101, 76 }, { 118, 91, 84 }, { 81, 98, 115 }, { 90, 105, 87 }, { 116, 105, 74 }, { 121, 85, 69 }, PLAIN, { 82, 104, 103 }, { 106, 92, 105 } }
	-- apartment walls (over a light gray): terracotta, blue, sage, ochre, rose, teal, plum, sand
	local STRIPES = { { 104, 66, 52 }, { 62, 80, 108 }, { 74, 94, 66 }, { 122, 96, 52 }, { 118, 76, 72 }, { 56, 92, 92 }, { 94, 74, 98 }, { 116, 104, 82 } }
	-- how much of the color, in percent: the walls of blocks and houses are pale, those of public buildings have colors already
	local KINDS = { { "Tenement", 90 }, { "Condominium", 100 }, { "CondominiumModern", 100 }, { "House", 80 },
		{ "CountryHouse", 80 }, { "Bungalow", 80 }, { "Conventilo", 80 }, { "LuxuryHouse", 60 }, { "BeachVilla", 60 },
		{ "GradeSchool", 65 }, { "HighSchool", 65 }, { "College", 65 }, { "SportsComplex", 55 }, { "Palace", 45 }, { "Presidency", 45 }, { "Ziggurat", 55 },
		{ "HealthClinic", 55 }, { "Hospital", 55 }, { "Supermarket", 55 }, { "Marketplace", 55 } }
	local BLOCKS = { Tenement = true }	-- with the apartments: the gray blocks
	local share_of, ours, neutral, hold, masked = {}, {}, false, false, nil
	local function share(class)	-- { percent, the kind's name } or false
		local v = share_of[class]
		if v == nil then
			v = false
			for _, kind in ipairs(KINDS) do
				if class == kind[1] or g_Classes[class] and g_Classes[class]:IsKindOf(kind[1]) then v = { kind[2], kind[1] } break end
			end
			share_of[class] = v
		end
		return v
	end
	local function has_masks()
		if masked == nil then
			local ok, p = pcall(function() return GetMaterialProperties("Structures/Apartment_02/idle.mtl.xml", 0) end)
			masked = ok and type(p) == "table" and tostring(p.Colorization):find("743400", 1, true) and true or false
		end
		return masked
	end
	local function entity_of(o)
		local ok, e = pcall(o.GetEntity, o)
		return ok and type(e) == "string" and e or ""
	end
	-- "stripes", a percent of a whole-building color, or nothing
	local function look_of(bld)
		local mode = T4RulesGet("paint")
		if mode ~= "blocks" and mode ~= "all" then return end
		if entity_of(bld):find("^Apartment_0%d$") then return has_masks() and "stripes" or nil end
		local v = share(bld.class)
		if v and (mode == "all" or BLOCKS[v[2]]) then return v[1] end
	end
	local function list_of(look) return look == "stripes" and STRIPES or COLORS end
	local function percents(bld, look)	-- red, green, blue of the building's own color
		local list = list_of(look)
		if type(rawget(bld, "T4Color")) ~= "number" then bld.T4Color = 1 + AsyncRand(720) end	-- (720: fair for both lists; rawget: the game reports a plain read of a field not set yet)
		local c = list[(bld.T4Color - 1) % #list + 1]
		local part = look == "stripes" and 100 or look
		return 100 + (c[1] - 100) * part / 100, 100 + (c[2] - 100) * part / 100, 100 + (c[3] - 100) * part / 100
	end
	local function color_of(bld, look) return T3(percents(bld, look)) end
	-- A selected building is lit up by giving it a brighter gray instead of its color. A painted one gets its color,
	-- brighter: without this the paint seems to go when the building is clicked, and Repaint to do nothing.
	local function lit(bld, gray, on)
		local s, s2, s3 = GetRGB(gray)
		if not on or hold or s ~= s2 or s ~= s3 then return gray end	-- (a damaged one is lit its own way)
		local look = bld:IsKindOf("Building") and look_of(bld)
		if not look then return gray end
		local r, g, b = percents(bld, look)
		return RGB(Min(255, r * s / 100), Min(255, g * s / 100), Min(255, b * s / 100))
	end
	local function hook_selection()
		if G.selection_color or not rawget(_G, "GetSelectionColor") then return end
		G.selection_color = GetSelectionColor
		rawset(_G, "GetSelectionColor", function(obj)
			local gray = G.selection_color(obj)
			local v = T4RulesGet("paint")
			local ok, c = pcall(lit, obj, gray, (v == "blocks" or v == "all") and playing())
			return ok and c or gray
		end)
	end
	-- the building and what is fixed to it; of a striped block only the parts that have the mask take a color
	local function tint(o, want, striped, root)
		if o:IsKindOf("ParSystem") or o:IsKindOf("Unit") or o:IsKindOf("Light") then return end
		local now, here = o:GetColorModifier(), want
		-- (the game gives all parts one color after a building was lit up: a part without the mask goes back to plain)
		if striped and not root and not entity_of(o):find("^Apartment_0%d_Upgrade") then here = neutral end
		if now ~= here and (now == neutral or ours[now]) then o:SetColorModifier(here) end
		for i = 1, o:GetNumAttaches() do
			local a = o:GetAttach(i)
			if IsValid(a) then tint(a, want, striped) end
		end
	end
	-- A building is painted once, and again when the game says it did something to it (G.paint_hooks). settled: the tint
	-- a building and its parts were given last (false: not one to paint); parts: how many parts it had then. It is gone
	-- through again when its own tint, the tint wanted or the number of its parts is another (an upgrade), and after a
	-- mark. Whatever else paints (a choice, a save, a load) starts with nothing settled.
	-- watch: the buildings to look at in the next second (due), and the safety pass, which comes by every building at
	-- least once in `looks` seconds, a few at a time (round, at).
	-- Where the game's recolor step cannot be caught (G.paint_caught), everything is looked at every second as before:
	-- a striped block always, whose parts the game recolors without a trace on the block itself, and every tenth
	-- look starts with nothing settled.
	local settled, parts = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	local watch = { due = setmetatable({}, { __mode = "k" }), round = {}, at = 0, looks = 60 }
	local function paint_one(bld, on)	-- true when the building's own tint changed
		local look = on and look_of(bld)
		local want = look and color_of(bld, look) or neutral
		if look then ours[want] = true end
		-- (red under the mouse and the like: the game keeps the color it goes back to)
		if bld.colorizations then
			settled[bld] = nil
			if bld.default_color and (bld.default_color == neutral or ours[bld.default_color]) then bld.default_color = want end
			local was = bld.colorizations.selection
			if was and G.selection_color then
				local c = lit(bld, G.selection_color(bld), on)
				if c ~= was then bld:AddColorization(c, "selection") end
			end
			return false
		end
		local now = bld:GetColorModifier()
		if now == want and (look ~= "stripes" or G.paint_caught) and settled[bld] == want and parts[bld] == bld:GetNumAttaches() then return false end
		if now ~= neutral and not ours[now] then return false end
		tint(bld, want, look == "stripes", true)
		settled[bld], parts[bld] = want, bld:GetNumAttaches()
		return now ~= want
	end
	-- every tint there can be, for a save of a game that broke off while one was written
	local function know_ours()
		neutral = neutral or T3(100, 100, 100)
		for _, c in ipairs(STRIPES) do ours[T3(c[1], c[2], c[3])] = true end
		for _, c in ipairs(COLORS) do
			for _, part in ipairs{ 40, 45, 55, 60, 65, 80, 90, 100 } do
				if c ~= PLAIN then ours[T3(100 + (c[1] - 100) * part / 100, 100 + (c[2] - 100) * part / 100, 100 + (c[3] - 100) * part / 100)] = true end
			end
		end
	end
	local function look_at(bld, on, afresh)	-- true when the building's own tint changed. afresh: its parts too, whatever is settled
		if settled[bld] == false or not IsValid(bld) then return false end
		if not (share(bld.class) or entity_of(bld):find("^Apartment_0%d$")) then settled[bld] = false return false end
		if afresh then settled[bld] = nil end
		return paint_one(bld, on)
	end
	local function paint(on, again)	-- how many buildings changed. again: the look of every second
		know_ours()
		if not again then
			settled, parts = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
			watch.due, watch.round, watch.at = setmetatable({}, { __mode = "k" }), {}, 0
		end
		local count = 0
		for _, bld in ipairs(GetObjects{ classes = "Building", area = "realm" }) do
			if look_at(bld, on) then count = count + 1 end
		end
		return count
	end
	local function wanted() local v = T4RulesGet("paint") return (v == "blocks" or v == "all") and playing() end
	-- The look of every second with the game's recolor caught: the buildings something happened to, and the next few of
	-- the safety pass (for what nothing told of: a part that came later, a building put up some other way).
	local function quick_look()
		if not neutral then know_ours() end
		local due = {}
		for bld in pairs(watch.due) do due[#due + 1] = bld end
		watch.due = setmetatable({}, { __mode = "k" })
		for i = 1, #due do look_at(due[i], true, true) end
		if watch.at >= #watch.round then watch.round, watch.at = GetObjects{ classes = "Building", area = "realm" }, 0 end
		local to = Min(#watch.round, watch.at + (#watch.round + watch.looks - 1) / watch.looks)
		for i = watch.at + 1, to do look_at(watch.round[i], true, true) end
		watch.at = to
	end
	-- The game has just given a building and all its parts one color (Colorizable.SetColorInternal): a mark, which is
	-- left alone, or the tint it had before the mark. Then a striped block's other parts are made plain again, and a
	-- part that came under the mark (an upgrade) has its color.
	function G.paint_recolored(bld, color)
		if hold or color ~= neutral and not ours[color] or settled[bld] == false then return end
		if not bld:IsKindOf("Building") or not wanted() then return end
		if not (share(bld.class) or entity_of(bld):find("^Apartment_0%d$")) then settled[bld] = false return end
		local look = look_of(bld)
		if not look and color == neutral then return end
		local want = look and color_of(bld, look) or neutral
		if look then ours[want] = true end
		tint(bld, want, look == "stripes", true)
		settled[bld], parts[bld] = want, bld:GetNumAttaches()
	end
	-- A building that has just been put up: painted now, and looked at once more for what it gets in its first second.
	function G.paint_new(bld)
		if not (bld and IsValid(bld) and bld:IsKindOf("Building")) then return end
		watch.due[bld] = true
		if not hold and wanted() then
			if not neutral then know_ours() end
			look_at(bld, true)
		end
	end
	-- A painted building goes into another state: the game takes the parts of the old one off and puts up new ones.
	function G.paint_state(bld, state)
		local tinted = settled[bld]
		if tinted and tinted ~= neutral and bld:GetStateText() ~= state then watch.due[bld] = true end
	end
	local function try(on, again)
		local ok, n = pcall(paint, on, again)
		if not ok then failed("building colors", n) end
		return ok and n
	end
	G.paint = try	-- (for the tests)
	-- One look of the thread; false: no more of them. again: not the tenth, which matters only where nothing is caught.
	function G.paint_look(again)
		if G.paint_caught then
			local ok, err = pcall(quick_look)
			if ok then return true end
			G.paint_caught = false	-- (the old way from here on)
			failed("building colors", err)
		end
		return try(true, again)
	end
	function paint_chosen()
		if not playing() then return end
		hook_selection()
		if not wanted() then try(false) return end
		if not hold then try(true) end
		if G.paint_thread and IsValidThread(G.paint_thread) then return end
		G.paint_thread = CreateRealTimeThread(function()
			local looks = 0
			while wanted() do
				if hold and RealTime() - hold > 30000 and not IsGameSaving() then hold = false end
				looks = looks % 10 + 1
				if not hold and G.paint_look(looks > 1) == false then break end
				Sleep(1000)
			end
			G.paint_thread = false
		end)
	end
	-- The game's own steps that change how a building looks, caught at OnMsg.ClassesGenerate: after it classes hold
	-- copies of what they inherit (HGE/core/classes.lua), and a change to Colorizable need not reach a building. Ours are
	-- asked for by name each time, so a script that is read again brings its own. Only the first does anything after
	-- the game's routine, which never waits; the other two hand over with a last call. So no thread that a save keeps
	-- is ever inside one of these.
	local function tell(name, ...)
		if not G.paint_caught then return end
		local ok, err = pcall(G[name], ...)
		if not ok then
			G.paint_caught = false	-- (everything is looked at every second again)
			failed("building colors", err)
		end
	end
	function OnMsg.PlaceObject(bld) tell("paint_new", bld) end	-- (a building site is finished: Classes/Construct.lua)
	function G.paint_hooks(classdefs)
		G.paint_caught = false
		if type(classdefs) ~= "table" then return end
		local function wrap_once(def, name, make)
			if type(def) ~= "table" or type(rawget(def, name)) ~= "function" then return false end
			if not rawget(def, "T4Paint_" .. name) then
				def["T4Paint_" .. name] = true
				def[name] = make(def[name])
			end
			return true
		end
		G.paint_caught = wrap_once(classdefs.Colorizable, "SetColorInternal", function(set)
			return function(self, color, ...)
				set(self, color, ...)
				tell("paint_recolored", self, color)
			end
		end)
		if not G.paint_caught then return end
		wrap_once(classdefs.Building, "GameInit", function(init)	-- (each class has its own, and all of them are called: this is Building's)
			return function(self, ...)
				tell("paint_new", self)
				return init(self, ...)
			end
		end)
		wrap_once(classdefs.AutoAttachObject, "SetState", function(set)
			return function(self, state, ...)
				tell("paint_state", self, state)
				return set(self, state, ...)
			end
		end)
	end
	function OnMsg.Presave()
		if not wanted() then return end
		hold = RealTime()
		try(false)
	end
	function OnMsg.Postsave()
		hold = false
		if wanted() then try(true) end
	end

	-- "Repaint" on a building's panel: another color, by chance, never the one it has
	local function repaint(bld)
		if not IsValid(bld) then return end
		local look = wanted() and look_of(bld)
		if not look then return end
		local n = #list_of(look)
		color_of(bld, look)
		bld.T4Color = bld.T4Color + 1 + AsyncRand(n - 1)
		if bld.T4Color > 720 then bld.T4Color = (bld.T4Color - 1) % n + 1 end
		know_ours()
		paint_one(bld, true)
	end
	G.repaint = repaint	-- (for the tests)
	local links = setmetatable({}, { __mode = "k" })
	G.paint_links = links
	function G.paint_link(panel)	-- (a field: the file is near Lua's limit of 200 locals)
		local bld = panel.object
		local show = bld and IsValid(bld) and bld:IsKindOf("Building") and wanted() and look_of(bld) and true or false
		local own, tab = links[panel], panel.idTabFrame
		if not show or not tab then
			if own then own:SetVisible(false) end
			return
		end
		if not own then
			own = LinkStaticText:new(panel)
			links[panel] = own
			own:SetFontStyle("Pregame20")
			own:SetTextPrefix("<center>")
			own:SetText(T("Repaint"))
			own.OnClick = function()
				local ok, err = pcall(repaint, panel.object)
				if not ok then failed("repaint", err) end
				return "break"
			end
		end
		if panel:GetPos():y() + panel:GetSize():y() + 30 > UIL.GetScreenSize():size():y() then own:SetVisible(false) return end
		panel:SetSize(panel:GetSize() + point(0, 30))	-- (room in the frame, under what the panel holds)
		own:SetVisible(true)
		own:SetPos(tab:GetPos() + point(0, tab:GetSize():y() + 2))
		own:SetSize(point(tab:GetSize():x(), 28))
	end
end

function OnMsg.ClassesGenerate(classdefs)
	local ok, err = pcall(G.paint_hooks, classdefs)
	if not ok then
		G.paint_caught = false
		failed("building colors", err)
	end
	local panel = classdefs and classdefs.InfoPanel
	if panel and panel.SetTabSize and not rawget(panel, "T4PaintLink") then
		local own = panel.SetTabSize
		panel.T4PaintLink = true
		panel.SetTabSize = function(self, ...)
			own(self, ...)
			local ok, err = pcall(G.paint_link, self)
			if not ok then failed("repaint link", err) end
		end
	end
end

-- Housing looks. The game draws one look when the tool is picked up and builds every further house of that kind in
-- the same one until the player presses [ or ]. Here the tool moves on to another look after each house, and a tool
-- picked up afresh does not start with the look that was built last. Three of the five tenements are the same gray
-- block.
local built_last = {}	-- a list's first class -> the look built last, as a place in the list
local GRAY = { Tenement_01 = true, Tenement_02 = true, Tenement_03 = true }
local function another_look(list, now)
	local first = type(list) == "table" and #list > 1 and g_Classes[list[1]]
	if not first or not first:IsKindOf("Home") then return end
	local no_gray, fits = T4RulesGet("looks") == "color", {}
	for i = 1, #list do
		if i ~= now and not (no_gray and GRAY[list[i]]) then fits[#fits + 1] = i end
	end
	return #fits > 0 and fits[1 + AsyncRand(#fits)]
end
local function place_and_change(self, ...)
	local list = self.class_list	-- (gone afterwards when the tool puts itself away)
	game_routine(self, "Place")(self, ...)
	local ok, err = pcall(function()
		local built = list and self.last_classes[list]
		local idx = another_look(list, built)
		if idx then self.last_classes[list], built_last[list[1]] = idx, built end
	end)
	if not ok then failed("housing looks", err) end
end
local function activate_in_color(self, info, ...)	-- the look the game drew may be a gray one, or the one built last
	local ok, err = pcall(function()	-- (the keys [ and ] come here without a class_list_idx: they reach every look)
		local list, idx = info.class_list, info.class_list_idx
		if not idx or type(list) ~= "table" or #list < 2 then return end
		local last = built_last[list[1]]
		if idx == last or GRAY[list[idx]] and T4RulesGet("looks") == "color" then
			info.class_list_idx = another_look(list, last or idx) or idx
		end
	end)
	if not ok then failed("housing looks", err) end
	return game_routine(self, "Activate")(self, info, ...)
end

-- Getting around. The game sends a person to a car when it saves 50 m of walking. Finding the car, queueing and
-- parking take about two and a half minutes however short the trip, and in that time a person walks 150 m.
local WALK_INSTEAD = 15000	-- centimetres
local METRO_PRICE = 2	-- "Less driving": a metro station costs half, and the next one no more than the first
-- The game opens the metro in 1981 (Modern Times, "Unlock Metro Stations" in its timeline). With "Less driving" it is
-- in the build menu from the start; without it, it goes back to waiting for its year unless a station stands already.
local METRO_YEAR = 1981
local function metro_early(early)
	local unlocked, hidden = rawget(_G, "UnlockedBuildings"), rawget(_G, "HiddenBuildings")
	if not playing() or type(unlocked) ~= "table" or not g_Classes.MetroStation then return end
	if type(hidden) == "table" and hidden.MetroStation then return end	-- (no Modern Times, no metro)
	local d = game_data()
	if early then
		if not unlocked.MetroStation then unlocked.MetroStation, d.metro = true, true end
	elseif d.metro then
		d.metro = nil
		local stands = #(ClassBuildingsLists.MetroStation or "") + #GetObjects{ classes = "MetroStation" } > 0
		if not stands and GetYear() < METRO_YEAR then unlocked.MetroStation = nil end
	end
end

-- The mod's own corrections are settings in the tables of its other files. Each is read when it is needed, so it
-- can be switched at any time; what it was when the game program started comes back with the mod's step.
local function switch(where, names, ours)
	local settings = rawget(_G, where)
	if type(settings) ~= "table" then return end
	G.was = G.was or {}
	for i = 1, #names do
		local key = where .. "." .. names[i]
		if G.was[key] == nil then G.was[key] = { settings[names[i]] } end
		if ours then settings[names[i]] = G.was[key][1] else settings[names[i]] = false end
	end
end

-- The soundtrack. The game plays its thirteen songs from one list, Playlists.AllTracks (Game/Sound/Playlists), in
-- random order, with a pause of 15 seconds after one song in four. A shorter or longer list is all it takes. The
-- titles are not in the game's files; they are here so that a song can be told from another. "intense": louder,
-- brighter and with busier drums than "La Rumba No Canto Mas" for most of its length (measured second by second).
-- Own music: .ogg and .wav files in MUSIC_DIR. The game's sound reader takes no other kind (tried: mp3, flac, m4a,
-- wma, aiff).
local MUSIC_DIR = LAND_DIR .. "Music/"
local ALEX = "Alex Torres & His Latin Orchestra"
local SONGS = {
	["Music/Track1.ogg"] = { "Pa' Gozar", "Tumbao" },
	["Music/Track2.ogg"] = { "Candela Y Tumbao", "Tumbao" },
	["Music/Track3.ogg"] = { "Para Poncho", ALEX },
	["Music/Track4.ogg"] = { "Fuego De Pasion", ALEX },
	["Music/Track5.ogg"] = { "Travesuras De La Vida", ALEX },
	["Music/Track6.ogg"] = { "Eulogia Para Un Cuatro", ALEX },
	["Music/Track7.ogg"] = { "Hoy He Vuelto A Sonreir", ALEX },
	["Music/Track8.ogg"] = { "Cafe Tropical", "Johannes Linstead" },
	["Music/Track9.ogg"] = { "Streets Of Old San Juan", "Johannes Linstead" },
	["Music/Track10.ogg"] = { "Tus Mentiras", ALEX },
	["Music/Track11.ogg"] = { "La Pastillita Azul", ALEX, intense = true },
	["Music/Track12.ogg"] = { "La Rumba No Canto Mas", ALEX },
	["Music/Track13.ogg"] = { "Mambo Heavy", ALEX, intense = true },
}
local function song_length(path)
	local ok, ms = pcall(GetSoundLength, path)
	return ok and type(ms) == "number" and ms > 0 and ms or false
end
local function own_songs()
	local found = {}
	for _, mask in ipairs{ "*.ogg", "*.wav" } do
		local ok, list = pcall(io.listfiles, MUSIC_DIR, mask, "")
		for i = 1, ok and type(list) == "table" and #list or 0 do
			if song_length(list[i]) then found[#found + 1] = list[i] end	-- (else it is no sound the game can read)
		end
	end
	table.sort(found)
	return found
end
local function song_title(path)
	local song = SONGS[path]
	if song then return song[1], song[2] end
	return string.gsub(string.match(path, "([^/\\]+)%.%w+$") or path, "_", " "), "your own"
end
-- the game's list as the game made it (each add-on brings the same list once more, as a new table)
local function game_songs()
	local lists = rawget(_G, "Playlists")
	if type(lists) ~= "table" or type(lists.AllTracks) ~= "table" then return end
	if lists.AllTracks ~= G.song_list then G.game_songs = lists.AllTracks end
	return G.game_songs
end
local function song_on(path, own_too)
	local mode = T4RulesGet("soundtrack")
	if mode == "pick" then
		local off = choices().songs_off
		return not (type(off) == "table" and off[path])
	end
	if mode == "mine" and own_too then return SONGS[path] == nil end
	return not (mode == "chill" and SONGS[path] and SONGS[path].intense)
end
local function current_song()
	local m = rawget(_G, "Music")
	if not m or m.PlayingChannel == -1 or not IsChannelPlaying(m.PlayingChannel) then return end
	local list = m.LastTrack and Playlists[m.LastPlaylist]
	if list then return list[m.LastTrack] and list[m.LastTrack].path end
	return G.song_heard
end
function set_songs()	-- (a local, named above)
	local game = game_songs()
	if not game then return end
	local now, own, list, same = current_song(), own_songs(), {}, true
	for i = 1, #game do
		if song_on(game[i].path, #own > 0) then list[#list + 1] = game[i] end
	end
	for i = 1, #own do
		if song_on(own[i], true) then list[#list + 1] = { path = own[i], frequency = 100, SilenceDuration = 15000, SilenceChance = 25 } end
	end
	G.own_songs = own
	local was = Playlists.AllTracks
	for i = 1, Max(#list, #was) do
		if not list[i] or not was[i] or list[i].path ~= was[i].path then same = false break end
	end
	if same then return end
	if #own == 0 and #list == #game then list = game end
	G.song_list = list
	Playlists.AllTracks, Playlists.Default = list, list
	local m = rawget(_G, "Music")
	if not m or (m.Playlist ~= "AllTracks" and m.Playlist ~= "Default") then return end
	local at = now and table.find(list, "path", now)
	m.LastTrack, m.LastPlaylist = at or false, at and "AllTracks" or false
	if m.NextTrack ~= -1 then m:ChooseNextTrack() end
	if now and not at then	-- the song that is playing was taken off the list
		m:ChooseNextTrack()
		m:PlayNextTrack(true)
	end
end
-- plays one song now, on the list or not; the list goes on after it
local function play_song(path)
	local m = rawget(_G, "Music")
	if not m then return end
	if m.PlayingChannel ~= -1 then StopChannel(m.PlayingChannel) end	-- (music has two channels, no more)
	local channel = PlaySampleAsync(path, "Music")
	m.PlayingChannel = channel
	if channel == -1 then return end
	SetChannelVolume(channel, m.Volume)
	local at = table.find(Playlists.AllTracks, "path", path)
	m.LastTrack, m.LastPlaylist, m.NextTrack, G.song_heard = at or false, at and "AllTracks" or false, -1, path
	return true
end
-- a tick in the song list: whatever is playing now becomes "My pick", with this one changed
local function tick_song(path, on)
	local c, off = choices(), {}
	local all = {}
	for _, t in ipairs(game_songs() or {}) do all[#all + 1] = t.path end
	for _, own in ipairs(G.own_songs or {}) do all[#all + 1] = own end
	for i = 1, #all do
		if not song_on(all[i], #(G.own_songs or {}) > 0) then off[all[i]] = true end
	end
	off[path] = not on and true or nil
	c.songs_off = off
	return T4RulesSet("soundtrack", "pick")
end

---------------------------------------------------------------------------------------------------
-- The picture: brightness, contrast and color. All three turn something the engine has already.
--   "bright", "contrast"  Every look of the sky carries two numbers, "gain" and "gamma", and the shaders draw each
--            color c of the island as (gain * c) ^ power, with gain = number / 32 and power = 1 / 2.2 / (number / 255 +
--            0.5) (HR/Common.fh, GradeColor and FinalizeColor; exe 1.06 at 004BE1C2). Brightness changes the power
--            alone, so black stays black and white stays white. Contrast raises the power, and the gain by as much as it
--            takes for a middling gray (45% of white on the screen) to stay what it is. The menus are not touched. Nor is
--            the picture of the sky itself, which the shaders draw as it is painted.
--   "color"  When the pause menu opens, the game fades the island to gray: hr.PostProcDecolorize goes from 0 to 1000
--            (HR/PostProcStd.fx, Decolorize_ps: that many thousandths of the way from a color to its gray). A number below
--            0 goes the other way, to stronger colors. The effect costs one more pass over the picture, so it is only
--            switched on when it has something to do.
local function color_level() return (100 - T4RulesGet("color")) * 10 end

local function show_color()
	if G.gray_menu and not G.color_preview then return end	-- (the pause menu's gray; its end sets the color)
	local level = color_level()
	hr.PostProcDecolorize = level
	SetPostProcPredicate("decolorize", not not (level ~= 0 or G.gray_menu))
end

-- The game's own fade (UI/uiInGameMainMenu.lua, SetGrayGameWorld), between gray and the player's color.
local function gray_world(self, gray)
	DeleteThread(self.thread)
	if G.gray_thread and IsValidThread(G.gray_thread) then DeleteThread(G.gray_thread) end	-- (the menu before this one, closed a moment ago: Back is quick)
	G.gray_menu = true
	local whole = self.transition_time
	local function show(at)
		local rest = color_level()
		if not G.color_preview then hr.PostProcDecolorize = rest + (1000 - rest) * at / whole end
	end
	self.thread = CreateRealTimeThread(function()
		if gray then
			show(self.thread_time)
			SetPostProcPredicate("decolorize", true)
			if rawget(_G, "LightmodelManager") then LightmodelManager:Stop() end
			for i = self.thread_time, whole, 5 do
				self.thread_time = i
				show(i)
				Sleep(5)
			end
		else
			for i = self.thread_time, 0, -5 do
				if G.color_preview then break end	-- (the Graphics page is open: in color already, and its choices wait for the light)
				show(i)
				Sleep(5)
			end
			if rawget(_G, "LightmodelManager") then LightmodelManager:Reset() end
			G.gray_menu, G.color_preview = false, false
			show_color()
		end
		self.thread, G.gray_thread = false, false
	end)
	G.gray_thread = self.thread
end

-- While the Graphics page is open the island behind it is in color, so that a choice can be seen.
local function preview(on)
	on = on and G.gray_menu and true or false
	if on == (G.color_preview or false) then return end
	G.color_preview = on
	if on then show_color() elseif G.gray_menu then hr.PostProcDecolorize = 1000 end
end

local function graded(gain, gamma, bright, contrast)	-- the two numbers of a look, one color channel of them
	local curve = 2 * gamma + 255
	local x = 17567 * curve / 510 * (contrast - 100) / contrast	-- (2.2 * ln(1 / 0.45) = 1.7567)
	local share = 10000 + x + x * x / 20000 + x * x / 10000 * x / 60000	-- e ^ x, in ten thousandths
	return Clamp((gain * share + 5000) / 10000, 0, 255), Clamp(((curve * bright + contrast / 2) / contrast - 255) / 2, 0, 255)
end
G.graded = graded	-- (for the tests)

-- Daylight has no true black: its darkest things stay gray, which reads as haze (the owner, 2027-01-01: "washed-ish.
-- Kinda hazy even when haze is disabled"). "blacks" lowers the point where black begins (a look's lift, as the game's own
-- sunset has it at 115), so the darks go down and what the sun is on stays as it was, and it takes glare off the day.
-- The nights have a lower point already and are left alone. The looks of the day have 128; their glow is the bloom.
function G.dark_sky(lm_buf)	-- (the nights have their point of black far down: lift 106; sunset 115, day 128)
	return type(lm_buf.lift) == "number" and GetRGB(lm_buf.lift) < 112
end
function G.deepen(lm_buf)
	local GLOW_BY_DAY = { [115] = 40, [108] = 0 }	-- percent of the daytime glow that is left
	local most = T4RulesGet("blacks")
	if most == "game" or type(lm_buf.lift) ~= "number" or G.dark_sky(lm_buf) then return end
	local r, g, b = GetRGB(lm_buf.lift)
	lm_buf.lift = RGB(Min(r, most), Min(g, most), Min(b, most))
	if r >= 118 and type(lm_buf.pp_bloom_strength) == "number" then
		lm_buf.pp_bloom_strength = lm_buf.pp_bloom_strength * GLOW_BY_DAY[most] / 100
	end
end

-- Called with the lighting on its way to the engine (wrap_haze).
local function grade_light(lm_buf)
	local bright, contrast = T4RulesGet("bright"), T4RulesGet(G.dark_sky(lm_buf) and "nightcontrast" or "contrast")
	if bright == 100 and contrast == 100 then return end
	local r, g, b = GetRGB(lm_buf.gain)
	local r2, g2, b2 = GetRGB(lm_buf.gamma)
	r, r2 = graded(r, r2, bright, contrast)
	g, g2 = graded(g, g2, bright, contrast)
	b, b2 = graded(b, b2, bright, contrast)
	lm_buf.gain, lm_buf.gamma = RGB(r, g, b), RGB(r2, g2, b2)
end

-- Time of day and weather. Both change only the light on its way to the engine, never the look itself: the game goes on under
-- the look's own name, so saves, lamps, lightning and disasters know nothing of it. What is sent is the look, plus the
-- difference between how the look is and how it should be, so a flash of lightning laid over it stays one.
local add_light, wrap_look	-- (a block of its own: one file may have no more than 200 names outside of blocks)
do
	local LIGHT_COLORS = { "sun_color", "sky_color", "sunback_color", "fog_color", "fog_second_color", "hfog_color", "pp_bloom_color", "gain", "gamma", "lift",
		"diffuse_desat", "water_reflection_color", "water_specular_color" }
	local LIGHT_NUMBERS = { "sun_height", "clouds_strength", "clouds_speed", "fog_start", "fog_density", "fog_start2", "fog_end2", "hfog_density", "sky_fog_start",
		"sky_fog_end", "pp_blur", "pp_desaturation", "pp_maxdistance", "pp_sunbeams_strength", "pp_sunbeams_height", "pp_bloom_strength", "pp_bloom_halo_size",
		"pp_bloom_contrast", "pp_bloom_colorization", "pp_bloom_sky", "pp_bloom_terrain", "pp_bloom_water", "pp_bloom_selfillum", "pp_ssao_strength" }
	local PLAIN_LOOKS = { Morning = true, Day = true, Clouds = true, Rainy = true, Sunset = true, Night = true }
	local function each_part(a, b, f)	-- two colors, part by part
		local r1, g1, b1 = GetRGB(a)
		local r2, g2, b2 = GetRGB(b)
		return RGB(Clamp(f(r1, r2), 0, 255), Clamp(f(g1, g2), 0, 255), Clamp(f(b1, b2), 0, 255))
	end
	local function toward_look(buf, other, share, most)
		local function part(a, b) return a + (b - a) * share / 100 end
		for _, k in ipairs(LIGHT_COLORS) do if buf[k] and other[k] then buf[k] = each_part(buf[k], other[k], part) end end
		for _, k in ipairs(LIGHT_NUMBERS) do if buf[k] and other[k] then buf[k] = part(buf[k], other[k]) end end
		if share >= (most or 50) then buf.skybox, buf.skybox_rotation = other.skybox, other.skybox_rotation end
	end
	local function dimmed(buf, percent)
		for _, k in ipairs{ "sun_color", "sky_color", "sunback_color", "fog_color", "fog_second_color" } do
			if buf[k] then buf[k] = each_part(buf[k], buf[k], function(a) return a * percent / 100 end) end
		end
	end
	local function look_buf(name)
		local looks = DataInstances.Lightmodel
		local set = rawget(_G, "mapdata") and mapdata.LightmodelSet
		local look = set and set ~= "" and looks[name .. "(" .. set .. ")"] or looks[name]
		return look and look.ToBuf and look:ToBuf()
	end
	-- the look the game holds, and how it should be; nothing if it is to stay as it is
	local function wanted_light()
		if not playing() then return end
		local cycle, w = DayNightCycle, weather()
		if w and w.rain and T4RulesGet("rainshow") == "sound" then w = false end	-- (heard only: the sky stays as it is)
		local hour = HOURS[T4RulesGet("sky")]
		if not (hour or w) or event_sky(cycle) then return end
		local base = LightmodelManager.base_lm
		local kind = type(base) == "table" and sky_kind(rawget(base, "name"))
		if not PLAIN_LOOKS[kind or ""] or not base.ToBuf then return end
		local now, want = base:ToBuf(), base:ToBuf()
		if hour and hour.on == kind then
			local other = hour.to and look_buf(hour.to)
			if other then toward_look(want, other, hour.share) end
			want.sun_height = hour.sun
			if hour.dim then dimmed(want, hour.dim) end
		end
		if w then
			local dark = kind == "Night"
			if (kind == "Clouds" or kind == "Rainy") and w.look ~= kind then	-- the clouds of the game's day
				local day = look_buf("Day")
				if day then toward_look(want, day, 100) end
			end
			if dark then	-- (the game's gray looks are of the day: at night only the moon goes)
				if w.night then
					dimmed(want, 100 - w.night / 4)
					want.clouds_strength = 0
				end
			else
				local other = w.look and look_buf(w.look)
				if other then
					local sun = want.sun_height
					toward_look(want, other, (kind == "Morning" or kind == "Sunset") and w.share * 3 / 4 or w.share)
					if hour then want.sun_height = sun end
				end
				if w.dim then dimmed(want, w.dim) end
			end
		end
		return now, want
	end
	G.wanted_light = wanted_light	-- (for the tests)
	function add_light(lm_buf)
		local now, want = wanted_light()
		if not now then return end
		for _, k in ipairs(LIGHT_COLORS) do
			if lm_buf[k] and want[k] ~= now[k] then
				local r1, g1, b1 = GetRGB(now[k])
				local r2, g2, b2 = GetRGB(want[k])
				local r, g, b = GetRGB(lm_buf[k])
				lm_buf[k] = RGB(Clamp(r + r2 - r1, 0, 255), Clamp(g + g2 - g1, 0, 255), Clamp(b + b2 - b1, 0, 255))
			end
		end
		for _, k in ipairs(LIGHT_NUMBERS) do
			if type(lm_buf[k]) == "number" and want[k] ~= now[k] then lm_buf[k] = lm_buf[k] + want[k] - now[k] end
		end
	end

	-- The picture of the sky. The game's own loop (LightmodelManager) loads it and puts it up when the look it holds asks for
	-- another one, so the look is made to ask. (Asking the engine from here, beside that loop, left the sky black.)
	local asking = false
	function wrap_look()
		local C = rawget(_G, "Lightmodel")
		if type(C) ~= "table" or not C.ToBuf or rawget(C, "T4RulesSky") then return end
		local own = C.ToBuf
		C.T4RulesSky = true
		C.ToBuf = function(self, ...)
			local buf = own(self, ...)
			local manager = rawget(_G, "LightmodelManager")
			if asking or not buf or not manager or self ~= manager.base_lm then return buf end
			asking = true
			local ok, now, want = pcall(wanted_light)
			asking = false
			if ok and now and want.skybox then buf.skybox, buf.skybox_rotation = want.skybox, want.skybox_rotation end
			return buf
		end
	end
end

-- Have the lighting sent once more, for a choice that has just changed. The pause menu stops the game's own sending, so
-- there the last one is sent again from here.
local function light_again()
	local manager, last = rawget(_G, "LightmodelManager"), G.light
	if not manager then return end
	if type(manager.threads) == "table" and #manager.threads == 0 and last and rawget(_G, "DoSetLightmodel") == G.haze_set then
		local base = manager.base_lm
		if type(base) == "table" and base.ToBuf then last.buf = base:ToBuf()	-- (the time of day may be another one by now)
		else
			last.buf.fog_density, last.buf.gain, last.buf.gamma = last.fog, last.gain, last.gamma
			last.buf.lift, last.buf.pp_bloom_strength = last.lift, last.glow
		end
		G.haze_set(1, last.buf, 0)
	elseif manager.ForceUpdate then
		manager:ForceUpdate()
	end
end

G.light_again = light_again

-- A saved city carries a copy of the look it was saved under (LightmodelManager.base_lm goes into the save with all its
-- numbers), and that copy lights the city after loading, until the time of day moves on; under a held sky it never does.
-- The look itself goes back in its place, as the game's own LightmodelsReloaded does it.
local function own_look()
	local manager, data = rawget(_G, "LightmodelManager"), rawget(_G, "DataInstances")
	local base = type(manager) == "table" and manager.base_lm
	local name = type(base) == "table" and rawget(base, "name")
	local own = name and type(data) == "table" and type(data.Lightmodel) == "table" and data.Lightmodel[name]
	if own and own ~= base then manager.base_lm = own end
end

-- Numbers of the game's looks (the lighting sets Morning, Day, Rainy, Night, ...) that an option replaces. The change is
-- made in the look itself, so the game's own fading from one look to the next carries it along. value nil: the game's own.
local looks_had = {}	-- look -> { number's name = { what it was } }
local function put(look, field, value)
	local had = looks_had[look] or {}
	looks_had[look] = had
	if value ~= nil then
		had[field] = had[field] or { rawget(look, field) }
		look[field] = value
	elseif had[field] then
		look[field], had[field] = had[field][1], nil
	end
end
local function game_number(look, field)	-- the game's own is put back, and read (a look without one has its class's)
	put(look, field)
	return look[field] or 0
end
local function each_look(change)
	local data = rawget(_G, "DataInstances")
	for _, look in pairs(type(data) == "table" and type(data.Lightmodel) == "table" and data.Lightmodel or {}) do
		local name = type(look) == "table" and rawget(look, "name")
		if type(name) == "string" then change(look, name) end
	end
	own_look()
	light_again()
end

-- Colorful nights. The look "Night" takes most of the color out of everything it lights: diffuse_desat 210 of 255, where 128
-- is none (the engine makes number / 127.5 - 1 of it, exe 1.06 at 004BE05B, and the shaders go that far from a color to
-- its gray: Desaturate in HR/Common.fh). So 64% of the way at night, and none by day. Only this number is changed, so a
-- night stays as dark and as blue-green as it is.
local function color_nights(number)
	each_look(function(look, name)
		if string.sub(name, 1, 5) == "Night" then put(look, "diffuse_desat", number > 0 and RGB(number, number, number) or nil) end
	end)
	G.nights_on = number > 0
end

-- Night darkness and night haze. The light of the look "Night" that comes from outside, the moon, the sky, the fog and what water
-- gives back, is cut to a percentage. Lamps, windows and headlights have lights of their own and stay, so they stand
-- out more. It is made in the look itself, like the colors above, so dusk and dawn fade as they always did.
-- The haze of a night, and fog at night, are drawn by the light map's effect (shader-src/glow.fx): the engine's own fog
-- takes the look's fog color, which at night is too dark to be seen on screen.
do
	local DARKENED = { "sun_color", "sky_color", "sunback_color", "fog_color", "fog_second_color", "hfog_color", "water_reflection_color" }
	-- The game's night is a day with a blue sun: one strong moon, hard shadows. So the moon loses more than the light
	-- from all around (percent left of each), which also leaves its shadows faint. The buildings' glow (t4gfx.lua, the
	-- light map) is made from what the night leaves of a wall, so it is made stronger to match: quarters on top of once.
	-- (91 is "Slightly dark", half as dark as 82, "Dark"; 78 is "Darker", 75 "Darkest": the numbers stay so that a saved
	-- choice follows them. `all`: what the other parts of the light keep. Anything darker than 75 was far too dark in play.)
		-- `sky` is the light from the whole sky, the least that reaches anything at night. It is more than the game's own, so
		-- that roofs show without a lamp on each (the owner, 2027-01-01: "there has to be some kind of overhead lighting",
		-- and of the pictures, "i kinda like more light from whole sky"): 1.6 times what it was at each level.
	local NIGHTS = { [91] = { moon = 85, sky = 155, lamps = 2, all = 95 }, [82] = { moon = 70, sky = 150, lamps = 3, all = 91 }, [78] = { moon = 54, sky = 147, lamps = 5, all = 85 },
		[75] = { moon = 45, sky = 144, lamps = 6, all = 82 } }
	function G.light_boost() local night = NIGHTS[T4RulesGet("dark")] return night and night.lamps or 0 end
	function G.night_look()
		local percent = T4RulesGet("dark")
		each_look(function(look, name)
			if string.sub(name, 1, 5) ~= "Night" then return end
			for _, k in ipairs(DARKENED) do
				put(look, k)	-- (the game's own, to count from)
				local own = percent < 100 and look[k]
				if own then
					local r, g, b = GetRGB(own)
					local night = NIGHTS[percent]
					local left = night and night.all or percent
					if night and k == "sun_color" then left = night.moon elseif night and k == "sky_color" then left = night.sky end
					r, g, b = Min(r * left / 100, 255), Min(g * left / 100, 255), Min(b * left / 100, 255)
					put(look, k, RGB(r, g, b))
				end
			end
		end)
		G.night_changed = percent < 100
	end
end

-- Bloom, the glow around bright things (Shaders/HR/PostProcBloom.fx). It is always on in the game, but each look has its
-- own strength: Day 28, Morning 24, Night 59, and none at sunset, under clouds and in rain. A level gives every look the
-- same strength. Two more numbers have to go with it: how much of the ground and the buildings takes part (none in rain),
-- and the contrast, which at 70 in the morning leaves next to nothing bright enough to glow. The flash of lightning and
-- the bomb are never made brighter.
local function set_bloom(level)
	each_look(function(look, name)
		local flash = string.sub(name, 1, 9) == "Lightning" or string.sub(name, 1, 7) == "Nuclear"
		if level == "game" or level ~= 0 and flash then
			put(look, "pp_bloom_strength") put(look, "pp_bloom_terrain") put(look, "pp_bloom_contrast")
		else
			put(look, "pp_bloom_strength", level)
			local ground, contrast = game_number(look, "pp_bloom_terrain"), game_number(look, "pp_bloom_contrast")
			if level ~= 0 then
				put(look, "pp_bloom_terrain", Max(ground, 50))
				put(look, "pp_bloom_contrast", Min(contrast, 28))
			end
		end
	end)
	G.bloom_on = level ~= "game"
end

-- What several rules end with (the prices, the building lights) is done once, after the last of them, while all rules
-- are set in one go (apply_all), and at once at any other time.
function G.once(name, work)
	if not G.loading then return work() end
	G.put_off = G.put_off or {}
	if not G.put_off[name] then G.put_off[#G.put_off + 1] = name end
	G.put_off[name] = work
end
function G.do_put_off()
	local list = G.put_off or {}
	G.put_off = nil
	for i = 1, #list do
		local ok, err = pcall(list[list[i]])
		if not ok then failed(list[i], err) end
	end
end

-- Building lights: which buildings, how bright, and whether those far from the camera get by with fewer (t4gfx.lua).
local function lights_chosen()
	G.once("building lights", function()
		local gfx = rawget(_G, "g_T4GFX")
		if gfx and gfx.building_lights then gfx.building_lights(T4RulesGet("lamps"), T4RulesGet("lampstrength"), T4RulesGet("lampdetail")) end
	end)
end

---------------------------------------------------------------------------------------------------
-- Scaling: a page that makes the whole game dearer, poorer or rougher, and lets that grow. Everything starts at the game's
-- own values. Prices the game shows (building, upkeep, blueprints, edicts) are moved through its modifiers, so what is shown
-- is what is paid; wages, imports, monthly edict fees and all income are moved as they are paid.

local SCALE = { source = "T4Scale", cap = 1000, income = { export = true, rent = true, service_fee = true, foreign_aid = true,
	other_income = true, profit = true }, costs = { wages = true, import = true } }
G.scale = SCALE

do	-- (its own block: the file has almost as many names of its own as Lua allows)

local function value_of(id) return T4RulesGet(id) end

-- how much a ramp adds, in percent: u counts years played, or money in units of $50,000
local function bend(kind, u)
	u = Clamp(u, 0, 1000)
	local v = kind == "gentle" and 2 * u or kind == "steady" and 5 * u or kind == "late" and u * u / 4 or kind == "steep" and 10 * u or 0
	return Min(v, SCALE.cap - 100)
end

local function last_years_income()
	local b, s = UIPlayer.balances[GetYear() - 1], 0
	if type(b) ~= "table" then return 0 end
	for id in pairs(SCALE.income) do
		if type(b[id]) == "table" then s = s + (b[id][1] or 0) end
	end
	return Max(0, s)
end

local function ramp()
	local extra = bend(value_of("rampyears"), GetYear() - InitialYear)
	if value_of("rampincome") ~= "off" then extra = extra + bend(value_of("rampincome"), last_years_income() / 50000) end
	if value_of("rampmoney") ~= "off" then extra = extra + bend(value_of("rampmoney"), Max(0, UIPlayer.money) / 50000) end
	return Min(SCALE.cap, 100 + extra)
end

-- the percentage in force for one of the three things that can ramp
local function scaled(id)
	if not playing() then return 100 end
	local v = value_of(id)
	if id == "allcosts" or value_of("rampwhat") == "all" then v = MulDivRound(v, ramp(), 100) end
	return Min(SCALE.cap, v)
end
SCALE.scaled = scaled
function T4ScaleRecruits() return scaled("recruits") end	-- (asked by t4unrest.lua)

local function rescale()
	local c = scaled("allcosts")
	-- the game adds changes together, so what goes in here is worked out from the Economy page's own setting: All costs
	-- comes on top of it, and what is free stays free
	local function over(id) return MulDivRound(value_of(id), c - 100, 100) end
	local upkeep, cost = over("upkeep"), over("cost")
	local classes = building_classes()
	for i = 1, #classes do
		SetModifier(upkeep, "Upkeep", classes[i], SCALE.source)
		SetModifier(cost, "MoneyCost", classes[i], SCALE.source)
	end
	SetModifier(over("blueprint"), "BlueprintCost", "", SCALE.source)
	SetModifier(over("edicts"), "EdictCost", "", SCALE.source)
end
function SCALE.rescale() G.once("scaling", rescale) end	-- (ten rules end with it)

local function scale_payment(amount, kind)
	if not amount or amount == 0 or not playing() then return amount end
	if amount > 0 and SCALE.income[kind] then return MulDivRound(amount, value_of("allincome"), 100) end
	if amount < 0 and (SCALE.costs[kind] or kind == "edicts" and not SCALE.issuing) then
		return -MulDivRound(-amount, scaled("allcosts"), 100)
	end
	return amount
end

function SCALE.hooks(classdefs)
	local function wrap_once(cls, name, make)
		if cls and rawget(cls, name) and not rawget(cls, "T4S_" .. name) then
			cls["T4S_" .. name] = true
			cls[name] = make(cls[name])
		end
	end
	wrap_once(classdefs.Player, "Payment", function(orig)
		return function(self, amount, building, kind, ...)
			local ok, v = pcall(scale_payment, amount, kind)
			return orig(self, ok and v or amount, building, kind, ...)
		end
	end)
	for _, cls in pairs(classdefs) do	-- (an edict's price on the day it is issued has had the change already)
		if type(cls) == "table" then
			wrap_once(cls, "PayCost", function(orig)
				return function(self, ...)
					local was = SCALE.issuing
					SCALE.issuing = true
					local ok, err = pcall(orig, self, ...)
					SCALE.issuing = was
					if not ok then failed("edict price", err) end
				end
			end)
		end
	end
	-- Rebels and crime: the game rolls its own dice, so below 100% some rolls are not made and above it there are more of
	-- them. (The game's "Chance" modifier adds points, and the one for crime is worked out and never used.)
	local function often(id, orig)
		return function(self, force, ...)
			if force or not playing() then return orig(self, force, ...) end
			local percent = scaled(id)
			if percent < 100 then
				if AsyncRand(100) >= percent then return false end
				return orig(self, force, ...)
			end
			if orig(self, force, ...) then return true end
			local more = percent - 100
			while more > 0 do
				if AsyncRand(100) < more and orig(self, force, ...) then return true end
				more = more - 100
			end
			return false
		end
	end
	wrap_once(classdefs.Citizen, "CanRebel", function(orig) return often("recruits", orig) end)
	wrap_once(classdefs.Citizen, "BecomeCriminal", function(orig) return often("crimes", orig) end)
	-- a limit on active edicts, one-time ones apart: nothing already on is touched. These last years in the game's code but
	-- are one act with a wait after it (ForeignPolicy is the wait itself, made beside Praise US and the like)
	local ONE_ACT = { EarlyElections = true, BribeFactionLeaders = true, AttackRebels = true, ForeignPolicy = true,
		Arrest = true, Bribe = true }
	local function counts(e)
		if e.switch then return true end
		return type(e.duration) == "number" and e.duration > 0 and not e.one_time and not ONE_ACT[e.id]
	end
	wrap_once(classdefs.Edict, "BasicRequirement", function(orig)
		return function(self, check_only, ...)
			local why = orig(self, check_only, ...)
			local limit = counts(self) and playing() and value_of("edictlimit")
			if type(limit) ~= "number" or ActiveEdicts[self.id] then return why end
			local on = 0
			for _, e in pairs(ActiveEdicts) do
				if e and not e.expired and counts(e) then on = on + 1 end
			end
			if on < limit then return why end
			if check_only then return true end
			return (why and why .. "\n" or "") .. T("The edict limit is reached. Switch one off, or wait for one to end.")
		end
	end)
	-- what a task or an event gives or takes
	wrap_once(classdefs.CEChangeMoney, "GetAmount", function(orig)
		return function(self, ...)
			local amount = orig(self, ...)
			if not playing() or self.Parameter == "SwissAccount" or type(amount) ~= "number" then return amount end
			return MulDivRound(amount, amount > 0 and value_of("allincome") or scaled("allcosts"), 100)
		end
	end)
end

-- A superpower's patience: its points go up a month at a time until the warships come and then the landing.
local function invasion_month()
	local how = value_of("invasion")
	if how == "off" then
		US_InvasionPoints, USSR_InvasionPoints = 0, 0
		return
	end
	local d = game_data()
	if how == "double" then
		if d.us and US_InvasionPoints > d.us then US_InvasionPoints = US_InvasionPoints + (US_InvasionPoints - d.us) end
		if d.ussr and USSR_InvasionPoints > d.ussr then USSR_InvasionPoints = USSR_InvasionPoints + (USSR_InvasionPoints - d.ussr) end
	end
	d.us, d.ussr = US_InvasionPoints, USSR_InvasionPoints
end

function OnMsg.NewMonth()
	if not playing() then return end
	local ok, err = pcall(rescale)	-- (the ramps move with the calendar and the treasury)
	if not ok then failed("scaling", err) end
	ok, err = pcall(invasion_month)
	if not ok then failed("invasion", err) end
end

function SCALE.steps(...)
	local steps = { { 100, "Default" } }
	for _, v in ipairs{ ... } do steps[#steps + 1] = { v, v == 0 and "None" or v .. "%" } end
	return steps
end
function SCALE.ramp_steps()
	return { { "off", "Default" }, { "gentle", "+4% per $100k" }, { "steady", "+10% per $100k" }, { "late", "Slow, then fast" }, { "steep", "+20% per $100k" } }
end

end	-- (of the block)

-- "Twitter and Facebook: Removed": no button or logo of theirs, no account rows in the game's options. Menus and links
-- only: the game itself (the edict, its picture, its words, the radio) stays as it is. The game's own "Hide
-- Facebook/Twitter Buttons" is ticked once to begin with, whatever this is set to.
do
	local ROWS_GONE = { "idOnlineTab", "idHideFacebookTwitter", "idFacebook", "idTwitter", "idFacebookUser", "idTwitterUser", "idFacebookLink", "idTwitterLink" }
	local function wrap(name, method, make)
		local cls = rawget(_G, name)
		if not (cls and cls[method]) or rawget(cls, "T4N_" .. method) then return end
		cls["T4N_" .. method] = true
		cls[method] = make(cls[method])
	end
	local function hide_rows(dlg)
		if not G.social_gone then return end
		for _, id in ipairs(ROWS_GONE) do
			local win = rawget(dlg, id)
			if win then win:SetVisible(false) end
		end
	end
	function G.social(gone)
		G.social_gone = gone
		for _, name in ipairs{ "TropicoFacebookTwitterButton", "TropicoFacebookButton" } do
			wrap(name, "SetVisible", function(orig)
				return function(self, visible, ...) return orig(self, visible and not G.social_gone, ...) end
			end)
		end
		for _, method in ipairs{ "InitOnline", "PostInit" } do
			wrap("OptionsTropico4", method, function(orig)
				return function(self, ...)
					orig(self, ...)
					local ok, err = pcall(hide_rows, self)
					if not ok then failed("social rows", err) end
				end
			end)
		end
		local account = rawget(_G, "AccountStorage")
		local online = account and account.Online
		if online and not online.T4SocialHidden then
			online.T4SocialHidden, online.HideFacebookTwitter = true, true
			local save = rawget(_G, "SaveAccountStorage")
			if save then save(1000) end
		end
		local update = rawget(_G, "UpdateFacebookTwitterButtons")
		if update and online then update() end
	end
end

-- Each rule: steps { value, text }, the first one the game's own way; orig = the game's own where that is another
-- step (the fixes); std = what the mod starts with, where that is not the first step; small = the same on a card that
-- can do little; group: the page it is on; city = true if it changes the city being played (set again in every
-- game); needs: the table of the mod's file it works through; apply(value) makes it so and may be called any
-- number of times; again = true if it is about the sky, the light or the camera, which the game's own loading
-- handles after OnMsg.LoadGame (see OnMsg.EnteringGameplay).
local RULES = {
	{ id = "allcosts", group = "scaling", name = "All costs", text = "Everything the government pays for.",
		steps = SCALE.steps(50, 75, 125, 150, 200, 300, 500, 1000), city = true, apply = function() SCALE.rescale() end },
	{ id = "allincome", group = "scaling", name = "All income", text = "Everything the government earns.",
		steps = SCALE.steps(50, 80, 120, 150, 200, 300), city = true, apply = function() end },	-- (read as it is paid)
	{ id = "recruits", group = "scaling", name = "Rebel recruits", text = "How readily people turn rebel.",
		steps = SCALE.steps(0, 50, 150, 200, 300), city = true, apply = function() SCALE.rescale() end },
	{ id = "crimes", group = "scaling", name = "Crime", text = "How readily people turn to crime.",
		steps = SCALE.steps(0, 50, 150, 200, 300), city = true, apply = function() end },	-- (read as it happens)
	{ id = "invasion", group = "scaling", name = "Invasion threat", text = "A superpower on bad terms with you.",
		steps = { { "game", "Default" }, { "off", "Off" }, { "double", "Twice as fast" } }, city = true, apply = function() end },
	{ id = "edictlimit", group = "scaling", name = "Edicts at once", text = "How many edicts can be active, not counting one-time edicts.",
		steps = { { "game", "Default" }, { 2, "2" }, { 3, "3" }, { 5, "5" }, { 8, "8" }, { 10, "10" } }, city = true, apply = function() end },
	{ id = "rampyears", group = "scaling", name = "Harder with the years", text = "Rises with every year you play.",
		steps = { { "off", "Default" }, { "gentle", "+2% a year" }, { "steady", "+5% a year" }, { "late", "Slow, then fast" }, { "steep", "+10% a year" } },
		city = true, apply = function() SCALE.rescale() end },
	{ id = "rampincome", group = "scaling", name = "Harder with income", text = "Rises with what you earned last year.",
		steps = SCALE.ramp_steps(), city = true, apply = function() SCALE.rescale() end },
	{ id = "rampmoney", group = "scaling", name = "Harder with treasury", text = "Rises with the money you hold.",
		steps = SCALE.ramp_steps(), city = true, apply = function() SCALE.rescale() end },
	{ id = "rampwhat", group = "scaling", name = "Harder on unrest too", text = "The three above also raise rebel recruits and crime.",
		steps = { { "all", "On" }, { "costs", "Off" } }, city = true, apply = function() SCALE.rescale() end },
	{ id = "upkeep", group = "economy", name = "Building upkeep", text = "What buildings cost each month.",
		steps = cost_steps(), city = true,
		apply = function(v)
			-- upkeep has no modifier for "every building": the game adds up the building's own, its class's and its
			-- category's (Building:GetUpkeep), so the rule is written for every building class
			local classes = building_classes()
			for i = 1, #classes do SetModifier(change(v), "Upkeep", classes[i], SOURCE) end
			SCALE.rescale()
		end },
	{ id = "cost", group = "economy", name = "Building cost", text = "What new buildings cost.",
		steps = cost_steps(), city = true,
		apply = function(v)
			local classes = building_classes()
			for i = 1, #classes do SetModifier(change(v), "MoneyCost", classes[i], SOURCE) end
			SCALE.rescale()
			-- the game always charges a tenth, except for classes in this table of its own (build_process.lua)
			local free = rawget(_G, "IgnoreZeroCostBuilding")
			if type(free) ~= "table" then return end
			local d = game_data()
			if v <= 0 then
				d.free = d.free or {}
				for i = 1, #classes do
					if not free[classes[i]] then
						free[classes[i]] = true
						d.free[classes[i]] = true
					end
				end
			elseif d.free then
				for name in pairs(d.free) do free[name] = nil end
				d.free = nil
			end
		end },
	{ id = "blueprint", group = "economy", name = "Blueprint cost", text = "What blueprints cost.",
		steps = cost_steps(), city = true,
		apply = function(v) SetModifier(change(v), "BlueprintCost", "", SOURCE) SCALE.rescale() end },
	{ id = "edicts", group = "economy", name = "Edict cost", text = "What it costs to issue an edict.",
		steps = cost_steps(), city = true,
		apply = function(v) SetModifier(change(v), "EdictCost", "", SOURCE) SCALE.rescale() end },	-- (Edict:GetCost adds this to the edict's own)
	{ id = "buildtime", group = "economy", name = "Construction time", text = "How long new buildings take to build.",
		steps = percent_steps(25, 50, 75, 150, 200, 300), city = true,	-- (read when a building is placed: Scaffolding:SetBuilding)
		apply = function(v) SetModifier(change(v), "BuildingPoints", "", SOURCE) end },
	{ id = "exports", group = "economy", name = "Export prices", text = "What your exports sell for. Import prices change too.",
		steps = percent_steps(50, 75, 125, 150, 200), city = true,	-- (GetImportCost starts from the export price)
		apply = function(v) SetModifier(change(v), "ExportCost", "", SOURCE) end },
	{ id = "aid", group = "economy", name = "Foreign aid", text = "The money you get from the US and the USSR each year.",
		steps = percent_steps(0, 50, 150, 200, 300), city = true,	-- (the game pays none to a treasury of $50,000 or more)
		apply = function(v) SetModifier(change(v), "ForeignAid", "", SOURCE) end },
	{ id = "spending", group = "economy", name = "Tourist spending", text = "How much money tourists spend.",
		steps = percent_steps(50, 75, 125, 150, 200), city = true,
		apply = function(v) SetModifier(change(v), "TouristSpendingLimit", "All", SOURCE) end },
	{ id = "newcomers", group = "rules", name = "Immigration", text = "How many people move to your island.",
		steps = percent_steps(50, 150, 200, 300), city = true,
		-- twice a year one to eight people come if there is work for them (community.lua, GetMigration); this moves the eight,
		-- which the game changes by adding, not in percent
		apply = function(v) SetModifier((rawget(_G, "MigrationBase") or 8) * (v - 100) / 100, "Migration", "", SOURCE) end },
	{ id = "couples", group = "rules", name = "Same-sex couples", text = "Original game: 20% are gay. They marry once Same-Sex Marriages is passed.",
		steps = { { 20, "Default" }, { 0, "0%" }, { 10, "10%" }, { 30, "30%" }, { 40, "40%" }, { 50, "50%" }, { 60, "60%" }, { 70, "70%" }, { 80, "80%" }, { 90, "90%" }, { 100, "100%" } }, city = true,
		apply = function() end },	-- read as each new person is made (OnMsg.ClassesGenerate, Citizen.Init)
	{ id = "votes", group = "rules", name = "Election support", text = "Makes people more or less likely to vote for you.",
		steps = { { 0, "Default" }, { -20, "-20" }, { -10, "-10" }, { 10, "+10" }, { 20, "+20" } }, city = true,
		apply = function(v) SetModifier(v, "AdditionalElectSupport", "", SOURCE) end },	-- (points in the sum each voter makes: Needs.lua)
	{ id = "rebels", group = "rules", name = "Rebel attacks", text = "How often rebels attack, if you have any.",
		steps = { { 100, "Default" }, { 50, "Half as often" }, { 200, "Twice as often" } }, city = true,
		-- the game has a number for the time between two attacks, and difficulty and traits add to it. Ours is a share of
		-- whatever they make of it, so that together they never come to no time at all
		apply = function(v)
			SetModifier(0, "RebelAttackInterval", "", SOURCE)
			local others = 100 + (GetModifier("RebelAttackInterval", "") or 0)
			if v ~= 100 and others > 0 then SetModifier(others * 100 / v - others, "RebelAttackInterval", "", SOURCE) end
		end },
	{ id = "speed", group = "comfort", name = "Fastest speed", text = "Raises the top game speed.",
		steps = { { GAME_FASTEST, "Default (4x)" }, { 8000, "8x" }, { 16000, "16x" } },
		apply = function(v)
			local speeds = const.GameSpeeds
			local was = speeds[4]
			if was == v then return end
			speeds[4] = v
			-- running at the fastest step right now: carry on at the new one
			if rawget(_G, "ActiveGameSpeedIdx") == 4 and GetTimeFactor() == was then SetTimeFactor(v) end
		end },
	{ id = "god", group = "rules", name = "God mode", text = "No elections, rebels or coups, and money refills monthly. No achievements.",
		steps = { { "game", "Default" }, { "on", "On" } }, city = true,
		apply = function(v)
			local d = game_data()
			if v == "on" then
				if not GameSettings.GodMode then
					GameSettings.GodMode = true
					d.god = true	-- ours to take back
				end
			elseif d.god then
				GameSettings.GodMode = false
				d.god = nil
			end
		end },
	{ id = "score", group = "rules", name = "Keep score when cheating", text = "Normally, using a cheat drops your mission score to 0.",
		std = "keep", steps = { { "game", "Off" }, { "keep", "On" } },
		apply = function() end },	-- read where the game asks (wrap_score)
	{ id = "roads", group = "building", name = "Road slopes", text = "How steep a road can be.",
		steps = { { "normal", "Default" }, { "bit", "A bit steeper" }, { "steeper", "Steeper" }, { "steep", "Very steep" }, { "any", "No limit" } }, std = "bit",
		apply = function(v)
			-- two numbers the road tool reads each time it judges a piece: climb along the road and tilt across it.
			-- "normal" is the game's own for both, "bit" the game's climb with 25 degrees of tilt (t4roads.lua reads G.tilt)
			local roads, limits = rawget(_G, "g_T4ROADS"), SLOPES[v]
			if roads and rawget(_G, "T4RoadsApply") then
				roads.tilt = limits and limits[2] or GAME_TILT
				T4RoadsApply()
			else
				const.RoadMaxTiltAngle = limits and limits[2] or GAME_TILT
			end
			const.RoadMaxSlopeAngle = limits and limits[1] or GAME_CLIMB
		end },
	{ id = "ground", group = "building", name = "Where you can build", text = "Build on closed-off land and steeper ground.", two_lines = "translated",
		steps = { { "game", "Default" }, { "more", "More land" }, { "much", "Even more" }, { "all", "Almost anywhere" } }, city = true,
		apply = function(v)
			rawset(construction, "GetObstructObjects", GROUND[v] and judge_ground or nil)
			open_land(GROUND[v] ~= nil)
		end,
		note = function(v)
			if v == "game" and game_data().land_kept then return "The extra land stays open in this city, because you built on it." end
		end },
	{ id = "placing", group = "building", name = "Placing buildings", text = "Move buildings in smaller steps.",
		steps = { { "game", "Default" }, { "finer", "Smaller steps" }, { "free", "Tiny steps" } }, std = "free",
		apply = function() rawset(construction, "snap_grid", GRID[placing("placing")]) end },
	{ id = "turning", group = "building", name = "Rotating buildings", text = "How far a building turns each time.",
		steps = { { "game", "Default" }, { "double", "Half as far" }, { "fine", "5 degrees" } }, std = "double",
		apply = function()
			local on = placing("turning") ~= "game"
			rawset(construction, "GetRotationStep", on and turn_step or nil)
			rawset(construction, "StepRotate", on and turn or nil)
		end },
	{ id = "oldbuildings", group = "building", name = "Keep old buildings", text = "Adds a link in the build menu back to the buildings that new ones replaced.",
		steps = { { "game", "Default" }, { "keep", "On" } }, std = "keep",
		apply = function() end },	-- read when the game asks (see "Old buildings" below)
	{ id = "police", group = "rules", name = "Police and robbers", text = "What the police do when they catch a robber.",
		steps = { { "game", "Default" }, { "arrest", "Arrest" }, { "shoot", "Shoot" } },
		apply = function() end },	-- read when it happens (police_order)
	{ id = "turbine", group = "economy", name = "Wind turbine power", text = "How much power each wind turbine makes.",
		steps = percent_steps(50, 150, 200, 300),
		apply = function()	-- read when a turbine is asked for its power (OnMsg.ClassesGenerate); tell the network
			local power = rawget(_G, "PowerControl")
			if playing() and power and power.power_plants and power:GetPlantsCount() > 0 then power:CheckNewResources() end
		end },
	{ id = "scene", group = "weather", name = "Weather and time of day", mix = true,	-- sets the next three together (SCENES)
		text = "Pick one, or set your own with the three options below.",
		steps = { { "game", "Default" }, { "morningrain", "Morning rain" }, { "season", "Rainy season" }, { "rainday", "Rain all day" }, { "nightrain", "Rain at night" },
			{ "sound", "Sound of rain" }, { "morning", "Endless morning" }, { "day", "Endless day" }, { "sunset", "Endless sunset" }, { "night", "Endless night" },
			{ "own", "Custom" } },
		note = function(v) return SCENES[v] and SCENES[v].text or v == "own" and "Your own mix of the options below." or nil end },
	{ id = "sky", group = "weather", name = "Time of day", text = "Stops the clock at one time of day.",
		steps = { { "game", "Default" }, { "h0", "12 AM" }, { "h2", "2 AM" }, { "h4", "4 AM" }, { "h6", "6 AM" }, { "h8", "8 AM" }, { "h10", "10 AM" },
			{ "h12", "12 PM" }, { "h14", "2 PM" }, { "h16", "4 PM" }, { "h18", "6 PM" }, { "h20", "8 PM" }, { "h22", "10 PM" } }, city = true,
		again = true, apply = function() rain_chosen() end },
	{ id = "nightfall", group = "weather", name = "Nights", text = "How much of each day is night. Goes well with building lights.",
		steps = { { 0, "0%" }, { 10, "10%" }, { 20, "20%" }, { 30, "30%" }, { 40, "40%" }, { 50, "50%" }, { 60, "60%" }, { 70, "70%" }, { 80, "80%" }, { 90, "90%" }, { 100, "100%" } }, city = true,
		again = true, apply = function() nights_chosen() end,
		note = function(v) return v ~= 0 and T4RulesGet("sky") ~= "game" and "Has no effect while Time of day is set." or nil end },
	{ id = "dark", group = "graphics", name = "Night darkness", text = "How dark the nights are. Darker nights make the city's lights stand out.",
		steps = { { 100, "Default" }, { 91, "Slightly dark" }, { 82, "Dark" }, { 78, "Darker" }, { 75, "Darkest" } }, std = 82, orig = 100,	-- (Dark from the start: the owner, 2026-12-30; a step already picked stays)
		again = true, apply = function(v)
			if v < 100 or G.night_changed then G.night_look() end
		end },
	{ id = "weather", group = "weather", name = "Weather", text = "Keeps the same weather at every time of day.",
		steps = { { "game", "Default" }, { "clear", "Clear" }, { "cloudy", "Cloudy" }, { "light", "Light rain" }, { "rain", "Rain" },
			{ "heavy", "Heavy rain" }, { "storm", "Storm" } }, city = true,
		again = true, apply = function() rain_chosen() end,
		note = function(v) return v == "storm" and "Thunder more often, and it rains through disasters too." or nil end },
	{ id = "rainshow", group = "weather", name = "Rain effects", text = "See and hear the rain, or leave some of it out.",
		steps = { { "both", "Default" }, { "nodrops", "No raindrops" }, { "sound", "Sound only" }, { "picture", "Visuals only" } }, city = true,
		again = true, apply = function() rain_chosen() end },
	{ id = "rainamount", group = "weather", name = "Rain intensity", text = "How many raindrops fall.",
		steps = { { 100, "Default" }, { 0, "0%" }, { 25, "25%" }, { 50, "50%" }, { 75, "75%" }, { 125, "125%" }, { 150, "150%" }, { 200, "200%" } }, std = 50, orig = 100, city = true,	-- (half: the owner's own pick, 2027-01-01)
		again = true, apply = function() rain_chosen() end },
	{ id = "raindrops", group = "weather", name = "Raindrops", text = "How bright the falling drops look.",
		steps = { { "original", "Default" }, { "darker", "Darker drops" }, { "mod", "Brighter drops" } }, std = "darker", city = true,
		again = true, apply = function() rain_chosen() end },
	{ id = "bright", group = "graphics", name = "Brightness", text = "How bright the island is.",
		steps = { { 100, "Default" }, { 70, "70%" }, { 80, "80%" }, { 90, "90%" }, { 110, "110%" }, { 120, "120%" }, { 130, "130%" } },
		again = true, apply = light_again },
	{ id = "contrast", group = "graphics", name = "Day Contrast", text = "The difference between light and dark by day.",
		steps = { { 100, "Default" }, { 80, "80%" }, { 90, "90%" }, { 110, "110%" }, { 120, "120%" }, { 130, "130%" } },
		again = true, apply = light_again },
	{ id = "nightcontrast", group = "graphics", name = "Night Contrast", text = "The difference between light and dark at night.",
		steps = { { 100, "Default" }, { 80, "80%" }, { 90, "90%" }, { 110, "110%" }, { 120, "120%" }, { 130, "130%" } },
		again = true, apply = light_again },
	{ id = "color", group = "graphics", name = "Color", text = "How strong the colors are.",
		steps = { { 100, "Default" }, { 0, "Black and white" }, { 50, "50%" }, { 75, "75%" }, { 110, "110%" }, { 120, "120%" }, { 130, "130%" }, { 150, "150%" } },
		again = true, apply = function() show_color() end },
	{ id = "nights", group = "graphics", name = "Colorful nights", text = "Nights are less gray but just as dark.",
		steps = { { 0, "Off" }, { 188, "Low" }, { 168, "Medium" }, { 128, "Max" } }, std = 128,	-- 47%, 32% and 0% gray instead of 64%
		again = true, apply = function(v)
			if v > 0 or G.nights_on then color_nights(v) end
		end },
	{ id = "blacks", group = "graphics", name = "Daylight Blacks", text = "Deeper shadows by day, with less glare.",
		steps = { { "game", "Default" }, { 115, "Deeper" }, { 108, "Deepest" } }, std = 108, orig = "game",
		again = true, apply = light_again },	-- read where the lighting goes to the engine (deepen)
	{ id = "bloom", group = "graphics", name = "Bloom", text = "The glow around bright things.",
		steps = { { "game", "Default" }, { 0, "Off" }, { 30, "Low" }, { 60, "Medium" }, { 100, "High" } }, std = 30, orig = "game",
		again = true, apply = function(v)
			if v ~= "game" or G.bloom_on then set_bloom(v) end
		end },
	{ id = "uibright", group = "graphics", name = "UI brightness", text = "How bright the menus and panels are.",
		steps = { { 100, "Default" }, { 60, "60%" }, { 70, "70%" }, { 80, "80%" }, { 90, "90%" }, { 110, "110%" }, { 120, "120%" } }, needs = "g_T4TONE",
		apply = function(v)
			g_T4GFX.ui_bright = v
			if g_T4GFX.apply_tone then g_T4GFX.apply_tone() end
		end },
	{ id = "uicontrast", group = "graphics", name = "UI contrast", text = "Softer or sharper menus and panels.",
		steps = { { 100, "Default" }, { 60, "60%" }, { 70, "70%" }, { 80, "80%" }, { 90, "90%" }, { 115, "115%" }, { 130, "130%" } }, needs = "g_T4TONE",
		apply = function(v)
			g_T4GFX.ui_contrast = v
			if g_T4GFX.apply_tone then g_T4GFX.apply_tone() end
		end },
	{ id = "haze", group = "graphics", name = "Haze", text = "The haze in the distance.",
		steps = { { 100, "100%" }, { 50, "50%" }, { 25, "25%" }, { 0, "0%" } },
		again = true, apply = light_again },	-- read where the lighting goes to the engine (wrap_haze)
	{ id = "zoom", group = "comfort", name = "Zoom out", text = "How far out the camera can zoom.",
		steps = { { 100, "100%" }, { 125, "125%" }, { 150, "150%" }, { 200, "200%" } },
		again = true, apply = function(v)
			-- the limit is one number in the camera's table of settings; the camera takes the table as a whole
			-- (the game hands it over itself whenever a map has loaded)
			local max = GAME_ZOOM * v / 100
			if G.zoom_set == max and hr.RTSCamera.MaxZoom == max then return end
			hr.RTSCamera.MaxZoom = max
			G.zoom_set = max
			if rawget(_G, "GetInGameInterface") and GetInGameInterface() then
				LoadCameraSettings()
				if cameraRTS.GetZoom() > max then cameraRTS.SetZoom(max, 0) end
			end
		end },
	{ id = "sharp", group = "graphics", name = "Sharpening", text = "Crisper textures and edges.",
		steps = { { 0, "Off" }, { 1, "Low" }, { 2, "Medium" }, { 3, "High" } }, std = 1, small = 0, needs = "g_T4GFX",
		apply = function(v)	-- t4gfx.lua does it. (Until 2026-12-27 this chose larger textures, hr.MipmapLodBias, which nobody could see at 4K)
			g_T4GFX.sharpen = v
			if g_T4GFX.apply_sharp then g_T4GFX.apply_sharp() end
		end },
	{ id = "shade", group = "graphics", name = "Ambient occlusion", text = "Soft shading in corners and under ledges.",
		steps = { { 0, "Off" }, { 100, "Low" }, { 170, "Medium" }, { 280, "High" }, { 450, "Very high" } }, std = 100, small = 0, needs = "g_T4GFX",
		apply = function(v)	-- t4gfx.lua does it: the engine's own effect, which the game ships switched off
			g_T4GFX.shade = v
			if g_T4GFX.apply_shade then g_T4GFX.apply_shade() end
		end,
		note = function(v) return v == 0 and g_T4GFX.max_in_use and "Low right now, because Detail is set to Max in Options." or nil end },
	{ id = "touch", group = "comfort", name = "Touchscreen mode", text = "Drag to move the map, use large buttons, and tap a second time to build.", two_lines = "translated", own = true,
		steps = { { "off", "Off" }, { "on", "On" } }, needs = "g_T4TOUCH",
		apply = function(v)
			local touch = rawget(_G, "g_T4TOUCH")
			if touch and touch.switch then touch.switch(v == "on") end
		end },
	{ id = "shake", group = "comfort", name = "Camera shake", text = "The camera shakes during earthquakes, eruptions and explosions.", two_lines = "translated",
		std = "gentle", steps = { { "game", "Default" }, { "gentle", "Gentler" }, { "off", "Off" } },
		apply = function() end },	-- read when it happens (OnMsg.ClassesGenerate, wrap_shake)
	{ id = "flash", group = "comfort", name = "Lightning flashes", text = "Dimmer flashes, and fewer of them.",
		steps = { { "full", "Default" }, { "soft", "Soft" }, { "glow", "Gentle glow" }, { "off", "Off" } }, std = "soft", needs = "g_T4GFX",
		apply = function(v)	-- t4gfx.lua draws the flashes; "Soft" is the two numbers at the top of that file
			local gfx = g_T4GFX
			if G.soft_flash == nil then G.soft_flash, G.soft_every = gfx.lightning_flash or 100, gfx.lightning_every or false end
			local glow = v == "glow" and gfx.start_glow and true or false	-- (an older t4gfx.lua has none: no flashes, then)
			gfx.lightning_glow = glow
			gfx.lightning_flash = (v == "off" or v == "glow") and 0 or v == "full" and 100 or G.soft_flash
			gfx.lightning_every = v ~= "full" and G.soft_every
		end,
		note = function(v)
			return v == "glow" and "The sky slowly brightens and fades. No flashes." or v == "off" and "No flashes." or v == "full" and "Bright white flashes, as the game shipped." or nil
		end },
	{ id = "messages", group = "comfort", name = "Message time", text = "How long messages stay on screen.",
		steps = { { 100, "Default" }, { 200, "2x as long" }, { 300, "3x as long" } },
		apply = function() end },	-- read once a second (OnMsg.ClassesGenerate)
	{ id = "lamps", group = "graphics", name = "Building lights", text = "Lights up buildings from below at sunset and at night.",
		steps = { { "off", "Off" }, { "some", "Attractions only" }, { "all", "All buildings" } }, std = "all", small = "off", needs = "g_T4GFX", city = true,
		apply = function() lights_chosen() end,
		note = function(v) return v == "some" and "Attractions, hotels, restaurants, pubs, landmarks and airports." or nil end },
	{ id = "lampstrength", group = "graphics", name = "Light brightness", text = "How bright the building lights are.",
		steps = { { "low", "Low" }, { "mediumlow", "Medium low" }, { "medium", "Medium" }, { "high", "High" } }, std = "medium", orig = "medium", needs = "g_T4GFX", city = true,
		apply = function() lights_chosen() end,
		note = function() return T4RulesGet("lamps") == "off" and "Building lights are off right now." or nil end },
	{ id = "lampdetail", group = "graphics", name = "Light detail", text = "Low uses fewer, wider lights and is faster in large cities.",
		steps = { { "max", "Max" }, { "off", "High" }, { "on", "Low" } }, std = "off", orig = "off", needs = "g_T4GFX", city = true,
		apply = function() lights_chosen() end,
		note = function()	-- (only the long list of lights has lamps far away: t4gfx.lua, many)
			if T4RulesGet("lamps") == "off" then return "Building lights are off right now." end
			local n = rawget(_G, "g_T4GFX") and g_T4GFX.many_lamps
			if n ~= nil and not (type(n) == "number" and n > 200) then return "Needs Setup's game program fix. Without it only nearby buildings are lit." end
		end },
	{ id = "headlights", group = "weather", name = "Headlights", text = "Cars light up the road at sunset and at night.",
		steps = { { "off", "Off" }, { "on", "On" } }, std = "on", small = "off", needs = "g_T4GFX", city = true,
		apply = function(v)
			local gfx = rawget(_G, "g_T4GFX")
			if gfx and gfx.headlights then gfx.headlights(v == "on") end
		end },
	{ id = "clear", group = "comfort", name = "Building transparency", text = "How close you can get before a building turns see-through.", two_lines = "translated",
		std = "nearer", steps = { { "game", "Default" }, { "nearer", "Nearer" }, { "farther", "Farther" }, { "never", "Never" } }, needs = "g_T4GFX",
		apply = function(v)
			local gfx = rawget(_G, "g_T4GFX")
			if gfx then gfx.see_through = v end
		end },
	{ id = "looks", group = "building", name = "Building style automation", text = "A different style for each new apartment building.",
		std = "vary", steps = { { "game", "Default" }, { "vary", "Random" }, { "color", "Random, no gray" } },
		apply = function(v)
			rawset(construction, "Place", v ~= "game" and place_and_change or nil)
			rawset(construction, "Activate", v ~= "game" and activate_in_color or nil)
		end },
	{ id = "paint", group = "building", name = "Building color automation", text = "Paints buildings in different colors for you. Repaint picks another color.", two_lines = "translated",
		steps = { { "off", "Off" }, { "blocks", "Apartments" }, { "all", "Homes and public" } }, std = "all", city = true,
		apply = function() paint_chosen() end },
	{ id = "pollution", group = "rules", name = "Pollution", text = "How much your island pollutes. A change takes a few months to show.",
		steps = cost_steps(), city = true,
		apply = function(v) SetModifier(change(v), "Pollution", "", SOURCE) end },
	{ id = "travel", group = "rules", name = "Private cars", text = "How much people drive.", two_lines = true,
		steps = { { "game", "Default" }, { "less", "Fewer" }, { "none", "None" } },
		apply = function(v)	-- (who takes one, and the price of the metro: OnMsg.ClassesGenerate)
			metro_early(v ~= "game")
			if not rawget(_G, "UseCarThreshold") then return end
			if G.car_from == nil then G.car_from = UseCarThreshold end
			UseCarThreshold = v == "less" and Max(G.car_from, WALK_INSTEAD) or G.car_from
		end,
		note = function(v)
			return v == "less" and "People walk short trips and use the metro more. Metro stations are cheaper and available from the start." or
				v == "none" and "Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it." or nil
		end },
	{ id = "happiness", group = "rules", name = "Happiness", text = "Makes everyone happier or less happy.",
		steps = { { 0, "Default" }, { -20, "-20" }, { -10, "-10" }, { 10, "+10" }, { 20, "+20" } }, city = true,
		apply = function(v) SetModifier(v, "Happiness", "Cheats", SOURCE) end },	-- (what the game adds to everyone's happiness)
	{ id = "disasters", group = "scaling", name = "Random disasters", text = "Storms, earthquakes, fires, epidemics and recessions.",
		steps = { { "game", "Default" }, { "off", "Off" } },
		apply = function() end },	-- read when one is about to start (OnMsg.ClassesGenerate)
	{ id = "soundtrack", group = "music", name = "Soundtrack", text = "Chill skips the two most intense songs.",
		steps = { { "all", "All songs" }, { "chill", "Chill" }, { "mine", "My music only" }, { "pick", "Custom" } },
		apply = function() set_songs() end,
		note = function(v)
			if v ~= "mine" then return end
			return #(G.own_songs or {}) > 0 and "Plays only the songs you added."
				or "You haven't added any songs yet, so the game's songs keep playing. See below to add yours."
		end },
	-- The game's texts in another language (t4_lang.lua). The file holds the choice, not the settings: it is read before them.
	{ id = "language", group = "fonts", name = "Language", text = "For all of the game's texts. Counts from the next start.", own = true,
		steps = { { "game", "Default" } }, needs = "g_T4LANGFILES",
		get = function() return T4LanguageChosen() end,
		apply = function(v) T4LanguagePick(v) end },
	-- Another typeface (t4fonts.lua). The steps are made at the start, from the fonts that are there (font_steps).
	{ id = "font", group = "fonts", name = "Font", text = "For all of the game's texts.", own = true,
		steps = { { "game", "Default" } }, needs = "g_T4FONTS",
		apply = function(v) T4FontUse(v ~= "game" and v or false, T4RulesGet("fontsize")) end },
	{ id = "fontsize", group = "fonts", name = "Font Size", text = "For other fonts. The menus were drawn for a narrow font, so larger letters may not fit.", own = true,
		steps = { { "fit", "Fit to menus" }, { "larger", "Larger" }, { "full", "Full size" } }, needs = "g_T4FONTS",
		apply = function(v) if T4RulesGet("font") ~= "game" then T4FontUse(T4RulesGet("font"), v) end end },
	-- The mod's own corrections. On, or off as the game shipped.
	{ id = "traffic", group = "fixes", name = "Traffic fixes", text = "Cars keep intersections clear and drive around traffic jams.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_T4TRAFFIC",
		apply = function(v)
			switch("g_T4TRAFFIC", { "keep_junctions_clear", "quick_start", "empty_cars_vanish_unseen", "walk_past_queues", "avoid_jams" }, v == "fix")
		end },
	{ id = "bugs", group = "fixes", name = "Game bug fixes", text = "Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made",
		apply = function(v) G.bugs.edict(v == "fix") end },
	{ id = "openroads", group = "building", name = "Roads in more places", text = "Build roads on land the map keeps closed.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_T4ROADS",
		note = function()
			local r = rawget(_G, "g_T4ROADS")
			if r and not r.patched then return "Needs Setup's game program fix." end
		end,
		apply = function(v)	-- (how steep a road may lie is "Road slopes")
			switch("g_T4ROADS", { "ignore_mask" }, v == "fix")
			if rawget(_G, "T4RoadsApply") then T4RoadsApply() end
		end },
	{ id = "charts", group = "fixes", name = "Chart fixes", text = "Corrects lines and years in the almanac charts, and makes the colors easier to tell apart.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_UI4K",
		apply = function(v)
			switch("g_UI4K", { "fix_housing_graph", "fix_graph_lines", "fix_graph_history", "fix_graph_years", "fit_graphs", "colorblind_charts", "colorblind_cursors" }, v == "fix")
		end },
	{ id = "needpage", group = "fixes", name = "People in Need page", text = "Adds an almanac page about people who need help.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_T4PEOPLE", english = true,
		apply = function(v) switch("g_T4PEOPLE", { "people_page" }, v == "fix") end },
	{ id = "thoughts", group = "fixes", name = "Detailed citizen thoughts", text = "People have more on their minds, based on their own lives.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_T4CITIZENS", english = "thoughts",
		apply = function(v) switch("g_T4CITIZENS", { "thoughts", "on_my_mind", "diary", "tourists" }, v == "fix") end },
	{ id = "names", group = "fixes", name = "More names", text = "Adds Caribbean names for new citizens.",
		steps = { { "fix", "On" }, { "made", "Off" } }, orig = "made", needs = "g_T4CITIZENS", english = "names",
		apply = function(v) switch("g_T4CITIZENS", { "names" }, v == "fix") end },
	{ id = "social", group = "comfort", name = "Remove Twitter and Facebook", text = "Their buttons and links in the menus.",
		steps = { { "gone", "On" }, { "game", "Off" } }, orig = "game",
		apply = function(v) G.social(v == "gone") end },
}
do	-- the order they are shown in
	local order = {}
	for i, id in ipairs{
		"allcosts", "allincome", "recruits", "crimes", "invasion", "disasters", "edictlimit", "rampyears", "rampincome", "rampmoney", "rampwhat",	-- Game Rules
		"happiness", "newcomers", "couples", "votes", "rebels", "police", "pollution", "god", "score", "travel",	-- Island Life
		"cost", "buildtime", "upkeep", "blueprint", "edicts", "exports", "aid", "spending", "turbine",	-- Economy
		"ground", "openroads", "roads", "placing", "turning", "oldbuildings", "looks", "paint",	-- Building
		"bright", "contrast", "nightcontrast", "blacks", "color", "uibright", "uicontrast", "sharp", "shade", "bloom", "haze", "nights",	-- Visuals: the picture,
		"dark", "lamps", "lampstrength", "lampdetail",	-- and the night
		"scene", "sky", "weather", "rainshow", "rainamount", "raindrops", "nightfall", "headlights",	-- Time and Weather, beside the picture
		"zoom", "clear", "speed", "messages", "shake", "flash", "touch", "social",	-- Comfort
		"soundtrack",
		"language", "font", "fontsize",	-- Language and Fonts
		"traffic", "charts", "bugs", "needpage", "thoughts", "names",	-- Fixes and Extras
	} do order[id] = i end
	table.sort(RULES, function(a, b) return (order[a.id] or 99) < (order[b.id] or 99) end)
end
G.rules = RULES	-- (for the test scripts)

local function rule_of(id)
	for i = 1, #RULES do
		if RULES[i].id == id then return RULES[i] end
	end
end

local function step_of(rule, value)
	for i = 1, #rule.steps do
		if rule.steps[i][1] == value then return i end
	end
end

-- What a rule is set to until the player chooses: the mod's own pick for it (std), else its first step, which is the
-- game's own way or, for the mod's corrections, On. On a phone's chip or without a graphics chip (t4gfx.lua,
-- card_level) the two effects that cost the card something wait to be switched on (small).
local function standard(rule)
	if rule.small ~= nil then
		local gfx = rawget(_G, "g_T4GFX")
		local ok, level = pcall(gfx and gfx.card_level or error)
		if ok and level == "Medium" then return rule.small end
	end
	if rule.std ~= nil then return rule.std end
	return rule.steps[1][1]
end
-- The way the game shipped.
local function shipped(rule)
	if rule.orig ~= nil then return rule.orig end
	return rule.steps[1][1]
end

G.standard, G.shipped = standard, shipped	-- (for the tests)

-- the fonts to choose from: the game's own, two more it brings along, and what the player put in
local function font_steps()
	local rule = rule_of("font")
	if not rule or not rawget(_G, "T4FontList") then return end
	rule.steps = { { "game", "Default" } }
	for _, f in ipairs(T4FontList()) do
		if f.family and not f.trouble then rule.steps[#rule.steps + 1] = { f.family, f.name } end
	end
end

-- the languages whose texts are there
function G.language_steps()
	local rule = rule_of("language")
	if not rule or not rawget(_G, "T4LanguageList") then return end
	local named = { chinese = "Chinese", russian = "Russian", arabic = "Arabic" }
	local list = T4LanguageList()
	-- (with one language of the game's own, "Default" stands for it; with several, each has its name)
	rule.steps = list[1] and list[1].game and {} or { { "game", "Default" } }
	for _, one in ipairs(list) do rule.steps[#rule.steps + 1] = { one.id, named[one.id] or one.name } end
	-- (going back to standard: the language the game is in now, never just the first of the list)
	rule.std = nil
	if list[1] and list[1].game then
		local ok, now = pcall(rawget(_G, "GetLanguage"))
		now = ok and type(now) == "string" and string.lower(now)
		for _, one in ipairs(list) do
			if one.id == now then rule.std = now end
		end
	end
end

-- The choice in force for a rule: the remembered one if it is still one of the steps, else the standard one.
function T4RulesGet(id)
	local rule = rule_of(id)
	if not rule then return end
	if rule.mix then return scene_now() end
	if rule.get then return rule.get() end
	local v = choices(id)[id]
	if v == nil or not step_of(rule, v) then return standard(rule) end
	return v
end

local function apply(rule, value)
	if rule.city and not playing() then return true end
	local ok, err = pcall(rule.apply, value)
	if not ok then failed("rule " .. rule.id, err) end
	return ok
end

-- Picks a step of a rule: remembered and made so; true if it took.
local set_rule
function set_rule(id, value)
	local rule = rule_of(id)
	if id == "sky" and G.OLD_SKY[value] then value = G.OLD_SKY[value]	-- (the words of older versions, for other mods)
	elseif id == "rain" then id, value, rule = "weather", value == "storm" and "storm" or value == "always" and "rain" or "game", rule_of("weather") end
	if not rule or not step_of(rule, value) then return false end
	if rule.mix then	-- several at once; "my own mix" is what there is already
		local scene, all = SCENES[value], true
		for _, part in ipairs(value ~= "own" and SCENE_PARTS or {}) do
			local v = scene and scene[part] or standard(rule_of(part))
			local was = T4RulesGet(part)
			if v ~= was and not set_rule(part, v) then all = false end
		end
		return all
	end
	local was = T4RulesGet(id)
	choices(id)[id] = value
	if not apply(rule, value) then
		choices(id)[id] = was
		apply(rule, was)
		return false
	end
	G.changes = G.changes + 1
	return true
end

-- The same, and written to the settings file.
function T4RulesSet(id, value)
	local ok = set_rule(id, value)
	if ok then remember() end
	return ok
end

---------------------------------------------------------------------------------------------------
-- presets: many rules at once. "set" names steps; the rules it does not name go to what the mod starts with (rest =
-- "standard"), to the way the game shipped (rest = "orig"), or stay as they are (no rest). leave: groups and rules it never touches.

local PRESETS = {
	{ id = "cozy", name = "Cozy", rest = "standard", leave = { graphics = true, weather = true, zoom = true, clear = true },
		text = "A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements.",
		set = { ground = "much", roads = "steeper", turning = "fine", looks = "color", pollution = 25, travel = "less", happiness = 10, turbine = 200,
			god = "on", disasters = "off", speed = 8000, soundtrack = "chill", shake = "off", flash = "glow", messages = 200 } },
	{ id = "standard", name = "Recommended", rest = "standard",
		text = "All the fixes, better graphics and freer building. This is what you start with." },
	{ id = "original", name = "Default", rest = "orig",
		text = "Everything the way the game shipped, bugs included, except that the bigger interface stays." },
	{ id = "free", name = "Free Building",
		text = "Buildings and blueprints are free and can go almost anywhere. Changes nothing else.",
		set = { cost = 0, blueprint = 0, ground = "all", placing = "free", turning = "fine", looks = "vary" } },
	{ id = "eyes", name = "Easy on the Eyes",
		text = "No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else.",
		set = { shake = "off", flash = "off", haze = 50, messages = 200 } },
}
G.presets = PRESETS	-- (for the test scripts)

local function preset_value(preset, rule)
	if rule.mix or rule.own then return end	-- (its parts are rules of their own; or it goes by the player's screen, not by taste)
	local v = preset.set and preset.set[rule.id]
	if v ~= nil and step_of(rule, v) then return v end
	if preset.leave and (preset.leave[rule.group] or preset.leave[rule.id]) or not preset.rest then return end
	return (preset.rest == "orig" and shipped or standard)(rule)
end
local function preset_in_use(preset)
	for i = 1, #RULES do
		local v = preset_value(preset, RULES[i])
		if v ~= nil and v ~= T4RulesGet(RULES[i].id) then return false end
	end
	return true
end
local function preset_of(id) return PRESETS[table.find(PRESETS, "id", id)] end
function T4RulesPresetInUse(id) return preset_in_use(preset_of(id)) end

-- Sets a preset (or, with a table of choices, those), remembers what was there before, writes the file once.
local function set_many(value_of)
	local before, all = {}, true
	for i = 1, #RULES do if not RULES[i].mix then before[RULES[i].id] = T4RulesGet(RULES[i].id) end end
	before.songs_off = choices().songs_off	-- (the ticks of "Custom": a saved preset brings its own)
	for i = 1, #RULES do
		local v = value_of(RULES[i])
		if v ~= nil and v ~= before[RULES[i].id] and not set_rule(RULES[i].id, v) then all = false end
	end
	G.before = before
	remember()
	return all
end
function T4RulesPreset(id)
	local preset = preset_of(id)
	return preset and set_many(function(rule) return preset_value(preset, rule) end) or false
end
function T4RulesBefore()	-- back to the choices before the last preset; a second time: forward again
	local before = G.before
	if not before then return false end
	local songs = before.songs_off
	local ok = set_many(function(rule) return before[rule.id] end)
	choices().songs_off = songs
	if T4RulesGet("soundtrack") == "pick" then set_rule("soundtrack", "pick") end
	remember()
	return ok
end

---------------------------------------------------------------------------------------------------
-- A player's own presets (the page "My Presets"): every option as it stands, under a name. Kept in the player's entry
-- in the settings file, so each profile sees only its own. Language and touchscreen mode are not in them.
do
	-- where the list is: the player's entry; with no profile, the settings file itself
	local function mine()
		local entry = G.player_entry()
		if entry then return entry.presets end
		local storage = rawget(_G, "DeveloperStorage")
		if type(storage) ~= "table" then
			G.own_presets = G.own_presets or {}
			return G.own_presets
		end
		if type(storage.T4Presets) ~= "table" then storage.T4Presets = {} end
		return storage.T4Presets
	end
	local function find(name)
		local list = mine()
		local i = table.find(list, "name", name)
		return i and list[i], i, list
	end
	local function held(rule) return not (rule.mix or rule.get or G.shared(rule.id)) end
	local function ticks(t)
		local out = {}
		for path, off in pairs(type(t) == "table" and t or {}) do if off then out[path] = true end end
		return out
	end
	local function same_ticks(a, b)
		for path in pairs(a) do if not b[path] then return false end end
		for path in pairs(b) do if not a[path] then return false end end
		return true
	end

	-- what can be typed as a name: no signs the game's text lines read as commands, no spaces at the ends
	function G.preset_name(typed)
		local name = string.gsub(typed or "", "[<>%[%]\r\n\t]", "")
		return (string.gsub(string.gsub(name, "^%s+", ""), "%s+$", ""))
	end
	function T4RulesMyPresets() return mine() end
	function T4RulesMyPreset(name) return (find(name)) end
	-- every option as it is now, under this name; a preset of that name is replaced where it stands
	function T4RulesSavePreset(name)
		name = G.preset_name(name)
		if name == "" then return false end
		local choices_now = {}
		for i = 1, #RULES do
			if held(RULES[i]) then choices_now[RULES[i].id] = T4RulesGet(RULES[i].id) end
		end
		local preset = { name = name, choices = choices_now }
		if choices_now.soundtrack == "pick" then preset.songs_off = ticks(choices().songs_off) end
		local _, i, list = find(name)
		list[i or #list + 1] = preset
		remember()
		return true
	end
	function T4RulesDeletePreset(name)
		local _, i, list = find(name)
		if not i then return false end
		table.remove(list, i)
		remember()
		return true
	end
	-- true: everything the preset holds, and this game still offers, is set like that now
	function T4RulesMyPresetInUse(name)
		local preset = find(name)
		if not preset then return false end
		for i = 1, #RULES do
			local rule = RULES[i]
			local v = preset.choices[rule.id]
			if v ~= nil and held(rule) and step_of(rule, v) and v ~= T4RulesGet(rule.id) then return false end
		end
		if preset.choices.soundtrack == "pick" then return same_ticks(ticks(preset.songs_off), ticks(choices().songs_off)) end
		return true
	end
	function T4RulesLoadPreset(name)
		local preset = find(name)
		if not preset then return false end
		local ok = set_many(function(rule) if held(rule) then return preset.choices[rule.id] end end)
		if preset.choices.soundtrack == "pick" then
			choices().songs_off = ticks(preset.songs_off)
			set_rule("soundtrack", "pick")
			remember()
		end
		return ok
	end
end
local function is_changed(rule) return T4RulesGet(rule.id) ~= standard(rule) end
G.is_changed = is_changed	-- (for the tests)
local function changed_rules()
	local list = {}
	for i = 1, #RULES do
		if not RULES[i].mix and is_changed(RULES[i]) then list[#list + 1] = RULES[i] end
	end
	return list
end

-- Every remembered choice, set in the game that just started or loaded (or, with nothing loaded, the rules that
-- need no city). A save made under other choices comes out under today's.
-- light_only: just the rules about the sky, the light and the camera (again), and those of other mods, whose
-- needs are not known here.
local function apply_all(light_only)
	G.loading, G.put_off = true, nil
	G.gray_menu, G.color_preview, G.gray_thread = false, false, false
	for i = 1, #RULES do
		local rule = RULES[i]
		if not rule.mix and (not light_only or rule.again or rule.extra) then apply(rule, T4RulesGet(rule.id)) end
	end
	G.loading = nil
	G.do_put_off()
	G.applied_for = G.player() or false
	if not playing() then return end
	if light_only then G.relit = G.relit + 1 else G.applied = G.applied + 1 end
end
G.apply_all = apply_all

-- Another profile was picked on the main menu: its choices are set. (The game loads a profile's own file right
-- after picking it, and says so with the message below.)
function G.player_changed()
	if not G.started or (G.player() or false) == G.applied_for then return end
	G.before = nil
	apply_all()
end
function OnMsg.AccountStorageChanged() pcall(G.player_changed) end

-- What a used cheat says of itself ("+ 100,000 dollars") is stored in the save in the words of whoever used it
-- (CheatCodes.lua): in a city from a Russian copy, eight question marks in place of "dollars". How often it was used
-- is stored too, so the line is made again the way the game made it: the first time, every further time, how much.
local CHEAT_LINES = {
	muchopesos = { "[[15059][+ 100,000 dollars][]]", "[[15058][+ %d1 money][]]", 100000 },
	pesosgrande = { "[[28678][+ 1,000,000 dollars][]]", "[[15058][+ %d1 money][]]", 1000000 },
	whiskey = { "[[15063][+ 20 relation\n with US][]]", "[[15062][+ %d1 relation\n with US][]]", 20 },
	nowhiskey = { "[[15067][- 20 relation\n with US][]]", "[[15066][- %d1 relation\n with US][]]", 20 },
	vodka = { "[[15071][+ 20 relation\n with USSR][]]", "[[15070][+ %d1 relation\n with USSR][]]", 20 },
	novodka = { "[[15075][- 20 relation\n with USSR][]]", "[[15074][- %d1 relation\n with USSR][]]", 20 },
	pachangasi = { "[[15866][+ 10 happiness][]]", "[[15865][+ %d1 happiness][]]", 10 },
}
local function write_cheats_again()
	local used = rawget(_G, "ActiveCheats")
	if type(used) ~= "table" then return end
	for id, line in pairs(CHEAT_LINES) do
		local one = used[id]
		if type(one) == "table" and type(one.num) == "number" and one.num >= 1 and one.descr then
			local text = one.num == 1 and Translate(line[1]) or Translatef(line[2], one.num * line[3])
			if type(text) == "string" and text ~= "" then one.descr = text end
		end
	end
end

function OnMsg.LoadGame()
	pcall(own_look)
	pcall(write_cheats_again)
	apply_all()
	G.loaded = true
end
-- A new city comes here only, so everything is set. A loaded one comes here a moment after OnMsg.LoadGame
-- (UI/uiLoadGameDlg.lua), with everything set already. In between the game has done its own part of loading: its
-- routines for OnMsg.LoadGame, which run after ours (this file is read before the game's), start the lighting and the
-- music afresh and hand the camera its settings, and then the sky of the hour is put up once more. Nothing there
-- touches prices, rules, buildings or lamps, so only the rules about sky, light and camera are set a second time.
function OnMsg.EnteringGameplay(from)
	local loaded = G.loaded and from == "LoadGame"
	G.loaded = nil
	apply_all(loaded)
end

-- The mission score. Three places ask this one question and show or store 0 after a yes (Mission.lua, the
-- victory screen twice). The cheats themselves, and everything else that reads them, are left alone.
local function wrap_score()
	local asked = rawget(_G, "AreAnyCheatsUsed")
	-- (the game reads its Lua a second time once the add-ons are known, and its own function is back then)
	if type(asked) ~= "function" or asked == G.score_question then return end
	G.score_question = function(...)
		if T4RulesGet("score") == "keep" and rawget(_G, "GameType") ~= "ChallengeOnline" then return false end
		return asked(...)
	end
	rawset(_G, "AreAnyCheatsUsed", G.score_question)
end

-- Haze. Ten times a second the game hands the lighting it has mixed to the engine through this one function
-- (Game/LightmodelManager.lua); the table it hands over is made new each time, so thinning its fog changes
-- nothing else. Brightness and contrast go the same way.
local function wrap_haze()
	local set = rawget(_G, "DoSetLightmodel")
	if type(set) ~= "function" or set == G.haze_set then return end
	G.haze_set = function(view, lm_buf, time, ...)
		-- The engine blends from one light to the next by the game's clock (exe 1.06 at 00681BF3), and that stands still
		-- while the options are open: a choice would only show after closing them. So it is sent to be there at once.
		if G.rules_window then time = 0 end
		if type(lm_buf) == "table" then
			if view == 1 then
				G.light = { buf = lm_buf, fog = lm_buf.fog_density, gain = lm_buf.gain, gamma = lm_buf.gamma,
					lift = lm_buf.lift, glow = lm_buf.pp_bloom_strength }
			end
			local ok, err = pcall(add_light, lm_buf)
			if not ok and not G.light_failed then
				G.light_failed = true
				failed("time of day and weather", err)
			end
			local share, density = T4RulesGet("haze"), lm_buf.fog_density
			if share ~= 100 and type(density) == "number" then lm_buf.fog_density = density * share / 100 end
			ok, err = pcall(grade_light, lm_buf)
			if not ok and not G.grade_failed then
				G.grade_failed = true	-- (said once, not ten times a second)
				failed("brightness and contrast", err)
			end
			ok, err = pcall(G.deepen, lm_buf)
			if not ok and not G.blacks_failed then
				G.blacks_failed = true
				failed("daylight blacks", err)
			end
		end
		return set(view, lm_buf, time, ...)
	end
	rawset(_G, "DoSetLightmodel", G.haze_set)
end

-- Camera shake. The game throws the camera around for as long as an earthquake lasts (Classes/Disasters.lua,
-- ShakeCamera: up to 15 m to any side, a new place every 30 to 80 thousandths of a second), and the routine that called
-- waits for it. With "Off" the same time passes with the camera left alone. "Gentler" sways it: a quarter as far, and
-- about ten times as slowly. The waiting is handed over as a last call, and the swaying runs in a thread of its own
-- that no save keeps, so a game saved during an earthquake holds nothing of this file.
local SWAY = { percent = 25, across = 900, along = 1300, swell = 1500 }	-- how far; the time of one sway; how long it takes to begin and to end
local function sway(time, force)
	if G.swaying then G.swaying.stop = true end
	local mine = { stop = false }
	G.swaying = mine
	local size, began, clock, last = force * SWAY.percent / 100, GameTime(), 0, point(0, 0, 0)
	CreateRealTimeThread(function()
		local before = RealTime()
		while true do
			local gone, now = GameTime() - began, RealTime()
			if not IsPaused() then clock = clock + Clamp(now - before, 0, 100) end
			before = now
			if not cameraRTS.IsActive() then break end	-- (a film, or first person: the camera is put back by whoever has it)
			local ended = mine.stop or gone >= time or gone < 0
			local far = ended and 0 or size * Clamp(Min(gone, time - gone) * 1000 / Max(Min(SWAY.swell, time / 3), 1), 0, 1000) / 1000
			local off = point(far * sin(clock % SWAY.across * 21600 / SWAY.across) / 4096, far * sin(clock % SWAY.along * 21600 / SWAY.along) / 4096, 0)
			local eye, look = cameraRTS.GetPosLookAt()	-- (the player may have moved it meanwhile)
			cameraRTS.SetCamera(eye - last + off, look - last + off, 0)
			last = off
			if ended then break end
			Sleep(15)
		end
		if G.swaying == mine then G.swaying = false end
	end)
end
G.sway = sway	-- (for the tests)
local function still(shake)
	return function(self, time, force, ...)
		local rule = T4RulesGet("shake")
		if type(time) == "number" then
			local walk = rawget(_G, "g_T4WALK")
			if walk and walk.state and walk.shake then	-- in first person the ground shakes, not the camera in the air
				if rule ~= "off" then pcall(walk.shake, time, force or 1000, rule == "gentle") end
				return Sleep(Max(time, 0))
			end
			if rule == "off" then return Sleep(Max(time, 0)) end
			if rule == "gentle" then
				local ok, err = pcall(sway, time, force or 1000)
				if ok then return Sleep(Max(time, 0)) end
				failed("gentler shake", err)
			end
		end
		return shake(self, time, force, ...)
	end
end
-- The space shuttle's start has a shake of its own (HGE/Camera.lua); without an answer its caller stops asking.
local function wrap_shake()
	local shake = rawget(_G, "CameraShake")
	if type(shake) ~= "function" or shake == G.camera_shake then return end
	G.camera_shake = function(pos, power, ...)
		local rule = T4RulesGet("shake")
		if rule == "off" then return end
		if rule == "gentle" and type(power) == "number" then power = power / 3 end
		return shake(pos, power, ...)
	end
	rawset(_G, "CameraShake", G.camera_shake)
end

-- Messages at the top of the screen go after 20 seconds, or after 10 if others are waiting. Both are made longer.
-- When more than three are waiting the ten seconds are the game's again: the news would be old by the time it shows.
local GAME_LEAST, GAME_MOST = 10000, 20000	-- OnScreenNotesDlg:PostInit
local function message_time(dlg)
	local share = T4RulesGet("messages")
	if share == 100 and not dlg.T4RulesTime then return end
	dlg.T4RulesTime = share ~= 100
	dlg.max_time = GAME_MOST * share / 100
	dlg.min_time = #dlg.waiting > 3 and GAME_LEAST or GAME_LEAST * share / 100
end

-- Police. A robber who runs into the police rolls a die (Criminal:RunFromPolice). With a rule set, the nearest
-- officer gets the order instead: the game's own arrest, the one the player's arrest button gives, or the game's
-- own Policeman:Shootout, a routine it never uses (walk up, one shot). Nothing here waits, so a saved game never
-- holds a half-finished step of this file. An arrest needs a free cell: without one the die is rolled as always.
local wanted = setmetatable({}, { __mode = "k" })	-- robber -> game time of the order, so it is given once
local shot = setmetatable({}, { __mode = "k" })
local function police_order(robber, policemen, rule)
	if wanted[robber] and GameTime() - wanted[robber] < 10000 then return true end
	if type(policemen) ~= "table" or #policemen == 0 then return false end
	if rule == "arrest" and not GetPrisonCell(robber) then return false end
	local closest = robber:GetClosestPolicemen(policemen)
	if not IsValid(closest) or not closest:IsKindOf("Policeman") then return false end
	wanted[robber] = GameTime()
	G.orders = G.orders + 1
	if rule == "shoot" then
		shot[robber] = GameTime()
		closest:SetCommand("Shootout", robber)
	else
		closest:SetCommand("DoArrest", robber)
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- the window: the almanac's wide frame. On the left the groups, large enough to hit easily; on the right the page
-- of the group: rules with a drop-down list each, the presets, or the songs. "All" has every rule from A to Z,
-- "Changed" the ones that are not at the mod's standard, so nothing a player has set can hide.

local W = { w = 995, h = 650, left = 62, right = 250, top = 86, list = 766, group = 42, row = 78, tight = 46, snug = 44, two = 66, preset = 88, song = 30 }
-- The Visuals page is a narrow window at the left edge, so that the island can be seen beside it: the picture's options
-- with their lists, time and weather in a second column, the text of one option at the foot (the one under the pointer,
-- or the last one changed), and the camera can be moved. The columns are as wide as the words in the player's language
-- (T4RulesList:Measure); where two would cover more than half the screen there is one, and time and weather on a page 2.
-- (The owner, 2027-01-01: "bleed into a second column if necessary. As long as the user has at least half the screen".)
local SIDE = { w = 634, x = 0, left = 50, name = 170, list = 220, top = 66, row = 31, text = 533, rows = 15,	-- (the frame's
	combo = 180, gap = 10, right = 410, wide = 180, margin = 40, head = 28, stack = 54 }	-- picture has about 1/23 of empty edge)
local ROWS = 6	-- rules on a page
local TIGHT_ROWS = 10	-- and in a group whose texts take one line (TIGHT); one that needs two there has `two_lines` and gets a taller one ("translated": in English one line will do)
local TIGHT = { rules = true, economy = true, building = true, scaling = true, comfort = true }
local BOX_INK = RGB(1, 52, 78)	-- the text of the game's drop-down boxes (UI/ControlSets/uiComboBox.lua)
local SONG_ROWS = 8	-- songs in a column, two columns on a page
local FONT_ROWS = 6	-- fonts, the same way
G.MINE = { rows = 8, row = 38, top = 210 }	-- a player's own presets (in G: the file is near Lua's limit of 200 locals)
local GROUPS = {
	{ "presets", "Presets" }, { "mine", "My Presets" }, { "scaling", "Game Rules" }, { "rules", "People and Politics" }, { "economy", "Economy" }, { "building", "Building" },
	{ "graphics", "Visuals" }, { "comfort", "Comfort" }, { "music", "Music" }, { "fonts", "Fonts" },
	{ "fixes", "Fixes and Extras" }, { "all", "All Options" }, { "changed", "Changed" },
	{ "report", "Updates and Reporting Problems" },
}
G.groups = GROUPS	-- (for the test scripts)

---------------------------------------------------------------------------------------------------
-- options of other mods: a page "Other Mods", there as soon as somebody has put one into the table T4RulesExtra. It does not
-- matter whether that file is read before this one or after it, and without this mod the table simply lies there unused:
--
--	T4RulesExtra = rawget(_G, "T4RulesExtra") or {}
--	T4RulesExtra[#T4RulesExtra + 1] = {
--		id = "mymod_vacation",		-- the name it is remembered by: letters, figures and _, with something of your own in front
--		name = "Longer vacations",	-- about 28 characters fit
--		text = "Tourists stay longer on your island.",	-- up to 105 characters, two lines
--		steps = { { 11, "Off" }, { 18, "On" } },	-- { value, what the list shows }, two or more; the first is the way the game has it
--		apply = function(value) TouristsVacationMonths = value end,
--	}
--
-- apply is called with the value in force when the game starts, when a city is started or loaded, and at every choice, so it
-- must not mind being called twice. city = true: only while a city is there. note = function(value): another text for each
-- step. T4RulesGet("mymod_vacation") gives the value in force. The choice is kept in the settings file with all the others,
-- and no preset touches it. What is wrong with an option is said in the game's log, and the rest of the menu stays as it is.
--
-- Files can go where any loose file can, or into ADDON_DIR (%APPDATA%\Tropico 4\megamod\Add-ons). The .lua files in
-- there are read with this one, at the start of the game, and the page lists them: each can be switched off, and moved up. They
-- are read from the top of the list down, so where two change the same thing, the lower one wins. The first line of a file, if
-- it is a comment, says in the list what the file does. The mod's Setup never touches that folder.
local ADDON_DIR = LAND_DIR .. "Add-ons/"
-- The player's order and what is switched off stand in a small text file beside them, one name a line, "-" in front of one
-- that is off: the settings file is not read yet when the add-ons are, and this one can be put right by hand.
local ADDON_ORDER = ADDON_DIR .. "Load Order.txt"
local function read_text(path)
	local ok, text = pcall(function()
		local f = io.open(path, "rb")
		local all = f:read("*a")
		f:close()
		return all
	end)
	return ok and type(text) == "string" and text or ""
end
local function addon_list()	-- the files that are there, in the player's order, new ones last
	pcall(io.createpath, ADDON_DIR)
	local ok, found = pcall(io.listfiles, ADDON_DIR, "*.lua", "")
	local there, names, kept = {}, {}, {}
	for i = 1, ok and type(found) == "table" and #found or 0 do
		local name = string.match(tostring(found[i]), "([^/\\]+)%.[lL][uU][aA]$")
		if name then there[name] = found[i] names[#names + 1] = name end
	end
	table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
	for minus, name in string.gmatch(io.exists(ADDON_ORDER) and read_text(ADDON_ORDER) or "", "(%-?)%s*([^\r\n]+)") do
		if there[name] then
			kept[#kept + 1] = { name = name, path = there[name], on = minus == "" }
			there[name] = nil
		end
	end
	for _, name in ipairs(names) do if there[name] then kept[#kept + 1] = { name = name, path = there[name], on = true } end end
	return kept
end
local function keep_addons(list)
	local lines = {}
	for i, one in ipairs(list) do lines[i] = (one.on and "" or "-") .. one.name end
	local ok, err = pcall(function()
		local f = io.open(ADDON_ORDER, "wb")
		f:write(table.concat(lines, "\r\n") .. "\r\n")
		f:close()
	end)
	if not ok then failed("order of the add-ons", err) end
end
local function addon_text(path)	-- its first line, if that is a comment
	return string.sub(string.match(read_text(path), "^[\128-\255]*%-%-+%s*([^\r\n]+)") or "", 1, 160)
end
local function read_addons()
	local list = addon_list()
	G.addons_read, G.addons_wrong = {}, {}
	for _, one in ipairs(list) do
		if one.on then
			local fine, err = pdofile(one.path)
			G.addons_wrong[one.name] = not fine
			G.addons_read[#G.addons_read + 1] = one.name
			print("[T4RULES] add-on " .. one.name .. (fine and ": read" or ": " .. tostring(err)))
		else
			print("[T4RULES] add-on " .. one.name .. ": switched off")
		end
	end
end
local function addons_waiting(list)	-- true: the list is no longer what was read when the game started
	local now = {}
	for _, one in ipairs(list) do if one.on then now[#now + 1] = one.name end end
	return table.concat(now, "|") ~= table.concat(G.addons_read or {}, "|")
end
G.addon_list, G.keep_addons, G.addon_text, G.addons_waiting = addon_list, keep_addons, addon_text, addons_waiting	-- (for the tests)

local function wrong_with(e)
	if type(e) ~= "table" then return "not a table" end
	if type(e.id) ~= "string" or not string.find(e.id, "^[%w_]+$") then return "id has to be a name of letters, figures and _" end
	if type(e.name) ~= "string" or type(e.text) ~= "string" then return "name and text have to be texts" end
	if type(e.apply) ~= "function" then return "apply has to be a function" end
	if type(e.steps) ~= "table" or #e.steps < 2 then return "steps has to list two choices or more" end
	for i, step in ipairs(e.steps) do
		if type(step) ~= "table" or type(step[1]) ~= "number" and type(step[1]) ~= "string" or type(step[2]) ~= "string" then
			return "step " .. i .. " has to be { number or text, text }"
		end
	end
end
local function take_extras()
	for i = #RULES, 1, -1 do if RULES[i].extra then table.remove(RULES, i) end end
	for i = #GROUPS, 1, -1 do
		if GROUPS[i][1] == "mods" or GROUPS[i][1] == "fonts" and not rawget(_G, "T4FontList") then table.remove(GROUPS, i)
		elseif GROUPS[i][1] == "fonts" then GROUPS[i][2] = rule_of("language") and "Language and Fonts" or "Fonts" end	-- (no text files, no choice of language)
	end
	local extras, taken = rawget(_G, "T4RulesExtra"), {}
	for i = type(extras) == "table" and #extras or 0, 1, -1 do	-- (a file read twice is in there twice: the last one counts)
		local e = extras[i]
		local wrong = wrong_with(e)
		if not wrong and not taken[e.id] then
			if rule_of(e.id) then
				wrong = "this mod has an option of that name"
			else
				taken[e.id] = true
				local note = type(e.note) == "function" and function(v)
					local ok, text = pcall(e.note, v)
					return ok and type(text) == "string" and text or nil
				end or nil
				table.insert(taken, 1, { id = e.id, group = "mods", name = e.name, text = e.text, steps = e.steps, apply = e.apply,
					note = note, city = e.city and true or nil, own = true, extra = true })
			end
		end
		if wrong then print("[T4RULES] option of another mod, " .. tostring(type(e) == "table" and e.id or i) .. ": " .. wrong) end
	end
	for i = 1, #taken do RULES[#RULES + 1] = taken[i] end
	if #taken > 0 or #addon_list() > 0 then table.insert(GROUPS, table.find(GROUPS, 1, "all") or #GROUPS + 1, { "mods", "Other Mods" }) end
	G.extras = #taken
end
G.take_extras = take_extras	-- (for the tests)
local function button(self, x, text)
	local b = TropicoButton:new(self)	-- set up like the buttons of the game's Cheats window
	b:SetPos(self:GetPos() + point(x, 580))
	b:SetSize(point(133, 32))
	b:SetBackgroundColor(RGBA(0, 0, 0, 0))
	b:SetImage("")
	b:SetImageType("aaaa")
	b:SetStretch(true)
	b:SetText(text)
	b:SetTextColorDisabled(RGBA(127, 127, 127, 255))
	b:SetFontStyle("ButtonDefault")
	return b
end
-- Back: from one of our pages to the pause menu it was opened from. The menu is closed by then (menu_entries), so a new
-- one is opened. Close and Escape go to the game.
local function back_to_menu(self)
	self:Close()
	if rawget(self, "main_menu") then return end	-- (opened from the main menu, which comes back by itself)
	local ui = GetInGameInterface()
	if ui and ui:IsVisible() and not GetDialog("InGameMainMenuWizard") then	-- (not while a disaster's film runs)
		local ok, err = pcall(OpenDialog, "InGameMainMenuWizard")
		if not ok then failed("back to the pause menu", err) end
	end
end
G.back_to_menu = back_to_menu	-- (for the tests)
local function back_button(self, x)
	local b = button(self, x, Translate("[[20115][BACK][GameUIMenuDesigner]]"))
	b.OnButtonPressed = function() back_to_menu(self) end
	return b
end
local function label(self, x, y, w, h, font, prefix, class)
	local t = (class or TropicoStaticText):new(self)
	t:SetPos(self:GetPos() + point(x, y))
	t:SetSize(point(w, h))
	t:SetFontStyle(font)
	if prefix then t:SetTextPrefix(prefix) end
	return t
end
local function drop_down(self, x, y)
	local list = TropicoComboBox:new(self)	-- set up like the lists of the options screen
	list:SetPos(self:GetPos() + point(x, y))
	list:SetSize(point(180, 160))
	list:SetFontStyle("Pregame18")
	list:SetAutosizeLimit(12)	-- (rows before it needs a scroll bar; the longest has eleven)
	list:SetButtonImage("UI/combobutton.tga")
	list:SetEditFrameImage("")
	list:SetEditImgCenterRectangle(box(60, 0, 116, 35))
	list:SetListFrameImage("UI/dropmenu.tga")
	list:SetListImgCenterRectangle(box(60, 36, 116, 73))
	list:SetButtonPadding(3)
	list:SetItemsPadding(point(5, 5))
	list:SetScrollBar(true)
	list:SetScrollButtonImage("")
	list:SetScrollThumbImage("ui/scrollthumbvertical.tga")
	list:SetScrollBackImage("ui/scroll back vertical.tga")
	list:SetScrollAutohide(true)
	list:SetScrollPadding(3)
	-- The list drops below its box. The window may have moved since the box was made, and in the lower rows the
	-- list would leave the screen: there it goes above the box.
	list.OnComboOpen = function(this)
		this:SetDropdownPos()
		local drop = this.drop_dialog
		if drop.box:maxy() > UIL.GetScreenSize():maxy() then
			drop:SetPos(point(drop.box:minx(), this.box:miny() - drop.box:sizey()))
		end
	end
	return list
end

---------------------------------------------------------------------------------------------------
-- "Report a Problem": what the report says about the game and the mod. No names, no folders, nothing about the city.

G.mod_version = "7"	-- (tools/build_release.py checks it against the Setup's)
local REPORT_PAGE = "https://github.com/emulable/tropico-4-megamod/issues/new"

local function report_details()
	local t, ui, fonts = {}, rawget(_G, "g_UI4K"), rawget(_G, "g_T4FONTS")
	local function line(name, value) if value ~= nil and value ~= "" then t[#t + 1] = name .. ": " .. tostring(value) end end
	line("Mod", G.mod_version .. (ui and (ui.patched and ", exe part on" or ", exe part off") or ""))
	line("Language", (string.gsub(language(), "^%l", string.upper)))
	if ui then
		line("Screen", tostring(ui.real_w) .. " x " .. tostring(ui.real_h) .. ", UI scale " .. tostring(ui.num) .. "/" .. tostring(ui.den))
	end
	line("Font", fonts and fonts.current and fonts.current.family or nil)
	local addons = {}
	for _, one in ipairs(addon_list()) do if one.on then addons[#addons + 1] = one.name end end
	line("Other mods", table.concat(addons, ", "))
	local set = {}
	for _, rule in ipairs(changed_rules()) do set[#set + 1] = rule.id .. " " .. tostring(T4RulesGet(rule.id)) end
	line("Changed options", #set > 0 and table.concat(set, ", ") or "none")
	for _, name in ipairs{ "g_T4RULES", "g_T4GFX", "g_T4FONTS", "g_T4WALK", "g_T4TRAFFIC", "g_T4CITIZENS", "g_T4PEOPLE", "g_T4CURSOR" } do
		local part = rawget(_G, name)
		local n = type(part) == "table" and rawget(part, "errors")
		if type(n) == "number" and n > 0 then
			line("Errors in " .. string.sub(name, 3), n .. (rawget(part, "last_error") and " (" .. string.sub(tostring(part.last_error), 1, 160) .. ")" or ""))
		end
	end
	return table.concat(t, "\n")
end
local function report_text()
	return "**What happened?**\n\n\n**What did you expect?**\n\n\n**Does it happen every time?**\n\n\n**Steam or GOG? Windows, Steam Deck, Linux or Mac?**\n\n\n(A screenshot helps. You can paste one right here.)\n\n---\n" .. report_details()
end
local function report_address()
	local function safe(text) return (string.gsub(text, "[^%w%-_%.~]", function(c) return string.format("%%%02X", string.byte(c)) end)) end
	local address = REPORT_PAGE .. "?body=" .. safe(report_text())
	return #address < 3900 and address or REPORT_PAGE	-- (Windows is handed 4,096 characters at most)
end
G.report_address = report_address	-- (for the tests)
local function open_report()
	local ok, err = pcall(OpenAddress, report_address())
	if not ok then failed("opening GitHub", err) end
end

-- Updating. "Check for updates" starts Setup's updater (update.ps1, which the mod's folder holds). With the game
-- running, the updater leaves update-request.txt in AppData; this side saves the city, says so in update-ready.txt and
-- quits. After installing, the updater leaves update-resume.txt and starts the game again, and the save is loaded.
do
	local U = { dir = "AppData/megamod/", save = "modupdate.sav", program = "megamod/Update Tropico 4 Megamod.cmd" }
	G.update = U
	local function write(name, text)
		local f = io.open(U.dir .. name, "w")
		if f then f:write(text) f:close() end
		return f and true or false
	end
	local function read(name)
		local f = io.open(U.dir .. name)
		if not f then return end
		local text = f:read("*a")
		f:close()
		os.remove(U.dir .. name)
		return text
	end
	function U.installed() return io.exists(U.program) and true or false end
	function U.open()
		if not U.installed() then return pcall(OpenAddress, G.releases) end
		return pcall(OpenAddress, ConvertToOSPath(U.program))
	end
	function U.close_for_update()
		local game = rawget(_G, "GetInGameInterface")
		local save = game and game() and rawget(_G, "ExecuteSaveGame") and not rawget(_G, "g_ObserverMode") and not IsDemo()
		if save then
			U.saved = false
			if not ExecuteSaveGame(U.save, T("Before the update") .. " (" .. GetDateTranslated() .. ")") then
				return write("update-ready.txt", "failed")
			end
			for i = 1, 600 do
				if U.saved then break end
				Sleep(200)
			end
			if not U.saved then return write("update-ready.txt", "failed") end
			Sleep(2000)
		end
		if write("update-ready.txt", save and U.save or "-") then _G.quit() end
	end
	local function watch()
		-- The note is only taken up at the moment of loading: the game reads the mod twice on its way up, and the first
		-- reading's watcher is thrown away.
		if io.exists(U.dir .. "update-resume.txt") then
			-- the main menu comes first: asked for before it, a load is dropped without a word
			for i = 1, 600 do
				if GetDialog("MainMenuWizard") then break end
				local asleep = RealTime()
				Sleep(200)
				if RealTime() == asleep then return end
			end
			Sleep(2000)
			if string.find(read("update-resume.txt") or "", "%.sav") then
				ExecuteLoadGame(save_folder_path .. "/" .. U.save)
			end
		end
		while true do
			local asleep = RealTime()
			Sleep(1000)
			if RealTime() == asleep then return end	-- (no clock: the tests stand in for the game)
			if io.exists(U.dir .. "update-request.txt") then
				os.remove(U.dir .. "update-request.txt")
				U.close_for_update()	-- (no pcall: it sleeps)
			end
		end
	end
	function OnMsg.Postsave() U.saved = true end
	if rawget(_G, "CreateRealTimeThread") and rawget(_G, "ConvertToOSPath") then
		local old = rawget(_G, "g_T4UPDATE_THREAD")
		if old and IsValidThread(old) then DeleteThread(old) end
		rawset(_G, "g_T4UPDATE_THREAD", CreateRealTimeThread(watch))
	end
end

-- What needs the program fix or Setup's painted apartments is listed all the same when it isn't there, with
-- "(not installed)" after its name and the download page in place of a list. (Fields of G, not locals: the file is
-- near Lua's limit of 200.)
G.releases = "https://github.com/emulable/tropico-4-megamod/releases"
do
	local function ui(field)
		local u = rawget(_G, "g_UI4K")
		return not u or u[field] and true or false
	end
	local function roads()
		local r = rawget(_G, "g_T4ROADS")
		if r then return r.patched and true or false end
		return ui("patched")
	end
	local function painted()	-- the masks that Setup's "Painted apartments" writes from the game's own files
		local ok, there = pcall(function()
			local f = io.open("textures/74340000000000000000000000000001.dds", "rb")
			if f then f:close() end
			return f and true or false
		end)
		return not ok or there	-- (if the file can't be asked for, nothing is said to be missing)
	end
	local ROWS_MISSING = {
		{ group = "building", name = "Roads on closed-off land", text = "Build roads across land the map keeps closed.", there = roads },
		{ group = "building", name = "Striped apartments", text = "Gives apartment walls their own colors.", there = painted },
		{ group = "comfort", name = "Borderless full screen", text = "A window with no frame over the whole screen.", there = function() return ui("window_fix") end },
		{ group = "comfort", name = "Large city crash fix", text = "Stops a crash in very large cities.", there = function() return ui("patched") end },
	}
	for _, row in ipairs(ROWS_MISSING) do row.missing = true end
	function G.missing_rows()
		local list = {}
		for _, row in ipairs(ROWS_MISSING) do
			if not row.there() then list[#list + 1] = row end
		end
		return list
	end
end

-- Old buildings. When Modern Times brings in a new building, it takes the old one's slot in the build menu and the game
-- locks the old one: LockedBuildings[old] (SA_UnlockBuildings, Game/Sequences/SequenceActions). With the option on, the
-- lock is set aside only while the game is asking, and put straight back, so the city's own list never changes and a
-- save holds nothing of ours. A category has twelve slots, so the two can't stand side by side: a link at the bottom of
-- the build menu shows the old ones in their old slots, and the same link brings the new ones back.
do
	local old_view = false	-- which of the two the build menu shows; not saved
	local function keeping() return T4RulesGet("oldbuildings") == "keep" end

	local function unlocked(class, f, ...)
		local locks = rawget(_G, "LockedBuildings")
		local lock = locks and class and locks[class]
		if not lock or not keeping() then return f(...) end
		locks[class] = nil
		local ok, result = pcall(f, ...)
		locks[class] = lock
		if not ok then error(result, 0) end
		return result
	end

	-- the slots of a category where a new building has taken an old one's place: { {old, new}, ... }
	local function replaced(category)
		local all, list = keeping() and GetCategoryBuildings(category), {}
		if not all then return list end
		for pos = 1, 12 do
			local old, new = all[pos], all[pos + 12]
			if old and new and UnlockedBuildings[new[1]] and not HiddenBuildings[old[1]] then list[#list + 1] = { old, new } end
		end
		return list
	end

	local function link(menu)
		local t = rawget(menu, "T4OldLink")
		if t then
			t:destroy()
			menu.T4OldLink = false
		end
		if not keeping() or menu.challenge_order then return end
		local category = menu:GetCategoryOrder()[menu.shown_category_idx]
		if not category or #replaced(category) == 0 then return end
		local rows = (#GetCategoryUnlockedBuildings(category) + 1) / 2
		local y = 108 * rows + 74	-- (the icons start at 76 and are 108 apart)
		local height = Max(menu:GetSize():y(), y + 54)
		menu:SetSize(point(menu:GetSize():x(), height))
		menu.idBaseFrame.idBackgroundImg:SetSize(point(900, Max(750, height)))
		local low = UIL.GetScreenSize():maxy()
		if menu:GetPos():y() + height > low then menu:SetPos(point(menu:GetPos():x(), Max(0, low - height))) end
		t = LinkStaticText:new(menu)
		t:SetPos(menu:GetPos() + point(20, y))
		t:SetSize(point(menu:GetSize():x() - 40, 26))
		t:SetFontStyle("Pregame18Bold")
		t:SetTextPrefix("<center>")
		t:SetText(T(old_view and "Show new buildings" or "Show old buildings"))
		t.OnClick = function()
			old_view = not old_view
			local ok, err = pcall(function()
				menu:ShowCategory(menu.shown_category_idx)
				menu:ShowAllPrices(true)
			end)
			if not ok then failed("old buildings", err) end
			return "break"
		end
		menu.T4OldLink = t
	end

	function OnMsg.ClassesGenerate(classdefs)
		local menu = classdefs.BuildMenu
		if menu and menu.ShowCategory and not rawget(menu, "T4OldBuildings") then
			local show, list = menu.ShowCategory, menu.ShowCategoriesTable
			menu.T4OldBuildings, menu.T4OldLink = true, false
			menu.ShowCategory = function(self, ...)
				show(self, ...)
				local ok, err = pcall(link, self)
				if not ok then failed("old buildings", err) end
			end
			menu.ShowCategoriesTable = function(self, ...)
				local t = rawget(self, "T4OldLink")
				if t then
					t:destroy()
					self.T4OldLink = false
				end
				return list(self, ...)
			end
		end
		-- a building that burns or blows up leaves a plan to rebuild it, except an outdated one
		local building = classdefs.Building
		if building and building.PlaceRuins and not rawget(building, "T4OldRuins") then
			local ruins = building.PlaceRuins
			building.T4OldRuins = true
			building.PlaceRuins = function(self, ...) return unlocked(self.class, ruins, self, ...) end
		end
	end

	function OnMsg.Autorun()
		local asks = rawget(_G, "IsDisabledBuilding")
		if asks and asks ~= G.asks_disabled then
			G.asks_disabled = function(class) return unlocked(class, asks, class) end
			IsDisabledBuilding = G.asks_disabled
		end
		local slots = rawget(_G, "GetCategoryUnlockedBuildings")
		if slots and slots ~= G.category_slots then
			G.category_slots = function(category, challenge_order)
				local list = slots(category, challenge_order)
				if not old_view or challenge_order then return list end
				for _, pair in ipairs(replaced(category)) do
					for i = 1, #list do
						if list[i][1] == pair[2][1] then list[i] = pair[1] break end
					end
				end
				return list
			end
			GetCategoryUnlockedBuildings = G.category_slots
		end
	end

	function OnMsg.LoadGame() old_view = false end
	function OnMsg.NewMapLoaded() old_view = false end
end

-- Search: the options whose name, explanation or choices hold every word typed, in any order; names come first.
function G.search(typed)
	local function fold(text)	-- (capitals of other alphabets count the same)
		local up = rawget(_G, "UTF8ToUpper") or string.upper
		local ok, out = pcall(up, text)
		return ok and type(out) == "string" and out or string.upper(text)
	end
	local words, first, then_ = {}, {}, {}
	for word in string.gmatch(fold(typed or ""), "%S+") do words[#words + 1] = word end
	if #words == 0 then return first end
	local function holds(text)
		for _, word in ipairs(words) do
			if not string.find(text, word, 1, true) then return false end
		end
		return true
	end
	for i = 1, #RULES do
		local rule = RULES[i]
		local name = fold(rule.name .. " \n " .. T(rule.name))
		if holds(name) then
			first[#first + 1] = rule
		else
			local all = { name, fold(rule.text), fold(T(rule.text)) }
			for _, step in ipairs(rule.steps) do
				all[#all + 1] = fold(step[2])
				all[#all + 1] = fold(T(step[2]))
			end
			if holds(table.concat(all, " \n ")) then then_[#then_ + 1] = rule end
		end
	end
	for _, row in ipairs(G.missing_rows()) do
		if holds(fold(row.name .. " \n " .. T(row.name) .. " \n " .. row.text .. " \n " .. T(row.text))) then then_[#then_ + 1] = row end
	end
	for _, rule in ipairs(then_) do first[#first + 1] = rule end
	return first
end

-- The Visuals page is for looking at the island. While it is open the rest of the interface is out of the way, and the rain
-- falls: the page holds the game in a pause, and the game moves its rain along by its own clock, so in a pause the drops of
-- a weather just picked are not there at all and the others hang in the air. Here they are run on the real clock
-- (SetRealtimeAnim). G.view(window) when the page opens, G.view(false) when it goes. (The owner, 2027-01-01.)
do
	-- the game's five layers, in its order, and how far below the eye each hangs (Classes/DayNightCycle.lua, RainThread)
	local PARTS = { { "RainMist", 1500 }, { "WaterSplashes", 1000 }, { "RainNearLocal", 0 }, { "RainNear", 750 }, { "RainMiddle", 3000 } }
	local V = false	-- { shut = what was hidden, own = drops put up here, was = the game's own strength of rain, sky = the weather they are for }

	local function shut(w)
		local kept = { window = w, own = rawget(w, "SetVisible"), on = true }
		V.shut[#V.shut + 1] = kept
		w:SetVisible(false, true)
		w.SetVisible = function(_, on) kept.on = on and true or false end	-- (what the game asks for meanwhile is done after)
	end

	local function gone(i)
		if V.own[i] then
			if IsValid(V.own[i]) then DoneObject(V.own[i]) end
			V.own[i] = false
		end
	end

	local function fall()
		local cycle = rawget(_G, "DayNightCycle")
		local rain = cycle and cycle.rain
		if not rain or not rain.particles or not IsPaused() then return end
		local kind, show = T4RulesGet("weather"), T4RulesGet("rainshow")
		local w = WEATHER[kind]
		local level = w and (w.rain or 0) or V.was	-- (Default: the game's own, as it was when the page opened)
		if show == "sound" then level = 0 end
		local mask = layers()
		local sky = kind .. " " .. mask .. " " .. T4RulesGet("raindrops") .. " " .. T4RulesGet("rainamount")
		if sky ~= V.sky then
			for i = 1, #PARTS do gone(i) end
			V.sky = sky
		end
		local bit = 1
		for i = 1, #PARTS do
			local theirs = rain.particles[i]
			theirs = theirs and IsValid(theirs) and theirs or false
			local wanted = level > 0 and IsFlagSet(mask, bit)
			if theirs or not wanted then gone(i) end
			local drops = theirs or V.own[i]
			if wanted and not drops then
				drops = PlaceParticles(PARTS[i][1]) or false
				if drops then drops:AttachToCamera(point(0, 2000, PARTS[i][2])) end
				V.own[i] = drops
			end
			if drops then
				drops:SetRealtimeAnim(true)
				drops:SetOpacity(wanted and (i <= 2 and level or 100) or 0)
			end
			bit = bit * 2
		end
		hr.RainIntensity = level
	end

	local function leave()
		for i = 1, #PARTS do gone(i) end
		local cycle = rawget(_G, "DayNightCycle")
		local rain = cycle and cycle.rain
		for i = 1, rain and rain.particles and #PARTS or 0 do
			local theirs = rain.particles[i]
			if theirs and IsValid(theirs) then theirs:SetRealtimeAnim(false) theirs:SetOpacity(100) end
		end
		if V.fell then hr.RainIntensity = V.was end	-- (the game brings it to the weather in force, as ever)
		for _, kept in ipairs(V.shut) do
			local w = kept.window
			w.SetVisible = kept.own
			if kept.on and not w.destroying then w:SetVisible(true, true) end
		end
		V = false
	end

	function G.view(window)
		if not window then
			if V then leave() end
			return
		end
		if V or not playing() then return end	-- (the main menu has no island)
		local ui = rawget(_G, "GetInGameInterface") and GetInGameInterface()
		if not ui or window.parent ~= ui then return end
		V = { shut = {}, own = {}, was = hr.RainIntensity, sky = false, fell = false }
		for i = 1, #ui.children do
			local w = ui.children[i]
			if w ~= window and w.visible and not w.destroying then shut(w) end
		end
		local mine = V
		CreateRealTimeThread(function()
			while V == mine do
				if IsPaused() then V.fell = true end
				local ok, err = pcall(fall)
				if not ok then failed("rain on the Visuals page", err) break end
				Sleep(100)
			end
		end)
	end
end

if rawget(_G, "DefineClass") then
	DefineClass.T4RulesList =
	{
		__parents = { "Dialog", "CameraLockDialog" },
		side = false, two = false, shown = false, wide_group = false, foot = false, warned = false, reread = false, told = false, main_menu = false, paused = false,	-- (named here, or the game's log complains when they are read)
		finder = false, finder_hint = false, typed = false, before_search = false, name_box = false,
	}

	function T4RulesList:Init()
		G.rules_window = self
		self:SetPos(point(100, 100))
		self:SetSize(point(W.w, W.h))
		local back = Image:new(self)
		back:SetPos(self:GetPos())
		back:SetSize(point(W.w, W.h))
		back:SetImage("UI/listlarge.tga")
		back:SetStretch(true)
		self.back = back
		self.idTitle = label(self, 48, 36, W.w - 96, 28, "Pregame20", "<center>")
		self.idTitle:SetText(T("Mod Options"))
		self.idBack = back_button(self, 48)
		local to_menu = self.idBack.OnButtonPressed
		self.idBack.OnButtonPressed = function()	-- (from the narrow page: to the groups)
			if self.side then self:Show(self.wide_group or "presets") else to_menu() end
		end
		self.idClose = button(self, (W.w - 133) / 2, Translate("[[27587][CLOSE][CheatsListDesigner]]"))
		self.idPrev = button(self, W.right, Translate("[[28180][PREVIOUS][AchievementListDesigner]]"))
		self.idNext = button(self, W.w - 48 - 133, Translate("[[28179][NEXT][AchievementListDesigner]]"))
		self.idPageNum = label(self, 640, 586, 160, 24, "Pregame16", "<center>")
		self.idClose.OnButtonPressed = function() self:Close() end
		self.idPrev.OnButtonPressed = function() self:Turn(-1) end
		self.idNext.OnButtonPressed = function() self:Turn(1) end
		if rawget(_G, "SingleLineEdit") then self:SearchBox() end
		local line = Window:new(self)
		line:SetPos(self:GetPos() + point(W.right - 18, W.top))
		line:SetSize(point(2, 464))
		line:SetBackgroundColor(RGBA(169, 18, 23, 160))
		self.line = line
		self.star = Image:new(self)	-- (the color alone would not do for everyone)
		self.star:SetImage("ui/starbig.tga")
		self.star:SetStretch(true)
		self.star:SetSize(point(22, 22))
		self.links = {}
		for i = 1, #GROUPS do
			local tall = Min(W.group, 450 / #GROUPS)	-- (one more group than usual: closer together)
			local link = label(self, W.left, W.top + (i - 1) * tall + 6, W.right - W.left - 26, i == #GROUPS and 2 * tall + 4 or tall - 2, "Pregame20", nil, LinkStaticText)	-- (the last name takes two lines)
			link.OnClick = function()
				self:ForgetSearch()
				self:Show(GROUPS[i][1])
				return "break"
			end
			self.links[i] = link
		end
		self.parts, self.rows, self.mine = {}, {}, {}
		self:Show(G.last_group or "presets")
		self:SetFocus()
		self:Place()
		if playing() then	-- (in the main menu there is nothing to stop)
			PauseGame()
			self.paused = true
		end
		PopupNotificationsSuspend("t4rules")
	end

	-- The box at the top right of the wide page. What is typed there is looked for in all options.
	function T4RulesList:SearchBox()
		self.finder_hint = label(self, W.w - 48 - 218, 38, 214, 22, "Pregame16")
		self.finder_hint:SetText(T("Search options"))
		local box = SingleLineEdit:new(self)
		box:SetPos(self:GetPos() + point(W.w - 48 - 222, 36))
		box:SetSize(point(222, 26))
		box:SetFontStyle("Pregame18")
		box:SetTextColor(BOX_INK)
		box:SetBackgroundColor(RGBA(1, 52, 78, 28))
		box:SetMaxLen(40)
		box.OnChange = function() self:Search(box:GetText()) end
		self.finder = box
	end

	function T4RulesList:Search(text)
		self.typed = text
		self.finder_hint:SetVisible(text == "")
		if string.find(text, "%S") then
			if self.group ~= "search" then self.before_search = self.group end
			self:Show("search")
		elseif self.group == "search" then
			self:Show(self.before_search or "presets")
		end
	end

	-- (a group was chosen: what was typed goes)
	function T4RulesList:ForgetSearch()
		if not self.finder then return end
		self.typed = false
		self.finder:SetText("")
		self.finder_hint:SetVisible(true)
	end

	function T4RulesList:OnDesktopSize()
		local shown = self.shown
		if self.side then self:Shape(true) end
		if self.shown ~= shown then self:Build() else self:Place() end
	end

	-- The narrow page's columns, by how wide the names are in the player's language.
	function T4RulesList:Measure()
		local probe = label(self, 0, 0, 900, 26, "Pregame18Bold")
		local function widest(group)
			local most = 0
			for i = 1, #RULES do
				if RULES[i].group == group then
					local ok, wide = pcall(probe.MeasureText, probe, T(RULES[i].name), 100, 100, 100, 900)
					if ok and type(wide) == "number" then most = Max(most, wide) end
				end
			end
			return most
		end
		local picture, sky = widest("graphics"), widest("weather")
		probe:destroy()
		local ok, screen = pcall(function() return UIL.GetScreenSize():maxx() end)
		SIDE.name = Clamp(picture + 10, 165, 240)
		SIDE.right = SIDE.left + SIDE.name + SIDE.combo + SIDE.gap
		SIDE.wide = Clamp(sky + 6, SIDE.combo, 230)
		SIDE.w = SIDE.right + SIDE.wide + SIDE.margin
		self.two = (SIDE.x + SIDE.w * 95 / 100) * 100 <= (ok and screen or 1365) * 51	-- (what can be seen of it)
		if not self.two then
			SIDE.name = Clamp(Max(picture, sky) + 10, 165, 240)
			SIDE.w = Max(532, SIDE.left + SIDE.name + SIDE.combo + 50)
		end
		SIDE.list = SIDE.left + SIDE.name
	end

	-- In the middle, or at the left edge of the screen.
	function T4RulesList:Place()
		self:Center()
		if self.side then self:SetPos(point(SIDE.x, Max(self:GetPos():y(), 0))) end
	end

	-- The window's two shapes. What stands on the page itself is made anew after this (Build).
	function T4RulesList:Shape(side)
		if side then self:Measure() end
		if side == (self.side or false) and (not side or SIDE.w == self.shown) then return end
		self.side, self.shown = side, side and SIDE.w or false
		local at, wide = self:GetPos(), not side
		self:SetSize(point(side and SIDE.w or W.w, W.h))
		self.back:SetPos(at)
		self.back:SetSize(point(side and SIDE.w or W.w, W.h))
		self.back:SetImage(side and "UI/ListLarge_1page.tga" or "UI/listlarge.tga")
		self.idTitle:SetPos(at + point(48, 36))
		self.idTitle:SetSize(point((side and SIDE.w or W.w) - 96, 28))
		self.idTitle:SetText(T(side and "Visuals" or "Mod Options"))
		self.idClose:SetPos(at + point(side and SIDE.w - 48 - 133 or (W.w - 133) / 2, 580))
		-- (with one column there are two pages: one of the two buttons is there at a time, between Back and Close)
		self.idPrev:SetPos(at + point(side and (SIDE.w - 133) / 2 or W.right, 580))
		self.idNext:SetPos(at + point(side and (SIDE.w - 133) / 2 or W.w - 48 - 133, 580))
		self.line:SetVisible(wide)
		self.star:SetVisible(wide)
		for i = 1, #self.links do self.links[i]:SetVisible(wide) end
		if self.finder then
			self.finder:SetVisible(wide)
			self.finder_hint:SetVisible(wide and self.finder:GetText() == "")
		end
		self:Place()
		-- (the game locks the camera a moment after the window is made, in a thread of its own; this one comes after it)
		CreateRealTimeThread(function()
			if self.destroying or G.rules_window ~= self then return end
			if self.side then UnlockCamera(self) else LockCamera(self) end
		end)
	end

	-- The rules, presets or songs of a group, in the order they are shown.
	function T4RulesList:Entries()
		local list, group = {}, self.group
		if group == "search" then return G.search(self.typed), ROWS end
		if group == "presets" then return PRESETS, 5 end
		if group == "mine" then return T4RulesMyPresets(), G.MINE.rows end
		if group == "changed" then return changed_rules(), ROWS end
		if group == "music" then
			for _, t in ipairs(game_songs() or {}) do list[#list + 1] = t.path end
			for _, path in ipairs(G.own_songs or {}) do list[#list + 1] = path end
			return list, SONG_ROWS * 2
		end
		if group == "fonts" then return T4FontList(), (rule_of("language") and FONT_ROWS - 1 or FONT_ROWS) * 2 end	-- (the language takes a row)
		if group == "report" then return list, ROWS end
		if group == "graphics" then	-- the picture, then time and weather: one page where there is room for two columns
			for _, id in ipairs{ "graphics", "weather" } do
				for i = 1, #RULES do
					if RULES[i].group == id then list[#list + 1] = RULES[i] end
				end
			end
			local picture = 0	-- (with one column the picture is page 1, however many rows it has, and time and weather page 2)
			for i = 1, #list do if list[i].group == "graphics" then picture = picture + 1 end end
			return list, self.two and Max(1, #list) or Max(picture, SIDE.rows)
		end
		if group == "mods" then	-- the files first, then the options they and others brought along
			for i, one in ipairs(addon_list()) do list[i] = { addon = one, place = i } end
		end
		for i = 1, #RULES do
			if group == "all" or RULES[i].group == group then list[#list + 1] = RULES[i] end
		end
		for _, row in ipairs(G.missing_rows()) do
			if group == "all" or row.group == group then list[#list + 1] = row end
		end
		if group == "all" then table.sort(list, function(a, b) return T(a.name) < T(b.name) end) end
		return list, group == "scaling" and TIGHT_ROWS + 1 or TIGHT[group] and TIGHT_ROWS or ROWS	-- (Game Rules: eleven, a little closer)
	end

	-- Only the lines and lists on the right are taken down and made again, and only by a click on something that
	-- stays: a group, Previous or Next.
	function T4RulesList:Show(group)
		self.group, self.page = group, 1
		if group ~= "search" then
			G.last_group = group
			if group ~= "graphics" then self.wide_group = group end
		end
		self:Shape(group == "graphics")
		pcall(preview, group == "graphics")
		local ok, err = pcall(G.view, group == "graphics" and self or false)
		if not ok then failed("the view of the island", err) end
		if group == "music" then
			pcall(io.createpath, MUSIC_DIR)
			set_songs()	-- (looks into the folder again)
		end
		self:Build()
	end

	function T4RulesList:Turn(by)
		self.page = Clamp(self.page + by, 1, self.pages)
		self:Build()
	end

	function T4RulesList:Part(window)
		self.parts[#self.parts + 1] = window
		return window
	end

	function T4RulesList:Build()
		for i = #self.parts, 1, -1 do self.parts[i]:destroy() end
		self.parts, self.rows, self.ticks, self.uses, self.fonts, self.foot, self.told = {}, {}, {}, {}, {}, false, false
		self.warned, self.mine, self.name_box = false, {}, false
		local entries, per_page = self:Entries()
		self.pages = Max(1, (#entries + per_page - 1) / per_page)
		self.page = Clamp(self.page, 1, self.pages)
		local first = (self.page - 1) * per_page
		if self.group == "presets" then
			for i = 1, #entries do self:PresetRow(entries[i], W.top + (i - 1) * W.preset) end
			self.undo = self:Part(label(self, W.right, W.top + 5 * W.preset + 2, 500, 26, "Pregame18Bold", nil, LinkStaticText))
			self.undo:SetText(T("Undo"))
			self.undo.OnClick = function()
				T4RulesBefore()
				self:Refresh()
				return "break"
			end
		elseif self.group == "mine" then
			self:MinePage(entries, first)
		elseif self.group == "music" then
			self:RuleRow(rule_of("soundtrack"), W.top)
			for i = 1, per_page do
				local path = entries[first + i]
				if path then
					self:SongRow(path, W.right + (i > SONG_ROWS and 350 or 0), W.top + 80 + ((i - 1) % SONG_ROWS) * W.song)
				end
			end
			self.playing = self:Part(label(self, W.right, W.top + 84 + SONG_ROWS * W.song, 700, 24, "Pregame18Bold"))
			self:Part(label(self, W.right, W.top + 112 + SONG_ROWS * W.song, 700, 66, "Pregame16")):SetText(
				T("Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."))
		elseif self.group == "fonts" then
			local top, rows = W.top, per_page / 2
			if rule_of("language") then
				self:RuleRow(rule_of("language"), top)
				top = top + W.row
			end
			self:RuleRow(rule_of("font"), top)
			self:RuleRow(rule_of("fontsize"), top + W.row)
			for i = 1, per_page do
				local font = entries[first + i]
				if font then
					self:FontRow(font, W.right + (i > rows and 350 or 0), top + 2 * W.row + ((i - 1) % rows) * W.song)
				end
			end
			self:Part(label(self, W.right, top + 2 * W.row + 10 + rows * W.song, 700, 112, "Pregame16")):SetText(
				T("Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game.") .. "\n" ..
				T("With other fonts some text may not fit.") ..
				(self.warned and "\n" .. T("A name in orange, marked (!), may cut off words or letters in your language.") or ""))
		elseif self.group == "report" then
			self:ReportPage()
		elseif self.side then
			local rows, under, left = 0, false, 0
			for i = 1, per_page do
				local rule = entries[first + i]
				if rule and not (self.two and rule.group == "weather") then left = left + 1 end
			end
			local pitch = Min(SIDE.row, (SIDE.text - SIDE.top) / Max(1, left))	-- (closer together where there are many)
			for i = 1, per_page do
				local rule = entries[first + i]
				if rule and self.two and rule.group == "weather" then
					if not under then
						self:Part(label(self, SIDE.right, SIDE.top + 2, SIDE.wide, 26, "Pregame20")):SetText(T("Time and Weather"))
						under = SIDE.top + SIDE.head
					end
					self:StackRow(rule, SIDE.right, under)
					under = under + SIDE.stack
				elseif rule then
					self:SideRow(rule, SIDE.top + rows * pitch)
					rows = rows + 1
				end
			end
			self.foot = self:Part(label(self, SIDE.left, SIDE.text, SIDE.w - 2 * SIDE.left, 47, "Pregame16"))
		else
			local y = W.top
			for i = 1, per_page do
				local rule = entries[first + i]
				local full = rule and (rule.two_lines == true or rule.two_lines and T(rule.text) ~= rule.text)
				local tall = self.group == "scaling" and (full and W.two or W.snug) or per_page == TIGHT_ROWS and (full and W.two or W.tight) or W.row
				if rule then self:RuleRow(rule, y, tall) end
				y = y + tall
			end
			if self.group == "mods" and addons_waiting(addon_list()) then
				self:Part(label(self, W.right, W.top + ROWS * W.row - 2, 700, 24, "Pregame18Bold")):SetText(T("Changes to this list count from the next start of the game."))
			end
			if #entries == 0 then
				self:Part(label(self, W.right, W.top + 6, 700, 50, "Pregame18")):SetText(T(self.group == "search" and "Nothing matches." or "You haven't changed anything."))
			end
		end
		self.idPageNum:SetText(self.pages > 1 and not self.side and self.page .. " / " .. self.pages or "")
		self.idPrev:SetVisible(self.page > 1)
		self.idNext:SetVisible(self.page < self.pages)
		self:Refresh()
	end

	-- A file in the add-on folder: on or off, and one place up.
	function T4RulesList:AddonRow(entry, y)
		local one = entry.addon
		local name = self:Part(label(self, W.right, y, 390, 26, "Pregame18Bold", nil, LinkStaticText))
		self:Part(label(self, W.right, y + 26, 500, W.row - 30, "Pregame16")):SetText(one.on and G.addons_wrong and G.addons_wrong[one.name] and T("This file has an error and was not read.") or addon_text(one.path))
		name:SetText(one.name)
		local list = self:Part(drop_down(self, W.list, y + 8))
		list:SetContent{ { text = T("On") }, { text = T("Off") } }
		list:SetSelectedIdx(one.on and 1 or 2)
		local ink = one.on and LinkStaticText.normal_color or LinkStaticText.rollover_color
		name:SetNormalColor(ink)
		name:SetTextColor(ink)
		list.text_control:SetTextColor(one.on and BOX_INK or LinkStaticText.rollover_color)
		local function set(on, up)
			local all = addon_list()
			for i = 1, #all do
				if all[i].name == one.name then
					all[i].on = on
					if up and i > 1 then all[i], all[i - 1] = all[i - 1], all[i] end
					break
				end
			end
			keep_addons(all)
			self.reread = true	-- (the rows are made again once this click is over: they are what was clicked)
		end
		list.OnChange = function(this, idx) set(idx == 1) self:Again() end
		name.OnClick = function() set(not one.on) self:Again() return "break" end
		if entry.place > 1 then
			local up = self:Part(label(self, W.right + 396, y, 106, 26, "Pregame18", nil, LinkStaticText))
			up:SetText(T("Move up"))
			up.OnClick = function() set(one.on, true) self:Again() return "break" end
		end
	end
	function T4RulesList:Again()
		if not self.reread then return end
		self.reread = false
		CreateRealTimeThread(function() if not self.destroying and self.group == "mods" then self:Build() end end)
	end

	function T4RulesList:RuleRow(rule, y, tall)
		if not rule then return end
		if rule.addon then return self:AddonRow(rule, y) end
		if rule.missing then return self:MissingRow(rule, y, tall) end
		local tight = tall == W.tight or tall == W.snug
		local name = self:Part(label(self, W.right, y, 500, 26, "Pregame18Bold", nil, LinkStaticText))
		local two = tall == W.two
		local text = self:Part(label(self, W.right, y + ((tight or two) and 23 or 26), 500, tight and 24 or two and 42 or W.row - 30, "Pregame16"))
		local list = self:Part(drop_down(self, W.list, y + (tight and 4 or 8)))
		self:RowParts(rule, name, text, list)
	end

	-- Something this download does not hold (G.missing_rows): a link where the list would be.
	function T4RulesList:MissingRow(row, y, tall)
		local tight = tall == W.tight
		self:Part(label(self, W.right, y, 500, 26, "Pregame18Bold")):SetText(T(row.name) .. " " .. T("(not installed)"))
		self:Part(label(self, W.right, y + (tight and 23 or 26), 500, tight and 24 or W.row - 30, "Pregame16")):SetText(T(row.text))
		local link = self:Part(label(self, W.list, y + (tight and 8 or 14), 180, 26, "Pregame18Bold", nil, LinkStaticText))
		link:SetText(T("GitHub releases"))
		link.OnClick = function()
			local ok, err = pcall(OpenAddress, G.releases)
			if not ok then failed("opening GitHub", err) end
			return "break"
		end
	end

	-- A row of the narrow page: no text of its own, the foot of the page has it.
	function T4RulesList:SideRow(rule, y)
		local name = self:Part(label(self, SIDE.left, y + 6, SIDE.name, 26, "Pregame18Bold", nil, LinkStaticText))
		local list = self:Part(drop_down(self, SIDE.list, y))
		self:Explain(name, rule)
		self:RowParts(rule, name, false, list)
	end
	-- One of the second column: the name over its list.
	function T4RulesList:StackRow(rule, x, y)
		local name = self:Part(label(self, x, y, SIDE.wide, 24, "Pregame18Bold", nil, LinkStaticText))
		local list = self:Part(drop_down(self, x, y + 21))
		self:Explain(name, rule)
		self:RowParts(rule, name, false, list)
	end
	function T4RulesList:Explain(name, rule)
		local enter = name.OnMouseEnter
		name.OnMouseEnter = function(this, ...)
			self.told = rule
			self:Tell()
			return enter(this, ...)
		end
	end
	function T4RulesList:Tell()
		local rule = self.told
		if not self.foot then return end
		self.foot:SetText(T(rule and (rule.note and rule.note(T4RulesGet(rule.id)) or rule.text) or playing() and "Changes show right away." or ""))
	end

	function T4RulesList:RowParts(rule, name, text, list)
		name:SetText(T(rule.name))
		local items = {}
		for s = 1, #rule.steps do items[s] = { text = T(rule.steps[s][2]) } end
		list:SetContent(items)
		local function take(idx)
			if rule.steps[idx] then T4RulesSet(rule.id, rule.steps[idx][1]) end
			self.told = rule
			self:Refresh()	-- what is in force now, whatever happened
		end
		list.OnChange = function(this, idx) take(idx) end
		name.OnClick = function()	-- a click on the name: the next step
			take((step_of(rule, T4RulesGet(rule.id)) or 1) % #rule.steps + 1)
			return "break"
		end
		self.rows[#self.rows + 1] = { rule = rule, name = name, text = text, list = list }
	end

	function T4RulesList:PresetRow(preset, y)
		local name = self:Part(label(self, W.right, y, 500, 26, "Pregame18Bold", nil, LinkStaticText))
		self:Part(label(self, W.right, y + 26, 530, W.preset - 28, "Pregame16")):SetText(T(preset.text))
		local use = self:Part(button(self, W.list + 20, "USE THIS"))
		use:SetPos(self:GetPos() + point(W.list + 20, y + 12))
		name:SetText(T(preset.name))
		local function take()
			if not preset_in_use(preset) then T4RulesPreset(preset.id) end
			self:Refresh()
			return "break"
		end
		use.OnButtonPressed = take
		name.OnClick = take
		self.uses[#self.uses + 1] = { preset = preset, name = name, use = use }
	end

	function T4RulesList:SongRow(path, x, y)
		local tick = self:Part(TropicoLabeledCheckButton:new(self))
		tick:SetPos(self:GetPos() + point(x, y))
		tick:SetSize(point(344, W.song - 2))
		local ms, title = song_length(path), song_title(path)
		tick:SetText(title .. (ms and string.format(" (%d:%02d)", ms / 60000, ms / 1000 % 60) or ""))
		tick.text:SetTextColor(LinkStaticText.normal_color)	-- (white, unless the pointer has been over it)
		tick.button.OnButtonPressed = function()
			tick_song(path, tick:GetToggled())
			self:Refresh()
		end
		tick.text.OnLButtonDown = function()
			play_song(path)
			self:Refresh()
			return "break"
		end
		self.ticks[#self.ticks + 1] = { path = path, tick = tick }
	end

	-- A font, its name written in it. A click uses it. One that cannot be used stands there with the reason (t4fonts.lua).
	function T4RulesList:FontRow(font, x, y)
		local row = self:Part(label(self, x, y, 344, W.song - 2, font.trouble and "Pregame16" or T4FontStyle(font.family, 20), nil, not font.trouble and LinkStaticText or nil))
		if font.trouble then
			row:SetText(font.name .. " (" .. T4FontReason(font.trouble) .. ")")
			return
		end
		row:SetText((font.family and font.name or T("Default")) .. (font.warn and " (!)" or ""))
		row.OnClick = function()
			T4RulesSet("font", font.family or "game")
			self:Refresh()
			return "break"
		end
		self.fonts = self.fonts or {}
		self.fonts[#self.fonts + 1] = { row = row, value = font.family or "game", warn = font.warn }
		if font.warn then self.warned = true end
	end

	-- The player's own presets: a name and "SAVE NEW" at the top, then a line for each with what can be done with it.
	function T4RulesList:MinePage(entries, first)
		local player = G.player()
		self:Part(label(self, W.right, W.top, 697, 26, "Pregame18Bold")):SetText(
			player and T("Player:") .. " " .. G.preset_name(player) or T("My Presets"))
		self:Part(label(self, W.right, W.top + 28, 697, 44, "Pregame16")):SetText(
			T("Each player has their own options and presets. Language and touchscreen mode are shared by all."))
		if rawget(_G, "SingleLineEdit") then
			local hint = self:Part(label(self, W.right + 4, W.top + 82, 320, 22, "Pregame16"))
			hint:SetText(T("Name for a new preset"))
			local box = self:Part(SingleLineEdit:new(self))
			box:SetPos(self:GetPos() + point(W.right, W.top + 80))
			box:SetSize(point(330, 26))
			box:SetFontStyle("Pregame18")
			box:SetTextColor(BOX_INK)
			box:SetBackgroundColor(RGBA(1, 52, 78, 28))
			box:SetMaxLen(28)
			box.OnChange = function() hint:SetVisible(box:GetText() == "") end
			self.name_box = box
		end
		local save = self:Part(button(self, W.right + 350, T("SAVE NEW")))
		save:SetPos(self:GetPos() + point(W.right + 350, W.top + 77))
		save.OnButtonPressed = function() self:SaveNew() end
		for i = 1, G.MINE.rows do
			local preset = entries[first + i]
			if preset then self:MineRow(preset.name, G.MINE.top + (i - 1) * G.MINE.row) end
		end
		if #entries == 0 then
			self:Part(label(self, W.right, G.MINE.top + 6, 697, 26, "Pregame18")):SetText(T("You haven't saved any presets yet."))
		end
		self.undo = self:Part(label(self, W.right, G.MINE.top + G.MINE.rows * G.MINE.row + 4, 500, 26, "Pregame18Bold", nil, LinkStaticText))
		self.undo:SetText(T("Undo"))
		self.undo.OnClick = function()
			T4RulesBefore()
			self:Refresh()
			return "break"
		end
	end

	function T4RulesList:MineRow(preset, y)
		local name = self:Part(label(self, W.right, y + 4, 270, 26, "Pregame18Bold", nil, LinkStaticText))
		name:SetText(preset)
		local use = self:Part(button(self, W.right + 280, "USE THIS"))
		use:SetPos(self:GetPos() + point(W.right + 280, y))
		local function take()
			if not T4RulesMyPresetInUse(preset) then T4RulesLoadPreset(preset) end
			self:Refresh()
			return "break"
		end
		use.OnButtonPressed, name.OnClick = take, take
		local over = self:Part(label(self, W.right + 430, y + 5, 165, 26, "Pregame18", nil, LinkStaticText))
		over:SetText(T("Save over"))
		over.OnClick = function()
			self:Ask(T("Replace this preset with your options as they are now?"), preset, T("Save over"), function() T4RulesSavePreset(preset) end)
			return "break"
		end
		local drop = self:Part(label(self, W.right + 600, y + 5, 97, 26, "Pregame18", nil, LinkStaticText))
		drop:SetText(Translate("[[28568][Delete][]]"))
		drop.OnClick = function()
			self:Ask(T("Delete this preset?"), preset, Translate("[[28568][Delete][]]"), function() T4RulesDeletePreset(preset) end)
			return "break"
		end
		self.mine[#self.mine + 1] = { preset = preset, use = use }
	end

	-- The game's own yes-or-no box. After "yes" the page is made again.
	function T4RulesList:Ask(question, preset, yes, act)
		ShowQuestion("", question .. "\n\n" .. preset, function(answer)
			if answer == "ok" then act() end
			if not self.destroying then
				if answer == "ok" and self.group == "mine" then self:Build() end
				self:SetFocus()
			end
		end, yes, Translate("[[28490][CANCEL][]]"))
	end

	-- The options as they are, under the typed name, or "My preset 1", "My preset 2" and so on.
	function T4RulesList:SaveNew()
		if self.group ~= "mine" then return end
		local name = G.preset_name(self.name_box and self.name_box:GetText())
		local function again()	-- (made again once the click is over: the button is among what is taken down)
			CreateRealTimeThread(function() if not self.destroying and self.group == "mine" then self:Build() end end)
		end
		if name == "" then
			local n = 1
			while T4RulesMyPreset(T("My preset") .. " " .. n) do n = n + 1 end
			name = T("My preset") .. " " .. n
		elseif T4RulesMyPreset(name) then
			self:Ask(T("Replace this preset with your options as they are now?"), name, T("Save over"), function() T4RulesSavePreset(name) end)
			return
		end
		T4RulesSavePreset(name)
		self.page = 1 + (table.find(T4RulesMyPresets(), "name", name) - 1) / G.MINE.rows
		again()
	end

	-- A page that opens GitHub with a report the player only has to finish. Nothing leaves the computer from here.
	function T4RulesList:ReportPage()
		self:Part(label(self, W.right, W.top, 690, 76, "Pregame18")):SetText(
			T("Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."))
		self:Part(label(self, W.right, W.top + 84, 690, 26, "Pregame18Bold")):SetText(T("The report will include:"))
		self:Part(label(self, W.right, W.top + 112, 690, 280, "Pregame16")):SetText(report_details())
		local go = self:Part(button(self, W.right, T("OPEN GITHUB")))
		go:SetPos(self:GetPos() + point(W.right, W.top + 410))
		go.OnButtonPressed = function() open_report() end
		local copy = self:Part(button(self, W.right + 170, T("COPY TEXT")))
		copy:SetPos(self:GetPos() + point(W.right + 170, W.top + 410))
		copy.OnButtonPressed = function()
			local ok, err = pcall(CopyToClipboard, report_text())
			if not ok then failed("copying the report", err) end
		end
		local newer = self:Part(button(self, W.right + 340, T("CHECK FOR UPDATES")))
		newer:SetPos(self:GetPos() + point(W.right + 340, W.top + 410))
		newer:SetSize(point(260, 32))
		newer.OnButtonPressed = function()
			local ok, err = G.update.open()
			if not ok then failed("starting the updater", err) end
		end
	end

	-- Everything on the page that says what is in force.
	function T4RulesList:Refresh()
		for i = 1, #GROUPS do
			local id, text = GROUPS[i][1], T(GROUPS[i][2])
			local here = id == self.group
			if id == "changed" then text = text .. " (" .. #changed_rules() .. ")" end
			local link = self.links[i]
			link:SetText(text)
			link:SetNormalColor(here and LinkStaticText.rollover_color or LinkStaticText.normal_color)
			link:SetTextColor(here and LinkStaticText.rollover_color or LinkStaticText.normal_color)
			if here then self.star:SetPos(link:GetPos() + point(-26, 3)) end
		end
		self.star:SetVisible(self.group ~= "search" and not self.side)
		for _, row in ipairs(self.rows) do
			local rule, v = row.rule, T4RulesGet(row.rule.id)
			row.list:SetSelectedIdx(step_of(rule, v) or 1)
			if row.text then row.text:SetText(T(rule.note and rule.note(v) or rule.text)) end
			-- an option that has been changed stands in red, its name and its choice
			local changed = is_changed(rule)
			local ink = changed and LinkStaticText.rollover_color or LinkStaticText.normal_color
			row.name:SetNormalColor(ink)
			row.name:SetTextColor(ink)
			row.list.text_control:SetTextColor(changed and LinkStaticText.rollover_color or BOX_INK)
		end
		for _, f in ipairs(self.fonts or {}) do
			local ink = f.value == T4RulesGet("font") and LinkStaticText.rollover_color or f.warn and RGBA(184, 98, 0, 255) or LinkStaticText.normal_color
			f.row:SetNormalColor(ink)
			f.row:SetTextColor(ink)
		end
		if self.foot then self:Tell() end
		for _, row in ipairs(self.uses) do
			local used = preset_in_use(row.preset)
			row.use:SetText(T(used and "IN USE" or "USE THIS"))
			row.use:SetEnabled(not used)
		end
		if (self.group == "presets" or self.group == "mine") and self.undo then self.undo:SetVisible(G.before and true or false) end
		for _, row in ipairs(self.mine or {}) do
			local used = T4RulesMyPresetInUse(row.preset)
			row.use:SetText(T(used and "IN USE" or "USE THIS"))
			row.use:SetEnabled(not used)
		end
		if self.group == "music" then
			for _, row in ipairs(self.ticks) do row.tick:SetToggled(song_on(row.path, #(G.own_songs or {}) > 0) and true or false) end
			local now = current_song()
			local title, by = "", ""
			if now then title, by = song_title(now) end
			self.playing:SetText(now and T("Now playing:") .. " " .. title .. ", " .. by or T("No song is playing at the moment."))
		end
	end

	function T4RulesList:OnDestroy()	-- (however the window goes, the game must not stay stopped)
		G.rules_window = nil
		pcall(G.view, false)	-- (before the game goes on)
		if self.paused then pcall(ResumeGame) end
		self.paused = false
		pcall(preview, false)
		PopupNotificationsResume("t4rules")
		local menu = self.main_menu
		if menu and not menu.destroying then
			menu:SetVisible(true)
			menu:SetFocus()
		end
	end

	function T4RulesList:OnKbdKeyDown(char, virtual_key)
		if virtual_key == const.vkEsc then
			self:Close()
			return "break"
		end
		if virtual_key == const.vkEnter and self.group == "mine" then
			self:SaveNew()
			return "break"
		end
	end

	function T4RulesList:Close()
		self:destroy("idBack")
	end
end

---------------------------------------------------------------------------------------------------
-- the cheats on one page: the almanac's wide frame, a line for each cheat, what helps on the left and what hurts
-- on the right. The cheats, their names and texts and what they do are the game's (CheatCodes.lua). Longer texts take
-- a second line. If a column would run over, the lines move a little closer together, then the right column starts
-- later, and only what fits in no way at all goes to a second page with Previous / Next (other languages).

-- The game sorts its list by the length of the code words, which looks like no order at all. "" is a small gap,
-- "|" starts the right-hand column. A cheat that is not named here comes last.
local CHEAT_ORDER = {
	"muchopesos", "pesosgrande", "speedygonzales", "iamthestate", "zeitgeist", "trabajono", "elpollodiablo", "",
	"pachangasi", "dinggratz", "twoheadedllama", "", "whiskey", "nowhiskey", "vodka", "novodka", "|",
	"cheguevara", "downwiththetyrant", "generalpenultimo", "civilwar", "vivala1", "vivala2", "vivala3", "vivala4",
	"vivala5", "vivala0", "", "tornado", "tornadilla", "hurricane", "tsunami", "volcano", "earthquake", "drought",
	"oilspill", "fuego",
}
local PAGE = { w = 995, h = 650, top = 84, bottom = 556, x = { 48, 508 }, name = 158, text = 280, line = 24, tight = 22, gap = 8 }

-- Where every line goes. rows: { lines = lines of text, gap = true if a small gap stands above it }; break_at: the row
-- the right column begins with; tall: the height of one line of text. Gives each row its page, column, y and height,
-- and returns the number of pages.
local function place_cheats(rows, break_at, tall)
	local room = PAGE.bottom - PAGE.top
	local function height(row, line) return line + (row.lines - 1) * tall end
	local function column(first, last, line)	-- how tall these rows are in one column
		local sum = 0
		for i = first, last do sum = sum + height(rows[i], line) + (rows[i].gap and i > first and PAGE.gap or 0) end
		return sum
	end
	local function set(first, last, line, page, col)
		local y = PAGE.top
		for i = first, last do
			local row = rows[i]
			if row.gap and i > first then y = y + PAGE.gap end
			row.page, row.column, row.y, row.height = page, col, y, height(row, line)
			y = y + row.height
		end
	end
	local function one_page(at, line)
		if column(1, at - 1, line) > room or column(at, #rows, line) > room then return false end
		set(1, at - 1, line, 1, 1)
		set(at, #rows, line, 1, 2)
		return true
	end
	for line = PAGE.line, PAGE.tight, -1 do
		if one_page(break_at, line) then return 1 end
	end
	for line = PAGE.line, PAGE.tight, -1 do
		for away = 1, #rows do	-- the nearest other place to begin the right column
			if break_at + away <= #rows and one_page(break_at + away, line) or break_at - away > 1 and one_page(break_at - away, line) then return 1 end
		end
	end
	local first, page, col = 1, 1, 1
	while first <= #rows do
		local last = first
		while last < #rows and last + 1 ~= break_at and column(first, last + 1, PAGE.line) <= room do last = last + 1 end
		set(first, last, PAGE.line, page, col)
		first = last + 1
		if first <= #rows then
			if col == 1 then col = 2 else page, col = page + 1, 1 end
		end
	end
	return page
end
G.place_cheats = place_cheats	-- (for the tests)

if rawget(_G, "DefineClass") then
	DefineClass.T4CheatsList =
	{
		__parents = { "Dialog", "CameraLockDialog" },
	}

	function T4CheatsList:Init()
		G.cheats_window = self
		self:SetPos(point(100, 100))
		self:SetSize(point(PAGE.w, PAGE.h))
		local back = Image:new(self)
		back:SetPos(self:GetPos())
		back:SetSize(point(PAGE.w, PAGE.h))
		back:SetImage("UI/listlarge.tga")
		back:SetStretch(true)
		label(self, 48, 36, PAGE.w - 96, 28, "Pregame20", "<center>"):SetText(Translate("[[15452][Cheats][]]"))
		label(self, 48, 558, PAGE.w - 96, 20, "Pregame16", "<center>"):SetText(
			Translate("[[15430][If you use a cheat no achievements will be tracked in this game session.][]]"))
		self.idClose = button(self, (PAGE.w - 133) / 2, Translate("[[27587][CLOSE][CheatsListDesigner]]"))
		self.idBack = back_button(self, 48)
		self.idPrev = button(self, W.right, Translate("[[28180][PREVIOUS][AchievementListDesigner]]"))
		self.idNext = button(self, PAGE.w - 48 - 133, Translate("[[28179][NEXT][AchievementListDesigner]]"))
		self.idClose.OnButtonPressed = function() self:Close() end
		self.idPrev.OnButtonPressed = function() self:Turn(-1) end
		self.idNext.OnButtonPressed = function() self:Turn(1) end
		-- the same two things the game's window does to the list
		if not IsDlcAvailable("Expansion") then
			local idx = table.find(CheatCodes, "id", "zeitgeist")
			if idx then table.remove(CheatCodes, idx) end
		end
		CleanCheats()
		self.page, self.pages, self.rows = 1, 1, {}
		self:MakeRows()
		self:SetPage()
		self:SetFocus()
		self:Center()
		PauseGame()
		self.paused = true
		PopupNotificationsSuspend("cheatslist")
	end

	function T4CheatsList:MakeRows()
		local left, gap, break_at = {}, false, false
		for i = 1, #CheatCodes do left[i] = CheatCodes[i] end
		local one	-- the height of one line of text, as this font comes out at this interface size
		local function add(cheat)
			local text = Translate(cheat.description)
			local desc = label(self, 0, 0, PAGE.text, PAGE.line, "Pregame16")
			local function measure(what)
				local _, tall = desc:MeasureText(what, 100, 100, 100, PAGE.text)
				return tall or 0
			end
			one = one or Max(measure("A"), 1)
			self.rows[#self.rows + 1] = { cheat = cheat, desc = desc, text = text, color = desc:GetTextColor(),
				lines = Max((measure(text) + one / 2) / one, 1), gap = gap }
			gap = false
		end
		for i = 1, #CHEAT_ORDER do
			local id = CHEAT_ORDER[i]
			if id == "" then
				gap = #self.rows > 0
			elseif id == "|" then
				break_at, gap = #self.rows + 1, false
			else
				local at = table.find(left, "id", id)
				if at then add(table.remove(left, at)) end
			end
		end
		for i = 1, #left do add(left[i]) end
		self.pages = place_cheats(self.rows, break_at, one or PAGE.line)
		for i = 1, #self.rows do
			local row = self.rows[i]
			local at = self:GetPos() + point(PAGE.x[row.column], row.y)
			row.desc:SetPos(at + point(PAGE.name, 2))
			row.desc:SetSize(point(PAGE.text, row.height + (row.lines == 1 and 0 or 2)))
			row.name = LinkStaticText:new(self)
			row.name:SetPos(at)
			row.name:SetSize(point(PAGE.name - 6, PAGE.line))
			row.name:SetFontStyle("Pregame18Bold")
			row.name:SetText(Translate(row.cheat.display_name))
			row.name.OnClick = function()
				self:ActivateCheat(row.cheat)
				return "break"
			end
		end
	end

	-- Shows the page and what is in force: the text of a cheat that was used turns green, and says how much of it
	-- where the game counts. No line moves, so a second click never lands on another cheat. (The game's own
	-- ActivateCheat calls this after every cheat.)
	function T4CheatsList:SetPage()
		for i = 1, #self.rows do
			local row = self.rows[i]
			local shown, used, text = row.page == self.page, ActiveCheats[row.cheat.id], row.text
			if type(used) == "table" then
				text = string.gsub(tostring(used.descr or text), "\n", "")
			elseif type(used) == "number" and used > 1 then
				text = text .. " (" .. used .. ")"
			end
			row.name:SetVisible(shown)
			row.desc:SetVisible(shown)
			row.desc:SetTextColor(used and used ~= 0 and const.plusColor or row.color)
			row.desc:SetText(text)
		end
		self.idPrev:SetVisible(self.page > 1)
		self.idNext:SetVisible(self.page < self.pages)
	end

	function T4CheatsList:Turn(by)
		self.page = Clamp(self.page + by, 1, self.pages)
		self:SetPage()
	end

	function T4CheatsList:ActivateCheat(cheat)
		return CheatsList.ActivateCheat(self, cheat)
	end

	function T4CheatsList:OnDesktopSize()
		self:Center()
	end

	function T4CheatsList:OnKbdKeyDown(char, virtual_key)
		if virtual_key == const.vkEsc then
			self:Close()
			return "break"
		end
		self:SetPage()	-- (a cheat can also be typed)
	end

	function T4CheatsList:OnDestroy()
		G.cheats_window = nil
		if self.paused then pcall(ResumeGame) end
		self.paused = false
		PopupNotificationsResume("cheatslist")
	end

	function T4CheatsList:Close()
		self:destroy("idBack")
	end
end

local function open_cheats(ui)
	if G.one_page_cheats and rawget(_G, "T4CheatsList") and rawget(_G, "CheatsList") then
		local ok, err = pcall(OpenDialog, "T4CheatsList", false, ui)
		if ok then return end
		failed("cheats window", err)
		-- take the half-made window down before the game's own opens
		if G.cheats_window then pcall(G.cheats_window.Close, G.cheats_window) end
	end
	OpenDialog("CheatsList", false, ui)
end

---------------------------------------------------------------------------------------------------
-- the pause menu: its places 7 and 8 are there in the layout, without a text, on a PC. The new entries take those, and
-- then the lower half changes places: Mod Options right below Options, then Achievements, Cheats, and Main Menu last,
-- where leaving the game belongs.

local function menu_entries(menu)
	local game = rawget(_G, "GameType")
	local allowed = game ~= "Tutorial" and game ~= "ChallengeOnline" and not rawget(_G, "g_ObserverMode")
	local cheats, rules, quit = menu.id7, menu.id8, rawget(menu, "idQuit")
	if not cheats or not rules then return end
	local show_cheats = G.cheats_entry and type(rawget(_G, "CheatCodes")) == "table" and #CheatCodes > 0
	local show_rules = G.rules_entry and rawget(_G, "T4RulesList") ~= nil
	local function interface()
		local ui = GetInGameInterface()
		return ui and ui:IsVisible() and ui	-- (not while a disaster's film runs, for one)
	end
	if show_cheats then
		cheats:SetText(utf8.upper(Translate("[[15452][Cheats][]]")))
		cheats:SetEnabled(allowed)
		cheats.OnClick = function()
			if not interface() then return "break" end
			open_cheats(interface())
			if menu and not menu.destroying then menu:destroy("idBack") end
			return "break"
		end
	end
	if show_rules then
		rules:SetText(utf8.upper(T("Mod Options")))
		rules:SetEnabled(allowed)
		rules.OnClick = function()
			if not interface() then return "break" end
			local ok, err = pcall(OpenDialog, "T4RulesList", false, interface())
			if not ok then	-- take the half-made window down; the pause menu stays
				failed("options window", err)
				if G.rules_window then pcall(G.rules_window.Close, G.rules_window) end
				return "break"
			end
			if menu and not menu.destroying then menu:destroy("idBack") end
			return "break"
		end
	end
	-- First Person (t4walk.lua), an entry of its own: the menu has no more places
	local walk = rawget(_G, "g_T4WALK")
	local stroll
	if quit and walk and walk.begin_soon and walk.errors < 3 and rawget(_G, "SelectionStaticText") then
		stroll = SelectionStaticText:new(menu)	-- made like the others (UI/uiInGameMainMenu.designer.lua)
		stroll:SetSize(point(303, 35))
		stroll:SetDPadFrame(false)
		stroll:SetFontStyle("Pregame25Bold")
		stroll:SetTextPrefix("<center>")
		stroll:SetText(utf8.upper(T("First Person")))
		stroll:SetDisabledColor(RGBA(60, 60, 60, 128))
		stroll:SetPos(quit:GetPos())
		stroll:SetEnabled(allowed and game ~= "ChallengeTest")
		stroll.OnClick = function()
			if not interface() then return "break" end
			if menu and not menu.destroying then menu:destroy("idBack") end
			walk.begin_soon()
			return "break"
		end
	end
	-- the order on screen, below Options
	local medals = rawget(menu, "idAchievements")
	if quit and medals and (show_cheats or show_rules or stroll) then
		local places = { medals:GetPos(), quit:GetPos(), cheats:GetPos(), rules:GetPos() }
		local used = {}
		if show_rules then used[#used + 1] = rules end
		used[#used + 1] = medals
		if show_cheats then used[#used + 1] = cheats end
		if stroll then	-- (nine entries: the last three stand as close together as the ones above)
			used[#used + 1] = stroll
			places[4] = places[3] + point(0, 31)
			places[5] = places[4] + point(0, 31)
		end
		used[#used + 1] = quit
		if not show_cheats then used[#used + 1] = cheats end	-- (an empty one goes below, or it would lie over Main Menu)
		if not show_rules then used[#used + 1] = rules end
		for i = 1, #used do if places[i] then used[i]:SetPos(places[i]) end end
	end
end
G.menu_entries = menu_entries	-- (for the tests)

-- With no private cars: is this somebody in a car of their own? That is every tourist and everybody else without a vehicle that
-- goes with the job (working_car). Truckers, builders, garbage collectors, the police, firefighters and the army keep theirs
-- for work, which is one long GoWork, the way there and back included (Citizen:GoWork calls DoWork); to church or to lunch they
-- walk like the rest (NeedToCmd, Classes/Needs.lua). Bankers, ministers, secret agents and tour guides have plain cars that carry
-- nothing but them. El Presidente keeps the limousine, a fight keeps its trucks, and whoever is on the road already gets to
-- the end of the trip.
local PLAIN_CARS = { Car_01 = true, Car_03 = true, OffRoad_03 = true, Limousine = true }
local own_trips
local function private(who)
	if who:IsKindOf("Avatar") or who:CheckCar() then return false end
	if not who:IsKindOf("Citizen") then return true end	-- (a tourist has no working_car to ask for: the game would write a stack into its log)
	if rawget(_G, "g_Conflict") and who.battle_car then return false end
	if not who.working_car or PLAIN_CARS[who.working_car] then return true end
	if not own_trips then
		own_trips = { GoHomeDontInterrupt = true, GoCheckIn = true }
		for need, command in pairs(rawget(_G, "NeedToCmd") or {}) do own_trips[command] = need ~= "Work" or nil end
	end
	return own_trips[who.command] or false
end
G.private = private	-- (for the tests)

-- The main menu: on a PC there is an empty line in its list, above Exit ("idPlaceholder", UI/uiMainMenu.lua). Mod Options
-- takes it and moves up, right below Options.
local function main_menu_entry(menu)
	local entry = rawget(menu, "idPlaceholder")
	local buttons = rawget(menu, "buttons")
	if menu.T4RulesEntry or not G.rules_entry or not entry or not buttons or not rawget(_G, "T4RulesList") then return end
	local at, options = table.find(buttons, "idPlaceholder"), table.find(buttons, "idOptions")
	if not at or not options or at < options or entry:GetText() ~= "" then return end
	local places = {}
	for i = 1, #buttons do places[i] = menu[buttons[i]].btn_org_pos end
	table.insert(buttons, options + 1, table.remove(buttons, at))
	for i = options + 1, at do
		local b = menu[buttons[i]]
		b.btn_org_pos = places[i]
		b:SetPos(places[i])
	end
	entry:SetText(utf8.upper(T("Mod Options")))
	entry.OnClick = function()	-- (the lines of this menu are links, not buttons)
		local ok, err = pcall(function()
			OpenDialog("T4RulesList").main_menu = menu
			menu:SetVisible(false)
		end)
		if not ok then
			failed("options window", err)
			if G.rules_window then pcall(G.rules_window.Close, G.rules_window) end
			menu:SetVisible(true)
		end
		return "break"
	end
	entry:SetVisible(true)
	menu.T4RulesEntry = true
	menu:SetButtonsEnabledDisabled()
end
G.main_menu_entry = main_menu_entry	-- (for the tests)

-- Four of the game's own mistakes, each put right from outside the function that has it.
do
	local BUGS = {}
	G.bugs = BUGS
	function BUGS.on() return T4RulesGet("bugs") == "fix" end

	-- The Arrest edict promises 5 years. The sentence is the prison's work mode's: 3 years, 20, or life.
	BUGS.promise = "[[14744][A policeman will arrest and detain the target for 5 years. This will decrease the respect of the target and its family.][]]"
	function BUGS.edict(fix)
		local classes = rawget(_G, "g_Classes")
		local edict = classes and classes.EdictArrest
		if edict then edict.rollover = fix and T("A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family.") or BUGS.promise end
	end

	-- An arrest gives "A member of my family got arrested!" to the officer's children (Policeman.lua reads self.children
	-- for obj.children). The game logs those thoughts right after it has called SpecialEdictEffect on the prisoner, with
	-- no wait between: the officer's children are told to let that one line go by, and the prisoner's get it here.
	BUGS.kin = "family member arrested"
	function BUGS.family(prisoner)
		local officer = prisoner.arrest
		local theirs, officers = {}, {}
		for _, child in ipairs(officer and officer.children or {}) do officers[child] = true end
		for _, child in ipairs(prisoner.children or {}) do
			theirs[child] = true
			if child.is_child and not officers[child] then child:LogThought(BUGS.kin) end
		end
		for child in pairs(officers) do
			if child.is_child and not theirs[child] then
				local own, real = rawget(child, "LogThought"), child.LogThought
				rawset(child, "LogThought", function(self, text, ...)
					if text ~= BUGS.kin then return real(self, text, ...) end
					rawset(self, "LogThought", own)
				end)
			end
		end
	end

	-- (before G.scale.hooks: how often there is crime is laid over these)
	function BUGS.hooks(classdefs)
		local function wrap_once(cls, name, make)
			if cls and rawget(cls, name) and not rawget(cls, "T4B_" .. name) then
				cls["T4B_" .. name] = true
				cls[name] = make(cls[name])
			end
		end
		-- A trucker's skill is meant to raise the load from 10 units to 20. The number is worked out (Teamster:GetCarryAmount)
		-- and used to choose where to go, but never handed to the loading, which then takes the plain 10.
		for _, name in ipairs{ "ProductionBuilding", "FoodProductionBuilding", "DockBaseImpl" } do
			wrap_once(classdefs[name], "LoadGoods", function(orig)
				return function(self, unit, resource, amount, ...)
					if not amount and BUGS.on() and unit:IsKindOf("Teamster") then amount = unit:GetCarryAmount() end
					return orig(self, unit, resource, amount, ...)
				end
			end)
		end
		-- Who turns to crime: the game spares a person more often the LESS safe from crime they are. The roll is made
		-- here the right way round, and the game is then told to go on without rolling.
		wrap_once(classdefs.Citizen, "BecomeCriminal", function(orig)
			return function(self, force, ...)
				local happy = self.happiness
				if force or not happy or not BUGS.on() then return orig(self, force, ...) end
				if AsyncRand(200) < happy.CrimeSafety + happy.Liberty then return false end
				return orig(self, true, ...)
			end
		end)
		-- With the Same-Sex Marriages edict the game looks at the sex of the one it pairs a person with and never at
		-- whether that one is gay (Citizen:GetMarriedTry), so gay and straight people marry each other. SpouseValue
		-- is asked of everyone considered.
		wrap_once(classdefs.Citizen, "SpouseValue", function(orig)
			return function(self, other, ...)
				if BUGS.on() and not self.is_gay ~= not other.is_gay then return end
				return orig(self, other, ...)
			end
		end)
		wrap_once(classdefs.Citizen, "SpecialEdictEffect", function(orig)
			return function(self, param, ...)
				if param == "arrest" and BUGS.on() then
					local ok, err = pcall(BUGS.family, self)
					if not ok then failed("arrested family", err) end
				end
				return orig(self, param, ...)
			end
		end)
	end
end

function OnMsg.ClassesGenerate(classdefs)
	G.bugs.hooks(classdefs)
	G.scale.hooks(classdefs)
	-- Same-sex couples: the game makes one person in five gay as it makes them (Needs.lua, Citizen:Init). Another choice
	-- draws it again. Who is already there keeps theirs: a change of class copies it over after this.
	local citizen = classdefs.Citizen
	if citizen and rawget(citizen, "Init") and not rawget(citizen, "T4Couples_Init") then
		citizen.T4Couples_Init = true
		local init = citizen.Init
		citizen.Init = function(self, ...)
			init(self, ...)
			local ok, percent = pcall(T4RulesGet, "couples")
			if ok and type(percent) == "number" and percent ~= 20 then self.is_gay = self:Random(100) < percent or nil end
		end
	end
	local main = classdefs.MainMenu
	if main and main.Init and main.SetButtonsEnabledDisabled and rawget(main, "T4RulesEntry") == nil then
		main.T4RulesEntry = false
		local init, enable = main.Init, main.SetButtonsEnabledDisabled
		main.Init = function(self, ...)
			init(self, ...)
			local ok, err = pcall(main_menu_entry, self)
			if not ok then failed("main menu", err) end
		end
		main.SetButtonsEnabledDisabled = function(self, off, ...)	-- (the game's own turns the empty line off each time)
			enable(self, off, ...)
			if self.T4RulesEntry and not off then
				self.idPlaceholder:SetEnabled(true)
				SetPreGameButtonsBehavior(self)
			end
		end
	end
	local menu = classdefs.InGameMainMenuWizard
	if menu and rawget(menu, "SetGrayGameWorld") then menu.SetGrayGameWorld = gray_world end
	local robber = classdefs.Criminal
	if robber and robber.RunFromPolice and not rawget(robber, "T4RulesPolice") then
		local run = robber.RunFromPolice
		robber.T4RulesPolice = true
		robber.RunFromPolice = function(self, policemen, ...)
			local rule = T4RulesGet("police")
			if rule ~= "game" then
				local ok, done = pcall(police_order, self, policemen, rule)
				if not ok then failed("police", done) elseif done then return end
			end
			return run(self, policemen, ...)
		end
	end
	local citizen = classdefs.Citizen
	if citizen and citizen.GetDieReason and not rawget(citizen, "T4RulesReason") then
		local reason = citizen.GetDieReason
		citizen.T4RulesReason = true
		-- shot by the police goes on record as that, and not as one of the game's illnesses
		citizen.GetDieReason = function(self, ...)
			if shot[self] and GameTime() - shot[self] < 30000 then return "Eliminated" end
			return reason(self, ...)
		end
	end
	local disasters = classdefs.DisastersClass
	if disasters and disasters.ShakeCamera and not rawget(disasters, "T4RulesShake") then
		disasters.T4RulesShake = true
		disasters.ShakeCamera = still(disasters.ShakeCamera)
	end
	local notes = classdefs.OnScreenNotesDlg
	if notes and notes.Update and not rawget(notes, "T4RulesNotes") then
		local update = notes.Update
		notes.T4RulesNotes = true
		notes.T4RulesTime = false	-- (declared, or the game's log gets a line about it every second)
		notes.Update = function(self, ...)
			if not G.messages_failed then
				local ok, err = pcall(message_time, self)
				if not ok then
					G.messages_failed = true
					failed("message time", err)
				end
			end
			return update(self, ...)	-- (it waits: a last call, like the camera's)
		end
	end
	-- Every disaster the game itself starts (by chance, by the calendar, by a mission) goes through this one
	-- routine; the player's cheats do not. A mission waits for its own disasters, so those are never held back.
	local disaster = classdefs.CEDisaster
	if disaster and disaster.Exec and not rawget(disaster, "T4RulesDisasters") then
		local start = disaster.Exec
		disaster.T4RulesDisasters = true
		disaster.Exec = function(self, mission, ...)
			if T4RulesGet("disasters") == "off" and (not mission or rawget(_G, "GameType") == "Sandbox") then
				G.disasters_off = (G.disasters_off or 0) + 1
				return
			end
			return start(self, mission, ...)	-- (it waits: a last call)
		end
	end
	local unit = classdefs.Unit
	if unit and unit.ShouldUseCar and unit.ShouldUseMetro and not rawget(unit, "T4RulesTravel") then
		local car = unit.ShouldUseCar
		unit.T4RulesTravel = true
		-- where both would do, the game sends four people in five to the metro; with less driving, all of them
		unit.ShouldUseCar = function(self, dest, ...)
			local rule = T4RulesGet("travel")
			if rule == "none" and private(self) then return false end
			if rule == "less" and not self:IsKindOf("Avatar") and not self:CheckCar() then
				local ok, metro = pcall(self.ShouldUseMetro, self, IsPoint(dest) and dest or dest:GetPos())
				if ok and metro then return end
			end
			return car(self, dest, ...)
		end
	end
	local metro = classdefs.MetroStationImpl
	if metro and metro.GetMoneyCost and not rawget(metro, "T4RulesPrice") then
		local price = metro.GetMoneyCost
		metro.T4RulesPrice = true
		metro.GetMoneyCost = function(self, ...)
			if T4RulesGet("travel") ~= "game" then return self.money_cost / METRO_PRICE end
			return price(self, ...)
		end
	end
	local turbine = classdefs.WindTurbineImpl
	if turbine and turbine.GetProducedPower and not rawget(turbine, "T4RulesPower") then
		local produced = turbine.GetProducedPower
		turbine.T4RulesPower = true
		turbine.GetProducedPower = function(self, ...)
			local power, share = produced(self, ...), T4RulesGet("turbine")
			return share ~= 100 and type(power) == "number" and power * share / 100 or power
		end
	end
	local def = classdefs.InGameMainMenu
	if def and def.Init and not rawget(def, "T4RulesEntries") then
		local init = def.Init
		def.T4RulesEntries = true
		def.Init = function(self, ...)
			init(self, ...)
			local ok, err = pcall(menu_entries, self)
			if not ok then failed("pause menu", err) end
		end
	end
end

-- Some of what is switched here has texts of its own and rests in a game set to a language they are not written in. The
-- files that have them are asked: t4citizens.lua for the thoughts and names, t4people.lua for the People in Need page.
local function understood(rule, other)
	if language() == "english" or other.any_language then return true end
	local ask = rule.needs == "g_T4CITIZENS" and rawget(_G, "T4CitizenLanguage") or rule.needs == "g_T4PEOPLE" and rawget(_G, "T4PeopleLanguage")
	local ok, yes = pcall(ask or tostring, rule.english)
	return ask and ok and yes == true
end

function OnMsg.Autorun()
	local ok, err = pcall(wrap_score)
	if not ok then failed("score", err) end
	ok, err = pcall(wrap_haze) pcall(wrap_look)
	if not ok then failed("haze", err) end
	ok, err = pcall(wrap_rain)
	if not ok then failed("rain", err) end
	ok, err = pcall(wrap_sky)
	if not ok then failed("nights", err) end
	ok, err = pcall(night_sky)
	if not ok then failed("night sky", err) end
	ok, err = pcall(wrap_shake)
	if not ok then failed("camera shake", err) end
	ok, err = pcall(font_steps)
	if not ok then failed("list of fonts", err) end
	ok, err = pcall(G.language_steps)
	if not ok then failed("list of languages", err) end
	for i = #RULES, 1, -1 do	-- a rule that works through another part of the mod is not offered without it
		local other = RULES[i].needs and rawget(_G, RULES[i].needs)
		if RULES[i].needs and not other or RULES[i].english and not understood(RULES[i], other) then table.remove(RULES, i) end
	end
	ok, err = pcall(take_extras)
	if not ok then failed("options of other mods", err) end
	G.started = true
	local delete = rawget(_G, "DeleteUserPC")
	if delete and delete ~= G.delete_user then
		G.delete_user = function(name, ...)
			local done = delete(name, ...)
			if done then pcall(G.forget_player, name) end
			return done
		end
		rawset(_G, "DeleteUserPC", G.delete_user)
	end
	ok, err = pcall(apply_all)
	if not ok then failed("remembered choices", err) end
	if rawget(_G, "InGameMainMenu") then
		local _, kept = choices()
		local set = {}
		for i = 1, #RULES do
			local v = T4RulesGet(RULES[i].id)
			if not RULES[i].mix and is_changed(RULES[i]) then set[#set + 1] = RULES[i].id .. "=" .. tostring(v) end
		end
		print("[T4RULES] cheats and game rules menu loaded: " .. #RULES .. " rules, pause menu entries cheats " ..
			tostring(G.cheats_entry) .. ", rules " .. tostring(G.rules_entry) .. ", window " .. tostring(rawget(_G, "T4RulesList") ~= nil) ..
			", choices kept in the settings file " .. tostring(kept) .. ", changed: " .. (#set > 0 and table.concat(set, " ") or "none"))
	end
end

read_addons()

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["Presets"] = "اﻹﻋﺪادات اﻟﺠﺎﻫﺰة",
	["Building"] = "اﻟﺒﻨﺎء",
	["Economy"] = "اﻻﻗﺘﺼﺎد",
	["Game Rules"] = "ﻗﻮاﻋﺪ اﻟﻠﻌﺒﺔ",
	["Music"] = "اﻟﻤﻮﺳﻴﻘﻰ",
	["Weather"] = "اﻟﻄﻘﺲ",
	["Comfort"] = "اﻟﺮاﺣﺔ",
	["All Options"] = "ﻛﻞ اﻟﺨﻴﺎرات",
	["Changed"] = "اﻟﻤﻌﺪَّﻟﺔ",
	["Building upkeep"] = "ﺻﻴﺎﻧﺔ اﻟﻤﺒﺎﻧﻲ",
	["What buildings cost each month."] = "ﻣﺎ ﺗﻜﻠﻔﻪ اﻟﻤﺒﺎﻧﻲ ﻛﻞ ﺷﻬﺮ.",
	["Building cost"] = "ﺗﻜﻠﻔﺔ اﻟﺒﻨﺎء",
	["What new buildings cost."] = "ﺗﻜﻠﻔﺔ اﻟﻤﺒﺎﻧﻲ اﻟﺠﺪﻳﺪة.",
	["Blueprint cost"] = "ﺗﻜﻠﻔﺔ اﻟﻤﺨﻄﻄﺎت",
	["What blueprints cost."] = "ﺛﻤﻦ اﻟﻤﺨﻄﻄﺎت.",
	["Fastest speed"] = "أﻗﺼﻰ ﺳﺮﻋﺔ",
	["Raises the top game speed."] = "ﻳﺮﻓﻊ أﻗﺼﻰ ﺳﺮﻋﺔ ﻟﻠﻌﺒﺔ.",
	["Default (4x)"] = "اﻻﻓﺘﺮاﺿﻲ (4x)",
	["God mode"] = "وﺿﻊ اﻹﻟﻪ",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "ﻻ اﻧﺘﺨﺎﺑﺎت وﻻ ﻣﺘﻤﺮدﻳﻦ وﻻ اﻧﻘﻼﺑﺎت، واﻟﻤﺎل ﻳﺘﺠﺪد ﺷﻬﺮﻳﺎ. ﻻ إﻧﺠﺎزات.",
	["Default"] = "اﻻﻓﺘﺮاﺿﻲ",
	["On"] = "ﻣﻔﻌَّﻞ",
	["Keep score when cheating"] = "اﺣﺘﺴﺎب اﻟﻨﺘﻴﺠﺔ ﻋﻨﺪ اﻟﻐﺶ",
	["Normally, using a cheat drops your mission score to 0."] = "ﻓﻲ اﻟﻌﺎدة، اﺳﺘﺨﺪام اﻟﻐﺶ ﻳُﻨﺰل ﻧﺘﻴﺠﺔ ﻣﻬﻤﺘﻚ إﻟﻰ 0.",
	["Off"] = "ﻣﻌﻄَّﻞ",
	["Road slopes"] = "اﻧﺤﺪار اﻟﻄﺮق",
	["How steep a road can be."] = "ﻣﺪى اﻻﻧﺤﺪار اﻟﻤﺴﻤﻮح ﺑﻪ ﻟﻠﻄﺮﻳﻖ.",
	["Steeper"] = "أﺷﺪ اﻧﺤﺪارا",
	["Very steep"] = "ﺷﺪﻳﺪ اﻻﻧﺤﺪار",
	["No limit"] = "ﺑﻼ ﺣﺪ",
	["Where you can build"] = "أﻳﻦ ﻳﻤﻜﻨﻚ اﻟﺒﻨﺎء",
	["Build on closed-off land and steeper ground."] = "اﻟﺒﻨﺎء ﻋﻠﻰ اﻷراﺿﻲ اﻟﻤﻐﻠﻘﺔ وﻋﻠﻰ أرض أﺷﺪ اﻧﺤﺪارا.",
	["More land"] = "أرض أﻛﺜﺮ",
	["Even more"] = "أﻛﺜﺮ أﻳﻀﺎ",
	["Almost anywhere"] = "ﻓﻲ أي ﻣﻜﺎن ﺗﻘﺮﻳﺒﺎ",
	["Placing buildings"] = "ﻃﺮﻳﻘﺔ وﺿﻊ اﻟﻤﺒﺎﻧﻲ",
	["Move buildings in smaller steps."] = "ﺗﺤﺮﻳﻚ اﻟﻤﺒﺎﻧﻲ ﺑﺨﻄﻮات أﺻﻐﺮ.",
	["Smaller steps"] = "ﺧﻄﻮات أﺻﻐﺮ",
	["Tiny steps"] = "ﺧﻄﻮات ﺻﻐﻴﺮة ﺟﺪا",
	["Police and robbers"] = "اﻟﺸﺮﻃﺔ واﻟﻠﺼﻮص",
	["What the police do when they catch a robber."] = "ﻣﺎ ﺗﻔﻌﻠﻪ اﻟﺸﺮﻃﺔ ﺣﻴﻦ ﺗﻤﺴﻚ ﺑﻠﺺ.",
	["Arrest"] = "اﻋﺘﻘﺎل",
	["Shoot"] = "إﻃﻼق اﻟﻨﺎر",
	["Wind turbine power"] = "ﻃﺎﻗﺔ ﺗﻮرﺑﻴﻨﺎت اﻟﺮﻳﺎح",
	["How much power each wind turbine makes."] = "ﻣﻘﺪار اﻟﻄﺎﻗﺔ اﻟﺘﻲ ﻳﻮﻟﺪﻫﺎ ﻛﻞ ﺗﻮرﺑﻴﻦ رﻳﺎح.",
	["Weather and time of day"] = "اﻟﻄﻘﺲ ووﻗﺖ اﻟﻴﻮم",
	["Pick one, or set your own with the three options below."] = "اﺧﺘﺮ واﺣﺪا، أو اﺿﺒﻂ ﻣﺎ ﺗﺮﻳﺪ ﺑﺎﻟﺨﻴﺎرات اﻟﺜﻼﺛﺔ أدﻧﺎه.",
	["Morning rain"] = "ﻣﻄﺮ اﻟﺼﺒﺎح",
	["Rainy season"] = "ﻣﻮﺳﻢ اﻷﻣﻄﺎر",
	["Rain all day"] = "ﻣﻄﺮ ﻃﻮال اﻟﻴﻮم",
	["Rain at night"] = "ﻣﻄﺮ ﻓﻲ اﻟﻠﻴﻞ",
	["Sound of rain"] = "ﺻﻮت اﻟﻤﻄﺮ",
	["Endless morning"] = "ﺻﺒﺎح ﻻ ﻳﻨﺘﻬﻲ",
	["Endless day"] = "ﻧﻬﺎر ﻻ ﻳﻨﺘﻬﻲ",
	["Endless sunset"] = "ﻏﺮوب ﻻ ﻳﻨﺘﻬﻲ",
	["Endless night"] = "ﻟﻴﻞ ﻻ ﻳﻨﺘﻬﻲ",
	["Custom"] = "ﻣﺨﺼَّﺺ",
	["Morning"] = "اﻟﺼﺒﺎح",
	["Day"] = "اﻟﻨﻬﺎر",
	["Cloudy"] = "ﻏﺎﺋﻢ",
	["Sunset"] = "اﻟﻐﺮوب",
	["Night"] = "اﻟﻠﻴﻞ",
	["Rain"] = "ﻣﻄﺮ",
	["Time of day"] = "وﻗﺖ اﻟﻴﻮم",
	["Stops the clock at one time of day."] = "ﻳﻮﻗﻒ اﻟﺴﺎﻋﺔ ﻋﻨﺪ وﻗﺖ واﺣﺪ ﻣﻦ اﻟﻴﻮم.",
	["Keeps the same weather at every time of day."] = "ﻳُﺒﻘﻲ اﻟﻄﻘﺲ ﻧﻔﺴﻪ ﻓﻲ ﻛﻞ أوﻗﺎت اﻟﻴﻮم.",
	["Clear"] = "ﺻﺤﻮ",
	["Light rain"] = "ﻣﻄﺮ ﺧﻔﻴﻒ",
	["Heavy rain"] = "ﻣﻄﺮ ﻏﺰﻳﺮ",
	["Storm"] = "ﻋﺎﺻﻔﺔ",
	["Thunder more often, and it rains through disasters too."] = "رﻋﺪ أﻛﺜﺮ ﺗﻜﺮارا، واﻟﻤﻄﺮ ﻳﻬﻄﻞ أﺛﻨﺎء اﻟﻜﻮارث أﻳﻀﺎ.",
	["No raindrops"] = "ﺑﻼ ﻗﻄﺮات ﻣﻄﺮ",
	["See and hear the rain, or leave some of it out."] = "رؤﻳﺔ اﻟﻤﻄﺮ وﺳﻤﺎﻋﻪ، أو اﻻﺳﺘﻐﻨﺎء ﻋﻦ ﺑﻌﺾ ذﻟﻚ.",
	["Has no effect while Time of day is set."] = "ﻻ ﺗﺄﺛﻴﺮ ﻟﻪ ﻣﺎ دام ﺧﻴﺎر وﻗﺖ اﻟﻴﻮم ﻣﺤﺪدا.",
	["12 AM"] = "12 ﻣﻨﺘﺼﻒ اﻟﻠﻴﻞ",
	["2 AM"] = "2 ﻓﺠﺮا",
	["4 AM"] = "4 ﻓﺠﺮا",
	["6 AM"] = "6 ﺻﺒﺎﺣﺎ",
	["8 AM"] = "8 ﺻﺒﺎﺣﺎ",
	["10 AM"] = "10 ﺻﺒﺎﺣﺎ",
	["12 PM"] = "12 ﻇﻬﺮا",
	["2 PM"] = "2 ﺑﻌﺪ اﻟﻈﻬﺮ",
	["4 PM"] = "4 ﻋﺼﺮا",
	["6 PM"] = "6 ﻣﺴﺎء",
	["8 PM"] = "8 ﻣﺴﺎء",
	["10 PM"] = "10 ﻟﻴﻼ",
	["Rain effects"] = "ﻣﺆﺛﺮات اﻟﻤﻄﺮ",
	["Sound only"] = "اﻟﺼﻮت ﻓﻘﻂ",
	["Visuals only"] = "اﻟﺼﻮرة ﻓﻘﻂ",
	["Brightness"] = "اﻟﺴﻄﻮع",
	["How bright the island is."] = "ﻣﺪى ﺳﻄﻮع اﻟﺠﺰﻳﺮة.",
	["Day Contrast"] = "ﺗﺒﺎﻳﻦ اﻟﻨﻬﺎر",
	["The difference between light and dark by day."] = "اﻟﻔﺮق ﺑﻴﻦ اﻟﻔﺎﺗﺢ واﻟﺪاﻛﻦ ﻧﻬﺎرا.",
	["Color"] = "اﻷﻟﻮان",
	["How strong the colors are."] = "ﻣﺪى ﻗﻮة اﻷﻟﻮان.",
	["Black and white"] = "أﺑﻴﺾ وأﺳﻮد",
	["Colorful nights"] = "ﻟﻴﺎل ﻣﻠﻮﻧﺔ",
	["Nights are less gray but just as dark."] = "ﻟﻴﺎل أﻗﻞ رﻣﺎدﻳﺔ، ﻟﻜﻦ ﺑﺎﻟﻈﻠﻤﺔ ﻧﻔﺴﻬﺎ.",
	["Bloom"] = "اﻟﺘﻮﻫﺞ",
	["The glow around bright things."] = "اﻟﺘﻮﻫﺞ ﺣﻮل اﻷﺷﻴﺎء اﻟﺴﺎﻃﻌﺔ.",
	["Low"] = "ﻣﻨﺨﻔﺾ",
	["Medium"] = "ﻣﺘﻮﺳﻂ",
	["Max"] = "اﻷﻗﺼﻰ",
	["UI brightness"] = "ﺳﻄﻮع اﻟﻮاﺟﻬﺔ",
	["How bright the menus and panels are."] = "ﻣﺪى ﺳﻄﻮع اﻟﻘﻮاﺋﻢ واﻟﻠﻮﺣﺎت.",
	["UI contrast"] = "ﺗﺒﺎﻳﻦ اﻟﻮاﺟﻬﺔ",
	["Softer or sharper menus and panels."] = "ﻗﻮاﺋﻢ وﻟﻮﺣﺎت أﻧﻌﻢ أو أﻛﺜﺮ ﺣﺪة.",
	["Haze"] = "اﻟﻐﺸﺎوة",
	["The haze in the distance."] = "اﻟﻐﺸﺎوة ﻓﻲ اﻷﻓﻖ اﻟﺒﻌﻴﺪ.",
	["Zoom out"] = "إﺑﻌﺎد اﻟﻌﺮض",
	["How far out the camera can zoom."] = "أﻗﺼﻰ ﻣﺴﺎﻓﺔ ﻳﻤﻜﻦ أن ﺗﺒﺘﻌﺪ إﻟﻴﻬﺎ اﻟﻜﺎﻣﻴﺮا.",
	["Sharpening"] = "زﻳﺎدة اﻟﺤﺪة",
	["Crisper textures and edges."] = "ﺧﺎﻣﺎت وﺣﻮاف أوﺿﺢ.",
	["Ambient occlusion"] = "اﻹﻃﺒﺎق اﻟﻤﺤﻴﻄﻲ",
	["Soft shading in corners and under ledges."] = "ﺗﻈﻠﻴﻞ ﻧﺎﻋﻢ ﻓﻲ اﻟﺰواﻳﺎ وﺗﺤﺖ اﻟﺤﻮاف اﻟﺒﺎرزة.",
	["High"] = "ﻋﺎلٍ",
	["Very high"] = "ﻋﺎلٍ ﺟﺪا",
	["Camera shake"] = "اﻫﺘﺰاز اﻟﻜﺎﻣﻴﺮا",
	["The camera shakes during earthquakes, eruptions and explosions."] = "ﺗﻬﺘﺰ اﻟﻜﺎﻣﻴﺮا أﺛﻨﺎء اﻟﺰﻻزل وﺛﻮرات اﻟﺒﺮاﻛﻴﻦ واﻻﻧﻔﺠﺎرات.",
	["Lightning flashes"] = "وﻣﻀﺎت اﻟﺒﺮق",
	["Dimmer flashes, and fewer of them."] = "وﻣﻀﺎت أﺧﻔﺖ، وأﻗﻞ ﻋﺪدا.",
	["Soft"] = "ﺧﺎﻓﺘﺔ",
	["Gentle glow"] = "ﺗﻮﻫﺞ ﻟﻄﻴﻒ",
	["Message time"] = "ﻣﺪة اﻟﺮﺳﺎﺋﻞ",
	["How long messages stay on screen."] = "اﻟﻤﺪة اﻟﺘﻲ ﺗﺒﻘﻰ ﻓﻴﻬﺎ اﻟﺮﺳﺎﺋﻞ ﻋﻠﻰ اﻟﺸﺎﺷﺔ.",
	["2x as long"] = "ﺿﻌﻒ اﻟﻤﺪة",
	["3x as long"] = "ﺛﻼﺛﺔ أﺿﻌﺎف اﻟﻤﺪة",
	["Building style automation"] = "ﻃﺮاز ﺗﻠﻘﺎﺋﻲ ﻟﻠﻤﺒﺎﻧﻲ",
	["A different style for each new apartment building."] = "ﻳﺨﺘﺎر ﻟﻜﻞ ﻣﺒﻨﻰ ﺳﻜﻨﻲ ﺟﺪﻳﺪ ﻃﺮازا ﻣﺨﺘﻠﻔﺎ.",
	["Building color automation"] = "أﻟﻮان ﺗﻠﻘﺎﺋﻴﺔ ﻟﻠﻤﺒﺎﻧﻲ",
	["Paints buildings in different colors for you. Repaint picks another color."] = "ﻳﻄﻠﻲ اﻟﻤﺒﺎﻧﻲ ﺑﺄﻟﻮان ﻣﺨﺘﻠﻔﺔ ﻧﻴﺎﺑﺔ ﻋﻨﻚ. إﻋﺎدة اﻟﻄﻼء ﺗﺨﺘﺎر ﻟﻮﻧﺎ آﺧﺮ.",
	["Random"] = "ﻋﺸﻮاﺋﻲ",
	["Random, no gray"] = "ﻋﺸﻮاﺋﻲ ﺑﻼ رﻣﺎدي",
	["Pollution"] = "اﻟﺘﻠﻮث",
	["How much your island pollutes. A change takes a few months to show."] = "ﻣﻘﺪار ﺗﻠﻮﻳﺚ ﺟﺰﻳﺮﺗﻚ. ﻳﺴﺘﻐﺮق ﻇﻬﻮر أﺛﺮ اﻟﺘﻐﻴﻴﺮ ﺑﻀﻌﺔ أﺷﻬﺮ.",
	["Private cars"] = "اﻟﺴﻴﺎرات اﻟﺨﺎﺻﺔ",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "ﻳﻘﻄﻊ اﻟﻨﺎس اﻟﻤﺴﺎﻓﺎت اﻟﻘﺼﻴﺮة ﻣﺸﻴﺎ وﻳﺴﺘﺨﺪﻣﻮن اﻟﻤﺘﺮو أﻛﺜﺮ. ﻣﺤﻄﺎت اﻟﻤﺘﺮو أرﺧﺺ وﻣﺘﺎﺣﺔ ﻣﻦ اﻟﺒﺪاﻳﺔ.",
	["Happiness"] = "اﻟﺴﻌﺎدة",
	["Makes everyone happier or less happy."] = "ﻳﺠﻌﻞ اﻟﺠﻤﻴﻊ أﺳﻌﺪ أو أﻗﻞ ﺳﻌﺎدة.",
	["Random disasters"] = "اﻟﻜﻮارث اﻟﻌﺸﻮاﺋﻴﺔ",
	["Storms, earthquakes, fires, epidemics and recessions."] = "اﻟﻌﻮاﺻﻒ واﻟﺰﻻزل واﻟﺤﺮاﺋﻖ واﻷوﺑﺌﺔ واﻟﺮﻛﻮد اﻻﻗﺘﺼﺎدي.",
	["Soundtrack"] = "ﻣﻮﺳﻴﻘﻰ اﻟﻠﻌﺒﺔ",
	["Chill skips the two most intense songs."] = "ﺧﻴﺎر ﻫﺎدئ ﻳﺘﺨﻄﻰ أﺷﺪ أﻏﻨﻴﺘﻴﻦ ﺻﺨﺒﺎ.",
	["All songs"] = "ﻛﻞ اﻷﻏﺎﻧﻲ",
	["Chill"] = "ﻫﺎدئ",
	["My music only"] = "ﻣﻮﺳﻴﻘﺎي ﻓﻘﻂ",
	["Traffic fixes"] = "إﺻﻼﺣﺎت اﻟﻤﺮور",
	["Cars keep intersections clear and drive around traffic jams."] = "اﻟﺴﻴﺎرات ﺗﺘﺮك اﻟﺘﻘﺎﻃﻌﺎت ﺧﺎﻟﻴﺔ وﺗﻠﺘﻒ ﺣﻮل اﻟﺰﺣﺎم.",
	["Roads in more places"] = "ﻃﺮق ﻓﻲ أﻣﺎﻛﻦ أﻛﺜﺮ",
	["Chart fixes"] = "إﺻﻼﺣﺎت اﻟﺮﺳﻮم اﻟﺒﻴﺎﻧﻴﺔ",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "ﻳﺼﺤﺢ اﻟﺨﻄﻮط واﻟﺴﻨﻮات ﻓﻲ اﻟﺮﺳﻮم اﻟﺒﻴﺎﻧﻴﺔ ﺑﺎﻟﺘﻘﻮﻳﻢ، وﻳﺠﻌﻞ اﻟﺘﻤﻴﻴﺰ ﺑﻴﻦ اﻷﻟﻮان أﺳﻬﻞ.",
	["The extra land stays open in this city, because you built on it."] = "ﺗﺒﻘﻰ اﻷرض اﻹﺿﺎﻓﻴﺔ ﻣﻔﺘﻮﺣﺔ ﻓﻲ ﻫﺬه اﻟﻤﺪﻳﻨﺔ، ﻷﻧﻚ ﺑﻨﻴﺖ ﻋﻠﻴﻬﺎ.",
	["Your own mix of the options below."] = "ﻣﺰﻳﺠﻚ اﻟﺨﺎص ﻣﻦ اﻟﺨﻴﺎرات أدﻧﺎه.",
	["Low right now, because Detail is set to Max in Options."] = "ﻣﻨﺨﻔﺾ ﺣﺎﻟﻴﺎ، ﻷن ﺧﻴﺎر اﻟﺘﻔﺎﺻﻴﻞ ﻣﻀﺒﻮط ﻋﻠﻰ اﻷﻗﺼﻰ ﻓﻲ اﻟﺨﻴﺎرات.",
	["The sky slowly brightens and fades. No flashes."] = "ﺗﻀﻲء اﻟﺴﻤﺎء ﺑﺒﻂء ﺛﻢ ﺗﺨﺒﻮ. ﺑﻼ وﻣﻀﺎت.",
	["No flashes."] = "ﺑﻼ وﻣﻀﺎت.",
	["Bright white flashes, as the game shipped."] = "وﻣﻀﺎت ﺑﻴﻀﺎء ﺳﺎﻃﻌﺔ، ﻛﻤﺎ ﺻﺪرت اﻟﻠﻌﺒﺔ.",
	["Plays only the songs you added."] = "ﻳﺸﻐّﻞ اﻷﻏﺎﻧﻲ اﻟﺘﻲ أﺿﻔﺘﻬﺎ ﻓﻘﻂ.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "ﻟﻢ ﺗﻀﻒ أي أﻏﺎنٍ ﺑﻌﺪ، ﻟﺬا ﺗﺴﺘﻤﺮ أﻏﺎﻧﻲ اﻟﻠﻌﺒﺔ. اﻧﻈﺮ أدﻧﺎه ﻹﺿﺎﻓﺔ أﻏﺎﻧﻴﻚ.",
	["Cozy"] = "ﻣﺮﻳﺢ",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "ﻟﻌﺒﺔ ﻫﺎدﺋﺔ اﻟﺒﺎل. ﻻ ﻛﻮارث وﻻ ﻫﻤﻮم ﻣﺎﻟﻴﺔ، وﻫﻮاء أﻧﻈﻒ، وﺑﻴﻮت ﻣﻠﻮﻧﺔ، وﻣﻮﺳﻴﻘﻰ ﻫﺎدﺋﺔ. ﻳﻌﻄّﻞ اﻹﻧﺠﺎزات.",
	["Recommended"] = "اﻟﻤﻮﺻﻰ ﺑﻪ",
	["All the fixes, better graphics and freer building. This is what you start with."] = "ﻛﻞ اﻹﺻﻼﺣﺎت ورﺳﻮم أﻓﻀﻞ وﺑﻨﺎء أﻛﺜﺮ ﺣﺮﻳﺔ. ﻫﺬا ﻣﺎ ﺗﺒﺪأ ﺑﻪ.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "ﻛﻞ ﺷﻲء ﻛﻤﺎ ﺻﺪرت اﻟﻠﻌﺒﺔ، ﺑﺄﺧﻄﺎﺋﻬﺎ، إﻻ أن اﻟﻮاﺟﻬﺔ اﻷﻛﺒﺮ ﺗﺒﻘﻰ.",
	["Free Building"] = "اﻟﺒﻨﺎء اﻟﻤﺠﺎﻧﻲ",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "اﻟﻤﺒﺎﻧﻲ واﻟﻤﺨﻄﻄﺎت ﻣﺠﺎﻧﻴﺔ، وﻳﻤﻜﻦ اﻟﺒﻨﺎء ﻓﻲ أي ﻣﻜﺎن ﺗﻘﺮﻳﺒﺎ. ﻻ ﻳﻐﻴﺮ ﺷﻴﺌﺎ آﺧﺮ.",
	["Easy on the Eyes"] = "ﻣﺮﻳﺢ ﻟﻠﻌﻴﻦ",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "ﻻ اﻫﺘﺰاز ﻟﻠﻜﺎﻣﻴﺮا وﻻ وﻣﻀﺎت ﺑﺮق، وﻏﺸﺎوة أﻗﻞ، ورﺳﺎﺋﻞ ﺗﺒﻘﻰ ﻣﺪة أﻃﻮل. ﻻ ﻳﻐﻴﺮ ﺷﻴﺌﺎ آﺧﺮ.",
	["Always morning, always raining."] = "ﺻﺒﺎح داﺋﻢ، وﻣﻄﺮ داﺋﻢ.",
	["Always cloudy, always raining."] = "ﻏﻴﻮم داﺋﻤﺔ، وﻣﻄﺮ داﺋﻢ.",
	["Always raining, but the time of day still changes."] = "ﻣﻄﺮ داﺋﻢ، ﻟﻜﻦ وﻗﺖ اﻟﻴﻮم ﻳﺒﻘﻰ ﻳﺘﻐﻴﺮ.",
	["Always night, always raining."] = "ﻟﻴﻞ داﺋﻢ، وﻣﻄﺮ داﺋﻢ.",
	["The sound of rain, with the normal weather."] = "ﺻﻮت اﻟﻤﻄﺮ، ﻣﻊ اﻟﻄﻘﺲ اﻟﻌﺎدي.",
	["Always morning, no rain."] = "ﺻﺒﺎح داﺋﻢ، ﺑﻼ ﻣﻄﺮ.",
	["Always daytime, no rain."] = "ﻧﻬﺎر داﺋﻢ، ﺑﻼ ﻣﻄﺮ.",
	["Always sunset, no rain."] = "ﻏﺮوب داﺋﻢ، ﺑﻼ ﻣﻄﺮ.",
	["Always night, no rain."] = "ﻟﻴﻞ داﺋﻢ، ﺑﻼ ﻣﻄﺮ.",
	["Mod Options"] = "ﺧﻴﺎرات اﻟﻤﻮد",
	["Undo"] = "ﺗﺮاﺟُﻊ",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "اﻧﻘﺮ ﻋﻠﻰ أﻏﻨﻴﺔ ﻟﺘﺸﻐﻴﻠﻬﺎ. ﻻ ﺗﺪﺧﻞ ﻓﻲ اﻟﺘﻨﺎوب إﻻ اﻷﻏﺎﻧﻲ اﻟﻤﺆﺷَّﺮ ﻋﻠﻴﻬﺎ. ﻹﺿﺎﻓﺔ أﻏﺎﻧﻴﻚ، ﺿﻊ ﻣﻠﻔﺎت .ogg أو .wav ﻓﻲ %APPDATA%\\Tropico 4\\megamod\\Music. وﻳﻤﻜﻦ ﻟﺒﺮﻧﺎﻣﺞ إﻋﺪاد اﻟﻤﻮد أﻳﻀﺎ إﺿﺎﻓﺔ ﻣﻠﻔﺎت .mp3 وﻏﻴﺮﻫﺎ.",
	["You haven't changed anything."] = "ﻟﻢ ﺗﻐﻴّﺮ ﺷﻴﺌﺎ.",
	["IN USE"] = "ﻗﻴﺪ اﻻﺳﺘﺨﺪام",
	["USE THIS"] = "اﺳﺘﺨﺪِم ﻫﺬا",
	["Now playing:"] = "ﻳُﺸﻐَّﻞ اﻵن:",
	["No song is playing at the moment."] = "ﻻ ﺗﻮﺟﺪ أﻏﻨﻴﺔ ﻗﻴﺪ اﻟﺘﺸﻐﻴﻞ ﺣﺎﻟﻴﺎ.",
	["Detailed citizen thoughts"] = "أﻓﻜﺎر اﻟﻤﻮاﻃﻨﻴﻦ اﻟﻤﻔﺼﻠﺔ",
	["People have more on their minds, based on their own lives."] = "ﻟﺪى اﻟﻨﺎس أﺷﻴﺎء أﻛﺜﺮ ﺗﺸﻐﻞ ﺑﺎﻟﻬﻢ، ﻧﺎﺑﻌﺔ ﻣﻦ ﺣﻴﺎﺗﻬﻢ اﻟﺨﺎﺻﺔ.",
	["More names"] = "أﺳﻤﺎء أﻛﺜﺮ",
	["Adds Caribbean names for new citizens."] = "ﻳﻀﻴﻒ أﺳﻤﺎء ﻛﺎرﻳﺒﻴﺔ ﻟﻠﻤﻮاﻃﻨﻴﻦ اﻟﺠﺪد.",
	["Edict cost"] = "ﺗﻜﻠﻔﺔ اﻟﻤﺮاﺳﻴﻢ",
	["What it costs to issue an edict."] = "ﺗﻜﻠﻔﺔ إﺻﺪار ﻣﺮﺳﻮم.",
	["Construction time"] = "ﻣﺪة اﻟﺒﻨﺎء",
	["How long new buildings take to build."] = "اﻟﻤﺪة اﻟﺘﻲ ﻳﺴﺘﻐﺮﻗﻬﺎ ﺑﻨﺎء اﻟﻤﺒﺎﻧﻲ اﻟﺠﺪﻳﺪة.",
	["Export prices"] = "أﺳﻌﺎر اﻟﺘﺼﺪﻳﺮ",
	["What your exports sell for. Import prices change too."] = "اﻟﺜﻤﻦ اﻟﺬي ﺗﺒﺎع ﺑﻪ ﺻﺎدراﺗﻚ. وﺗﺘﻐﻴﺮ أﺳﻌﺎر اﻻﺳﺘﻴﺮاد أﻳﻀﺎ.",
	["Foreign aid"] = "اﻟﻤﻌﻮﻧﺔ اﻷﺟﻨﺒﻴﺔ",
	["The money you get from the US and the USSR each year."] = "اﻟﻤﺎل اﻟﺬي ﺗﺘﻠﻘﺎه ﻣﻦ اﻟﻮﻻﻳﺎت اﻟﻤﺘﺤﺪة واﻻﺗﺤﺎد اﻟﺴﻮﻓﻴﺘﻲ ﻛﻞ ﻋﺎم.",
	["Tourist spending"] = "إﻧﻔﺎق اﻟﺴﻴﺎح",
	["How much money tourists spend."] = "ﻣﻘﺪار اﻟﻤﺎل اﻟﺬي ﻳﻨﻔﻘﻪ اﻟﺴﻴﺎح.",
	["Immigration"] = "اﻟﻬﺠﺮة اﻟﻮاﻓﺪة",
	["How many people move to your island."] = "ﻋﺪد ﻣﻦ ﻳﻨﺘﻘﻠﻮن إﻟﻰ ﺟﺰﻳﺮﺗﻚ.",
	["Election support"] = "اﻟﺘﺄﻳﻴﺪ ﻓﻲ اﻻﻧﺘﺨﺎﺑﺎت",
	["Makes people more or less likely to vote for you."] = "ﻳﺠﻌﻞ اﻟﻨﺎس أﻛﺜﺮ أو أﻗﻞ ﻣﻴﻼ ﻟﻠﺘﺼﻮﻳﺖ ﻟﻚ.",
	["Rebel attacks"] = "ﻫﺠﻤﺎت اﻟﻤﺘﻤﺮدﻳﻦ",
	["How often rebels attack, if you have any."] = "ﻣﻌﺪل ﻫﺠﻮم اﻟﻤﺘﻤﺮدﻳﻦ، إن ﻛﺎن ﻟﺪﻳﻚ ﻣﺘﻤﺮدون.",
	["Half as often"] = "ﻧﺼﻒ اﻟﻤﻌﺪل",
	["Twice as often"] = "ﺿﻌﻒ اﻟﻤﻌﺪل",
	["Changes show right away."] = "ﺗﻈﻬﺮ اﻟﺘﻐﻴﻴﺮات ﻓﻮرا.",
	["Rotating buildings"] = "ﺗﺪوﻳﺮ اﻟﻤﺒﺎﻧﻲ",
	["How far a building turns each time."] = "ﻣﻘﺪار دوران اﻟﻤﺒﻨﻰ ﻓﻲ ﻛﻞ ﻣﺮة.",
	["Half as far"] = "ﻧﺼﻒ اﻟﻤﻘﺪار",
	["5 degrees"] = "5 درﺟﺎت",
	["Building lights"] = "أﺿﻮاء اﻟﻤﺒﺎﻧﻲ",
	["Lights up buildings from below at sunset and at night."] = "ﺗﻨﻴﺮ اﻟﻤﺒﺎﻧﻲ ﻣﻦ اﻷﺳﻔﻞ ﻋﻨﺪ اﻟﻐﺮوب وﻓﻲ اﻟﻠﻴﻞ.",
	["Building transparency"] = "ﺷﻔﺎﻓﻴﺔ اﻟﻤﺒﺎﻧﻲ",
	["How close you can get before a building turns see-through."] = "ﻣﺪى اﻗﺘﺮاﺑﻚ ﻗﺒﻞ أن ﻳﺼﺒﺢ اﻟﻤﺒﻨﻰ ﺷﻔﺎﻓﺎ.",
	["Nearer"] = "أﻗﺮب",
	["Farther"] = "أﺑﻌﺪ",
	["Never"] = "ﻻ ﺗﺸﻒّ أﺑﺪا",
	["First Person"] = "ﻣﻨﻈﻮر اﻟﺸﺨﺺ اﻷول",
	["Gentler"] = "أﺧﻒ",
	["Attractions only"] = "أﻣﺎﻛﻦ اﻟﺠﺬب ﻓﻘﻂ",
	["All buildings"] = "ﻛﻞ اﻟﻤﺒﺎﻧﻲ",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "أﻣﺎﻛﻦ اﻟﺠﺬب واﻟﻔﻨﺎدق واﻟﻤﻄﺎﻋﻢ واﻟﺤﺎﻧﺎت واﻟﻤﻌﺎﻟﻢ واﻟﻤﻄﺎرات.",
	["Light brightness"] = "ﺳﻄﻮع اﻷﺿﻮاء",
	["How bright the building lights are."] = "ﻣﺪى ﺳﻄﻮع أﺿﻮاء اﻟﻤﺒﺎﻧﻲ.",
	["Building lights are off right now."] = "أﺿﻮاء اﻟﻤﺒﺎﻧﻲ ﻣﻄﻔﺄة ﺣﺎﻟﻴﺎ.",
	["Nights"] = "اﻟﻠﻴﺎﻟﻲ",
	["How much of each day is night. Goes well with building lights."] = "ﻣﻘﺪار اﻟﻠﻴﻞ ﻣﻦ ﻛﻞ ﻳﻮم. ﻳﺘﻨﺎﺳﺐ ﺟﻴﺪا ﻣﻊ أﺿﻮاء اﻟﻤﺒﺎﻧﻲ.",
	["Touchscreen mode"] = "وﺿﻊ ﺷﺎﺷﺔ اﻟﻠﻤﺲ",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "اﺳﺤﺐ ﻟﺘﺤﺮﻳﻚ اﻟﺨﺮﻳﻄﺔ، واﺳﺘﺨﺪم أزرارا ﻛﺒﻴﺮة، واﻟﻤﺲ ﻣﺮة ﺛﺎﻧﻴﺔ ﻟﻠﺒﻨﺎء.",
	["How much people drive."] = "ﻣﻘﺪار ﻗﻴﺎدة اﻟﻨﺎس ﻟﻠﺴﻴﺎرات.",
	["Fewer"] = "أﻗﻞ",
	["None"] = "ﻻ أﺣﺪ",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "ﻻ ﺗﺴﻴﺮ إﻻ اﻟﺸﺎﺣﻨﺎت وﺳﻴﺎرات اﻟﺸﺮﻃﺔ وﻣﺮﻛﺒﺎت اﻟﻌﻤﻞ اﻷﺧﺮى. اﻟﻨﺎس ﻳﻤﺸﻮن أو ﻳﺮﻛﺒﻮن اﻟﻤﺘﺮو، ﻓﺎﺑﻦِ ﻣﻨﻪ اﻟﻜﺜﻴﺮ.",
	["Other Mods"] = "ﻣﻮدات أﺧﺮى",
	["Move up"] = "ﻧﻘﻞ ﻟﻸﻋﻠﻰ",
	["Changes to this list count from the next start of the game."] = "ﺗﺴﺮي ﺗﻐﻴﻴﺮات ﻫﺬه اﻟﻘﺎﺋﻤﺔ اﺑﺘﺪاء ﻣﻦ اﻟﺘﺸﻐﻴﻞ اﻟﺘﺎﻟﻲ ﻟﻠﻌﺒﺔ.",
	["This file has an error and was not read."] = "ﻓﻲ ﻫﺬا اﻟﻤﻠﻒ ﺧﻄﺄ وﻟﻢ ﺗﺘﻢ ﻗﺮاءﺗﻪ.",
	["Headlights"] = "اﻟﻤﺼﺎﺑﻴﺢ اﻷﻣﺎﻣﻴﺔ",
	["Cars light up the road at sunset and at night."] = "ﺗﻨﻴﺮ اﻟﺴﻴﺎرات اﻟﻄﺮﻳﻖ ﻋﻨﺪ اﻟﻐﺮوب وﻓﻲ اﻟﻠﻴﻞ.",
	["Fonts"] = "ﺧﻄﻮط اﻟﻜﺘﺎﺑﺔ",
	["Font"] = "ﺧﻂ اﻟﻜﺘﺎﺑﺔ",
	["For all of the game's texts."] = "ﻟﻜﻞ ﻧﺼﻮص اﻟﻠﻌﺒﺔ.",
	["Font Size"] = "ﺣﺠﻢ اﻟﺨﻂ",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "ﻟﻠﺨﻄﻮط اﻷﺧﺮى. ﺻُﻤﻤﺖ اﻟﻘﻮاﺋﻢ ﻟﺨﻂ ﺿﻴﻖ، ﻟﺬا ﻗﺪ ﻻ ﺗﺘﺴﻊ ﻟﻠﺤﺮوف اﻷﻛﺒﺮ.",
	["Fit to menus"] = "ﻣﻼءﻣﺔ اﻟﻘﻮاﺋﻢ",
	["Larger"] = "أﻛﺒﺮ",
	["Full size"] = "اﻟﺤﺠﻢ اﻟﻜﺎﻣﻞ",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "اﻧﻘﺮ ﻋﻠﻰ ﺧﻂ ﻻﺳﺘﺨﺪاﻣﻪ. ﻹﺿﺎﻓﺔ ﺧﻄﻮﻃﻚ، ﺿﻊ ﻣﻠﻔﺎت .ttf ﻓﻲ %APPDATA%\\Tropico 4\\megamod\\Fonts وأﻋﺪ ﺗﺸﻐﻴﻞ اﻟﻠﻌﺒﺔ.",
	["With other fonts some text may not fit."] = "ﻗﺪ ﻻ ﺗﺘﺴﻊ ﺑﻌﺾ اﻟﻨﺼﻮص ﻣﻊ اﻟﺨﻄﻮط اﻷﺧﺮى.",
	["Updates and Reporting Problems"] = "اﻟﺘﺤﺪﻳﺜﺎت واﻹﺑﻼغ ﻋﻦ اﻟﻤﺸﻜﻼت",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "ﻳﻔﺘﺢ GitHub ﻓﻲ ﻣﺘﺼﻔﺢ اﻹﻧﺘﺮﻧﺖ ﻟﺪﻳﻚ ﻣﻊ ﺗﻘﺮﻳﺮ ﻟﺘﻜﻤﻠﻪ. ﻻ ﻳُﺮﺳَﻞ ﺷﻲء ﺣﺘﻰ ﺗﺮﺳﻠﻪ أﻧﺖ ﻣﻦ ﻫﻨﺎك. ﺗﺤﺘﺎج إﻟﻰ ﺣﺴﺎب GitHub ﻣﺠﺎﻧﻲ.",
	["The report will include:"] = "ﺳﻴﺘﻀﻤﻦ اﻟﺘﻘﺮﻳﺮ:",
	["OPEN GITHUB"] = "ﻓﺘﺢ GitHub",
	["COPY TEXT"] = "ﻧﺴﺦ اﻟﻨﺺ",
	["All costs"] = "ﻛﻞ اﻟﺘﻜﺎﻟﻴﻒ",
	["Everything the government pays for."] = "ﻛﻞ ﻣﺎ ﺗﺪﻓﻊ اﻟﺤﻜﻮﻣﺔ ﺛﻤﻨﻪ.",
	["All income"] = "ﻛﻞ اﻟﺪﺧﻞ",
	["Everything the government earns."] = "ﻛﻞ ﻣﺎ ﺗﻜﺴﺒﻪ اﻟﺤﻜﻮﻣﺔ.",
	["Rebel recruits"] = "اﻟﻤﻨﻀﻤﻮن إﻟﻰ اﻟﻤﺘﻤﺮدﻳﻦ",
	["How readily people turn rebel."] = "ﻣﺪى اﺳﺘﻌﺪاد اﻟﻨﺎس ﻟﻠﺘﺤﻮل إﻟﻰ ﻣﺘﻤﺮدﻳﻦ.",
	["Crime"] = "اﻟﺠﺮﻳﻤﺔ",
	["How readily people turn to crime."] = "ﻣﺪى اﺳﺘﻌﺪاد اﻟﻨﺎس ﻟﻠﺠﻮء إﻟﻰ اﻟﺠﺮﻳﻤﺔ.",
	["Invasion threat"] = "ﺧﻄﺮ اﻟﻐﺰو",
	["A superpower on bad terms with you."] = "ﻗﻮة ﻋﻈﻤﻰ ﻋﻼﻗﺘﻬﺎ ﺑﻚ ﺳﻴﺌﺔ.",
	["Twice as fast"] = "ﺑﻀﻌﻒ اﻟﺴﺮﻋﺔ",
	["Harder with the years"] = "أﺻﻌﺐ ﻣﻊ اﻟﺴﻨﻴﻦ",
	["Rises with every year you play."] = "ﻳﺮﺗﻔﻊ ﻣﻊ ﻛﻞ ﺳﻨﺔ ﺗﻠﻌﺒﻬﺎ.",
	["+2% a year"] = "+2% ﺳﻨﻮﻳﺎ",
	["+5% a year"] = "+5% ﺳﻨﻮﻳﺎ",
	["Slow, then fast"] = "ﺑﺒﻂء ﺛﻢ ﺑﺴﺮﻋﺔ",
	["+10% a year"] = "+10% ﺳﻨﻮﻳﺎ",
	["Harder with income"] = "أﺻﻌﺐ ﻣﻊ اﻟﺪﺧﻞ",
	["Rises with what you earned last year."] = "ﻳﺮﺗﻔﻊ ﻣﻊ ﻣﺎ ﻛﺴﺒﺘﻪ ﻓﻲ اﻟﻌﺎم اﻟﻤﺎﺿﻲ.",
	["+4% per $100k"] = "+4% ﻟﻜﻞ 100 أﻟﻒ دوﻻر",
	["+10% per $100k"] = "+10% ﻟﻜﻞ 100 أﻟﻒ دوﻻر",
	["+20% per $100k"] = "+20% ﻟﻜﻞ 100 أﻟﻒ دوﻻر",
	["Harder with treasury"] = "أﺻﻌﺐ ﻣﻊ اﻟﺨﺰﻳﻨﺔ",
	["Rises with the money you hold."] = "ﻳﺮﺗﻔﻊ ﻣﻊ اﻟﻤﺎل اﻟﺬي ﺑﺤﻮزﺗﻚ.",
	["Harder on unrest too"] = "أﺻﻌﺐ ﻓﻲ اﻻﺿﻄﺮاﺑﺎت أﻳﻀﺎ",
	["The three above also raise rebel recruits and crime."] = "اﻟﺜﻼﺛﺔ أﻋﻼه ﺗﺮﻓﻊ أﻳﻀﺎ أﻋﺪاد اﻟﻤﻨﻀﻤﻴﻦ إﻟﻰ اﻟﻤﺘﻤﺮدﻳﻦ واﻟﺠﺮﻳﻤﺔ.",
	["People and Politics"] = "اﻟﻨﺎس واﻟﺴﻴﺎﺳﺔ",
	["Visuals"] = "اﻟﻤﺮﺋﻴﺎت",
	["Time and Weather"] = "اﻟﻮﻗﺖ واﻟﻄﻘﺲ",
	["Fixes and Extras"] = "اﻹﺻﻼﺣﺎت واﻹﺿﺎﻓﺎت",
	["Edicts at once"] = "اﻟﻤﺮاﺳﻴﻢ ﻣﻌﺎ",
	["How many edicts can be active, not counting one-time edicts."] = "ﻋﺪد اﻟﻤﺮاﺳﻴﻢ اﻟﺘﻲ ﻳﻤﻜﻦ أن ﺗﻜﻮن ﺳﺎرﻳﺔ، دون اﺣﺘﺴﺎب ﻣﺮاﺳﻴﻢ اﻟﻤﺮة اﻟﻮاﺣﺪة.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "ﺑﻠﻐﺖ اﻟﺤﺪ اﻷﻗﺼﻰ ﻟﻠﻤﺮاﺳﻴﻢ. أﻟﻎِ أﺣﺪﻫﺎ، أو اﻧﺘﻈﺮ ﺣﺘﻰ ﻳﻨﺘﻬﻲ أﺣﺪﻫﺎ.",
	["Apartments"] = "اﻟﺸﻘﻖ",
	["Homes and public"] = "اﻟﻤﺴﺎﻛﻦ واﻟﻤﺒﺎﻧﻲ اﻟﻌﺎﻣﺔ",
	["Repaint"] = "إﻋﺎدة اﻟﻄﻼء",
	["Search options"] = "اﻟﺒﺤﺚ ﻓﻲ اﻟﺨﻴﺎرات",
	["Nothing matches."] = "ﻻ ﺗﻮﺟﺪ ﻧﺘﺎﺋﺞ ﻣﻄﺎﺑﻘﺔ.",
	["Night darkness"] = "ﻇﻠﻤﺔ اﻟﻠﻴﻞ",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "ﻣﺪى ﻇﻠﻤﺔ اﻟﻠﻴﺎﻟﻲ. اﻟﻠﻴﺎﻟﻲ اﻷﺷﺪ ﻇﻠﻤﺔ ﺗُﺒﺮز أﺿﻮاء اﻟﻤﺪﻳﻨﺔ.",
	["Dark"] = "ﻣﻈﻠﻢ",
	["Darkest"] = "اﻷﺷﺪ ﻇﻠﻤﺔ",
	["Light"] = "ﺧﻔﻴﻒ",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "اﻟﺨﻂ اﻟﻤﻜﺘﻮب اﺳﻤﻪ ﺑﺎﻟﺒﺮﺗﻘﺎﻟﻲ ﻣﻊ اﻟﻌﻼﻣﺔ (!) ﻗﺪ ﻳﻘﻄﻊ ﻛﻠﻤﺎت أو ﺣﺮوﻓﺎ ﻓﻲ ﻟﻐﺘﻚ.",
	["Language"] = "اﻟﻠﻐﺔ (Language)",
	["For all of the game's texts. Counts from the next start."] = "ﻟﺠﻤﻴﻊ ﻧﺼﻮص اﻟﻠﻌﺒﺔ. ﻳﺴﺮي ﻣﻦ اﻟﺘﺸﻐﻴﻞ اﻟﻘﺎدم.",
	["Chinese"] = "اﻟﺼﻴﻨﻴﺔ",
	["Russian"] = "اﻟﺮوﺳﻴﺔ",
	["Arabic"] = "اﻟﻌﺮﺑﻴﺔ",
	["Darker"] = "أﻛﺜﺮ ﻇﻠﻤﺔ",
	["Language and Fonts"] = "اﻟﻠﻐﺔ وﺧﻄﻮط اﻟﻜﺘﺎﺑﺔ",
	["Game bug fixes"] = "إﺻﻼح أﺧﻄﺎء اﻟﻠﻌﺒﺔ",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "ﺳﺎﺋﻘﻮ اﻟﻨﻘﻞ اﻟﻤﻬﺮة ﻳﺤﻤﻠﻮن أﻛﺜﺮ، واﻟﺠﺮﻳﻤﺔ ﺗﻨﺸﺄ ﺣﻴﺚ ﻻ أﻣﺎن، واﻻﻋﺘﻘﺎل ﻳﺤﺰن أﺳﺮة اﻟﻤﻌﺘﻘَﻞ ﻧﻔﺴﻪ، واﻟﻤﺜﻠﻴﻮن ﻻ ﻳﺘﺰوﺟﻮن إﻻ ﻣﺜﻠﻴﻴﻦ.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "ﺳﻴﻘﻮم أﺣﺪ أﻓﺮاد اﻟﺸﺮﻃﺔ ﺑﺎﻋﺘﻘﺎل اﻟﺸﺨﺺ اﻟﻤﺴﺘﻬﺪف واﺣﺘﺠﺎزه. وﺗﺘﻮﻗﻒ اﻟﻤﺪة ﻋﻠﻰ اﻟﺴﺠﻦ. ﺳﻴﻘﻠﻞ ﻫﺬا اﺣﺘﺮام اﻟﻤﺴﺘﻬﺪف وأﺳﺮﺗﻪ.",
	["(not installed)"] = "(ﻏﻴﺮ ﻣﺜﺒّﺖ)",
	["GitHub releases"] = "إﺻﺪارات GitHub",
	["Roads on closed-off land"] = "ﻃﺮق ﻋﻠﻰ اﻷراﺿﻲ اﻟﻤﻐﻠﻘﺔ",
	["Build roads across land the map keeps closed."] = "ﺷﻖ اﻟﻄﺮق ﻋﺒﺮ أراض ﺗﺒﻘﻴﻬﺎ اﻟﺨﺮﻳﻄﺔ ﻣﻐﻠﻘﺔ.",
	["Striped apartments"] = "ﺷﻘﻖ ﻣﺨﻄﻄﺔ",
	["Gives apartment walls their own colors."] = "ﻳﻤﻨﺢ ﺟﺪران اﻟﺸﻘﻖ أﻟﻮاﻧﻬﺎ اﻟﺨﺎﺻﺔ.",
	["Borderless full screen"] = "ﻣﻞء اﻟﺸﺎﺷﺔ ﺑﻼ إﻃﺎر",
	["A window with no frame over the whole screen."] = "ﻧﺎﻓﺬة ﺑﻼ إﻃﺎر ﺗﻐﻄﻲ اﻟﺸﺎﺷﺔ ﻛﻠﻬﺎ.",
	["Large city crash fix"] = "إﺻﻼح اﻧﻬﻴﺎر اﻟﻤﺪن اﻟﻜﺒﻴﺮة",
	["Stops a crash in very large cities."] = "ﻳﻤﻨﻊ اﻧﻬﻴﺎر اﻟﻠﻌﺒﺔ ﻓﻲ اﻟﻤﺪن اﻟﻜﺒﻴﺮة ﺟﺪاً.",
	["Keep old buildings"] = "اﻹﺑﻘﺎء ﻋﻠﻰ اﻟﻤﺒﺎﻧﻲ اﻟﻘﺪﻳﻤﺔ",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "ﻳﻀﻴﻒ راﺑﻄًﺎ ﻓﻲ ﻗﺎﺋﻤﺔ اﻟﺒﻨﺎء ﻟﻠﻤﺒﺎﻧﻲ اﻟﺘﻲ ﺣﻠّﺖ ﻣﺤﻠﻬﺎ ﻣﺒﺎنٍ ﺟﺪﻳﺪة.",
	["Show old buildings"] = "ﻋﺮض اﻟﻤﺒﺎﻧﻲ اﻟﻘﺪﻳﻤﺔ",
	["Show new buildings"] = "ﻋﺮض اﻟﻤﺒﺎﻧﻲ اﻟﺠﺪﻳﺪة",
	["My Presets"] = "إﻋﺪاداﺗﻲ اﻟﺠﺎﻫﺰة",
	["Player:"] = "اﻟﻼﻋﺐ:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "ﻟﻜﻞ ﻻﻋﺐ ﺧﻴﺎراﺗﻪ وإﻋﺪاداﺗﻪ اﻟﺠﺎﻫﺰة. اﻟﻠﻐﺔ ووﺿﻊ ﺷﺎﺷﺔ اﻟﻠﻤﺲ ﻣﺸﺘﺮﻛﺎن ﺑﻴﻦ اﻟﺠﻤﻴﻊ.",
	["Name for a new preset"] = "اﺳﻢ اﻹﻋﺪاد اﻟﺠﺪﻳﺪ",
	["SAVE NEW"] = "ﺣﻔﻆ ﺟﺪﻳﺪ",
	["You haven't saved any presets yet."] = "ﻟﻢ ﺗﺤﻔﻆ أي إﻋﺪادات ﺑﻌﺪ.",
	["Save over"] = "اﺳﺘﺒﺪال",
	["Replace this preset with your options as they are now?"] = "ﻫﻞ ﺗﺮﻳﺪ اﺳﺘﺒﺪال ﻫﺬا اﻹﻋﺪاد ﺑﺨﻴﺎراﺗﻚ اﻟﺤﺎﻟﻴﺔ؟",
	["Delete this preset?"] = "ﻫﻞ ﺗﺮﻳﺪ ﺣﺬف ﻫﺬا اﻹﻋﺪاد؟",
	["My preset"] = "إﻋﺪادي",
	["Slightly dark"] = "داﻛﻦ ﻗﻠﻴﻼً",
	["Light detail"] = "دﻗﺔ اﻹﺿﺎءة",
	["Low uses fewer, wider lights and is faster in large cities."] = "اﻟﺪﻗﺔ اﻟﻤﻨﺨﻔﻀﺔ أﺿﻮاء أﻗﻞ وأوﺳﻊ، وأﺳﺮع ﻓﻲ اﻟﻤﺪن اﻟﻜﺒﻴﺮة.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "ﻳﺘﻄﻠﺐ إﺻﻼح ﺑﺮﻧﺎﻣﺞ اﻟﻠﻌﺒﺔ ﻣﻦ ﺑﺮﻧﺎﻣﺞ إﻋﺪاد اﻟﻤﻮد. ﺑﺪوﻧﻪ ﻻ ﺗُﻀﺎء إﻻ اﻟﻤﺒﺎﻧﻲ اﻟﻘﺮﻳﺒﺔ.",
	["Medium low"] = "ﻣﺘﻮﺳﻂ ﻣﻨﺨﻔﺾ",
	["CHECK FOR UPDATES"] = "اﻟﺒﺤﺚ ﻋﻦ ﺗﺤﺪﻳﺜﺎت",
	["Before the update"] = "ﻗﺒﻞ اﻟﺘﺤﺪﻳﺚ",
	["Remove Twitter and Facebook"] = "إزاﻟﺔ Twitter و Facebook",
	["Their buttons and links in the menus."] = "أزرارﻫﻤﺎ ورواﺑﻄﻬﻤﺎ ﻓﻲ اﻟﻘﻮاﺋﻢ.",
	["Same-sex couples"] = "اﻷزواج اﻟﻤﺜﻠﻴﻮن",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "ﻓﻲ اﻟﻠﻌﺒﺔ اﻷﺻﻠﻴﺔ 20% ﻣﺜﻠﻴﻮن. ﻳﺘﺰوﺟﻮن ﺑﻌﺪ ﻣﺮﺳﻮم زواج اﻟﻤﺜﻠﻴﻴﻦ.",
	["Rain intensity"] = "ﺷﺪة اﻟﻤﻄﺮ",
	["How many raindrops fall."] = "ﻋﺪد ﻗﻄﺮات اﻟﻤﻄﺮ اﻟﻤﺘﺴﺎﻗﻄﺔ.",
	["Raindrops"] = "ﻗﻄﺮات اﻟﻤﻄﺮ",
	["How bright the falling drops look."] = "ﻣﺪى ﺳﻄﻮع اﻟﻘﻄﺮات اﻟﻤﺘﺴﺎﻗﻄﺔ.",
	["Darker drops"] = "ﻗﻄﺮات أﻏﻤﻖ",
	["Brighter drops"] = "ﻗﻄﺮات أﺳﻄﻊ",
	["A bit steeper"] = "أﺷﺪ ﻗﻠﻴﻼ",
	["Build roads on land the map keeps closed."] = "ﺷﻖ اﻟﻄﺮق ﻋﻠﻰ أراض ﺗُﺒﻘﻴﻬﺎ اﻟﺨﺮﻳﻄﺔ ﻣﻐﻠﻘﺔ.",
	["Needs Setup's game program fix."] = "ﻳﺘﻄﻠﺐ إﺻﻼح ﺑﺮﻧﺎﻣﺞ اﻟﻠﻌﺒﺔ ﻣﻦ ﺑﺮﻧﺎﻣﺞ إﻋﺪاد اﻟﻤﻮد.",
	["Daylight Blacks"] = "ﺳﻮاد اﻟﻈﻼل ﻧﻬﺎرا",
	["Deeper shadows by day, with less glare."] = "ﻇﻼل أﻋﻤﻖ ﻓﻲ اﻟﻨﻬﺎر، ووﻫﺞ أﻗﻞ.",
	["Deeper"] = "أﻋﻤﻖ",
	["Deepest"] = "اﻷﻋﻤﻖ",
	["Night Contrast"] = "ﺗﺒﺎﻳﻦ اﻟﻠﻴﻞ",
	["The difference between light and dark at night."] = "اﻟﻔﺮق ﺑﻴﻦ اﻟﻔﺎﺗﺢ واﻟﺪاﻛﻦ ﻟﻴﻼ.",
}
WORDS["chinese"] = {
	["Presets"] = "预设",
	["Building"] = "建筑",
	["Economy"] = "经济",
	["Game Rules"] = "游戏规则",
	["Music"] = "音乐",
	["Weather"] = "天气",
	["Comfort"] = "舒适",
	["All Options"] = "全部选项",
	["Changed"] = "已更改",
	["Building upkeep"] = "建筑维护费",
	["What buildings cost each month."] = "建筑每月要花的费用。",
	["Building cost"] = "建造费用",
	["What new buildings cost."] = "新建筑要花多少钱。",
	["Blueprint cost"] = "图纸费用",
	["What blueprints cost."] = "图纸要花多少钱。",
	["Fastest speed"] = "最快速度",
	["Raises the top game speed."] = "提高游戏的最高速度。",
	["Default (4x)"] = "默认（4倍）",
	["God mode"] = "上帝模式",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "没有选举、叛军和政变，资金每月补满。没有成就。",
	["Default"] = "默认",
	["On"] = "开",
	["Keep score when cheating"] = "作弊时保留分数",
	["Normally, using a cheat drops your mission score to 0."] = "通常，使用作弊会使关卡分数归零。",
	["Off"] = "关",
	["Road slopes"] = "道路坡度",
	["How steep a road can be."] = "道路可以修多陡。",
	["Steeper"] = "更陡",
	["Very steep"] = "很陡",
	["No limit"] = "无限制",
	["Where you can build"] = "可建造范围",
	["Build on closed-off land and steeper ground."] = "在封闭的土地和更陡的地面上建造。",
	["More land"] = "更多土地",
	["Even more"] = "还要更多",
	["Almost anywhere"] = "几乎任何地方",
	["Placing buildings"] = "摆放建筑",
	["Move buildings in smaller steps."] = "以更小的步幅移动建筑。",
	["Smaller steps"] = "小步幅",
	["Tiny steps"] = "微小步幅",
	["Police and robbers"] = "警察与劫匪",
	["What the police do when they catch a robber."] = "警察抓到劫匪后怎么做。",
	["Arrest"] = "逮捕",
	["Shoot"] = "开枪",
	["Wind turbine power"] = "风力发电机功率",
	["How much power each wind turbine makes."] = "每台风力发电机发多少电。",
	["Weather and time of day"] = "天气与时段",
	["Pick one, or set your own with the three options below."] = "选一个，或用下面的三个选项自行设定。",
	["Morning rain"] = "晨雨",
	["Rainy season"] = "雨季",
	["Rain all day"] = "整天下雨",
	["Rain at night"] = "夜间下雨",
	["Sound of rain"] = "雨声",
	["Endless morning"] = "永远是早晨",
	["Endless day"] = "永远是白天",
	["Endless sunset"] = "永远是日落",
	["Endless night"] = "永远是夜晚",
	["Custom"] = "自定义",
	["Morning"] = "早晨",
	["Day"] = "白天",
	["Cloudy"] = "多云",
	["Sunset"] = "日落",
	["Night"] = "夜晚",
	["Rain"] = "雨",
	["Time of day"] = "时段",
	["Stops the clock at one time of day."] = "让时间停在一天中的某个时段。",
	["Keeps the same weather at every time of day."] = "各个时段都保持同样的天气。",
	["Clear"] = "晴朗",
	["Light rain"] = "小雨",
	["Heavy rain"] = "大雨",
	["Storm"] = "暴风雨",
	["Thunder more often, and it rains through disasters too."] = "打雷更频繁，灾害期间也照样下雨。",
	["No raindrops"] = "不显示雨滴",
	["See and hear the rain, or leave some of it out."] = "雨可以又看又听，也可以去掉其中一部分。",
	["Has no effect while Time of day is set."] = "设定了时段时，此项无效。",
	["12 AM"] = "凌晨0点",
	["2 AM"] = "凌晨2点",
	["4 AM"] = "凌晨4点",
	["6 AM"] = "早上6点",
	["8 AM"] = "上午8点",
	["10 AM"] = "上午10点",
	["12 PM"] = "中午12点",
	["2 PM"] = "下午2点",
	["4 PM"] = "下午4点",
	["6 PM"] = "傍晚6点",
	["8 PM"] = "晚上8点",
	["10 PM"] = "晚上10点",
	["Rain effects"] = "下雨效果",
	["Sound only"] = "只有声音",
	["Visuals only"] = "只有画面",
	["Brightness"] = "亮度",
	["How bright the island is."] = "岛上有多亮。",
	["Day Contrast"] = "白天对比度",
	["The difference between light and dark by day."] = "白天明暗之间的差别。",
	["Color"] = "颜色",
	["How strong the colors are."] = "颜色有多浓。",
	["Black and white"] = "黑白",
	["Colorful nights"] = "多彩夜晚",
	["Nights are less gray but just as dark."] = "夜晚不那么灰，但一样黑。",
	["Bloom"] = "泛光",
	["The glow around bright things."] = "明亮物体周围的光晕。",
	["Low"] = "低",
	["Medium"] = "中",
	["Max"] = "最高",
	["UI brightness"] = "界面亮度",
	["How bright the menus and panels are."] = "菜单和面板有多亮。",
	["UI contrast"] = "界面对比度",
	["Softer or sharper menus and panels."] = "让菜单和面板更柔和或更分明。",
	["Haze"] = "雾霭",
	["The haze in the distance."] = "远处的雾霭。",
	["Zoom out"] = "拉远镜头",
	["How far out the camera can zoom."] = "镜头可以拉到多远。",
	["Sharpening"] = "锐化",
	["Crisper textures and edges."] = "让纹理和边缘更清晰。",
	["Ambient occlusion"] = "环境光遮蔽",
	["Soft shading in corners and under ledges."] = "墙角和突出部分下方的柔和阴影。",
	["High"] = "高",
	["Very high"] = "很高",
	["Camera shake"] = "镜头晃动",
	["The camera shakes during earthquakes, eruptions and explosions."] = "地震、火山喷发和爆炸时，镜头会晃动。",
	["Lightning flashes"] = "闪电闪光",
	["Dimmer flashes, and fewer of them."] = "闪光更暗，次数也更少。",
	["Soft"] = "柔和",
	["Gentle glow"] = "轻柔微光",
	["Message time"] = "消息显示时间",
	["How long messages stay on screen."] = "消息在屏幕上停留多久。",
	["2x as long"] = "2倍时长",
	["3x as long"] = "3倍时长",
	["Building style automation"] = "建筑样式自动化",
	["A different style for each new apartment building."] = "为每座新公寓楼挑选不同的样式。",
	["Building color automation"] = "建筑颜色自动化",
	["Paints buildings in different colors for you. Repaint picks another color."] = "自动把建筑漆成不同的颜色。重新粉刷会换一种颜色。",
	["Random"] = "随机",
	["Random, no gray"] = "随机，不含灰色",
	["Pollution"] = "污染",
	["How much your island pollutes. A change takes a few months to show."] = "你的岛屿产生多少污染。更改后要过几个月才能看出来。",
	["Private cars"] = "私家车",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "人们短途步行，更多地乘地铁。地铁站更便宜，并且从一开始就能建造。",
	["Happiness"] = "幸福度",
	["Makes everyone happier or less happy."] = "让所有人更幸福或更不幸福。",
	["Random disasters"] = "随机灾害",
	["Storms, earthquakes, fires, epidemics and recessions."] = "风暴、地震、火灾、疫病和经济衰退。",
	["Soundtrack"] = "配乐",
	["Chill skips the two most intense songs."] = "选舒缓时会跳过两首最激昂的歌曲。",
	["All songs"] = "全部歌曲",
	["Chill"] = "舒缓",
	["My music only"] = "只放我的音乐",
	["Traffic fixes"] = "交通修复",
	["Cars keep intersections clear and drive around traffic jams."] = "汽车不堵住路口，并绕开堵车路段。",
	["Roads in more places"] = "更多地方可修路",
	["Chart fixes"] = "图表修复",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "修正年鉴图表中的线条和年份，并让颜色更容易区分。",
	["The extra land stays open in this city, because you built on it."] = "额外的土地在这座城市里保持开放，因为你在上面建了建筑。",
	["Your own mix of the options below."] = "由下面的选项自行组合而成。",
	["Low right now, because Detail is set to Max in Options."] = "目前为低，因为选项里的细节设成了最高。",
	["The sky slowly brightens and fades. No flashes."] = "天空缓缓变亮又暗下。没有闪光。",
	["No flashes."] = "没有闪光。",
	["Bright white flashes, as the game shipped."] = "明亮的白色闪光，和游戏原版一样。",
	["Plays only the songs you added."] = "只播放你添加的歌曲。",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "你还没有添加任何歌曲，所以继续播放游戏的歌曲。添加方法见下文。",
	["Cozy"] = "温馨",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "轻松的游戏。没有灾害，不用为钱发愁，空气更干净，住宅色彩缤纷，音乐平静。会关闭成就。",
	["Recommended"] = "推荐",
	["All the fixes, better graphics and freer building. This is what you start with."] = "全部修复、更好的画面和更自由的建造。游戏一开始就是这套设置。",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "一切照游戏原版，连程序错误也一样，只是保留放大的界面。",
	["Free Building"] = "自由建造",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "建筑和图纸免费，而且几乎哪里都能建。其他一律不变。",
	["Easy on the Eyes"] = "护眼",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "没有镜头晃动和闪电闪光，雾霭更少，消息停留更久。其他一律不变。",
	["Always morning, always raining."] = "永远是早晨，一直下雨。",
	["Always cloudy, always raining."] = "永远多云，一直下雨。",
	["Always raining, but the time of day still changes."] = "一直下雨，但时段照常变化。",
	["Always night, always raining."] = "永远是夜晚，一直下雨。",
	["The sound of rain, with the normal weather."] = "有雨声，天气照常。",
	["Always morning, no rain."] = "永远是早晨，不下雨。",
	["Always daytime, no rain."] = "永远是白天，不下雨。",
	["Always sunset, no rain."] = "永远是日落，不下雨。",
	["Always night, no rain."] = "永远是夜晚，不下雨。",
	["Mod Options"] = "模组选项",
	["Undo"] = "撤销",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "点击歌曲即可播放。只有勾选的歌曲会进入轮播。要添加自己的歌曲，请把 .ogg 或 .wav 文件放进 %APPDATA%\\Tropico 4\\megamod\\Music。模组的 Setup 程序还能添加 .mp3 和其他文件。",
	["You haven't changed anything."] = "你还没有做任何更改。",
	["IN USE"] = "使用中",
	["USE THIS"] = "使用这个",
	["Now playing:"] = "正在播放：",
	["No song is playing at the moment."] = "目前没有播放任何歌曲。",
	["Detailed citizen thoughts"] = "详细的市民想法",
	["People have more on their minds, based on their own lives."] = "人们会根据自己的生活，有更多的心事。",
	["More names"] = "更多名字",
	["Adds Caribbean names for new citizens."] = "为新市民添加加勒比名字。",
	["Edict cost"] = "法令费用",
	["What it costs to issue an edict."] = "颁布一条法令要花多少钱。",
	["Construction time"] = "建造时间",
	["How long new buildings take to build."] = "新建筑要花多长时间建成。",
	["Export prices"] = "出口价格",
	["What your exports sell for. Import prices change too."] = "你的出口品能卖多少钱。进口价格也会变化。",
	["Foreign aid"] = "外国援助",
	["The money you get from the US and the USSR each year."] = "你每年从美国和苏联得到的钱。",
	["Tourist spending"] = "游客消费",
	["How much money tourists spend."] = "游客花多少钱。",
	["Immigration"] = "移民迁入",
	["How many people move to your island."] = "有多少人迁到你的岛上。",
	["Election support"] = "选举支持率",
	["Makes people more or less likely to vote for you."] = "让人们更愿意或更不愿意投票给你。",
	["Rebel attacks"] = "叛军袭击",
	["How often rebels attack, if you have any."] = "如果有叛军，他们多久袭击一次。",
	["Half as often"] = "频率减半",
	["Twice as often"] = "频率加倍",
	["Changes show right away."] = "更改立即生效。",
	["Rotating buildings"] = "建筑旋转",
	["How far a building turns each time."] = "建筑每次转多少。",
	["Half as far"] = "幅度减半",
	["5 degrees"] = "5度",
	["Building lights"] = "建筑灯光",
	["Lights up buildings from below at sunset and at night."] = "日落时和夜间从下方照亮建筑。",
	["Building transparency"] = "建筑透明化",
	["How close you can get before a building turns see-through."] = "靠到多近时建筑会变透明。",
	["Nearer"] = "更近",
	["Farther"] = "更远",
	["Never"] = "从不",
	["First Person"] = "第一人称",
	["Gentler"] = "更柔和",
	["Attractions only"] = "仅景点",
	["All buildings"] = "所有建筑",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "景点、酒店、餐馆、酒馆、地标和机场。",
	["Light brightness"] = "灯光亮度",
	["How bright the building lights are."] = "建筑灯光有多亮。",
	["Building lights are off right now."] = "建筑灯光现在是关闭的。",
	["Nights"] = "夜晚时长",
	["How much of each day is night. Goes well with building lights."] = "每天有多少时间是夜晚。和建筑灯光很搭配。",
	["Touchscreen mode"] = "触屏模式",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "拖动来移动地图，使用大按钮，点第二下才建造。",
	["How much people drive."] = "人们开车有多频繁。",
	["Fewer"] = "更少",
	["None"] = "没有",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "只有卡车、警车和其他工作车辆行驶。人们步行或乘地铁，所以要多建地铁。",
	["Other Mods"] = "其他模组",
	["Move up"] = "上移",
	["Changes to this list count from the next start of the game."] = "对此列表的更改从下次启动游戏起生效。",
	["This file has an error and was not read."] = "此文件有错误，未被读取。",
	["Headlights"] = "车头灯",
	["Cars light up the road at sunset and at night."] = "日落时和夜间，汽车照亮道路。",
	["Fonts"] = "字体",
	["Font"] = "字体",
	["For all of the game's texts."] = "用于游戏的所有文字。",
	["Font Size"] = "字体大小",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "用于其他字体。菜单是按窄字体设计的，所以较大的字母可能放不下。",
	["Fit to menus"] = "适应菜单",
	["Larger"] = "较大",
	["Full size"] = "原始大小",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "点击字体即可使用。要添加自己的字体，请把 .ttf 文件放进 %APPDATA%\\Tropico 4\\megamod\\Fonts，然后重新启动游戏。",
	["With other fonts some text may not fit."] = "使用其他字体时，有些文字可能放不下。",
	["Updates and Reporting Problems"] = "更新与问题报告",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "在网页浏览器中打开 GitHub，里面有一份等你填完的报告。在你在那里提交之前，什么都不会发送。你需要一个免费的 GitHub 账户。",
	["The report will include:"] = "报告将包含：",
	["OPEN GITHUB"] = "打开 GITHUB",
	["COPY TEXT"] = "复制文字",
	["All costs"] = "全部支出",
	["Everything the government pays for."] = "政府支付的一切费用。",
	["All income"] = "全部收入",
	["Everything the government earns."] = "政府挣得的一切收入。",
	["Rebel recruits"] = "叛军新兵",
	["How readily people turn rebel."] = "人们有多容易变成叛军。",
	["Crime"] = "犯罪",
	["How readily people turn to crime."] = "人们有多容易走上犯罪道路。",
	["Invasion threat"] = "入侵威胁",
	["A superpower on bad terms with you."] = "与你关系恶劣的超级大国。",
	["Twice as fast"] = "速度加倍",
	["Harder with the years"] = "逐年变难",
	["Rises with every year you play."] = "每玩一年就上升一些。",
	["+2% a year"] = "每年+2%",
	["+5% a year"] = "每年+5%",
	["Slow, then fast"] = "先慢后快",
	["+10% a year"] = "每年+10%",
	["Harder with income"] = "随收入变难",
	["Rises with what you earned last year."] = "随你去年的收入上升。",
	["+4% per $100k"] = "每$10万+4%",
	["+10% per $100k"] = "每$10万+10%",
	["+20% per $100k"] = "每$10万+20%",
	["Harder with treasury"] = "随国库变难",
	["Rises with the money you hold."] = "随你持有的资金上升。",
	["Harder on unrest too"] = "动乱也加剧",
	["The three above also raise rebel recruits and crime."] = "上面三项也会使叛军新兵和犯罪增加。",
	["People and Politics"] = "人民与政治",
	["Visuals"] = "画面",
	["Time and Weather"] = "时间与天气",
	["Fixes and Extras"] = "修复与附加功能",
	["Edicts at once"] = "同时生效的法令",
	["How many edicts can be active, not counting one-time edicts."] = "可以同时生效多少条法令，一次性法令不计在内。",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "已达法令上限。请关闭一条，或等某一条到期。",
	["Apartments"] = "公寓楼",
	["Homes and public"] = "住宅和公共建筑",
	["Repaint"] = "重新粉刷",
	["Search options"] = "搜索选项",
	["Nothing matches."] = "没有匹配项。",
	["Night darkness"] = "夜晚黑暗程度",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "夜晚有多黑。夜越黑，城市的灯光越显眼。",
	["Dark"] = "暗",
	["Darkest"] = "最暗",
	["Light"] = "淡",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "名称为橙色并标有 (!) 的字体，在你所用的语言里可能会截掉词语或字母。",
	["Language"] = "语言 (Language)",
	["For all of the game's texts. Counts from the next start."] = "用于游戏的所有文字。下次启动时生效。",
	["Chinese"] = "中文",
	["Russian"] = "俄语",
	["Arabic"] = "阿拉伯语",
	["Darker"] = "更暗",
	["Language and Fonts"] = "语言与字体",
	["Game bug fixes"] = "游戏错误修复",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "熟练的运输工运得更多，犯罪出现在治安差的地方，逮捕会让被捕者自己的家人难过，同性恋者只与同性恋者结婚。",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "由一名警察将目标逮捕并关押。关押多久取决于监狱。目标及其家人的尊敬度下降。",
	["(not installed)"] = "（未安装）",
	["GitHub releases"] = "GitHub 发布页",
	["Roads on closed-off land"] = "封闭土地上修路",
	["Build roads across land the map keeps closed."] = "在地图封闭的土地上修路。",
	["Striped apartments"] = "彩条公寓楼",
	["Gives apartment walls their own colors."] = "给公寓外墙涂上不同的颜色。",
	["Borderless full screen"] = "无边框全屏",
	["A window with no frame over the whole screen."] = "覆盖整个屏幕的无边框窗口。",
	["Large city crash fix"] = "大城市崩溃修复",
	["Stops a crash in very large cities."] = "防止超大城市中的游戏崩溃。",
	["Keep old buildings"] = "保留旧建筑",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "在建造菜单里加一个链接，可以回到被新建筑替代的旧建筑。",
	["Show old buildings"] = "显示旧建筑",
	["Show new buildings"] = "显示新建筑",
	["My Presets"] = "我的预设",
	["Player:"] = "玩家：",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "每位玩家都有自己的选项和预设。语言和触屏模式所有人共用。",
	["Name for a new preset"] = "新预设的名称",
	["SAVE NEW"] = "存为新预设",
	["You haven't saved any presets yet."] = "你还没有保存任何预设。",
	["Save over"] = "覆盖",
	["Replace this preset with your options as they are now?"] = "用当前选项替换这个预设吗？",
	["Delete this preset?"] = "删除这个预设吗？",
	["My preset"] = "我的预设",
	["Slightly dark"] = "稍暗",
	["Light detail"] = "灯光细节",
	["Low uses fewer, wider lights and is faster in large cities."] = "“低”使用更少、更宽的灯光，在大城市里更流畅。",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "需要 Setup 的游戏程序修复。没有它，只有近处的建筑会亮灯。",
	["Medium low"] = "中低",
	["CHECK FOR UPDATES"] = "检查更新",
	["Before the update"] = "更新之前",
	["Remove Twitter and Facebook"] = "移除 Twitter 和 Facebook",
	["Their buttons and links in the menus."] = "菜单里它们的按钮和链接。",
	["Same-sex couples"] = "同性伴侣",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "原版游戏里有20%的人是同性恋。颁布同性婚姻法令后他们才结婚。",
	["Rain intensity"] = "降雨强度",
	["How many raindrops fall."] = "落下多少雨滴。",
	["Raindrops"] = "雨滴",
	["How bright the falling drops look."] = "落下的雨滴看起来有多亮。",
	["Darker drops"] = "较暗的雨滴",
	["Brighter drops"] = "更亮的雨滴",
	["A bit steeper"] = "稍陡",
	["Build roads on land the map keeps closed."] = "在地图封闭的土地上修路。",
	["Needs Setup's game program fix."] = "需要 Setup 的游戏程序修复。",
	["Daylight Blacks"] = "白天暗部",
	["Deeper shadows by day, with less glare."] = "白天阴影更深，眩光更少。",
	["Deeper"] = "更深",
	["Deepest"] = "最深",
	["Night Contrast"] = "夜晚对比度",
	["The difference between light and dark at night."] = "夜晚明暗之间的差别。",
}
WORDS["french"] = {
	["Presets"] = "Préréglages",
	["Building"] = "Construction",
	["Economy"] = "Economie",
	["Game Rules"] = "Règles du jeu",
	["Music"] = "Musique",
	["Weather"] = "Météo",
	["Comfort"] = "Confort",
	["All Options"] = "Tout voir",
	["Changed"] = "Modifiées",
	["Building upkeep"] = "Entretien des bâtiments",
	["What buildings cost each month."] = "Ce que coûtent les bâtiments chaque mois.",
	["Building cost"] = "Prix des bâtiments",
	["What new buildings cost."] = "Ce que coûtent les nouveaux bâtiments.",
	["Blueprint cost"] = "Prix des plans",
	["What blueprints cost."] = "Ce que coûtent les plans.",
	["Fastest speed"] = "Vitesse maximale",
	["Raises the top game speed."] = "Augmente la vitesse maximale du jeu.",
	["Default (4x)"] = "Par défaut (4x)",
	["God mode"] = "Mode Dieu",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Ni élections, ni rebelles, ni coups d'Etat. Argent chaque mois. Pas de Succès.",
	["Default"] = "Par défaut",
	["On"] = "Activé",
	["Keep score when cheating"] = "Garder le score en trichant",
	["Normally, using a cheat drops your mission score to 0."] = "Normalement, tricher ramène le score de la mission à 0.",
	["Off"] = "Désactivé",
	["Road slopes"] = "Pente des routes",
	["How steep a road can be."] = "La pente maximale d'une route.",
	["Steeper"] = "Plus raide",
	["Very steep"] = "Très raide",
	["No limit"] = "Sans limite",
	["Where you can build"] = "Où construire",
	["Build on closed-off land and steeper ground."] = "Construisez sur les terrains interdits et les pentes plus raides.",
	["More land"] = "Plus de terrain",
	["Even more"] = "Encore plus",
	["Almost anywhere"] = "Presque partout",
	["Placing buildings"] = "Placer les bâtiments",
	["Move buildings in smaller steps."] = "Déplacez les bâtiments avec plus de précision.",
	["Smaller steps"] = "Plus précis",
	["Tiny steps"] = "Très précis",
	["Police and robbers"] = "Police et voleurs",
	["What the police do when they catch a robber."] = "Ce que fait la police quand elle attrape un voleur.",
	["Arrest"] = "Arrêter",
	["Shoot"] = "Tirer",
	["Wind turbine power"] = "Puissance des éoliennes",
	["How much power each wind turbine makes."] = "La quantité d'électricité produite par chaque éolienne.",
	["Weather and time of day"] = "Météo et heure du jour",
	["Pick one, or set your own with the three options below."] = "Choisissez une ambiance, ou composez-la avec les trois options ci-dessous.",
	["Morning rain"] = "Pluie du matin",
	["Rainy season"] = "Saison des pluies",
	["Rain all day"] = "Pluie continue",
	["Rain at night"] = "Pluie de nuit",
	["Sound of rain"] = "Bruit de pluie",
	["Endless morning"] = "Matin sans fin",
	["Endless day"] = "Jour sans fin",
	["Endless sunset"] = "Crépuscule sans fin",
	["Endless night"] = "Nuit sans fin",
	["Custom"] = "Personnalisé",
	["Morning"] = "Matin",
	["Day"] = "Journée",
	["Cloudy"] = "Nuageux",
	["Sunset"] = "Crépuscule",
	["Night"] = "Nuit",
	["Rain"] = "Pluie",
	["Time of day"] = "Heure du jour",
	["Stops the clock at one time of day."] = "Arrête l'horloge à une heure précise.",
	["Keeps the same weather at every time of day."] = "Garde la même météo à toute heure.",
	["Clear"] = "Dégagé",
	["Light rain"] = "Pluie légère",
	["Heavy rain"] = "Forte pluie",
	["Storm"] = "Orage",
	["Thunder more often, and it rains through disasters too."] = "Tonnerre plus fréquent, et la pluie continue pendant les catastrophes.",
	["No raindrops"] = "Sans gouttes",
	["See and hear the rain, or leave some of it out."] = "Voir et entendre la pluie, ou en retirer une partie.",
	["Has no effect while Time of day is set."] = "Sans effet quand une heure du jour est choisie.",
	["12 AM"] = "0 h",
	["2 AM"] = "2 h",
	["4 AM"] = "4 h",
	["6 AM"] = "6 h",
	["8 AM"] = "8 h",
	["10 AM"] = "10 h",
	["12 PM"] = "12 h",
	["2 PM"] = "14 h",
	["4 PM"] = "16 h",
	["6 PM"] = "18 h",
	["8 PM"] = "20 h",
	["10 PM"] = "22 h",
	["Rain effects"] = "Effets de pluie",
	["Sound only"] = "Son seul",
	["Visuals only"] = "Image seule",
	["Brightness"] = "Luminosité",
	["How bright the island is."] = "La luminosité de l'île.",
	["Day Contrast"] = "Contraste de jour",
	["The difference between light and dark by day."] = "L'écart entre le clair et le sombre, le jour.",
	["Color"] = "Couleurs",
	["How strong the colors are."] = "L'intensité des couleurs.",
	["Black and white"] = "Noir et blanc",
	["Colorful nights"] = "Nuits colorées",
	["Nights are less gray but just as dark."] = "Moins de gris la nuit. Il fait toujours aussi sombre.",
	["The glow around bright things."] = "Le halo autour de ce qui brille.",
	["Low"] = "Faible",
	["Medium"] = "Moyen",
	["UI brightness"] = "Luminosité interface",
	["How bright the menus and panels are."] = "La luminosité des menus et des panneaux.",
	["UI contrast"] = "Contraste interface",
	["Softer or sharper menus and panels."] = "Des menus et panneaux plus doux ou plus nets.",
	["Haze"] = "Brume",
	["The haze in the distance."] = "La brume au loin.",
	["Zoom out"] = "Zoom arrière",
	["How far out the camera can zoom."] = "Jusqu'où la caméra peut reculer.",
	["Sharpening"] = "Netteté",
	["Crisper textures and edges."] = "Des textures et des contours plus nets.",
	["Ambient occlusion"] = "Occlusion ambiante",
	["Soft shading in corners and under ledges."] = "Des ombres douces dans les coins et sous les rebords.",
	["High"] = "Elevé",
	["Very high"] = "Très élevé",
	["Camera shake"] = "Secousses de caméra",
	["The camera shakes during earthquakes, eruptions and explosions."] = "La caméra tremble pendant les séismes, les éruptions et les explosions.",
	["Lightning flashes"] = "Eclairs",
	["Dimmer flashes, and fewer of them."] = "Des éclairs moins vifs et moins fréquents.",
	["Soft"] = "Doux",
	["Gentle glow"] = "Lueur douce",
	["Message time"] = "Durée des messages",
	["How long messages stay on screen."] = "Le temps que les messages restent à l'écran.",
	["2x as long"] = "2x plus long",
	["3x as long"] = "3x plus long",
	["Building style automation"] = "Style automatique des bâtiments",
	["A different style for each new apartment building."] = "Choisit un style différent pour chaque nouvel immeuble.",
	["Building color automation"] = "Couleurs automatiques des bâtiments",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Peint les bâtiments de couleurs différentes à votre place. Repeindre change la couleur.",
	["Random"] = "Aléatoire",
	["Random, no gray"] = "Aléatoire sans gris",
	["How much your island pollutes. A change takes a few months to show."] = "A quel point votre île pollue. L'effet se voit après quelques mois.",
	["Private cars"] = "Voitures privées",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "Les gens font les petits trajets à pied et prennent plus le métro. Les stations sont moins chères et disponibles dès le début.",
	["Happiness"] = "Satisfaction",
	["Makes everyone happier or less happy."] = "Rend tout le monde plus ou moins satisfait.",
	["Random disasters"] = "Catastrophes aléatoires",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Tempêtes, séismes, incendies, épidémies et récessions.",
	["Soundtrack"] = "Bande-son",
	["Chill skips the two most intense songs."] = "\"Détente\" saute les deux morceaux les plus intenses.",
	["All songs"] = "Tous",
	["Chill"] = "Détente",
	["My music only"] = "Ma musique",
	["Traffic fixes"] = "Correctifs du trafic",
	["Cars keep intersections clear and drive around traffic jams."] = "Les voitures dégagent les carrefours et contournent les bouchons.",
	["Roads in more places"] = "Des routes partout",
	["Chart fixes"] = "Correctifs des graphiques",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Corrige les lignes et les années des graphiques de l'almanach, et rend les couleurs plus faciles à distinguer.",
	["The extra land stays open in this city, because you built on it."] = "Dans cette ville, les terrains ajoutés restent ouverts, car vous y avez déjà construit.",
	["Your own mix of the options below."] = "Votre propre mélange des options ci-dessous.",
	["Low right now, because Detail is set to Max in Options."] = "Faible en ce moment, car \"Détails\" est sur \"Max\" dans les Options.",
	["The sky slowly brightens and fades. No flashes."] = "Le ciel s'éclaire puis s'assombrit lentement. Aucun éclair.",
	["No flashes."] = "Aucun éclair.",
	["Bright white flashes, as the game shipped."] = "Des éclairs blancs et vifs, comme dans le jeu d'origine.",
	["Plays only the songs you added."] = "Ne joue que les morceaux que vous avez ajoutés.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Vous n'avez pas encore ajouté de morceaux : la musique du jeu continue. Voir ci-dessous pour ajouter les vôtres.",
	["Cozy"] = "Cosy",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Une partie tranquille. Ni catastrophes ni soucis d'argent, un air plus pur, des logements colorés et une musique calme. Désactive les Succès.",
	["Recommended"] = "Recommandé",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Toutes les corrections, de meilleurs graphismes et une construction plus libre. C'est le réglage de départ.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Tout comme dans le jeu d'origine, bugs compris. Seule l'interface agrandie reste.",
	["Free Building"] = "Construction libre",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Les bâtiments et les plans sont gratuits et se placent presque partout. Ne change rien d'autre.",
	["Easy on the Eyes"] = "Confort visuel",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "Ni secousses ni éclairs, moins de brume, et les messages restent plus longtemps. Ne change rien d'autre.",
	["Always morning, always raining."] = "Toujours le matin, toujours la pluie.",
	["Always cloudy, always raining."] = "Toujours nuageux, toujours la pluie.",
	["Always raining, but the time of day still changes."] = "Toujours la pluie. L'heure du jour change quand même.",
	["Always night, always raining."] = "Toujours la nuit, toujours la pluie.",
	["The sound of rain, with the normal weather."] = "Le bruit de la pluie, avec la météo normale.",
	["Always morning, no rain."] = "Toujours le matin, sans pluie.",
	["Always daytime, no rain."] = "Toujours le jour, sans pluie.",
	["Always sunset, no rain."] = "Toujours le crépuscule, sans pluie.",
	["Always night, no rain."] = "Toujours la nuit, sans pluie.",
	["Mod Options"] = "Options du mod",
	["Undo"] = "Annuler",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Cliquez sur un morceau pour l'écouter. Seuls les morceaux cochés sont joués. Pour ajouter les vôtres, mettez des fichiers .ogg ou .wav dans %APPDATA%\\Tropico 4\\megamod\\Music. Le programme Setup du mod peut aussi ajouter des .mp3 et d'autres fichiers.",
	["You haven't changed anything."] = "Vous n'avez rien modifié.",
	["IN USE"] = "ACTIF",
	["USE THIS"] = "UTILISER",
	["Now playing:"] = "En cours :",
	["No song is playing at the moment."] = "Aucun morceau en ce moment.",
	["Detailed citizen thoughts"] = "Pensées détaillées",
	["People have more on their minds, based on their own lives."] = "Les citoyens ont plus de choses en tête, tirées de leur propre vie.",
	["More names"] = "Plus de noms",
	["Adds Caribbean names for new citizens."] = "Ajoute des noms caribéens pour les nouveaux citoyens.",
	["Edict cost"] = "Prix des décrets",
	["What it costs to issue an edict."] = "Ce que coûte la promulgation d'un décret.",
	["Construction time"] = "Durée des chantiers",
	["How long new buildings take to build."] = "Le temps qu'il faut pour construire un bâtiment.",
	["Export prices"] = "Prix à l'exportation",
	["What your exports sell for. Import prices change too."] = "Ce que rapportent vos exportations. Les importations suivent.",
	["Foreign aid"] = "Aide étrangère",
	["The money you get from the US and the USSR each year."] = "L'argent versé chaque année par les USA et l'URSS.",
	["Tourist spending"] = "Dépenses des touristes",
	["How much money tourists spend."] = "Ce que dépensent les touristes.",
	["How many people move to your island."] = "Combien de gens viennent s'installer sur votre île.",
	["Election support"] = "Soutien aux élections",
	["Makes people more or less likely to vote for you."] = "Les gens votent plus ou moins volontiers pour vous.",
	["Rebel attacks"] = "Attaques rebelles",
	["How often rebels attack, if you have any."] = "La fréquence des attaques, si vous avez des rebelles.",
	["Half as often"] = "2x moins souvent",
	["Twice as often"] = "2x plus souvent",
	["Changes show right away."] = "Les changements sont visibles aussitôt.",
	["Rotating buildings"] = "Rotation des bâtiments",
	["How far a building turns each time."] = "De combien un bâtiment tourne à chaque fois.",
	["Half as far"] = "Moitié moins",
	["5 degrees"] = "5 degrés",
	["Building lights"] = "Eclairage des bâtiments",
	["Lights up buildings from below at sunset and at night."] = "Eclaire les bâtiments par en dessous au coucher du soleil et la nuit.",
	["Building transparency"] = "Transparence des bâtiments",
	["How close you can get before a building turns see-through."] = "A quelle distance un bâtiment devient transparent.",
	["Nearer"] = "Plus près",
	["Farther"] = "Plus loin",
	["Never"] = "Jamais",
	["First Person"] = "Vue à la première personne",
	["Gentler"] = "Plus douces",
	["Attractions only"] = "Attractions",
	["All buildings"] = "Tous les bâtiments",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Attractions, hôtels, restaurants, bars, monuments et aéroports.",
	["Light brightness"] = "Intensité des lumières",
	["How bright the building lights are."] = "L'intensité de l'éclairage des bâtiments.",
	["Building lights are off right now."] = "L'éclairage des bâtiments est désactivé.",
	["Nights"] = "Nuits",
	["How much of each day is night. Goes well with building lights."] = "Part de la nuit dans chaque journée. Va bien avec l'éclairage des bâtiments.",
	["Touchscreen mode"] = "Mode tactile",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Faites glisser pour déplacer la carte, utilisez de grands boutons et touchez une seconde fois pour construire.",
	["How much people drive."] = "A quel point les gens utilisent la voiture.",
	["Fewer"] = "Moins",
	["None"] = "Aucune",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Seuls les camions, la police et les véhicules de service roulent. Les gens marchent ou prennent le métro : prévoyez assez de stations.",
	["Other Mods"] = "Autres mods",
	["Move up"] = "Monter",
	["Changes to this list count from the next start of the game."] = "Les changements dans cette liste s'appliquent au prochain démarrage du jeu.",
	["This file has an error and was not read."] = "Ce fichier contient une erreur et n'a pas été lu.",
	["Headlights"] = "Phares",
	["Cars light up the road at sunset and at night."] = "Les voitures éclairent la route au coucher du soleil et la nuit.",
	["Fonts"] = "Polices",
	["Font"] = "Police",
	["For all of the game's texts."] = "Pour tous les textes du jeu.",
	["Font Size"] = "Taille de police",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Pour les autres polices. Les menus ont été dessinés pour une police étroite : des lettres plus grandes peuvent déborder.",
	["Fit to menus"] = "Adaptée aux menus",
	["Larger"] = "Plus grande",
	["Full size"] = "Taille réelle",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Cliquez sur une police pour l'utiliser. Pour ajouter les vôtres, mettez des fichiers .ttf dans %APPDATA%\\Tropico 4\\megamod\\Fonts et redémarrez le jeu.",
	["With other fonts some text may not fit."] = "Avec d'autres polices, certains textes peuvent déborder.",
	["Updates and Reporting Problems"] = "Mises à jour et problèmes",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Ouvre GitHub dans votre navigateur avec un rapport à compléter. Rien n'est envoyé avant que vous ne le validiez là-bas. Il vous faut un compte GitHub gratuit.",
	["The report will include:"] = "Le rapport contiendra :",
	["OPEN GITHUB"] = "OUVRIR GITHUB",
	["COPY TEXT"] = "COPIER",
	["All costs"] = "Toutes les dépenses",
	["Everything the government pays for."] = "Tout ce que paie le gouvernement.",
	["All income"] = "Tous les revenus",
	["Everything the government earns."] = "Tout ce que gagne le gouvernement.",
	["Rebel recruits"] = "Nouveaux rebelles",
	["How readily people turn rebel."] = "La facilité avec laquelle on se rebelle.",
	["Crime"] = "Criminalité",
	["How readily people turn to crime."] = "La facilité avec laquelle on devient criminel.",
	["Invasion threat"] = "Menace d'invasion",
	["A superpower on bad terms with you."] = "Une superpuissance en mauvais termes avec vous.",
	["Twice as fast"] = "Deux fois plus vite",
	["Harder with the years"] = "Plus dur avec les années",
	["Rises with every year you play."] = "Monte à chaque année de jeu.",
	["+2% a year"] = "+2% par an",
	["+5% a year"] = "+5% par an",
	["Slow, then fast"] = "Lent puis rapide",
	["+10% a year"] = "+10% par an",
	["Harder with income"] = "Plus dur avec les revenus",
	["Rises with what you earned last year."] = "Monte avec les revenus de l'an dernier.",
	["+4% per $100k"] = "+4% / 100k $",
	["+10% per $100k"] = "+10% / 100k $",
	["+20% per $100k"] = "+20% / 100k $",
	["Harder with treasury"] = "Plus dur avec le trésor",
	["Rises with the money you hold."] = "Monte avec l'argent que vous avez.",
	["Harder on unrest too"] = "Rebelles et crime aussi",
	["The three above also raise rebel recruits and crime."] = "Les trois ci-dessus augmentent aussi rebelles et criminalité.",
	["People and Politics"] = "Peuple et politique",
	["Visuals"] = "Visuels",
	["Time and Weather"] = "Heure et météo",
	["Fixes and Extras"] = "Correctifs et bonus",
	["Edicts at once"] = "Décrets en même temps",
	["How many edicts can be active, not counting one-time edicts."] = "Nombre de décrets actifs permis, hors décrets ponctuels.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Limite de décrets atteinte. Désactivez-en un ou attendez la fin de l'un d'eux.",
	["Apartments"] = "Appartements",
	["Homes and public"] = "Logis et publics",
	["Repaint"] = "Repeindre",
	["Search options"] = "Chercher une option",
	["Nothing matches."] = "Aucun résultat.",
	["Night darkness"] = "Obscurité des nuits",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "La noirceur des nuits. Plus elles sont noires, mieux les lumières de la ville ressortent.",
	["Dark"] = "Sombres",
	["Darkest"] = "Les plus sombres",
	["Light"] = "Légère",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Un nom en orange, marqué (!), peut couper des mots ou des lettres dans votre langue.",
	["Language"] = "Langue",
	["For all of the game's texts. Counts from the next start."] = "Pour tous les textes du jeu. Prend effet au prochain démarrage.",
	["Chinese"] = "Chinois",
	["Russian"] = "Russe",
	["Arabic"] = "Arabe",
	["Darker"] = "Plus sombres",
	["Language and Fonts"] = "Langue et polices",
	["Game bug fixes"] = "Bogues du jeu corrigés",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "Les routiers qualifiés transportent davantage, le crime naît là où l'on n'est pas en sécurité, une arrestation affecte la famille de la personne arrêtée, et les gays n'épousent que des gays.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Un agent de police arrête la cible et l'emprisonne. La durée dépend de la prison. Cela diminue le respect de la cible et de sa famille.",
	["(not installed)"] = "(non installé)",
	["GitHub releases"] = "Versions sur GitHub",
	["Roads on closed-off land"] = "Routes en terrain interdit",
	["Build roads across land the map keeps closed."] = "Des routes à travers les terrains interdits.",
	["Striped apartments"] = "Immeubles à bandes",
	["Gives apartment walls their own colors."] = "Donne aux immeubles leurs propres couleurs.",
	["Borderless full screen"] = "Plein écran sans bordure",
	["A window with no frame over the whole screen."] = "Une fenêtre sans cadre sur tout l'écran.",
	["Large city crash fix"] = "Plantage des grandes villes",
	["Stops a crash in very large cities."] = "Évite un plantage dans les très grandes villes.",
	["Keep old buildings"] = "Garder les anciens bâtiments",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Ajoute au menu de construction un lien vers les bâtiments remplacés.",
	["Show old buildings"] = "Voir les anciens bâtiments",
	["Show new buildings"] = "Voir les nouveaux bâtiments",
	["My Presets"] = "Mes préréglages",
	["Player:"] = "Joueur :",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "Chaque joueur a ses propres options et préréglages. La langue et le mode tactile sont communs à tous.",
	["Name for a new preset"] = "Nom du nouveau préréglage",
	["SAVE NEW"] = "CRÉER",
	["You haven't saved any presets yet."] = "Vous n'avez pas encore enregistré de préréglage.",
	["Save over"] = "Écraser",
	["Replace this preset with your options as they are now?"] = "Remplacer ce préréglage par vos options actuelles ?",
	["Delete this preset?"] = "Supprimer ce préréglage ?",
	["My preset"] = "Mon préréglage",
	["Slightly dark"] = "Un peu sombres",
	["Light detail"] = "Détail des lumières",
	["Low uses fewer, wider lights and is faster in large cities."] = "Faible : des lumières moins nombreuses et plus larges, plus rapide en grande ville.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Nécessite le correctif du programme du jeu (Setup). Sans lui, seuls les bâtiments proches sont éclairés.",
	["Medium low"] = "Assez faible",
	["CHECK FOR UPDATES"] = "MISES À JOUR",
	["Before the update"] = "Avant la mise à jour",
	["Remove Twitter and Facebook"] = "Retirer Twitter et Facebook",
	["Their buttons and links in the menus."] = "Leurs boutons et liens dans les menus.",
	["Same-sex couples"] = "Couples de même sexe",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "Jeu d'origine : 20 % de gays. Mariage : décret « Mariages homosexuels ».",
	["Rain intensity"] = "Intensité de la pluie",
	["How many raindrops fall."] = "Le nombre de gouttes qui tombent.",
	["Raindrops"] = "Gouttes de pluie",
	["How bright the falling drops look."] = "La luminosité des gouttes qui tombent.",
	["Darker drops"] = "Gouttes plus sombres",
	["Brighter drops"] = "Gouttes plus claires",
	["A bit steeper"] = "Un peu plus raide",
	["Build roads on land the map keeps closed."] = "Construisez des routes sur les terrains fermés par la carte.",
	["Needs Setup's game program fix."] = "Nécessite le correctif du programme du jeu (Setup).",
	["Daylight Blacks"] = "Noirs en journée",
	["Deeper shadows by day, with less glare."] = "Des ombres plus profondes le jour, avec moins d'éblouissement.",
	["Deeper"] = "Plus profonds",
	["Deepest"] = "Très profonds",
	["Night Contrast"] = "Contraste de nuit",
	["The difference between light and dark at night."] = "L'écart entre le clair et le sombre, la nuit.",
}
WORDS["german"] = {
	["Presets"] = "Voreinstellungen",
	["Building"] = "Bauen",
	["Economy"] = "Wirtschaft",
	["Game Rules"] = "Spielregeln",
	["Music"] = "Musik",
	["Weather"] = "Wetter",
	["Comfort"] = "Komfort",
	["All Options"] = "Alle Optionen",
	["Changed"] = "Geändert",
	["Building upkeep"] = "Unterhaltskosten",
	["What buildings cost each month."] = "Was Gebäude jeden Monat kosten.",
	["Building cost"] = "Baukosten",
	["What new buildings cost."] = "Was neue Gebäude kosten.",
	["Blueprint cost"] = "Bauplankosten",
	["What blueprints cost."] = "Was Baupläne kosten.",
	["Fastest speed"] = "Maximale Spielgeschwindigkeit",
	["Raises the top game speed."] = "Erhöht die maximale Spielgeschwindigkeit.",
	["Default (4x)"] = "Standard (4x)",
	["God mode"] = "Gottmodus",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Keine Wahlen, Rebellen oder Putsche. Jeden Monat neues Geld. Keine Erfolge.",
	["Default"] = "Standard",
	["On"] = "Ein",
	["Keep score when cheating"] = "Punkte trotz Cheats behalten",
	["Normally, using a cheat drops your mission score to 0."] = "Normalerweise setzt ein Cheat Ihre Missionspunkte auf 0.",
	["Off"] = "Aus",
	["Road slopes"] = "Straßensteigung",
	["How steep a road can be."] = "Wie steil eine Straße sein darf.",
	["Steeper"] = "Steiler",
	["Very steep"] = "Sehr steil",
	["No limit"] = "Unbegrenzt",
	["Where you can build"] = "Bauland",
	["Build on closed-off land and steeper ground."] = "Bauen Sie auf gesperrtem Land und an steileren Hängen.",
	["More land"] = "Mehr Land",
	["Even more"] = "Noch mehr",
	["Almost anywhere"] = "Fast überall",
	["Placing buildings"] = "Gebäude platzieren",
	["Move buildings in smaller steps."] = "Gebäude in kleineren Schritten bewegen.",
	["Smaller steps"] = "Kleinere Schritte",
	["Tiny steps"] = "Winzige Schritte",
	["Police and robbers"] = "Polizei und Räuber",
	["What the police do when they catch a robber."] = "Was die Polizei tut, wenn sie einen Räuber fasst.",
	["Arrest"] = "Verhaften",
	["Shoot"] = "Schießen",
	["Wind turbine power"] = "Leistung der Windturbinen",
	["How much power each wind turbine makes."] = "Wie viel Strom jede Windturbine erzeugt.",
	["Weather and time of day"] = "Wetter und Tageszeit",
	["Pick one, or set your own with the three options below."] = "Wählen Sie etwas aus oder stellen Sie unten alles selbst ein.",
	["Morning rain"] = "Morgenregen",
	["Rainy season"] = "Regenzeit",
	["Rain all day"] = "Dauerregen",
	["Rain at night"] = "Regen bei Nacht",
	["Sound of rain"] = "Regengeräusche",
	["Endless morning"] = "Ewiger Morgen",
	["Endless day"] = "Ewiger Tag",
	["Endless sunset"] = "Ewiger Abend",
	["Endless night"] = "Ewige Nacht",
	["Custom"] = "Benutzerdefiniert",
	["Morning"] = "Morgen",
	["Day"] = "Tag",
	["Cloudy"] = "Bewölkt",
	["Sunset"] = "Sonnenuntergang",
	["Night"] = "Nacht",
	["Rain"] = "Regen",
	["Time of day"] = "Tageszeit",
	["Stops the clock at one time of day."] = "Hält die Uhr bei einer Tageszeit an.",
	["Keeps the same weather at every time of day."] = "Das Wetter bleibt zu jeder Tageszeit gleich.",
	["Clear"] = "Klar",
	["Light rain"] = "Leichter Regen",
	["Heavy rain"] = "Starker Regen",
	["Storm"] = "Gewitter",
	["Thunder more often, and it rains through disasters too."] = "Öfter Donner, und es regnet auch während Katastrophen.",
	["No raindrops"] = "Ohne Tropfen",
	["See and hear the rain, or leave some of it out."] = "Regen sehen und hören oder einen Teil davon weglassen.",
	["Has no effect while Time of day is set."] = "Wirkt nicht, solange eine Tageszeit eingestellt ist.",
	["12 AM"] = "0 Uhr",
	["2 AM"] = "2 Uhr",
	["4 AM"] = "4 Uhr",
	["6 AM"] = "6 Uhr",
	["8 AM"] = "8 Uhr",
	["10 AM"] = "10 Uhr",
	["12 PM"] = "12 Uhr",
	["2 PM"] = "14 Uhr",
	["4 PM"] = "16 Uhr",
	["6 PM"] = "18 Uhr",
	["8 PM"] = "20 Uhr",
	["10 PM"] = "22 Uhr",
	["Rain effects"] = "Regeneffekte",
	["Sound only"] = "Nur Ton",
	["Visuals only"] = "Nur Bild",
	["Brightness"] = "Helligkeit",
	["How bright the island is."] = "Wie hell die Insel ist.",
	["Day Contrast"] = "Kontrast bei Tag",
	["The difference between light and dark by day."] = "Der Unterschied zwischen Hell und Dunkel am Tag.",
	["Color"] = "Farben",
	["How strong the colors are."] = "Wie kräftig die Farben sind.",
	["Black and white"] = "Schwarzweiß",
	["Colorful nights"] = "Farbige Nächte",
	["Nights are less gray but just as dark."] = "Nachts weniger Grau. Es bleibt genauso dunkel.",
	["The glow around bright things."] = "Das Leuchten um helle Dinge.",
	["Low"] = "Niedrig",
	["Medium"] = "Mittel",
	["UI brightness"] = "UI-Helligkeit",
	["How bright the menus and panels are."] = "Wie hell Menüs und Anzeigen sind.",
	["UI contrast"] = "UI-Kontrast",
	["Softer or sharper menus and panels."] = "Weichere oder kräftigere Menüs und Anzeigen.",
	["Haze"] = "Dunst",
	["The haze in the distance."] = "Der Dunst in der Ferne.",
	["Zoom out"] = "Herauszoomen",
	["How far out the camera can zoom."] = "Wie weit die Kamera herauszoomen kann.",
	["Sharpening"] = "Schärfe",
	["Crisper textures and edges."] = "Schärfere Texturen und Kanten.",
	["Ambient occlusion"] = "Umgebungsverdeckung",
	["Soft shading in corners and under ledges."] = "Weiche Schatten in Ecken und unter Vorsprüngen.",
	["High"] = "Hoch",
	["Very high"] = "Sehr hoch",
	["Camera shake"] = "Kamerawackeln",
	["The camera shakes during earthquakes, eruptions and explosions."] = "Die Kamera wackelt bei Erdbeben, Vulkanausbrüchen und Explosionen.",
	["Lightning flashes"] = "Blitze",
	["Dimmer flashes, and fewer of them."] = "Schwächere und seltenere Blitze.",
	["Soft"] = "Sanft",
	["Gentle glow"] = "Sanftes Leuchten",
	["Message time"] = "Meldungsdauer",
	["How long messages stay on screen."] = "Wie lange Meldungen auf dem Bildschirm bleiben.",
	["2x as long"] = "2x so lange",
	["3x as long"] = "3x so lange",
	["Building style automation"] = "Gebäudestil automatisch",
	["A different style for each new apartment building."] = "Wählt für jedes neue Wohnhaus einen anderen Stil.",
	["Building color automation"] = "Gebäudefarben automatisch",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Streicht Gebäude für Sie in verschiedenen Farben. Neu streichen wechselt die Farbe.",
	["Random"] = "Zufällig",
	["Random, no gray"] = "Zufällig ohne Grau",
	["Pollution"] = "Verschmutzung",
	["How much your island pollutes. A change takes a few months to show."] = "Wie stark Ihre Insel verschmutzt wird. Man merkt es erst nach Monaten.",
	["Private cars"] = "Privatautos",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "Kurze Wege gehen die Leute zu Fuß, und sie nutzen öfter die Metro. Metrostationen sind billiger und von Anfang an verfügbar.",
	["Happiness"] = "Zufriedenheit",
	["Makes everyone happier or less happy."] = "Macht alle zufriedener oder unzufriedener.",
	["Random disasters"] = "Zufällige Katastrophen",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Stürme, Erdbeben, Brände, Epidemien und Rezessionen.",
	["Chill skips the two most intense songs."] = "\"Ruhig\" lässt die zwei wildesten Lieder weg.",
	["All songs"] = "Alle Lieder",
	["Chill"] = "Ruhig",
	["My music only"] = "Nur meine Musik",
	["Traffic fixes"] = "Verkehrskorrekturen",
	["Cars keep intersections clear and drive around traffic jams."] = "Autos halten Kreuzungen frei und umfahren Staus.",
	["Roads in more places"] = "Straßen an mehr Orten",
	["Chart fixes"] = "Diagrammkorrekturen",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Berichtigt Linien und Jahre in den Diagrammen des Journals und macht die Farben leichter unterscheidbar.",
	["The extra land stays open in this city, because you built on it."] = "Das zusätzliche Land bleibt in dieser Stadt offen, weil Sie darauf gebaut haben.",
	["Your own mix of the options below."] = "Ihre eigene Mischung aus den Optionen unten.",
	["Low right now, because Detail is set to Max in Options."] = "Zurzeit niedrig, weil \"Details\" in den Optionen auf \"Max\" steht.",
	["The sky slowly brightens and fades. No flashes."] = "Der Himmel wird langsam heller und wieder dunkler. Keine Blitze.",
	["No flashes."] = "Keine Blitze.",
	["Bright white flashes, as the game shipped."] = "Grelle weiße Blitze wie im Originalspiel.",
	["Plays only the songs you added."] = "Spielt nur die Lieder, die Sie hinzugefügt haben.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Sie haben noch keine Lieder hinzugefügt, darum läuft weiter die Musik des Spiels. Wie es geht, steht unten.",
	["Cozy"] = "Gemütlich",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Ein entspanntes Spiel. Keine Katastrophen, keine Geldsorgen, sauberere Luft, bunte Häuser und ruhige Musik. Deaktiviert Erfolge.",
	["Recommended"] = "Empfohlen",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Alle Fehlerbehebungen, bessere Grafik und freieres Bauen. Damit beginnen Sie.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Alles wie im Originalspiel, auch die Fehler. Nur die größere Oberfläche bleibt.",
	["Free Building"] = "Freies Bauen",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Gebäude und Baupläne sind kostenlos, und Sie können fast überall bauen. Sonst ändert sich nichts.",
	["Easy on the Eyes"] = "Augenschonend",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "Kein Kamerawackeln, keine Blitze, weniger Dunst, und Meldungen bleiben länger. Sonst ändert sich nichts.",
	["Always morning, always raining."] = "Immer Morgen, immer Regen.",
	["Always cloudy, always raining."] = "Immer bewölkt, immer Regen.",
	["Always raining, but the time of day still changes."] = "Immer Regen. Die Tageszeit wechselt weiter.",
	["Always night, always raining."] = "Immer Nacht, immer Regen.",
	["The sound of rain, with the normal weather."] = "Das Geräusch von Regen beim normalen Wetter.",
	["Always morning, no rain."] = "Immer Morgen, kein Regen.",
	["Always daytime, no rain."] = "Immer Tag, kein Regen.",
	["Always sunset, no rain."] = "Immer Sonnenuntergang, kein Regen.",
	["Always night, no rain."] = "Immer Nacht, kein Regen.",
	["Mod Options"] = "Mod-Optionen",
	["Undo"] = "Rückgängig",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Klicken Sie auf ein Lied, um es abzuspielen. Nur angehakte Lieder werden gespielt. Eigene Musik: Legen Sie .ogg- oder .wav-Dateien in %APPDATA%\\Tropico 4\\megamod\\Music. Das Setup der Mod kann auch .mp3 und andere Dateien hinzufügen.",
	["You haven't changed anything."] = "Sie haben nichts geändert.",
	["IN USE"] = "AKTIV",
	["USE THIS"] = "VERWENDEN",
	["Now playing:"] = "Es läuft:",
	["No song is playing at the moment."] = "Zurzeit läuft kein Lied.",
	["Detailed citizen thoughts"] = "Ausführlichere Gedanken der Bürger",
	["People have more on their minds, based on their own lives."] = "Die Bürger machen sich mehr Gedanken, passend zu ihrem eigenen Leben.",
	["More names"] = "Mehr Namen",
	["Adds Caribbean names for new citizens."] = "Karibische Namen für neue Bürger.",
	["Edict cost"] = "Kosten der Erlasse",
	["What it costs to issue an edict."] = "Was es kostet, einen Erlass zu verabschieden.",
	["Construction time"] = "Bauzeit",
	["How long new buildings take to build."] = "Wie lange der Bau neuer Gebäude dauert.",
	["Export prices"] = "Exportpreise",
	["What your exports sell for. Import prices change too."] = "Was Ihre Exporte einbringen. Importpreise ändern sich mit.",
	["Foreign aid"] = "Entwicklungshilfe",
	["The money you get from the US and the USSR each year."] = "Das Geld, das Sie jedes Jahr von den USA und der UdSSR bekommen.",
	["Tourist spending"] = "Touristenausgaben",
	["How much money tourists spend."] = "Wie viel Geld Touristen ausgeben.",
	["Immigration"] = "Einwanderung",
	["How many people move to your island."] = "Wie viele Menschen auf Ihre Insel ziehen.",
	["Election support"] = "Unterstützung bei Wahlen",
	["Makes people more or less likely to vote for you."] = "Die Leute stimmen eher oder seltener für Sie.",
	["Rebel attacks"] = "Rebellenangriffe",
	["How often rebels attack, if you have any."] = "Wie oft Rebellen angreifen, falls es welche gibt.",
	["Half as often"] = "Halb so oft",
	["Twice as often"] = "Doppelt so oft",
	["Changes show right away."] = "Änderungen sind sofort zu sehen.",
	["Rotating buildings"] = "Gebäude drehen",
	["How far a building turns each time."] = "Wie weit sich ein Gebäude pro Schritt dreht.",
	["Half as far"] = "Halb so weit",
	["5 degrees"] = "5 Grad",
	["Building lights"] = "Gebäudebeleuchtung",
	["Lights up buildings from below at sunset and at night."] = "Beleuchtet Gebäude abends und nachts von unten.",
	["Building transparency"] = "Gebäudetransparenz",
	["How close you can get before a building turns see-through."] = "Wie nah man herankommt, bevor ein Gebäude durchsichtig wird.",
	["Nearer"] = "Näher",
	["Farther"] = "Weiter weg",
	["Never"] = "Nie",
	["First Person"] = "Egoperspektive",
	["Gentler"] = "Sanfter",
	["Attractions only"] = "Nur Attraktionen",
	["All buildings"] = "Alle Gebäude",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Attraktionen, Hotels, Restaurants, Kneipen, Wahrzeichen und Flughäfen.",
	["Light brightness"] = "Helligkeit der Lichter",
	["How bright the building lights are."] = "Wie hell die Gebäudebeleuchtung ist.",
	["Building lights are off right now."] = "Die Gebäudebeleuchtung ist gerade aus.",
	["Nights"] = "Nächte",
	["How much of each day is night. Goes well with building lights."] = "Wie viel von jedem Tag Nacht ist. Passt gut zur Gebäudebeleuchtung.",
	["Touchscreen mode"] = "Touchscreen-Modus",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Karte durch Ziehen bewegen, große Knöpfe, und zum Bauen ein zweites Mal tippen.",
	["How much people drive."] = "Wie viel die Leute Auto fahren.",
	["Fewer"] = "Weniger",
	["None"] = "Keine",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Nur Lkw, Polizei und andere Arbeitsfahrzeuge fahren. Die Leute gehen zu Fuß oder nehmen die Metro, also bauen Sie genug Stationen.",
	["Other Mods"] = "Andere Mods",
	["Move up"] = "Nach oben",
	["Changes to this list count from the next start of the game."] = "Änderungen an dieser Liste gelten ab dem nächsten Spielstart.",
	["This file has an error and was not read."] = "Diese Datei enthält einen Fehler und wurde nicht gelesen.",
	["Headlights"] = "Scheinwerfer",
	["Cars light up the road at sunset and at night."] = "Autos beleuchten abends und nachts die Straße.",
	["Fonts"] = "Schriften",
	["Font"] = "Schriftart",
	["For all of the game's texts."] = "Für alle Texte des Spiels.",
	["Font Size"] = "Schriftgröße",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Für andere Schriften. Die Menüs sind für eine schmale Schrift gemacht, größere Buchstaben passen nicht immer.",
	["Fit to menus"] = "Passend",
	["Larger"] = "Größer",
	["Full size"] = "Volle Größe",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Klicken Sie auf eine Schrift, um sie zu verwenden. Eigene Schriften: Legen Sie .ttf-Dateien in %APPDATA%\\Tropico 4\\megamod\\Fonts und starten Sie das Spiel neu.",
	["With other fonts some text may not fit."] = "Mit anderen Schriften passen manche Texte vielleicht nicht.",
	["Updates and Reporting Problems"] = "Updates und Problemberichte",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Öffnet GitHub im Browser mit einem vorbereiteten Bericht. Gesendet wird erst, wenn Sie ihn dort abschicken. Sie brauchen ein kostenloses GitHub-Konto.",
	["The report will include:"] = "Der Bericht enthält:",
	["OPEN GITHUB"] = "GITHUB ÖFFNEN",
	["COPY TEXT"] = "TEXT KOPIEREN",
	["All costs"] = "Alle Kosten",
	["Everything the government pays for."] = "Alles, was die Regierung bezahlt.",
	["All income"] = "Alle Einnahmen",
	["Everything the government earns."] = "Alles, was die Regierung verdient.",
	["Rebel recruits"] = "Neue Rebellen",
	["How readily people turn rebel."] = "Wie leicht jemand zum Rebellen wird.",
	["Crime"] = "Kriminalität",
	["How readily people turn to crime."] = "Wie leicht jemand kriminell wird.",
	["Invasion threat"] = "Invasionsgefahr",
	["A superpower on bad terms with you."] = "Eine Supermacht, die schlecht auf Sie zu sprechen ist.",
	["Twice as fast"] = "Doppelt so rasch",
	["Harder with the years"] = "Mit den Jahren",
	["Rises with every year you play."] = "Steigt mit jedem gespielten Jahr.",
	["+2% a year"] = "+2% im Jahr",
	["+5% a year"] = "+5% im Jahr",
	["Slow, then fast"] = "Erst langsam",
	["+10% a year"] = "+10% im Jahr",
	["Harder with income"] = "Mit den Einnahmen",
	["Rises with what you earned last year."] = "Steigt mit den Einnahmen des letzten Jahres.",
	["+4% per $100k"] = "+4% je 100k $",
	["+10% per $100k"] = "+10% je 100k $",
	["+20% per $100k"] = "+20% je 100k $",
	["Harder with treasury"] = "Mit dem Vermögen",
	["Rises with the money you hold."] = "Steigt mit dem Geld in der Staatskasse.",
	["Harder on unrest too"] = "Auch Unruhe",
	["The three above also raise rebel recruits and crime."] = "Die drei darüber erhöhen auch Rebellen und Kriminalität.",
	["People and Politics"] = "Volk und Politik",
	["Visuals"] = "Optik",
	["Time and Weather"] = "Zeit und Wetter",
	["Fixes and Extras"] = "Korrekturen, Mehr",
	["Edicts at once"] = "Erlasse zugleich",
	["How many edicts can be active, not counting one-time edicts."] = "Wie viele Erlasse aktiv sein können, einmalige nicht gezählt.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Grenze erreicht. Heben Sie einen auf oder warten Sie.",
	["Apartments"] = "Wohnblöcke",
	["Homes and public"] = "Alle Gebäude",
	["Repaint"] = "Neu streichen",
	["Search options"] = "Optionen suchen",
	["Nothing matches."] = "Nichts gefunden.",
	["Night darkness"] = "Nachtdunkelheit",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "Wie dunkel die Nächte sind. Je dunkler, desto mehr fallen die Stadtlichter auf.",
	["Dark"] = "Dunkel",
	["Darkest"] = "Am dunkelsten",
	["Light"] = "Leicht",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Ein orangefarbener Name mit (!) kann in Ihrer Sprache Wörter oder Buchstaben abschneiden.",
	["Language"] = "Sprache",
	["For all of the game's texts. Counts from the next start."] = "Für alle Texte des Spiels. Gilt ab dem nächsten Start.",
	["Chinese"] = "Chinesisch",
	["Russian"] = "Russisch",
	["Arabic"] = "Arabisch",
	["Darker"] = "Dunkler",
	["Language and Fonts"] = "Sprache und Schriften",
	["Game bug fixes"] = "Spielfehler behoben",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "Geübte Lkw-Fahrer laden mehr, Kriminalität entsteht dort, wo es unsicher ist, eine Verhaftung trifft die Familie des Verhafteten, und Homosexuelle heiraten nur Homosexuelle.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Ein Polizist wird die Zielperson verhaften. Die Dauer der Haft hängt vom Gefängnis ab. Dies verringert das Ansehen bei der Zielperson und ihrer Familie.",
	["(not installed)"] = "(nicht installiert)",
	["GitHub releases"] = "Downloads auf GitHub",
	["Roads on closed-off land"] = "Straßen auf gesperrtem Land",
	["Build roads across land the map keeps closed."] = "Straßen quer über gesperrtes Land.",
	["Striped apartments"] = "Gestreifte Wohnblöcke",
	["Gives apartment walls their own colors."] = "Gibt den Wänden der Wohnblöcke eigene Farben.",
	["Borderless full screen"] = "Randloser Vollbildmodus",
	["A window with no frame over the whole screen."] = "Ein Fenster ohne Rahmen über den ganzen Schirm.",
	["Large city crash fix"] = "Absturz in großen Städten",
	["Stops a crash in very large cities."] = "Verhindert einen Absturz in sehr großen Städten.",
	["Keep old buildings"] = "Alte Gebäude behalten",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Ein Link im Baumenü führt zurück zu den Gebäuden, die ersetzt wurden.",
	["Show old buildings"] = "Alte Gebäude zeigen",
	["Show new buildings"] = "Neue Gebäude zeigen",
	["My Presets"] = "Meine Vorlagen",
	["Player:"] = "Spieler:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "Jeder Spieler hat eigene Optionen und Voreinstellungen. Sprache und Touchscreen-Modus gelten für alle.",
	["Name for a new preset"] = "Name für eine neue Voreinstellung",
	["SAVE NEW"] = "SPEICHERN",
	["You haven't saved any presets yet."] = "Sie haben noch keine Voreinstellungen gespeichert.",
	["Save over"] = "Überschreiben",
	["Replace this preset with your options as they are now?"] = "Diese Voreinstellung durch Ihre jetzigen Optionen ersetzen?",
	["Delete this preset?"] = "Diese Voreinstellung löschen?",
	["My preset"] = "Meine Voreinstellung",
	["Slightly dark"] = "Leicht dunkel",
	["Light detail"] = "Lichtdetails",
	["Low uses fewer, wider lights and is faster in large cities."] = "Niedrig: weniger, breitere Lichter, schneller in großen Städten.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Braucht die Korrektur am Spielprogramm aus dem Setup. Ohne sie sind nur nahe Gebäude beleuchtet.",
	["Medium low"] = "Mittel-niedrig",
	["CHECK FOR UPDATES"] = "NACH UPDATES SUCHEN",
	["Before the update"] = "Vor dem Update",
	["Remove Twitter and Facebook"] = "Twitter und Facebook entfernen",
	["Their buttons and links in the menus."] = "Ihre Knöpfe und Links in den Menüs.",
	["Same-sex couples"] = "Gleichgeschlechtliche Paare",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "Im Original sind 20 % homosexuell. Heirat erst nach dem Erlass.",
	["Rain intensity"] = "Regenstärke",
	["How many raindrops fall."] = "Wie viele Tropfen fallen.",
	["Raindrops"] = "Regentropfen",
	["How bright the falling drops look."] = "Wie hell die fallenden Tropfen wirken.",
	["Darker drops"] = "Dunklere Tropfen",
	["Brighter drops"] = "Hellere Tropfen",
	["A bit steeper"] = "Etwas steiler",
	["Build roads on land the map keeps closed."] = "Bauen Sie Straßen auf Land, das die Karte sperrt.",
	["Needs Setup's game program fix."] = "Braucht die Korrektur am Spielprogramm aus dem Setup.",
	["Daylight Blacks"] = "Schwarz bei Tag",
	["Deeper shadows by day, with less glare."] = "Tiefere Schatten am Tag und weniger Blendung.",
	["Deeper"] = "Tiefer",
	["Deepest"] = "Am tiefsten",
	["Night Contrast"] = "Kontrast bei Nacht",
	["The difference between light and dark at night."] = "Der Unterschied zwischen Hell und Dunkel in der Nacht.",
}
WORDS["italian"] = {
	["Presets"] = "Preimpostazioni",
	["Building"] = "Costruzione",
	["Economy"] = "Economia",
	["Game Rules"] = "Regole di gioco",
	["Music"] = "Musica",
	["Weather"] = "Meteo",
	["All Options"] = "Tutte le opzioni",
	["Changed"] = "Modificate",
	["Building upkeep"] = "Manutenzione degli edifici",
	["What buildings cost each month."] = "Quanto costano gli edifici ogni mese.",
	["Building cost"] = "Costo degli edifici",
	["What new buildings cost."] = "Quanto costano i nuovi edifici.",
	["Blueprint cost"] = "Costo dei progetti",
	["What blueprints cost."] = "Quanto costano i progetti.",
	["Fastest speed"] = "Velocità massima",
	["Raises the top game speed."] = "Aumenta la velocità massima del gioco.",
	["Default (4x)"] = "Predefinito (4x)",
	["God mode"] = "Modalità Dio",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Niente elezioni, ribelli o colpi di stato. Denaro ogni mese. Niente obiettivi.",
	["Default"] = "Predefinito",
	["On"] = "Attivo",
	["Keep score when cheating"] = "Punteggio anche coi trucchi",
	["Normally, using a cheat drops your mission score to 0."] = "Di norma, usare un trucco azzera il punteggio della missione.",
	["Off"] = "Disattivo",
	["Road slopes"] = "Pendenza delle strade",
	["How steep a road can be."] = "Quanto può essere ripida una strada.",
	["Steeper"] = "Più ripida",
	["Very steep"] = "Molto ripida",
	["No limit"] = "Nessun limite",
	["Where you can build"] = "Dove puoi costruire",
	["Build on closed-off land and steeper ground."] = "Costruisci su terreni vietati e su pendii più ripidi.",
	["More land"] = "Più terreno",
	["Even more"] = "Ancora di più",
	["Almost anywhere"] = "Quasi ovunque",
	["Placing buildings"] = "Posizionare gli edifici",
	["Move buildings in smaller steps."] = "Sposta gli edifici con più precisione.",
	["Smaller steps"] = "Più preciso",
	["Tiny steps"] = "Molto preciso",
	["Police and robbers"] = "Polizia e ladri",
	["What the police do when they catch a robber."] = "Cosa fa la polizia quando prende un ladro.",
	["Arrest"] = "Arresta",
	["Shoot"] = "Spara",
	["Wind turbine power"] = "Potenza delle turbine a vento",
	["How much power each wind turbine makes."] = "Quanta elettricità produce ogni turbina a vento.",
	["Weather and time of day"] = "Meteo e ora del giorno",
	["Pick one, or set your own with the three options below."] = "Scegline uno, o impostalo a modo tuo con le tre opzioni qui sotto.",
	["Morning rain"] = "Pioggia mattutina",
	["Rainy season"] = "Stagione piovosa",
	["Rain all day"] = "Pioggia continua",
	["Rain at night"] = "Pioggia di notte",
	["Sound of rain"] = "Suono di pioggia",
	["Endless morning"] = "Sempre mattina",
	["Endless day"] = "Sempre giorno",
	["Endless sunset"] = "Sempre tramonto",
	["Endless night"] = "Sempre notte",
	["Custom"] = "Personalizzato",
	["Morning"] = "Mattina",
	["Day"] = "Giorno",
	["Cloudy"] = "Nuvoloso",
	["Sunset"] = "Imbrunire",
	["Night"] = "Notte",
	["Rain"] = "Pioggia",
	["Time of day"] = "Ora del giorno",
	["Stops the clock at one time of day."] = "Ferma l'orologio a un'ora del giorno.",
	["Keeps the same weather at every time of day."] = "Mantiene lo stesso tempo a ogni ora.",
	["Clear"] = "Sereno",
	["Light rain"] = "Pioggia leggera",
	["Heavy rain"] = "Pioggia forte",
	["Storm"] = "Temporale",
	["Thunder more often, and it rains through disasters too."] = "Tuoni più frequenti, e piove anche durante i disastri.",
	["No raindrops"] = "Senza gocce",
	["See and hear the rain, or leave some of it out."] = "Vedi e senti la pioggia, o togline una parte.",
	["Has no effect while Time of day is set."] = "Nessun effetto se è impostata un'ora del giorno.",
	["12 AM"] = "0:00",
	["2 AM"] = "2:00",
	["4 AM"] = "4:00",
	["6 AM"] = "6:00",
	["8 AM"] = "8:00",
	["10 AM"] = "10:00",
	["12 PM"] = "12:00",
	["2 PM"] = "14:00",
	["4 PM"] = "16:00",
	["6 PM"] = "18:00",
	["8 PM"] = "20:00",
	["10 PM"] = "22:00",
	["Rain effects"] = "Effetti della pioggia",
	["Sound only"] = "Solo audio",
	["Visuals only"] = "Solo video",
	["Brightness"] = "Luminosità",
	["How bright the island is."] = "Quanto è luminosa l'isola.",
	["Day Contrast"] = "Contrasto di giorno",
	["The difference between light and dark by day."] = "La differenza tra chiaro e scuro di giorno.",
	["Color"] = "Colore",
	["How strong the colors are."] = "Quanto sono intensi i colori.",
	["Black and white"] = "Bianco e nero",
	["Colorful nights"] = "Notti a colori",
	["Nights are less gray but just as dark."] = "Meno grigio di notte. Resta buio come prima.",
	["The glow around bright things."] = "L'alone intorno agli oggetti luminosi.",
	["Low"] = "Basso",
	["Medium"] = "Medio",
	["UI brightness"] = "Luminosità interfaccia",
	["How bright the menus and panels are."] = "Quanto sono luminosi menu e pannelli.",
	["UI contrast"] = "Contrasto interfaccia",
	["Softer or sharper menus and panels."] = "Menu e pannelli più tenui o più netti.",
	["Haze"] = "Foschia",
	["The haze in the distance."] = "La foschia in lontananza.",
	["Zoom out"] = "Zoom indietro",
	["How far out the camera can zoom."] = "Quanto può allontanarsi la telecamera.",
	["Sharpening"] = "Nitidezza",
	["Crisper textures and edges."] = "Texture e contorni più nitidi.",
	["Ambient occlusion"] = "Occlusione ambientale",
	["Soft shading in corners and under ledges."] = "Ombre morbide negli angoli e sotto le sporgenze.",
	["High"] = "Alto",
	["Very high"] = "Molto alto",
	["Camera shake"] = "Vibrazione della telecamera",
	["The camera shakes during earthquakes, eruptions and explosions."] = "La telecamera trema durante terremoti, eruzioni ed esplosioni.",
	["Lightning flashes"] = "Lampi",
	["Dimmer flashes, and fewer of them."] = "Lampi più deboli e meno frequenti.",
	["Soft"] = "Tenue",
	["Gentle glow"] = "Bagliore lieve",
	["Message time"] = "Durata dei messaggi",
	["How long messages stay on screen."] = "Per quanto tempo i messaggi restano sullo schermo.",
	["2x as long"] = "Doppia",
	["3x as long"] = "Tripla",
	["Building style automation"] = "Stile automatico degli edifici",
	["A different style for each new apartment building."] = "Sceglie uno stile diverso per ogni nuovo condominio.",
	["Building color automation"] = "Colori automatici degli edifici",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Dipinge per te gli edifici di colori diversi. Ridipingi cambia colore.",
	["Random"] = "Casuale",
	["Random, no gray"] = "Casuale, no grigio",
	["Pollution"] = "Inquinamento",
	["How much your island pollutes. A change takes a few months to show."] = "Quanto inquina la tua isola. Ci vuole qualche mese per vederlo.",
	["Private cars"] = "Auto private",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "La gente fa a piedi i tragitti brevi e usa di più la metro. Le stazioni costano meno e sono disponibili dall'inizio.",
	["Happiness"] = "Felicità",
	["Makes everyone happier or less happy."] = "Rende tutti più felici o meno felici.",
	["Random disasters"] = "Disastri casuali",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Tempeste, terremoti, incendi, epidemie e recessioni.",
	["Soundtrack"] = "Colonna sonora",
	["Chill skips the two most intense songs."] = "\"Rilassata\" salta i due brani più intensi.",
	["All songs"] = "Tutti i brani",
	["Chill"] = "Rilassata",
	["My music only"] = "Solo i miei brani",
	["Traffic fixes"] = "Correzioni del traffico",
	["Cars keep intersections clear and drive around traffic jams."] = "Le auto lasciano liberi gli incroci ed evitano gli ingorghi.",
	["Roads in more places"] = "Strade in più posti",
	["Chart fixes"] = "Correzioni dei grafici",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Corregge linee e anni nei grafici dell'almanacco e rende i colori più facili da distinguere.",
	["The extra land stays open in this city, because you built on it."] = "Il terreno in più resta disponibile in questa città, perché ci hai costruito sopra.",
	["Your own mix of the options below."] = "La tua combinazione delle opzioni qui sotto.",
	["Low right now, because Detail is set to Max in Options."] = "Ora è su Basso, perché \"Qualità\" è su \"Max\" nelle Opzioni.",
	["The sky slowly brightens and fades. No flashes."] = "Il cielo si schiarisce e si spegne lentamente. Nessun lampo.",
	["No flashes."] = "Nessun lampo.",
	["Bright white flashes, as the game shipped."] = "Lampi bianchi e forti, come nel gioco originale.",
	["Plays only the songs you added."] = "Riproduce solo i brani che hai aggiunto.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Non hai ancora aggiunto brani, quindi continua la musica del gioco. Guarda qui sotto come aggiungerli.",
	["Cozy"] = "Relax",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Una partita rilassata. Niente disastri né problemi di soldi, aria più pulita, case colorate e musica calma. Disattiva gli obiettivi.",
	["Recommended"] = "Consigliato",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Tutte le correzioni, grafica migliore e costruzione più libera. È l'impostazione iniziale.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Tutto come nel gioco originale, bug compresi. Resta solo l'interfaccia più grande.",
	["Free Building"] = "Costruzione libera",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Edifici e progetti sono gratis e vanno quasi ovunque. Non cambia nient'altro.",
	["Easy on the Eyes"] = "Comfort visivo",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "La telecamera non trema, niente lampi, meno foschia, e i messaggi restano più a lungo. Non cambia nient'altro.",
	["Always morning, always raining."] = "Sempre mattina, sempre pioggia.",
	["Always cloudy, always raining."] = "Sempre nuvoloso, sempre pioggia.",
	["Always raining, but the time of day still changes."] = "Sempre pioggia. L'ora del giorno cambia comunque.",
	["Always night, always raining."] = "Sempre notte, sempre pioggia.",
	["The sound of rain, with the normal weather."] = "Il suono della pioggia, con il meteo normale.",
	["Always morning, no rain."] = "Sempre mattina, senza pioggia.",
	["Always daytime, no rain."] = "Sempre giorno, senza pioggia.",
	["Always sunset, no rain."] = "Sempre tramonto, senza pioggia.",
	["Always night, no rain."] = "Sempre notte, senza pioggia.",
	["Mod Options"] = "Opzioni della mod",
	["Undo"] = "Annulla",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Clicca su un brano per ascoltarlo. Vengono riprodotti solo i brani con la spunta. Per aggiungere i tuoi, metti file .ogg o .wav in %APPDATA%\\Tropico 4\\megamod\\Music. Il Setup della mod può aggiungere anche .mp3 e altri file.",
	["You haven't changed anything."] = "Non hai cambiato nulla.",
	["IN USE"] = "IN USO",
	["USE THIS"] = "SCEGLI",
	["Now playing:"] = "In ascolto:",
	["No song is playing at the moment."] = "Nessun brano in riproduzione.",
	["Detailed citizen thoughts"] = "Pensieri più dettagliati",
	["People have more on their minds, based on their own lives."] = "Le persone hanno più pensieri, legati alla propria vita.",
	["More names"] = "Più nomi",
	["Adds Caribbean names for new citizens."] = "Aggiunge nomi caraibici per i nuovi cittadini.",
	["Edict cost"] = "Costo degli editti",
	["What it costs to issue an edict."] = "Quanto costa emanare un editto.",
	["Construction time"] = "Tempo di costruzione",
	["How long new buildings take to build."] = "Quanto ci vuole per costruire un edificio.",
	["Export prices"] = "Prezzi di esportazione",
	["What your exports sell for. Import prices change too."] = "Quanto rendono le esportazioni. Cambiano anche le importazioni.",
	["Foreign aid"] = "Aiuti esteri",
	["The money you get from the US and the USSR each year."] = "Il denaro che ricevi ogni anno da USA e URSS.",
	["Tourist spending"] = "Spese dei turisti",
	["How much money tourists spend."] = "Quanto denaro spendono i turisti.",
	["Immigration"] = "Immigrazione",
	["How many people move to your island."] = "Quante persone si trasferiscono sulla tua isola.",
	["Election support"] = "Sostegno alle elezioni",
	["Makes people more or less likely to vote for you."] = "Rende la gente più o meno propensa a votarti.",
	["Rebel attacks"] = "Attacchi ribelli",
	["How often rebels attack, if you have any."] = "Quanto spesso attaccano i ribelli, se ce ne sono.",
	["Half as often"] = "Metà delle volte",
	["Twice as often"] = "Il doppio",
	["Changes show right away."] = "Le modifiche si vedono subito.",
	["Rotating buildings"] = "Rotazione degli edifici",
	["How far a building turns each time."] = "Di quanto ruota un edificio ogni volta.",
	["Half as far"] = "La metà",
	["5 degrees"] = "5 gradi",
	["Building lights"] = "Illuminazione edifici",
	["Lights up buildings from below at sunset and at night."] = "Illumina gli edifici dal basso al tramonto e di notte.",
	["Building transparency"] = "Trasparenza edifici",
	["How close you can get before a building turns see-through."] = "Quanto ci si può avvicinare prima che un edificio diventi trasparente.",
	["Nearer"] = "Più vicino",
	["Farther"] = "Più lontano",
	["Never"] = "Mai",
	["First Person"] = "Prima persona",
	["Gentler"] = "Più lieve",
	["Attractions only"] = "Solo attrazioni",
	["All buildings"] = "Tutti gli edifici",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Attrazioni, hotel, ristoranti, pub, monumenti e aeroporti.",
	["Light brightness"] = "Luminosità delle luci",
	["How bright the building lights are."] = "Quanto è forte l'illuminazione degli edifici.",
	["Building lights are off right now."] = "L'illuminazione degli edifici è disattivata.",
	["Nights"] = "Notti",
	["How much of each day is night. Goes well with building lights."] = "Quanta parte di ogni giornata è notte. Si abbina bene agli edifici illuminati.",
	["Touchscreen mode"] = "Modalità touchscreen",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Trascina per spostare la mappa, usa i pulsanti grandi e tocca una seconda volta per costruire.",
	["How much people drive."] = "Quanto la gente usa l'auto.",
	["Fewer"] = "Meno",
	["None"] = "Nessuna",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Circolano solo camion, polizia e altri veicoli di lavoro. La gente va a piedi o in metro: costruisci abbastanza stazioni.",
	["Other Mods"] = "Altre mod",
	["Move up"] = "Sposta su",
	["Changes to this list count from the next start of the game."] = "Le modifiche a questo elenco valgono dal prossimo avvio del gioco.",
	["This file has an error and was not read."] = "Questo file contiene un errore e non è stato letto.",
	["Headlights"] = "Fari",
	["Cars light up the road at sunset and at night."] = "Le auto illuminano la strada al tramonto e di notte.",
	["Fonts"] = "Caratteri",
	["Font"] = "Carattere",
	["For all of the game's texts."] = "Per tutti i testi del gioco.",
	["Font Size"] = "Dimensioni testo",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Per gli altri caratteri. I menu sono disegnati per un carattere stretto: lettere più grandi potrebbero non starci.",
	["Fit to menus"] = "Adatte ai menu",
	["Larger"] = "Più grandi",
	["Full size"] = "Dimensioni reali",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Clicca su un carattere per usarlo. Per aggiungere i tuoi, metti file .ttf in %APPDATA%\\Tropico 4\\megamod\\Fonts e riavvia il gioco.",
	["With other fonts some text may not fit."] = "Con altri caratteri alcuni testi potrebbero non starci.",
	["Updates and Reporting Problems"] = "Aggiornamenti e segnalazioni",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Apre GitHub nel browser con una segnalazione da completare. Non viene inviato nulla finché non la invii da lì. Serve un account GitHub gratuito.",
	["The report will include:"] = "La segnalazione conterrà:",
	["OPEN GITHUB"] = "APRI GITHUB",
	["COPY TEXT"] = "COPIA TESTO",
	["All costs"] = "Tutte le spese",
	["Everything the government pays for."] = "Tutto ciò che paga il governo.",
	["All income"] = "Tutte le entrate",
	["Everything the government earns."] = "Tutto ciò che guadagna il governo.",
	["Rebel recruits"] = "Nuovi ribelli",
	["How readily people turn rebel."] = "Con quanta facilità si diventa ribelli.",
	["Crime"] = "Criminalità",
	["How readily people turn to crime."] = "Con quanta facilità si diventa criminali.",
	["Invasion threat"] = "Rischio invasione",
	["A superpower on bad terms with you."] = "Una superpotenza con cui sei in cattivi rapporti.",
	["Twice as fast"] = "Doppia velocità",
	["Harder with the years"] = "Più difficile con gli anni",
	["Rises with every year you play."] = "Cresce a ogni anno di gioco.",
	["+2% a year"] = "+2% all'anno",
	["+5% a year"] = "+5% all'anno",
	["Slow, then fast"] = "Lento, poi rapido",
	["+10% a year"] = "+10% all'anno",
	["Harder with income"] = "Più difficile con le entrate",
	["Rises with what you earned last year."] = "Cresce con le entrate dell'anno scorso.",
	["+4% per $100k"] = "+4% per 100k $",
	["+10% per $100k"] = "+10% per 100k $",
	["+20% per $100k"] = "+20% per 100k $",
	["Harder with treasury"] = "Più difficile col tesoro",
	["Rises with the money you hold."] = "Cresce con il denaro che hai in cassa.",
	["Harder on unrest too"] = "Anche i disordini",
	["The three above also raise rebel recruits and crime."] = "Le tre voci sopra aumentano anche ribelli e criminalità.",
	["People and Politics"] = "Popolo e politica",
	["Visuals"] = "Aspetto",
	["Time and Weather"] = "Ora e meteo",
	["Fixes and Extras"] = "Correzioni ed extra",
	["Edicts at once"] = "Editti insieme",
	["How many edicts can be active, not counting one-time edicts."] = "Quanti editti possono essere attivi, esclusi quelli una tantum.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Limite di editti raggiunto. Annullane uno o aspetta che uno finisca.",
	["Apartments"] = "Appartamenti",
	["Homes and public"] = "Case e pubblici",
	["Repaint"] = "Ridipingi",
	["Search options"] = "Cerca un'opzione",
	["Nothing matches."] = "Nessun risultato.",
	["Night darkness"] = "Buio di notte",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "Quanto sono buie le notti. Con notti più buie le luci della città risaltano di più.",
	["Dark"] = "Buio",
	["Darkest"] = "Massimo",
	["Light"] = "Leggera",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Un nome in arancione, con (!), può tagliare parole o lettere nella tua lingua.",
	["Language"] = "Lingua",
	["For all of the game's texts. Counts from the next start."] = "Per tutti i testi del gioco. Vale dal prossimo avvio.",
	["Chinese"] = "Cinese",
	["Russian"] = "Russo",
	["Arabic"] = "Arabo",
	["Darker"] = "Più buio",
	["Language and Fonts"] = "Lingua e caratteri",
	["Game bug fixes"] = "Correzioni dei bug del gioco",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "I camionisti esperti trasportano di più, il crimine nasce dove manca la sicurezza, un arresto turba la famiglia dell'arrestato e gli omosessuali sposano solo omosessuali.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Un poliziotto arresterà l'obiettivo e lo terrà in carcere. La durata dipende dal carcere. Tale atto ridurrà il rispetto di questa persona e della sua famiglia.",
	["(not installed)"] = "(non installato)",
	["GitHub releases"] = "Versioni su GitHub",
	["Roads on closed-off land"] = "Strade sui terreni chiusi",
	["Build roads across land the map keeps closed."] = "Strade attraverso i terreni chiusi.",
	["Striped apartments"] = "Condomini a strisce",
	["Gives apartment walls their own colors."] = "Dà ai muri dei condomini colori propri.",
	["Borderless full screen"] = "Schermo intero senza bordi",
	["A window with no frame over the whole screen."] = "Una finestra senza cornice a tutto schermo.",
	["Large city crash fix"] = "Crash nelle grandi città",
	["Stops a crash in very large cities."] = "Evita un crash nelle città molto grandi.",
	["Keep old buildings"] = "Mantieni i vecchi edifici",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Aggiunge al menu di costruzione un link agli edifici sostituiti.",
	["Show old buildings"] = "Mostra i vecchi edifici",
	["Show new buildings"] = "Mostra i nuovi edifici",
	["My Presets"] = "I miei preset",
	["Player:"] = "Giocatore:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "Ogni giocatore ha le sue opzioni e preimpostazioni. Lingua e modalità touchscreen valgono per tutti.",
	["Name for a new preset"] = "Nome della nuova preimpostazione",
	["SAVE NEW"] = "SALVA",
	["You haven't saved any presets yet."] = "Non hai ancora salvato preimpostazioni.",
	["Save over"] = "Sovrascrivi",
	["Replace this preset with your options as they are now?"] = "Sostituire questa preimpostazione con le tue opzioni attuali?",
	["Delete this preset?"] = "Eliminare questa preimpostazione?",
	["My preset"] = "La mia preimpostazione",
	["Slightly dark"] = "Un po' buio",
	["Light detail"] = "Dettaglio luci",
	["Low uses fewer, wider lights and is faster in large cities."] = "Basso: meno luci e più ampie, più veloce nelle grandi città.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Richiede la correzione del programma del gioco (Setup). Senza, sono illuminati solo gli edifici vicini.",
	["Medium low"] = "Medio-basso",
	["CHECK FOR UPDATES"] = "CERCA AGGIORNAMENTI",
	["Before the update"] = "Prima dell'aggiornamento",
	["Remove Twitter and Facebook"] = "Rimuovi Twitter e Facebook",
	["Their buttons and links in the menus."] = "I loro pulsanti e collegamenti nei menu.",
	["Same-sex couples"] = "Coppie dello stesso sesso",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "Gioco originale: 20% omosessuali. Si sposano solo dopo l'editto.",
	["Rain intensity"] = "Intensità della pioggia",
	["How many raindrops fall."] = "Quante gocce cadono.",
	["Raindrops"] = "Gocce di pioggia",
	["How bright the falling drops look."] = "Quanto appaiono luminose le gocce che cadono.",
	["Darker drops"] = "Gocce più scure",
	["Brighter drops"] = "Gocce più chiare",
	["A bit steeper"] = "Poco più ripida",
	["Build roads on land the map keeps closed."] = "Costruisci strade anche dove la mappa non lo permette.",
	["Needs Setup's game program fix."] = "Richiede la correzione del programma del gioco (Setup).",
	["Daylight Blacks"] = "Neri di giorno",
	["Deeper shadows by day, with less glare."] = "Ombre più profonde di giorno, con meno bagliore.",
	["Deeper"] = "Più profondi",
	["Deepest"] = "Profondissimi",
	["Night Contrast"] = "Contrasto di notte",
	["The difference between light and dark at night."] = "La differenza tra chiaro e scuro di notte.",
}
WORDS["japanese"] = {
	["Presets"] = "プリセット",
	["Building"] = "建設",
	["Economy"] = "経済",
	["Game Rules"] = "ゲームルール",
	["Music"] = "音楽",
	["Weather"] = "天気",
	["Comfort"] = "快適さ",
	["All Options"] = "すべての設定",
	["Changed"] = "変更した設定",
	["Building upkeep"] = "建物の維持費",
	["What buildings cost each month."] = "建物に毎月かかる費用です。",
	["Building cost"] = "建設費",
	["What new buildings cost."] = "建物を建てるときの費用です。",
	["Blueprint cost"] = "設計図の費用",
	["What blueprints cost."] = "設計図の値段です。",
	["Fastest speed"] = "最高速度",
	["Raises the top game speed."] = "ゲームの最高速度を上げます。",
	["Default (4x)"] = "標準 (4x)",
	["God mode"] = "ゴッドモード",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "選挙、反乱軍、クーデターなし。資金は毎月補充。実績は無効。",
	["Default"] = "標準",
	["On"] = "オン",
	["Keep score when cheating"] = "チートを使ってもスコアを保持",
	["Normally, using a cheat drops your mission score to 0."] = "通常、チートを使うとミッションのスコアが0になります。",
	["Off"] = "オフ",
	["Road slopes"] = "道路の勾配",
	["How steep a road can be."] = "道路の勾配をどこまで急にできるかを決めます。",
	["Steeper"] = "やや急",
	["Very steep"] = "かなり急",
	["No limit"] = "制限なし",
	["Where you can build"] = "建設できる場所",
	["Build on closed-off land and steeper ground."] = "通常は建設できない土地や、より急な斜面にも建設できます。",
	["More land"] = "より広く",
	["Even more"] = "さらに広く",
	["Almost anywhere"] = "ほぼどこでも",
	["Placing buildings"] = "建物の配置",
	["Move buildings in smaller steps."] = "建物をより細かい単位で移動できます。",
	["Smaller steps"] = "細かく",
	["Tiny steps"] = "とても細かく",
	["Police and robbers"] = "警察と強盗",
	["What the police do when they catch a robber."] = "警察が強盗を捕まえたときの対応です。",
	["Arrest"] = "逮捕",
	["Shoot"] = "射殺",
	["Wind turbine power"] = "風力発電の出力",
	["How much power each wind turbine makes."] = "風力発電機1基あたりの発電量です。",
	["Weather and time of day"] = "天気と時間帯",
	["Pick one, or set your own with the three options below."] = "1つ選ぶか、下の3つの設定で自由に決めてください。",
	["Morning rain"] = "朝の雨",
	["Rainy season"] = "雨季",
	["Rain all day"] = "一日中雨",
	["Rain at night"] = "夜の雨",
	["Sound of rain"] = "雨の音",
	["Endless morning"] = "終わらない朝",
	["Endless day"] = "終わらない昼",
	["Endless sunset"] = "終わらない夕暮れ",
	["Endless night"] = "終わらない夜",
	["Custom"] = "カスタム",
	["Morning"] = "朝",
	["Day"] = "昼",
	["Cloudy"] = "くもり",
	["Sunset"] = "夕暮れ",
	["Night"] = "夜",
	["Rain"] = "雨",
	["Time of day"] = "時刻",
	["Stops the clock at one time of day."] = "時刻を固定します。",
	["Keeps the same weather at every time of day."] = "どの時刻でも同じ天気にします。",
	["Clear"] = "晴れ",
	["Light rain"] = "小雨",
	["Heavy rain"] = "大雨",
	["Storm"] = "嵐",
	["Thunder more often, and it rains through disasters too."] = "雷が増え、災害中も雨が降り続きます。",
	["No raindrops"] = "雨粒なし",
	["See and hear the rain, or leave some of it out."] = "雨の映像と音を選びます。一部を消すこともできます。",
	["Has no effect while Time of day is set."] = "時刻を固定している間は効果がありません。",
	["12 AM"] = "0時",
	["2 AM"] = "2時",
	["4 AM"] = "4時",
	["6 AM"] = "6時",
	["8 AM"] = "8時",
	["10 AM"] = "10時",
	["12 PM"] = "12時",
	["2 PM"] = "14時",
	["4 PM"] = "16時",
	["6 PM"] = "18時",
	["8 PM"] = "20時",
	["10 PM"] = "22時",
	["Rain effects"] = "雨の演出",
	["Sound only"] = "音だけ",
	["Visuals only"] = "映像だけ",
	["Brightness"] = "明るさ",
	["How bright the island is."] = "島の明るさです。",
	["Day Contrast"] = "昼のコントラスト",
	["The difference between light and dark by day."] = "昼の明るい所と暗い所の差です。",
	["Color"] = "彩度",
	["How strong the colors are."] = "色の濃さです。",
	["Black and white"] = "白黒",
	["Colorful nights"] = "鮮やかな夜",
	["Nights are less gray but just as dark."] = "夜の灰色っぽさを減らします。暗さはそのままです。",
	["Bloom"] = "ブルーム",
	["The glow around bright things."] = "明るいものの周りに光がにじむ効果です。",
	["Low"] = "低",
	["Medium"] = "中",
	["Max"] = "最大",
	["UI brightness"] = "UIの明るさ",
	["How bright the menus and panels are."] = "メニューやパネルの明るさです。",
	["UI contrast"] = "UIのコントラスト",
	["Softer or sharper menus and panels."] = "メニューやパネルをやわらかく、またはくっきりさせます。",
	["Haze"] = "かすみ",
	["The haze in the distance."] = "遠くの景色のかすみ具合です。",
	["Zoom out"] = "ズームアウト",
	["How far out the camera can zoom."] = "カメラをどこまで引けるかを決めます。",
	["Sharpening"] = "シャープネス",
	["Crisper textures and edges."] = "テクスチャと輪郭をくっきりさせます。",
	["Ambient occlusion"] = "アンビエントオクルージョン",
	["Soft shading in corners and under ledges."] = "隅やひさしの下に柔らかい影がつきます。",
	["High"] = "高",
	["Very high"] = "非常に高い",
	["Camera shake"] = "カメラの揺れ",
	["The camera shakes during earthquakes, eruptions and explosions."] = "地震、噴火、爆発でカメラが揺れます。",
	["Lightning flashes"] = "稲光",
	["Dimmer flashes, and fewer of them."] = "稲光を弱く、少なくします。",
	["Soft"] = "控えめ",
	["Gentle glow"] = "ほのかな光",
	["Message time"] = "メッセージの表示時間",
	["How long messages stay on screen."] = "メッセージが画面に残る時間です。",
	["2x as long"] = "2倍の長さ",
	["3x as long"] = "3倍の長さ",
	["Building style automation"] = "建物の外観の自動化",
	["A different style for each new apartment building."] = "新しい集合住宅ごとに違う外観を選びます。",
	["Building color automation"] = "建物の色の自動化",
	["Paints buildings in different colors for you. Repaint picks another color."] = "建物を自動でいろいろな色に塗ります。塗り替えで別の色になります。",
	["Random"] = "ランダム",
	["Random, no gray"] = "灰色なし",
	["Pollution"] = "汚染",
	["How much your island pollutes. A change takes a few months to show."] = "島が出す汚染の量です。効果が出るまで数か月かかります。",
	["Private cars"] = "自家用車",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "市民は近場なら歩き、地下鉄をよく使うようになります。地下鉄駅は安くなり、最初から建てられます。",
	["Happiness"] = "幸福度",
	["Makes everyone happier or less happy."] = "市民全員の幸福度が上下します。",
	["Random disasters"] = "ランダムな災害",
	["Storms, earthquakes, fires, epidemics and recessions."] = "嵐、地震、火災、疫病、不況です。",
	["Soundtrack"] = "サウンドトラック",
	["Chill skips the two most intense songs."] = "「ゆったり」は特に激しい2曲を飛ばします。",
	["All songs"] = "すべての曲",
	["Chill"] = "ゆったり",
	["My music only"] = "自分の音楽だけ",
	["Traffic fixes"] = "交通の修正",
	["Cars keep intersections clear and drive around traffic jams."] = "車が交差点をふさがず、渋滞を避けて走ります。",
	["Roads in more places"] = "道路を敷ける場所を増やす",
	["Chart fixes"] = "グラフの修正",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "年鑑のグラフの線と年を直し、色を見分けやすくします。",
	["The extra land stays open in this city, because you built on it."] = "広げた土地に建物を建てたため、この都市ではその土地を引き続き使えます。",
	["Your own mix of the options below."] = "下の設定を自由に組み合わせたものです。",
	["Low right now, because Detail is set to Max in Options."] = "オプションの品質が最大なので、今は「低」です。",
	["The sky slowly brightens and fades. No flashes."] = "空がゆっくり明るくなり、また暗くなります。稲光は出ません。",
	["No flashes."] = "稲光は出ません。",
	["Bright white flashes, as the game shipped."] = "元のゲームと同じ、明るく白い稲光です。",
	["Plays only the songs you added."] = "追加した曲だけを流します。",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "まだ曲が追加されていないので、ゲームの曲が流れます。追加方法は下をご覧ください。",
	["Cozy"] = "のんびり",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "のんびり遊ぶ設定です。災害もお金の心配もなく、空気はきれいで家はカラフル、音楽は穏やか。実績は無効です。",
	["Recommended"] = "推奨",
	["All the fixes, better graphics and freer building. This is what you start with."] = "すべての修正、より良いグラフィック、より自由な建設。最初はこの設定です。",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "バグも含めて、すべて元のゲームのままです。大きくしたUIだけが残ります。",
	["Free Building"] = "自由に建設",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "建物と設計図が無料になり、ほぼどこにでも建てられます。ほかは変わりません。",
	["Easy on the Eyes"] = "目にやさしい",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "カメラの揺れと稲光をなくし、かすみを減らし、メッセージを長く表示します。ほかは変わりません。",
	["Always morning, always raining."] = "いつも朝で、いつも雨です。",
	["Always cloudy, always raining."] = "いつもくもりで、いつも雨です。",
	["Always raining, but the time of day still changes."] = "いつも雨です。時間帯は変わります。",
	["Always night, always raining."] = "いつも夜で、いつも雨です。",
	["The sound of rain, with the normal weather."] = "天気はいつもどおりで、雨の音がします。",
	["Always morning, no rain."] = "いつも朝で、雨は降りません。",
	["Always daytime, no rain."] = "いつも昼で、雨は降りません。",
	["Always sunset, no rain."] = "いつも夕暮れで、雨は降りません。",
	["Always night, no rain."] = "いつも夜で、雨は降りません。",
	["Mod Options"] = "MOD設定",
	["Undo"] = "元に戻す",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "曲をクリックすると再生します。チェックした曲だけが流れます。自分の曲を追加するには、.oggか.wavのファイルを %APPDATA%\\Tropico 4\\megamod\\Music に入れてください。MODのSetupなら.mp3などのファイルも追加できます。",
	["You haven't changed anything."] = "何も変更していません。",
	["IN USE"] = "使用中",
	["USE THIS"] = "使う",
	["Now playing:"] = "再生中:",
	["No song is playing at the moment."] = "今は曲が流れていません。",
	["Detailed citizen thoughts"] = "市民の考えを詳しく",
	["People have more on their minds, based on their own lives."] = "市民が自分の暮らしに合わせて、いろいろなことを考えるようになります。",
	["More names"] = "名前を増やす",
	["Adds Caribbean names for new citizens."] = "新しい市民の名前に、カリブ海地域の名前を加えます。",
	["Edict cost"] = "布告の費用",
	["What it costs to issue an edict."] = "布告を発令するときの費用です。",
	["Construction time"] = "建設時間",
	["How long new buildings take to build."] = "建物の建設にかかる時間です。",
	["Export prices"] = "輸出価格",
	["What your exports sell for. Import prices change too."] = "輸出品の売値です。輸入価格も変わります。",
	["Foreign aid"] = "外国からの援助",
	["The money you get from the US and the USSR each year."] = "アメリカとソ連から毎年もらえる資金です。",
	["Tourist spending"] = "観光客の支出",
	["How much money tourists spend."] = "観光客が使うお金の量です。",
	["Immigration"] = "移民",
	["How many people move to your island."] = "島に移り住む人の数です。",
	["Election support"] = "選挙の支持率",
	["Makes people more or less likely to vote for you."] = "選挙で票を得やすくしたり、得にくくしたりします。",
	["Rebel attacks"] = "反乱軍の攻撃",
	["How often rebels attack, if you have any."] = "反乱軍がいるときの攻撃の頻度です。",
	["Half as often"] = "半分",
	["Twice as often"] = "2倍",
	["Changes show right away."] = "変更はすぐに反映されます。",
	["Rotating buildings"] = "建物の回転",
	["How far a building turns each time."] = "1回で建物が回転する角度です。",
	["Half as far"] = "半分",
	["5 degrees"] = "5度",
	["Building lights"] = "建物のライトアップ",
	["Lights up buildings from below at sunset and at night."] = "夕方と夜に、建物を下から照らします。",
	["Building transparency"] = "建物の透過",
	["How close you can get before a building turns see-through."] = "どこまで近づくと建物が透けるかを決めます。",
	["Nearer"] = "近め",
	["Farther"] = "遠め",
	["Never"] = "透過しない",
	["First Person"] = "一人称視点",
	["Gentler"] = "弱め",
	["Attractions only"] = "観光スポットのみ",
	["All buildings"] = "すべての建物",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "観光スポット、ホテル、レストラン、パブ、ランドマーク、空港です。",
	["Light brightness"] = "ライトの明るさ",
	["How bright the building lights are."] = "建物のライトアップの明るさです。",
	["Building lights are off right now."] = "建物のライトアップは現在オフです。",
	["Nights"] = "夜の長さ",
	["How much of each day is night. Goes well with building lights."] = "一日のうち夜が占める割合です。建物のライトアップと相性が良い設定です。",
	["Touchscreen mode"] = "タッチスクリーンモード",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "ドラッグでマップを移動します。ボタンは大きくなり、建設はもう一度タップすると確定します。",
	["How much people drive."] = "市民が車を使う頻度です。",
	["Fewer"] = "少なめ",
	["None"] = "なし",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "走る車はトラックやパトカーなどの業務用だけです。市民は徒歩か地下鉄で移動するので、駅をたくさん建てましょう。",
	["Other Mods"] = "その他のMOD",
	["Move up"] = "上へ",
	["Changes to this list count from the next start of the game."] = "このリストの変更は次回ゲームを起動したときに反映されます。",
	["This file has an error and was not read."] = "このファイルにはエラーがあり、読み込まれませんでした。",
	["Headlights"] = "ヘッドライト",
	["Cars light up the road at sunset and at night."] = "夕方と夜に、車が道路を照らします。",
	["Fonts"] = "フォント",
	["Font"] = "フォント",
	["For all of the game's texts."] = "ゲーム内のすべての文字に使います。",
	["Font Size"] = "文字サイズ",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "ほかのフォント用。メニューは幅の狭いフォントに合わせてあるため、大きい文字は収まらないことがあります。",
	["Fit to menus"] = "メニューに合わせる",
	["Larger"] = "大きめ",
	["Full size"] = "原寸",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "フォントをクリックすると切り替わります。自分のフォントを追加するには、.ttfファイルを %APPDATA%\\Tropico 4\\megamod\\Fonts に入れて、ゲームを再起動してください。",
	["With other fonts some text may not fit."] = "ほかのフォントでは文字が収まらないことがあります。",
	["Updates and Reporting Problems"] = "更新と問題の報告",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "ブラウザーでGitHubを開き、報告の下書きを表示します。そこで送信するまで何も送られません。GitHubの無料アカウントが必要です。",
	["The report will include:"] = "報告に含まれる内容:",
	["OPEN GITHUB"] = "GITHUBを開く",
	["COPY TEXT"] = "コピー",
	["All costs"] = "すべての支出",
	["Everything the government pays for."] = "政府が支払うすべての費用です。",
	["All income"] = "すべての収入",
	["Everything the government earns."] = "政府が得るすべての収入です。",
	["Rebel recruits"] = "反乱軍の増加",
	["How readily people turn rebel."] = "国民の反乱軍へのなりやすさです。",
	["Crime"] = "犯罪",
	["How readily people turn to crime."] = "国民の犯罪への走りやすさです。",
	["Invasion threat"] = "侵攻の脅威",
	["A superpower on bad terms with you."] = "関係の悪い超大国です。",
	["Twice as fast"] = "2倍の速さ",
	["Harder with the years"] = "年数で上昇",
	["Rises with every year you play."] = "プレイする年ごとに厳しくなります。",
	["+2% a year"] = "年+2%",
	["+5% a year"] = "年+5%",
	["Slow, then fast"] = "後から急上昇",
	["+10% a year"] = "年+10%",
	["Harder with income"] = "収入で上昇",
	["Rises with what you earned last year."] = "昨年の収入が多いほど厳しくなります。",
	["+4% per $100k"] = "$10万毎+4%",
	["+10% per $100k"] = "$10万毎+10%",
	["+20% per $100k"] = "$10万毎+20%",
	["Harder with treasury"] = "国庫で上昇",
	["Rises with the money you hold."] = "所持金が多いほど厳しくなります。",
	["Harder on unrest too"] = "治安にも適用",
	["The three above also raise rebel recruits and crime."] = "上の3つの設定は、反乱軍の増加と犯罪も引き上げます。",
	["People and Politics"] = "国民と政治",
	["Visuals"] = "見た目",
	["Time and Weather"] = "時刻と天気",
	["Fixes and Extras"] = "修正と追加",
	["Edicts at once"] = "同時に出せる布告",
	["How many edicts can be active, not counting one-time edicts."] = "同時に有効にできる布告の数です。一度きりの布告は含みません。",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "布告の上限です。取り消すか、期限切れを待ってください。",
	["Apartments"] = "アパート",
	["Homes and public"] = "住宅と公共施設",
	["Repaint"] = "塗り替え",
	["Search options"] = "設定を検索",
	["Nothing matches."] = "該当する項目はありません。",
	["Night darkness"] = "夜の暗さ",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "夜の暗さを選びます。夜が暗いほど、街の明かりが目立ちます。",
	["Dark"] = "暗い",
	["Darkest"] = "一番暗い",
	["Light"] = "弱い",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "オレンジ色で (!) の付いたフォントは、お使いの言語で単語や文字が欠けることがあります。",
	["Language"] = "言語 (Language)",
	["For all of the game's texts. Counts from the next start."] = "ゲームのすべての文章に使います。次の起動から反映されます。",
	["Chinese"] = "中国語",
	["Russian"] = "ロシア語",
	["Arabic"] = "アラビア語",
	["Darker"] = "もっと暗い",
	["Language and Fonts"] = "言語とフォント",
	["Game bug fixes"] = "ゲームの不具合修正",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "熟練したトラック運転手はより多く運び、犯罪は治安の悪い所で生まれ、逮捕されると逮捕された人の家族が心を痛め、同性愛者は同性愛者とだけ結婚します。",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "警察官が対象を逮捕して拘留します。拘留の期間は刑務所によって異なります。対象とその家族の敬意が下がります。",
	["(not installed)"] = "（未導入）",
	["GitHub releases"] = "GitHubの配布ページ",
	["Roads on closed-off land"] = "立入禁止の土地の道路",
	["Build roads across land the map keeps closed."] = "マップが閉ざした土地を通る道路。",
	["Striped apartments"] = "しま模様のアパート",
	["Gives apartment walls their own colors."] = "アパートの壁に色を付けます。",
	["Borderless full screen"] = "ボーダーレス全画面",
	["A window with no frame over the whole screen."] = "画面全体を覆う枠なしウィンドウ。",
	["Large city crash fix"] = "大都市のクラッシュ修正",
	["Stops a crash in very large cities."] = "非常に大きな都市でのクラッシュを防ぎます。",
	["Keep old buildings"] = "旧式の建物を残す",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "建設メニューに、新しい建物に置き換わった建物へ戻るリンクを追加します。",
	["Show old buildings"] = "旧式の建物を表示",
	["Show new buildings"] = "新しい建物を表示",
	["My Presets"] = "マイプリセット",
	["Player:"] = "プレイヤー：",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "オプションとプリセットはプレイヤーごとに保存されます。言語とタッチスクリーンモードは全員共通です。",
	["Name for a new preset"] = "新しいプリセットの名前",
	["SAVE NEW"] = "新規保存",
	["You haven't saved any presets yet."] = "保存したプリセットはまだありません。",
	["Save over"] = "上書き",
	["Replace this preset with your options as they are now?"] = "このプリセットを今の設定で上書きしますか？",
	["Delete this preset?"] = "このプリセットを削除しますか？",
	["My preset"] = "マイプリセット",
	["Slightly dark"] = "少し暗い",
	["Light detail"] = "ライトの細かさ",
	["Low uses fewer, wider lights and is faster in large cities."] = "「低」はライトを減らして広げます。大きな都市で速くなります。",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Setupの「ゲームプログラムの修正」が必要です。ない場合は近くの建物しか照らされません。",
	["Medium low"] = "やや低い",
	["CHECK FOR UPDATES"] = "更新を確認",
	["Before the update"] = "更新の前",
	["Remove Twitter and Facebook"] = "TwitterとFacebookを削除",
	["Their buttons and links in the menus."] = "メニュー内のそれらのボタンとリンク。",
	["Same-sex couples"] = "同性カップル",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "元のゲームでは20%が同性愛者です。結婚には同性婚の布告が必要です。",
	["Rain intensity"] = "雨の強さ",
	["How many raindrops fall."] = "降る雨粒の数です。",
	["Raindrops"] = "雨粒",
	["How bright the falling drops look."] = "降る雨粒の明るさです。",
	["Darker drops"] = "暗めの雨粒",
	["Brighter drops"] = "明るい雨粒",
	["A bit steeper"] = "少し急",
	["Build roads on land the map keeps closed."] = "通常は建設できない土地にも道路を敷けます。",
	["Needs Setup's game program fix."] = "Setupの「ゲームプログラムの修正」が必要です。",
	["Daylight Blacks"] = "昼の黒の深さ",
	["Deeper shadows by day, with less glare."] = "昼の影が濃くなり、まぶしさが抑えられます。",
	["Deeper"] = "深い",
	["Deepest"] = "最も深い",
	["Night Contrast"] = "夜のコントラスト",
	["The difference between light and dark at night."] = "夜の明るい所と暗い所の差です。",
}
WORDS["koreana"] = {
	["Presets"] = "프리셋",
	["Building"] = "건설",
	["Economy"] = "경제",
	["Game Rules"] = "게임 규칙",
	["Music"] = "음악",
	["Weather"] = "날씨",
	["Comfort"] = "편의",
	["All Options"] = "모든 옵션",
	["Changed"] = "변경됨",
	["Building upkeep"] = "건물 유지비",
	["What buildings cost each month."] = "건물에 매달 드는 비용입니다.",
	["Building cost"] = "건설 비용",
	["What new buildings cost."] = "새 건물을 짓는 비용입니다.",
	["Blueprint cost"] = "설계도 비용",
	["What blueprints cost."] = "설계도 가격입니다.",
	["Fastest speed"] = "최고 속도",
	["Raises the top game speed."] = "게임의 최고 속도를 높입니다.",
	["Default (4x)"] = "기본 (4x)",
	["God mode"] = "God Mode",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "선거, 반역자, 쿠데타 없음. 매달 돈이 채워짐. 도전과제 불가.",
	["Default"] = "기본",
	["On"] = "켜기",
	["Keep score when cheating"] = "치트를 써도 점수 유지",
	["Normally, using a cheat drops your mission score to 0."] = "원래는 치트를 쓰면 임무 점수가 0이 됩니다.",
	["Off"] = "끄기",
	["Road slopes"] = "도로 경사",
	["How steep a road can be."] = "도로를 얼마나 가파르게 놓을 수 있는지 정합니다.",
	["Steeper"] = "더 가파르게",
	["Very steep"] = "매우 가파르게",
	["No limit"] = "제한 없음",
	["Where you can build"] = "건설 가능 지역",
	["Build on closed-off land and steeper ground."] = "건설할 수 없던 땅과 더 가파른 땅에도 지을 수 있습니다.",
	["More land"] = "더 넓게",
	["Even more"] = "훨씬 넓게",
	["Almost anywhere"] = "거의 어디나",
	["Placing buildings"] = "건물 배치",
	["Move buildings in smaller steps."] = "건물을 더 세밀하게 옮깁니다.",
	["Smaller steps"] = "세밀하게",
	["Tiny steps"] = "아주 세밀하게",
	["Police and robbers"] = "경찰과 강도",
	["What the police do when they catch a robber."] = "경찰이 강도를 잡으면 어떻게 할지 정합니다.",
	["Arrest"] = "체포",
	["Shoot"] = "사살",
	["Wind turbine power"] = "풍력 발전기 출력",
	["How much power each wind turbine makes."] = "풍력 발전기 한 대가 만드는 전력입니다.",
	["Weather and time of day"] = "날씨와 시간대",
	["Pick one, or set your own with the three options below."] = "하나를 고르거나, 아래 세 옵션으로 직접 정하세요.",
	["Morning rain"] = "아침 비",
	["Rainy season"] = "우기",
	["Rain all day"] = "하루 종일 비",
	["Rain at night"] = "밤비",
	["Sound of rain"] = "빗소리",
	["Endless morning"] = "끝없는 아침",
	["Endless day"] = "끝없는 낮",
	["Endless sunset"] = "끝없는 노을",
	["Endless night"] = "끝없는 밤",
	["Custom"] = "사용자 설정",
	["Morning"] = "아침",
	["Day"] = "낮",
	["Cloudy"] = "흐림",
	["Sunset"] = "저녁",
	["Night"] = "밤",
	["Rain"] = "비",
	["Time of day"] = "시간대",
	["Stops the clock at one time of day."] = "하루 중 한 시각에 시간을 고정합니다.",
	["Keeps the same weather at every time of day."] = "어느 시간대든 같은 날씨를 유지합니다.",
	["Clear"] = "맑음",
	["Light rain"] = "가랑비",
	["Heavy rain"] = "폭우",
	["Storm"] = "폭풍우",
	["Thunder more often, and it rains through disasters too."] = "천둥이 더 잦고 재난 중에도 비가 계속됩니다.",
	["No raindrops"] = "빗방울 없음",
	["See and hear the rain, or leave some of it out."] = "비를 보고 듣거나 일부를 끌 수 있습니다.",
	["Has no effect while Time of day is set."] = "시간대가 고정되어 있으면 효과가 없습니다.",
	["12 AM"] = "0시",
	["2 AM"] = "2시",
	["4 AM"] = "4시",
	["6 AM"] = "6시",
	["8 AM"] = "8시",
	["10 AM"] = "10시",
	["12 PM"] = "12시",
	["2 PM"] = "14시",
	["4 PM"] = "16시",
	["6 PM"] = "18시",
	["8 PM"] = "20시",
	["10 PM"] = "22시",
	["Rain effects"] = "비 효과",
	["Sound only"] = "소리만",
	["Visuals only"] = "화면만",
	["Brightness"] = "밝기",
	["How bright the island is."] = "섬의 밝기입니다.",
	["Day Contrast"] = "낮 대비",
	["The difference between light and dark by day."] = "낮의 밝은 곳과 어두운 곳의 차이입니다.",
	["Color"] = "채도",
	["How strong the colors are."] = "색의 진하기입니다.",
	["Black and white"] = "흑백",
	["Colorful nights"] = "다채로운 밤",
	["Nights are less gray but just as dark."] = "밤의 색이 더 살아납니다. 어두운 정도는 그대로입니다.",
	["Bloom"] = "블룸",
	["The glow around bright things."] = "밝은 것 주위의 빛 번짐입니다.",
	["Low"] = "낮음",
	["Medium"] = "중간",
	["Max"] = "최대",
	["UI brightness"] = "UI 밝기",
	["How bright the menus and panels are."] = "메뉴와 패널의 밝기입니다.",
	["UI contrast"] = "UI 대비",
	["Softer or sharper menus and panels."] = "메뉴와 패널을 더 부드럽게 또는 더 또렷하게 합니다.",
	["Haze"] = "안개",
	["The haze in the distance."] = "멀리 보이는 뿌연 안개입니다.",
	["Zoom out"] = "줌 아웃",
	["How far out the camera can zoom."] = "카메라가 얼마나 멀어질 수 있는지 정합니다.",
	["Sharpening"] = "선명도",
	["Crisper textures and edges."] = "텍스쳐와 윤곽을 더 선명하게 합니다.",
	["Ambient occlusion"] = "주변광 차폐",
	["Soft shading in corners and under ledges."] = "구석과 처마 밑에 부드러운 그늘이 집니다.",
	["High"] = "높음",
	["Very high"] = "매우 높음",
	["Camera shake"] = "카메라 흔들림",
	["The camera shakes during earthquakes, eruptions and explosions."] = "지진, 화산 분화, 폭발 때 카메라가 흔들립니다.",
	["Lightning flashes"] = "번개",
	["Dimmer flashes, and fewer of them."] = "번개가 더 약하고 드물게 칩니다.",
	["Soft"] = "부드럽게",
	["Gentle glow"] = "은은한 빛",
	["Message time"] = "메시지 표시 시간",
	["How long messages stay on screen."] = "메시지가 화면에 남아 있는 시간입니다.",
	["2x as long"] = "2배 길게",
	["3x as long"] = "3배 길게",
	["Building style automation"] = "건물 양식 자동 설정",
	["A different style for each new apartment building."] = "새 공동 주택마다 다른 양식을 골라 줍니다.",
	["Building color automation"] = "건물 색상 자동 설정",
	["Paints buildings in different colors for you. Repaint picks another color."] = "건물을 여러 색으로 알아서 칠합니다. 다시 칠하면 색이 바뀝니다.",
	["Random"] = "무작위",
	["Random, no gray"] = "회색 빼고 무작위",
	["Pollution"] = "공해",
	["How much your island pollutes. A change takes a few months to show."] = "섬에서 나오는 공해의 양입니다. 효과는 몇 달 뒤에 나타납니다.",
	["Private cars"] = "자가용",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "가까운 곳은 걸어가고 지하철을 더 많이 탑니다. 지하철역이 더 싸고 처음부터 지을 수 있습니다.",
	["Happiness"] = "행복지수",
	["Makes everyone happier or less happy."] = "모두의 행복지수가 오르거나 내립니다.",
	["Random disasters"] = "무작위 재해",
	["Storms, earthquakes, fires, epidemics and recessions."] = "폭풍, 지진, 화재, 전염병, 경제 위기가 일어납니다.",
	["Soundtrack"] = "배경 음악",
	["Chill skips the two most intense songs."] = "\"차분하게\"는 가장 격렬한 두 곡을 빼고 재생합니다.",
	["All songs"] = "모든 곡",
	["Chill"] = "차분하게",
	["My music only"] = "내 음악만",
	["Traffic fixes"] = "교통 개선",
	["Cars keep intersections clear and drive around traffic jams."] = "자동차가 교차로를 비워 두고, 막힌 길은 돌아서 갑니다.",
	["Roads in more places"] = "도로 건설 범위 확대",
	["Chart fixes"] = "그래프 개선",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "연감 그래프의 선과 연도를 바로잡고, 색을 구별하기 쉽게 합니다.",
	["The extra land stays open in this city, because you built on it."] = "추가된 땅에 이미 건물을 지었기 때문에, 이 도시에서는 그 땅이 계속 열려 있습니다.",
	["Your own mix of the options below."] = "아래 옵션을 직접 조합한 설정입니다.",
	["Low right now, because Detail is set to Max in Options."] = "설정의 \"세부 묘사\"가 \"최대\"라서 지금은 \"낮음\"입니다.",
	["The sky slowly brightens and fades. No flashes."] = "하늘이 천천히 밝아졌다가 어두워집니다. 번쩍임이 없습니다.",
	["No flashes."] = "번쩍임이 없습니다.",
	["Bright white flashes, as the game shipped."] = "원래 게임처럼 환하게 번쩍입니다.",
	["Plays only the songs you added."] = "직접 추가한 곡만 재생합니다.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "아직 추가한 곡이 없어서 게임 음악이 계속 나옵니다. 추가하는 방법은 아래에 있습니다.",
	["Cozy"] = "느긋하게",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "느긋한 게임입니다. 재해와 돈 걱정이 없고, 공기가 더 맑고, 집은 다채롭고, 음악은 차분합니다. 도전과제를 달성할 수 없습니다.",
	["Recommended"] = "권장",
	["All the fixes, better graphics and freer building. This is what you start with."] = "모든 수정, 더 나은 그래픽, 더 자유로운 건설. 처음에는 이 설정입니다.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "버그까지 모두 원래 게임 그대로입니다. 커진 인터페이스만 남습니다.",
	["Free Building"] = "자유 건설",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "건물과 설계도가 무료이고 거의 어디에나 지을 수 있습니다. 다른 것은 바뀌지 않습니다.",
	["Easy on the Eyes"] = "눈이 편하게",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "카메라 흔들림과 번개가 없고, 안개가 줄고, 메시지가 더 오래 남습니다. 다른 것은 바뀌지 않습니다.",
	["Always morning, always raining."] = "항상 아침이고 항상 비가 옵니다.",
	["Always cloudy, always raining."] = "항상 흐리고 항상 비가 옵니다.",
	["Always raining, but the time of day still changes."] = "항상 비가 옵니다. 시간대는 계속 변합니다.",
	["Always night, always raining."] = "항상 밤이고 항상 비가 옵니다.",
	["The sound of rain, with the normal weather."] = "날씨는 평소와 같고 빗소리만 들립니다.",
	["Always morning, no rain."] = "항상 아침이고 비가 오지 않습니다.",
	["Always daytime, no rain."] = "항상 낮이고 비가 오지 않습니다.",
	["Always sunset, no rain."] = "항상 노을이 지고 비가 오지 않습니다.",
	["Always night, no rain."] = "항상 밤이고 비가 오지 않습니다.",
	["Mod Options"] = "모드 옵션",
	["Undo"] = "되돌리기",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "곡을 클릭하면 재생됩니다. 체크한 곡만 나옵니다. 내 음악을 추가하려면 .ogg 또는 .wav 파일을 %APPDATA%\\Tropico 4\\megamod\\Music 폴더에 넣으세요. 모드의 설치 프로그램으로 .mp3 등 다른 파일도 추가할 수 있습니다.",
	["You haven't changed anything."] = "변경한 옵션이 없습니다.",
	["IN USE"] = "사용 중",
	["USE THIS"] = "사용하기",
	["Now playing:"] = "재생 중:",
	["No song is playing at the moment."] = "지금은 재생 중인 곡이 없습니다.",
	["Detailed citizen thoughts"] = "더 자세한 시민의 생각",
	["People have more on their minds, based on their own lives."] = "시민들이 자신의 삶에 따라 더 다양한 생각을 합니다.",
	["More names"] = "더 많은 이름",
	["Adds Caribbean names for new citizens."] = "새 시민의 이름에 카리브해 이름을 추가합니다.",
	["Edict cost"] = "칙령 비용",
	["What it costs to issue an edict."] = "칙령을 내리는 비용입니다.",
	["Construction time"] = "건설 시간",
	["How long new buildings take to build."] = "새 건물을 짓는 데 걸리는 시간입니다.",
	["Export prices"] = "수출 가격",
	["What your exports sell for. Import prices change too."] = "수출품의 판매 가격입니다. 수입 가격도 함께 바뀝니다.",
	["Foreign aid"] = "대외 원조",
	["The money you get from the US and the USSR each year."] = "미국과 소련에서 매년 받는 돈입니다.",
	["Tourist spending"] = "관광객 지출액",
	["How much money tourists spend."] = "관광객이 쓰는 돈입니다.",
	["Immigration"] = "이민",
	["How many people move to your island."] = "섬으로 이주해 오는 사람의 수입니다.",
	["Election support"] = "선거 지지",
	["Makes people more or less likely to vote for you."] = "사람들이 당신에게 투표할 가능성이 달라집니다.",
	["Rebel attacks"] = "반란군의 습격",
	["How often rebels attack, if you have any."] = "반란군이 있을 때 습격하는 횟수입니다.",
	["Half as often"] = "절반",
	["Twice as often"] = "2배",
	["Changes show right away."] = "변경 사항이 바로 보입니다.",
	["Rotating buildings"] = "건물 회전",
	["How far a building turns each time."] = "건물이 한 번에 회전하는 각도입니다.",
	["Half as far"] = "절반",
	["5 degrees"] = "5도",
	["Building lights"] = "건물 조명",
	["Lights up buildings from below at sunset and at night."] = "해 질 녘과 밤에 건물을 아래에서 비춥니다.",
	["Building transparency"] = "건물 투명화",
	["How close you can get before a building turns see-through."] = "얼마나 가까이 가면 건물이 투명해지는지 정합니다.",
	["Nearer"] = "더 가까이",
	["Farther"] = "더 멀리",
	["Never"] = "안 함",
	["First Person"] = "1인칭 시점",
	["Gentler"] = "약하게",
	["Attractions only"] = "관광 명소만",
	["All buildings"] = "모든 건물",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "관광 명소, 호텔, 레스토랑, 술집, 랜드마크, 공항입니다.",
	["Light brightness"] = "조명 밝기",
	["How bright the building lights are."] = "건물 조명의 밝기입니다.",
	["Building lights are off right now."] = "지금은 건물 조명이 꺼져 있습니다.",
	["Nights"] = "밤의 길이",
	["How much of each day is night. Goes well with building lights."] = "하루 중 밤이 차지하는 비율입니다. 건물 조명과 잘 어울립니다.",
	["Touchscreen mode"] = "터치스크린 모드",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "드래그해서 지도를 움직이고, 큰 버튼을 쓰고, 한 번 더 탭해서 건설합니다.",
	["How much people drive."] = "시민이 차를 타는 정도입니다.",
	["Fewer"] = "적게",
	["None"] = "없음",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "트럭, 경찰차 등 업무용 차량만 다닙니다. 시민은 걷거나 지하철을 타므로 역을 충분히 지으세요.",
	["Other Mods"] = "다른 모드",
	["Move up"] = "위로",
	["Changes to this list count from the next start of the game."] = "이 목록의 변경 사항은 다음에 게임을 시작할 때 적용됩니다.",
	["This file has an error and was not read."] = "이 파일에 오류가 있어 불러오지 못했습니다.",
	["Headlights"] = "전조등",
	["Cars light up the road at sunset and at night."] = "해 질 녘과 밤에 자동차가 도로를 비춥니다.",
	["Fonts"] = "글꼴",
	["Font"] = "글꼴",
	["For all of the game's texts."] = "게임의 모든 글자에 적용됩니다.",
	["Font Size"] = "글자 크기",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "다른 글꼴용입니다. 메뉴가 좁은 글꼴에 맞춰져 있어 큰 글자는 잘릴 수 있습니다.",
	["Fit to menus"] = "메뉴에 맞춤",
	["Larger"] = "크게",
	["Full size"] = "원래 크기",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "글꼴을 클릭하면 적용됩니다. 내 글꼴을 추가하려면 .ttf 파일을 %APPDATA%\\Tropico 4\\megamod\\Fonts 폴더에 넣고 게임을 다시 시작하세요.",
	["With other fonts some text may not fit."] = "다른 글꼴에서는 일부 글자가 잘릴 수 있습니다.",
	["Updates and Reporting Problems"] = "업데이트 및 문제 신고",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "브라우저에서 GitHub를 열고 작성할 신고서를 준비합니다. 그곳에서 제출하기 전에는 아무것도 전송되지 않습니다. 무료 GitHub 계정이 필요합니다.",
	["The report will include:"] = "신고서에 포함되는 내용:",
	["OPEN GITHUB"] = "GITHUB 열기",
	["COPY TEXT"] = "텍스트 복사",
	["All costs"] = "모든 비용",
	["Everything the government pays for."] = "정부가 지출하는 모든 비용입니다.",
	["All income"] = "모든 수입",
	["Everything the government earns."] = "정부가 벌어들이는 모든 수입입니다.",
	["Rebel recruits"] = "반군 가담",
	["How readily people turn rebel."] = "국민이 반군이 되는 정도입니다.",
	["Crime"] = "범죄",
	["How readily people turn to crime."] = "국민이 범죄자가 되는 정도입니다.",
	["Invasion threat"] = "침공 위협",
	["A superpower on bad terms with you."] = "사이가 나쁜 초강대국입니다.",
	["Twice as fast"] = "2배 빠르게",
	["Harder with the years"] = "해가 갈수록 어렵게",
	["Rises with every year you play."] = "플레이하는 해마다 올라갑니다.",
	["+2% a year"] = "매년 +2%",
	["+5% a year"] = "매년 +5%",
	["Slow, then fast"] = "나중에 급상승",
	["+10% a year"] = "매년 +10%",
	["Harder with income"] = "수입이 많을수록 어렵게",
	["Rises with what you earned last year."] = "작년 수입이 많을수록 올라갑니다.",
	["+4% per $100k"] = "$10만당 +4%",
	["+10% per $100k"] = "$10만당 +10%",
	["+20% per $100k"] = "$10만당 +20%",
	["Harder with treasury"] = "국고가 많을수록 어렵게",
	["Rises with the money you hold."] = "가진 돈이 많을수록 올라갑니다.",
	["Harder on unrest too"] = "치안에도 적용",
	["The three above also raise rebel recruits and crime."] = "위의 세 설정이 반군 가담과 범죄도 늘립니다.",
	["People and Politics"] = "국민과 정치",
	["Visuals"] = "영상",
	["Time and Weather"] = "시간과 날씨",
	["Fixes and Extras"] = "수정 및 추가",
	["Edicts at once"] = "동시 칙령 수",
	["How many edicts can be active, not counting one-time edicts."] = "활성화할 수 있는 칙령 수입니다. 일회성 칙령은 제외됩니다.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "칙령 한도에 도달했습니다. 하나를 해제하거나 끝날 때까지 기다리세요.",
	["Apartments"] = "아파트",
	["Homes and public"] = "주택과 공공건물",
	["Repaint"] = "다시 칠하기",
	["Search options"] = "옵션 검색",
	["Nothing matches."] = "일치하는 항목이 없습니다.",
	["Night darkness"] = "밤의 어두운 정도",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "밤이 얼마나 어두운지 정합니다. 밤이 어두울수록 도시의 불빛이 돋보입니다.",
	["Dark"] = "어둡게",
	["Darkest"] = "가장 어둡게",
	["Light"] = "옅게",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "주황색 이름에 (!) 표시가 있는 글꼴은 사용 중인 언어에서 단어나 글자가 잘릴 수 있습니다.",
	["Language"] = "언어 (Language)",
	["For all of the game's texts. Counts from the next start."] = "게임의 모든 글에 적용됩니다. 다음 실행부터 반영됩니다.",
	["Chinese"] = "중국어",
	["Russian"] = "러시아어",
	["Arabic"] = "아랍어",
	["Darker"] = "더 어둡게",
	["Language and Fonts"] = "언어 및 글꼴",
	["Game bug fixes"] = "게임 오류 수정",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "숙련된 운송직원은 더 많이 나르고, 범죄는 안전하지 않은 곳에서 생기며, 체포는 체포된 사람의 가족을 속상하게 하고, 동성애자는 동성애자하고만 결혼합니다.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "경찰관이 대상을 체포해 구금합니다. 구금 기간은 감옥에 따라 다릅니다. 대상과 그 가족의 존경심이 감소합니다.",
	["(not installed)"] = "(설치 안 됨)",
	["GitHub releases"] = "GitHub 배포 페이지",
	["Roads on closed-off land"] = "막힌 땅의 도로",
	["Build roads across land the map keeps closed."] = "지도가 막아 둔 땅에 도로를 놓습니다.",
	["Striped apartments"] = "줄무늬 아파트",
	["Gives apartment walls their own colors."] = "아파트 벽에 저마다의 색을 입힙니다.",
	["Borderless full screen"] = "테두리 없는 전체 화면",
	["A window with no frame over the whole screen."] = "화면 전체를 덮는 테두리 없는 창입니다.",
	["Large city crash fix"] = "대도시 튕김 수정",
	["Stops a crash in very large cities."] = "아주 큰 도시에서 튕기는 것을 막습니다.",
	["Keep old buildings"] = "이전 건물 유지",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "새 건물로 바뀐 이전 건물을 볼 수 있는 링크를 건설 메뉴에 추가합니다.",
	["Show old buildings"] = "이전 건물 보기",
	["Show new buildings"] = "새 건물 보기",
	["My Presets"] = "내 프리셋",
	["Player:"] = "플레이어:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "옵션과 프리셋은 플레이어마다 따로 저장됩니다. 언어와 터치스크린 모드는 모두 같이 씁니다.",
	["Name for a new preset"] = "새 프리셋 이름",
	["SAVE NEW"] = "새로 저장",
	["You haven't saved any presets yet."] = "아직 저장한 프리셋이 없습니다.",
	["Save over"] = "덮어쓰기",
	["Replace this preset with your options as they are now?"] = "이 프리셋을 지금 옵션으로 바꿀까요?",
	["Delete this preset?"] = "이 프리셋을 삭제할까요?",
	["My preset"] = "내 프리셋",
	["Slightly dark"] = "약간 어둡게",
	["Light detail"] = "조명 품질",
	["Low uses fewer, wider lights and is faster in large cities."] = "낮음은 더 적고 넓은 조명을 써서 큰 도시에서 더 빠릅니다.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "설치 프로그램의 게임 프로그램 수정이 필요합니다. 없으면 가까운 건물만 조명이 켜집니다.",
	["Medium low"] = "중간 낮음",
	["CHECK FOR UPDATES"] = "업데이트 확인",
	["Before the update"] = "업데이트 전",
	["Remove Twitter and Facebook"] = "Twitter와 Facebook 제거",
	["Their buttons and links in the menus."] = "메뉴에 있는 해당 버튼과 링크.",
	["Same-sex couples"] = "동성 커플",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "원래 게임은 20%가 동성애자입니다. 동성 결혼 칙령 후에 결혼합니다.",
	["Rain intensity"] = "비의 세기",
	["How many raindrops fall."] = "내리는 빗방울의 수입니다.",
	["Raindrops"] = "빗방울",
	["How bright the falling drops look."] = "내리는 빗방울의 밝기입니다.",
	["Darker drops"] = "어두운 빗방울",
	["Brighter drops"] = "더 밝은 빗방울",
	["A bit steeper"] = "조금 더 가파르게",
	["Build roads on land the map keeps closed."] = "지도에서 막아 둔 땅에도 도로를 놓을 수 있습니다.",
	["Needs Setup's game program fix."] = "설치 프로그램의 게임 프로그램 수정이 필요합니다.",
	["Daylight Blacks"] = "낮의 검은색",
	["Deeper shadows by day, with less glare."] = "낮 그림자가 더 짙어지고 눈부심이 줄어듭니다.",
	["Deeper"] = "짙게",
	["Deepest"] = "가장 짙게",
	["Night Contrast"] = "밤 대비",
	["The difference between light and dark at night."] = "밤의 밝은 곳과 어두운 곳의 차이입니다.",
}
WORDS["polish"] = {
	["Presets"] = "Gotowe ustawienia",
	["Building"] = "Budowanie",
	["Economy"] = "Gospodarka",
	["Game Rules"] = "Zasady gry",
	["Music"] = "Muzyka",
	["Weather"] = "Pogoda",
	["Comfort"] = "Wygoda",
	["All Options"] = "Wszystkie opcje",
	["Changed"] = "Zmienione",
	["Building upkeep"] = "Koszt utrzymania budynków",
	["What buildings cost each month."] = "Ile budynki kosztują co miesiąc.",
	["Building cost"] = "Koszt budowy",
	["What new buildings cost."] = "Ile kosztują nowe budynki.",
	["Blueprint cost"] = "Koszt planów",
	["What blueprints cost."] = "Ile kosztują plany.",
	["Fastest speed"] = "Najwyższa prędkość",
	["Raises the top game speed."] = "Zwiększa najwyższą prędkość gry.",
	["Default (4x)"] = "Domyślnie (4x)",
	["God mode"] = "Tryb Boga",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Bez wyborów, buntowników i zamachów. Co miesiąc pieniądze. Bez osiągnięć.",
	["Default"] = "Domyślnie",
	["On"] = "Wł.",
	["Keep score when cheating"] = "Zachowaj wynik mimo cheatów",
	["Normally, using a cheat drops your mission score to 0."] = "Zwykle użycie cheatu obniża wynik misji do 0.",
	["Off"] = "Wył.",
	["Road slopes"] = "Nachylenie dróg",
	["How steep a road can be."] = "Jak stroma może być droga.",
	["Steeper"] = "Bardziej strome",
	["Very steep"] = "Bardzo strome",
	["No limit"] = "Bez ograniczeń",
	["Where you can build"] = "Gdzie można budować",
	["Build on closed-off land and steeper ground."] = "Buduj na zamkniętym terenie i na bardziej stromym gruncie.",
	["More land"] = "Więcej terenu",
	["Even more"] = "Jeszcze więcej",
	["Almost anywhere"] = "Prawie wszędzie",
	["Placing buildings"] = "Ustawianie budynków",
	["Move buildings in smaller steps."] = "Przesuwaj budynki z większą dokładnością.",
	["Smaller steps"] = "Dokładniej",
	["Tiny steps"] = "Bardzo dokładnie",
	["Police and robbers"] = "Policja i złodzieje",
	["What the police do when they catch a robber."] = "Co robi policja, gdy złapie złodzieja.",
	["Arrest"] = "Aresztuj",
	["Shoot"] = "Strzelaj",
	["Wind turbine power"] = "Moc elektrowni wiatrowych",
	["How much power each wind turbine makes."] = "Ile prądu daje każda elektrownia wiatrowa.",
	["Weather and time of day"] = "Pogoda i pora dnia",
	["Pick one, or set your own with the three options below."] = "Wybierz gotowy zestaw albo ustaw własny trzema opcjami poniżej.",
	["Morning rain"] = "Poranny deszcz",
	["Rainy season"] = "Pora deszczowa",
	["Rain all day"] = "Deszcz cały dzień",
	["Rain at night"] = "Deszcz nocą",
	["Sound of rain"] = "Odgłos deszczu",
	["Endless morning"] = "Wieczny poranek",
	["Endless day"] = "Wieczny dzień",
	["Endless sunset"] = "Wieczny zachód",
	["Endless night"] = "Wieczna noc",
	["Custom"] = "Własne",
	["Morning"] = "Poranek",
	["Day"] = "Dzień",
	["Cloudy"] = "Pochmurno",
	["Sunset"] = "Zachód słońca",
	["Night"] = "Noc",
	["Rain"] = "Deszcz",
	["Time of day"] = "Pora dnia",
	["Stops the clock at one time of day."] = "Zatrzymuje zegar o wybranej porze dnia.",
	["Keeps the same weather at every time of day."] = "Pogoda jest taka sama o każdej porze dnia.",
	["Clear"] = "Bezchmurnie",
	["Light rain"] = "Lekki deszcz",
	["Heavy rain"] = "Ulewa",
	["Storm"] = "Burza",
	["Thunder more often, and it rains through disasters too."] = "Częstsze grzmoty, a deszcz pada także podczas katastrof.",
	["No raindrops"] = "Bez kropel",
	["See and hear the rain, or leave some of it out."] = "Deszcz widać i słychać; część można wyłączyć.",
	["Has no effect while Time of day is set."] = "Nie działa, gdy ustawiono porę dnia.",
	["12 AM"] = "0:00",
	["2 AM"] = "2:00",
	["4 AM"] = "4:00",
	["6 AM"] = "6:00",
	["8 AM"] = "8:00",
	["10 AM"] = "10:00",
	["12 PM"] = "12:00",
	["2 PM"] = "14:00",
	["4 PM"] = "16:00",
	["6 PM"] = "18:00",
	["8 PM"] = "20:00",
	["10 PM"] = "22:00",
	["Rain effects"] = "Efekty deszczu",
	["Sound only"] = "Tylko dźwięk",
	["Visuals only"] = "Tylko obraz",
	["Brightness"] = "Jasność",
	["How bright the island is."] = "Jak jasna jest wyspa.",
	["Day Contrast"] = "Kontrast w dzień",
	["The difference between light and dark by day."] = "Różnica między jasnym a ciemnym w dzień.",
	["Color"] = "Nasycenie",
	["How strong the colors are."] = "Jak mocne są kolory.",
	["Black and white"] = "Czarno-białe",
	["Colorful nights"] = "Kolorowe noce",
	["Nights are less gray but just as dark."] = "Mniej szarości w nocy. Jest tak samo ciemno.",
	["The glow around bright things."] = "Poświata wokół jasnych obiektów.",
	["Low"] = "Niskie",
	["Medium"] = "Średnie",
	["UI brightness"] = "Jasność interfejsu",
	["How bright the menus and panels are."] = "Jak jasne są menu i panele.",
	["UI contrast"] = "Kontrast interfejsu",
	["Softer or sharper menus and panels."] = "Łagodniejsze lub wyraźniejsze menu i panele.",
	["Haze"] = "Zamglenie",
	["The haze in the distance."] = "Mgiełka w oddali.",
	["Zoom out"] = "Oddalenie kamery",
	["How far out the camera can zoom."] = "Jak daleko można oddalić kamerę.",
	["Sharpening"] = "Wyostrzanie",
	["Crisper textures and edges."] = "Ostrzejsze tekstury i krawędzie.",
	["Ambient occlusion"] = "Okluzja otoczenia",
	["Soft shading in corners and under ledges."] = "Miękkie cienie w kątach i pod gzymsami.",
	["High"] = "Wysokie",
	["Very high"] = "Bardzo wysokie",
	["Camera shake"] = "Drgania kamery",
	["The camera shakes during earthquakes, eruptions and explosions."] = "Kamera drży podczas trzęsień ziemi, erupcji i eksplozji.",
	["Lightning flashes"] = "Błyskawice",
	["Dimmer flashes, and fewer of them."] = "Słabsze i rzadsze błyski.",
	["Soft"] = "Łagodne",
	["Gentle glow"] = "Lekka poświata",
	["Message time"] = "Czas komunikatów",
	["How long messages stay on screen."] = "Jak długo komunikaty pozostają na ekranie.",
	["2x as long"] = "2x dłużej",
	["3x as long"] = "3x dłużej",
	["Building style automation"] = "Automatyczny styl budynków",
	["A different style for each new apartment building."] = "Wybiera inny styl dla każdego nowego budynku mieszkalnego.",
	["Building color automation"] = "Automatyczne kolory budynków",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Sam maluje budynki na różne kolory. \"Przemaluj\" wybiera inny kolor.",
	["Random"] = "Losowo",
	["Random, no gray"] = "Losowo bez szarych",
	["Pollution"] = "Zanieczyszczenie",
	["How much your island pollutes. A change takes a few months to show."] = "Jak bardzo wyspa jest zanieczyszczana. Efekt widać po kilku miesiącach.",
	["Private cars"] = "Prywatne auta",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "Ludzie na krótkich trasach chodzą pieszo i częściej jeżdżą metrem. Stacje są tańsze i dostępne od początku.",
	["Happiness"] = "Zadowolenie",
	["Makes everyone happier or less happy."] = "Wszyscy są bardziej albo mniej zadowoleni.",
	["Random disasters"] = "Losowe katastrofy",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Huragany, trzęsienia ziemi, pożary, epidemie i recesje.",
	["Soundtrack"] = "Ścieżka dźwiękowa",
	["Chill skips the two most intense songs."] = "\"Spokojna\" pomija dwa najbardziej żywiołowe utwory.",
	["All songs"] = "Wszystkie utwory",
	["Chill"] = "Spokojna",
	["My music only"] = "Tylko moja muzyka",
	["Traffic fixes"] = "Poprawki ruchu",
	["Cars keep intersections clear and drive around traffic jams."] = "Auta nie blokują skrzyżowań i omijają korki.",
	["Roads in more places"] = "Drogi w nowych miejscach",
	["Chart fixes"] = "Poprawki wykresów",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Poprawia linie i lata na wykresach w almanachu, a kolory łatwiej odróżnić.",
	["The extra land stays open in this city, because you built on it."] = "Dodatkowy teren pozostaje otwarty w tym mieście, bo coś na nim stoi.",
	["Your own mix of the options below."] = "Twoje własne ustawienie opcji poniżej.",
	["Low right now, because Detail is set to Max in Options."] = "Teraz niskie, bo \"Ogólna jakość\" w Opcjach to \"Max\".",
	["The sky slowly brightens and fades. No flashes."] = "Niebo powoli jaśnieje i gaśnie. Bez błysków.",
	["No flashes."] = "Bez błysków.",
	["Bright white flashes, as the game shipped."] = "Jasne, białe błyski, jak w oryginalnej grze.",
	["Plays only the songs you added."] = "Gra tylko utwory, które dodasz.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Nie dodano jeszcze żadnych utworów, więc nadal gra muzyka z gry. Poniżej opisano, jak je dodać.",
	["Cozy"] = "Przytulnie",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Spokojna gra. Bez katastrof i kłopotów z pieniędzmi, czystsze powietrze, kolorowe domy i łagodna muzyka. Wyłącza osiągnięcia.",
	["Recommended"] = "Zalecane",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Wszystkie poprawki, lepsza grafika i swobodniejsze budowanie. Od tego się zaczyna.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Wszystko jak w oryginalnej grze, razem z błędami. Zostaje tylko większy interfejs.",
	["Free Building"] = "Swobodne budowanie",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Budynki i plany są darmowe i można je stawiać prawie wszędzie. Nic więcej się nie zmienia.",
	["Easy on the Eyes"] = "Przyjazne dla oczu",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "Bez drgań kamery i błyskawic, mniej mgły, a komunikaty widać dłużej. Nic więcej się nie zmienia.",
	["Always morning, always raining."] = "Zawsze poranek, zawsze deszcz.",
	["Always cloudy, always raining."] = "Zawsze pochmurno, zawsze deszcz.",
	["Always raining, but the time of day still changes."] = "Zawsze deszcz. Pora dnia nadal się zmienia.",
	["Always night, always raining."] = "Zawsze noc, zawsze deszcz.",
	["The sound of rain, with the normal weather."] = "Odgłos deszczu przy zwykłej pogodzie.",
	["Always morning, no rain."] = "Zawsze poranek, bez deszczu.",
	["Always daytime, no rain."] = "Zawsze dzień, bez deszczu.",
	["Always sunset, no rain."] = "Zawsze zachód słońca, bez deszczu.",
	["Always night, no rain."] = "Zawsze noc, bez deszczu.",
	["Mod Options"] = "Opcje moda",
	["Undo"] = "Cofnij",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Kliknij utwór, aby go odtworzyć. Grane są tylko zaznaczone utwory. Aby dodać własne, umieść pliki .ogg lub .wav w %APPDATA%\\Tropico 4\\megamod\\Music. Instalator moda (Setup) może też dodać pliki .mp3 i inne.",
	["You haven't changed anything."] = "Nic nie zmieniono.",
	["IN USE"] = "W UŻYCIU",
	["USE THIS"] = "UŻYJ",
	["Now playing:"] = "Teraz gra:",
	["No song is playing at the moment."] = "W tej chwili nic nie gra.",
	["Detailed citizen thoughts"] = "Szczegółowe myśli obywateli",
	["People have more on their minds, based on their own lives."] = "Obywatele mają więcej myśli związanych z ich własnym życiem.",
	["More names"] = "Więcej imion",
	["Adds Caribbean names for new citizens."] = "Dodaje karaibskie imiona i nazwiska dla nowych obywateli.",
	["Edict cost"] = "Koszt dekretów",
	["What it costs to issue an edict."] = "Ile kosztuje wydanie dekretu.",
	["Construction time"] = "Czas budowy",
	["How long new buildings take to build."] = "Jak długo trwa budowa nowych budynków.",
	["Export prices"] = "Ceny eksportowe",
	["What your exports sell for. Import prices change too."] = "Ile zarabiasz na eksporcie. Ceny importu też się zmieniają.",
	["Foreign aid"] = "Pomoc zagraniczna",
	["The money you get from the US and the USSR each year."] = "Pieniądze, które co roku dostajesz od USA i ZSRR.",
	["Tourist spending"] = "Wydatki turystów",
	["How much money tourists spend."] = "Ile pieniędzy wydają turyści.",
	["Immigration"] = "Imigracja",
	["How many people move to your island."] = "Ile osób przeprowadza się na twoją wyspę.",
	["Election support"] = "Poparcie w wyborach",
	["Makes people more or less likely to vote for you."] = "Ludzie chętniej albo mniej chętnie na ciebie głosują.",
	["Rebel attacks"] = "Ataki buntowników",
	["How often rebels attack, if you have any."] = "Jak często atakują buntownicy, jeśli jacyś są.",
	["Half as often"] = "2x rzadziej",
	["Twice as often"] = "2x częściej",
	["Changes show right away."] = "Zmiany widać od razu.",
	["Rotating buildings"] = "Obracanie budynków",
	["How far a building turns each time."] = "O ile budynek obraca się za każdym razem.",
	["Half as far"] = "O połowę mniej",
	["5 degrees"] = "5 stopni",
	["Building lights"] = "Oświetlenie budynków",
	["Lights up buildings from below at sunset and at night."] = "Podświetla budynki od dołu o zachodzie słońca i w nocy.",
	["Building transparency"] = "Przezroczystość budynków",
	["How close you can get before a building turns see-through."] = "Jak blisko można podejść, zanim budynek stanie się przezroczysty.",
	["Nearer"] = "Bliżej",
	["Farther"] = "Dalej",
	["Never"] = "Nigdy",
	["First Person"] = "Widok z pierwszej osoby",
	["Gentler"] = "Łagodniej",
	["Attractions only"] = "Tylko atrakcje",
	["All buildings"] = "Wszystkie budynki",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Atrakcje, hotele, restauracje, puby, zabytki i lotniska.",
	["Light brightness"] = "Jasność świateł",
	["How bright the building lights are."] = "Jak jasne jest oświetlenie budynków.",
	["Building lights are off right now."] = "Oświetlenie budynków jest teraz wyłączone.",
	["Nights"] = "Noce",
	["How much of each day is night. Goes well with building lights."] = "Jaka część każdej doby to noc. Dobrze pasuje do oświetlenia budynków.",
	["Touchscreen mode"] = "Tryb dotykowy",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Przeciągnij, aby przesunąć mapę, używaj dużych przycisków i dotknij drugi raz, aby budować.",
	["How much people drive."] = "Jak często ludzie jeżdżą autem.",
	["Fewer"] = "Mniej",
	["None"] = "Brak",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Jeżdżą tylko ciężarówki, policja i inne pojazdy służbowe. Ludzie chodzą pieszo lub jeżdżą metrem, więc zbuduj dość stacji.",
	["Other Mods"] = "Inne mody",
	["Move up"] = "W górę",
	["Changes to this list count from the next start of the game."] = "Zmiany na tej liście działają od następnego uruchomienia gry.",
	["This file has an error and was not read."] = "Ten plik zawiera błąd i nie został wczytany.",
	["Headlights"] = "Reflektory",
	["Cars light up the road at sunset and at night."] = "Samochody oświetlają drogę o zachodzie słońca i w nocy.",
	["Fonts"] = "Czcionki",
	["Font"] = "Czcionka",
	["For all of the game's texts."] = "Dla wszystkich tekstów w grze.",
	["Font Size"] = "Rozmiar czcionki",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Dla innych czcionek. Menu zaprojektowano dla wąskiej czcionki, więc większe litery mogą się nie zmieścić.",
	["Fit to menus"] = "Dopasowany",
	["Larger"] = "Większy",
	["Full size"] = "Pełny rozmiar",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Kliknij czcionkę, aby jej użyć. Aby dodać własne, umieść pliki .ttf w %APPDATA%\\Tropico 4\\megamod\\Fonts i uruchom grę ponownie.",
	["With other fonts some text may not fit."] = "Z innymi czcionkami część tekstu może się nie zmieścić.",
	["Updates and Reporting Problems"] = "Aktualizacje i zgłaszanie problemów",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Otwiera GitHub w przeglądarce ze zgłoszeniem do uzupełnienia. Nic nie zostanie wysłane, dopóki go tam nie zatwierdzisz. Potrzebne jest darmowe konto GitHub.",
	["The report will include:"] = "Zgłoszenie będzie zawierać:",
	["OPEN GITHUB"] = "OTWÓRZ GITHUB",
	["COPY TEXT"] = "KOPIUJ TEKST",
	["All costs"] = "Wszystkie koszty",
	["Everything the government pays for."] = "Wszystko, za co płaci rząd.",
	["All income"] = "Wszystkie dochody",
	["Everything the government earns."] = "Wszystko, co zarabia rząd.",
	["Rebel recruits"] = "Nowi buntownicy",
	["How readily people turn rebel."] = "Jak łatwo ludzie zostają buntownikami.",
	["Crime"] = "Przestępczość",
	["How readily people turn to crime."] = "Jak łatwo ludzie zostają przestępcami.",
	["Invasion threat"] = "Groźba inwazji",
	["A superpower on bad terms with you."] = "Mocarstwo, z którym masz złe stosunki.",
	["Twice as fast"] = "2x szybciej",
	["Harder with the years"] = "Z upływem lat",
	["Rises with every year you play."] = "Rośnie z każdym rozegranym rokiem.",
	["+2% a year"] = "+2% rocznie",
	["+5% a year"] = "+5% rocznie",
	["Slow, then fast"] = "Najpierw wolno",
	["+10% a year"] = "+10% rocznie",
	["Harder with income"] = "Z dochodami",
	["Rises with what you earned last year."] = "Rośnie wraz z dochodem z zeszłego roku.",
	["+4% per $100k"] = "+4% na 100k $",
	["+10% per $100k"] = "+10% na 100k $",
	["+20% per $100k"] = "+20% na 100k $",
	["Harder with treasury"] = "Ze skarbcem",
	["Rises with the money you hold."] = "Rośnie wraz z pieniędzmi w skarbcu.",
	["Harder on unrest too"] = "Także niepokoje",
	["The three above also raise rebel recruits and crime."] = "Trzy powyższe zwiększają też liczbę buntowników i przestępców.",
	["People and Politics"] = "Ludzie i polityka",
	["Visuals"] = "Wygląd",
	["Time and Weather"] = "Czas i pogoda",
	["Fixes and Extras"] = "Poprawki i dodatki",
	["Edicts at once"] = "Dekrety naraz",
	["How many edicts can be active, not counting one-time edicts."] = "Ile dekretów może być aktywnych, nie licząc jednorazowych.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Osiągnięto limit dekretów. Wyłącz któryś lub zaczekaj.",
	["Apartments"] = "Mieszkania",
	["Homes and public"] = "Domy i publiczne",
	["Repaint"] = "Przemaluj",
	["Search options"] = "Szukaj opcji",
	["Nothing matches."] = "Nic nie pasuje.",
	["Night darkness"] = "Ciemność nocy",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "Jak ciemne są noce. Im ciemniejsze, tym lepiej widać światła miasta.",
	["Dark"] = "Ciemne",
	["Darkest"] = "Najciemniejsze",
	["Light"] = "Lekka",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Nazwa w kolorze pomarańczowym z (!) oznacza, że w twoim języku słowa lub litery mogą być obcięte.",
	["Language"] = "Język",
	["For all of the game's texts. Counts from the next start."] = "Dla wszystkich tekstów w grze. Działa od następnego uruchomienia.",
	["Chinese"] = "Chiński",
	["Russian"] = "Rosyjski",
	["Arabic"] = "Arabski",
	["Darker"] = "Ciemniejsze",
	["Language and Fonts"] = "Język i czcionki",
	["Game bug fixes"] = "Poprawki błędów gry",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "Wprawni kierowcy ciężarówek przewożą więcej, przestępczość rodzi się tam, gdzie jest niebezpiecznie, aresztowanie martwi rodzinę aresztowanego, a geje i lesbijki biorą ślub tylko między sobą.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Policjant aresztuje i przetrzyma wybraną osobę. Jak długo, zależy od więzienia. Obniży to szacunek u celu i jego rodziny.",
	["(not installed)"] = "(nie zainstalowano)",
	["GitHub releases"] = "Wydania na GitHubie",
	["Roads on closed-off land"] = "Drogi na zamkniętym terenie",
	["Build roads across land the map keeps closed."] = "Drogi przez tereny zamknięte na mapie.",
	["Striped apartments"] = "Bloki w pasy",
	["Gives apartment walls their own colors."] = "Nadaje ścianom bloków własne kolory.",
	["Borderless full screen"] = "Pełny ekran bez ramki",
	["A window with no frame over the whole screen."] = "Okno bez ramki na cały ekran.",
	["Large city crash fix"] = "Awaria w dużych miastach",
	["Stops a crash in very large cities."] = "Zapobiega awarii w bardzo dużych miastach.",
	["Keep old buildings"] = "Zachowaj stare budynki",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Dodaje w menu budowy link do budynków zastąpionych przez nowe.",
	["Show old buildings"] = "Pokaż stare budynki",
	["Show new buildings"] = "Pokaż nowe budynki",
	["My Presets"] = "Moje zestawy",
	["Player:"] = "Gracz:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "Każdy gracz ma własne opcje i zestawy ustawień. Język i tryb dotykowy są wspólne dla wszystkich.",
	["Name for a new preset"] = "Nazwa nowego zestawu",
	["SAVE NEW"] = "ZAPISZ",
	["You haven't saved any presets yet."] = "Nie masz jeszcze zapisanych zestawów.",
	["Save over"] = "Nadpisz",
	["Replace this preset with your options as they are now?"] = "Zastąpić ten zestaw bieżącymi opcjami?",
	["Delete this preset?"] = "Usunąć ten zestaw?",
	["My preset"] = "Mój zestaw",
	["Slightly dark"] = "Lekko ciemne",
	["Light detail"] = "Szczegóły świateł",
	["Low uses fewer, wider lights and is faster in large cities."] = "Niskie: mniej świateł o szerszym zasięgu, szybciej w dużych miastach.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Wymaga poprawki programu gry z instalatora (Setup). Bez niej oświetlone są tylko pobliskie budynki.",
	["Medium low"] = "Średnio niskie",
	["CHECK FOR UPDATES"] = "SPRAWDŹ AKTUALIZACJE",
	["Before the update"] = "Przed aktualizacją",
	["Remove Twitter and Facebook"] = "Usuń Twittera i Facebooka",
	["Their buttons and links in the menus."] = "Ich przyciski i odnośniki w menu.",
	["Same-sex couples"] = "Pary jednopłciowe",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "W oryginale 20% to geje i lesbijki. Ślub dopiero po dekrecie.",
	["Rain intensity"] = "Natężenie deszczu",
	["How many raindrops fall."] = "Ile kropel spada.",
	["Raindrops"] = "Krople deszczu",
	["How bright the falling drops look."] = "Jak jasne są spadające krople.",
	["Darker drops"] = "Ciemniejsze krople",
	["Brighter drops"] = "Jaśniejsze krople",
	["A bit steeper"] = "Nieco bardziej strome",
	["Build roads on land the map keeps closed."] = "Buduj drogi na terenie zamkniętym przez mapę.",
	["Needs Setup's game program fix."] = "Wymaga poprawki programu gry z instalatora (Setup).",
	["Daylight Blacks"] = "Czerń w dzień",
	["Deeper shadows by day, with less glare."] = "Głębsze cienie w dzień i mniej blasku.",
	["Deeper"] = "Głębsza",
	["Deepest"] = "Najgłębsza",
	["Night Contrast"] = "Kontrast w nocy",
	["The difference between light and dark at night."] = "Różnica między jasnym a ciemnym w nocy.",
}
WORDS["russian"] = {
	["Presets"] = "Предустановки",
	["Building"] = "Строительство",
	["Economy"] = "Экономика",
	["Game Rules"] = "Правила игры",
	["Music"] = "Музыка",
	["Weather"] = "Погода",
	["Comfort"] = "Комфорт",
	["All Options"] = "Все настройки",
	["Changed"] = "Изменённые",
	["Building upkeep"] = "Содержание зданий",
	["What buildings cost each month."] = "Ежемесячные расходы на здания.",
	["Building cost"] = "Стоимость зданий",
	["What new buildings cost."] = "Сколько стоят новые здания.",
	["Blueprint cost"] = "Стоимость чертежей",
	["What blueprints cost."] = "Сколько стоят чертежи.",
	["Fastest speed"] = "Макс. скорость",
	["Raises the top game speed."] = "Повышает максимальную скорость игры.",
	["Default (4x)"] = "Обычная (4x)",
	["God mode"] = "Режим бога",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Без выборов и мятежей. Деньги каждый месяц. Без достижений.",
	["Default"] = "По умолчанию",
	["On"] = "Вкл.",
	["Keep score when cheating"] = "Сохранять очки при читах",
	["Normally, using a cheat drops your mission score to 0."] = "Обычно чит обнуляет очки за миссию.",
	["Off"] = "Выкл.",
	["Road slopes"] = "Уклон дорог",
	["How steep a road can be."] = "Насколько крутой может быть дорога.",
	["Steeper"] = "Более крутой",
	["Very steep"] = "Очень крутой",
	["No limit"] = "Не ограничен",
	["Where you can build"] = "Где можно строить",
	["Build on closed-off land and steeper ground."] = "Стройте на закрытых участках и более крутых склонах.",
	["More land"] = "Больше земли",
	["Even more"] = "Ещё больше",
	["Almost anywhere"] = "Почти везде",
	["Placing buildings"] = "Размещение зданий",
	["Move buildings in smaller steps."] = "Двигайте здания с меньшим шагом.",
	["Smaller steps"] = "Более точное",
	["Tiny steps"] = "Очень точное",
	["Police and robbers"] = "Полиция и грабители",
	["What the police do when they catch a robber."] = "Что делает полиция, когда ловит грабителя.",
	["Arrest"] = "Арестовывать",
	["Shoot"] = "Стрелять",
	["Wind turbine power"] = "Мощность ветряков",
	["How much power each wind turbine makes."] = "Сколько энергии даёт каждый ветряк.",
	["Weather and time of day"] = "Погода и время суток",
	["Pick one, or set your own with the three options below."] = "Готовый вариант — или свой, тремя настройками ниже.",
	["Morning rain"] = "Утренний дождь",
	["Rainy season"] = "Сезон дождей",
	["Rain all day"] = "Дождь всегда",
	["Rain at night"] = "Ночной дождь",
	["Sound of rain"] = "Шум дождя",
	["Endless morning"] = "Вечное утро",
	["Endless day"] = "Вечный день",
	["Endless sunset"] = "Вечный закат",
	["Endless night"] = "Вечная ночь",
	["Custom"] = "Свой вариант",
	["Morning"] = "Утро",
	["Day"] = "День",
	["Cloudy"] = "Облачно",
	["Sunset"] = "Закат",
	["Night"] = "Ночь",
	["Rain"] = "Дождь",
	["Time of day"] = "Время суток",
	["Stops the clock at one time of day."] = "Останавливает часы на выбранном времени.",
	["Keeps the same weather at every time of day."] = "Погода одинакова в любое время суток.",
	["Clear"] = "Ясно",
	["Light rain"] = "Слабый дождь",
	["Heavy rain"] = "Ливень",
	["Storm"] = "Гроза",
	["Thunder more often, and it rains through disasters too."] = "Гром гремит чаще, и дождь идёт даже во время бедствий.",
	["No raindrops"] = "Без капель",
	["See and hear the rain, or leave some of it out."] = "Дождь можно видеть и слышать, а можно что-то убрать.",
	["Has no effect while Time of day is set."] = "Не действует, если задано время суток.",
	["12 AM"] = "0:00",
	["2 AM"] = "2:00",
	["4 AM"] = "4:00",
	["6 AM"] = "6:00",
	["8 AM"] = "8:00",
	["10 AM"] = "10:00",
	["12 PM"] = "12:00",
	["2 PM"] = "14:00",
	["4 PM"] = "16:00",
	["6 PM"] = "18:00",
	["8 PM"] = "20:00",
	["10 PM"] = "22:00",
	["Rain effects"] = "Эффекты дождя",
	["Sound only"] = "Только звук",
	["Visuals only"] = "Без звука",
	["Brightness"] = "Яркость",
	["How bright the island is."] = "Насколько светлым выглядит остров.",
	["Day Contrast"] = "Контраст днём",
	["The difference between light and dark by day."] = "Разница между светлым и тёмным днём.",
	["Color"] = "Насыщенность",
	["How strong the colors are."] = "Насколько сочными выглядят цвета.",
	["Black and white"] = "Чёрно-белое",
	["Colorful nights"] = "Красочные ночи",
	["Nights are less gray but just as dark."] = "Ночь не такая серая, но такая же тёмная.",
	["Bloom"] = "Свечение",
	["The glow around bright things."] = "Сияние вокруг ярких предметов.",
	["Low"] = "Низкое",
	["Medium"] = "Среднее",
	["Max"] = "Макс.",
	["UI brightness"] = "Яркость интерфейса",
	["How bright the menus and panels are."] = "Насколько яркие меню и панели.",
	["UI contrast"] = "Контраст интерфейса",
	["Softer or sharper menus and panels."] = "Меню и панели мягче или чётче.",
	["Haze"] = "Дымка",
	["The haze in the distance."] = "Дымка вдали.",
	["Zoom out"] = "Отдаление камеры",
	["How far out the camera can zoom."] = "Насколько далеко можно отдалить камеру.",
	["Sharpening"] = "Резкость",
	["Crisper textures and edges."] = "Более чёткие текстуры и контуры.",
	["Ambient occlusion"] = "Фоновое затенение (AO)",
	["Soft shading in corners and under ledges."] = "Мягкие тени в углах и под карнизами.",
	["High"] = "Высокое",
	["Very high"] = "Очень высокое",
	["Camera shake"] = "Тряска камеры",
	["The camera shakes during earthquakes, eruptions and explosions."] = "Камера трясётся при землетрясениях, извержениях и взрывах.",
	["Lightning flashes"] = "Вспышки молний",
	["Dimmer flashes, and fewer of them."] = "Вспышки слабее и реже.",
	["Soft"] = "Слабые",
	["Gentle glow"] = "Мягкий свет",
	["Message time"] = "Длительность сообщений",
	["How long messages stay on screen."] = "Как долго сообщения остаются на экране.",
	["2x as long"] = "В 2 раза дольше",
	["3x as long"] = "В 3 раза дольше",
	["Building style automation"] = "Автовыбор вида зданий",
	["A different style for each new apartment building."] = "Подбирает каждому новому жилому дому свой вид.",
	["Building color automation"] = "Автовыбор цвета зданий",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Сам красит здания в разные цвета. «Перекрасить» меняет цвет.",
	["Random"] = "Случайный",
	["Random, no gray"] = "Без серого",
	["Pollution"] = "Загрязнение",
	["How much your island pollutes. A change takes a few months to show."] = "Уровень загрязнения. Меняется за несколько месяцев.",
	["Private cars"] = "Личные машины",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "Недалеко люди ходят пешком и чаще ездят на метро. Станции дешевле и доступны с самого начала.",
	["Happiness"] = "Счастье",
	["Makes everyone happier or less happy."] = "Делает всех счастливее или несчастнее.",
	["Random disasters"] = "Случайные бедствия",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Бури, землетрясения, пожары, эпидемии и кризисы.",
	["Soundtrack"] = "Музыка в игре",
	["Chill skips the two most intense songs."] = "В «Спокойной» нет двух самых бурных песен.",
	["All songs"] = "Все песни",
	["Chill"] = "Спокойная",
	["My music only"] = "Только моя",
	["Traffic fixes"] = "Исправления трафика",
	["Cars keep intersections clear and drive around traffic jams."] = "Машины не перекрывают перекрёстки и объезжают пробки.",
	["Roads in more places"] = "Больше мест для дорог",
	["Chart fixes"] = "Исправления графиков",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Исправляет линии и годы на графиках альманаха и делает цвета различимее.",
	["The extra land stays open in this city, because you built on it."] = "Дополнительные участки в этом городе остаются открытыми, потому что вы на них строили.",
	["Your own mix of the options below."] = "Своё сочетание настроек из тех, что ниже.",
	["Low right now, because Detail is set to Max in Options."] = "Сейчас «Низкое», потому что в настройках выбрано качество «Макс.».",
	["The sky slowly brightens and fades. No flashes."] = "Небо плавно светлеет и снова темнеет. Без вспышек.",
	["No flashes."] = "Без вспышек.",
	["Bright white flashes, as the game shipped."] = "Яркие белые вспышки, как в оригинальной игре.",
	["Plays only the songs you added."] = "Играют только добавленные вами песни.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Вы ещё не добавили песен, поэтому звучит музыка игры. Ниже написано, как добавить свои.",
	["Cozy"] = "Уютная игра",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Без бедствий и забот о деньгах: воздух чище, дома ярче, музыка спокойнее. Без достижений.",
	["Recommended"] = "Оптимальные",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Все исправления, улучшенная графика и более свободное строительство. С этого всё начинается.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Всё как в оригинальной игре, вместе с ошибками. Остаётся только увеличенный интерфейс.",
	["Free Building"] = "Свободное строительство",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Здания и чертежи бесплатны, а строить можно почти везде. Больше ничего не меняется.",
	["Easy on the Eyes"] = "Комфорт для глаз",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "Без тряски камеры и вспышек молний, меньше дымки, а сообщения видны дольше. Больше ничего не меняется.",
	["Always morning, always raining."] = "Всегда утро, всегда дождь.",
	["Always cloudy, always raining."] = "Всегда облачно, всегда дождь.",
	["Always raining, but the time of day still changes."] = "Всегда дождь. Время суток меняется как обычно.",
	["Always night, always raining."] = "Всегда ночь, всегда дождь.",
	["The sound of rain, with the normal weather."] = "Шум дождя при обычной погоде.",
	["Always morning, no rain."] = "Всегда утро, без дождя.",
	["Always daytime, no rain."] = "Всегда день, без дождя.",
	["Always sunset, no rain."] = "Всегда закат, без дождя.",
	["Always night, no rain."] = "Всегда ночь, без дождя.",
	["Mod Options"] = "Настройки мода",
	["Undo"] = "Отменить",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Нажмите на песню, чтобы её включить. Играют только отмеченные песни. Чтобы добавить свои, положите файлы .ogg или .wav в %APPDATA%\\Tropico 4\\megamod\\Music. Через Setup мода можно добавить и .mp3, и другие файлы.",
	["You haven't changed anything."] = "Вы ничего не меняли.",
	["IN USE"] = "ВЫБРАНО",
	["USE THIS"] = "ВЫБРАТЬ",
	["Now playing:"] = "Сейчас играет:",
	["No song is playing at the moment."] = "Сейчас ничего не играет.",
	["Detailed citizen thoughts"] = "Подробные мысли жителей",
	["People have more on their minds, based on their own lives."] = "У жителей больше мыслей, связанных с их собственной жизнью.",
	["More names"] = "Больше имён",
	["Adds Caribbean names for new citizens."] = "Добавляет карибские имена для новых жителей.",
	["Edict cost"] = "Стоимость указов",
	["What it costs to issue an edict."] = "Сколько стоит издать указ.",
	["Construction time"] = "Время строительства",
	["How long new buildings take to build."] = "Сколько времени строятся новые здания.",
	["Export prices"] = "Цены на экспорт",
	["What your exports sell for. Import prices change too."] = "Сколько приносит ваш экспорт. Цены на импорт тоже меняются.",
	["Foreign aid"] = "Иностранная помощь",
	["The money you get from the US and the USSR each year."] = "Деньги, которые вы каждый год получаете от США и СССР.",
	["Tourist spending"] = "Траты туристов",
	["How much money tourists spend."] = "Сколько денег тратят туристы.",
	["Immigration"] = "Иммиграция",
	["How many people move to your island."] = "Сколько людей переезжает на ваш остров.",
	["Election support"] = "Поддержка на выборах",
	["Makes people more or less likely to vote for you."] = "Люди голосуют за вас охотнее или неохотнее.",
	["Rebel attacks"] = "Атаки повстанцев",
	["How often rebels attack, if you have any."] = "Как часто нападают повстанцы, если они есть.",
	["Half as often"] = "В 2 раза реже",
	["Twice as often"] = "В 2 раза чаще",
	["Changes show right away."] = "Изменения видны сразу.",
	["Rotating buildings"] = "Поворот зданий",
	["How far a building turns each time."] = "На сколько поворачивается здание за один раз.",
	["Half as far"] = "Вдвое меньше",
	["5 degrees"] = "5 градусов",
	["Building lights"] = "Подсветка зданий",
	["Lights up buildings from below at sunset and at night."] = "Подсвечивает здания снизу на закате и ночью.",
	["Building transparency"] = "Прозрачность зданий",
	["How close you can get before a building turns see-through."] = "На каком расстоянии здание становится прозрачным.",
	["Nearer"] = "Ближе",
	["Farther"] = "Дальше",
	["Never"] = "Никогда",
	["First Person"] = "Вид от первого лица",
	["Gentler"] = "Слабее",
	["Attractions only"] = "Развлечения",
	["All buildings"] = "Все здания",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Развлечения, отели, рестораны, пабы, памятники и аэропорты.",
	["Light brightness"] = "Яркость подсветки",
	["How bright the building lights are."] = "Насколько яркая подсветка зданий.",
	["Building lights are off right now."] = "Подсветка зданий сейчас выключена.",
	["Nights"] = "Ночи",
	["How much of each day is night. Goes well with building lights."] = "Доля ночи в сутках. Хорошо сочетается с подсветкой зданий.",
	["Touchscreen mode"] = "Сенсорный режим",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Двигайте карту пальцем, жмите крупные кнопки, а чтобы построить, коснитесь ещё раз.",
	["How much people drive."] = "Как часто люди ездят на машинах.",
	["Fewer"] = "Меньше",
	["None"] = "Нет",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Ездят лишь грузовики, полиция и спецтранспорт. Люди ходят или ездят на метро, так что стройте станции.",
	["Other Mods"] = "Другие моды",
	["Move up"] = "Вверх",
	["Changes to this list count from the next start of the game."] = "Изменения в этом списке вступят в силу при следующем запуске игры.",
	["This file has an error and was not read."] = "В этом файле ошибка, он не загружен.",
	["Headlights"] = "Фары",
	["Cars light up the road at sunset and at night."] = "Машины освещают дорогу на закате и ночью.",
	["Fonts"] = "Шрифты",
	["Font"] = "Шрифт",
	["For all of the game's texts."] = "Для всех текстов игры.",
	["Font Size"] = "Размер шрифта",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Для других шрифтов. Меню рассчитаны на узкий шрифт, поэтому крупные буквы могут не поместиться.",
	["Fit to menus"] = "Под меню",
	["Larger"] = "Крупнее",
	["Full size"] = "Полный размер",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Нажмите на шрифт, чтобы его выбрать. Чтобы добавить свои, положите файлы .ttf в %APPDATA%\\Tropico 4\\megamod\\Fonts и перезапустите игру.",
	["With other fonts some text may not fit."] = "С другими шрифтами часть текста может не поместиться.",
	["Updates and Reporting Problems"] = "Обновления и сообщения о проблемах",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Открывает GitHub в браузере с готовой заготовкой отчёта. Ничего не отправляется, пока вы не отправите его там. Нужна бесплатная учётная запись GitHub.",
	["The report will include:"] = "В отчёт войдёт:",
	["OPEN GITHUB"] = "ОТКРЫТЬ GITHUB",
	["COPY TEXT"] = "КОПИРОВАТЬ",
	["All costs"] = "Все расходы",
	["Everything the government pays for."] = "Всё, за что платит правительство.",
	["All income"] = "Все доходы",
	["Everything the government earns."] = "Всё, что зарабатывает правительство.",
	["Rebel recruits"] = "Новые повстанцы",
	["How readily people turn rebel."] = "Как легко люди уходят в повстанцы.",
	["Crime"] = "Преступность",
	["How readily people turn to crime."] = "Как легко люди становятся преступниками.",
	["Invasion threat"] = "Угроза вторжения",
	["A superpower on bad terms with you."] = "Сверхдержава, с которой вы в ссоре.",
	["Twice as fast"] = "Вдвое быстрее",
	["Harder with the years"] = "Сложнее с годами",
	["Rises with every year you play."] = "Растёт с каждым годом игры.",
	["+2% a year"] = "+2% в год",
	["+5% a year"] = "+5% в год",
	["Slow, then fast"] = "Сначала медленно",
	["+10% a year"] = "+10% в год",
	["Harder with income"] = "Сложнее с доходом",
	["Rises with what you earned last year."] = "Растёт с доходом за прошлый год.",
	["+4% per $100k"] = "+4%/$100 тыс.",
	["+10% per $100k"] = "+10%/$100 тыс.",
	["+20% per $100k"] = "+20%/$100 тыс.",
	["Harder with treasury"] = "Сложнее с казной",
	["Rises with the money you hold."] = "Растёт вместе с деньгами в казне.",
	["Harder on unrest too"] = "Сложнее и с беспорядками",
	["The three above also raise rebel recruits and crime."] = "Три настройки выше увеличивают и приток повстанцев, и преступность.",
	["People and Politics"] = "Народ и политика",
	["Visuals"] = "Внешний вид",
	["Time and Weather"] = "Время и погода",
	["Fixes and Extras"] = "Исправления и прочее",
	["Edicts at once"] = "Указов сразу",
	["How many edicts can be active, not counting one-time edicts."] = "Сколько указов может действовать, не считая разовых.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Достигнут предел указов. Отмените один или дождитесь, пока один из них закончится.",
	["Apartments"] = "Многоквартирные дома",
	["Homes and public"] = "Жилые и общественные",
	["Repaint"] = "Перекрасить",
	["Search options"] = "Поиск настроек",
	["Nothing matches."] = "Ничего не найдено.",
	["Night darkness"] = "Темнота ночи",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "Насколько темны ночи. Чем темнее, тем заметнее огни города.",
	["Dark"] = "Темно",
	["Darkest"] = "Темнее всего",
	["Light"] = "Лёгкая",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Шрифт с оранжевым названием и пометкой (!) может обрезать слова или буквы на вашем языке.",
	["Language"] = "Язык (Language)",
	["For all of the game's texts. Counts from the next start."] = "Для всех текстов игры. Действует со следующего запуска.",
	["Chinese"] = "Китайский",
	["Russian"] = "Русский",
	["Arabic"] = "Арабский",
	["Darker"] = "Темнее",
	["Language and Fonts"] = "Язык и шрифты",
	["Game bug fixes"] = "Исправления ошибок игры",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "Опытные перевозчики возят больше, преступность зарождается там, где небезопасно, арест огорчает семью самого арестованного, а гомосексуалы женятся только между собой.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Полицейский арестует цель и возьмёт её под стражу. Срок зависит от тюрьмы. Это снизит уважение цели и её семьи.",
	["(not installed)"] = "(не установлено)",
	["GitHub releases"] = "Релизы на GitHub",
	["Roads on closed-off land"] = "Дороги на закрытых землях",
	["Build roads across land the map keeps closed."] = "Дороги через закрытые на карте земли.",
	["Striped apartments"] = "Полосатые многоквартирные дома",
	["Gives apartment walls their own colors."] = "Даёт стенам домов свои цвета.",
	["Borderless full screen"] = "Полный экран без рамки",
	["A window with no frame over the whole screen."] = "Окно без рамки на весь экран.",
	["Large city crash fix"] = "Вылет в больших городах",
	["Stops a crash in very large cities."] = "Убирает вылет в очень больших городах.",
	["Keep old buildings"] = "Сохранить старые здания",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Добавляет в меню строительства ссылку на здания, которые заменены новыми.",
	["Show old buildings"] = "Показать старые здания",
	["Show new buildings"] = "Показать новые здания",
	["My Presets"] = "Мои наборы",
	["Player:"] = "Игрок:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "У каждого игрока свои настройки и предустановки. Язык и сенсорный режим общие для всех.",
	["Name for a new preset"] = "Название новой предустановки",
	["SAVE NEW"] = "СОХРАНИТЬ",
	["You haven't saved any presets yet."] = "Вы ещё не сохранили ни одной предустановки.",
	["Save over"] = "Перезаписать",
	["Replace this preset with your options as they are now?"] = "Заменить эту предустановку вашими текущими настройками?",
	["Delete this preset?"] = "Удалить эту предустановку?",
	["My preset"] = "Моя предустановка",
	["Slightly dark"] = "Слегка темно",
	["Light detail"] = "Детализация света",
	["Low uses fewer, wider lights and is faster in large cities."] = "Низкое: меньше ламп, но шире; быстрее в больших городах.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Нужно исправление программы игры из Setup. Без него подсвечены только ближние здания.",
	["Medium low"] = "Ниже среднего",
	["CHECK FOR UPDATES"] = "ПРОВЕРИТЬ ОБНОВЛЕНИЯ",
	["Before the update"] = "Перед обновлением",
	["Remove Twitter and Facebook"] = "Убрать Twitter и Facebook",
	["Their buttons and links in the menus."] = "Их кнопки и ссылки в меню.",
	["Same-sex couples"] = "Однополые пары",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "В оригинале гомосексуалов 20%. Браки только после указа.",
	["Rain intensity"] = "Сила дождя",
	["How many raindrops fall."] = "Сколько падает капель.",
	["Raindrops"] = "Капли дождя",
	["How bright the falling drops look."] = "Насколько яркими выглядят падающие капли.",
	["Darker drops"] = "Капли темнее",
	["Brighter drops"] = "Яркие капли",
	["A bit steeper"] = "Чуть круче",
	["Build roads on land the map keeps closed."] = "Стройте дороги там, где карта это запрещает.",
	["Needs Setup's game program fix."] = "Нужно исправление программы игры из Setup.",
	["Daylight Blacks"] = "Чёрный днём",
	["Deeper shadows by day, with less glare."] = "Днём тени глубже, а бликов меньше.",
	["Deeper"] = "Глубже",
	["Deepest"] = "Самый глубокий",
	["Night Contrast"] = "Контраст ночью",
	["The difference between light and dark at night."] = "Разница между светлым и тёмным ночью.",
}
WORDS["spanish"] = {
	["Presets"] = "Preajustes",
	["Building"] = "Construcción",
	["Economy"] = "Economía",
	["Game Rules"] = "Reglas del juego",
	["Music"] = "Música",
	["Weather"] = "Clima",
	["Comfort"] = "Comodidad",
	["All Options"] = "Todo",
	["Changed"] = "Cambiadas",
	["Building upkeep"] = "Mantenimiento de edificios",
	["What buildings cost each month."] = "Lo que cuestan los edificios cada mes.",
	["Building cost"] = "Coste de los edificios",
	["What new buildings cost."] = "Lo que cuestan los edificios nuevos.",
	["Blueprint cost"] = "Coste de los planos",
	["What blueprints cost."] = "Lo que cuestan los planos.",
	["Fastest speed"] = "Velocidad máxima",
	["Raises the top game speed."] = "Aumenta la velocidad máxima del juego.",
	["Default (4x)"] = "Por defecto (4x)",
	["God mode"] = "Modo dios",
	["No elections, rebels or coups, and money refills monthly. No achievements."] = "Sin elecciones, rebeldes ni golpes de Estado. Dinero cada mes. Sin logros.",
	["Default"] = "Por defecto",
	["On"] = "Activado",
	["Keep score when cheating"] = "Conservar puntos con trucos",
	["Normally, using a cheat drops your mission score to 0."] = "Normalmente, usar un truco deja la puntuación de la misión en 0.",
	["Off"] = "Desactivado",
	["Road slopes"] = "Pendiente de carreteras",
	["How steep a road can be."] = "Lo empinada que puede ser una carretera.",
	["Steeper"] = "Más empinada",
	["Very steep"] = "Muy empinada",
	["No limit"] = "Sin límite",
	["Where you can build"] = "Dónde puedes construir",
	["Build on closed-off land and steeper ground."] = "Construye en zonas bloqueadas y en terreno más empinado.",
	["More land"] = "Más terreno",
	["Even more"] = "Todavía más",
	["Almost anywhere"] = "Casi todo",
	["Placing buildings"] = "Colocar edificios",
	["Move buildings in smaller steps."] = "Mueve los edificios con más precisión.",
	["Smaller steps"] = "Más preciso",
	["Tiny steps"] = "Muy preciso",
	["Police and robbers"] = "Policía y ladrones",
	["What the police do when they catch a robber."] = "Lo que hace la policía cuando atrapa a un ladrón.",
	["Arrest"] = "Detener",
	["Shoot"] = "Disparar",
	["Wind turbine power"] = "Potencia de las turbinas",
	["How much power each wind turbine makes."] = "La electricidad que produce cada turbina de viento.",
	["Weather and time of day"] = "Clima y hora del día",
	["Pick one, or set your own with the three options below."] = "Elige uno, o ajústalo a tu gusto con las tres opciones de abajo.",
	["Morning rain"] = "Lluvia matinal",
	["Rainy season"] = "Época de lluvias",
	["Rain all day"] = "Lluvia todo el día",
	["Rain at night"] = "Lluvia de noche",
	["Sound of rain"] = "Sonido de lluvia",
	["Endless morning"] = "Mañana eterna",
	["Endless day"] = "Día eterno",
	["Endless sunset"] = "Atardecer eterno",
	["Endless night"] = "Noche eterna",
	["Custom"] = "Personalizado",
	["Morning"] = "Mañana",
	["Day"] = "Día",
	["Cloudy"] = "Nublado",
	["Sunset"] = "Atardecer",
	["Night"] = "Noche",
	["Rain"] = "Lluvia",
	["Time of day"] = "Hora del día",
	["Stops the clock at one time of day."] = "Detiene el reloj a una hora del día.",
	["Keeps the same weather at every time of day."] = "Mantiene el mismo clima a cualquier hora.",
	["Clear"] = "Despejado",
	["Light rain"] = "Lluvia ligera",
	["Heavy rain"] = "Lluvia intensa",
	["Storm"] = "Tormenta",
	["Thunder more often, and it rains through disasters too."] = "Más truenos, y llueve también durante los desastres.",
	["No raindrops"] = "Sin gotas",
	["See and hear the rain, or leave some of it out."] = "Ver y oír la lluvia, o quitar una parte.",
	["Has no effect while Time of day is set."] = "No tiene efecto si hay una hora del día fijada.",
	["12 AM"] = "0:00",
	["2 AM"] = "2:00",
	["4 AM"] = "4:00",
	["6 AM"] = "6:00",
	["8 AM"] = "8:00",
	["10 AM"] = "10:00",
	["12 PM"] = "12:00",
	["2 PM"] = "14:00",
	["4 PM"] = "16:00",
	["6 PM"] = "18:00",
	["8 PM"] = "20:00",
	["10 PM"] = "22:00",
	["Rain effects"] = "Efectos de lluvia",
	["Sound only"] = "Solo sonido",
	["Visuals only"] = "Solo imagen",
	["Brightness"] = "Brillo",
	["How bright the island is."] = "Lo clara que se ve la isla.",
	["Day Contrast"] = "Contraste de día",
	["The difference between light and dark by day."] = "La diferencia entre lo claro y lo oscuro de día.",
	["How strong the colors are."] = "La intensidad de los colores.",
	["Black and white"] = "Blanco y negro",
	["Colorful nights"] = "Noches coloridas",
	["Nights are less gray but just as dark."] = "Menos gris por la noche. Sigue igual de oscuro.",
	["The glow around bright things."] = "El resplandor alrededor de lo que brilla.",
	["Low"] = "Bajo",
	["Medium"] = "Medio",
	["Max"] = "Máximo",
	["UI brightness"] = "Brillo de la interfaz",
	["How bright the menus and panels are."] = "Cuánto brillan los menús y paneles.",
	["UI contrast"] = "Contraste de la interfaz",
	["Softer or sharper menus and panels."] = "Menús y paneles más suaves o más marcados.",
	["Haze"] = "Neblina",
	["The haze in the distance."] = "La neblina a lo lejos.",
	["Zoom out"] = "Alejar la cámara",
	["How far out the camera can zoom."] = "Cuánto se puede alejar la cámara.",
	["Sharpening"] = "Nitidez",
	["Crisper textures and edges."] = "Texturas y bordes más nítidos.",
	["Ambient occlusion"] = "Oclusión ambiental",
	["Soft shading in corners and under ledges."] = "Sombras suaves en esquinas y bajo los salientes.",
	["High"] = "Alto",
	["Very high"] = "Muy alto",
	["Camera shake"] = "Temblor de cámara",
	["The camera shakes during earthquakes, eruptions and explosions."] = "La cámara tiembla con terremotos, erupciones y explosiones.",
	["Lightning flashes"] = "Relámpagos",
	["Dimmer flashes, and fewer of them."] = "Relámpagos más tenues y menos frecuentes.",
	["Soft"] = "Suave",
	["Gentle glow"] = "Brillo suave",
	["Message time"] = "Duración de mensajes",
	["How long messages stay on screen."] = "Cuánto tiempo permanecen los mensajes en pantalla.",
	["2x as long"] = "El doble",
	["3x as long"] = "El triple",
	["Building style automation"] = "Estilo automático de edificios",
	["A different style for each new apartment building."] = "Elige un estilo distinto para cada bloque de apartamentos nuevo.",
	["Building color automation"] = "Color automático de edificios",
	["Paints buildings in different colors for you. Repaint picks another color."] = "Pinta los edificios de distintos colores por ti. Repintar cambia el color.",
	["Random"] = "Aleatorio",
	["Random, no gray"] = "Aleatorio sin gris",
	["Pollution"] = "Polución",
	["How much your island pollutes. A change takes a few months to show."] = "Cuánto contamina tu isla. Tarda unos meses en notarse.",
	["Private cars"] = "Coches privados",
	["People walk short trips and use the metro more. Metro stations are cheaper and available from the start."] = "La gente va a pie si está cerca y usa más el metro. Las estaciones son más baratas y están disponibles desde el principio.",
	["Happiness"] = "Felicidad",
	["Makes everyone happier or less happy."] = "Hace a todos más felices o menos felices.",
	["Random disasters"] = "Desastres aleatorios",
	["Storms, earthquakes, fires, epidemics and recessions."] = "Tormentas, terremotos, incendios, epidemias y recesiones.",
	["Soundtrack"] = "Banda sonora",
	["Chill skips the two most intense songs."] = "\"Tranquila\" se salta las dos canciones más intensas.",
	["All songs"] = "Todas",
	["Chill"] = "Tranquila",
	["My music only"] = "Solo mi música",
	["Traffic fixes"] = "Correcciones del tráfico",
	["Cars keep intersections clear and drive around traffic jams."] = "Los coches dejan libres los cruces y evitan los atascos.",
	["Roads in more places"] = "Carreteras en más sitios",
	["Chart fixes"] = "Correcciones de gráficas",
	["Corrects lines and years in the almanac charts, and makes the colors easier to tell apart."] = "Corrige líneas y años en las gráficas del almanaque, y hace que los colores se distingan mejor.",
	["The extra land stays open in this city, because you built on it."] = "El terreno extra sigue abierto en esta ciudad, porque has construido en él.",
	["Your own mix of the options below."] = "Tu propia mezcla de las opciones de abajo.",
	["Low right now, because Detail is set to Max in Options."] = "Ahora está en Bajo: \"Calidad\" está en \"Máximo\" en Opciones.",
	["The sky slowly brightens and fades. No flashes."] = "El cielo se aclara y se apaga despacio. Sin destellos.",
	["No flashes."] = "Sin destellos.",
	["Bright white flashes, as the game shipped."] = "Destellos blancos y fuertes, como en el juego original.",
	["Plays only the songs you added."] = "Solo suenan las canciones que has añadido.",
	["You haven't added any songs yet, so the game's songs keep playing. See below to add yours."] = "Todavía no has añadido canciones, así que sigue sonando la música del juego. Mira abajo cómo añadirlas.",
	["Cozy"] = "Acogedor",
	["A relaxed game. No disasters or money worries, cleaner air, colorful homes and calm music. Turns off achievements."] = "Una partida relajada. Sin desastres ni apuros de dinero, con aire más limpio, casas de colores y música tranquila. Desactiva los logros.",
	["Recommended"] = "Recomendado",
	["All the fixes, better graphics and freer building. This is what you start with."] = "Todas las correcciones, mejores gráficos y construcción más libre. Con esto se empieza.",
	["Everything the way the game shipped, bugs included, except that the bigger interface stays."] = "Todo como en el juego original, errores incluidos. Solo se mantiene la interfaz más grande.",
	["Free Building"] = "Construcción libre",
	["Buildings and blueprints are free and can go almost anywhere. Changes nothing else."] = "Los edificios y los planos son gratis y caben casi en cualquier sitio. No cambia nada más.",
	["Easy on the Eyes"] = "Descanso para la vista",
	["No camera shake or lightning flashes, less haze, and messages stay longer. Changes nothing else."] = "Sin temblores ni relámpagos, con menos neblina y mensajes que duran más. No cambia nada más.",
	["Always morning, always raining."] = "Siempre por la mañana, siempre con lluvia.",
	["Always cloudy, always raining."] = "Siempre nublado, siempre con lluvia.",
	["Always raining, but the time of day still changes."] = "Siempre con lluvia. La hora del día sigue cambiando.",
	["Always night, always raining."] = "Siempre de noche, siempre con lluvia.",
	["The sound of rain, with the normal weather."] = "El sonido de la lluvia, con el clima normal.",
	["Always morning, no rain."] = "Siempre por la mañana, sin lluvia.",
	["Always daytime, no rain."] = "Siempre de día, sin lluvia.",
	["Always sunset, no rain."] = "Siempre al atardecer, sin lluvia.",
	["Always night, no rain."] = "Siempre de noche, sin lluvia.",
	["Mod Options"] = "Opciones del mod",
	["Undo"] = "Deshacer",
	["Click a song to play it. Only checked songs are in the rotation. To add your own, put .ogg or .wav files in %APPDATA%\\Tropico 4\\megamod\\Music. The mod's Setup can also add .mp3 and other files."] = "Haz clic en una canción para oírla. Solo suenan las canciones marcadas. Para añadir las tuyas, pon archivos .ogg o .wav en %APPDATA%\\Tropico 4\\megamod\\Music. El instalador del mod (Setup) también puede añadir .mp3 y otros archivos.",
	["You haven't changed anything."] = "No has cambiado nada.",
	["IN USE"] = "EN USO",
	["USE THIS"] = "USAR",
	["Now playing:"] = "Sonando:",
	["No song is playing at the moment."] = "Ahora no suena ninguna canción.",
	["Detailed citizen thoughts"] = "Pensamientos detallados",
	["People have more on their minds, based on their own lives."] = "La gente tiene más cosas en la cabeza, según su propia vida.",
	["More names"] = "Más nombres",
	["Adds Caribbean names for new citizens."] = "Añade nombres caribeños para los nuevos ciudadanos.",
	["Edict cost"] = "Coste de los decretos",
	["What it costs to issue an edict."] = "Lo que cuesta promulgar un decreto.",
	["Construction time"] = "Tiempo de construcción",
	["How long new buildings take to build."] = "Lo que se tarda en construir un edificio.",
	["Export prices"] = "Precios de exportación",
	["What your exports sell for. Import prices change too."] = "Lo que ganas al exportar. También cambian las importaciones.",
	["Foreign aid"] = "Ayuda extranjera",
	["The money you get from the US and the USSR each year."] = "El dinero que recibes cada año de EE. UU. y la URSS.",
	["Tourist spending"] = "Gasto de los turistas",
	["How much money tourists spend."] = "Cuánto dinero gastan los turistas.",
	["Immigration"] = "Inmigración",
	["How many people move to your island."] = "Cuánta gente se muda a tu isla.",
	["Election support"] = "Apoyo en las elecciones",
	["Makes people more or less likely to vote for you."] = "La gente te vota con más o menos ganas.",
	["Rebel attacks"] = "Ataques rebeldes",
	["How often rebels attack, if you have any."] = "Con qué frecuencia atacan los rebeldes, si los hay.",
	["Half as often"] = "La mitad",
	["Twice as often"] = "El doble",
	["Changes show right away."] = "Los cambios se ven al momento.",
	["Rotating buildings"] = "Rotar edificios",
	["How far a building turns each time."] = "Cuánto gira un edificio cada vez.",
	["Half as far"] = "La mitad",
	["5 degrees"] = "5 grados",
	["Building lights"] = "Iluminación de edificios",
	["Lights up buildings from below at sunset and at night."] = "Ilumina los edificios desde abajo al atardecer y de noche.",
	["Building transparency"] = "Transparencia de edificios",
	["How close you can get before a building turns see-through."] = "A qué distancia un edificio se vuelve transparente.",
	["Nearer"] = "Más cerca",
	["Farther"] = "Más lejos",
	["Never"] = "Nunca",
	["First Person"] = "Primera persona",
	["Gentler"] = "Más suave",
	["Attractions only"] = "Solo atracciones",
	["All buildings"] = "Todos los edificios",
	["Attractions, hotels, restaurants, pubs, landmarks and airports."] = "Atracciones, hoteles, restaurantes, pubs, monumentos y aeropuertos.",
	["Light brightness"] = "Brillo de las luces",
	["How bright the building lights are."] = "El brillo de la iluminación de los edificios.",
	["Building lights are off right now."] = "La iluminación de edificios está desactivada.",
	["Nights"] = "Noches",
	["How much of each day is night. Goes well with building lights."] = "Qué parte de cada día es de noche. Combina bien con la iluminación de edificios.",
	["Touchscreen mode"] = "Modo táctil",
	["Drag to move the map, use large buttons, and tap a second time to build."] = "Arrastra para mover el mapa, usa botones grandes y toca una segunda vez para construir.",
	["How much people drive."] = "Cuánto usa el coche la gente.",
	["Fewer"] = "Menos",
	["None"] = "Ninguno",
	["Only trucks, police and other work vehicles drive. People walk or take the metro, so build plenty of it."] = "Solo circulan camiones, policía y otros vehículos de trabajo. La gente va a pie o en metro: construye suficientes estaciones.",
	["Other Mods"] = "Otros mods",
	["Move up"] = "Subir",
	["Changes to this list count from the next start of the game."] = "Los cambios en esta lista se aplican la próxima vez que inicies el juego.",
	["This file has an error and was not read."] = "Este archivo tiene un error y no se ha leído.",
	["Headlights"] = "Faros",
	["Cars light up the road at sunset and at night."] = "Los coches iluminan la calle al atardecer y de noche.",
	["Fonts"] = "Fuentes",
	["Font"] = "Fuente",
	["For all of the game's texts."] = "Para todos los textos del juego.",
	["Font Size"] = "Tamaño de fuente",
	["For other fonts. The menus were drawn for a narrow font, so larger letters may not fit."] = "Para otras fuentes. Los menús se dibujaron para una fuente estrecha, así que las letras más grandes pueden no caber.",
	["Fit to menus"] = "Según los menús",
	["Larger"] = "Más grande",
	["Full size"] = "Tamaño real",
	["Click a font to use it. To add your own, put .ttf files in %APPDATA%\\Tropico 4\\megamod\\Fonts and restart the game."] = "Haz clic en una fuente para usarla. Para añadir las tuyas, pon archivos .ttf en %APPDATA%\\Tropico 4\\megamod\\Fonts y reinicia el juego.",
	["With other fonts some text may not fit."] = "Con otras fuentes, algunos textos pueden no caber.",
	["Updates and Reporting Problems"] = "Actualizaciones y problemas",
	["Opens GitHub in your web browser with a report for you to finish. Nothing is sent until you submit it there. You need a free GitHub account."] = "Abre GitHub en el navegador con un informe para que lo completes. No se envía nada hasta que lo publiques allí. Necesitas una cuenta gratuita de GitHub.",
	["The report will include:"] = "El informe incluirá:",
	["OPEN GITHUB"] = "ABRIR GITHUB",
	["COPY TEXT"] = "COPIAR TEXTO",
	["All costs"] = "Todos los gastos",
	["Everything the government pays for."] = "Todo lo que paga el gobierno.",
	["All income"] = "Todos los ingresos",
	["Everything the government earns."] = "Todo lo que gana el gobierno.",
	["Rebel recruits"] = "Nuevos rebeldes",
	["How readily people turn rebel."] = "Con qué facilidad la gente se rebela.",
	["Crime"] = "Delincuencia",
	["How readily people turn to crime."] = "Con qué facilidad la gente delinque.",
	["Invasion threat"] = "Riesgo de invasión",
	["A superpower on bad terms with you."] = "Una superpotencia con la que te llevas mal.",
	["Twice as fast"] = "Doble de rápido",
	["Harder with the years"] = "Más difícil con los años",
	["Rises with every year you play."] = "Sube con cada año de juego.",
	["+2% a year"] = "+2% al año",
	["+5% a year"] = "+5% al año",
	["Slow, then fast"] = "Lento y luego rápido",
	["+10% a year"] = "+10% al año",
	["Harder with income"] = "Más difícil con los ingresos",
	["Rises with what you earned last year."] = "Sube con los ingresos del año pasado.",
	["+4% per $100k"] = "+4% por 100k $",
	["+10% per $100k"] = "+10% por 100k $",
	["+20% per $100k"] = "+20% por 100k $",
	["Harder with treasury"] = "Más difícil con el tesoro",
	["Rises with the money you hold."] = "Sube con el dinero que tienes.",
	["Harder on unrest too"] = "También disturbios",
	["The three above also raise rebel recruits and crime."] = "Los tres de arriba suben también rebeldes y delincuencia.",
	["People and Politics"] = "Pueblo y política",
	["Visuals"] = "Aspecto",
	["Time and Weather"] = "Hora y clima",
	["Fixes and Extras"] = "Arreglos y extras",
	["Edicts at once"] = "Decretos a la vez",
	["How many edicts can be active, not counting one-time edicts."] = "Cuántos decretos pueden estar activos, sin contar los de un solo uso.",
	["The edict limit is reached. Switch one off, or wait for one to end."] = "Límite de decretos alcanzado. Desactiva uno o espera a que termine uno.",
	["Apartments"] = "Apartamentos",
	["Homes and public"] = "Casas y públicos",
	["Repaint"] = "Repintar",
	["Search options"] = "Buscar opciones",
	["Nothing matches."] = "No hay resultados.",
	["Night darkness"] = "Oscuridad de la noche",
	["How dark the nights are. Darker nights make the city's lights stand out."] = "Lo oscuras que son las noches. Cuanto más oscuras, más destacan las luces de la ciudad.",
	["Dark"] = "Oscura",
	["Darkest"] = "La más oscura",
	["Light"] = "Ligera",
	["A name in orange, marked (!), may cut off words or letters in your language."] = "Un nombre en naranja, marcado con (!), puede cortar palabras o letras en tu idioma.",
	["Language"] = "Idioma",
	["For all of the game's texts. Counts from the next start."] = "Para todos los textos del juego. Se aplica en el próximo inicio.",
	["Chinese"] = "Chino",
	["Russian"] = "Ruso",
	["Arabic"] = "Árabe",
	["Darker"] = "Más oscura",
	["Language and Fonts"] = "Idioma y fuentes",
	["Game bug fixes"] = "Errores del juego corregidos",
	["Skilled truckers carry more, unsafe places breed crime, arrests upset family, gays marry only gays."] = "Los transportistas hábiles cargan más, el crimen surge donde no hay seguridad, una detención afecta a la familia del detenido y los homosexuales solo se casan con homosexuales.",
	["A policeman will arrest and detain the target. How long depends on the prison. This will decrease the respect of the target and its family."] = "Un policía detendrá y encarcelará al objetivo. La duración depende de la prisión. Esta acción disminuirá el respeto del objetivo y de su familia.",
	["(not installed)"] = "(no instalado)",
	["GitHub releases"] = "Versiones en GitHub",
	["Roads on closed-off land"] = "Carreteras en terreno cerrado",
	["Build roads across land the map keeps closed."] = "Carreteras a través del terreno cerrado.",
	["Striped apartments"] = "Apartamentos a rayas",
	["Gives apartment walls their own colors."] = "Da a las paredes sus propios colores.",
	["Borderless full screen"] = "Pantalla completa sin bordes",
	["A window with no frame over the whole screen."] = "Una ventana sin marco en toda la pantalla.",
	["Large city crash fix"] = "Fallo en ciudades grandes",
	["Stops a crash in very large cities."] = "Evita un fallo en ciudades muy grandes.",
	["Keep old buildings"] = "Conservar edificios antiguos",
	["Adds a link in the build menu back to the buildings that new ones replaced."] = "Añade al menú de construcción un enlace a los edificios reemplazados.",
	["Show old buildings"] = "Ver edificios antiguos",
	["Show new buildings"] = "Ver edificios nuevos",
	["My Presets"] = "Mis preajustes",
	["Player:"] = "Jugador:",
	["Each player has their own options and presets. Language and touchscreen mode are shared by all."] = "Cada jugador tiene sus propias opciones y preajustes. El idioma y el modo táctil son comunes a todos.",
	["Name for a new preset"] = "Nombre del nuevo preajuste",
	["SAVE NEW"] = "GUARDAR",
	["You haven't saved any presets yet."] = "Todavía no has guardado ningún preajuste.",
	["Save over"] = "Sobrescribir",
	["Replace this preset with your options as they are now?"] = "¿Sustituir este preajuste por tus opciones actuales?",
	["Delete this preset?"] = "¿Borrar este preajuste?",
	["My preset"] = "Mi preajuste",
	["Slightly dark"] = "Algo oscura",
	["Light detail"] = "Detalle de las luces",
	["Low uses fewer, wider lights and is faster in large cities."] = "Bajo: menos luces y más amplias, más rápido en ciudades grandes.",
	["Needs Setup's game program fix. Without it only nearby buildings are lit."] = "Requiere la corrección del programa del juego (Setup). Sin ella solo se iluminan los edificios cercanos.",
	["Medium low"] = "Medio bajo",
	["CHECK FOR UPDATES"] = "BUSCAR ACTUALIZACIONES",
	["Before the update"] = "Antes de la actualización",
	["Remove Twitter and Facebook"] = "Quitar Twitter y Facebook",
	["Their buttons and links in the menus."] = "Sus botones y enlaces en los menús.",
	["Same-sex couples"] = "Parejas del mismo sexo",
	["Original game: 20% are gay. They marry once Same-Sex Marriages is passed."] = "Juego original: 20% homosexuales. Se casan solo tras el decreto.",
	["Rain intensity"] = "Intensidad de la lluvia",
	["How many raindrops fall."] = "Cuántas gotas caen.",
	["Raindrops"] = "Gotas de lluvia",
	["How bright the falling drops look."] = "Lo claras que se ven las gotas al caer.",
	["Darker drops"] = "Gotas más oscuras",
	["Brighter drops"] = "Gotas más brillantes",
	["A bit steeper"] = "Algo más empinada",
	["Build roads on land the map keeps closed."] = "Construye carreteras en zonas que el mapa bloquea.",
	["Needs Setup's game program fix."] = "Requiere la corrección del programa del juego (Setup).",
	["Daylight Blacks"] = "Negros de día",
	["Deeper shadows by day, with less glare."] = "Sombras más profundas de día, con menos deslumbramiento.",
	["Deeper"] = "Más profundos",
	["Deepest"] = "Muy profundos",
	["Night Contrast"] = "Contraste de noche",
	["The difference between light and dark at night."] = "La diferencia entre lo claro y lo oscuro de noche.",
}
-- [words end]
