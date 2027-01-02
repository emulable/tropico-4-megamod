-- The Mod Options menu's rules and presets, against the game's own building tool and message window.
dofile("offline/rules-setup.lua")
dofile("mod/t4rules.lua")
Msg("ClassesGenerate", classdefs)
local loaded = PrintedLines(function() Msg("Autorun") end)
same("start-up line", string.find(loaded[#loaded] or "", "loaded: 77 rules", 1, true) ~= nil, true)
same("errors at start", g_T4RULES.errors, 0)
same("rules", #g_T4RULES.rules, 77)

-- what the engine is asked with, for the building in hand (the exe looks up exactly this)
local asked
building_construction.GetObstructObjects = function(self, objects)
	asked = const.PlaceMaxHeightDiversionPer[self.class.class] or const.PlaceMaxHeightDiversion
	if self.breaks then local x = nil return x.y end
	return objects
end
local house, zoo = { class = "House" }, { class = "Zoo" }
local function ask(tool, class) tool.class = class local got = tool:GetObstructObjects("things") same("answer passed on", got, "things") return asked end
same("normal, house", ask(construction, house), 300)
-- closed land: a pretend engine that knows the mask file's layout (24 bytes, then one number a block)
local function i32(n) return string.char(n % 256, n / 256 % 256, n / 65536 % 256, n / 16777216 % 256) end
local OWN = "rgrt" .. i32(3072) .. i32(3072) .. i32(48) .. i32(48) .. i32(64) .. "the map's own"
local files, mask, calls = { ["Maps/Test/impassable.grid"] = OWN }, OWN, ""
local real_io = io
io = { exists = function(name) return files[name] ~= nil end, createpath = function() end,
	open = function(name, mode)
		if mode == "wb" then files[name] = "" end
		if not files[name] then return nil end
		return { read = function(self, n) return string.sub(files[name], 1, n) end, write = function(self, s) files[name] = files[name] .. s end, close = function() end }
	end }
terrain = { SaveForcedImpassableMap = function(name) files[name] = mask end, LoadForcedImpassableMap = function(name) mask = files[name] calls = calls .. "L" end,
	CreateImpassableGuardingArea = function() calls = calls .. "E" end, RebuildPassability = function() calls = calls .. "R" end }
function GetMap() return "Maps/Test/" end
-- what stands on the island, and whether the place is closed under the mask in force (places are plain names here)
local standing = {}
function GetObjects(query) local t = {} for _, o in ipairs(standing) do if (query.class or query.classes) == "Building" or o.class == (query.class or query.classes) then t[#t + 1] = o end end return t end
ClassBuildingsLists, UnlockedBuildings, HiddenBuildings = {}, {}, {}
terrain.IsForcedImpassable = function(at) return mask == OWN and at == "closed" end
local year = 1950
function GetYear() return year end
local function thing(class, at, door, made)
	return { class = class, creation_time = made, entrances = door and { { waypoints = { "a", "b" } } } or {}, GetPos = function() return at end, GetSpotPos = function(self, spot) return spot == "b" and door or "open" end }
end
local city = GetInGameInterface
function GetInGameInterface() return {} end
DayNightCycle = DayNightCycle or { forced = {} }
local EMPTY = string.sub(OWN, 1, 24) .. string.rep("\0", 48 * 48 * 4)
for _, case in ipairs{ { "more", 300, 600, true, "LER" }, { "much", 600, 1200, true, "" }, { "all", 1200, 2400, true, "" }, { "game", 300, 600, false, "LER" }, { "game", 300, 600, false, "" } } do
	calls = ""
	same("rule taken", T4RulesSet("ground", case[1]), true)
	same(case[1] .. ", the land is open", mask == EMPTY, case[4])
	same(case[1] .. ", the map's own land", mask == OWN, not case[4])
	same(case[1] .. ", what the engine was told", calls, case[5])
	same(case[1] .. ", kept with the saved game", g_T4RulesData.land, case[4] or nil)
	same(case[1] .. ", house", ask(construction, house), case[2])
	same(case[1] .. ", zoo", ask(construction, zoo), case[3])
	same("house put back", const.PlaceMaxHeightDiversionPer.House, nil)
	same("zoo put back", const.PlaceMaxHeightDiversionPer.Zoo, 600)
	local scripts = setmetatable({}, building_construction)
	same("a script's building keeps the game's rule", ask(scripts, house), 300)
end
-- a save that brings its opened land along is left as it is; one without (the mod is new to it) is opened
T4RulesSet("ground", "all")
calls = ""
g_T4RULES.apply_all()
same("loaded with the land open", calls, "")
g_T4RulesData, mask = false, OWN
g_T4RULES.apply_all()
same("loaded with the land closed", calls .. tostring(mask == EMPTY), "LERtrue")
-- going back to the map's own land: not where something the player built would be cut off
for _, case in ipairs{
	{ "nothing built", {}, nil, false }, { "a house on land that was always open", { thing("House", "open", "open", 5) }, nil, false },
	{ "a house on opened land", { thing("House", "closed", "open", 5) }, nil, true }, { "only its door on opened land", { thing("House", "open", "closed", 5) }, nil, true },
	{ "the map's own building there", { thing("Ruin", "closed", "closed", 0) }, nil, false }, { "a building in the hand", { thing("House", "closed", "closed", false) }, nil, false },
	{ "a building site", {}, { thing("Scaffolding", "closed") }, true },
} do
	T4RulesSet("ground", "more")
	standing, ClassBuildingsLists.Scaffolding, calls = case[2], case[3], ""
	files["open-land.grid"] = "of another map"
	same(case[1] .. ": rule taken", T4RulesSet("ground", "game"), true)
	same(case[1] .. ": the land", mask == (case[4] and EMPTY or OWN), true)
	same(case[1] .. ": what the engine was told", calls, case[4] and "LERLER" or "LER")
	same(case[1] .. ": noted", g_T4RulesData.land_kept, case[4] or nil)
	same(case[1] .. ": slopes are the game's", ask(construction, house), 300)
	calls = ""
	g_T4RULES.apply_all()
	same(case[1] .. ": loaded again", calls, "")
	if case[4] then	-- torn down, and chosen again
		standing, ClassBuildingsLists.Scaffolding = {}, nil
		T4RulesSet("ground", "more") T4RulesSet("ground", "game")
		same(case[1] .. ": torn down, closed again", mask == OWN and g_T4RulesData.land_kept == nil, true)
	end
end
standing = {}
-- the metro from the first year with fewer private cars
g_Classes.MetroStation = {}
for _, case in ipairs{
	{ "1950, none built", 1950, {}, nil, nil }, { "1950, one stands", 1950, { thing("MetroStation", "open", nil, 5) }, nil, true },
	{ "1981", 1981, {}, nil, true }, { "opened by the game before", 1950, {}, true, true },
} do
	year, standing, UnlockedBuildings.MetroStation = case[2], case[3], case[4]
	T4RulesSet("travel", "less")
	same("metro, " .. case[1] .. ": less driving", UnlockedBuildings.MetroStation, true)
	T4RulesSet("travel", "game")
	same("metro, " .. case[1] .. ": as made again", UnlockedBuildings.MetroStation, case[5])
end
year, standing, UnlockedBuildings.MetroStation, HiddenBuildings.MetroStation = 1950, {}, nil, true
T4RulesSet("travel", "less")
same("metro without Modern Times", UnlockedBuildings.MetroStation, nil)
T4RulesSet("travel", "game")
HiddenBuildings.MetroStation = nil
-- no private cars: who may still drive
do
	NeedToCmd = { Work = "GoWork", Food = "GoEat" }
	local asked = ""	-- (as in the game: asking a tourist for what only a citizen has is a mistake that is written down)
	local function who(class, command, car, on_road)
		local citizen = class ~= "Tourist" and class ~= "Avatar"
		local one = { command = command }
		if citizen then one.working_car, one.battle_car = car or false, false end
		one.CheckCar = function() return on_road end
		one.IsKindOf = function(_, k) return k == class or k == "Citizen" and citizen end
		return setmetatable(one, { __index = function(o, key) asked = asked .. " " .. key end })
	end
	for _, case in ipairs{ { "a farmer to work", true, who("Farmer", "GoWork") }, { "a farmer at work", true, who("Farmer", "DoWork") }, { "a trucker with a load", false, who("Teamster", "GoWork", "Truck_02") },
		{ "a trucker to church", true, who("Teamster", "GoEat", "Truck_02") }, { "a banker to work", true, who("Banker", "GoWork", "Car_01") }, { "the fire engine", false, who("Fireman", "GoToFire", "FireTruck") }, { "a policeman to lunch", true, who("Policeman", "GoEat", "PoliceCar") },
		{ "a tourist", true, who("Tourist", "GoSightseeing") }, { "a tourist on the road already", false, who("Tourist", "GoSightseeing", nil, true) }, { "El Presidente", false, who("Avatar", "Idle") }, { "somebody on the road already", false, who("Farmer", "GoEat", nil, true) } } do
		same("private trip, " .. case[1], g_T4RULES.private(case[3]), case[2])
	end
	same("private trips: nobody was asked for what they do not have", asked, "")
	T4RulesSet("travel", "none")
	same("no private cars: the metro is there from the start", UnlockedBuildings.MetroStation, true)
	T4RulesSet("travel", "game")
end
-- a map without a file to go back to, and a file the mod does not understand
T4RulesSet("ground", "game")
files["Maps/Test/impassable.grid"], calls = nil, ""
same("no way back: rule taken", T4RulesSet("ground", "more"), true)
same("no way back: land left alone", calls .. tostring(g_T4RulesData.land), "nil")
T4RulesSet("ground", "game")
files["Maps/Test/impassable.grid"], mask = OWN, "something else, as long as a head"
local before = g_T4RULES.errors
PrintedLines(function() same("strange file: rule refused", T4RulesSet("ground", "more"), false) end)
same("strange file: the rule is the game's again", T4RulesGet("ground"), "game")
same("strange file: land left alone, counted", calls .. (g_T4RULES.errors - before), "1")
g_T4RULES.errors, mask = before, OWN
T4RulesSet("ground", "all")
GameType = "ChallengeOnline"
same("online challenge", ask(construction, house), 300)
GameType = "Sandbox"
construction.breaks = true
local before = g_T4RULES.errors
PrintedLines(function() pcall(construction.GetObstructObjects, construction, {}) end)
same("a failure is counted", g_T4RULES.errors, before + 1)
same("and the number is put back", const.PlaceMaxHeightDiversionPer.House, nil)
construction.breaks = nil
T4RulesSet("ground", "game")
io, GetInGameInterface = real_io, city
same("nothing of ours left in the tool", rawget(construction, "GetObstructObjects"), nil)

-- the grid, and turning with the game's own StepRotate, GetRotationStep and Activate
function GetSpotBeginIndex() return -1 end
radius = 1000
function GetSurfacesRadius() return radius end
for _, case in ipairs{ { "game", 300 }, { "finer", 100 }, { "free", 10 }, { "game", 300 } } do
	T4RulesSet("placing", case[1])
	same(case[1] .. ", grid", construction.snap_grid, case[2])
	same(case[1] .. ", grid of scripts", setmetatable({}, building_construction).snap_grid, 300)
end
do
	local kinds = {
		small = { GetEntity = function() return "x" end, HasMember = function() return false end, IsKindOf = function() return false end },
		large = { GetEntity = function() return "big" end, HasMember = function() return false end, IsKindOf = function() return false end },
		plant = { GetEntity = function() return "x" end, HasMember = function() return true end, rotation_step = 15, IsKindOf = function() return false end },
		turbine = { GetEntity = function() return "x" end, HasMember = function() return false end, IsKindOf = function() return false end, angle_min = 225, angle_max = 315 } }
	GetSurfacesRadius = function(entity) return entity == "big" and 9000 or 1000 end
	editor = { Active = 0 }
	ClampAngle = function(a) return a % 360 + (a < 0 and 360 or 0) end	-- (HGE/gamelib.lua)
	local shown
	local real = { construction.ForEachObject, construction.UpdatePos }
	rawset(construction, "ForEachObject", function(self, f) f{ SetAngle = function(_, a) shown = a end } end)
	rawset(construction, "UpdatePos", function() end)
	local function round(rule, kind, from, steps, count)
		T4RulesSet("turning", rule)
		construction.class, construction.last_angle, construction.angle = kinds[kind], from, from
		local t = {}
		for i = 1, count do
			same(rule .. ", " .. kind .. ": it turned", construction:StepRotate(steps), true)
			t[i] = construction.angle
			same(rule .. ", " .. kind .. ": the model stands at the same angle", shown, construction.angle * 60)
		end
		return table.concat(t, " ")
	end
	same("small, as made", round("game", "small", 0, 1, 9), "45 90 135 180 225 270 315 0 45")
	same("small, half as far", round("double", "small", 0, 1, 17), "22 45 67 90 112 135 157 180 202 225 247 270 292 315 337 0 22")
	same("small, half as far, the other way", round("double", "small", 0, -1, 17), "337 315 292 270 247 225 202 180 157 135 112 90 67 45 22 0 337")
	same("small, several steps at once", round("double", "small", 45, 3, 6), "112 180 247 315 22 90")
	same("small, 5 degrees", round("fine", "small", 340, 1, 6), "345 350 355 0 5 10")
	same("large, as made", round("game", "large", 0, 1, 3), "15 30 45")
	same("large, half as far", round("double", "large", 0, 1, 5), "7 15 22 30 37")
	same("large, 5 degrees", round("fine", "large", 0, -1, 3), "355 350 345")
	same("with a step of its own", round("double", "plant", 0, 1, 4), "7 15 22 30")
	same("the turbine keeps its limits", round("double", "turbine", 270, 1, 4), "292 315 315 315")
	same("the turbine, the other way", round("double", "turbine", 270, -1, 4), "247 225 225 225")
	same("the turbine, as made", round("game", "turbine", 270, 1, 3), "315 315 315")
	-- from every angle a script or an older choice may have left behind
	for from = 0, 359 do
		T4RulesSet("turning", "double")
		construction.class, construction.last_angle, construction.angle = kinds.small, from, from
		construction:StepRotate(1)
		construction:StepRotate(-1)
		local off = abs(construction.angle - from)
		if Min(off, 360 - off) > 12 then same("there and back from " .. from, construction.angle, from) end
	end
	-- picked up again (the game goes down to a multiple of what GetRotationStep says)
	for _, case in ipairs{ { "game", 45 }, { "double", 1 }, { "fine", 1 } } do
		T4RulesSet("turning", case[1])
		same("picked up again, " .. case[1], construction:GetRotationStep(kinds.small), case[2])
	end
	T4RulesSet("turning", "double")
	local scripts = setmetatable({ class = kinds.small, last_angle = 0, ForEachObject = function() end, UpdatePos = function() end }, { __index = building_construction })
	scripts:StepRotate(1)
	same("what scripts place turns as made", scripts.angle, 45)
	kinds.small.IsKindOf = function(_, name) return name == "Flag" end
	construction.class, construction.last_angle, construction.angle = kinds.small, 90, 90
	same("what cannot be turned stays", tostring(construction:StepRotate(1)) .. construction.last_angle, "false90")
	local was = rawget(_G, "GameType")
	for _, kind in ipairs{ "Tutorial", "ChallengeOnline" } do
		GameType = kind
		T4RulesSet("turning", "double") T4RulesSet("placing", "free")
		same(kind .. ": as made", tostring(rawget(construction, "StepRotate")) .. construction.snap_grid, "nil300")
	end
	GameType = was
	T4RulesSet("turning", "double") T4RulesSet("placing", "free")
	rawset(construction, "ForEachObject", nil) rawset(construction, "UpdatePos", nil)
	construction.class, construction.last_angle, construction.angle = nil, 0, 0
end

-- camera shake
local quake = classdefs.DisastersClass
T4RulesSet("shake", "game")
same("as made: shaken", quake:ShakeCamera(15000, 1000), "shaken")
T4RulesSet("shake", "off")
slept = 0
quake:ShakeCamera(15000, 1000)
same("off: not shaken again", #shaken, 1)
same("off: the same time passes", slept, 15000)
same("off: shuttle", CameraShake(1, 2), nil)
T4RulesSet("shake", "game")
same("on again: shuttle", CameraShake(1, 2), 100)
same("shuttle shaken once", shuttle, 1)
-- gentler: the camera sways, a quarter as far and slowly, goes along with the player's own movements, and is back afterwards
do
	local had = { RealTime, GameTime, Sleep, CreateRealTimeThread, rawget(_G, "cameraRTS"), rawget(_G, "IsPaused"), rawget(_G, "sin") }
	local time, begun, at, look, active = 0, false, point(5000, 5000), point(5000, 9000), true
	RealTime = function() return time end
	GameTime = RealTime
	IsPaused = function() return false end
	sin = function(a) a = a % 21600 local up = a < 10800 a = a % 10800 if a > 5400 then a = 10800 - a end return (up and 1 or -1) * a * 4096 / 5400 end	-- (straight lines will do here)
	cameraRTS = { IsActive = function() return active end, GetPosLookAt = function() return at, look end, SetCamera = function(a, b) at, look = a, b end }
	CreateRealTimeThread = function(f) begun = f end
	T4RulesSet("shake", "gentle")
	slept = 0
	same("gentler: shuttle", CameraShake(1, 90), 100)
	quake:ShakeCamera(6000, 1000)
	same("gentler: the game's own is not used, the same time passes", #shaken .. " " .. slept, "1 6000")
	local far, step, frames, before = 0, 0, 0, at
	Sleep = function(t)
		time, frames = time + 16, frames + 1
		if frames == 100 then at, look = at + point(700, 0), look + point(700, 0) before = before + point(700, 0) end	-- (the player moves the view)
		far = Max(far, abs(at:x() - (frames < 100 and 5000 or 5700)))
		step = Max(step, abs(at:x() - before:x()))
		before = at
		if frames > 2000 then error("goes on for ever") end
	end
	begun()
	same("gentler: how far, " .. far, far <= 250 and far >= 200, true)
	same("gentler: how much in a frame, " .. step, step <= 25 and step > 5, true)
	same("gentler: afterwards the view is where the player left it", at:x() .. " " .. at:y() .. " " .. look:x() .. " " .. look:y(), "5700 5000 5700 9000")
	same("gentler: over", g_T4RULES.swaying, false)
	-- a film takes the camera in the middle: hands off
	quake:ShakeCamera(6000, 1000)
	frames = 0
	Sleep = function() time, frames = time + 16, frames + 1 if frames == 50 then active, at, look = false, point(1, 1), point(2, 2) end if frames > 2000 then error("goes on for ever") end end
	begun()
	same("gentler: a film has the camera to itself", at:x() .. " " .. look:x() .. " " .. tostring(g_T4RULES.swaying), "1 2 false")
	-- first person feels it, and the camera in the air is left alone
	local felt
	g_T4WALK = { state = true, shake = function(time, force, gentle) felt = time .. " " .. force .. " " .. tostring(gentle) end }
	Sleep = had[3]
	slept, begun = 0, false
	quake:ShakeCamera(6000, 1000)
	same("first person: gentler", felt .. " " .. slept .. " " .. tostring(begun), "6000 1000 true 6000 false")
	T4RulesSet("shake", "game") quake:ShakeCamera(500)
	same("first person: as the game has it", felt .. " " .. #shaken, "500 1000 false 1")
	felt = nil T4RulesSet("shake", "off") quake:ShakeCamera(500)
	same("first person: off", felt, nil)
	g_T4WALK = nil
	T4RulesSet("shake", "game")
	RealTime, GameTime, Sleep, CreateRealTimeThread, cameraRTS, IsPaused, sin = had[1], had[2], had[3], had[4], had[5], had[6], had[7]
end

-- lightning
for _, case in ipairs{ { "off", 0 }, { "glow", 0, true }, { "full", 100 }, { "glow", 0, true }, { "soft", 30 } } do
	T4RulesSet("flash", case[1])
	same("flash " .. case[1], g_T4GFX.lightning_flash, case[2])
	same("glow with " .. case[1], g_T4GFX.lightning_glow, case[3] or false)
end
g_T4GFX.start_glow = nil
T4RulesSet("flash", "glow")
same("glow asked of an older graphics file: no flashes", g_T4GFX.lightning_flash .. tostring(g_T4GFX.lightning_glow), "0false")
g_T4GFX.start_glow = function() end
T4RulesSet("flash", "soft")

-- messages: the game's own window, one message, counted in its own seconds
local function seconds(share, waiting)
	T4RulesSet("messages", share)
	local dlg = setmetatable({ notifications = { { id = "note", time = 0 } }, displayed = { { Update = function() end } }, waiting = {}, max_notes = 1, min_time = 10000, max_time = 20000, UpdateIntervalRT = 1000 }, { __index = classdefs.OnScreenNotesDlg })
	for i = 1, waiting do dlg.waiting[i] = { id = "note" } end
	OnScreenNotifications = { note = {} }
	local gone = false
	dlg.RemoveNote = function(self, i) gone = true table.remove(self.notifications, i) table.remove(self.displayed, i) end
	dlg.RealAddNote = function() end
	dlg.LayoutNotes = function() end
	for s = 1, 100 do dlg:Update() if gone then return s end end
end
same("message, normal", seconds(100, 0), 20)
same("message, twice", seconds(200, 0), 40)
same("message, three times", seconds(300, 0), 60)
same("one waiting, normal", seconds(100, 1), 10)
same("one waiting, three times", seconds(300, 1), 30)
same("a queue of five, three times: the game's pace", seconds(300, 5), 10)
T4RulesSet("messages", 100)
same("errors from the message window", g_T4RULES.errors, before + 1)
same("choices written each time", saves, g_T4RULES.changes)

-- every rule has a group that exists, a step for the game's own way, and texts
T4RulesSet("shake", "gentle")
local groups = {}
for _, g in ipairs(g_T4RULES.groups) do groups[g[1]] = 0 end
same("no page of their own for time and weather", groups.weather, nil)
groups.weather = 0	-- (the second column of the Visuals page)
for _, r in ipairs(g_T4RULES.rules) do
	same(r.id .. ": its group", groups[r.group] ~= nil, true)
	groups[r.group] = (groups[r.group] or 0) + 1
	same(r.id .. ": name and text", type(r.name) .. type(r.text), "stringstring")
	local own = r.orig == nil
	for _, step in ipairs(r.steps) do own = own or step[1] == r.orig end
	same(r.id .. ": the game's own step", own, true)
	same(r.id .. ": at the standard", T4RulesGet(r.id), g_T4RULES.standard(r))
	same(r.id .. ": the standard is one of its steps", (function() for _, step in ipairs(r.steps) do if step[1] == g_T4RULES.standard(r) then return true end end end)(), true)
end
-- wording: "Default" (or 100%, or a fix that is "Off") is how the game shipped, and nothing else is called that; texts are short
for _, r in ipairs(g_T4RULES.rules) do
	local shipped = r.orig
	if shipped == nil then shipped = r.steps[1][1] end
	for _, step in ipairs(r.steps) do
		local label = step[2]
		local plain = label == "100%" and r.id ~= "nightfall" and r.id ~= "couples" or string.sub(label, 1, 7) == "Default" or r.group == "fixes" and label == "Off" or r.id == "soundtrack" and label == "All songs" or (r.id == "shade" or r.id == "nights" or r.id == "sharp" or r.id == "lamps" or r.id == "touch") and label == "Off" or r.id == "nightfall" and label == "0%" or r.id == "lampstrength" and label == "Medium" or r.id == "lampdetail" and label == "High" or r.id == "paint" and label == "Off"	-- (Off to Very high)
		if #r.steps > 2 or label == "Default" then same(r.id .. ": '" .. label .. "' is the shipped step or is not", plain, step[1] == shipped) end
		same(r.id .. ": '" .. label .. "' fits its list", #label <= 16, true)
		local text = r.note and r.note(step[1]) or r.text
		same(r.id .. ": a short text for '" .. label .. "'", #text <= 105, true)
	end
	if #r.steps == 2 then same(r.id .. ": two choices are On, Off or Default", ({ OnOff = 1, OffOn = 1, DefaultOn = 1, DefaultOff = 1, HighLow = 1 })[r.steps[1][2] .. r.steps[2][2]], 1) end
	if r.group == "fixes" then same(r.id .. ": on or off", r.steps[1][2] .. r.steps[2][2] .. #r.steps, "OnOff2") end
end
local TIGHT = { rules = true, economy = true, building = true, scaling = true, comfort = true }	-- (rows of 46, Game Rules 44, those with two lines of text 66; others 78)
for id, n in pairs(groups) do
	local high = 0
	for _, r in ipairs(g_T4RULES.rules) do if r.group == id then high = high + (not TIGHT[id] and 78 or r.two_lines and 66 or id == "scaling" and 44 or 46) end end
	same("every group fits on one page: " .. id, id == "graphics" and n <= 16 or id == "weather" and n <= 8 or TIGHT[id] and high <= 490 or n <= 6, true)
	same("no group is nearly empty: " .. id, n >= 5 or n == 0 or id == "music", true)
end
for _, r in ipairs(g_T4RULES.rules) do	-- in a tight row there is room for one line
	if TIGHT[r.group] and r.two_lines ~= true then
		for _, step in ipairs(r.steps) do same(r.id .. ": a text for one line", #(r.note and r.note(step[1]) or r.text) <= 78, true) end
	end
end

-- red letters: the window's Refresh, with stand-ins for its controls
do
	local RED, BLUE, INK = 1, 2, RGB(1, 52, 78)
	LinkStaticText = { rollover_color = RED, normal_color = BLUE }
	local function control()
		return setmetatable({ seen = {} }, { __index = function(_, k)
			return function(self, v) if k == "GetPos" then return point(0, 0) end self.seen[k] = v end
		end })
	end
	local win = { group = "economy", links = {}, rows = {}, uses = {}, star = control() }
	for i = 1, #g_T4RULES.groups do win.links[i] = control() end
	for i, r in ipairs(g_T4RULES.rules) do
		win.rows[i] = { rule = r, name = control(), text = control(), list = control() }
		win.rows[i].list.text_control = control()
	end
	local function red()	-- the options whose name and choice are both red; anything half red is reported
		T4RulesList.Refresh(win)
		local t = {}
		for _, row in ipairs(win.rows) do
			local name, normal, choice = row.name.seen.SetTextColor, row.name.seen.SetNormalColor, row.list.text_control.seen.SetTextColor
			if name == RED and normal == RED and choice == RED then t[#t + 1] = row.rule.id
			elseif not (name == BLUE and normal == BLUE and choice == INK) then t[#t + 1] = "half:" .. row.rule.id end
		end
		return table.concat(t, " ")
	end
	same("red letters: none at the start", red(), "")
	T4RulesSet("shake", "off") T4RulesSet("thoughts", "made") T4RulesSet("scene", "morningrain")
	same("red letters: what was changed", red(), "scene sky weather shake thoughts")
	T4RulesSet("shake", "gentle") T4RulesSet("thoughts", "fix") T4RulesSet("scene", "game")
	same("red letters: none again", red(), "")
end

-- presets
local function chosen()
	local t = {}
	for _, r in ipairs(g_T4RULES.rules) do local v = T4RulesGet(r.id) if v ~= g_T4RULES.standard(r) then t[#t + 1] = r.id .. "=" .. tostring(v) end end
	table.sort(t)
	return table.concat(t, " ")
end
local ORIGINAL = "blacks=game bloom=game bugs=made charts=made clear=game dark=100 flash=full headlights=off lamps=off looks=game names=made needpage=made nights=0 oldbuildings=game openroads=made paint=off placing=game rainamount=100 raindrops=original roads=normal score=game shade=0 shake=game sharp=0 social=game thoughts=made traffic=made turning=game"
same("nothing chosen", chosen(), "")
do	-- what a new player starts with that is not the way the game shipped
	local t, options = {}, {}
	for _, r in ipairs(g_T4RULES.rules) do
		if g_T4RULES.standard(r) ~= g_T4RULES.shipped(r) then t[#t + 1] = r.id .. "=" .. tostring(g_T4RULES.standard(r)) end
	end
	table.sort(t)
	same("the mod's own picks", table.concat(t, " "), "blacks=108 bloom=30 bugs=fix charts=fix clear=nearer dark=82 flash=soft headlights=on lamps=all looks=vary names=fix needpage=fix nights=128 oldbuildings=keep openroads=fix paint=all placing=free rainamount=50 raindrops=darker roads=bit score=keep shade=100 shake=gentle sharp=1 social=gone thoughts=fix traffic=fix turning=double")
	for _, r in ipairs(g_T4RULES.rules) do
		if (r.group == "rules" or r.group == "economy" or r.group == "weather") and r.id ~= "dark" and r.id ~= "score" and r.id ~= "raindrops" and r.id ~= "rainamount" and r.id ~= "headlights" then same(r.id .. ": the game's rules stay the same", g_T4RULES.standard(r), g_T4RULES.shipped(r)) end
	end
	g_T4GFX.card_level = function() return "Medium" end
	same("a phone's chip: the two effects wait", T4RulesGet("shade") .. " " .. T4RulesGet("sharp") .. " " .. T4RulesGet("nights"), "0 0 128")
	g_T4GFX.card_level = function() return "Ultra" end
	same("a real card: they are on", T4RulesGet("shade") .. " " .. T4RulesGet("sharp"), "100 1")
	g_T4GFX.card_level = function() error("no engine") end
	same("nobody knows the card: on", T4RulesGet("shade") .. " " .. T4RulesGet("sharp"), "100 1")
	g_T4GFX.card_level = nil
end
same("standard in use", T4RulesPresetInUse("standard"), true)
T4RulesSet("haze", 50)
-- ready-made weather: every one sets its three parts and is recognized again
for _, r in ipairs(g_T4RULES.rules) do
	if r.id == "scene" then
		for i, step in ipairs(r.steps) do
			local id = step[1]
			if id ~= "own" then
				same("weather " .. id, T4RulesSet("scene", id), true)
				same("weather " .. id .. ": in force", T4RulesGet("scene"), id)
				local scene = g_T4RULES.scenes[id] or { sky = "game", weather = "game", rainshow = "both" }
				same("weather " .. id .. ": its parts", T4RulesGet("sky") .. T4RulesGet("weather") .. T4RulesGet("rainshow"), scene.sky .. scene.weather .. scene.rainshow)
				same("weather " .. id .. ": a text of its own", id == "game" or type(r.note(id)) == "string" and #r.note(id) < 90, true)
			end
			same("weather " .. id .. ": short enough for its list", #step[2] <= 16, true)
		end
		same("no text of its own for the first", r.note("game"), nil)
	end
end
T4RulesSet("scene", "morningrain")
same("nothing stored under the preset's own name", DeveloperStorage.T4Rules.scene, nil)
T4RulesSet("rain", "storm")
same("the word of older versions: a storm", T4RulesGet("weather") .. T4RulesGet("scene"), "stormown")
T4RulesSet("rain", "game")
same("and none", T4RulesGet("weather"), "game")
T4RulesSet("scene", "nightrain")
T4RulesSet("rainshow", "picture")
same("a mix of one's own", T4RulesGet("scene"), "own")
same("picking that changes nothing", tostring(T4RulesSet("scene", "own")) .. T4RulesGet("sky") .. T4RulesGet("rainshow"), "trueh0picture")
T4RulesSet("scene", "morningrain")
T4RulesPreset("cozy")
same("Cozy leaves the weather alone", T4RulesGet("scene"), "morningrain")
T4RulesBefore()
T4RulesPreset("standard")
same("Standard takes it back", T4RulesGet("scene"), "game")
T4RulesBefore()
same("put back what I had: the weather too", T4RulesGet("scene") .. T4RulesGet("weather"), "morningrainrain")
T4RulesSet("scene", "game")
same("Cozy", T4RulesPreset("cozy") ~= false and T4RulesPresetInUse("cozy"), true)
same("Cozy leaves the picture alone", T4RulesGet("haze"), 50)
for id, v in pairs{ looks = "color", soundtrack = "chill", flash = "glow", disasters = "off", god = "on", travel = "less", traffic = "fix" } do same("Cozy: " .. id, T4RulesGet(id), v) end
same("Cozy: two songs less", #Playlists.AllTracks, 11)
T4RulesBefore()
same("put back what I had", chosen(), "haze=50")
same("all songs again", #Playlists.AllTracks, 13)
T4RulesPreset("original")
same("Original Game", chosen(), ORIGINAL)
same("Original Game: jams as made", g_T4TRAFFIC.keep_junctions_clear or g_T4TRAFFIC.avoid_jams or g_T4TRAFFIC.walk_past_queues, false)
same("Original Game: lightning as made", tostring(g_T4GFX.lightning_flash) .. tostring(g_T4GFX.lightning_every), "100false")
T4RulesPreset("standard")
same("Standard", chosen(), "")
same("Standard: the fixes have their own values again", g_T4TRAFFIC.walk_past_queues .. " " .. g_T4ROADS.side_slope .. " " .. g_T4GFX.lightning_every, "20 1 40")

-- ambient occlusion goes to t4gfx.lua
local shade_calls = 0
g_T4GFX.apply_shade = function() shade_calls = shade_calls + 1 end
local function rule(id) for _, r in ipairs(g_T4RULES.rules) do if r.id == id then return r end end end
T4RulesSet("shade", 170)
same("ambient occlusion: strong", g_T4GFX.shade .. " " .. shade_calls, "170 1")
T4RulesSet("shade", 450)
same("ambient occlusion: very high", g_T4GFX.shade .. " " .. shade_calls, "450 2")
local names = {}
for i, step in ipairs(rule("shade").steps) do names[i] = step[2] .. " " .. step[1] end
same("ambient occlusion: the levels", table.concat(names, ", "), "Off 0, Low 100, Medium 170, High 280, Very high 450")
T4RulesSet("shade", 0)
same("ambient occlusion: off", g_T4GFX.shade .. " " .. shade_calls, "0 3")
same("ambient occlusion: its text", rule("shade").note(0), nil)
g_T4GFX.max_in_use = true
same("ambient occlusion: a word about Max", string.find(rule("shade").note(0), "Max", 1, true) ~= nil and rule("shade").note(100) == nil, true)
g_T4GFX.max_in_use = nil
-- sharpening goes to t4gfx.lua, too
local sharp_calls, had_bias = 0, hr.MipmapLodBias
g_T4GFX.apply_sharp = function() sharp_calls = sharp_calls + 1 end
for i, v in ipairs{ 1, 2, 3, 0 } do
	T4RulesSet("sharp", v)
	same("sharpening " .. v, g_T4GFX.sharpen .. " " .. sharp_calls, v .. " " .. i)
end
same("sharpening: the size of textures is left alone", hr.MipmapLodBias, had_bias)
for old, new in pairs{ [-1000] = 2, [-2000] = 3, [1000] = 1, [-500] = 1 } do
	DeveloperStorage.T4Rules.sharp = old
	same("a sharpness from an older version, " .. old, T4RulesGet("sharp"), new)
end
DeveloperStorage.T4Rules.sharp = nil

-- the steps: the standard first, then from low to high
for _, r in ipairs(g_T4RULES.rules) do
	local last
	for i = 2, #r.steps do
		local v = r.steps[i][1]
		local percent = tonumber((string.gsub(string.gsub(r.steps[i][2], "%%$", ""), "x$", "")))
		if percent and not ({ upkeep = 1, cost = 1, blueprint = 1, pollution = 1, haze = 1 })[r.id] then
			same(r.id .. ": " .. r.steps[i][2] .. " comes after what is less", last == nil or last < percent, true)
			last = percent
		end
	end
end
local function labels(id) local t = {} for i, s in ipairs(rule(id).steps) do t[i] = s[2] end return table.concat(t, " ") end
same("UI brightness's list", labels("uibright"), "Default 60% 70% 80% 90% 110% 120%")
same("UI contrast's list", labels("uicontrast"), "Default 60% 70% 80% 90% 115% 130%")
same("sharpening's list", labels("sharp"), "Off Low Medium High")
same("nights' list", labels("nights"), "Off Low Medium Max")
same("bloom's list", labels("bloom"), "Default Off Low Medium High")

-- the looks: colorful nights and bloom
do
	local class = { pp_bloom_strength = 0, pp_bloom_terrain = 0, pp_bloom_contrast = 0, diffuse_desat = RGB(128, 128, 128) }
	local night = RGB(209, 210, 210)
	local function look(name, t) t.name = name return setmetatable(t, { __index = class }) end
	local looks = { Night = look("Night", { diffuse_desat = night, pp_bloom_strength = 59, pp_bloom_contrast = 41 }),
		Day = look("Day", { pp_bloom_strength = 28, pp_bloom_terrain = 58 }), Rainy = look("Rainy", {}),
		Morning = look("Morning", { pp_bloom_strength = 24, pp_bloom_terrain = 30, pp_bloom_contrast = 70 }),
		Lightning = look("Lightning", { pp_bloom_strength = 56, pp_bloom_terrain = 100, pp_bloom_contrast = 10 }) }
	local function own()	-- the numbers stored in the looks themselves
		local t = {}
		for _, n in ipairs{ "Day", "Lightning", "Morning", "Night", "Rainy" } do
			local l = looks[n]
			t[#t + 1] = tostring(rawget(l, "pp_bloom_strength")) .. "," .. tostring(rawget(l, "pp_bloom_terrain")) .. "," .. tostring(rawget(l, "pp_bloom_contrast")) .. "," .. tostring(rawget(l, "diffuse_desat"))
		end
		return table.concat(t, " ")
	end
	local before, had_data, had_manager = own(), DataInstances, LightmodelManager
	DataInstances = { Lightmodel = looks }
	local again = 0
	T4RulesSet("nights", 0) T4RulesSet("bloom", "game")
	LightmodelManager = { threads = { 1 }, base_lm = looks.Rainy, ForceUpdate = function() again = again + 1 end }
	g_T4RULES.nights_on = nil	-- (as in a game that starts with it off)
	T4RulesSet("nights", 0)
	same("nothing chosen: no look is touched", own() .. again, before .. "0")
	for _, case in ipairs{ { 188, 188 }, { 168, 168 }, { 128, 128 }, { 188, 188 } } do
		T4RulesSet("nights", case[1])
		same("nights " .. case[1], looks.Night.diffuse_desat, RGB(case[2], case[2], case[2]))
		same("nights " .. case[1] .. ": the day stays", rawget(looks.Day, "diffuse_desat"), nil)
	end
	same("the light is asked for each time", again, 4)
	T4RulesSet("nights", 0)
	same("nights Off: as it was", own(), before)
	-- night darkness: the night's outside light only, and all of it back again
	looks.Night.sun_color, looks.Night.sky_color = RGB(112, 126, 127), RGB(60, 62, 64)
	local sun, sky = looks.Night.sun_color, looks.Night.sky_color
	for _, case in ipairs{ { 91, RGB(95, 107, 107), RGB(93, 96, 99) }, { 82, RGB(78, 88, 88), RGB(90, 93, 96) }, { 75, RGB(50, 56, 57), RGB(86, 89, 92) }, { 78, RGB(60, 68, 68), RGB(88, 91, 94) } } do
		T4RulesSet("dark", case[1])
		same("night darkness " .. case[1] .. ": moonlight, counted from the game's own", looks.Night.sun_color, case[2])
		same("night darkness " .. case[1] .. ": sky light", looks.Night.sky_color, case[3])
		same("night darkness " .. case[1] .. ": the day stays", rawget(looks.Day, "sun_color"), nil)
	end
	T4RulesSet("dark", 100)
	same("night darkness Default: as it was", looks.Night.sun_color .. " " .. looks.Night.sky_color, sun .. " " .. sky)
	-- no fog and no night haze: the mod never adds to the game's own (taken out 2026-12-29: it greyed the blacks)
	for _, id in ipairs{ "nighthaze", "fog", "fogdepth" } do same("no option " .. id, T4RulesGet(id), nil) end
	same("no mist among the weathers", pcall(T4RulesSet, "weather", "mist") and T4RulesGet("weather") ~= "mist", true)
	T4RulesSet("weather", "game")
	local function bloom(l) return l.pp_bloom_strength .. " " .. l.pp_bloom_terrain .. " " .. l.pp_bloom_contrast end
	T4RulesSet("bloom", 60)
	same("bloom Medium by day", bloom(looks.Day), "60 58 0")
	same("bloom Medium in rain, where the game has none", bloom(looks.Rainy), "60 50 0")
	same("bloom Medium in the morning", bloom(looks.Morning), "60 50 28")
	same("bloom Medium: lightning as it was", bloom(looks.Lightning), "56 100 10")
	T4RulesSet("bloom", 100)
	same("bloom High at night", bloom(looks.Night), "100 50 28")
	T4RulesSet("bloom", 0)
	same("bloom Off", bloom(looks.Day) .. " / " .. bloom(looks.Rainy) .. " / " .. bloom(looks.Lightning) .. " / " .. bloom(looks.Morning), "0 58 0 / 0 0 0 / 0 100 10 / 0 30 70")
	T4RulesSet("bloom", "game")
	same("bloom Default: as it was", own(), before)
	-- a loaded city is lit by a copy of its look: the look itself goes back in its place
	local copy = setmetatable({ name = "Night", diffuse_desat = night }, { __index = class })
	LightmodelManager.base_lm = copy
	T4RulesSet("nights", 128)
	same("a loaded city: the choice reaches it", LightmodelManager.base_lm == looks.Night, true)
	T4RulesSet("nights", 0)
	local had_ui, had_open = rawget(_G, "GetInGameInterface"), rawget(_G, "OpenDialog")
	GetInGameInterface = function() end	-- (the game's own message window listens, too)
	OpenDialog = function() return setmetatable({}, { __index = function() return function() end end }) end
	LightmodelManager.base_lm = copy
	Msg("LoadGame")
	same("a loaded city, nothing chosen: still the look itself", LightmodelManager.base_lm == looks.Night, true)
	local other = { name = "Somebody else's" }
	LightmodelManager.base_lm = other
	Msg("LoadGame")
	same("a look nobody knows is left alone", LightmodelManager.base_lm == other, true)
	GetInGameInterface, OpenDialog = had_ui, had_open
	DataInstances, LightmodelManager = had_data, had_manager
end

-- a used cheat says in the save, in the language of whoever used it, what it gave: made again when the city is loaded
do
	local had = { rawget(_G, "GlobalVar"), rawget(_G, "Translate"), rawget(_G, "Translatef"), rawget(_G, "CheatCodes"), rawget(_G, "ActiveCheats"),
		rawget(_G, "UIPlayer"), rawget(_G, "GetModifier"), rawget(_G, "SetModifier"), rawget(_G, "GetInGameInterface"), rawget(_G, "OpenDialog") }
	GlobalVar = function(name, value) rawset(_G, name, value) end
	Translate = function(text) return (string.gsub(string.gsub(text, "^%[%[%d+%]%[", ""), "%]%[.*$", "")) end
	Translatef = function(text, n) return (string.gsub(Translate(text), "%%d1", tostring(n))) end
	GetInGameInterface = function() end
	OpenDialog = function() return setmetatable({}, { __index = function() return function() end end }) end
	local had_demo = rawget(_G, "IsDemo")
	IsDemo = function() return false end
	dofile(GAME .. "CheatCodes.lua")
	IsDemo = had_demo
	local any	-- (a player who takes every call: only the words matter here)
	any = setmetatable({}, { __index = function() return any end, __call = function() end })
	UIPlayer = any
	local had_relations = rawget(_G, "ForeignRelations")
	ForeignRelations = any
	GetModifier, SetModifier = function() return 0 end, function() end
	local counted = 0
	for times = 1, 3 do
		for _, cheat in ipairs(CheatCodes) do
			if string.find(" muchopesos pesosgrande whiskey nowhiskey vodka novodka pachangasi ", " " .. cheat.id .. " ", 1, true) then
				cheat:action()
				local used = ActiveCheats[cheat.id]
				local right = used.descr
				used.descr = "+ 100000 \208\180\208\190\208\187\208\187\208\176\209\128\208\190\208\178"
				Msg("LoadGame")
				same("a loaded city: " .. cheat.id .. " used " .. times .. " times", used.descr, right)
				same("... and still counted", used.num, times)
				counted = counted + 1
			end
		end
	end
	same("every cheat that keeps a line", counted, 21)
	ActiveCheats.speedygonzales, ActiveCheats.muchopesos.num = true, "odd"
	ActiveCheats.muchopesos.descr = "as it was"
	Msg("LoadGame")
	same("a cheat without a line", ActiveCheats.speedygonzales, true)
	same("a count nobody understands: left alone", ActiveCheats.muchopesos.descr, "as it was")
	ForeignRelations = had_relations
	ActiveCheats = nil
	Msg("LoadGame")	-- (no such table: no error)
	for i, name in ipairs{ "GlobalVar", "Translate", "Translatef", "CheatCodes", "ActiveCheats", "UIPlayer", "GetModifier", "SetModifier", "GetInGameInterface", "OpenDialog" } do
		rawset(_G, name, had[i])
	end
end

-- the numbers a rule hands to the game: the game's own table of them (Modifier.lua), with what others have put in it
do
	local had = { rawget(_G, "GetModifier"), rawget(_G, "SetModifier"), rawget(_G, "MigrationBase"), rawget(_G, "GlobalVar"), rawget(_G, "ApplyModifiers") }
	GlobalVar = function(name, value) rawset(_G, name, value) end
	weak_keys_meta = weak_keys_meta or { __mode = "k" }
	dofile(GAME .. "Modifier.lua")
	MigrationBase = 8
	local byid = {}
	for _, r in ipairs(g_T4RULES.rules) do byid[r.id] = r end
	-- rule, where the game keeps its number, and what 1000 of it becomes at each step
	local percent = { blueprint = { "BlueprintCost", "" }, edicts = { "EdictCost", "" }, exports = { "ExportCost", "" }, aid = { "ForeignAid", "" },
		spending = { "TouristSpendingLimit", "All" }, buildtime = { "BuildingPoints", "" }, pollution = { "Pollution", "" } }
	for id, at in pairs(percent) do
		for _, step in ipairs(byid[id].steps) do
			for twice = 1, 2 do byid[id].apply(step[1]) end	-- (every load of a city applies it again)
			same(id .. " at " .. step[2] .. ": 1000 becomes", ApplyModifiers(1000, at[1], at[2]), step[1] * 10)
		end
		byid[id].apply(100)
		same(id .. ": nothing of ours is left", modifiers[at[1]] == nil or modifiers[at[1]][at[2]] == nil, true)
	end
	for _, step in ipairs(byid.newcomers.steps) do
		byid.newcomers.apply(step[1])
		local most = ApplyModifiers(8, "Migration", "")
		same("immigration at " .. step[2] .. ": at most", most, 8 * step[1] / 100)
		same("immigration at " .. step[2] .. ": the game can still draw a number", most >= 1, true)
	end
	byid.newcomers.apply(100)
	for _, step in ipairs(byid.votes.steps) do
		byid.votes.apply(step[1])
		same("election support " .. step[2], GetModifier("AdditionalElectSupport", "") or 0, step[1])
	end
	byid.votes.apply(0)
	for _, others in ipairs{ 0, 50, -40, -100, -150 } do	-- (a difficulty, a trait, an edict)
		SetModifier(others, "RebelAttackInterval", "", "somebody else")
		for _, step in ipairs(byid.rebels.steps) do
			byid.rebels.apply(step[1])
			local want = others > -100 and (100 + others) * 100 / step[1] or Max(100 + others, 0)
			same("time between rebel attacks, " .. step[2] .. " with " .. others, ApplyModifiers(100, "RebelAttackInterval", ""), want)
		end
		byid.rebels.apply(100)
		same("time between rebel attacks is the game's again with " .. others, GetModifier("RebelAttackInterval", "") or 0, others)
	end
	SetModifier(0, "RebelAttackInterval", "", "somebody else")
	same("no number is left behind", next(modifiers), nil)
	for i, name in ipairs{ "GetModifier", "SetModifier", "MigrationBase", "GlobalVar", "ApplyModifiers" } do rawset(_G, name, had[i]) end
end

-- the languages: each has every text of the menus, and nothing is left out
do
	local n = 0
	for lang, words in pairs(g_T4RULES.WORDS) do
		n = n + 1
		g_T4RULES.test_language = lang
		g_T4RULES.ask_language()
		local T, missing = g_T4RULES.T, {}
		local same_word = 0
		local function want(text)
			if text and string.find(text, "%a%a") and T(text) == text then same_word = same_word + 1 missing[#missing + 1] = text end
		end
		for _, r in ipairs(g_T4RULES.rules) do
			if not r.english then
				want(r.name) want(r.text)
				for _, step in ipairs(r.steps) do want(step[2]) if r.note then want(r.note(step[1])) end end
			end
		end
		for _, g in ipairs(g_T4RULES.groups) do want(g[2]) end
		want("Mod Options") want("Undo") want("IN USE") want("USE THIS") want("Now playing:") want("You haven't changed anything.")
		-- words that are the same in both languages (Max, Gamma, Standard ...) are no gap, a sentence is
		local sentences = 0
		for _, t in ipairs(missing) do if string.find(t, "%.$") then sentences = sentences + 1 print(lang, t) end end
		same(lang .. ": every sentence is there", sentences, 0)
		same(lang .. ": only a few words are the same as in English", same_word <= 12, true)
	end
	same("languages", n, 10)
	g_T4RULES.test_language = "Klingon"
	g_T4RULES.ask_language()
	same("a language nobody wrote: English", g_T4RULES.T("Night"), "Night")
	g_T4RULES.test_language = "German"
	g_T4RULES.ask_language()
	same("German", g_T4RULES.T("Night") .. g_T4RULES.T("No such text"), "NachtNo such text")
	g_T4RULES.test_language = nil
	g_T4RULES.ask_language()
	GetLanguage = function() return "Polish" end
	same("asked of the game", g_T4RULES.T("Night"), "Noc")
	GetLanguage = nil
	g_T4RULES.ask_language()
	same("nobody to ask: English", g_T4RULES.T("Night"), "Night")
end

-- brightness, contrast, color and gamma
local graded, errors_before = g_T4RULES.graded, g_T4RULES.errors
local function pair(...) local a, b = graded(...) return a .. " " .. b end
same("default: a look's numbers stay what they are", pair(97, 128, 100, 100), "97 128")
for v = 0, 255 do if pair(v, v, 100, 100) ~= v .. " " .. v then same("default at " .. v, pair(v, v, 100, 100), v .. " " .. v) end end
same("brighter: the power alone", pair(97, 128, 120, 100), "97 179")	-- 511 * 1.2 = 613; (613 - 255) / 2
same("darker", pair(97, 128, 80, 100), "97 77")
same("more contrast: the power up, the gain with it", pair(97, 128, 100, 120), "130 85")	-- 97 * e ^ 0.2933 = 130.1
same("less contrast", pair(97, 128, 100, 80), "62 192")	-- 97 * e ^ -0.4400 = 62.47
same("never over the top", pair(255, 185, 130, 130), "255 185")
same("nor below nothing", pair(0, 0, 70, 130), "0 0")
-- a middling gray stays what it is: (gain * c) ^ power, worked out with logarithms by hand for the numbers above:
-- before 3.031 * 0.0567 -> 45.0%, after 4.063 * 0.0567 with 0.4545 / 0.8333 -> 44.9%
local grey = RGB(97, 97, 97)
local function look() return { fog_density = 200, gain = grey, gamma = RGB(128, 128, 128) } end
local ran = 0
local real_thread = CreateRealTimeThread
CreateRealTimeThread = function(f) ran = ran + 1 f() return false end
WaitNextFrame = function() end
sent = {}
DoSetLightmodel(1, look(), 500)
same("the light goes through untouched", sent[1].gain .. " " .. sent[1].gamma .. " " .. sent[1].fog .. " " .. sent[1].time, grey .. " " .. RGB(128, 128, 128) .. " 200 500")
local forced = 0
LightmodelManager = { threads = { 1 }, ForceUpdate = function() forced = forced + 1 end,
	Stop = function(self) self.threads = {} end, Reset = function(self) self.threads = { 1 } end }
T4RulesSet("bright", 120)
same("in a running city the game sends its light again", forced, 1)
DoSetLightmodel(1, look(), 500)
same("brighter", sent[2].gain .. " " .. sent[2].gamma, grey .. " " .. RGB(179, 179, 179))
T4RulesSet("haze", 50)
-- the pause menu: gray, and the light stands still
local menu = { thread = false, thread_time = 0, transition_time = 600 }
local wizard = classdefs.InGameMainMenuWizard
wizard.SetGrayGameWorld(menu, true)
same("the pause menu: gray", hr.PostProcDecolorize .. tostring(predicates.decolorize) .. #LightmodelManager.threads, "1000true0")
T4RulesSet("contrast", 120)
same("a choice in the pause menu is sent from here, once", #sent .. " " .. sent[3].time .. " " .. sent[3].fog, "3 0 100")
T4RulesSet("bright", 100)
T4RulesSet("contrast", 100)
T4RulesSet("haze", 100)
local last = sent[#sent]
same("and taken back it is the game's light again", last.gain .. " " .. last.gamma .. " " .. last.fog, grey .. " " .. RGB(128, 128, 128) .. " 200")
T4RulesSet("color", 120)
same("color: the menu's gray stays", hr.PostProcDecolorize, 1000)
wizard.SetGrayGameWorld(menu, false)
same("the menu closes: the chosen color", hr.PostProcDecolorize .. tostring(predicates.decolorize) .. #LightmodelManager.threads, "-200true1")
T4RulesSet("color", 0)
same("black and white", hr.PostProcDecolorize, 1000)
T4RulesSet("color", 100)
same("the default: the effect is off", hr.PostProcDecolorize .. tostring(predicates.decolorize), "0false")
wizard.SetGrayGameWorld(menu, true)
wizard.SetGrayGameWorld(menu, false)
same("the menu with nothing chosen: as the game does it", hr.PostProcDecolorize .. tostring(predicates.decolorize), "0false")
-- UI brightness and contrast: t4gfx.lua is handed the numbers and asked to show them
do
	local shown = 0
	g_T4GFX.apply_tone = function() shown = shown + 1 end
	T4RulesSet("uibright", 70)
	T4RulesSet("uicontrast", 130)
	same("UI brightness and contrast", g_T4GFX.ui_bright .. " " .. g_T4GFX.ui_contrast .. " " .. shown, "70 130 2")
	T4RulesSet("uibright", 100)
	T4RulesSet("uicontrast", 100)
	same("UI brightness and contrast: back to the game's", g_T4GFX.ui_bright .. " " .. g_T4GFX.ui_contrast, "100 100")
	g_T4GFX.apply_tone = nil
end
-- day and night skies are told apart by how far down their black is: each has its contrast, and only the day deepens
do
	local function sky(lift, glow) return { fog_density = 200, gain = grey, gamma = RGB(128, 128, 128), lift = lift, pp_bloom_strength = glow } end
	local day, dusk, night = RGB(128, 128, 128), RGB(115, 115, 115), RGB(106, 102, 102)
	local function lit(lift, glow)
		DoSetLightmodel(1, sky(lift, glow), 500)
		local b = sent[#sent]
		return b.gain .. " " .. b.gamma .. " " .. b.lift .. " " .. tostring(b.glow)
	end
	local plain = grey .. " " .. RGB(128, 128, 128)
	T4RulesSet("blacks", 115)	-- (the middle step, so that the numbers below do not hang on the mod's start)
	T4RulesSet("contrast", 120)
	same("day contrast: the day", lit(day, 30), RGB(130, 130, 130) .. " " .. RGB(85, 85, 85) .. " " .. dusk .. " 12")
	same("day contrast: not the night", lit(night, 30), plain .. " " .. night .. " 30")
	T4RulesSet("contrast", 100)
	T4RulesSet("nightcontrast", 120)
	same("night contrast: the night", lit(night, 30), RGB(130, 130, 130) .. " " .. RGB(85, 85, 85) .. " " .. night .. " 30")
	same("night contrast: not the day", lit(day, 30), plain .. " " .. dusk .. " 12")
	T4RulesSet("nightcontrast", 100)
	same("daylight blacks: a sunset has its black there already, and keeps its glow", lit(dusk, 30), plain .. " " .. dusk .. " 30")
	T4RulesSet("blacks", 108)
	same("daylight blacks, deepest", lit(day, 30), plain .. " " .. RGB(108, 108, 108) .. " 0")
	T4RulesSet("blacks", "game")
	same("daylight blacks as shipped", lit(day, 30), plain .. " " .. day .. " 30")
	T4RulesSet("blacks", 108)
end
-- something unforeseen: the light still goes through, and the log says so once
same("nothing failed on the way", tostring(g_T4RULES.grade_failed) .. " " .. (g_T4RULES.errors - errors_before), "nil 0")
T4RulesSet("contrast", 110)
local parts = GetRGB
GetRGB = function() local x return x.y end
local said = PrintedLines(function() DoSetLightmodel(1, look(), 500) DoSetLightmodel(1, look(), 500) end)
same("a failure: the light as the game has it", #said .. " " .. sent[#sent].gain, "1 " .. grey)
GetRGB, g_T4RULES.grade_failed, g_T4RULES.errors = parts, nil, errors_before
T4RulesSet("contrast", 100)
-- Back, pressed while the menu it leaves is still fading: the old fade is ended, or it would switch the light on under
-- the new menu
local ended, made = {}, 0
local real_delete = DeleteThread
IsValidThread = function(t) return t and t ~= "done" or false end
DeleteThread = function(t) if t then ended[#ended + 1] = t end end
CreateRealTimeThread = function() made = made + 1 return "fade " .. made end
local first, second = { thread = false, thread_time = 600, transition_time = 600 }, { thread = false, thread_time = 0, transition_time = 600 }
wizard.SetGrayGameWorld(first, false)
wizard.SetGrayGameWorld(second, true)
same("a new menu ends the fade of the one before", table.concat(ended, ","), "fade 1")
g_T4RULES.gray_thread = "done"
wizard.SetGrayGameWorld({ thread = false, thread_time = 0, transition_time = 600 }, false)
same("a fade that is over is left alone", table.concat(ended, ","), "fade 1")
g_T4RULES.gray_thread, g_T4RULES.gray_menu, DeleteThread = false, false, real_delete
-- the Back button
local steps, visible, open_menu, interface_before, dialog_before, open_before = {}, true, nil, GetInGameInterface, GetDialog, OpenDialog
GetInGameInterface = function() return { IsVisible = function() return visible end } end
GetDialog = function() return open_menu end
OpenDialog = function(name) steps[#steps + 1] = "open " .. name end
local page = { Close = function() steps[#steps + 1] = "close" end }
g_T4RULES.back_to_menu(page)
same("back: the page closes, then the pause menu opens", table.concat(steps, ", "), "close, open InGameMainMenuWizard")
steps, visible = {}, false
g_T4RULES.back_to_menu(page)
same("back during a disaster's film: only closes", table.concat(steps, ", "), "close")
steps, visible, open_menu = {}, true, {}
g_T4RULES.back_to_menu(page)
same("back with a pause menu open: no second one", table.concat(steps, ", "), "close")
steps, open_menu = {}, nil
OpenDialog = function() error("no menu") end
local lines = PrintedLines(function() g_T4RULES.back_to_menu(page) end)
same("back that fails: the page is closed, the log says why", #lines .. table.concat(steps), "1close")
g_T4RULES.errors = errors_before
GetInGameInterface, GetDialog, OpenDialog = interface_before, dialog_before, open_before
CreateRealTimeThread, LightmodelManager = real_thread, nil
for _, id in ipairs{ "bright", "contrast", "nightcontrast", "color", "uibright", "uicontrast" } do
	local r = rule(id)
	same(id .. ": the first step is the game's", r.steps[1][1] .. r.steps[1][2] .. r.group, "100Defaultgraphics")
	for _, step in ipairs(r.steps) do same(id .. " " .. step[1] .. ": short enough for its list", #step[2] <= 16, true) end
	same(id .. ": two lines of text at most", #r.text <= 90, true)
end

-- where the lines of the cheats page go: seven, three and four on the left, ten and nine on the right
local function cheats(two_lines, tall)
	local rows = {}
	for i = 1, 33 do rows[i] = { lines = two_lines[i] or 1, gap = i == 8 or i == 11 or i == 25 } end
	local pages = g_T4RULES.place_cheats(rows, 15, tall)
	local overlap, below, split = 0, 0, 0
	for i = 1, 33 do
		local r, next_row = rows[i], rows[i + 1]
		if next_row and next_row.page == r.page and next_row.column == r.column and next_row.y < r.y + r.height then overlap = overlap + 1 end
		if r.y < 84 or r.y + r.height > 556 or r.height < 22 + (r.lines - 1) * tall then below = below + 1 end
		if r.column == 1 then split = i end
	end
	return pages .. " page, left " .. split .. ", wrong " .. (overlap + below), rows
end
local function lines(t) local l = {} for _, i in ipairs(t) do l[i] = 2 end return l end
same("cheats: every text on one line", (cheats({}, 20)), "1 page, left 14, wrong 0")
same("cheats: the two long ones", (cheats(lines{ 8, 9 }, 20)), "1 page, left 14, wrong 0")
local got, rows = cheats(lines{ 8, 9, 24 }, 20)
same("cheats: one more on the right (Fire went to a second page here)", got, "1 page, left 14, wrong 0")
same("cheats: Fire is on the first page", rows[33].page .. " " .. rows[33].column, "1 2")
same("cheats: three on the right", (cheats(lines{ 8, 9, 15, 16, 24 }, 20)), "1 page, left 15, wrong 0")
local all = {}
for i = 1, 33 do all[i] = 2 end
got, rows = cheats(all, 20)
same("cheats: two lines everywhere (other languages): more pages, nothing lost", string.find(got, "wrong 0", 1, true) ~= nil and rows[33].page == 2, true)

-- the soundtrack
local function songs() local t = {} for i, x in ipairs(Playlists.AllTracks) do t[i] = string.match(x.path, "Track(%d+)%.ogg$") or string.match(x.path, "([^/]+)$") end return table.concat(t, " ") end
T4RulesSet("soundtrack", "chill")
same("chill", songs(), "1 2 3 4 5 6 7 8 9 10 12")
T4RulesSet("soundtrack", "mine")
same("only my own, and there is none: all songs", songs(), "1 2 3 4 5 6 7 8 9 10 11 12 13")
same("only my own, and there is none: the menu says so", string.find(rule("soundtrack").note("mine"), "haven't added any songs", 1, true) ~= nil, true)
own_files = { "b.wav", "a song.ogg", "broken.ogg", "c.mp3" }
T4RulesSet("soundtrack", "all")
same("own files join in, what cannot be read does not", songs(), "1 2 3 4 5 6 7 8 9 10 11 12 13 a song.ogg b.wav")
T4RulesSet("soundtrack", "mine")
same("only my own", songs(), "a song.ogg b.wav")
same("only my own: the menu says so", rule("soundtrack").note("mine"), "Plays only the songs you added.")
same("other soundtracks: the usual text", rule("soundtrack").note("chill"), nil)
own_files = {}
T4RulesSet("soundtrack", "all")
same("the game's own list is back", songs(), "1 2 3 4 5 6 7 8 9 10 11 12 13")
same("no more errors", g_T4RULES.errors, before + 1)

-- Touchscreen mode goes by the player's screen: no preset touches it
same("touch: off to begin with", T4RulesGet("touch") .. tostring(touched[#touched]), "offfalse")
T4RulesSet("touch", "on") same("touch: on", touched[#touched], true)
T4RulesPreset("original") T4RulesPreset("standard") same("touch: a preset leaves it", T4RulesGet("touch"), "on")
T4RulesSet("touch", "off") same("touch: off again", touched[#touched], false)
-- building lights: the option says when the brightness has nothing to work on; an old choice (Low, Medium, High) becomes "all"
T4RulesSet("lamps", "off") same("brightness: nothing to light", rule("lampstrength").note("high"), "Building lights are off right now.")
T4RulesSet("lamps", "some") same("brightness: lights are on", rule("lampstrength").note("high"), nil)
DeveloperStorage.T4Rules.lamps = "high" same("lights: an old choice", T4RulesGet("lamps"), "all") T4RulesSet("lamps", "all")
-- fewer lights far away: on until the player says otherwise, handed to t4gfx.lua with the other two, and it says when it has nothing to work on
do
	local got, city = nil, rawget(_G, "GetInGameInterface")
	GetInGameInterface = function() return {} end	-- (a city is being played)
	local function asked(fewer) return T4RulesGet("lamps") .. " " .. T4RulesGet("lampstrength") .. " " .. fewer end
	g_T4GFX.building_lights = function(which, level, fewer) got = which .. " " .. level .. " " .. tostring(fewer) end
	same("light detail: high to begin with", T4RulesGet("lampdetail"), "off") T4RulesSet("lampdetail", "on")
	T4RulesSet("lampdetail", "off") same("fewer lights far away: off", got, asked("off"))
	T4RulesSet("lampdetail", "on") same("fewer lights far away: on", got, asked("on"))
	T4RulesSet("lampstrength", "low") same("fewer lights far away: said with the brightness too", got, asked("on")) T4RulesSet("lampstrength", "high")
	g_T4GFX.many_lamps = 9500 same("fewer lights far away: nothing to say", rule("lampdetail").note("on"), nil)
	g_T4GFX.many_lamps = false same("fewer lights far away: the short list of lights", rule("lampdetail").note("on"), "Needs Setup's game program fix. Without it only nearby buildings are lit.")
	T4RulesSet("lamps", "off") same("fewer lights far away: nothing to light", rule("lampdetail").note("on"), "Building lights are off right now.")
	T4RulesSet("lamps", "all")
	g_T4GFX.many_lamps, g_T4GFX.building_lights, GetInGameInterface = nil, nil, city
end

-- choices of older versions
for old, new in pairs{ Morning = "h8", Day = "h12", Sunset = "h18", Night = "h0" } do
	DeveloperStorage.T4Rules = { sky = old, rain = "always" }
	same("kept from before: " .. old, T4RulesGet("sky") .. T4RulesGet("weather"), new .. "rain")
end
DeveloperStorage.T4Rules = { sky = "Rainy", rain = "storm" }
same("kept from before: rain clouds", T4RulesGet("sky") .. T4RulesGet("weather"), "h12storm")
DeveloperStorage.T4Rules = {}

-- without the graphics part the lightning rule is not offered
g_T4GFX, g_T4TONE = nil, nil	-- (the second is set by t4gfx.lua alone)
PrintedLines(function() Msg("Autorun") end)
same("rules without t4gfx.lua", #g_T4RULES.rules, 67)

-- the pause menu: the order on screen, with the places the game's layout has
do
	local had = { rawget(_G, "utf8"), rawget(_G, "Translate"), rawget(_G, "CheatCodes"), rawget(_G, "T4RulesList"), rawget(_G, "GetInGameInterface") }
	utf8 = { upper = function(t) return string.upper(t) end }
	Translate = function(text) return (string.gsub(string.gsub(text, "^%[%[%d+%]%[", ""), "%]%[.*$", "")) end
	local walked
	SelectionStaticText = { new = function(self, menu)
		local c = { text = "", SetEnabled = function(self, on) self.on = on end, GetPos = function(self) return self.at end, SetPos = function(self, at) self.at = at end, SetText = function(self, t) self.text = t end }
		for _, n in ipairs{ "Size", "DPadFrame", "FontStyle", "TextPrefix", "DisabledColor" } do c["Set" .. n] = function() end end
		menu.list[#menu.list + 1], menu.walk = c, c
		return c
	end }
	local function order(cheats, rules, walk)
		g_T4WALK = walk and { errors = 0, begin_soon = function() walked = true end } or nil
		CheatCodes, T4RulesList = { cheats and {} or nil }, rules and {} or nil
		if not rules then rawset(_G, "T4RulesList", nil) end
		local menu, list = {}, {}
		for i, id in ipairs{ "idRestart", "idSave", "idLoad", "idOptions", "idAchievements", "idQuit", "id7", "id8" } do
			local c = { at = point(0, 100 + 40 * i), text = i <= 6 and string.sub(id, 3) or "" }
			c.GetPos = function(self) return self.at end
			c.SetPos = function(self, at) self.at = at end
			c.SetText = function(self, t) self.text = t end
			c.SetEnabled = function() end
			menu[id], list[i] = c, c
		end
		menu.list, menu.destroy = list, function(self, how) self.destroying = how end
		g_T4RULES.menu_entries(menu)
		table.sort(list, function(a, b) return a.at:y() < b.at:y() end)
		local t = {}
		for i = 1, #list do
			t[i] = list[i].text
			if i > 1 then same("two entries never share a place", list[i].at:y() - list[i - 1].at:y() >= 31, true) end
		end
		return table.concat(t, ", "), menu
	end
	same("pause menu", order(true, true), "Restart, Save, Load, Options, MOD OPTIONS, Achievements, CHEATS, Quit")
	same("pause menu without cheats", order(false, true), "Restart, Save, Load, Options, MOD OPTIONS, Achievements, Quit, ")
	same("pause menu without options", order(true, false), "Restart, Save, Load, Options, Achievements, CHEATS, Quit, ")
	same("pause menu with neither", order(false, false), "Restart, Save, Load, Options, Achievements, Quit, , ")
	local text, menu = order(true, true, true)
	same("pause menu with everything", text, "Restart, Save, Load, Options, MOD OPTIONS, Achievements, CHEATS, FIRST PERSON, Quit")
	same("pause menu: First Person without cheats", (order(false, true, true)), "Restart, Save, Load, Options, MOD OPTIONS, Achievements, FIRST PERSON, Quit, ")
	same("pause menu: First Person alone", (order(false, false, true)), "Restart, Save, Load, Options, Achievements, FIRST PERSON, Quit, , ")
	GetInGameInterface = function() return { IsVisible = function() return true end } end
	menu.walk.OnClick()
	same("pause menu: First Person closes it and begins", tostring(menu.destroying) .. " " .. tostring(walked), "idBack true")
	g_T4WALK, SelectionStaticText = nil, nil
	utf8, Translate, GetInGameInterface = had[1], had[2], had[5]
end
do	-- search
	local function ids(typed) local t = {} for _, r in ipairs(g_T4RULES.search(typed)) do t[#t + 1] = r.id end return t end
	local function has(typed, id) for _, x in ipairs(ids(typed)) do if x == id then return true end end return false end
	same("search: nothing typed, nothing found", #ids("  "), 0)
	same("search: a name, in any case", ids("BUILDING COL")[1], "paint")
	same("search: words in any order", ids("colors building")[1], "paint")
	same("search: a word of the explanation", has("repaint", "paint"), true)
	same("search: a choice", has("apartments", "paint"), true)
	same("search: no such thing", #ids("zzqx"), 0)
	same("search: names come first", ids("edicts")[1] ~= nil, true)
end
do	-- old buildings: the lock is looked past only while the option is on, and the city's list stays as it was
	local had = { rawget(_G, "IsDisabledBuilding"), rawget(_G, "GetCategoryUnlockedBuildings"), rawget(_G, "GetCategoryBuildings"),
		rawget(_G, "LockedBuildings"), rawget(_G, "UnlockedBuildings"), rawget(_G, "HiddenBuildings") }
	LockedBuildings = { Old = "New" }
	UnlockedBuildings, HiddenBuildings = { New = "Old" }, {}
	local slots = { { "Old" }, { "Other" } }
	slots[13] = { "New" }
	GetCategoryBuildings = function() return slots end
	IsDisabledBuilding = function(class) return LockedBuildings[class] and true or false end
	GetCategoryUnlockedBuildings = function() return { slots[13], slots[2] } end
	Msg("Autorun")
	same("old buildings: on to start with", T4RulesGet("oldbuildings"), "keep")
	T4RulesSet("oldbuildings", "game")
	same("old buildings, Default: locked as the game has it", IsDisabledBuilding("Old"), true)
	same("old buildings, Default: the menu as the game has it", GetCategoryUnlockedBuildings("x")[1][1], "New")
	T4RulesSet("oldbuildings", "keep")
	same("old buildings, On: the old one can be built", IsDisabledBuilding("Old"), false)
	same("old buildings, On: the city's own list is as it was", LockedBuildings.Old, "New")
	same("old buildings, On: the menu still opens with the new ones", GetCategoryUnlockedBuildings("x")[1][1], "New")
	IsDisabledBuilding, GetCategoryUnlockedBuildings, GetCategoryBuildings, LockedBuildings, UnlockedBuildings, HiddenBuildings = had[1], had[2], had[3], had[4], had[5], had[6]
	T4RulesSet("oldbuildings", "keep")
end
-- (mod/_t4keep.lua's graphics reset holds the ids of the Graphics page)
dofile("mod/_t4keep.lua")
local page = {}
for _, rule in ipairs(g_T4RULES.rules) do if rule.group == "graphics" then page[#page + 1] = rule.id end end
local held = {}
for _, id in ipairs(g_T4KEEP.graphics) do held[id] = true end
local missed = {}
for _, id in ipairs(page) do if not held[id] then missed[#missed + 1] = id end end
same("the graphics reset covers the Graphics page", table.concat(missed, " "), "")
-- (Game bug fixes: who is looked at as a husband or wife)
local citizen = { SpouseValue = function() return 5 end }
g_T4RULES.bugs.hooks({ Citizen = citizen })
local function offered(a, b) return citizen.SpouseValue({ is_gay = a }, { is_gay = b }) or 0 end
local function pairs_seen() return offered(true, true) .. offered(false, nil) .. offered(true, false) .. offered(nil, true) end
T4RulesSet("bugs", "fix")
same("fixed: gay with gay, straight with straight, never across", pairs_seen(), "5500")
T4RulesSet("bugs", "made")
same("fixes off: the game's own pairing", pairs_seen(), "5555")
report("offline/rules")
