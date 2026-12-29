-- Every text of the People in Need page (mod/t4people.lua), written from a few hundred made-up cities: in English, in a
-- pretend language that shows whether anything is still put together from English pieces, and in every language that has
-- a table. The numbers in these cities are 0, 1, 2, 5, 11, 21, 40 and 100, where the languages change their words.
-- WORDS_DUMP = true (set by a file that runs this one) prints the English texts and stops: to compare two versions of the file.
dofile("offline/lib.lua")
local FILE, CITIES, SEED, DUMP = WORDS_FILE or "mod/t4people.lua", WORDS_CITIES or 24, WORDS_SEED or 1, WORDS_DUMP
local KEYS = { "any", "home", "work", "food", "care", "safety", "helped", "back", "lasted", "lost", "jobs", "where", "crime",
	"middle", "safe", "polluted", "good", "bad", "prison", "prison_before", "prison_after", "crime_work" }
local NEEDS = { "home", "work", "food", "care", "safety" }
local SIZES = { 0, 1, 2, 5, 11, 21, 40, 100 }

-- (tools/minilua.py joins a whole list whatever range it is given; Lua joins the range)
local whole = table.concat
function table.concat(list, between, from, to)
	if not from and not to then return whole(list, between) end
	local part = {}
	for i = from or 1, to or #list do part[#part + 1] = list[i] end
	return whole(part, between)
end

-- the engine, as far as the page asks it
MonthLength, InitialYear = 45000, 1950
local month = 0
function GameTime() return month * MonthLength + 1000 end
function GetYear() return 1950 + month / 12 end
function GetMonth() return month % 12 + 1 end
function GetFirstAlmanacYear() return 1950 end
local spoken = "English"
function GetLanguage() return spoken end
function GetAreaEffect(what, pos) return pos[what] end
EducationList = { "None", "Highschool", "College" }
Educations = { None = { value = 1 }, Highschool = { value = 2 }, College = { value = 3 } }
local city
UIPlayer = { ui_cache = { last_almanac_pages = {} } }
function UIPlayer:GetCitizens() return city.people end
function UIPlayer:GetBalanceValue(_, what, cause) return city.balance[cause or what] end
function GetHomelessCount() return city.households end
-- a building's name stands in brackets, so that the game's words can be told from the page's
local BUILDINGS = { "Tenement", "House", "Shack", "CountryHouse", "Farm", "Clinic", "Chapel", "Pub" }
for _, name in ipairs(BUILDINGS) do g_Classes[name] = { display_name = "[" .. name .. "]" } end
g_Classes.Shack2 = { display_name = "[Shack]" }

-- the almanac's windows, which only remember what they were given
local shown
local function window()
	shown = { idTitle = { SetText = function(_, t) shown.title = t end } }
	shown.SetData = function(self, data) self.data = data end
	return shown
end
function ShowAlmanacBasePage(id) return window() end
function ShowAlmanacText(_, text)
	window().text = text
	shown.idTextPlain_text = { box = { sizex = function() return 500 end, sizey = function() return 900 end },
		MeasureText = function() return 0, 100 end, SetTextPrefix = function() end, SetText = function(_, t) shown.text = t end }
	return shown
end
function ShowAlmanacDefault() shown = { title = "[the game's page]" } return shown end
function CloseAlmanacBasePage() end
AlmanacBasePage = { SetData = function(self, data) self.data = data end }

-- numbers drawn by a rule, the same in every run
local x = 0
local function draw(n) x = (x * 1021 + 4099) % 65521 return x / 7 % n end
local function chance(percent) return draw(100) < percent end
local function size(top) local s repeat s = SIZES[1 + draw(#SIZES)] until not top or s <= top return s end
local function pick(list) return list[1 + draw(#list)] end

local function shack(class) return class == "Shack" or class == "Shack2" end
local function home_at(class, safety, dirt)
	local pos = { Safety = safety, Pollution = dirt }
	return { class = class, num_families = 4, tenants = {}, GetPos = function() return pos end, IsKindOf = function(_, k) return k == class or k == "Shack" and shack(class) end }
end
local FEELINGS = { "Housing", "Religion", "Entertainment", "JobSatisfaction", "Environment", "Liberty", "Respect", "Cosset" }
local FLOWS = { "helped", "back", "died", "left", "jobs_made", "jobs_cut", "helped_work", "sent", "released", "sent_again", "turned" }
local function by_class()
	local t = {}
	for _, name in ipairs{ "Tenement", "House", "Shack", "Shack2", "CountryHouse", "Farm", "Clinic", "Chapel", "Pub" } do
		if chance(35) then t[name] = 1 + draw(12) end
	end
	return t
end
local function year(people)
	local t = { months = pick{ 0, 1, 3, 7, 12 }, helped = 0, new = 0, back = 0, died = 0, left = 0, sum_any = 0, sum_people = 0, into = chance(70) and by_class() or {} }
	t.sum_any, t.sum_people = size(people) * t.months, people * t.months
	for _, k in ipairs(NEEDS) do
		t["sum_" .. k] = size(people) * t.months
		for _, what in ipairs{ "helped", "new", "back", "died", "left" } do
			local n = chance(55) and size() or 0
			t[what .. "_" .. k] = n
			t[what] = t[what] + n
		end
	end
	for _, k in ipairs{ "back", "died", "left", "helped" } do	-- years in which one of them did not happen, or happened once
		if chance(30) then
			for _, need in ipairs(NEEDS) do t[k .. "_" .. need] = 0 end
			t[k] = 0
			if chance(50) then t[k], t[k .. "_" .. pick(NEEDS)] = 1, 1 end
		end
	end
	for _, k in ipairs{ "arrived", "held", "broke", "turned", "sent", "sent_again", "released", "died_inside", "jobs_made", "jobs_cut" } do
		if chance(70) then t[k] = size() end
	end
	if t.broke then t.broke_after = t.broke * draw(12) end
	t.ended_crime = size(40)
	t.ended_work = t.ended_crime + (chance(60) and size() or 0)
	t.months_jobs, t.months_prison, t.months_live = chance(75) and t.months or 0, chance(75) and t.months or nil, chance(80) and t.months or 0
	t.sum_prison = size(people) * t.months
	for _, k in ipairs{ "crime", "middle", "safe", "polluted", "nowhere" } do t["live_" .. k] = size(people) * t.months end
	t.made_at, t.cut_at = chance(80) and by_class() or nil, chance(80) and by_class() or nil
	return t
end
local function lacked()
	local t = { n = 0 }
	for _, k in ipairs(NEEDS) do if chance(40) then t[k], t.n = true, t.n + 1 end end
	return t
end

-- One city. n: how many people; calm: nobody is in need, and most are happy
local function found(n, calm)
	month = 24 + draw(30)
	local jobs = {}
	city = { people = {}, balance = {}, households = chance(50) and size() or nil }
	local function many() return calm and 0 or size(n) end
	local lack = {}
	for _, k in ipairs(NEEDS) do lack[k] = many() end
	local low, high, off = {}, {}, {}
	for _, h in ipairs(FEELINGS) do low[h], high[h], off[h] = many(), calm and n or size(n), draw(7) end
	local homes = {}
	for i = 1, 6 do homes[i] = home_at(pick{ "Tenement", "House", "CountryHouse" }, pick{ 10, 50, 80 }, pick{ 0, 0, 70 }) end
	if chance(20) then for i = 1, 6 do homes[i] = home_at("House", chance(30) and 10 or 80, 0) end end
	local huts = { home_at("Shack", 50, 70), home_at("Shack2", 10, 0) }
	-- places of work, and the free ones among them
	WorkplaceList = {}
	local function place(class, free, education, need, price)
		WorkplaceList[#WorkplaceList + 1] = { class = class, max_workers = free, workers = {}, education = education, need = need, entrance_min = price,
			IsWorking = function() return true end, IsKindOf = function() return false end }
	end
	if chance(70) then place("Farm", size(), "None") end
	if chance(70) then place("Clinic", size(), "College", "Health", 4) end
	if chance(60) then place("Chapel", 0, "College", "Faith", 0) end
	if chance(60) then place("Pub", 0, "None", "Fun", pick{ 5, 11, 40 }) end
	-- prisons
	ClassBuildingsLists = {}
	local cells
	local modes = { { id = "Prison", name = "[Prison]", param1 = 3 }, { id = "ConvictLabor", name = "[Convict Labor]", param1 = 1 } }
	if chance(65) then
		for _, kind in ipairs{ "Prison", "Dungeon", "LaborCamp" } do
			if chance(70) then
				local mode = pick(modes)
				local p = { class = kind, display_name = "[" .. kind .. "]", customers = {}, max_customers = 5 + draw(20) }
				if kind ~= "LaborCamp" then p.GetActiveMode = function() return mode end end
				ClassBuildingsLists[kind] = { p }
				if kind ~= "Dungeon" or mode.id == "Prison" then cells = p end
			end
		end
	end
	local P, m = {}, month
	local crooks, jailed, out, way = calm and 0 or size(5), cells and size(calm and 5 or 11) or 0, chance(60) and size(11) or 0, cells and size(2) or 0
	local open_to = draw(5)	-- how many in five the rent keeps out
	for i = 1, n do
		local c = { class = "Farmer", happiness = { FoodQuality = 60, HealthCare = 60, CrimeSafety = 60 }, education = pick(EducationList), workplace = WorkplaceList[1] }
		local pay = pick{ 0, 3, 8, 12, 20 }
		c.GetSalary = function() return pay end
		local in_need = {}
		for j, k in ipairs(NEEDS) do in_need[k] = (i + j * 3) % n < lack[k] end
		for _, h in ipairs(FEELINGS) do
			local at = (i + off[h]) % n
			c.happiness[h] = at < low[h] and 10 or n - at <= high[h] and 80 or 50
		end
		if in_need.food then c.happiness.FoodQuality = 10 end
		if in_need.care then c.happiness.HealthCare = 10 end
		if in_need.safety then c.happiness.CrimeSafety = 10 end
		c.home = homes[1 + i % 6]
		if in_need.home then c.home = i % 3 == 0 and huts[1 + i % 2] or nil end
		local kept_out = i % 5 < open_to
		c.IsAllowedInHouse = function() return not kept_out end
		local p = {}
		if in_need.work then c.class, c.workplace, p.work = "Unemployed", nil, m - 3
		elseif i % 9 == 0 then c.is_child, c.workplace = true, nil
		elseif i % 11 == 0 then c.is_retiree, c.workplace = true, nil end
		if crooks > 0 and not in_need.work and not c.is_child then
			crooks = crooks - 1
			c.class, c.workplace = "Criminal", nil
			p.turned, p.before_crime, p.idle = m - 2, chance(80) and lacked() or nil, chance(70) and pick{ 1, 2, 5, 11, 21, 24, 25, 38, 60 } or nil
		elseif jailed > 0 and not c.is_child and not in_need.work then
			jailed = jailed - 1
			c.prison, c.workplace = cells, nil
			cells.customers[#cells.customers + 1] = c
			p.inside, p.before, p.crime, p.terms = m - 1, chance(75) and lacked() or nil, chance(60) or nil, 1 + draw(2)
		elseif way > 0 and not c.is_child then
			way = way - 1
			c.prison = cells
		elseif out > 0 and not c.is_child then
			out = out - 1
			p.out, p.terms = m - 4, 1 + draw(3)
		elseif c.is_child and cells and chance(40) then
			c.parent = { prison = cells }
		end
		if chance(30) then p["was_" .. pick(NEEDS)] = m - draw(20) end
		c.IsKindOf = function(self, k) return self.class == k or k == "Citizen" end
		city.people[i] = c
		P[c] = p
	end
	HomesList = { huts[1] }
	local rooms = pick{ 0, 0, 1, 2, 5, 11, 21 }
	if rooms > 0 then HomesList[2] = home_at("House", 50, 0) HomesList[2].num_families = rooms end
	for _, cause in ipairs{ "Pneumonia (health care)", "Malnutrition", "Robbery", "Eliminated", "skipped_meals", "protest" } do
		if not calm and chance(40) then city.balance[cause] = size() end
	end
	-- what was counted before
	local y = GetYear()
	g_T4PeopleData = { v = 1, month = m - draw(2), P = P, years = {}, now = false, longest = {} }
	if chance(92) then
		local d = g_T4PeopleData
		if chance(90) then d.years[y] = year(n) end
		if chance(80) then d.years[y - 1] = year(n) end
		for _, k in ipairs(NEEDS) do d.longest[k] = pick{ 1, 2, 5, 11, 12, 21, 24, 25, 38, 60, 64 } end
		if chance(80) then
			local t = { m = m - 1 }
			for _, k in ipairs(FLOWS) do t[k] = chance(75) and size() or 0 end
			d.M = { t }
		end
	end
end

-- everything the player can see of one city goes through out(where, text)
local function read_all(out, some)
	local G = g_T4PEOPLE
	for i, key in ipairs(KEYS) do
		if not some or (i + month) % some == 0 then
			local title, text = T4PeopleText(key)
			out(key, title)
			out(key, text)
		end
	end
	for _, parts in ipairs{ 1, 3, 40 } do
		G.headline_parts, G.headline_shares = parts, parts ~= 3
		local bad, good = T4PeopleHeadlines()
		if bad then out("headline", bad) end
		if good then out("headline", good) end
	end
	G.headline_parts, G.headline_shares = 2, true
	local function rows(name)
		if shown.title then out(name, shown.title) end
		if shown.text then out(name, shown.text) end
		for _, group in ipairs(shown.data or {}) do
			for _, r in ipairs(group) do
				out(name .. " " .. r.id, r.text())
				for _, k in ipairs{ "value1", "value2" } do if r[k] ~= nil then out(name .. " " .. r.id, tostring(r[k])) end end
			end
		end
	end
	ShowAlmanacPeopleInNeed() rows("page")
	ShowAlmanacPeopleWhere() rows("where")
	ShowAlmanacPeoplePrison() rows("prison")
	ShowAlmanacPeopleNote(nil, pick(KEYS)) rows("note")
	for _, id in ipairs{ "idPeople", "idEconomyUnemployment" } do
		shown = { id = id }
		AlmanacBasePage.SetData(shown, { {} })
		rows(id)
	end
end
local G
local function each_city(out, cities, some)
	x = SEED * 97
	for i = 1, cities do
		if out == print then print("city " .. i) end
		local n = i == 1 and 0 or i % 12 == 0 and 100 or pick{ 1, 2, 5, 11, 21, 21, 40, 40 }
		found(n, i % 5 == 0)
		read_all(out == print and function(where, text) print(where .. "\t" .. tostring(text)) end or out, some)
	end
	if some then return end
	-- as many situations as there are for the headlines, each said in every one of its ways (they change with the month)
	G.headline_parts = 40
	for i = 1, cities * 3 / 2 do
		found(pick{ 5, 11, 21 }, i % 4 == 0)
		local at = month / 12 * 12 + draw(8)
		for turn = 0, 3 do
			month = at + turn
			local bad, good = T4PeopleHeadlines()
			if out == print then print("headlines\t" .. tostring(bad) .. "\t" .. tostring(good)) else out("headline", bad or "") out("headline", good or "") end
		end
	end
	G.headline_parts = 2
	-- a part of the facts cannot be worked out
	local effect = GetAreaEffect
	function GetAreaEffect() error("no area") end
	for _, key in ipairs{ "where", "crime", "safety", "bad", "good" } do
		local title, text = T4PeopleText(key)
		if out == print then print(key .. "\t" .. tostring(title) .. "\t" .. tostring(text)) else out(key, title) out(key, text) end
	end
	GetAreaEffect, G.soft_errors, G.last_error = effect, nil, nil
end

dofile(FILE)
PrintedLines(function() Msg("ClassesGenerate", classdefs) Msg("Autorun") end)
G = g_T4PEOPLE
if DUMP then
	each_city(print, CITIES)
	print("errors " .. tostring(G.errors) .. " " .. tostring(G.soft_errors) .. " " .. tostring(G.last_error))
	return
end

-- 1. English: every slot is filled, and nothing failed
local first, texts = {}, 0
each_city(function(where, text)
	texts = texts + 1
	text = tostring(text)
	if string.find(text, "[{}|]") or string.find(text, "nil", 1, true) or string.find(text, "  ", 1, true) then first.odd = first.odd or where .. ": " .. text end
	if text == "" and where ~= "headline" then first.empty = first.empty or where end
end, 8, 1)
same("English: there is a lot of it", texts > 1000, true)
same("English: nothing is left unfilled", first.odd, nil)
same("English: no empty text", first.empty, nil)

-- 2. A pretend language: each text stands between two marks, and what is filled in stands outside them again. So
-- whatever has letters and stands outside the marks was not sent through S: English that cannot be translated.
local _, WORDS = T4PeopleLanguage()
local OPEN, CLOSE = "\171", "\187"
local seen = {}	-- every text that was asked for
WORDS.pretend = setmetatable({}, { __index = function(_, text)
	seen[text] = true
	return OPEN .. string.gsub(text, "{[%w_]+}", function(slot) return CLOSE .. slot .. OPEN end) .. CLOSE
end })
local function left_over(text)
	text = string.gsub(text, OPEN .. "[^" .. OPEN .. CLOSE .. "]*" .. CLOSE, "")
	text = string.gsub(string.gsub(text, "%[[^%[%]]*%]", ""), "<[^<>]*>", "")	-- (the game's own words, and its tags)
	return string.match(text, "[%a{}|" .. OPEN .. CLOSE .. "].*") or string.find(text, "nil", 1, true) and text or nil
end
same("the check itself: all marked", left_over(OPEN .. "a home " .. CLOSE .. "12" .. OPEN .. ", " .. CLOSE .. "<newline>[Farm] 3"), nil)
same("the check itself: English in between", left_over(OPEN .. "By need: " .. CLOSE .. "work 3" .. OPEN .. "." .. CLOSE), "work 3")
G.test_language = "Pretend"
local bad, lists = nil, 0
texts = 0
each_city(function(where, text)
	texts = texts + 1
	local rest = left_over(tostring(text))
	if rest then lists = lists + 1 bad = bad or where .. ": " .. rest .. " in " .. text end
end, CITIES)
same("pretend language: texts with English outside the marks", lists, 0)
same("pretend language: the first of them", bad, nil)
local many = 0
for _ in pairs(seen) do many = many + 1 end
print("pretend language: " .. texts .. " texts out of " .. many .. " templates")
if WORDS_SEEN then for text in pairs(seen) do print("SEEN\t" .. text) end end

-- 3. the languages there are: each has every text these cities asked for, and nothing is left unfilled
WORDS.pretend = nil
for lang, words in pairs(WORDS) do
	G.test_language = lang
	same(lang .. ": the page is on", T4PeopleLanguage(), true)
	local missing, odd
	for text in pairs(seen) do if not words[text] then missing = missing or text end end
	same(lang .. ": every text is there", missing, nil)
	each_city(function(where, text)
		if string.find(text, "[{}|]") or string.find(text, "nil", 1, true) and not string.find(text, "%anil") and not string.find(text, "nil%a") then odd = odd or where .. ": " .. text end
	end, 5, 3)
	same(lang .. ": nothing is left unfilled", odd, nil)
end

-- 4. which word goes with a number
local COUNTED = "{n} {n:person|people} turned to crime."
local function word(lang, own, n)
	local had = WORDS[lang]
	WORDS[lang] = { [COUNTED] = own }
	G.test_language = lang
	city.balance, g_T4PeopleData.years[GetYear()] = {}, { months = 3, ended_work = n, ended_crime = n, held = 0, broke = 0 }
	local _, text = T4PeopleText("work")
	WORDS[lang] = had
	return string.match(text, "#(%a*)#")
end
found(5)
local function words_of(lang, own)
	local got = {}
	for _, n in ipairs{ 1, 2, 5, 11, 12, 21, 22, 25, 100, 101, 111, 112 } do got[#got + 1] = word(lang, own, n) or "?" end
	return table.concat(got, " ")
end
same("German", words_of("german", "{n} #{n:a|b}#"), "a b b b b b b b b b b b")
same("French", words_of("french", "{n} #{n:a|b}#"), "a b b b b b b b b b b b")
same("Russian", words_of("russian", "{n} #{n:a|b|c}#"), "a b c c c a b c c a c c")
same("Polish", words_of("polish", "{n} #{n:a|b|c}#"), "a b c c c c b c c c c c")
same("Japanese", words_of("japanese", "{n} #{n:a|b}#"), "a a a a a a a a a a a a")
same("Korean", words_of("koreana", "{n} #{n:a}#"), "a a a a a a a a a a a a")
same("fewer words than forms: the last one", words_of("russian", "{n} #{n:a|b}#"), "a b b b b a b b b a b b")
same("a word may be nothing", words_of("german", "{n} #x{n:|n}#"), "x xn xn xn xn xn xn xn xn xn xn xn")
local function nobody(lang, own)	-- 0: only in "Last year it was 0 people."
	local had = WORDS[lang]
	WORDS[lang], G.test_language = { ["Last year it was {n} {n:person|people}."] = own }, lang
	g_T4PeopleData.years[GetYear() - 1] = { months = 12 }
	local _, text = T4PeopleText("helped")
	WORDS[lang] = had
	return string.match(text, "#(%a*)#")
end
same("nobody", table.concat({ nobody("german", "#{n:a|b}#"), nobody("french", "#{n:a|b}#"), nobody("russian", "#{n:a|b|c}#"), nobody("polish", "#{n:a|b|c}#"), nobody("japanese", "#{n:a}#") }, " "), "b a c c a")

-- 5. the headline: a sentence for each situation, and seven words for "people" where a language needs them
WORDS.pretend, G.test_language = { ["{who} are out of work."] = "{who:0|1|2|3|4|5|6} [{who}].", ["{who} are without work."] = "{who:0|1|2|3|4|5|6} [{who}].",
	["Many people"] = "Viele" }, "Pretend"
local function jobless(n)
	found(40, true)
	month = 30
	g_T4PeopleData.years, g_T4PeopleData.longest, city.balance = {}, {}, {}
	WorkplaceList = { { class = "Farm", max_workers = 5, education = "None", IsKindOf = function() return false end } }
	ClassBuildingsLists = {}
	for i = 1, 40 do city.people[i].prison = nil end	-- (whoever is in prison is not looking for work)
	for i = 1, n do city.people[i].class, city.people[i].workplace, city.people[i].is_child = "Unemployed", nil, nil end
	G.headline_parts = 40
	local bad = T4PeopleHeadlines()
	G.headline_parts = 2
	return bad
end
same("many", string.find(tostring(jobless(12)), "3 [Viele].", 1, true) ~= nil, true)
same("a text the table does not have stays English", string.find(tostring(jobless(6)), "2 [Some people].", 1, true) ~= nil, true)
WORDS.pretend = nil

-- 6. when the page is there: in English, in a language with a table, or when it is switched on for any
local function is_on(lang)
	G.test_language = lang
	ShowAlmanacPeopleInNeed()
	return shown.title ~= "[the game's page]"
end
found(5)
same("English", is_on("English"), true)
same("a language without a table", is_on("Klingon"), false)
WORDS.klingon = {}
same("a language with a table", is_on("Klingon"), true)
WORDS.klingon, G.any_language = nil, true
same("any language", is_on("Klingon"), true)
same("in English then", shown.title, "People in Need")
G.any_language, G.test_language = false, nil
same("asked of the game once", is_on(nil), true)
spoken = "Klingon"
same("and not again", is_on(nil), true)
same("errors", tostring(G.errors) .. " " .. tostring(G.soft_errors) .. " " .. tostring(G.last_error), "0 nil nil")
report("offline/people-words")
