-- The People page's count and its notes on a made-up island: jobs, crime as a line of work, prison, release.
dofile("offline/lib.lua")
MonthLength = 45000
local month, year0 = 0, 1950
function GameTime() return month * MonthLength + 1000 end
function GetYear() return year0 + month / 12 end
function GetFirstAlmanacYear() return year0 end
InitialYear = year0
function GetLanguage() return "English" end
function GetAreaEffect(what, pos) return pos[what] or 50 end
EducationList = { "None", "Highschool", "College" }
local people = {}
UIPlayer = { GetCitizens = function() return people end, GetBalanceValue = function() return 0 end, ui_cache = { last_almanac_pages = {} } }
ClassBuildingsLists = {}
WorkplaceList = {}
function GetHomelessCount() return 0 end

local parents = { Criminal = { "Criminal" }, Unemployed = { "Unemployed" }, Farmer = { "Farmer" }, Student = { "Student" }, Mother = { "Mother" } }
local function person(class, more)
	local c = { class = class, happiness = { FoodQuality = 60, HealthCare = 60, CrimeSafety = 60 }, education = "None", age = 30 }
	c.GetSalary = function() return 12 end
	c.IsKindOf = function(self, k) return self.class == k or k == "Citizen" end
	c.home = { class = "House", IsKindOf = function(_, k) return k == "House" end, GetPos = function() return { Safety = 50, Pollution = 0 } end }
	for k, v in pairs(more or {}) do c[k] = v end
	people[#people + 1] = c
	return c
end
-- a change of class makes a new object in the game, and so it does here
local function becomes(c, class, more)
	local n = {}
	for k, v in pairs(c) do n[k] = v end
	n.class, n.workplace = class, nil
	for k, v in pairs(more or {}) do n[k] = v end
	c.cloned_in = n
	people[table.find(people, c)] = n
	Msg("CitizenCloned", c, n)
	return n
end
local job = { class = "Farm" }
for i = 1, 20 do person("Farmer", { workplace = job }) end
dofile("mod/t4people.lua")
PrintedLines(function() Msg("ClassesGenerate", classdefs) Msg("Autorun") end)
local function pass(n) for i = 1, n or 1 do month = month + 1 Msg("NewMonth") end end
local function year() return g_T4PeopleData.years[GetYear()] or {} end
local function lately(k) return T4PeopleLately(k) end
local function page(c) return g_T4PeopleData.P[c] or {} end

pass(1)
same("first month only looks", lately("turned"), 0)
-- one finds a job, one goes back to school, one turns to crime, all after four months without work
local a, b, c = people[1], people[2], people[3]
a, b, c = becomes(a, "Unemployed"), becomes(b, "Unemployed"), becomes(c, "Unemployed")
c.happiness.FoodQuality = 10
pass(4)
same("without work", g_T4PeopleData.now.work, 3)
a, b, c = becomes(a, "Farmer", { workplace = job }), becomes(b, "Student", { is_student = true, workplace = job }), becomes(c, "Criminal")
pass(1)
same("without work after", g_T4PeopleData.now.work, 0)
same("found work", lately("helped_work"), 1)
same("turned to crime", lately("turned"), 1)
same("people helped", lately("helped"), 1)
same("no longer looking, all", year().ended_work, 2)
same("no longer looking, to crime", year().ended_crime, 1)
same("months without work before crime", page(c).idle, 4)
same("what went before: work", page(c).before_crime.work, true)
same("what went before: food", page(c).before_crime.food, true)
same("what went before: a home", page(c).before_crime.home, nil)
local title, text = T4PeopleText("crime_work")
print("--- " .. tostring(title)) print((string.gsub(text, "<newline>", "\n")))
_, text = T4PeopleText("work")
same("the note says who stopped looking", string.find(text, "1 person is no longer looking, because they are at school, retired, or expecting a child. 1 person turned to crime.", 1, true) ~= nil, true)
same("the note says who lives by crime", string.find(text, "1 person lives by crime and is not counted among the people without work.", 1, true) ~= nil, true)
_, text = T4PeopleText("jobs")
same("jobs note", string.find(text, "while 1 person found work and 1 turned to crime.", 1, true) ~= nil, true)
-- arrested, on the way for two months, then inside
local prison = { class = "Prison", display_name = "Prison", customers = {}, max_customers = 14, IsKindOf = function() return false end,
	GetActiveMode = function() return { id = "ConvictLabor", name = "Convict Labor", param1 = 3 } end }
ClassBuildingsLists.Prison = { prison }
c.prison = prison
pass(2)
same("on the way: not counted inside", g_T4PeopleData.now.prison, 0)
same("on the way: sent", lately("sent"), 0)
prison.customers[1] = c
pass(1)
same("inside", g_T4PeopleData.now.prison, 1)
same("sent", lately("sent"), 1)
same("sent for crime", year().sent_crime, 1)
same("the year before prison is the year before crime", page(c).before.food, true)
_, text = T4PeopleText("prison_before")
print("--- The Year Before Prison") print((string.gsub(text, "<newline>", "\n")))
_, text = T4PeopleText("prison")
print("--- Incarceration") print((string.gsub(text, "<newline>", "\n")))
-- a second one, arrested on other grounds, without ever being out of work
local d = people[4]
d.happiness.HealthCare = 5
pass(2)
d.prison = prison prison.customers[2] = d
pass(1)
same("two inside", g_T4PeopleData.now.prison, 2)
same("not for crime", page(d).crime, nil)
same("their year before", page(d).before.care, true)
same("their year before, work", page(d).before.work, nil)
same("turned to crime still one", lately("turned"), 1)
-- released after the term
pass(30)
prison.customers = { d }
c.prison = nil
c = becomes(c, "Unemployed")
pass(1)
same("released", lately("released"), 1)
same("not a criminal on record any more", page(c).turned, nil)
same("looking for work again counts as back in need of nothing new", g_T4PeopleData.now.work, 1)
c = becomes(c, "Criminal")
pass(1)
same("a second turn to crime counts again", lately("turned"), 1)
c.prison = prison prison.customers[2] = c
pass(1)
same("sent again", lately("sent_again"), 1)
same("twice inside", page(c).terms, 2)
_, text = T4PeopleText("prison_after")
print("--- After Prison") print((string.gsub(text, "<newline>", "\n")))
for _, key in ipairs{ "any", "home", "work", "food", "care", "safety", "helped", "back", "lasted", "lost", "jobs", "where", "good", "bad" } do
	local t, body = T4PeopleText(key)
	same("note " .. key .. " is written" .. (t and "" or ": " .. tostring(body)), t ~= nil and #body > 0, true)
end
-- the summary line on top: green over the good news, red over the bad; the other notes have none
local GREEN, RED = "<color 34 119 34>", "<color 150 32 28>"
local function has(key, color) local _, body = T4PeopleText(key) return string.find(body, color, 1, true) ~= nil end
same("needs met: the line on top is green", select(2, string.gsub(select(2, T4PeopleText("good")), "^" .. GREEN .. "[^<]+%.</color>", "")), 1)
same("needs met: nothing red", has("good", RED), false)
same("needs unmet: the line on top is red", select(2, string.gsub(select(2, T4PeopleText("bad")), "^" .. RED .. "[^<]+%.</color>", "")), 1)
same("needs unmet: nothing green", has("bad", GREEN), false)
same("a note of another kind: no color", has("home", RED) or has("home", GREEN), false)
same("errors", tostring(g_T4PEOPLE.errors) .. " " .. tostring(g_T4PEOPLE.last_error), "0 nil")
report("offline/people")
