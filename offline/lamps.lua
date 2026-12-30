-- Building lights and building transparency (mod/t4gfx.lua): where the lamps go, which buildings get them, how they come on and go
-- out, that a save never holds one, and what a failure leaves behind; and when a building turns see-through.
dofile("offline/lib.lua")
local P = getmetatable(point(0, 0))
local function root(n) local x = Min(n, 46340) while x * x > n do x = (x + n / x) / 2 end return x end	-- (whole numbers, as in the game)
P.__add = function(a, b) return point(a.X + b.X, a.Y + b.Y, a.Z and b.Z and a.Z + b.Z or a.Z) end
P.__unm = function(a) return point(-a.X, -a.Y) end
function P:Len() local x, y = abs(self.X), abs(self.Y) if x + y == 0 then return 0 end if x == 0 or y == 0 then return x + y end return root(x * x + y * y) end
function P:Dist2D(o) return (self - o):Len() end
local clock, saving, dead = 100000, false, {}
function RealTime() return clock end
function IsGameSaving() return saving end
function IsValid(o) return type(o) == "table" and not dead[o] end
function IsValidThread(t) return t and true or false end
local thread
function CreateRealTimeThread(f) thread = f return f end
terrain = { IsPointInBounds = function() return true end, GetHeight = function() return 1000 end, IsPointUnderWater = function() return false end, GetWaterHeight = function() return 0 end }
const.gofAlwaysRenderable = 1
hr = { EnableDeferredLight = 0, MaxLights = 180 }
EntitySurfaces = { ScafHeight = 1, Build = 2 }
local on_map, placed = {}, 0
local Lamp = {}
Lamp.__index = Lamp
for _, name in ipairs{ "Flags", "Pos", "Shadow", "ShadowRadius", "Specular", "Color", "Intensity", "Radius" } do
	Lamp["Set" .. name] = function(self, v) self[name] = v end
	Lamp["Get" .. name] = function(self) return self[name] end
end
function PlaceObject(class) placed = placed + 1 local l = setmetatable({ class = class }, Lamp) on_map[l] = true return l end
function DoneObject(o) dead[o] = true on_map[o] = nil end
local function lamps_on_map() local n = 0 for _ in pairs(on_map) do n = n + 1 end return n end
function GetObjects() local t = {} for l in pairs(on_map) do t[#t + 1] = l end return t end
local screen = false	-- the "Saving" screen (GetDialog)
function GetDialog(name) return name == "idSaveGameScreen" and screen end
local function save_begins() screen = true Msg("Presave") savegame_saw = lamps_on_map() saving = true end	-- (ExecuteSaveGame, UI/uiSaveGameDlg.lua)
local function save_ends() saving = false Msg("Postsave", true) screen = false end
-- entities: boxes as the engine gives them, three corners each, the height with the third
local shapes = {
	hotel = { point(-2000, 1500, 0), point(2000, -1500, 0), point(-2000, -1500, 3000) },	-- 40 x 30 m, 30 m high
	kiosk = { point(-300, 200, 0), point(300, -200, 0), point(-300, -200, 500) },
	low = { point(-300, 200, 0), point(300, -200, 0), point(-300, -200, 100) },	-- one meter: a terrace
	wings = { point(-2000, 1000, 0), point(0, -1000, 0), point(-2000, -1000, 2000), point(0, 1000, 0), point(2000, -1000, 0), point(0, -1000, 1000) },	-- two blocks side by side
	turned = { point(-1000, 1000, 0), point(1000, 1000, 0), point(0, 0, 1500) },	-- its box stands at 45 degrees
}
-- (the ground of a kind of building, where a test needs one; three corners as well)
local grounds = {}
function GetSurfacesAsBoxes(entity, state, what) if what == 2 then return grounds[entity] end return shapes[entity] end
local tall_as = {}	-- height of the whole thing, where it has no parts
function GetEntityBoundingBox(entity) return tall_as[entity] and { sizez = function() return tall_as[entity] end } or nil end
local function building(class, entity, x, y) return { class = class, GetEntity = function() return entity end, GetState = function() return "idle" end, GetPos = function() return point(x, y) end, GetRelativePoint = function(_, p) return point(x + p.X, y + p.Y) end } end
local function kind(category, of) return { category = category, IsKindOf = function(_, k) return k == of end } end
g_Classes.Airport, g_Classes.Scaffolding, g_Classes.WindTurbine = kind("Tourist Accommodations", "Workplace"), kind(false, "Building"), kind("Infrastructure", "Building")
g_Classes.GarbageDump, g_Classes.MetroStation, g_Classes.Shack = kind("Infrastructure", "Workplace"), kind("Infrastructure", "Building"), kind("Housing", "Home")
g_Classes.Hotel, g_Classes.Pub, g_Classes.Nightclub, g_Classes.Mine, g_Classes.Church = { category = "Tourist Accommodations" }, { category = "Entertainment" }, { category = "Entertainment" }, kind("Farms & Mines", "Workplace"), kind("Human Services", "Workplace")
ClassBuildingsLists = {}
GetInGameInterface = function() return true end
DayNightCycle = { current = "Day", transition_interval = 22500 }
local paused = true	-- (a change of sky in a pause: all lights together, which is what most of the checks here want)
function IsPaused() return paused end
local spot = point(0, 0)
cameraRTS = { GetPosLookAt = function() return point(0, 0, 5000), spot end }
-- what is over the camera: a box of 20 x 20 m, 20 m high, in the middle of the map; and one far off
local rays = 0
IntersectRayWithScafHeight = function(from, to, flags)
	rays = rays + 1
	if flags ~= 77 then error("the flags are gone") end
	if abs(from.X) < 1000 and abs(from.Y) < 1000 and from.Z < 2000 then return "roof", "tower" end
	if abs(from.X - 2100) < 1000 and abs(from.Y) < 1000 and from.Z < 2000 then return "roof", "next" end
end
local plain = IntersectRayWithScafHeight
DefineClass.Light = { fade_distance_min = 20000, fade_distance_max = 23000 }
dofile("mod/t4gfx.lua")
PrintedLines(function() Msg("ClassesGenerate") Msg("ClassesGenerate") Msg("Autorun") end)
local G = g_T4GFX
local L = G.lamps
G.no_map = true	-- (the lamps by themselves; the light map has offline/lightmap.lua)
same("a light is seen from farther away", Light.fade_distance_min .. " " .. Light.fade_distance_max, "60000 70000")

-- where the lamps go
local function inside(entity, x, y)
	local s = shapes[entity]
	for i = 1, #s, 3 do
		local a, b, c = s[i], s[i + 1], s[i + 2]
		local u, v, p = a - c, b - c, point(x, y) - c
		local pu, pv = p.X * u.X + p.Y * u.Y, p.X * v.X + p.Y * v.Y
		if pu > 0 and pv > 0 and pu < u.X * u.X + u.Y * u.Y and pv < v.X * v.X + v.Y * v.Y then return true end
	end
	return false
end
for _, case in ipairs{ { "hotel", 8 }, { "kiosk", 2 }, { "low", 0 }, { "wings", 9 }, { "turned", 4 }, { "none", 0 } } do
	local places = G.lamp_places(case[1], "idle")
	same(case[1] .. ": lamps", #places, case[2])
	same(case[1] .. ": at most eight for one building", #G.spread(places, 8), Min(case[2], 8))
	local few = G.spread(places, 4)
	same(case[1] .. ": at most four when all buildings are lit", #few, Min(case[2], 4))
	for i, p in ipairs(few) do
		for k = 1, i - 1 do same(case[1] .. " " .. i .. ": not next to another", (point(p.x, p.y) - point(few[k].x, few[k].y)):Len() >= 400, true) end
	end
	for i, p in ipairs(places) do
		same(case[1] .. " " .. i .. ": outside the walls", inside(case[1], p.x, p.y), false)
		same(case[1] .. " " .. i .. ": a sensible reach", p.reach >= 700 and p.reach <= 2600, true)
	end
end
local sides = {}
for _, p in ipairs(G.lamp_places("hotel", "idle")) do
	sides[(p.x < -2000 and "left" or p.x > 2000 and "right" or p.y < 0 and "front" or "back")] = true
	same("hotel: near its wall", p.x >= -2400 and p.x <= 2400 and p.y >= -1900 and p.y <= 1900, true)
end
same("hotel: light on all four sides", sides.left and sides.right and sides.front and sides.back, true)
sides = {}
for _, p in ipairs(G.spread(G.lamp_places("hotel", "idle"), 4)) do sides[(p.x < -2000 and "left" or p.x > 2000 and "right" or p.y < 0 and "front" or "back")] = true end
same("hotel: with four lamps still light on both long sides", sides.front and sides.back, true)

-- higher up at a tall building: one ring for each height of an apartment, fading upward, and past the middle of a thin tower
local function box(w, d, h) return { x = -w / 2, y = -d / 2, ux = w, uy = 0, vx = 0, vy = d, u = w, v = d, h = h } end
for _, case in ipairs{ { "an apartment", box(1500, 1500, 1800), 0, 0 }, { "a hotel", box(4000, 3000, 3000), 4, 1 }, { "a statue", box(1800, 1800, 4000), 4, 2 }, { "a wheel", box(5000, 1500, 5200), 8, 2 },
	{ "a needle", box(2600, 2600, 10200), 10, 5 }, { "the tallest", box(3000, 3000, 24900), 10, 5 } } do
	local places, rings, highest, first, last, far = G.tower_places({ case[2] }, 12), {}, 0
	local n = 0
	for _, one in ipairs(places) do
		if not rings[one.up] then rings[one.up] = true n = n + 1 end
		highest = Max(highest, one.up)
		first, last = first or one, one
		if one.reach < point(one.x, one.y):Len() * 3 / 2 and one.reach < 6500 then far = true end
	end
	same(case[1] .. ": lamps higher up, rings", #places .. " " .. n, case[3] .. " " .. case[4])
	same(case[1] .. ": below its top, lit past the middle", highest < case[2].h and not far, true)
	if n > 1 then same(case[1] .. ": weaker toward the top", last.part < first.part and last.part >= 75, true) end
end
same("two parts of one height share the lamps there are", #G.tower_places({ box(1500, 1500, 5400), box(1500, 1500, 5400) }, 8) <= 8, true)
-- open ground: a lamp at each corner, more in the middle of a larger place, never more than allowed
for _, case in ipairs{ { "a pool", 2500, 2500, 4 }, { "a water park", 3600, 5400, 6 }, { "an airport", 15500, 5400, 10 }, { "a kiosk", 1500, 1500, 0 } } do
	local ground = box(case[2], case[3], 0)
	local places, corners, wild = G.ground_places(ground, {}, true, 12), 0, 0
	for _, one in ipairs(places) do
		if abs(one.x) == case[2] / 2 - 250 and abs(one.y) == case[3] / 2 - 250 then corners = corners + 1 end
		if abs(one.x) > case[2] / 2 or abs(one.y) > case[3] / 2 then wild = wild + 1 end
	end
	same(case[1] .. ": corners, outside, enough", corners .. " " .. wild .. " " .. tostring(#places >= case[4] and #places <= 12), (case[4] > 0 and 4 or 0) .. " 0 true")
end
same("a house that fills its ground: no lamps in a yard", #G.ground_places(box(3000, 3000, 0), { box(2800, 2800, 1000) }, false, 12), 0)

-- which buildings, and when
local function tick(n) for i = 1, n or 1 do local soon = G.lamps_tick() clock = clock + (soon and 40 or 250) end end
local hotel, club, mine = building("Hotel", "hotel", 0, 0), building("Nightclub", "kiosk", 5000, 0), building("Mine", "hotel", 3000, 0)
ClassBuildingsLists = { Hotel = { hotel }, Nightclub = { club }, Mine = { mine } }
same("off from the start", L.strength, false)
G.building_lights("off", "medium")
same("off: no thread", thread, nil)
G.building_lights("some", "high")
same("on: a thread", type(thread), "function")
tick(4)
same("by day: no lamps", lamps_on_map(), 0)
same("the engine's switch is on", hr.EnableDeferredLight, 1)
DayNightCycle.current = "Sunset(Island)"
tick(4)
same("at sunset: the hotel and the club, not the mine", lamps_on_map(), 14)
local function strengths()	-- weakest and strongest lamp of ours, without a runway's
	local least, most = 1000000, 0
	for l in pairs(on_map) do least, most = Min(least, l.Intensity), Max(most, l.Intensity) end
	return least, most
end
local function around(name, full)	-- old bulbs: no two alike, but none far from what is set
	local least, most = strengths()
	same(name .. " (" .. least .. " to " .. most .. " of " .. full .. ")", least >= full * 30 / 100 and least < most and most <= Min(full * 135 / 100, 200), true)
end
local first = next(on_map)
same("coming on slowly", first.Intensity > 0 and first.Intensity < 100, true)
tick(30)
local wrong_ones, colors = 0, {}
for l in pairs(on_map) do
	local foot, up = l.Pos.Z >= 800 and l.Pos.Z <= 950, l.Pos.Z >= 2300 and l.Pos.Z <= 2700	-- (no two alike in height)
	if l.class ~= "PointLight" or not foot and not up or l.Shadow or l.Specular or l.Flags ~= 1 then wrong_ones = wrong_ones + 1 end
	colors[l.Color] = true
end
same("half a meter down or halfway up, no shadows", wrong_ones, 0)
around("all the way on", 200)
local n = 0
for _ in pairs(colors) do n = n + 1 end
same("bulbs of more than one shade, the club in its own color", n > 2 and colors[G.lamp_colors.Nightclub], true)
G.building_lights("some", "low")
tick(2)
around("another strength: at once", 70)
same("and no second set of lamps", lamps_on_map(), 14)
DayNightCycle.current = "Morning"
clock = clock + 1000
tick(4)
same("another sky in a pause: dark at once, no waiting", select(2, strengths()), 0)
tick(30)
same("out and gone", lamps_on_map() .. " " .. L.count, "0 0")

-- a save
DayNightCycle.current = "Night"
tick(40)
same("at night", lamps_on_map(), 14)
save_begins()
same("a save holds no lamp", savegame_saw, 0)
tick(10)
same("none while it is written", lamps_on_map(), 0)
saving = false tick(10)
same("none before the game says it is done (a second try may follow)", lamps_on_map(), 0)
save_ends()
tick(1)
same("back after it", lamps_on_map(), 14)
around("back at full strength", 70)
Msg("Presave") clock = clock + 31000 screen = true tick(3)
same("the last word is late, the screen is up: still none", lamps_on_map(), 0)
screen = false tick(3)
same("the last word never comes: back once the screen is gone", lamps_on_map(), 14)

-- all buildings: fewer lamps each, the mine too, no scaffolding; the airport's runway
do
	local before, site, field = ClassBuildingsLists, building("Scaffolding", "hotel", 9000, 0), building("Airport", "hotel", 40000, 0)
	ClassBuildingsLists = { Hotel = { hotel }, Nightclub = { club }, Mine = { mine }, Scaffolding = { site }, WindTurbine = { building("WindTurbine", "kiosk", 9500, 0) }, GarbageDump = { building("GarbageDump", "kiosk", 9900, 0) } }
	local ALL_THREE = 6 + 4 + 2 + 4 + 4 - 1	-- (the hotel is a place to have fun; its wall and the mine's share one lamp)
	G.building_lights("all", "medium")
	same("all: the old set is gone first", lamps_on_map(), 0)
	tick(40)
	same("all: hotel 4, club 2, mine 4, no scaffolding, turbine or dump", lamps_on_map(), ALL_THREE)
	ClassBuildingsLists.MetroStation, ClassBuildingsLists.Shack = { building("MetroStation", "kiosk", 12000, 0) }, { building("Shack", "kiosk", 14000, 0) }
	tick(40)
	same("all: homes and the metro too", lamps_on_map(), ALL_THREE + 4)
	around("all: medium", 130)
	ClassBuildingsLists = { Airport = { field } }
	G.building_lights("some", "medium")
	tick(40)
	same("the airport: eight at the walls, four higher up, sixteen at the runway", lamps_on_map(), 28)
	local high, green, red, y0, y1, xs = 0, 0, 0, 0, 0, {}
	for l in pairs(on_map) do
		if l.Pos.Z == 1500 then
			high = high + 1 same("runway " .. high .. ": even lights, faint", l.Intensity, 52) xs[l.Pos.X - 40000] = true y0, y1 = Min(y0, l.Pos.Y), Max(y1, l.Pos.Y)
			if l.Color == RGB(120, 255, 150) then green = green + 1 same("green where they land", l.Pos.Y, -7000) end
			if l.Color == RGB(255, 90, 80) then red = red + 1 same("red at the end", l.Pos.Y, 7000) end
		end
	end
	same("runway: above the ground, on both sides, the whole way", high .. " " .. tostring(xs[640] and xs[2040]) .. " " .. y0 .. " " .. y1 .. " " .. green .. " " .. red, "16 true -7000 7000 2 2")
	-- With the light map at work only a runway keeps its lamps, so only airports are looked at; when the map gives up,
	-- every building is looked at again and gets its lamps back.
	local works, looked = G.map.works, 0
	local function watched(b) local pos = b.GetPos b.GetPos = function(...) looked = looked + 1 return pos(...) end return b end
	local others = { watched(building("Hotel", "hotel", 0, 0)), watched(building("Nightclub", "kiosk", 3000, 0)), watched(building("Mine", "hotel", 6000, 0)) }
	ClassBuildingsLists = { Airport = { field }, Hotel = { others[1] }, Nightclub = { others[2] }, Mine = { others[3] } }
	G.building_lights("all", "medium")
	tick(40)
	local without_map = lamps_on_map()
	same("no map: the others are looked at and lit", looked > 0 and without_map > 16, true)
	G.map.works = function() return true end
	tick(8)	-- (the first look puts the old lamps out)
	looked = 0
	tick(40)
	same("the map works: only the runway's sixteen lamps", lamps_on_map() .. " " .. L.count, "16 16")
	same("the map works: no other building is looked at", looked, 0)
	local at_runway = 0
	for l in pairs(on_map) do if l.Pos.Z == 1500 then at_runway = at_runway + 1 end end
	same("the map works: all sixteen are at the runway", at_runway, 16)
	G.map.works = function() return false end
	tick(40)
	same("the map gives up: every building has its lamps again", lamps_on_map() .. " " .. tostring(looked > 0), without_map .. " true")
	G.map.works = works
	ClassBuildingsLists = before
	G.building_lights("some", "low")
	tick(60)
	same("back to before", lamps_on_map(), 14)
end

-- a building goes, one lamp goes, a new building comes
dead[hotel] = true
clock = clock + 1000 tick(1)
same("a building that is gone takes its lamps along", lamps_on_map() .. " " .. L.count, "2 2")
DoneObject((next(on_map)))
clock = clock + 1000 tick(2)
same("a lamp that is gone comes again", lamps_on_map() .. " " .. L.count, "2 2")

-- a big city: the number of lamps, the nearest first, moving the camera
local many = {}
for i = 1, 60 do many[i] = building("Pub", "hotel", i * 6000, 0) end
ClassBuildingsLists = { Pub = many }
tick(60)
local most, far = 0, 0
for l in pairs(on_map) do far = Max(far, l.Pos.X) end
same("never more than 160", lamps_on_map(), 156)
same("the nearest ones", far < 19 * 6000, true)
spot = point(360000, 0)
for i = 1, 80 do tick(1) most = Max(most, lamps_on_map()) end
same("never more than 180 while they change places", most <= 180, true)
local near = 1000000
for l in pairs(on_map) do near = Min(near, l.Pos.X) end
same("the camera moved, the lights too", near > 40 * 6000 and lamps_on_map() == 156, true)
-- in first person the lights around the walker count, not the ones under the resting camera
cameraMax = { IsActive = function() return true end, GetPosLookAt = function() return point(3000, 0, 1200), point(5000, 0, 1200) end }
for i = 1, 80 do tick(1) end
far = 0
for l in pairs(on_map) do far = Max(far, l.Pos.X) end
same("first person: the lights around the walker", far < 19 * 6000, true)
cameraMax = { IsActive = function() return false end }
for i = 1, 80 do tick(1) end
near = 1000000
for l in pairs(on_map) do near = Min(near, l.Pos.X) end
same("and back", near > 40 * 6000, true)
spot = point(0, 0)

-- two houses side by side: the nearer they stand, the weaker the lamps between them; and one goes out
do	-- the one rule for every lamp
	local house = { class = "Pub", GetPos = function() return point(0, 0) end }
	local function mean(gap, class)
		house.class = class or "Pub"
		local reach, power = 0, 0
		for i = 1, 97 do
			local r, p = G.shaped(house, { reach = 2000, gap = gap }, point(i * 100, 700))
			reach, power = reach + r, power + p
		end
		return reach / 97, power / 97
	end
	local far, strong = mean(2000)
	local close, weak = mean(300)
	same("lamps far apart throw wider and a little stronger", far > close * 13 / 10 and strong > weak * 11 / 10, true)
	local row = { { x = 0, y = 0 }, { x = 700, y = 0 }, { x = 2500, y = 0 }, { x = 700, y = 100, up = 3000 } }
	G.measure(row)
	same("how far each lamp is from the next at its height", table.concat({ row[1].gap, row[2].gap, row[3].gap, row[4].gap }, " "), "700 700 1800 100000")
	same("a lamp placed by hand is left as it is", G.shaped(house, { reach = 1234, fixed = true }, point(0, 0)), 1234)
end
do
	local function pair_at(x)
		ClassBuildingsLists = { Pub = { building("Pub", "hotel", 0, 0), building("Pub", "hotel", x, 0) } }
		tick(60)
		local between, outer = 0, 0
		for l in pairs(on_map) do
			if l.Pos.Z <= 950 and l.Pos.X > 2000 and l.Pos.X < 2500 then between = Max(between, l.Intensity) end
			outer = Max(outer, l.Intensity)
		end
		return between, outer, lamps_on_map()
	end
	local far, _, n = pair_at(9000)
	local near, outer = pair_at(5800)
	same("far apart: all lamps", n, 24)
	same("a narrow street: weaker lamps in it, not on the other side", near > 0 and near < far * 9 / 10 and outer > near, true)
	local _, _, one_gap = pair_at(4500)
	same("a gap of five meters: one row of lamps for both", one_gap < 24, true)
	dead[ClassBuildingsLists.Pub[1]] = true
	table.remove(ClassBuildingsLists.Pub, 1)
	tick(60)
	same("the neighbor is torn down: all twelve again", lamps_on_map(), 12)
	ClassBuildingsLists = { Pub = many }
	tick(80)
end

-- dusk and dawn: the lights of the whole town come up as the sun goes down, and go down as it comes up
do
	local time, old_time, old_random, seed = 0, GameTime, AsyncRand, 7
	GameTime = function() return time end
	AsyncRand = function(n) seed = (seed * 173 + 41) % 9973 return seed * n / 9973 end
	paused = false
	local town = {}
	for i = 1, 13 do town[i] = building("Pub", "hotel", i * 5800, 0) end
	ClassBuildingsLists = { Pub = town }
	local function go(ms) for i = 1, ms / 100 do G.lamps_tick() clock = clock + 100 time = time + 100 end end
	local function lit()	-- how many buildings have light, and how many of them are all the way on
		local some, whole = 0, 0
		for _, e in pairs(L.lit) do if e.shown > 0 then some = some + 1 end if e.shown == L.strength then whole = whole + 1 end end
		return some, whole
	end
	local function levels()	-- the weakest and the strongest building, in percent of full light
		local least, most = 100, 0
		for _, e in pairs(L.lit) do local n = e.shown * 100 / L.strength least, most = Min(least, n), Max(most, n) end
		return least, most
	end
	DayNightCycle.current = "Day" clock = clock + 10000 go(4000)
	same("dusk: none by day", lamps_on_map(), 0)
	DayNightCycle.current = "Sunset" go(1200)
	same("dusk: all lamps are in their places at once", lamps_on_map() > 100, true)
	same("dusk: hardly any light yet", select(2, levels()) <= 8, true)
	local steps, last, jump, back, apart = {}, select(2, levels()), 0, 0, 0
	for i = 1, 230 do
		go(100)
		local least, most = levels()
		if least > most then least = most end
		jump, back, apart = Max(jump, most - last), Max(back, last - most), Max(apart, most - least)
		last = most
		if i % 57 == 0 then steps[#steps + 1] = most end
	end
	same("dusk: a quarter more each quarter of the hour (" .. table.concat(steps, " ") .. ")", steps[1] >= 20 and steps[1] <= 40 and steps[2] >= 45 and steps[2] <= 62 and steps[3] >= 70 and steps[3] <= 88, true)
	same("dusk: no jumps", jump <= 2, true)
	same("dusk: never back", back, 0)
	same("dusk: the whole town together", apart, 0)
	go(3000)
	local n, whole = lit()
	same("dusk: all of them on in the end", n .. " " .. whole, "13 13")
	DayNightCycle.current = "Night" go(300) same("night after the sunset: nothing happens", select(2, lit()), 13)
	DayNightCycle.current = "Morning" go(11300)
	n = levels() same("dawn: half way down after half the hour (" .. n .. ")", n >= 44 and n <= 56, true)
	go(24000) same("dawn: all off and gone in the end", lamps_on_map() .. " " .. L.count, "0 0")
	-- a short storm: bright and dark again before the light has gone; it turns from where it is
	DayNightCycle.current = "Sunset" go(26000)
	DayNightCycle.current = "Hurricane" go(9000)
	n = levels() same("a short storm: weaker (" .. n .. ")", n > 50 and n < 70, true)
	DayNightCycle.current = "Sunset" go(200)
	same("a short storm over: no jump", abs(levels() - n) <= 3, true)
	go(26000)
	same("a short storm over: all are on again", select(2, lit()), 13)
	DayNightCycle.current = "Morning" go(26000) DayNightCycle.current = "Sunset" go(900)
	same("the evening after: it starts out dark", select(2, levels()) <= 8, true)
	DayNightCycle.current = "Morning" go(26000)
	-- the camera goes elsewhere during dusk; and time that stands still
	DayNightCycle.current = "Sunset" go(11000)
	G.lamps_tick() n = levels() paused = true
	for i = 1, 100 do G.lamps_tick() clock = clock + 100 end
	same("dusk in a pause: it waits (" .. n .. ")", levels(), n)
	paused = false spot = point(60000, 0) go(14000) spot = point(0, 0)
	same("dusk with another view: all on", select(2, lit()), 13)
	-- the player picks another sky in a pause
	paused = true DayNightCycle.current = "Day" for i = 1, 40 do G.lamps_tick() clock = clock + 100 end
	same("day picked in a pause: all off together", lamps_on_map(), 0)
	DayNightCycle.current = "Night" for i = 1, 40 do G.lamps_tick() clock = clock + 100 end
	same("night picked in a pause: all on together", select(2, lit()), 13)
	-- another city, loaded at night: nothing to wait for
	paused = false DayNightCycle.current = "Day" go(30000) DayNightCycle.current = "Night" clock = clock + 9000 time = 50 go(3500)
	same("loaded at night: all on", select(2, lit()), 13)
	-- cars: every driver at a moment of their own (below: the rest about headlights)
	G.building_lights("off") all_lamps_off = G.all_lamps_off
	GameTime, AsyncRand, paused = old_time, old_random, true
	G.building_lights("some", "medium")
	ClassBuildingsLists = { Pub = many }
	tick(80)
end

-- leaving the city, loading another
GetInGameInterface = function() return false end
tick(1)
same("no city, no lamps", lamps_on_map() .. " " .. L.count, "0 0")
GetInGameInterface = function() return true end
tick(40)
same("lamps again", lamps_on_map(), 156)
local other = PlaceObject("PointLight")	-- a light that is not ours
Msg("LoadGame")
same("a loaded save: ours are cleared away, others stay", lamps_on_map() .. " " .. tostring(on_map[other]), "1 true")
DoneObject(other)

-- off, and failures
tick(40)
G.building_lights("off", "medium")
same("off: gone at once", lamps_on_map() .. " " .. L.count, "0 0")
same("off: the engine's switch is as the game had it", hr.EnableDeferredLight, 0)
local rounds = 0
Sleep = function() rounds = rounds + 1 if rounds > 200 then error("goes on for ever") end end
G.building_lights("some", "medium")
local good = GetSurfacesAsBoxes
terrain.GetHeight = function() error("no ground") end
local out = PrintedLines(thread)
same("three failures and it stops", #out .. " " .. tostring(L.strength) .. " " .. lamps_on_map(), "3 false 0")
out = PrintedLines(function() G.building_lights("some", "high") G.building_lights("all", "high") end)
same("and stays off, said once", #out .. " " .. tostring(L.strength), "1 false")
L.errors, L.told = 0, false
-- headlights: which cars, one beam or two, how they follow, and that nothing is left behind
do
	saving, DayNightCycle.current = false, "Night"
	terrain.GetHeight = function() return 1000 end
	all_lamps_off = G.all_lamps_off all_lamps_off()
	for l in pairs(on_map) do on_map[l] = nil end
	placed = 0
	local H, B = G.heads, G.BEAM
	WaitNextFrame = function() end
	Lamp.SetAxis = function(self, v) self.Axis = v end
	Lamp.SetAngle = function(self, v) self.Angle = v end
	Lamp.SetSpotAngle = function(self, v) self.SpotAngle = v end
	function InvalidPos() return "nowhere" end
	local old_box = GetEntityBoundingBox
	GetEntityBoundingBox = function(entity) if entity == "sedan" then return { minx = function() return -280 end } end return old_box(entity) end
	Rotate = function(p, angle) if angle == 0 then return p end if angle == 5400 then return point(-p.Y, p.X) end return point(-p.X, -p.Y) end	-- (0, 90 and 180 degrees)
	local cars = {}
	local function car(x, y, angle)
		local c = { class = "Car_01", driver = {}, at = point(x, y, 1000), turned = angle or 0 }
		function c:GetPos() return self.at end
		function c:GetVisualPos() return self.at end
		function c:GetVisualAngle() return self.turned end
		function c:GetEntity() return "sedan" end
		cars[#cars + 1] = c
		return c
	end
	local lamps_only = GetObjects
	GetObjects = function(q) if q and q.classes == "RoadVehicle" then return cars end return lamps_only() end
	local eye = point(0, 0, 5000)
	spot = point(0, 0, 1000)
	cameraRTS.GetPosLookAt = function() return eye, spot end
	local near, far = car(1000, 0), car(20000, 0, 5400)
	local parked, away = car(500, 500), car(600, 600)
	parked.driver, away.at = false, "nowhere"
	G.headlights(true)
	local function run(n, ms) for i = 1, n do clock = clock + (ms or 100) G.beams_tick(ms or 100) end end
	run(1)
	same("headlights: only cars somebody drives on the map", (H.lit[near] and 1 or 0) + (H.lit[far] and 2 or 0) + (H.lit[parked] and 4 or 0) + (H.lit[away] and 8 or 0), 3)
	same("headlights: they come on, not at once", H.lit[near].one.Intensity > 0 and H.lit[near].one.Intensity < B.power_two, true)
	run(12)
	local e = H.lit[near]
	same("headlights: a car close by has two beams", e.two and e.two.class, "SpotLight")
	same("headlights: a car far away has one beam", tostring(H.lit[far].two) .. " " .. H.lit[far].one.Intensity .. " " .. H.lit[far].one.SpotAngle, "false " .. B.power .. " " .. B.wide_alone)
	same("headlights: full on", e.one.Intensity .. " " .. e.two.Intensity, B.power_two .. " " .. B.power_two)
	same("headlights: counted right", H.count .. " " .. lamps_on_map(), "3 3")
	-- a car drives toward its own -x: near one goes to the smaller x
	same("headlights: the beams start at the lamps, just behind the end of the bumper", e.one.Pos.X .. " " .. e.two.Pos.X, (1000 - 280 + B.back) .. " " .. (1000 - 280 + B.back))
	same("headlights: one on each side", e.one.Pos.Y + e.two.Pos.Y .. " " .. abs(e.one.Pos.Y - e.two.Pos.Y), "0 " .. 2 * B.apart)
	same("headlights: not from inside the car", B.back > 0 and B.back < 100 and B.back_alone < 100, true)
	same("headlights: over the ground", e.one.Pos.Z .. " " .. e.two.Pos.Z, (1000 + B.up) .. " " .. (1000 + B.up))
	-- (straight down, turned by `down` around the axis, has to give the way the car goes: axis = down x ahead)
	local function points(l) return point(-l.Axis.Y, l.Axis.X) end
	same("headlights: they shine ahead", points(e.one).X .. " " .. points(e.one).Y .. " " .. e.one.Angle, "-4000 0 " .. B.down)
	same("headlights: and so when the car is turned", points(H.lit[far].one).X .. " " .. points(H.lit[far].one).Y, "0 -4000")
	near.at = point(1300, 40, 1010) run(1, 16)
	same("headlights: they go along in the next frame", e.one.Pos.X .. " " .. (e.one.Pos.Y + e.two.Pos.Y) / 2 .. " " .. e.two.Pos.Z, (1300 - 280 + B.back) .. " 40 " .. (1010 + B.up))
	-- from close by to far away and back
	eye = point(0, 0, 30000) run(4)
	same("headlights: two become one slowly", e.split > 0 and e.two and e.two.Intensity < B.power_two and true, true)
	run(14) same("headlights: far away one is left", tostring(e.two) .. " " .. H.count, "false 2")
	eye = point(0, 0, 5000) run(16) same("headlights: close by two again", H.count, 3)
	-- a car that goes into a garage, and one that is gone altogether
	near.at = "nowhere" run(1) same("headlights: none in a garage", tostring(H.lit[near]) .. " " .. H.count, "nil 1")
	dead[far] = true run(1) same("headlights: none without a car", H.count .. " " .. lamps_on_map(), "0 0")
	dead[far] = nil near.at = point(1000, 0, 1000) run(14)
	near.driver = false run(20) same("headlights: they go out when nobody drives", tostring(H.lit[near]), "nil")
	near.driver = {}
	-- many cars: never more than there is room for, the nearest first
	for i = 1, 150 do car(3000 + i * 100, 0) end
	run(20)
	local n, worst = 0, 0
	for c in pairs(H.lit) do n = n + 1 worst = Max(worst, c.at.X) end
	same("headlights: without lamps at buildings at most 120", H.count <= 120 and H.count > 100, true)
	G.building_lights("all", "medium") run(20)
	same("headlights: with them at most 60", H.count <= 60 and H.count > 50, true)
	G.building_lights("off") all_lamps_off()
	same("headlights: room for all of them", hr.MaxLights, 200)
	-- saves, the day, the end
	save_begins() same("headlights: none in a save", savegame_saw .. " " .. H.count, "0 0")
	run(3) same("headlights: none while it is written", H.count, 0)
	save_ends() run(10) same("headlights: back after it", H.count > 0, true)
	DayNightCycle.current = "Day" run(20) same("headlights: none by day", H.count .. " " .. lamps_on_map(), "0 0")
	DayNightCycle.current = "Sunset" run(10) same("headlights: at sunset too", H.count > 0, true)
	local left = PlaceObject("SpotLight") left:SetShadowRadius(B.mark)
	Msg("LoadGame") same("headlights: a load puts out what is left", lamps_on_map() .. " " .. H.count, "0 0")
	run(10) G.headlights(false) same("headlights: off", H.count .. " " .. lamps_on_map() .. " " .. tostring(H.on), "0 0 false")
	-- dusk: one driver after the other
	do
		local time, old_time, old_random, seed = 0, GameTime, AsyncRand, 7
		GameTime = function() return time end
		AsyncRand = function(n) seed = (seed * 173 + 41) % 9973 return seed * n / 9973 end
		DayNightCycle.current = "Day" G.headlights(true) run(20)
		paused, DayNightCycle.current = false, "Sunset"
		local function later(n) for i = 1, n do time = time + 100 run(1) end end
		local function on() local n = 0 for _ in pairs(H.lit) do n = n + 1 end return n end
		later(30) local a = on() later(60) local b = on() later(150) local c = on()
		same("headlights: more and more at dusk (" .. a .. " " .. b .. " " .. c .. ")", a > 0 and a < b and b < c and c > 60, true)
		DayNightCycle.current = "Morning" later(110) b = on() later(140)
		same("headlights: and fewer at dawn (" .. b .. ")", b > 0 and b < c and on() == 0, true)
		GameTime, AsyncRand, paused, DayNightCycle.current = old_time, old_random, true, "Sunset"
		run(100)
		G.headlights(false)
	end
	-- a failure
	G.headlights(true)
	rounds = 0
	local whole = G.beams_tick
	terrain.GetHeight = function() error("no ground") end
	for _, c in ipairs(cars) do if c.at ~= "nowhere" then c.at = point(c.at.X, c.at.Y) end end
	cars[1].GetVisualAngle = function() error("no car") end
	local out = PrintedLines(H.thread)
	same("headlights: three failures and they stop", #out .. " " .. tostring(H.on) .. " " .. lamps_on_map(), "3 false 0")
	GetObjects, GetEntityBoundingBox = lamps_only, old_box
end

-- see-through buildings
local function seen(x, y, z) local at, o = IntersectRayWithScafHeight(point(x, y, z), point(x, y, z + 10000), 77) return o or "clear" end
local function row(how) G.see_through = how return seen(0, 0, 1000) .. " " .. seen(900, 0, 1000) .. " " .. seen(0, 0, 1800) .. " " .. seen(0, 0, 2500) .. " " .. seen(0, 1500, 1000) .. " " .. seen(0, 0, 4000) end
same("wrapped once", IntersectRayWithScafHeight ~= plain and G.ray_wrapper == IntersectRayWithScafHeight, true)
rays = 0
same("default: as the game has it", row("game"), "tower tower tower clear clear clear")
same("and no more questions than the game asks", rays, 6)
same("nearer: only well inside", row("nearer"), "tower clear clear clear clear clear")
same("farther: from outside and above", row("farther"), "tower tower tower tower tower clear")
same("never", row("never"), "clear clear clear clear clear clear")
report("building lights and transparency")
