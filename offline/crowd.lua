-- Sixty made-up people live through forty months of made-up events. The same people and the same clicks every time, so that
-- what they say can be compared between two builds of mod/t4citizens.lua, or read in another language:
--   python -I tools/minilua.py run offline/crowd.lua > before.txt        (TEST_FILE: another build of the file)
-- offline/tongues.lua uses it to hear every language. TEST_* are globals set by the script that runs this one.
dofile("offline/lib.lua")
MonthLength, YearLength = 45000, 540000
local month = 200
InitialYear = 1950
function GameTime() return month * MonthLength + 1000 end
function RealTime() return 0 end
function GetYear() return 1950 + month / 12 end
function IsValid(o) return type(o) == "table" end
function GetLanguage() return rawget(_G, "TEST_LANGUAGE") or "English" end
function GetObjects() return {} end
function Translatef(t) return t end
Names, Nations, ActiveEdicts = {}, { Cuba = {}, US = {}, EU = {} }, { Prohibition = true, SocialSecurity = true }
EdictProhibition = { display_name = "Prohibition" }
Disasters = { active = {} }
WorkplaceList, HomesList = {}, {}
local seed = 0
function AsyncRand(n) seed = (seed * 1103 + 12345) % 1000003 return seed % Max(n or 1, 1) end
Foods = { "Corn", "Papaya", "Banana", "Pineapple", "Beef", "Smoked Beef", "Goat Cheese", "Fish" }
Unit = { GetThought = function(self, i) return "the game's own " .. tostring(i) end, LogThought = function(self, id) self.log = id end,
	OnEnterCar = function(self, car) self.car = car end, OnExitCar = function(self) self.car = nil end, ShouldUseMetro = function() return end }
Citizen = { FindService = function() end }
g_Classes = { Unit = Unit, Citizen = Citizen }
classdefs.Unit, classdefs.Citizen = Unit, Citizen
local people = {}
UIPlayer = { GetCitizens = function() return people end, GetAverageBalanceValue = function() return 50 end,
	GetBalanceValue = function(self, span, what, kind) return span == "yearly" and (kind == "Corn" or kind == "Fish") and 5 or span == "total" and kind ~= "Beef" and 5 or 0 end }
function T4PeopleLately() return 0 end
dofile("../Packs/boot/persist/Game/Game/thoughts.lua")
dofile(rawget(_G, "TEST_FILE") or "mod/t4citizens.lua")
if rawget(_G, "TEST_PACK") then dofile(TEST_PACK) end
Msg("ClassesGenerate", classdefs) Msg("Autorun")
local function place(name) return { class = name, display_name = name, customers = {}, tenants = {}, workers = {}, rent = 2, IsKindOf = function(self, k) return k == name end, GetPos = function() return point(1, 1) end, IsWorking = function() return true end, need = "Fun", entrance_min = 9 } end
local ids = {}
for id in pairs(EventToText) do ids[#ids + 1] = id end
table.sort(ids)
local FEEL = { "FoodQuality", "HealthCare", "CrimeSafety", "Liberty", "Entertainment", "Religion", "JobSatisfaction", "Housing", "Respect", "Cosset", "Environment", "Overall" }
local CLASS = { "Farmer", "Unemployed", "Retiree", "Student", "Criminal", "Fisherman", "Dockworker", "FactoryWorker", "Citizen" }
local NAMES = { "Ana Reyes", "Luis Prado", "Rosa Diaz", "Juan Soto", "Carmen Vega", "Pedro Gil" }
for i = 1, rawget(_G, "TEST_PEOPLE") or 60 do
	local class = CLASS[1 + AsyncRand(#CLASS)]
	local c = { class = class, name = NAMES[1 + AsyncRand(#NAMES)], age = AsyncRand(85), courage = AsyncRand(6), intelligence = AsyncRand(6), leadership = AsyncRand(6),
		gender = AsyncRand(2) == 0 and "Female" or "Male", happiness = {}, thoughts = {}, children = {}, MaxThoughtsLog = 8, thoughts_index = 1, people_group = i % 12 == 0 and "Tourists" or "Tropicans",
		origin = i % 5 == 0 and "Cuba" or i % 7 == 0 and "US" or "Tropico", factions = { communists = 2 }, birth_year = i, salary = 5 + AsyncRand(20) }
	for _, f in ipairs(FEEL) do c.happiness[f] = AsyncRand(100) end
	c.is_toddler, c.is_child = c.age < 4, c.age >= 4 and c.age < 18
	c.IsKindOf = function(self, k) return self.class == k or k == "Citizen" or k == "Unit" end
	c.GetSalary = function(self) return self.salary end
	c.Age = function(self) return self.age end
	c.GetOverallHappiness = function(self) return self.happiness.Overall end
	c.HasMember = function(self, k) return self[k] ~= nil end
	c.GetPos = function() return point(1, 1) end
	if i % 4 ~= 0 then c.home = place("House") end
	if class ~= "Unemployed" and class ~= "Retiree" and c.age >= 6 then c.workplace = place("Farm") end
	for k = 1, 8 do c.thoughts[k] = ids[1 + AsyncRand(#ids)] end
	if i > 1 and i % 3 == 0 then c.spouse = people[i - 1] end
	if c.is_child or c.is_toddler then c.parent = people[1 + AsyncRand(Max(1, #people))] end
	people[#people + 1] = setmetatable(c, { __index = Unit })
end
local EVENTS = { "salary increase", "salary decrease", "fired", "am robbed", "arrested", "got married", "gave birth", "new house", "no food", "no service: Fun", "no work", "start protest", "watch speech", "graduate", "can not find home", "spouse death", "parent death" }
for m = 1, rawget(_G, "TEST_MONTHS") or 40 do
	month = month + 1
	Msg("NewMonth")
	for _, c in ipairs(people) do
		if AsyncRand(3) == 0 then local id = EVENTS[1 + AsyncRand(#EVENTS)] c.thoughts_index = 1 + c.thoughts_index % 8 c.thoughts[c.thoughts_index] = id c:LogThought(id) end
	end
end
if rawget(_G, "TEST_RUN") then TEST_RUN(people)
else
	for i, c in ipairs(people) do
		for click = 1, 6 do
			T4CitizenClick()
			for n = 1, 8 do print(i, tostring((c:GetThought(n)))) end
		end
		for _, t in ipairs(T4CitizenTopics(c)) do
			local said, label = T4CitizenSay(c, t.key)
			print(i, t.key, tostring(t.w), tostring(label), said and table.concat(said, " / ") or "nil")
		end
	end
	print("errors", g_T4CITIZENS.errors, tostring(g_T4CITIZENS.last_error))
end
