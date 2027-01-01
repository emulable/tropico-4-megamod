---------------------------------------------------------------------------------------------------
-- the person as they are when the panel is drawn

local function seed_of(c)
	local n = (c.birth_year or 0) * 12 + (c.birth_month or 0)
	local name = c.name
	if type(name) == "string" then
		for i = 1, #name do n = (n * 31 + string.byte(name, i)) % 1000003 end
	end
	return n
end

local forget_words	-- set below: what was kept of the lines in use before

local function shown_name(o)	-- what the game calls a building
	local name = o and o.display_name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

local function first_name(o)	-- a person's first name, as the panel shows it
	local name = o and o.name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

-- How words are put together. What stands here is English; a language in t4citizens_lang.lua brings its own (see there
-- for what each one is).
local NUMBER = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
local NTH = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth" }
local function english_number(n) return NUMBER[n] or tostring(n) end
local COUNTED = { jobs = { "job", "jobs" }, moves = { "move", "moves" }, married = { "wedding", "weddings" }, baby = { "birth", "births" },
	robbed = { "robbery", "robberies" }, arrested = { "arrest", "arrests" }, dead = { "funeral", "funerals" }, protest = { "protest", "protests" } }
local ENGLISH = {
	names = true,
	number = english_number,
	times = function(n) return n == 1 and "once" or n == 2 and "twice" or english_number(n) .. " times" end,
	nth = function(n)
		if NTH[n] then return NTH[n] end
		local two, one = n % 100, n % 10
		return n .. ((two >= 11 and two <= 13) and "th" or one == 1 and "st" or one == 2 and "nd" or one == 3 and "rd" or "th")
	end,
	span = function(m)	-- "a month", "five months", "a year", "eighteen months", "three years"
		if m <= 1 then return "a month" end
		if m < 12 then return english_number(m) .. " months" end
		if m < 18 then return "a year" end
		if m < 24 then return "a year and a half" end
		return english_number(m / 12) .. " years"
	end,
	hours = english_number,
	counted = function(n, what) return english_number(n) .. " " .. COUNTED[what][n == 1 and 1 or 2] end,
	country = function(origin)	-- how a birthplace reads after "from"
		return origin == "US" and "the US" or origin == "USSR" and "the USSR" or origin == "EU" and "Europe" or origin == "Bahamas" and "the Bahamas"
			or origin == "ArabLeague" and "the Middle East" or origin
	end,
	food = { Corn = "corn", Papaya = "papayas", Banana = "bananas", Pineapple = "pineapples", Beef = "beef",
		["Smoked Beef"] = "smoked beef", ["Goat Cheese"] = "goat cheese", Fish = "fish" },
	storm = { hurricane = "hurricanes", tornado = "tornadoes", tsunami = "tsunamis", volcano = "eruptions",
		earthquake = "earthquakes", drought = "droughts" },
	mama = "Mama", papa = "Papa",
	but = ", but ", but_least = ", but at least ", both = " and ",	-- between the halves of a pair
	last = " and ",	-- before the last thing in a list
	year = " I ",	-- "In one year I ..."
	since = function(year) return "Since " .. year .. ": " end,
	repeated = function(what, times) return what .. " " .. times end,	-- "was robbed twice"
}
local SAY = ENGLISH
local second_form = {}	-- "fünf Monate" -> "fünf Monaten", for {ago2}
local function span(m)
	local text, other = SAY.span(m)
	if other then second_form[text] = other end
	return text
end
-- the label of a line from the diary: "Robbed {times}" in the game's language; nothing when the language has none
local function put_label(text) return not SAY.labels and text or SAY.labels and SAY.labels[text] or nil end

-- What the lines of another language say of themselves, for the checks below that look for a word in the English ones:
-- "<gm>..." a job, pay, a marriage or drink (g), a mother (m), a father (p), school (s).
local GROWN_WORDS = { "work", "job", "boss", "foreman", "pay", "wage", "wife", "husband", "married", "my child",
	"rum", "drink", "cantina", "rent", "landlord" }
local WORDS_OF = { m = { "mother", "Mother", "Mama" }, p = { "father", "Father", "Papa" }, s = { "chool", "eacher", "lesson" } }
local function tells_of(text, what)
	if SAY ~= ENGLISH then
		local marks = string.match(text, "^<(%l+)>")
		return marks and string.find(marks, what, 1, true) and true or false
	end
	local list = WORDS_OF[what]
	if not list then list, text = GROWN_WORDS, string.lower(text) end
	for i = 1, #list do if string.find(text, list[i], 1, true) then return true end end
	return false
end

-- the player's own translations (ui4k.lua reads them) take the place of these lines, once for each set of words
local function use_own(bank, lang)
	local own = rawget(_G, "T4OwnWords")
	if not own then return end
	local done = {}
	local function walk(t)
		if done[t] then return end
		done[t] = true
		local new = {}
		for k, v in pairs(t) do
			if type(v) == "string" then
				local mark, bare = string.match(v, "^(<%l+>)(.*)$")	-- (a mark for the game, never shown)
				local line = own(lang, v, bare or v)
				if line and mark and not string.find(line, "^<%l+>") then line = mark .. line end
				if line and line ~= v then new[k] = line end
			elseif type(v) == "table" then walk(v) end
		end
		for k, v in pairs(new) do t[k] = v end
	end
	walk(bank)
end

local OWN_BANK
function take_words(lang)
	if not OWN_BANK then OWN_BANK = { MORE = MORE, MORE_CHILD = MORE_CHILD, MORE_TOURIST = MORE_TOURIST, GOING_TO_WORK = GOING_TO_WORK,
		TAILS = TAILS, TOPICS = TOPICS, LABELS = LABELS, CLAUSES = CLAUSES, YEAR = YEAR, AGAIN = AGAIN, SAY = ENGLISH } end
	local bank, yes = OWN_BANK, true
	if string.lower(lang) ~= "english" then
		local pack = type(G.PACKS) == "table" and G.PACKS[lang]
		if type(pack) == "function" then	-- made the first time it is wanted
			local ok, made = pcall(pack)
			if not ok then print("[T4CITIZENS] " .. lang .. ": " .. tostring(made)) end
			pack = ok and type(made) == "table" and made or false
			G.PACKS[lang] = pack
		end
		if type(pack) == "table" then bank = pack else yes = G.any_language and true or false end
	end
	if yes and not bank.own_used then
		bank.own_used = true
		local ok, err = pcall(use_own, bank, lang)
		if not ok then print("[T4CITIZENS] own translations: " .. tostring(err)) end
	end
	if SAY ~= bank.SAY then
		MORE, MORE_CHILD, MORE_TOURIST, GOING_TO_WORK = bank.MORE, bank.MORE_CHILD, bank.MORE_TOURIST, bank.GOING_TO_WORK
		TAILS, TOPICS, LABELS, CLAUSES, YEAR, AGAIN = bank.TAILS, bank.TOPICS, bank.LABELS, bank.CLAUSES, bank.YEAR, bank.AGAIN
		SAY = bank.SAY
		if forget_words then forget_words() end
	end
	return yes
end

local function months_text(n)
	if n < 24 then return n .. " months" end
	local y, m = n / 12, n % 12
	return y .. " years" .. (m == 1 and " and 1 month" or m > 1 and (" and " .. m .. " months") or "")
end

-- the lowest pay that gets a Tropican into a working building that serves a need ("Fun", "Faith"; Classes/Buildings/
-- Service.lua, ServiceWorkplace:CanUse); nothing when no working building serves it
local function door_price(need)
	local list, low = rawget(_G, "WorkplaceList") or {}, nil
	for i = 1, #list do
		local o = list[i]
		if o.need == need and type(o.entrance_min) == "number" then
			local ok, works = pcall(o.IsWorking, o)
			if ok and works and (not low or o.entrance_min < low) then low = o.entrance_min end
		end
	end
	return low
end

local function alive(o)	-- a building or a person that is still there
	if type(o) ~= "table" then return false end
	local ok, valid = pcall(IsValid, o)
	return ok and valid and true or false
end
local function living(o)	-- a person who is still there and not dead (the game's IsDead is for people only)
	if not alive(o) then return false end
	local dead = rawget(_G, "IsDead")
	if type(dead) == "function" then
		local ok, is = pcall(dead, o)
		if ok and is then return false end
	end
	return true
end

-- something the game timed (fired_time, last_time_arrested ...) happened less than `span` ago
local function within(t, span)
	if type(t) ~= "number" then return false end
	local d = GameTime() - t
	return d >= 0 and d < span
end

-- Is this standing car one of a line? Two more that stand close by make one; a single car waits at a corner.
local function in_a_line(car)
	local ok, n = pcall(function()
		local count = 0
		for _, other in ipairs(GetObjects{ classes = "RoadVehicle", area = car:GetPos(), arearadius = 2500 }) do
			if other ~= car and other.speed == 0 then count = count + 1 end
		end
		return count
	end)
	return ok and n >= 2
end
local function has_metro()
	local ok, n = pcall(function() return CountBuildingsAndScaffs("MetroStation", UIPlayer, true) end)
	return ok and type(n) == "number" and n > 0
end

-- a number the game keeps about a place (all on a scale of about 0 to 100); nothing when it cannot be read
local function pollution_at(pos)
	local ok, v = pcall(function() return GetGridValue(Grids.Pollution.grid, GridsDesc.Pollution.grid_step, pos) end)
	return ok and type(v) == "number" and v or nil
end
local function safety_at(pos)
	local ok, v = pcall(GetAreaEffect, "Safety", pos)
	return ok and type(v) == "number" and v or nil
end
local function beauty_at(pos)
	local ok, v = pcall(GetBeautyCondition, pos)
	return ok and type(v) == "number" and v or nil
end
local function place_of(o)	-- where a building or a person stands; nothing when it is nowhere
	if type(o) ~= "table" then return end
	local ok, pos = pcall(o.GetLogicPos or o.GetPos, o)
	if not ok or not pos then return end
	local ok2, none = pcall(InvalidPos)
	if ok2 and pos == none then return end
	return pos
end

-- the island's average pay, worked out once for one moment of the game (the game's own sum walks everybody)
local pay_when, pay_avg = false, 0
-- island-wide figures are worked out again after a few days of game time, not at every look
local function stale(when, now)
	return when == false or now < when or now - when > 5000
end
local function average_pay()
	local now = GameTime()
	if stale(pay_when, now) then
		local ok, v = pcall(GetCitizensAverageSalary)
		pay_when, pay_avg = now, ok and type(v) == "number" and v or 0
	end
	return pay_avg
end

-- the kinds of food the island has produced in the last twelve months, and the kinds it once produced and no
-- longer does (the game counts the first for how well people are fed: Citizen:GetFoodHappinessValue)
local food_when, food_have, food_gone = false, {}, {}
local function island_foods()
	local now = GameTime()
	if stale(food_when, now) then
		food_when, food_have, food_gone = now, {}, {}
		local foods, player = rawget(_G, "Foods"), rawget(_G, "UIPlayer")
		if type(foods) == "table" and player then
			for i = 1, #foods do
				local word = SAY.food[foods[i]] and foods[i]
				if word then
					local ok, year = pcall(player.GetBalanceValue, player, "yearly", "output_production", foods[i])
					local ok2, ever = pcall(player.GetBalanceValue, player, "total", "output_production", foods[i])
					if ok and type(year) == "number" and year > 0 then
						food_have[#food_have + 1] = word
					elseif ok2 and type(ever) == "number" and ever > 0 then
						food_gone[#food_gone + 1] = word
					end
				end
			end
		end
	end
	return food_have, food_gone
end

---------------------------------------------------------------------------------------------------
-- chance
--
-- Everything true of a person goes into one list, each with a weight, and one is drawn. The draw is a race:
-- every topic gets its own number from the person, the season and the click, and waits a time that falls with
-- its weight; the first one in is said. A topic's chance is its share of all the weight, and a topic that
-- comes or goes (the person walks out of the smoke) changes what is said only if it was, or becomes, the winner.
-- Whole numbers only: the game's Lua has no fractions.

-- a thousand times -ln((k + 0.5) / 128), k = 0 .. 127
local RACE = {
	5545, 4447, 3936, 3599, 3348, 3147, 2980, 2837, 2712, 2601, 2501, 2410, 2326, 2249, 2178, 2111,
	2049, 1990, 1934, 1882, 1832, 1784, 1739, 1695, 1653, 1613, 1575, 1538, 1502, 1468, 1434, 1402,
	1371, 1340, 1311, 1282, 1255, 1228, 1201, 1176, 1151, 1126, 1103, 1079, 1057, 1034, 1013, 991,
	970, 950, 930, 910, 891, 872, 854, 836, 818, 800, 783, 766, 749, 733, 717, 701,
	685, 670, 655, 640, 625, 611, 596, 582, 568, 555, 541, 528, 515, 502, 489, 476,
	464, 451, 439, 427, 415, 404, 392, 380, 369, 358, 347, 336, 325, 314, 303, 293,
	282, 272, 262, 252, 242, 232, 222, 212, 203, 193, 184, 175, 165, 156, 147, 138,
	129, 120, 111, 103, 94, 86, 77, 69, 60, 52, 44, 36, 28, 20, 12, 4,
}
local function mix(a, b)	-- two numbers into one under 1000003
	local h = ((a % 1000003) * 1103 + b % 1000003) % 1000003
	return (h * 2039 + 7) % 1000003
end
local key_numbers = {}
local function key_number(key)
	local n = key_numbers[key]
	if not n then
		n = 7
		for i = 1, #key do n = (n * 31 + string.byte(key, i)) % 1000003 end
		key_numbers[key] = n
	end
	return n
end
local function race_place(h, k)	-- 1 .. 128, evenly, and not in step for two different k
	local t = ((h % 46337) + 1) * ((k % 46337) + 1)
	local m = (t / 256) % 1000003
	local t2 = ((m % 46337) + 1) * (((m / 46337 + k + h / 46337) % 46337) + 1)
	return 1 + (t2 / 4096) % 128
end

local function month_length()
	local len = rawget(_G, "MonthLength")
	return type(len) == "number" and len > 0 and len or 1
end
local function year_length()
	local len = rawget(_G, "YearLength")
	return type(len) == "number" and len > 0 and len or 12 * month_length()
end

---------------------------------------------------------------------------------------------------
-- a line, with the person's own words put in

-- "{pay}" and the like; nothing when a word is missing
local function fill(text, words)
	if not text then return end
	local missing = false
	if SAY ~= ENGLISH then text = string.gsub(text, "^<%l+>", "") end
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = words[k]
		if k == "ago2" and words.ago then v = second_form[words.ago] or words.ago end
		if v == nil then missing = true return "" end
		return tostring(v)
	end)
	-- "cansad[o|a]": as a man or as a woman says it
	if SAY ~= ENGLISH and string.find(out, "[", 1, true) then
		out = string.gsub(out, "%[([^%[%]|]*)|([^%[%]|]*)%]", function(he, she) return words.she and she or he end)
	end
	if not missing then return out end
end

-- one line out of a list, the same one for the same number; a line that cannot be filled in gives way to the next
-- One line of a list, or nil. The language file invites players to take lines out, and this game ends on "% 0".
local function nth_of(list, n)
	if list and #list > 0 then return list[1 + n % #list] end
end
local function pick(list, first, n, words, fits)
	local count = #list - first + 1
	if count < 1 then return end
	for try = 0, count - 1 do
		local raw = list[first + (n + try) % count]
		if not fits or fits(raw) then
			local text = fill(raw, words)
			if text then return text end
		end
	end
end

local function capital(text)
	local first = SAY.capital and SAY.capital[string.sub(text, 1, 2)]	-- (é, ś and the like are two bytes long)
	if first then return first .. string.sub(text, 3) end
	if not string.find(text, "^[a-z]") then return text end	-- (a byte of a longer letter, Korean say, must stay as it is)
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end
-- a label inside a longer one: only its first letter gets small, and none at all where nouns keep their capital (German)
local function small(text)
	if SAY.keeps_capitals or not string.find(text, "^[A-Z]") then return text end
	return string.lower(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

--@diary.lua

---------------------------------------------------------------------------------------------------
-- everything true of a person

local NEEDS = { "home", "work", "food", "care", "safety" }
local NEED_OF = {	-- the topic that speaks of a need -> the need whose months and numbers go into its line
	home = "home", work = "work", food = "food", care = "care", safety = "safety",
	c_home = "home", c_food = "food", c_care = "care", c_safety = "safety",
	t_home = "home", t_food = "food", t_care = "care",
}
local FACTIONS = { "capitalists", "communists", "intellectuals", "religious", "militarists", "environmentalists",
	"nationalists", "loyalists" }
-- the game's flag, our topic, whether it is the kind people run from, and the most months one can last
local DISASTERS = {
	{ "Hurricane", "hurricane", true, 2 }, { "Tornadoes", "tornado", true, 2 }, { "Tsunami", "tsunami", true, 2 },
	{ "Volcano", "volcano", true, 2 }, { "Earthquake", "earthquake", true, 2 }, { "Drought", "drought", false, 18 },
	{ "OilSpill", "oilspill", false, 18 },
}
-- The game's flag alone is not believed: a save made while the ground shook can keep its flag for ever. A
-- disaster counts when the game was also heard announcing it, in this sitting, not too long ago.
local ANNOUNCED = { Hurricane = "hurricane", Tornado = "tornado", TornadoOutbreak = "tornado", Tsunami = "tsunami",
	Volcano = "volcano", Earthquake = "earthquake", Drought = "drought", OilSpill = "oilspill" }
G.began = G.began or {}	-- our topic -> the game time it was announced
function OnMsg.DisasterStart(kind)
	local topic = ANNOUNCED[kind or false]
	if topic then
		G.began[topic] = GameTime()
		local ok, err = pcall(island_event, topic)
		if not ok then fail(err) end
	end
end
function OnMsg.DisasterEnd(kind)
	local topic = ANNOUNCED[kind or false]
	if topic then G.began[topic] = nil end
end
local EDICTS = {
	{ "Prohibition", "prohibition" }, { "MartialLaw", "martial_law" }, { "BookBBQ", "book_bbq" },
	{ "ContraceptionBan", "contraception_ban" }, { "Conscription", "conscription" }, { "SecretPolice", "secret_police" },
	{ "Wiretapping", "wiretapping" }, { "Inquisition", "inquisition" }, { "FoodforthePeople", "food_for_people" },
	{ "SocialSecurity", "social_security" }, { "LiteracyProgram", "literacy" }, { "MardiGras", "mardi_gras" },
	{ "TaxCut", "tax_cut" }, { "FreeHouses", "free_houses" }, { "PrintMoney", "print_money" },
	{ "NuclearTestingApprovalAct", "nuclear_test" }, { "AntiLitterOrdnance", "anti_litter" },
	{ "SensitivityTraining", "sensitivity" }, { "SameSexMarriages", "same_sex_marriage" }, { "PapalVisit", "papal_visit" },
	{ "NationalDay", "national_day" }, { "PolitEducation", "polit_education" }, { "IdeologyBook", "ideology_book" },
	{ "Amnesty", "amnesty" }, { "AirPollutionStandards", "air_standards" },
}
local EDICT_OF = {}
for i = 1, #EDICTS do EDICT_OF[EDICTS[i][2]] = EDICTS[i][1] end
-- no more than this much weight for all the topics of one kind together, so that five edicts in force, or a
-- long list of small good things, do not crowd out the rest of a life
local CAP = { edict = 16, faction = 10, character = 8, good = 45, self = 60, old = 30 }

if not TOPICS.c_day and MORE_CHILD["wander"] then TOPICS.c_day = MORE_CHILD["wander"] end	-- (a language's own: assemble.py)

-- How a person is treated: "toddler" (to the game: under four), "child" (four to twelve), "teen" (thirteen and
-- still a child to the game), "adult". And their age in years, when it can be told.
local function band_of(c)
	local ok, age = pcall(c.Age, c)
	age = ok and type(age) == "number" and age or nil
	if c.is_toddler then return "toddler", age end
	if c.is_child then return (age and age >= 13) and "teen" or "child", age end
	return "adult", age
end

-- Everything a line may want to know about the person:
--   st.band, st.age       how old (see band_of)
--   st.seed               the same number for the same person
--   st.words              what goes into the braces
--   st.needs              the five needs the person is in, st.need the first of them, st.months / st.many by need
--   st.topics             everything true of the person: { key, weight, kind }
--   st.bad, st.good       the same person's facts as clauses for "but" and "and"
-- (Somebody under arrest or locked up speaks of that and of nothing else: no supper at home, no Sunday walk.)
local CUSTODY = { arrested_now = true, in_prison = true, in_camp = true, h_inside = true, h_inside_nowork = true, h_arrested2 = true }
local function look_at(c)
	local st = { seed = seed_of(c), words = {}, needs = {}, months = {}, many = {}, topics = {}, bad = {}, good = {} }
	st.band, st.age = band_of(c)
	local band, age = st.band, st.age
	local adult, child, teen, toddler = band == "adult", band == "child", band == "teen", band == "toddler"
	local w, T = st.words, st.topics
	w.she = c.gender == "Female" or nil
	local function add(key, weight, kind)
		if TOPICS[key] and weight and weight > 0 then T[#T + 1] = { key = key, w = weight, kind = kind } end
	end
	local function bad(key) if CLAUSES[key] then st.bad[#st.bad + 1] = key end end
	local function good(key) if CLAUSES[key] then st.good[#st.good + 1] = key end end

	-- what the diary knows (see remember): a topic that brings its own words and its own label
	local function past(key, weight, words, label)
		if TOPICS[key] or key == "h_year" or key == "h_life" then
			T[#T + 1] = { key = key, w = weight, words = words, label = label }
		end
	end

	local people = rawget(_G, "g_T4PEOPLE")
	local line = type(people) == "table" and type(people.poor_below) == "number" and people.poor_below or 40
	local hp = type(c.happiness) == "table" and c.happiness or {}
	local function val(h) return type(hp[h]) == "number" and hp[h] or nil end
	local function low(h) local v = val(h) return v ~= nil and v < line end
	local function high(h) local v = val(h) return v ~= nil and v >= 70 end
	local function sore(h) local v = val(h) or line return 20 + (line - v) + (v < 10 and 30 or 0) end	-- how much a low feeling weighs
	local overall
	do
		local ok, v = pcall(c.GetOverallHappiness, c)
		overall = ok and type(v) == "number" and v or nil
	end
	local year, month = year_length(), month_length()

	-- home, work, pay
	local home = alive(c.home) and c.home or nil
	local shack = home and home:IsKindOf("Shack")
	local real_home = home and not shack
	local work = alive(c.workplace) and c.workplace or nil
	local pay = 0
	do
		local ok, v = pcall(c.GetSalary, c)
		if ok and type(v) == "number" then pay = v end
	end
	if pay > 0 then w.pay = pay end
	if adult then w.work = shown_name(work) end
	if real_home then w.home = shown_name(home) end
	if age then w.age = SAY.age and SAY.age(age) or age end

	-- the five needs, as the people page counts them
	local needs = st.needs
	if not real_home then needs[#needs + 1] = "home" end
	if adult and c:IsKindOf("Unemployed") then needs[#needs + 1] = "work" end
	if low("FoodQuality") then needs[#needs + 1] = "food" end
	if low("HealthCare") then needs[#needs + 1] = "care" end
	if low("CrimeSafety") then needs[#needs + 1] = "safety" end
	st.need = needs[1]
	local in_need = {}
	for i = 1, #needs do in_need[needs[i]] = true end
	-- the people page's record of this person, if that file is counting
	local was_helped, back = false, false
	do
		local d = rawget(_G, "g_T4PeopleData")
		local p = SAY == ENGLISH and type(d) == "table" and type(d.P) == "table" and d.P[c]	-- (what is said about that page's records is written in English only)
		if type(p) == "table" then
			for i = 1, #NEEDS do
				local need = NEEDS[i]
				if in_need[need] then
					local since = p[need]
					if type(since) == "number" and type(d.month) == "number" then
						local wait = d.month - since + 1
						if wait >= 2 then st.months[need] = wait end
					end
					if p["was_" .. need] then back = back or need end
					local many = type(d.now) == "table" and d.now[need]
					if type(many) == "number" and many >= 3 then st.many[need] = many end
				elseif p["was_" .. need] then
					was_helped = true
				end
			end
		end
	end
	st.back = back

	-- where they are standing, when they are out of doors
	local here = (not c.holder) and place_of(c) or nil
	local smoke_here = here and (pollution_at(here) or 0) >= 45
	local presidente
	do
		local avatar = rawget(_G, "g_Avatar")
		if here and living(avatar) and not avatar.holder then
			local there = place_of(avatar)
			if there then
				local ok, far = pcall(here.Dist2D, here, there)
				if ok and type(far) == "number" and far <= 6000 then presidente = true end
			end
		end
	end
	local alarm, disasters = false, {}	-- is it the kind people run from; the topics of the ones going on
	do
		local d = rawget(_G, "Disasters")
		local active = type(d) == "table" and type(d.active) == "table" and d.active
		if active then
			local now = GameTime()
			for i = 1, #DISASTERS do
				local d = DISASTERS[i]
				local on = active[d[1]]
				if type(on) == "table" then on = #on > 0 end	-- tornadoes: a list of them
				local began = G.began[d[2]]
				if on and type(began) == "number" and now >= began and now - began <= d[4] * month then
					disasters[#disasters + 1] = d[2]
					if d[3] then alarm = true end
					if adult then add(d[2], 80, "place") end
				end
			end
			-- buildings on fire: the game keeps the list of them
			if type(active.Fires) == "table" and #active.Fires > 0 then
				disasters[#disasters + 1] = "fire"
				if adult then add("fire", 30, "place") end
			end
		end
		local fight = rawget(_G, "g_Conflict")
		if type(fight) == "table" and fight.type ~= "street_riots" then	-- an uprising, a rebel attack, a coup
			disasters[#disasters + 1] = "uprising"
			alarm = true
			if adult then add("uprising", 100, "place") end
		end
	end

	------------------------------------------------------------ the very young
	if not adult then
		-- what a child's line may take for granted: a mother, a father (the game's parent and that parent's
		-- husband or wife), a school
		local parent = living(c.parent) and c.parent or nil
		local other = parent and living(parent.spouse) and parent.spouse or nil
		st.mama = (parent and parent.gender == "Female") or (other and other.gender == "Female") or false
		st.papa = (parent and parent.gender == "Male") or (other and other.gender == "Male") or false
		st.school = (child or teen) and work and true or false
		st.fits = function(text)
			return (st.mama or not tells_of(text, "m")) and (st.papa or not tells_of(text, "p"))
		end
	end
	if toddler then
		add("baby", 30)
		if low("FoodQuality") then add("baby_hungry", 20) end
		if low("HealthCare") then add("baby_sick", 20) end
		if not real_home then add("baby_home", 20) end
		return st
	end

	------------------------------------------------------------ children and teens
	if child or teen then
		local function need_weight(need) return 25 + Min(st.months[need] or 0, 20) end
		add("c_day", teen and 15 or 25)	-- an ordinary day: what a child thinks about when nothing is the matter
		if in_need.home then add(teen and "t_home" or "c_home", need_weight("home"), "need") end
		if in_need.food then add(teen and "t_food" or "c_food", need_weight("food"), "need") end
		if in_need.care then add(teen and "t_care" or "c_care", need_weight("care"), "need") end
		if work then
			w.school = shown_name(work)
			local ok, open = pcall(work.IsWorking, work)
			if ok and open then add(teen and "t_school" or "c_school", 12) end
		elseif child and age and age >= 6 then
			add("c_no_school", 14)
		end
		local parent = living(c.parent) and c.parent or nil
		if parent then
			local pw = alive(parent.workplace) and parent.workplace or nil
			if child then
				if pw and not parent.is_child then
					w.parentwork = shown_name(pw)
					add("c_parent_work", 10)
				elseif parent:IsKindOf("Unemployed") then
					add("c_parent_no_work", 14)
				end
				local kin = 0
				if type(parent.children) == "table" then
					for i = 1, #parent.children do
						if living(parent.children[i]) then kin = kin + 1 end
					end
				end
				if kin > 1 then add("c_siblings", 8) else add("c_only", 6) end
			else
				add("t_family", 10)
			end
		end
		if teen then
			add("stray", 14, "self")
			add("t_future", 14)
			add("t_bored", low("Entertainment") and 20 or 8)
		end
		local pretty = here and (beauty_at(here) or 0) >= 75
		if child then
			if in_need.safety then add("c_safety", 30, "need") end
			if smoke_here then add("c_pollution", 60, "place") end
			if presidente then add("c_presidente", 45, "place") end
			if pretty then add("c_pretty", 20, "place") end
			if alarm then add("c_disaster", 80, "place") end
			if within(c.last_time_family_arrested, 5 * year) then
				add("c_family_arrested", within(c.last_time_family_arrested, year) and 50 or 20)
			end
		else
			-- thirteen and over: what grown people say about a place, less the lines that need a job or a marriage
			if in_need.safety then add("safety", 30, "need") end
			if smoke_here then add("pollution_here", 60, "place") end
			if presidente then
				local respect = val("Respect") or 50
				add(respect >= 60 and "presidente_near_fan" or respect < line and "presidente_near_foe" or "presidente_near", 70, "place")
			end
			if pretty then add("pretty_here", 20, "place") end
			for i = 1, #disasters do add(disasters[i], disasters[i] == "fire" and 30 or 80, "place") end
		end
		if child then
			if high("FoodQuality") then add("c_fed", 10, "good") end
			if real_home and high("Housing") then add("c_good_home", 10, "good") end
			if high("CrimeSafety") then add("c_safe", 8, "good") end
		end
		if overall and overall >= 55 then
			add(teen and "t_content" or "c_content", 20, "good")
		elseif overall and overall < 40 and #needs == 0 then
			add(child and "c_unhappy" or "t_bored", 20)
		end
		remember(c, st, past)
		return st
	end

	------------------------------------------------------------ adults
	local old = age and age >= 60
	local retired = c:IsKindOf("Retiree")
	local spouse = living(c.spouse) and c.spouse or nil
	if spouse then w.spouse = first_name(spouse) end

	add("stray", 26)	-- nothing in particular: not every thought is about something

	-- the five needs
	local heavy = #needs >= 3
	for i = 1, #needs do
		local need = needs[i]
		local months = st.months[need] or 0
		local weight = 50 + Min(months, 40)	-- one need: about one thought in three; it does not grow without end
		if need == "food" and (val("FoodQuality") or line) < 15 then weight = weight * 3 end
		if need == "home" and not home then weight = weight + 15 end
		if heavy then weight = weight * 2 end
		add(need, weight, "need")
		bad("n_" .. need)
	end
	if heavy then add("overwhelmed", 250, "need") end
	if back then add("back", 35, "need") end

	-- what they are unhappy with
	if low("Liberty") then add("liberty", sore("Liberty"), "feeling") bad("n_liberty") end
	if low("Entertainment") then
		local price = door_price("Fun")
		if not price then
			add("fun_none", sore("Entertainment"), "feeling")
		elseif pay < price then
			w.price = price
			add("fun_priced", sore("Entertainment"), "feeling")
		else
			add("fun", sore("Entertainment"), "feeling")
		end
		bad("n_fun")
	end
	if low("Religion") then
		add(door_price("Faith") and "faith" or "faith_none", sore("Religion"), "feeling")
		bad("n_faith")
	end
	if work and low("JobSatisfaction") then add("job", sore("JobSatisfaction"), "feeling") bad("n_job") end
	if real_home and low("Housing") then add("housing", sore("Housing"), "feeling") bad("n_housing") end
	if low("Respect") then add("respect", sore("Respect"), "feeling") bad("n_respect") end
	if low("Cosset") then add("luxury", sore("Cosset") / 2, "feeling") bad("n_luxury") end
	local smoke_home = real_home and (pollution_at(place_of(home)) or 0) >= 45
	local smoke_work = work and (pollution_at(place_of(work)) or 0) >= 45
	local dull = low("Environment")
	if smoke_home then add("pollution_home", 25 + (dull and sore("Environment") or 0), "feeling") bad("n_pollution") end
	if smoke_work then add("pollution_work", 20 + (dull and sore("Environment") or 0), "feeling") end
	if dull and not smoke_home and not smoke_work then add("ugly", sore("Environment"), "feeling") end

	-- where they are standing
	if here then
		local at_own = (smoke_home and c.holder == home) or (smoke_work and c.holder == work)
		if smoke_here and not at_own then add("pollution_here", 70, "place") end
		if (safety_at(here) or 100) < 30 then add("unsafe_here", 40, "place") end
		if (beauty_at(here) or 0) >= 75 then add("pretty_here", 20, "place") end
		if presidente then
			local respect = val("Respect") or 50
			add(respect >= 60 and "presidente_near_fan" or respect < line and "presidente_near_foe" or "presidente_near", 70, "place")
		end
	end

	-- what has happened to them
	local jailed = c.prison or c.inside_labor_camp or c.arrested
	if jailed then	-- (the game marks a person as arrested until they are through the gate)
		if c.arrested and not c.inside_labor_camp then add("arrested_now", 220, "record")
		elseif c.inside_labor_camp or alive(c.prison) and c.prison:IsKindOf("LaborCamp") then add("in_camp", 220, "record")
		else add("in_prison", 220, "record") end
	end
	if not jailed and c:IsKindOf("Criminal") then add("crime_work", 90, "record") end	-- a line of work like another
	if within(c.fired_time, 6 * month) then add("fired_recently", 50, "record") end
	if within(c.evicted_time, 6 * month) then add("evicted_recently", 50, "record") end
	if not jailed and within(c.last_time_arrested, 5 * year) then
		add("arrested_before", within(c.last_time_arrested, year) and 50 or 20, "record")
	end
	if within(c.last_time_family_arrested, 5 * year) then
		add("family_arrested", within(c.last_time_family_arrested, year) and 40 or 15, "record")
	end
	if within(c.last_time_family_killed, 5 * year) then
		add("family_killed", within(c.last_time_family_killed, year) and 120 or 40, "record")
	elseif within(c.near_kill, 3 * year) then
		add("saw_killing", within(c.near_kill, year) and 55 or 25, "record")
	end
	if within(c.last_time_bribed, 3 * year) or within(c.last_time_bribed_during_strike, 3 * year) then add("bribed", 20, "record") end
	if within(c.last_time_family_bribed, 3 * year) then add("family_bribed", 12, "record") end
	if within(c.last_time_given_medal, 3 * year) then add("medal", 20, "record") end
	if c.heretic or within(c.last_time_family_heretic, 5 * year) then add("heretic", 30, "record") end
	if within(c.protest_time, year) then add("protested", 20, "record") end
	if within(c.last_time_at_movies, year) then add("movies", 10, "record") end
	if within(c.speech_time, 3 * month) then add("speech", 30, "record") end
	if c.positive_vote then add("voted_for", 8, "record") end

	-- the laws in force
	do
		local on = rawget(_G, "ActiveEdicts")
		if type(on) == "table" then
			for i = 1, #EDICTS do
				if on[EDICTS[i][1]] then add(EDICTS[i][2], 10, "edict") end
			end
		end
	end
	local pension = type(rawget(_G, "ActiveEdicts")) == "table" and ActiveEdicts.SocialSecurity

	-- money and home
	local avg = average_pay()
	local pay_low = work and pay > 0 and avg > 0 and pay * 100 < avg * 65
	local pay_high = work and pay > 0 and avg > 0 and pay * 100 > avg * 150
	if pay_low then add("pay_low", 16, "self") bad("n_pay") end
	if pay_high then add("pay_high", 10, "good") good("p_pay") end
	if work and pay > 0 and not pay_low and not pay_high then add("raise_hope", 6, "self") end
	local rent = home and type(home.rent) == "number" and home.rent or 0
	if real_home and rent > 0 and pay > 0 and not (type(rawget(_G, "ActiveEdicts")) == "table" and ActiveEdicts.FreeHouses) then
		w.rent = rent
		if rent * 10 >= pay * 3 then add("rent_heavy", 14, "self") bad("n_rent") end
	end
	-- on the road and under it
	local road, rides = time_on_road(c)
	if alive(c.car) and not jailed then
		if c.car.speed ~= 0 then add("road_driving", 40, "place")
		elseif in_a_line(c.car) then	-- (a car that merely stops at a corner is not stuck in traffic)
			add("road_now", 110, "place")
			if has_metro() then add("road_metro", 30, "place") end
		end
	elseif alive(c.holder) and c.holder:IsKindOf("MetroStation") then add("metro_now", 60, "place")
	elseif rides then add("metro", 14, "good") end
	if rides then good("p_metro") end
	if road >= 1250 and not c.working_car then bad("n_road") end
	if real_home and work and road < 400 and not c.car then	-- (the lines about a long way to work are about walking it)
		local a, b = place_of(home), place_of(work)
		if a and b then
			local ok, far = pcall(a.Dist2D, a, b)
			if ok and type(far) == "number" then
				if far >= 20000 then add("commute_far", 12, "self") bad("n_far")
				elseif far <= 4000 then add("commute_near", 5, "self") good("p_near") end
			end
		end
	end

	-- family
	local kids, grown, grown_working, widowed = 0, 0, false, false	-- kids: the ones still children
	if type(c.thoughts) == "table" then
		for i = 1, (type(c.MaxThoughtsLog) == "number" and c.MaxThoughtsLog or 8) do
			if c.thoughts[i] == "spouse death" then widowed = true end
		end
	end
	if type(c.children) == "table" then
		for i = 1, #c.children do
			local k = c.children[i]
			if living(k) then
				if k.is_child or k.is_toddler then
					kids = kids + 1
				else
					grown = grown + 1
					if alive(k.workplace) then grown_working = true end
				end
			end
		end
	end
	if spouse then
		add("married", 10, "self")
		if w.spouse then good("p_spouse") end
		if age and age >= 50 and w.spouse then add("long_married", 10, "good") end
	elseif age and age >= 30 and kids + grown == 0 and not widowed then
		-- as far as the game can tell, never married: nobody of theirs has died lately and they have no children
		add("single", 8, "self")
		bad("n_alone")
	end
	if kids >= 2 then w.kids = kids add("kids", 10, "self") elseif kids == 1 then add("one_kid", 8, "self") end
	if kids >= 2 then good("p_kids") elseif kids == 1 then good("p_kid") end
	if grown_working then add("proud_parent", 8, "good") end
	if c.is_pregnant then add("pregnant", 30, "self") end

	-- age and standing
	if age and age >= 18 and age <= 24 then add("young_adult", 8, "self") end
	if c:IsKindOf("Student") then add("student", 14, "self") end
	local schooling = c.education
	if (schooling == "None" or not schooling) and age and age >= 18 and not c:IsKindOf("Student") then add("no_schooling", 8, "self") end	-- (a student is getting some)
	if schooling == "College" then add("educated", 8, "self") end
	if work and schooling and schooling ~= "None" and mix(st.seed, 131) % 300 == 0 then add("clerk", 14, "self") end
	local origin = c.origin
	local nations = rawget(_G, "Nations")
	if type(origin) == "string" and origin ~= "Tropico" and type(nations) == "table" and nations[origin] then
		w.country = SAY.country(origin)
		st.foreign = true
		add("immigrant", 10, "self")
		if overall and overall >= 60 then add("new_citizen", 10, "good") end
	end
	if retired then
		add(pension and "retired" or "retired_poor", pension and 14 or 20, "self")
		if pension then good("p_pension") end
	end
	if old then
		add("old", 14, "old")
		if not st.foreign then add("old_memories", 8, "old") end	-- they speak of the island long ago
		add("old_young", 6, "old")
		if not spouse then add("old_alone", 10, "old") end
		if work and not retired then add("old_working", 12, "old") end
		if high("HealthCare") then add("healthy_old", 10, "good") end
		bad("n_old")
	end

	-- character: the game's three numbers, each from 0 to 5
	local function trait(v, top, bottom)
		if type(v) ~= "number" then return end
		if v >= 5 then add(top, 6, "character") elseif v <= 0 then add(bottom, 6, "character") end
	end
	trait(c.intelligence, "smart", "dim")
	trait(c.courage, "brave", "timid")
	trait(c.leadership, "leader", "follower")

	-- politics
	if type(c.factions) == "table" then
		for i = 1, #FACTIONS do
			local level = c.factions[FACTIONS[i]]
			if level then add("f_" .. FACTIONS[i], 4 + (type(level) == "number" and level or 0) * 2, "faction") end
		end
	end

	-- what is going well
	if real_home then
		if high("Housing") then add("good_home", 10, "good") good("p_home")
		elseif #needs > 0 then good("p_roof") end
	end
	if work then
		if high("JobSatisfaction") then add("likes_job", 10, "good") good("p_job")
		else
			add("has_work", 5, "good")
			if #needs > 0 then good("p_work") end
		end
	end
	if high("FoodQuality") then add("well_fed", 10, "good") good("p_food") end
	if high("HealthCare") then add("good_doctor", 10, "good") good("p_care") end
	if high("CrimeSafety") then add("feels_safe", 10, "good") good("p_safety") end
	if high("Liberty") then add("free", 10, "good") good("p_liberty") end
	if high("Entertainment") then add("good_fun", 10, "good") good("p_fun") end
	if high("Religion") then add("devout", 10, "good") good("p_faith") end
	if high("Environment") then add("nice_place", 10, "good") good("p_place") end
	if (val("Respect") or 0) >= 70 then add("fan", 10, "good") good("p_respect") end
	if was_helped and #needs == 0 then add("helped", 25, "good") good("p_helped") end
	local have, gone = island_foods()
	if #have >= 1 and not in_need.food then
		w.food = SAY.food[have[1 + mix(st.seed, 3) % #have]]
		good("p_kind")
		if #have >= 5 then add("food_kinds", 8, "good") end
	end
	if #gone >= 1 then
		local kind = gone[1 + mix(st.seed, 5) % #gone]
		w.gone = SAY.gone and SAY.gone[kind] or SAY.food[kind]
		bad("n_gone")
	end
	if overall then
		if overall >= 60 then add("content", 18, "good")
		elseif overall < 35 and #needs == 0 then add("miserable", 25, "feeling") end
	end

	remember(c, st, past)
	if jailed then
		local n = 0
		for i = 1, #T do
			if CUSTODY[T[i].key] then n = n + 1 T[n] = T[i] end
		end
		for i = #T, n + 1, -1 do T[i] = nil end
		return st
	end

	-- one thing weighed against another
	if #st.bad >= 1 and #st.good >= 1 and CLAUSES.but_closers then T[#T + 1] = { key = "but", w = 30, kind = "pair" } end
	if #st.good >= 2 and CLAUSES.and_closers then T[#T + 1] = { key = "and", w = 22, kind = "pair" } end
	return st
end

-- one topic out of everything true of the person (see "chance"); `turn` is the season and the click
local function draw_topic(st, turn)
	local T = st.topics
	if #T == 0 then return end
	local sums = {}
	local past, pasts, rest = 0, 0, 0
	for i = 1, #T do
		local kind = T[i].kind
		if kind and CAP[kind] then sums[kind] = (sums[kind] or 0) + T[i].w end
		if T[i].words then past, pasts = past + T[i].w, pasts + 1 end
	end
	for kind, sum in pairs(sums) do rest = rest + Min(sum, CAP[kind]) end
	for i = 1, #T do if not T[i].words and not CAP[T[i].kind or false] then rest = rest + T[i].w end end
	-- What the diary knows gets a share that grows with how much there is: one thing to tell is about one click in
	-- seven, five or more are one in three, and never much more than that.
	local share = Min(Max(past, rest * (Min(pasts, 5) + 1) / 12), Max(20, rest * 6 / 10))
	local best, at
	for i = 1, #T do
		local t = T[i]
		local weight = t.w
		local cap = t.kind and CAP[t.kind]
		if t.words then weight = Max(1, MulDivRound(weight, share, past))
		elseif cap and sums[t.kind] > cap then weight = Max(1, MulDivRound(weight, cap, sums[t.kind])) end
		t.said = weight
		local wait = RACE[race_place(turn, key_number(t.key))] * 1000 / weight
		if not best or wait < best then best, at = wait, i end
	end
	return T[at].key, T[at]
end

-- A complaint goes best with a comfort of the same kind: "The job is far, but the pay is good."
local GOES_WITH = {
	n_far = { "p_pay", "p_job", "p_metro" }, n_road = { "p_pay", "p_job", "p_home", "p_spouse" }, n_pay = { "p_job", "p_near" }, n_job = { "p_pay", "p_near" },
	n_rent = { "p_home", "p_place", "p_safety" }, n_gone = { "p_kind" }, n_housing = { "p_place", "p_safety", "p_near" },
	n_pollution = { "p_home", "p_near", "p_pay" }, n_home = { "p_work", "p_job", "p_pay" },
	n_work = { "p_home", "p_roof", "p_spouse" }, n_old = { "p_pension", "p_kids", "p_kid", "p_spouse", "p_care" },
	n_alone = { "p_job", "p_home" }, n_fun = { "p_pay", "p_safety" }, n_luxury = { "p_pay", "p_food" },
	n_liberty = { "p_safety" }, n_respect = { "p_liberty" }, n_safety = { "p_home", "p_pay" },
	n_care = { "p_food" }, n_food = { "p_care" }, n_faith = { "p_fun" },
}
-- two comforts that say the same thing twice
local SAME_THING = { p_work = { p_pay = true, p_near = true, p_job = true }, p_home = { p_roof = true } }
local function same_thing(a, b)
	return a == b or (SAME_THING[a] and SAME_THING[a][b]) or (SAME_THING[b] and SAME_THING[b][a]) or false
end

-- "The job is far, but the pay is good." / "The pay is good and the street is quiet."
local function pair_line(st, kind, n)
	local words = st.words
	local function clause(key, k)
		local list = CLAUSES[key]
		return list and pick(list, 1, k, words)
	end
	local text
	if kind == "but" then
		local a, b = st.bad[1 + n % #st.bad], st.good[1 + (n / 7) % #st.good]
		-- three times in four, a pair that belongs together, when the person has one
		if (n / 5) % 4 ~= 0 then
			if not st.matched then
				local has, list = {}, {}
				for i = 1, #st.good do has[st.good[i]] = true end
				for i = 1, #st.bad do
					local with = GOES_WITH[st.bad[i]]
					for j = 1, with and #with or 0 do
						if has[with[j]] then list[#list + 1] = { st.bad[i], with[j] } end
					end
				end
				st.matched = list
			end
			if #st.matched > 0 then
				local m = st.matched[1 + (n / 19) % #st.matched]
				a, b = m[1], m[2]
			end
		end
		-- what the island has stopped growing goes with what it still grows
		if a == "n_gone" and CLAUSES.p_kind and words.food then b = "p_kind" end
		local first, second = clause(a, n / 13), clause(b, n / 29)
		if not first or not second then return end
		text = capital(first) .. ((n / 3) % 2 == 0 and SAY.but or SAY.but_least or SAY.but) .. second .. "."
		if (n / 11) % 3 == 0 then text = text .. " " .. (fill(nth_of(CLAUSES.but_closers, n / 17), words) or "") end
	else
		local count = #st.good
		local i = n % count
		local j = (i + 1 + (n / 7) % (count - 1)) % count
		for try = 1, count do	-- not the same thing twice ("I have a job and I like my job")
			if not same_thing(st.good[1 + i], st.good[1 + j]) then break end
			j = (j + 1) % count
		end
		if same_thing(st.good[1 + i], st.good[1 + j]) then return end
		local first, second = clause(st.good[1 + i], n / 13), clause(st.good[1 + j], n / 29)
		if not first or not second then return end
		text = capital(first) .. SAY.both .. (SAY.both_apart and capital(second) or second) .. "."
		if (n / 11) % 3 == 0 then text = text .. " " .. (fill(nth_of(CLAUSES.and_closers, n / 17), words) or "") end
	end
	return text
end

-- the line on the person's mind: one topic, by chance, out of everything true of them
local function mind_line(c, st, turn)
	local topic, entry = draw_topic(st, turn)
	st.topic = topic
	if not topic then return end
	local words = st.words
	local n = mix(turn, 77)
	if entry.words then	-- from the diary: its words go over the person's own
		words = setmetatable(entry.words, { __index = st.words })
		local text
		if topic == "h_year" then text = year_line(st.year, words, n)
		elseif topic == "h_life" then text = life_line(st.life[1], st.life[2], n, words)
		else text = pick(TOPICS[topic], 1, n, words, st.fits) end
		if not text then return end
		local label = entry.label and fill(entry.label, words)
		return (label and "(" .. label .. ") " or "") .. capital(text)
	end
	if topic == "but" or topic == "and" then return pair_line(st, topic, n) end
	local need = NEED_OF[topic] or (topic == "back" and st.back) or nil
	words.months, words.many = nil, nil
	if need then
		words.months = st.months[need] and months_text(st.months[need]) or nil
		words.many = st.many[need]
	end
	local fits = st.fits
	if st.band == "teen" and string.sub(topic, 1, 2) ~= "t_" and string.sub(topic, 1, 2) ~= "c_" then
		fits = function(text)
			return not tells_of(text, "g") and st.fits(text)
		end
	end
	local text = pick(TOPICS[topic], 1, n, words, fits)
	if not text and st.band == "toddler" then text = pick(TOPICS[topic], 1, n, words) end
	if not text then return end
	local label = LABELS[topic]
	if EDICT_OF[topic] then label = shown_name(rawget(_G, "Edict" .. EDICT_OF[topic])) or label end	-- the game's own name for it
	if not label then return text end
	if topic == "back" and LABELS[st.back] then label = label .. ", " .. small(LABELS[st.back]) end
	if need and words.months then label = label .. ": " .. words.months end
	return "(" .. label .. ") " .. text
end

---------------------------------------------------------------------------------------------------
-- the thought the panel asks for

-- the last person looked at, so that the eight lines of one panel are written from one look
local seen_who, seen_when, seen_roll, seen = false, false, false, false

local labels = {}	-- id -> the "(Label) " the game puts in front of its own text for it, or ""
local function label_of(id)
	local label = labels[id]
	if label then return label end
	label = ""
	local own = EventToText[id]
	if type(own) == "table" then own = own[1] end
	if type(own) == "string" then
		local ok, text = pcall(Translatef, own)
		if ok and type(text) == "string" then
			local found = string.match(text, "^(%b())")
			if found then label = found .. " " end
		end
	end
	labels[id] = label
	return label
end

-- "going to work" is said by the job: the lines of the person's own trade, then the ones anybody can say
local work_lines = {}
function forget_words() work_lines, seen_who = {}, false end
local function lines_for(c, id)
	if id == "going to work" then
		for i = 1, #GOING_TO_WORK do
			local class = GOING_TO_WORK[i][1]
			if c:IsKindOf(class) then
				local list = work_lines[class]
				if not list then
					list = {}
					for j = 2, #GOING_TO_WORK[i] do list[#list + 1] = GOING_TO_WORK[i][j] end
					local all = MORE[id] or {}
					for j = 1, #all do list[#list + 1] = all[j] end
					work_lines[class] = list
				end
				return list
			end
		end
	end
	return MORE[id]
end

local function turn_of(st)
	local span = month_length() * Max(1, type(G.mind_months) == "number" and G.mind_months or 3)
	local season = (GameTime() + st.seed % span) / span
	return mix(mix(st.seed, season), G.roll or 0)
end

local function state_of(c)
	local now = GameTime()
	if seen_who ~= c or seen_when ~= now or seen_roll ~= G.roll then
		local st = look_at(c)
		st.line = G.on_my_mind and mind_line(c, st, turn_of(st)) or false
		seen_who, seen_when, seen_roll, seen = c, now, G.roll, st
	end
	return seen
end

-- one of the game's own texts for an id, or one of ours, by number
local function one_of(c, index, id, slot, seed, list, only_ours, words, game, fits)
	local own = EventToText[id]
	local n_own = only_ours and 0 or (type(own) == "table" and #own or (own and 1 or 0))
	local n_ours = list and #list or 0
	if n_ours == 0 or n_own + n_ours < 2 then return game(c, index) end
	local n = (seed + slot * 7919) % (n_own + n_ours)
	if n < n_own then
		local text = type(own) == "table" and own[n + 1] or own
		if type(text) ~= "string" then return game(c, index) end
		return Translatef(text)
	end
	local text = pick(list, 1, n - n_own, words, fits)
	if not text then return game(c, index) end
	return text, true
end

local function slot_of(c, index)
	local log, max = c.thoughts, c.MaxThoughtsLog
	if type(log) ~= "table" or type(max) ~= "number" or index > max then return end
	local slot = 1 + (max + c.thoughts_index - index) % max
	return slot, log[slot]
end

-- where the log would only say that somebody went to eat or to bed, now and then (one time in five) it is a line about
-- nothing at all instead: "I saw a bug today." A child's only when going to bed or to play.
local IDLE = { ["going to rest"] = true, ["going to satisfy need: Food"] = true, ["going to satisfy need: Fun"] = true,
	["going to satisfy need: Faith"] = true }
local IDLE_CHILD = { ["going to rest"] = true, ["going to satisfy need: Fun"] = true }

local function thought(c, index, game)
	if G.test_fail then return G.test_fail.made_to_fail.on_purpose end	-- only a test sets this (true: a real error)
	local st = state_of(c)
	if st.line then
		if index == 1 then return st.line end
		index = index - 1
	end
	local slot, id = slot_of(c, index)
	if not id then return end
	if st.band == "toddler" then
		-- whatever the game logged for somebody under four (it logs which party they support), a toddler says
		-- what a toddler says
		local list = TOPICS.baby
		if not list then return game(c, index) end
		return pick(list, 1, st.seed + slot, st.words, st.fits) or pick(list, 1, st.seed + slot, st.words)
	end
	local idle, list = st.band == "child" and IDLE_CHILD or IDLE, nil
	if st.band == "child" then list = MORE_CHILD.wander else list = TOPICS.stray end
	if list and idle[id] then
		local n = mix(st.seed, slot * 37 + 5)
		if n % 5 == 0 then
			local text = pick(list, 1, n / 5, st.words, st.fits)
			if text and text ~= st.line then return text end
		end
	end
	if st.band ~= "adult" then
		-- a child says what was written for a child (the game's own lines were written for grown people); a child
		-- of thirteen or more says either, where the game's line can be a young person's
		local kid = MORE_CHILD[id]
		if not kid then return game(c, index) end
		local fits = st.fits
		if not st.school and id ~= "high school: study" then
			fits = function(text)
				return not tells_of(text, "s") and st.fits(text)
			end
		end
		local text, ours = one_of(c, index, id, slot, st.seed, kid, CHILD_ONLY[id] or st.band == "child", st.words, game, fits)
		if ours then text = label_of(id) .. text end
		if text == st.line then return game(c, index) end	-- never the same words twice in one panel
		return text
	end
	-- the newest line about something that keeps happening says so
	st.again = st.again or {}
	if st.again[id] == nil then st.again[id] = slot end
	if st.again[id] == slot then
		local text = again_line(c, st, id, slot)
		if text then return label_of(id) .. capital(text) end
	end
	local text, ours = one_of(c, index, id, slot, st.seed, lines_for(c, id), false, st.words, game)
	if not ours then return text end
	-- a few words more on the newest line about going somewhere, for one person in two
	if st.tail_slot == nil then
		st.tail_slot = false
		for i = 1, c.MaxThoughtsLog do
			local s, other = slot_of(c, i)
			if s and TAIL_IDS[other or false] then st.tail_slot = s break end
		end
	end
	if slot == st.tail_slot and (st.seed + slot) % 2 == 0 then
		local tails = TAILS[st.need or (st.topic == "content" and "content") or ""]
		if tails and not (st.need == "food" and id == "going to satisfy need: Food") then
			text = text .. " " .. (fill(nth_of(tails, st.seed + slot * 13), st.words) or "")
		end
	end
	return label_of(id) .. text
end

-- a tourist: more ways to say what the game logs, and nothing else
local function tourist_thought(c, index, game)
	local slot, id = slot_of(c, index)
	if not id then return end
	local list = MORE_TOURIST[id]
	if not list then return game(c, index) end
	local text, ours = one_of(c, index, id, slot, seed_of(c), list, false, { she = c.gender == "Female" or nil }, game)
	if ours then return label_of(id) .. text end
	return text
end

local unit_hooked, panel_hooked = false, false
local function games_own(fn)
	local hops = 0
	while G.inner[fn] and hops < 20 do fn, hops = G.inner[fn], hops + 1 end
	return fn
end
local function wrap_thoughts()
	local unit = rawget(_G, "Unit")
	local get = type(unit) == "table" and rawget(unit, "GetThought")
	if type(get) == "function" and unit_hooked ~= unit then
		unit_hooked = unit
		get = games_own(get)
		local ours = function(self, index, ...)
			if G.thoughts and not G.stopped and speaks() and type(index) == "number" and rawget(_G, "EventToText") then
				local group = self.people_group
				local say = group == "Tropicans" and thought or (group == "Tourists" and G.tourists) and tourist_thought
				if say then
					local ok, text = pcall(say, self, index, get)
					if ok then return text end
					fail(text)
				end
			end
			return get(self, index, ...)
		end
		G.inner[ours] = get
		unit.GetThought = ours
	end
	-- every click on a person is a new draw of what is on their mind
	local panel = rawget(_G, "InfoPanelThoughts")
	local set = type(panel) == "table" and rawget(panel, "SetObject")
	if type(set) == "function" and panel_hooked ~= panel then
		panel_hooked = panel
		set = games_own(set)
		local ours = function(self, ...)
			G.roll = ((G.roll or 0) + 1) % 1000000
			return set(self, ...)
		end
		G.inner[ours] = set
		panel.SetObject = ours
	end
end

---------------------------------------------------------------------------------------------------
-- for a test

-- what the panel would show for a person (newest first), and what the game alone would show
function T4CitizenThoughts(c)
	local unit = rawget(_G, "Unit")
	local get = games_own(unit.GetThought)
	local ours, games = {}, {}
	for i = 1, c.MaxThoughtsLog + 1 do
		local text = c:GetThought(i)
		if not text then break end
		ours[#ours + 1] = text
	end
	for i = 1, c.MaxThoughtsLog do
		local text = get(c, i)
		if not text then break end
		games[#games + 1] = text
	end
	return ours, games
end
-- the line on a person's mind right now (nothing when there is none), the topic it comes from, their first need
-- and how old they are treated as
function T4CitizenMind(c)
	local st = look_at(c)
	local text = mind_line(c, st, turn_of(st))
	return text, st.topic, st.need, st.band
end
-- everything true of a person right now: { key, w (its weight), said (its weight after the caps), kind }
function T4CitizenTopics(c)
	local st = look_at(c)
	draw_topic(st, turn_of(st))
	return st.topics, st
end
-- every line a person could say about one topic right now (filled in), and its label
function T4CitizenSay(c, topic)
	local st, out = look_at(c), {}
	local words = st.words
	local need = NEED_OF[topic] or (topic == "back" and st.back) or nil
	if need then
		words.months = st.months[need] and months_text(st.months[need]) or nil
		words.many = st.many[need]
	end
	if topic == "but" or topic == "and" then
		if (topic == "but" and #st.bad >= 1 and #st.good >= 1) or (topic == "and" and #st.good >= 2) then
			for n = 0, 39 do out[#out + 1] = pair_line(st, topic, mix(n, 5)) or "[not said]" end
		end
		return out
	end
	for i = 1, #st.topics do	-- a topic from the diary: with the words it brings
		local entry = st.topics[i]
		if entry.key == topic and entry.words then
			local with, list = setmetatable(entry.words, { __index = words }), TOPICS[topic] or {}
			if topic == "h_year" then for n = 0, 9 do out[#out + 1] = year_line(st.year, with, mix(n, 5)) end
			elseif topic == "h_life" then for n = 0, 5 do out[#out + 1] = life_line(st.life[1], st.life[2], mix(n, 5), with) end end
			for k = 1, #list do
				local text = fill(list[k], with)
				out[#out + 1] = text and capital(text) or ("[not said: " .. list[k] .. "]")
			end
			return out, entry.label and fill(entry.label, with)
		end
	end
	local list = TOPICS[topic] or {}
	for i = 1, #list do out[#out + 1] = fill(list[i], words) or ("[not said: " .. list[i] .. "]") end
	return out, LABELS[topic]
end
-- as if the player had clicked somebody again
function T4CitizenClick()
	G.roll = ((G.roll or 0) + 1) % 1000000
	return G.roll
end
-- every way this person could say one of the game's ids right now (ours only, filled in)
function T4CitizenWays(c, id)
	local st, out = look_at(c), {}
	local young = st.band ~= "adult" or (st.age and st.age < 18)
	local list = c.people_group == "Tourists" and MORE_TOURIST[id] or (young and MORE_CHILD[id]) or lines_for(c, id)
	for i = 1, list and #list or 0 do
		out[#out + 1] = fill(list[i], st.words) or ("[not said: " .. list[i] .. "]")
	end
	return out
end
-- how much there is to say, and what is wrong with the bank (ids the game does not know, topics without lines)
function T4CitizenLanguage(what)	-- does this game's language have the lines (what == "names": and the added names)? (t4rules.lua asks)
	return speaks() and not not (what ~= "names" or SAY.names)
end
function T4CitizenBank()
	local n = { ids = 0, lines = 0, child_ids = 0, child_lines = 0, tourist_ids = 0, tourist_lines = 0,
		topics = 0, topic_lines = 0, clauses = 0, wrong = {} }
	local known = rawget(_G, "EventToText") or {}
	local function count(bank, ids, lines)
		for id, list in pairs(bank) do
			n[ids], n[lines] = n[ids] + 1, n[lines] + #list
			if not known[id] then n.wrong[#n.wrong + 1] = "no such id: " .. tostring(id) end
			if #list == 0 then n.wrong[#n.wrong + 1] = "no lines: " .. tostring(id) end
		end
	end
	count(MORE, "ids", "lines")
	count(MORE_CHILD, "child_ids", "child_lines")
	count(MORE_TOURIST, "tourist_ids", "tourist_lines")
	for i = 1, #GOING_TO_WORK do n.lines = n.lines + #GOING_TO_WORK[i] - 1 end
	for _, list in pairs(TAILS) do n.lines = n.lines + #list end
	for key, list in pairs(TOPICS) do
		n.topics, n.topic_lines = n.topics + 1, n.topic_lines + #list
		if #list == 0 then n.wrong[#n.wrong + 1] = "no lines: " .. tostring(key) end
	end
	for key in pairs(LABELS) do
		if not TOPICS[key] then n.wrong[#n.wrong + 1] = "a label without a topic: " .. tostring(key) end
	end
	for id in pairs(CHILD_ONLY) do
		if not MORE_CHILD[id] then n.wrong[#n.wrong + 1] = "children only, and no lines for children: " .. tostring(id) end
	end
	for _, list in pairs(CLAUSES) do n.clauses = n.clauses + #list end
	return n
end
