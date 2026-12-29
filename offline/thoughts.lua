-- What a robber, a prisoner and a person let out have on their mind (mod/t4citizens.lua), on a made-up person.
dofile("offline/lib.lua")
MonthLength, YearLength = 45000, 540000
local month = 200
local later = 0
function GameTime() return month * MonthLength + 1000 + later end
function RealTime() return 0 end
function GetYear() return 1950 + month / 12 end
function IsValid(o) return type(o) == "table" end
function GetLanguage() return "English" end
function GetObjects() return {} end
Names, Nations, ActiveEdicts = {}, {}, {}
Disasters = { active = {} }
WorkplaceList, HomesList = {}, {}
local seed = 0
function AsyncRand(n) seed = (seed * 1103 + 12345) % 1000003 return seed % Max(n or 1, 1) end
local clock = 0
Unit = { GetThought = function() return "the game's own" end, LogThought = function(self, id) self.log = id end,
	OnEnterCar = function(self, car) self.car = car end, OnExitCar = function(self) self.car = nil end, ShouldUseMetro = function() return end }
Citizen = { FindService = function() end }
g_Classes = { Unit = Unit, Citizen = Citizen }
classdefs.Unit, classdefs.Citizen = Unit, Citizen
local people = {}
UIPlayer = { GetCitizens = function() return people end, GetAverageBalanceValue = function() return 50 end, GetBalanceValue = function() return 0 end }
function T4PeopleLately() return 0 end
tips = { data = { { link = "", developer = 0, text = "the game's own" } } }
dofile("mod/t4citizens.lua")
local lines = PrintedLines(function() Msg("ClassesGenerate", classdefs) Msg("Autorun") end)
print(lines[#lines])
local function place(name) return { class = name, display_name = name, customers = {}, tenants = {}, workers = {}, rent = 2, IsKindOf = function() return false end, GetPos = function() return point(1, 1) end, IsWorking = function() return true end } end
local function person(class)
	local c = { class = class, name = "Ana Reyes", age = 30, courage = 3, intelligence = 3, leadership = 3, gender = "Female", happiness = { FoodQuality = 30, HealthCare = 60, CrimeSafety = 60, Overall = 45 }, thoughts = {}, home = place("House"), children = {} }
	c.IsKindOf = function(self, k) return self.class == k or k == "Citizen" or k == "Unit" end
	c.GetSalary = function() return 0 end
	c.HasMember = function(self, k) return self[k] ~= nil end
	c.GetPos = function() return point(1, 1) end
	people[#people + 1] = c
	return setmetatable(c, { __index = Unit })
end
local function keys(c)
	local t, k = T4CitizenTopics(c), {}
	for i = 1, #t do k[t[i].key] = true end
	return k
end
local robber = person("Criminal")
local function speak(topic)
	local said, label = T4CitizenSay(robber, topic)
	same(topic .. " has a label", type(label), "string")
	same(topic .. " has lines", said and #said > 1, true)
	for i = 1, #(said or {}) do same("no blank left in: " .. said[i], string.find(said[i], "{", 1, true), nil) end
	print(topic .. " (" .. tostring(label) .. "): " .. tostring(said and said[1]))
end
for i = 1, 3 do month = month + 1 Msg("NewMonth") end
local k = keys(robber)
same("a robber thinks of it as work", k.crime_work, true)
same("not of prison", k.in_prison, nil)
speak("crime_work")
local prison = place("Prison")
prison.IsKindOf = function(self, k) return k == self.class end
robber.children = { person("Farmer") }	-- (a grown child with a job, whom the free speak of)
robber.children[1].workplace = place("Farm")
same("free: the grown child", keys(robber).proud_parent, true)
local function only(what, want)
	local k, n = keys(robber), 0
	for key in pairs(k) do n = n + 1 same(what .. ": " .. key .. " belongs there", want[key] or false, true) end
	same(what .. ": something to say", n > 0, true)
	return k
end
robber.prison, robber.arrested, robber.spouse = prison, true, { name = "Luz Prado", gender = "Female" }
Msg("NewMonth")
month = month + 1 Msg("NewMonth")
same("on the way: under arrest", only("on the way", { arrested_now = true }).arrested_now, true)
speak("arrested_now")
same("on the way: the diary knows no cell yet", T4CitizenPage(robber).jail, nil)
prison.customers[1], robber.arrested = robber, nil
for i = 1, 15 do month = month + 1 Msg("NewMonth") end
k = keys(robber)
same("inside: in prison", k.in_prison, true)
same("inside: how long", k.h_inside, true)
same("inside: the job there was not", k.h_inside_nowork, true)
same("inside: no crime as work", k.crime_work, nil)
speak("in_prison") speak("h_inside") speak("h_inside_nowork")
only("inside", { in_prison = true, h_inside = true, h_inside_nowork = true })
prison.class = "LaborCamp"
same("in a labor camp", only("camp", { in_camp = true }).in_camp, true)
speak("in_camp")
prison.class = "Prison"
for key in pairs(k) do if string.find(key, "^h_") then same("inside, " .. key .. " belongs there", key == "h_inside" or key == "h_inside_nowork", true) end end
prison.customers, robber.prison, robber.class = {}, nil, "Unemployed"
for i = 1, 4 do month = month + 1 Msg("NewMonth") end
k = keys(robber)
same("out: since when", k.h_free_since, true)
same("out: no work", k.h_free_nowork, true)
same("out: not inside", k.h_inside, nil)
speak("h_free_since") speak("h_free_nowork")
-- the black line, three hundred clicks each
for _, who in ipairs{ "Criminal", "Unemployed" } do
	robber.class = who
	local n = 0
	for i = 1, 300 do T4CitizenClick() local s = T4CitizenMind(robber) if type(s) == "string" and #s > 0 and not string.find(s, "{", 1, true) then n = n + 1 end end
	same(who .. ": every click gives a line", n, 300)
end
same("errors", tostring(g_T4CITIZENS.errors) .. " " .. tostring(g_T4CITIZENS.last_error), "0 nil")
------------------------------------------------------------ time on the road
local driver, walker = person("Farmer"), person("Farmer")
driver.people_group, walker.people_group = "Tropicans", "Tropicans"
driver.workplace, walker.workplace = place("Farm"), place("Farm")
local car = { speed = 0 }
local function drive_for(c, share)	-- a month in which c spends so many hundredths of the time in a car, in two trips
	for trip = 1, 2 do
		later = (trip - 1) * 20000
		c:OnEnterCar(car)
		later = later + MonthLength * share / 200
		c:OnExitCar(car)
	end
	later = 0
	month = month + 1
	Msg("NewMonth")
end
Msg("NewMonth")
drive_for(driver, 40)	-- (the first month is not a whole one and does not count)
for i = 1, 3 do drive_for(driver, 40) end
same("40% of the time in a car, in ten thousandths", T4CitizenPage(driver).rs, 4000)
same("the other one walks", T4CitizenPage(walker).rs, 0)
k = keys(driver)
same("a long road", k.h_road, true)
same("not for the one who walks", keys(walker).h_road, nil)
local said, label = T4CitizenSay(driver, "h_road")
same("its label", label, "On the road ten hours a day")
print(said[1]) print(said[3])
driver.car = car
k = keys(driver)
same("a car that stands alone is not stuck in traffic", k.road_now, nil)
same("nor is it driving", k.road_driving, nil)
do
	local get, pos, count = GetObjects, car.GetPos, CountBuildingsAndScaffs
	car.GetPos = function() return "here" end
	GetObjects = function(what) return what.classes == "RoadVehicle" and { car, { speed = 0 }, { speed = 0 }, { speed = 12 } } or {} end
	CountBuildingsAndScaffs = function() return 0 end
	k = keys(driver)
	same("standing in a line of cars", k.road_now, true)
	same("no metro, no word of it", k.road_metro, nil)
	CountBuildingsAndScaffs = function(class) return class == "MetroStation" and 2 or 0 end
	same("a metro under the line of cars", keys(driver).road_metro, true)
	GetObjects, car.GetPos, CountBuildingsAndScaffs = get, pos, count
end
car.speed = 500
same("driving now", keys(driver).road_driving, true)
driver.car = nil
-- a trip that goes over the end of the month is split between the two
later = MonthLength / 2
driver:OnEnterCar(car)
later, month = 0, month + 1
Msg("NewMonth")
later = MonthLength / 2
driver:OnExitCar(car)
same("over the month's end: half a month is left for the next one", T4CitizenPage(driver).rd, MonthLength / 2)
later = 0
-- a quiet year, then a jam, then a quiet year again
for i = 1, 20 do drive_for(driver, 20) end
k = keys(driver)
same("the same as last year: nothing to say about it", k.h_road_more or k.h_road_less, nil)
for i = 1, 6 do drive_for(driver, 60) end
same("more than last year", keys(driver).h_road_more, true)
for i = 1, 14 do drive_for(driver, 60) end
for i = 1, 6 do drive_for(driver, 15) end
k = keys(driver)
same("less than last year", k.h_road_less, true)
same("not more", k.h_road_more, nil)
same("eighteen months are kept", #select(2, T4CitizenPage(driver)).road, 18)
-- somebody who drives for the job says other things; and who was in a car before the count began is counted from the next month on
driver.working_car = "Truck_02"
k = keys(driver)
same("drives for a living", k.h_road_job, true)
same("and does not complain of the way to work", k.h_road, nil)
driver.working_car = nil
walker.car = car
month = month + 1 Msg("NewMonth")
month = month + 1 Msg("NewMonth")
same("in a car all along: the whole month", T4CitizenPage(walker).rs > 1500, true)
walker.car = nil
for i = 1, 30 do month = month + 1 Msg("NewMonth") end
same("out of it unnoticed: nothing added", T4CitizenPage(walker).rs < 100, true)
-- a child of somebody who is always on the road
for i = 1, 8 do drive_for(driver, 50) end
local child = person("Child")
child.is_child, child.age, child.parent, driver.gender = true, 8, driver, "Male"
child.people_group = "Tropicans"
month = month + 1 Msg("NewMonth")
same("a child speaks of it", keys(child).c_road, true)
said = T4CitizenSay(child, "c_road")
same("and names the right one", said[1], "Papa is always in the car!")
-- the metro
local station = place("MetroStation")
station.IsKindOf = function(self, k) return k == "MetroStation" end
walker.holder = station
walker:ShouldUseMetro()
same("in the station", keys(walker).metro_now, true)
do	-- a cow has no people_group, and the game reports every question about a field that is not there
	local cow = setmetatable({ HasMember = function() return false end, IsKindOf = function() return false end },
		{ __index = function(_, k) if Unit[k] == nil then error("a field that is not there: " .. tostring(k)) end return Unit[k] end })
	same("a cow on the way", pcall(cow.ShouldUseMetro, cow), true)
	same("a cow in a car", pcall(cow.OnEnterCar, { HasMember = cow.HasMember }, car), true)
end
walker.holder = nil
same("the metro lately", keys(walker).metro, true)
month = month + 5
same("not for ever", keys(walker).metro, nil)
for _, t in ipairs{ "road_now", "road_driving", "metro", "metro_now" } do
	local lines, label = T4CitizenSay(walker, t)
	same(t .. " has lines", #lines >= 5, true)
	same(t .. " has a label", type(label), "string")
end
-- the quotes for the loading screen
local quotes, seen, whole = tips.data.T4Quotes, {}, 0
same("quotes added once, each twice as the game has them", #tips.data, 1 + 2 * quotes)
for i = 2, #tips.data, 2 do
	local tip = tips.data[i]
	if tip.developer == 0 and tips.data[i + 1].developer == 1 and tips.data[i + 1].text == tip.text and #tip.text < 260 and not seen[tip.text] and string.match(tip.text, "^[^\n<]+[%.%?!]\n\n<image ui/starsmall%.tga>[^<]+<image ui/starsmall%.tga>$") then whole = whole + 1 end
	seen[tip.text] = true
end
same("every quote in the game's form", whole, quotes)
report("offline/thoughts")
