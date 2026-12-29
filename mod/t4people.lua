-- T4PEOPLE: the People in Need page of the almanac.
--
-- The almanac shows averages: average happiness, average pay. An average can rise while the same people go on
-- waiting. This file counts people one by one instead. Once a month every citizen is looked at:
--   without a home     no home at all, or a shack
--   without work       the game's own "unemployed". Crime is counted as a line of work of its own: whoever turns to it
--                      is not without work any more, and has not found a job either ("Turned to Crime")
--   poor food          \
--   poor health care    > the person's own satisfaction is under 40, where the game's numbers turn red
--   unsafe             /
-- and compared with the month before:
--   helped             was in need, is not any more (for a home: which building the person moved into)
--   newly in need      was not in need, is now
--   back in need       was helped earlier and is in the same need again: the help did not hold
--   left or died       left the island, or died, still in need
-- together with how long each person has been waiting, and how long help lasts (whoever was helped is looked at
-- again for a year). Counted in the same pass: where people live (homes in high-crime, safer and polluted areas),
-- and the jobs that were created and lost (every workplace's number of places against the month before).
--
-- In the almanac: the People tab has a new last row, "People in Need". The page behind it is also what that tab
-- shows on the right until a row is clicked. Every row of the page opens a short note in plain words, and two
-- notes are written from the numbers: "Report on Needs Met" (what went well for people) and "Report on Needs Unmet" (what is
-- weighing on them, with what stands between them and the way out: the rent rule, the schooling a job asks for).
-- "Incarceration" is a page of its own: how many people are in prison, what they had gone without in the year before
-- they went in, beside everybody else, and how those who were let out are doing. It is counted neither as a need
-- nor as help.
-- "Where People Live" has a row for each kind of area, and the Economy tab's Unemployment page gets
-- three rows about jobs.
--
-- Where the numbers are kept: in one table, g_T4PeopleData, which the game saves with everything else. A save
-- made with this file loads without it (the game only reads back what it knows), and a save made without it
-- starts counting at its first month. Nothing of the game's own is changed: no rule, no number, no history.
--
-- The texts are written in English where they are used. people-src holds a file with the same lines for each other
-- language there is; people-src/build.py puts them at the end of this file.
--
-- If anything here fails, the game's own page is shown and the game goes on; the failure is counted in
-- g_T4PEOPLE.errors (last_error says what it was), and after three of them this file does nothing more until
-- the game is started again.

g_T4PEOPLE = rawget(_G, "g_T4PEOPLE") or {}
local G = g_T4PEOPLE
local function default(k, v) if G[k] == nil then G[k] = v end end
-- Marks a text the player can see that is kept somewhere before it is shown, so that people-src/build.py finds it. It
-- stays English until S (further down) says it in the language of the game.
local function W(text) return text end
default("people_page", true)		-- false: nothing is counted and the almanac is the game's own
default("first_on_people_tab", true)	-- false: the People tab opens with the game's "Almanac Controls" text on the right
default("poor_below", 40)		-- a satisfaction under this counts as poor (the game prints numbers under 40 in red)
default("safe_from", 60)		-- a home stands in a safer area when the game's safety number there is this or more (high-crime: under poor_below)
default("polluted_from", 50)	-- a home stands in a polluted area when the game's pollution number there (0 to 100) is this or more
default("met_name", W"Report on Needs Met")		-- the name of the note with what went well for people
default("unmet_name", W"Report on Needs Unmet")	-- the name of the note with what is weighing on people
default("report_lines", 8)		-- the most things one of those two notes lists
default("headline_parts", 2)		-- how many situations the headline of such a note names (0: no headline)
default("headline_shares", true)	-- true: "Some people", "Many people", "Most people" by the share of everyone; false: always "People"
default("any_language", false)	-- true: the page is shown, in English, in a game set to a language it is not written in
default("notes", 0)			-- months counted since the game program started
default("errors", 0)			-- times something here failed (the game went on without it); last_error says how
default("stopped", false)		-- true after three failures: nothing more is counted or shown until the next start

-- The table with the numbers, saved with the game and emptied when a new map starts (the game's own way of
-- keeping such a table, HGE/core/lib.lua GlobalVar). false until the first month is counted.
if rawget(_G, "GlobalVar") and type(rawget(_G, "PersistableGlobals")) == "table" then
	if not PersistableGlobals.g_T4PeopleData then GlobalVar("g_T4PeopleData", false) end
elseif rawget(_G, "g_T4PeopleData") == nil then
	rawset(_G, "g_T4PeopleData", false)
end

local NEEDS = { "home", "work", "food", "care", "safety" }
local function keys(prefix)
	local t = {}
	for i = 1, #NEEDS do t[NEEDS[i]] = prefix .. NEEDS[i] end
	return t
end
-- the names of a year's numbers: sum_home (the monthly counts added up), helped_home, new_home, ...
local SUM, HELPED, NEW, BACK, DIED, LEFT = keys("sum_"), keys("helped_"), keys("new_"), keys("back_"), keys("died_"), keys("left_")
local WAS = keys("was_")	-- on a person: this need was taken off once
local AVERAGED = { any = "sum_any", people = "sum_people" }	-- shown as the year's average month
for i = 1, #NEEDS do AVERAGED[NEEDS[i]] = SUM[NEEDS[i]] end
-- where people's homes stand. Counted since a later version of this file than the needs, so with its own months.
local AREAS = { "crime", "middle", "safe", "polluted", "nowhere" }
local LIVE = keys("live_")
for i = 1, #AREAS do LIVE[AREAS[i]] = "live_" .. AREAS[i] end
for i = 1, #AREAS do AVERAGED[AREAS[i]] = LIVE[AREAS[i]] end
local MONTHS = { jobs_made = "months_jobs", jobs_cut = "months_jobs" }	-- which of a year's month counts goes with a number (else "months")
for i = 1, #AREAS do MONTHS[AREAS[i]] = "months_live" end
-- people in prison: counted since a later version still, so with its own months too
AVERAGED.prison, MONTHS.prison = "sum_prison", "months_prison"

local function fail(err)
	G.errors, G.last_error = (G.errors or 0) + 1, tostring(err)
	if G.errors <= 3 then print("[T4PEOPLE] failed, the game goes on without it: " .. tostring(err)) end
	if G.errors >= 3 and not G.stopped then
		G.stopped = true
		print("[T4PEOPLE] three failures: nothing more is counted or shown until the game is started again")
	end
end
-- for a part a note can do without: its answer, or nothing
local function try(fn, ...)
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	G.soft_errors, G.last_error = (G.soft_errors or 0) + 1, tostring(a)
end
-- The page is there in English and in every language that has a table at the end of this file. In a game set to any
-- other this file stays quiet (the game's own almanac is shown and nothing is counted), so that nothing on the screen
-- changes language half way; any_language = true switches it on all the same. The engine tells the language
-- (GetLanguage: "English", "German", "Koreana", ...); when it does not answer, the file goes on as in an English game.
local WORDS = {}	-- language, in small letters -> { English text = that text }: whole, or not there at all
local tongue	-- the game's language, in small letters; nil until asked once
local function language()
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		if tongue then return tongue end
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	lang = type(lang) == "string" and string.lower(lang) or "english"
	if G.test_language == nil then tongue = lang end
	return lang
end
local function speaks() return G.any_language or language() == "english" or WORDS[language()] ~= nil end
local function on() return G.people_page and not G.stopped and speaks() end
-- whether the page is written in the game's language, and the tables (a test looks through them, and may add one)
function T4PeopleLanguage() return language() == "english" or WORDS[language()] ~= nil, WORDS end

-- Which of the words in {n:person|people} goes with a number. English, and every language not named here: the first for
-- 1, the second for the rest.
local function one_or_more(n) return n == 1 and 1 or 2 end
local function always_first() return 1 end
local function few(n) return n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 12 or n % 100 > 14) end
local FORMS = {
	french = function(n) return n < 2 and 1 or 2 end,
	russian = function(n) return n % 10 == 1 and n % 100 ~= 11 and 1 or few(n) and 2 or 3 end,
	polish = function(n) return n == 1 and 1 or few(n) and 2 or 3 end,
	koreana = always_first, japanese = always_first,
}

-- Every text the player can see goes through here. text: the English one, a whole label or sentence, which is also what
-- its translation is found by (one that is missing stays English). values: what goes into it.
--   {n}                 the value called n
--   {n:person|people}   only the word that goes with the number n
-- A value can also be a table { text = , form = }: a word, and which form it is (see "who" in the headlines).
local function S(text, values)
	local own = WORDS[language()]
	own = own and own[text]
	text = own or text
	if not values then return text end
	local rule = own and FORMS[language()] or one_or_more
	return (string.gsub(text, "{(%w[%w_]*)(:?)([^{}]*)}", function(name, colon, list)
		local v = values[name]
		local t = type(v) == "table" and v
		if colon == "" then return tostring(t and t.text or v) end
		local form, i, word = t and t.form or type(v) == "number" and rule(v) or 9, 0, ""
		for w in string.gmatch(list .. "|", "([^|]*)|") do	-- (with fewer words than forms the last one is taken)
			i, word = i + 1, w
			if i == form then break end
		end
		return word
	end))
end

---------------------------------------------------------------------------------------------------
-- the count

-- What one person is in need of. s is filled in; the answer is whether there is anything at all. p: the person's record.
-- Work: the game puts people without a job in a class of their own, Unemployed. For somebody in prison the question
-- stays as it was on the day they were arrested.
local function needs_of(c, s, p)
	local home, hp, line = c.home, c.happiness, G.poor_below or 40
	local t = type(hp) == "table"
	s.home = (not home) or home:IsKindOf("Shack") or false
	if c.prison then s.work = p and p.work and true or false else s.work = c:IsKindOf("Unemployed") or false end
	s.food = t and type(hp.FoodQuality) == "number" and hp.FoodQuality < line or false
	s.care = t and type(hp.HealthCare) == "number" and hp.HealthCare < line or false
	s.safety = t and type(hp.CrimeSafety) == "number" and hp.CrimeSafety < line or false
	return s.home or s.work or s.food or s.care or s.safety
end

-- The saved table. One that does not look like ours (another version, a damaged save) is left out and a new one begun.
local function ledger(create)
	local d = rawget(_G, "g_T4PeopleData")
	if type(d) ~= "table" or d.v ~= 1 or type(d.P) ~= "table" or type(d.years) ~= "table" then
		if not create then return end
		d = { v = 1, month = false, P = {}, years = {}, now = false, longest = {} }
		rawset(_G, "g_T4PeopleData", d)
	end
	return d
end

local function year_of(d, y)
	local t = d.years[y]
	if type(t) ~= "table" then
		t = { months = 0, sum_any = 0, sum_people = 0, helped = 0, new = 0, back = 0, died = 0, left = 0,
			arrived = 0, gone = 0, dead = 0, into = {} }
		for i = 1, #NEEDS do
			local k = NEEDS[i]
			t[SUM[k]], t[HELPED[k]], t[NEW[k]], t[BACK[k]], t[DIED[k]], t[LEFT[k]] = 0, 0, 0, 0, 0, 0
		end
		d.years[y] = t
	end
	return t
end
local function add(t, k, n) t[k] = (t[k] or 0) + (n or 1) end

-- Things that happen are also kept month by month for a year (d.M, twelve small tables that are used in turn). A
-- year's table starts at nothing every January, so a row or a graph that ended with it would say that help and
-- jobs had stopped. The game's own rows end with the last twelve months, and with this table ours do too.
local FLOWS = { "helped", "back", "died", "left", "jobs_made", "jobs_cut", HELPED.work, "sent", "released", "sent_again", "turned" }
local function so_far(Y)
	local t = {}
	for i = 1, #FLOWS do t[FLOWS[i]] = Y[FLOWS[i]] or 0 end
	return t
end
local function keep_month(d, m, Y, before)
	if type(d.M) ~= "table" then d.M = {} end
	local t = { m = m }
	for i = 1, #FLOWS do t[FLOWS[i]] = (Y[FLOWS[i]] or 0) - before[FLOWS[i]] end
	d.M[m % 12 + 1] = t
end

-- The area a home stands in: "crime", "middle" or "safe", and whether it is polluted. The numbers are the ones the
-- game's own map overlays are painted from. seen: answers already given (many people share a home).
local function area_of(home, seen)
	local a = seen[home]
	if not a then
		local pos = home:GetPos()
		local safety, dirt = GetAreaEffect("Safety", pos), GetAreaEffect("Pollution", pos)
		a = { safety < (G.poor_below or 40) and "crime" or safety >= (G.safe_from or 60) and "safe" or "middle",
			dirt >= (G.polluted_from or 50) }
		seen[home] = a
	end
	return a[1], a[2]
end
local function count_areas(list)
	local n, seen = {}, {}
	for i = 1, #AREAS do n[AREAS[i]] = 0 end
	for i = 1, #list do
		local home = list[i].home
		if home then
			local area, dirty = area_of(home, seen)
			n[area] = n[area] + 1
			if dirty then n.polluted = n.polluted + 1 end
		else
			n.nowhere = n.nowhere + 1
		end
	end
	return n
end

-- The places in every workplace against the month before. A place is created when a workplace opens or makes room
-- for more workers, and lost when it closes or cuts places. Ministries are left out, as in the game's own number of jobs.
local function count_jobs(d, Y, live)
	local list, places = rawget(_G, "WorkplaceList") or {}, {}
	for i = 1, #list do
		local o = list[i]
		if not o:IsKindOf("MinistryImpl") then places[o] = { o.max_workers or 0, o.class } end
	end
	local before = d.B
	d.B = places
	if not live or type(before) ~= "table" then return end
	if type(Y.made_at) ~= "table" then Y.made_at, Y.cut_at = {}, {} end
	local function changed(o, by)
		if by > 0 then
			add(Y, "jobs_made", by)
			add(Y.made_at, o[2], by)
		elseif by < 0 then
			add(Y, "jobs_cut", -by)
			add(Y.cut_at, o[2], -by)
		end
	end
	for w, o in pairs(places) do changed(o, o[1] - (before[w] and before[w][1] or 0)) end
	for w, o in pairs(before) do if not places[w] then changed(o, -o[1]) end end
	add(Y, "months_jobs")
end

-- Prison (a prison, a dungeon or a labor camp). It is counted by itself, neither as a need nor as help: the number
-- says that something went before. So on the day a person turns to crime (or, arrested for something else, goes in),
-- what they were without at any time in the twelve months before is written down: p.before. p.turned: the month they
-- turned to crime. p.inside: the month they went in; p.out: the month they were last
-- let out; p.terms: how often they went in. known: whether the months before were counted.
local PRISONS = { "Prison", "Dungeon", "LaborCamp" }
local function prison_buildings(f)
	local lists = rawget(_G, "ClassBuildingsLists") or {}
	for i = 1, #PRISONS do
		local places = lists[PRISONS[i]] or {}
		for j = 1, #places do f(places[j], PRISONS[i]) end
	end
end
-- who is inside. (c.prison is set at the arrest, and the walk there can take months)
local function people_inside()
	local t = {}
	prison_buildings(function(b)
		local list = b.customers or {}
		for i = 1, #list do if list[i].prison == b then t[list[i]] = true end end
	end)
	return t
end
local function had_lately(p, k, m)
	return not not (p[k] or type(p[WAS[k]]) == "number" and m - p[WAS[k]] < 12)
end
local function lacked_lately(p, m)
	local t = { n = 0 }
	for i = 1, #NEEDS do
		if had_lately(p, NEEDS[i], m) then t[NEEDS[i]], t.n = true, t.n + 1 end
	end
	return t
end
local function for_crime(c)
	return c:IsKindOf("Criminal") or string.find(tostring(c.class_before_labor_camp), "Criminal", 1, true) and true or false
end
local function count_prison(c, p, m, Y, live, known, inside)
	if c:IsKindOf("Criminal") then
		if not p.turned then
			p.turned, p.before_crime = m, known and lacked_lately(p, m) or nil
			p.idle = known and type(p.work) == "number" and m - p.work or nil	-- months without work until then
			if live and known then add(Y, "turned") end
		end
	elseif p.turned and not c.prison then
		p.turned, p.before_crime, p.idle = nil, nil, nil
	end
	if inside then
		if not p.inside then
			p.crime = for_crime(c) or nil
			p.inside, p.before = m, p.crime and p.before_crime or not p.crime and known and lacked_lately(p, m) or nil
			p.terms = (p.terms or 0) + 1
			if live then
				add(Y, "sent")
				if p.crime then add(Y, "sent_crime") end
				if p.terms > 1 then add(Y, "sent_again") end
			end
		end
		return 1
	elseif p.inside and not c.prison then
		p.inside, p.before, p.crime, p.out = nil, nil, nil, m
		if live then add(Y, "released") end
	end
	return 0
end

-- Once a month. A person's record is a small table: for each need the month it began (nothing when the person
-- is not in that need), and was_<need> once it has been taken off: the month of that, until it is known whether
-- the help lasted a year, then just true.
local function count_month()
	local player = rawget(_G, "UIPlayer")
	if not player then return end
	local list = player:GetCitizens()
	local m = GameTime() / MonthLength
	local d = ledger(true)
	if d.month == m then return end	-- this month is counted already
	-- Only when the month before was counted too is a change this month's change. On the first month, and after
	-- months that were missed (the file was switched off, or absent for a while), people are looked at and nothing
	-- is counted as having happened.
	local live = d.month and m - d.month == 1
	d.month = m
	local P, Y = d.P, year_of(d, GetYear())
	if type(Y.into) ~= "table" then Y.into = {} end
	local before = so_far(Y)
	-- A person who changes job becomes a NEW object: the game copies the citizen into the new class, leaves
	-- old.cloned_in = new and deletes the old one (Classes/Needs.lua, Msg "CitizenCloned"). The record moves
	-- along, or a job change would count as one person leaving and another arriving.
	local moved
	for c in pairs(P) do
		local to, hops = rawget(c, "cloned_in"), 0
		while to and rawget(to, "cloned_in") and hops < 20 do to, hops = rawget(to, "cloned_in"), hops + 1 end
		if to then
			moved = moved or {}
			moved[c] = to
		end
	end
	if moved then
		for c, to in pairs(moved) do
			if not P[to] then P[to] = P[c] end
			P[c] = nil
		end
	end
	local seen, s = {}, {}
	local now, longest = { any = 0, people = #list, prison = 0 }, {}
	local jailed = try(people_inside) or {}
	local prison_live = live and d.prison_from and true or false	-- (a save from before prisons were counted: the first month only looks)
	for i = 1, #NEEDS do now[NEEDS[i]], longest[NEEDS[i]] = 0, 0 end
	for i = 1, #list do
		local c = list[i]
		seen[c] = true
		local p = P[c]
		local known = p and live
		if not p then
			p = {}
			P[c] = p
			if live then add(Y, "arrived") end
		end
		now.prison = now.prison + (try(count_prison, c, p, m, Y, prison_live, known and prison_live, jailed[c]) or 0)	-- before this month's needs are written down
		local any = needs_of(c, s, p)
		local helped, new, back = false, false, false
		for j = 1, #NEEDS do
			local k = NEEDS[j]
			local since = p[k]
			if s[k] then
				now[k] = now[k] + 1
				if not since then
					since = m
					p[k] = m
					if live then
						local was = p[WAS[k]]
						if was then
							back = true
							add(Y, BACK[k])
							if type(was) == "number" and m - was < 12 then
								add(Y, "broke")
								add(Y, "broke_after", m - was)
								p[WAS[k]] = true
							end
						else
							new = true
							add(Y, NEW[k])
						end
					end
				end
				local wait = m - since + 1
				if wait > longest[k] then longest[k] = wait end
			elseif since and k == "work" and not (c.workplace and not c.is_child and not c.is_student) then
				-- retired, gone back to school, or between two jobs: no longer looking for work, but nobody found it for them
				p[k] = nil
				if live then
					add(Y, "ended_work")
					if c:IsKindOf("Criminal") then add(Y, "ended_crime") end
				end
			elseif since then
				p[k] = nil
				p[WAS[k]] = live and m or true
				if live then
					helped = true
					add(Y, HELPED[k])
					if k == "home" and c.home and c.home.class then add(Y.into, c.home.class) end
				end
			elseif type(p[WAS[k]]) == "number" and (not live or m - p[WAS[k]] >= 12) then
				if live then add(Y, "held") end	-- a whole year without that need (after missed months nobody can say)
				p[WAS[k]] = true
			end
		end
		if any then now.any = now.any + 1 end
		if helped then add(Y, "helped") end
		if new then add(Y, "new") end
		if back then add(Y, "back") end
	end
	-- people who are not on the list any more: died (the game notes the cause on them), or left the island
	for c, p in pairs(P) do
		if not seen[c] then
			if live then
				local died = rawget(c, "death_reason") and true or false
				add(Y, "gone")
				if died then add(Y, "dead") end
				if died and p.inside then add(Y, "died_inside") end
				local waiting = false
				for j = 1, #NEEDS do
					local k = NEEDS[j]
					if p[k] then
						waiting = true
						add(Y, died and DIED[k] or LEFT[k])
					end
				end
				if waiting then add(Y, died and "died" or "left") end
			end
			P[c] = nil
		end
	end
	add(Y, "months")
	add(Y, "sum_any", now.any)
	add(Y, "sum_people", now.people)
	for i = 1, #NEEDS do add(Y, SUM[NEEDS[i]], now[NEEDS[i]]) end
	add(Y, "sum_prison", now.prison)
	add(Y, "months_prison")
	d.prison_from = d.prison_from or m
	d.now, d.longest = now, longest
	local areas = try(count_areas, list)
	if areas then
		for i = 1, #AREAS do add(Y, LIVE[AREAS[i]], areas[AREAS[i]]) end
		add(Y, "months_live")
	end
	try(count_jobs, d, Y, live)
	try(keep_month, d, m, Y, before)
	return true
end

function OnMsg.NewMonth()
	if not on() then return end
	local ok, counted = pcall(count_month)
	if not ok then
		fail(counted)
		-- A count that stopped half-way has looked at some people and not at others. The next month only looks
		-- (as on a first month), so nothing is counted twice or in the wrong month.
		local d = ledger()
		if d then d.month = false end
	elseif counted then
		G.notes = (G.notes or 0) + 1
	end
end

-- Another game is loaded. The game puts back each saved table it finds in the file and leaves the others as they
-- are (HGE/core/persist.lua), so after a save made without this file the table of the game played before could
-- still be standing. Such a save starts with no table: its first month is looked at and the count begins there.
local save_without_us = false
function OnMsg.PersistLoad(data)
	save_without_us = type(data) == "table" and data.g_T4PeopleData == nil
	if save_without_us then rawset(_G, "g_T4PeopleData", false) end
end

-- A save also keeps the last page of each almanac tab. In one made without this file the People tab would open on
-- the page looked at back then and never show that there is a new one, so that one note is wiped (the game wipes it
-- the same way when the almanac is closed) and the tab opens with ours, once. From then on, and in every save made
-- with this file, the tab opens where the player left it.
function OnMsg.LoadGame()
	if not save_without_us then return end
	save_without_us = false
	if on() and G.first_on_people_tab then
		try(function() UIPlayer.ui_cache.last_almanac_pages.People = false end)
	end
end

-- One year's number, for the almanac's rows and graphs. key: "any", "people", a need or an area (the year's average
-- month), "lost" (died + left in need), "lasted" (a percentage), or any name in a year's table (helped, back,
-- helped_home, jobs_made, ...).
function T4PeopleYear(year, key)
	local d = ledger()
	local t = d and d.years[year]
	if type(t) ~= "table" then return 0 end
	local sum = AVERAGED[key]
	if sum then
		local months = t[MONTHS[key] or "months"] or 0
		return months > 0 and MulDivRound(t[sum] or 0, 1, months) or 0
	end
	if key == "lost" then return (t.died or 0) + (t.left or 0) end
	if key == "lasted" then	-- of the people whose year was up, or who were back in need before that: the percentage that held
		local held, broke = t.held or 0, t.broke or 0
		return held + broke > 0 and MulDivRound(held, 100, held + broke) or 0
	end
	local v = t[key]
	return type(v) == "number" and v or 0
end

-- The last twelve months' number of something that happens (see FLOWS), or "lost". In a city counted before the
-- months were kept it is never less than what this year's table says.
function T4PeopleLately(key)
	if key == "lost" then return T4PeopleLately("died") + T4PeopleLately("left") end
	local d = ledger()
	local sum, m = 0, GameTime() / MonthLength
	-- The game says "new month" in the last days of the old one (calendar.lua, MsgDelayed), so for most of a month
	-- the newest count is the month before's. The twelve months end with that one, or there would be eleven.
	if d and type(d.month) == "number" and m - d.month == 1 then m = d.month end
	for _, t in pairs(d and type(d.M) == "table" and d.M or {}) do
		if type(t) == "table" and type(t.m) == "number" and m - t.m >= 0 and m - t.m < 12 and type(t[key]) == "number" then sum = sum + t[key] end
	end
	return Max(sum, T4PeopleYear(GetYear(), key))
end

-- The island as it is at this moment (the almanac is opened between two monthly counts).
local function count_now()
	local list = UIPlayer:GetCitizens()
	local now, s = { any = 0, people = #list, prison = 0 }, {}
	local P, jailed = (ledger() or {}).P or {}, try(people_inside) or {}
	for i = 1, #NEEDS do now[NEEDS[i]] = 0 end
	for i = 1, #list do
		if needs_of(list[i], s, P[list[i]]) then now.any = now.any + 1 end
		if jailed[list[i]] then now.prison = now.prison + 1 elseif not list[i].prison and list[i]:IsKindOf("Criminal") then now.criminals = (now.criminals or 0) + 1 end
		for j = 1, #NEEDS do
			local k = NEEDS[j]
			if s[k] then now[k] = now[k] + 1 end
		end
	end
	return now
end

---------------------------------------------------------------------------------------------------
-- what stands between people and the way out

-- Homes that have room for another family: how many families in all, and the homes.
local function open_homes()
	local list, rooms, homes = rawget(_G, "HomesList") or {}, 0, {}
	for i = 1, #list do
		local o = list[i]
		if not o:IsKindOf("Shack") then
			local free = o.num_families - #o.tenants
			if free > 0 then
				rooms = rooms + free
				homes[#homes + 1] = o
			end
		end
	end
	return rooms, homes
end

-- Adults without a home, and how many of them none of these homes lets in. The game's rule (Classes/Needs.lua,
-- Citizen:IsAllowedInHouse): a family gets in when its pay, both partners together, is three times the rent.
local function shut_out(homes)
	local list = UIPlayer:GetCitizens()
	local adults, out = 0, 0
	for i = 1, #list do
		local c = list[i]
		local home = c.home
		if ((not home) or home:IsKindOf("Shack")) and not c.is_child then
			adults = adults + 1
			local can = false
			for j = 1, #homes do
				if c:IsAllowedInHouse(homes[j]) then
					can = true
					break
				end
			end
			if not can then out = out + 1 end
		end
	end
	return adults, out
end

-- Free jobs: all of them, and those that ask for no schooling.
local function free_jobs()
	local list, eds = rawget(_G, "WorkplaceList") or {}, rawget(_G, "Educations") or {}
	local low
	for _, e in pairs(eds) do
		if type(e) == "table" and type(e.value) == "number" and (not low or e.value < low) then low = e.value end
	end
	local all, plain = 0, 0
	for i = 1, #list do
		local o = list[i]
		local free = (o.max_workers or 0) - #(o.workers or {})
		if free > 0 then
			all = all + free
			local e = o.education and eds[o.education]
			if type(e) == "table" and e.value == low then plain = plain + free end
		end
	end
	return all, plain
end

-- Deaths by cause in the last twelve months, as the game records them (Citizen:GoDie).
local CARE_DEATHS = { "Pneumonia (health care)", "Flu (health care)", "Hepatitis (health care)", "Wrong medication (health care)" }
local FOOD_DEATHS = { "Malnutrition" }
local CRIME_DEATHS = { "Robbery" }
local function deaths(causes)
	local n = 0
	for i = 1, #causes do
		local v = UIPlayer:GetBalanceValue("yearly", "death_reason", causes[i])
		if type(v) == "number" then n = n + v end
	end
	return n
end
local function skipped_meals()
	local v = UIPlayer:GetBalanceValue("yearly", "skipped_meals")
	return type(v) == "number" and v or 0
end

-- People whose home stands where the game's safety number is low.
local function unsafe_homes()
	local list, n, line = UIPlayer:GetCitizens(), 0, G.poor_below or 40
	for i = 1, #list do
		local home = list[i].home
		if home and GetAreaEffect("Safety", home:GetPos()) < line then n = n + 1 end
	end
	return n
end

-- Other things the game records over the last twelve months.
local GOV_DEATHS = { "Eliminated" }	-- Classes/Units/Soldier.lua and SecretAgent.lua: killed on the palace's order
local function yearly(name)
	local v = UIPlayer:GetBalanceValue("yearly", name)
	return type(v) == "number" and v or 0
end

-- How people feel, one person at a time. The game keeps eleven satisfactions for every citizen (Classes/Needs.lua,
-- CitizenHappinesses). The page's five needs use three of them; the two written notes look at the others as well.
local FEELINGS = { "FoodQuality", "Housing", "Religion", "Entertainment", "HealthCare", "JobSatisfaction",
	"CrimeSafety", "Environment", "Liberty", "Respect", "Cosset" }

-- The lowest pay that gets a Tropican into a working building that serves a need ("Fun", "Health", "Faith"). The
-- game's rule (Classes/Buildings/Service.lua, ServiceWorkplace:CanUse): a citizen gets in whose pay is at least the
-- building's entrance_min. Nothing when no working building serves the need.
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

-- low[feeling], high[feeling]: people whose satisfaction is under the line, or 60 and more. And people for whom
-- two things are true at once: priced out of every place to have fun, in work and still without a home, ...
local function feelings()
	local list, line = UIPlayer:GetCitizens(), G.poor_below or 40
	local s = { people = #list, low = {}, high = {}, fun_priced = 0, fun_none = 0, working_homeless = 0,
		working_hungry = 0, neither = 0, poor_housing = 0 }
	s.fun_price, s.care_price, s.faith_price = door_price("Fun"), door_price("Health"), door_price("Faith")
	for i = 1, #FEELINGS do s.low[FEELINGS[i]], s.high[FEELINGS[i]] = 0, 0 end
	local function low(v) return type(v) == "number" and v < line end
	for i = 1, #list do
		local c = list[i]
		local hp = c.happiness
		if type(hp) == "table" then
			for j = 1, #FEELINGS do
				local h = FEELINGS[j]
				local v = hp[h]
				if type(v) == "number" then
					if v < line then s.low[h] = s.low[h] + 1 elseif v >= 60 then s.high[h] = s.high[h] + 1 end
				end
			end
			local home = c.home
			local no_home = (not home) or home:IsKindOf("Shack")
			local child = c.is_child and true or false
			local working = (not child) and c.workplace and true or false
			if not child and low(hp.Entertainment) then
				if not s.fun_price then
					s.fun_none = s.fun_none + 1
				else
					local pay = c:GetSalary()
					if type(pay) == "number" and pay < s.fun_price then s.fun_priced = s.fun_priced + 1 end
				end
			end
			if working and no_home then s.working_homeless = s.working_homeless + 1 end
			if working and low(hp.FoodQuality) then s.working_hungry = s.working_hungry + 1 end
			if no_home and c:IsKindOf("Unemployed") then s.neither = s.neither + 1 end
			if not no_home and low(hp.Housing) then s.poor_housing = s.poor_housing + 1 end
		end
	end
	return s
end

-- Who lives where. For every area, and for the island ("all"): people, children, retired, average pay, the kinds of
-- home; and how the lowest-paid and the best-paid third of the workers are spread.
local function who_lives_where()
	local list, seen, A, paid = UIPlayer:GetCitizens(), {}, {}, {}
	local function group(name)
		local g = A[name]
		if not g then
			g = { n = 0, child = 0, retired = 0, pay = 0, paid = 0, homes = {}, low = 0, top = 0 }
			A[name] = g
		end
		return g
	end
	for i = 1, #AREAS do group(AREAS[i]) end
	group("all")
	for i = 1, #list do
		local c = list[i]
		local home, area, dirty = c.home, "nowhere", false
		if home then area, dirty = area_of(home, seen) end
		local pay = not c.is_child and c.workplace and c:GetSalary()
		local function count(name)
			local g = A[name]
			g.n = g.n + 1
			if c.is_child then g.child = g.child + 1 elseif c.is_retiree then g.retired = g.retired + 1 end
			if type(pay) == "number" then g.pay, g.paid = g.pay + pay, g.paid + 1 end
			if home then add(g.homes, home.class) end
		end
		count("all")
		count(area)
		if dirty then count("polluted") end
		if type(pay) == "number" then paid[#paid + 1] = { pay, area, i } end
	end
	for _, g in pairs(A) do g.average = g.paid > 0 and MulDivRound(g.pay, 1, g.paid) or nil end
	A.third = #paid / 3
	if A.third >= 5 then
		table.sort(paid, function(a, b)
			if a[1] ~= b[1] then return a[1] < b[1] end
			return a[3] < b[3]
		end)
		for i = 1, A.third do
			A[paid[i][2]].low = A[paid[i][2]].low + 1
			local top = A[paid[#paid + 1 - i][2]]
			top.top = top.top + 1
		end
	end
	return A
end

-- The people in prison, and everybody else, by the same questions.
local function prison_facts()
	local jailed = people_inside()
	local list, P, m = UIPlayer:GetCitizens(), (ledger() or {}).P or {}, GameTime() / MonthLength
	local function group() return { n = 0, two = 0, plain = 0, all = 0, home = 0, work = 0, food = 0, care = 0, safety = 0 } end
	local t = { n = 0, way = 0, crime = 0, children = 0, out = 0, out_job = 0, out_home = 0, out_both = 0, again = 0, inside = group(), others = group(), crooks = group(), crooks_all = 0, idle = 0, idle_n = 0, places = 0, taken = 0, terms = {} }
	local none = rawget(_G, "EducationList") and EducationList[1]
	local function held(o) return type(o) == "table" and o.prison and true or false end
	local function count(g, c, had)
		g.n = g.n + 1
		if had.n >= 2 then g.two = g.two + 1 end
		if none and c.education == none then g.plain = g.plain + 1 end
		for i = 1, #NEEDS do if had[NEEDS[i]] then g[NEEDS[i]] = g[NEEDS[i]] + 1 end end
	end
	for i = 1, #list do
		local c = list[i]
		local p = P[c]
		if c.prison and not jailed[c] then
			t.way = t.way + 1
		elseif c.prison then
			t.n = t.n + 1
			if p and p.crime or for_crime(c) then t.crime = t.crime + 1 end
			if p and p.before then count(t.inside, c, p.before) end
		elseif c:IsKindOf("Criminal") then
			t.crooks_all = t.crooks_all + 1
			if p and p.before_crime then count(t.crooks, c, p.before_crime) end
			if p and p.idle then t.idle, t.idle_n = t.idle + p.idle, t.idle_n + 1 end
		elseif c.is_child then
			if held(c.parent) or type(c.parent) == "table" and held(c.parent.spouse) then t.children = t.children + 1 end
		elseif p then
			count(t.others, c, lacked_lately(p, m))
		end
		if p and (p.terms or 0) > 1 then t.again = t.again + 1 end
		if p and p.out and not c.prison then
			local job, home = c.workplace and not c.is_student and true or c.is_retiree, c.home and not c.home:IsKindOf("Shack")
			t.out = t.out + 1
			if job then t.out_job = t.out_job + 1 end
			if home then t.out_home = t.out_home + 1 end
			if job and home then t.out_both = t.out_both + 1 end
		end
	end
	local said = {}
	prison_buildings(function(b, kind)
		local mode = b.GetActiveMode and b:GetActiveMode()
		if kind == "Dungeon" and not (mode and mode.id == "Prison") then return end	-- (a leased dungeon takes nobody)
		t.places, t.taken = t.places + (b.max_customers or 0), t.taken + #(b.customers or {})
		-- the term is the working mode's own number, read on the day a person goes in (Classes/Needs.lua, AddToPrison)
		local with_mode = kind == "Prison" and mode
		local text = S(kind == "LaborCamp" and W"{name} for life" or with_mode and W"{name} ({mode}) {years} {years:year|years}" or W"{name} {years} {years:year|years}",
			{ name = Translate(b.display_name), mode = with_mode and Translate(mode.name), years = mode and mode.param1 })
		if not said[text] then said[text] = true t.terms[#t.terms + 1] = text end
	end)
	return t
end

-- Everything the notes are written from. A part that cannot be worked out is left empty and its line is not written.
local function facts()
	local d = ledger()
	local y = GetYear()
	local f = { now = count_now(), year = y, Y = d and d.years[y], L = d and d.years[y - 1],
		longest = d and type(d.longest) == "table" and d.longest or {} }
	if type(f.Y) ~= "table" then f.Y = nil end
	if type(f.L) ~= "table" then f.L = nil end
	f.last_any = f.L and (f.L.months or 0) > 0 and T4PeopleYear(y - 1, "any") or nil
	f.rooms, f.homes = try(open_homes)
	if f.rooms and f.rooms > 0 and f.now.home > 0 then f.adults, f.out = try(shut_out, f.homes) end
	f.jobs, f.plain_jobs = try(free_jobs)
	f.care_deaths, f.food_deaths, f.crime_deaths = try(deaths, CARE_DEATHS), try(deaths, FOOD_DEATHS), try(deaths, CRIME_DEATHS)
	f.skipped = try(skipped_meals)
	f.feel = try(feelings)
	f.areas = try(who_lives_where)
	f.eliminated, f.protests = try(deaths, GOV_DEATHS), try(yearly, "protest")
	local homeless = rawget(_G, "GetHomelessCount")
	if homeless then f.households = try(homeless) end
	return f
end

---------------------------------------------------------------------------------------------------
-- the words
--
-- They read as the papers of an office whose whole job is the people in need: plain English, on the record,
-- one fact to a sentence, each with its number. No opinions, no advice and no comment. The one place where the
-- facts are put into words about people is the headline of the two written notes (the bank further down).
--
-- Every text goes through S(text, values), further up. A text is always a whole label or a whole sentence, so that it
-- can be said in a language with other grammar: where a sentence differs by need or by area, it is written out for
-- each. Put together here are only whole sentences, with a space or a line break between them, and lists.

local NL = "<newline>"
local GAP = NL .. NL
local TITLE = { any = W"People in Need", home = W"Without a Home", work = W"Without Work", food = W"Poor Food",
	care = W"Poor Health Care", safety = W"Unsafe", helped = W"People Helped", back = W"Back in Need",
	lost = W"Left or Died in Need", jobs = W"Jobs Created and Lost", lasted = W"Help That Lasted a Year",
	where = W"Where People Live", crime = W"In High-Crime Areas", middle = W"In Areas Between", safe = W"In Safer Areas",
	polluted = W"In Polluted Areas", nowhere = W"No Home at All",
	prison = W"Incarceration", prison_before = W"The Year Before Prison", prison_after = W"After Prison", crime_work = W"Turned to Crime" }
-- the first line of a need's own note
local RECORDED = {
	home = W"{n} {n:person is|people are} recorded without a home, which means no home at all or a shack.",
	work = W"{n} {n:person is|people are} recorded without work.",
	food = W"{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}.",
	care = W"{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}.",
	safety = W"{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}.",
}
local NO_ONE = { home = W"No one is recorded without a home.", work = W"No one is recorded without work.", food = W"No one is recorded poorly fed.",
	care = W"No one is recorded without good health care.", safety = W"No one is recorded unsafe." }
-- the entries of lists: "No one is recorded ...", "By need: ..." and "Up since last year: ..."
local NONE_OF = { home = W"without a home", work = W"without work", food = W"poorly fed", care = W"without good health care", safety = W"unsafe" }
local BY_NEED = { home = W"a home {n}", work = W"work {n}", food = W"food {n}", care = W"health care {n}", safety = W"safety {n}" }
local WAS_NOW = {
	home = W"without a home {now} (from {last})", work = W"without work {now} (from {last})", food = W"poorly fed {now} (from {last})",
	care = W"without good health care {now} (from {last})", safety = W"unsafe {now} (from {last})",
	crime = W"living in high-crime areas {now} (from {last})", polluted = W"living in polluted areas {now} (from {last})",
}
-- A length of time is in months up to 23 and in years from then on, so a sentence with one in it is there three times:
-- with months, with full years, and with years and months.
local LONGEST = {
	W"The longest wait on record is {months} {months:month|months}.",
	W"The longest wait on record is {years} {years:year|years}.",
	W"The longest wait on record is {years} {years:year|years} and {months} {months:month|months}.",
}
local WAITING = {
	home = { W"without a home for {months} {months:month|months}", W"without a home for {years} {years:year|years}",
		W"without a home for {years} {years:year|years} and {months} {months:month|months}" },
	work = { W"without work for {months} {months:month|months}", W"without work for {years} {years:year|years}",
		W"without work for {years} {years:year|years} and {months} {months:month|months}" },
	food = { W"poorly fed for {months} {months:month|months}", W"poorly fed for {years} {years:year|years}",
		W"poorly fed for {years} {years:year|years} and {months} {months:month|months}" },
	care = { W"without good health care for {months} {months:month|months}", W"without good health care for {years} {years:year|years}",
		W"without good health care for {years} {years:year|years} and {months} {months:month|months}" },
	safety = { W"unsafe for {months} {months:month|months}", W"unsafe for {years} {years:year|years}",
		W"unsafe for {years} {years:year|years} and {months} {months:month|months}" },
}
local IDLE = {
	W"Before they turned to crime, they had been without work for {months} {months:month|months} on average.",
	W"Before they turned to crime, they had been without work for {years} {years:year|years} on average.",
	W"Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average.",
}
-- the areas: a line of "Who Lives Where", and the first line of an area's own note
local WHERE = { crime = W"High-crime areas: {n} {n:person has|people have} a home there{share}.", middle = W"Areas between: {n} {n:person has|people have} a home there{share}.",
	safe = W"Safer areas: {n} {n:person has|people have} a home there{share}.", polluted = W"Polluted areas: {n} {n:person has|people have} a home there{share}." }
local LIVE_THERE = {
	crime = W"{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}.",
	middle = W"{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}.",
	safe = W"{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more.",
	polluted = W"{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more.",
}
local NONE_THERE = {
	crime = W"No one has a home where the game's number for safety is under {line}.",
	middle = W"No one has a home where the game's number for safety is from {line} to {top}.",
	safe = W"No one has a home where the game's number for safety is {line} or more.",
	polluted = W"No one has a home where the game's number for pollution is {line} or more.",
}
-- the other feelings: happy, and unhappy
local FEEL = {
	{ "Liberty", W"Liberty: {n} {n:person is|people are} happy with their liberty{share}.",
		W"Liberty: {n} {n:person is|people are} unhappy with their liberty{share}." },
	{ "Entertainment", W"Entertainment: {n} {n:person is|people are} happy with entertainment{share}.",
		W"Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}." },
	{ "Religion", W"Religion: {n} {n:person is|people are} happy with religion{share}.",
		W"Religion: {n} {n:person is|people are} unhappy with religion{share}." },
	{ "JobSatisfaction", W"Jobs: {n} {n:person is|people are} happy with their jobs{share}.",
		W"Jobs: {n} {n:person is|people are} unhappy with their jobs{share}." },
	{ "Environment", W"Environment: {n} {n:person is|people are} happy with their surroundings{share}.",
		W"Environment: {n} {n:person is|people are} unhappy with their surroundings{share}." },
	{ "Respect", W"Respect: {n} {n:person is|people are} happy with El Presidente{share}.",
		W"Respect: {n} {n:person is|people are} unhappy with El Presidente{share}." },
	{ "Cosset", W"Luxury: {n} {n:person is|people are} happy with luxury goods{share}.",
		W"Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}." },
}
-- n people, and at least one in twenty of everyone: enough to be written about
local function enough(f, n) return type(n) == "number" and n >= 2 and n * 20 >= f.now.people end

-- two sentences, or the first alone
local function both(a, b) return b and a .. " " .. b or a end
-- texts: the three ways of a sentence with a length of time in it (see LONGEST)
local function timed(texts, n)
	if n < 24 then return S(texts[1], { months = n }) end
	return S(texts[n % 12 == 0 and 2 or 3], { years = n / 12, months = n % 12 })
end
-- "a, b, c". last: the text that joins the last entry ("a, b or c")
local function join(list, last)
	local text = list[1] or ""
	for i = 2, #list do text = S(i == #list and last or W"{a}, {b}", { a = text, b = list[i] }) end
	return text
end
-- "a home 12, work 3": the needs that have a number in a year's table
local function by_need(t, names)
	local parts = {}
	for i = 1, #NEEDS do
		local n = t[names[NEEDS[i]]] or 0
		if n > 0 then parts[#parts + 1] = S(BY_NEED[NEEDS[i]], { n = n }) end
	end
	return join(parts)
end
local function share(n, of)	-- " (76%)": the share of everyone on the island, left out when it rounds to nothing
	if not of or of <= 0 then return "" end
	local s = MulDivRound(n, 100, of)
	local now = language()
	local gap = (now == "japanese" or now == "koreana") and "" or " "	-- (no space there)
	return s >= 1 and gap .. S("({percent}%)", { percent = s }) or ""
end

-- A building's name as the game shows it.
local function building_name(class)
	local classes = rawget(_G, "g_Classes")
	local def = classes and classes[class]
	local name = def and def.display_name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
	return tostring(class)
end
local function buildings(t)	-- "Tenement 12, House 3, and others" from a table of numbers by class, and the total
	if type(t) ~= "table" then return end
	local list, total, named = {}, 0, {}
	for class, n in pairs(t) do	-- (the game has more than one kind of Shack: one name, one number)
		local name = building_name(class)
		if named[name] then
			named[name].n = named[name].n + n
		else
			named[name] = { n = n, name = name }
			list[#list + 1] = named[name]
		end
		total = total + n
	end
	if #list == 0 then return end
	table.sort(list, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return a.name < b.name
	end)
	local parts = {}
	for i = 1, #list do
		if i > 4 then break end
		parts[#parts + 1] = S("{name} {n}", { name = list[i].name, n = list[i].n })
	end
	local text = join(parts)
	return #list > 4 and S("{a}, and others", { a = text }) or text, total
end
local function into_line(Y)	-- "Homes people moved into this year: Tenement 12, House 3." and how many people that is
	local names, total = buildings(Y and Y.into)
	if names then return S("People moved into these homes this year: {list}.", { list = names }), total end
end
local function jobs_line(Y)	-- "Jobs this year: 12 created, 4 lost."
	if Y and (Y.months_jobs or 0) > 0 then
		return S("This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost.", { made = Y.jobs_made or 0, lost = Y.jobs_cut or 0 })
	end
end
local function lasted_line(Y, text)	-- "Help that lasted a year: 34 of 40 (85%)." and the two numbers
	local held, broke = Y and Y.held or 0, Y and Y.broke or 0
	if held + broke > 0 then
		return S(text or W"Help lasted a full year for {n} of {all} {all:person|people}{share}.", { n = held, all = held + broke, share = share(held, held + broke) }), held, broke
	end
end
-- "Children 14, adults 30, retired 8. Average pay: $8." Pay is that of the people with work.
local function who_line(g)
	return both(S("That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}.", { children = g.child, adults = g.n - g.child - g.retired, retired = g.retired }),
		g.average and S("The average pay is ${pay}.", { pay = g.average }))
end
local function vacancies(f) return S("The homes on the island have room for {n} more {n:family|families}.", { n = f.rooms }) end
local function jobs_open(f)
	if f.jobs > 0 then return S("{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling.", { n = f.jobs, plain = f.plain_jobs }) end
	return S("No job on the island is open.", { n = f.jobs })
end

-- What to say while a year has no numbers of its own: before the first count of all, and in January, which is
-- counted in its last days.
local function no_count_yet()
	for _, Y in pairs((ledger() or {}).years or {}) do
		if type(Y) == "table" and (Y.months or 0) > 0 then return S("This year's first count is made at the end of the month.") end
	end
	return S("The count begins next month.")
end
local function year_line(Y, k)
	if not Y or (Y.months or 0) < 1 then return no_count_yet() end
	local s = S("This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped.",
		{ helped = Y[HELPED[k]] or 0, new = Y[NEW[k]] or 0, back = Y[BACK[k]] or 0 })
	if k == "work" then
		local other = (Y.ended_work or 0) - (Y.ended_crime or 0)
		if other > 0 then s = both(s, S("{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child.", { n = other })) end
		if (Y.ended_crime or 0) > 0 then s = both(s, S("{n} {n:person|people} turned to crime.", { n = Y.ended_crime })) end
	end
	local died, left = Y[DIED[k]] or 0, Y[LEFT[k]] or 0
	if died + left > 0 then s = both(s, S("{died} {died:person|people} died and {left} left the island while they were still waiting.", { died = died, left = left })) end
	return s
end

-- What the rent rule does to the people without a home (f.adults of them are adults, f.out are shut out).
local function rent_line(f)
	if not f.adults or f.adults < 1 then return end
	if f.out == 0 then return S("Every adult without a home earns enough to be admitted to at least one open home.") end
	local s
	if f.adults == 1 then s = S("The one adult without a home earns too little to be admitted to any open home.")
	elseif f.out == f.adults then s = S("None of the {adults} adults without a home earns enough to be admitted to any open home.", { adults = f.adults })
	else s = S("{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home.", { n = f.out, adults = f.adults }) end
	return both(s, S("This is because a household's pay must be three times the rent."))
end

local function need_note(f, k)
	local n, line = f.now[k], G.poor_below or 40
	local lines = {}
	local first = n == 0 and S(NO_ONE[k]) or S(RECORDED[k], { n = n, line = line })
	if n > 0 and (f.longest[k] or 0) > 1 then first = both(first, timed(LONGEST, f.longest[k])) end
	lines[#lines + 1] = first
	lines[#lines + 1] = year_line(f.Y, k)
	if k == "home" then
		if f.rooms then
			if f.rooms == 0 then
				lines[#lines + 1] = S("No home on the island has room for another family.")
			else
				lines[#lines + 1] = both(vacancies(f), n > 0 and rent_line(f))
			end
		end
		lines[#lines + 1] = try(into_line, f.Y)
		if f.Y and f.rooms and (f.Y.arrived or 0) > 0 then
			lines[#lines + 1] = S("{n} {n:person was|people were} born on the island or arrived this year.", { n = f.Y.arrived })
		end
		if n > 0 and type(f.households) == "number" and f.households ~= n then
			lines[#lines + 1] = S("The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person.", { n = f.households })
		end
	elseif k == "work" then
		if f.jobs then lines[#lines + 1] = jobs_open(f) end
		lines[#lines + 1] = jobs_line(f.Y)
		if (f.now.criminals or 0) > 0 then lines[#lines + 1] = S("{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work.", { n = f.now.criminals }) end
	elseif k == "food" then
		if f.skipped then lines[#lines + 1] = S("People went without {n} {n:meal|meals} in the last twelve months.", { n = f.skipped }) end
		if f.food_deaths and f.food_deaths > 0 then
			lines[#lines + 1] = S("In that time, lack of food played a part in {n} {n:death|deaths}.", { n = f.food_deaths })
		end
	elseif k == "care" then
		if f.care_deaths then
			lines[#lines + 1] = S("Poor health care played a part in {n} {n:death|deaths} in the last twelve months.", { n = f.care_deaths })
		end
	elseif k == "safety" then
		local low = try(unsafe_homes)
		if low then lines[#lines + 1] = S("{n} {n:person has|people have} a home where safety is under {line}.", { line = line, n = low }) end
		if f.crime_deaths and f.crime_deaths > 0 then
			lines[#lines + 1] = S("Criminals shot {n} {n:person|people} dead in the last twelve months.", { n = f.crime_deaths })
		end
	end
	return lines
end

-- What moved since last year, one line for each direction: "Down since last year: without work 3 (from 12)."
-- by: 1 for what went up, -1 for what went down. And how much moved, in people.
local function moved(f, by)
	if not f.L then return end
	local parts, weight = {}, 0
	local function look(k, now, months)
		if type(now) ~= "number" or (f.L[months] or 0) < 1 then return end
		local last = T4PeopleYear(f.year - 1, k)
		local much = (now - last) * by
		if much >= 3 and much * 10 >= last then
			parts[#parts + 1] = S(WAS_NOW[k], { now = now, last = last })
			weight = weight + much
		end
	end
	for i = 1, #NEEDS do look(NEEDS[i], f.now[NEEDS[i]], "months") end
	if f.areas then
		look("crime", f.areas.crime.n, "months_live")
		look("polluted", f.areas.polluted.n, "months_live")
	end
	if #parts > 0 then return S(by > 0 and W"These numbers are up since last year: {list}." or W"These numbers are down since last year: {list}.", { list = join(parts) }), weight end
end

-- The two written notes. Each thing is one sentence with its number; the heaviest come first.
local function put(list, weight, text)
	if text and text ~= "" then list[#list + 1] = { w = weight, text = text, i = #list } end
end
local function written(list, nothing)
	if #list == 0 then return { nothing } end
	table.sort(list, function(a, b)
		if a.w ~= b.w then return a.w > b.w end
		return a.i < b.i
	end)
	local parts = {}
	for i = 1, #list do
		if i > (G.report_lines or 8) then break end
		parts[#parts + 1] = list[i].text
	end
	return parts
end

local function good_things(f)
	local list, now, Y = {}, f.now, f.Y
	if now.people > 0 and now.any == 0 then put(list, 100000, S("No one on the island is recorded in need.")) end
	if Y and (Y.helped or 0) > 0 then
		put(list, Y.helped * 3, S("{n} {n:person has|people have} been helped this year ({list}).", { n = Y.helped, list = by_need(Y, HELPED) }))
	end
	local into, total = try(into_line, Y)
	if into then put(list, total * 2, into) end
	if now.any > 0 then
		local none = {}
		for i = 1, #NEEDS do
			if now[NEEDS[i]] == 0 then none[#none + 1] = S(NONE_OF[NEEDS[i]]) end
		end
		if #none > 0 then put(list, 25, S("No one is recorded {list}.", { list = join(none, W"{a} or {b}") })) end
	end
	if Y and (Y.months or 0) >= 3 then
		if (Y.helped or 0) > 0 and (Y.back or 0) == 0 then
			put(list, 40, S("No one who was helped has returned to need this year."))
		end
		if (Y.sum_any or 0) > 0 and (Y.died or 0) + (Y.left or 0) == 0 then
			put(list, 30, S("No one died or left the island while in need this year."))
		end
	end
	if f.last_any and f.last_any > now.any and f.last_any - now.any >= Max(3, f.last_any / 10) then
		put(list, (f.last_any - now.any) * 3, S("{now} {now:person is|people are} in need, down from {last} last year.", { now = now.any, last = f.last_any }))
	end
	local down, much = moved(f, -1)
	if down then put(list, much * 3 - 1, down) end
	local lasted, held, broke = lasted_line(Y)
	if lasted and held + broke >= 3 and held * 4 >= (held + broke) * 3 then put(list, held * 2, lasted) end
	if Y and (Y.jobs_made or 0) > (Y.jobs_cut or 0) then put(list, (Y.jobs_made - (Y.jobs_cut or 0)) * 2, jobs_line(Y)) end
	if f.areas and f.areas.safe.n * 10 >= now.people * 6 and now.people > 0 then
		put(list, 20, S("Safer areas: {n} {n:person has|people have} a home there{share}.", { n = f.areas.safe.n, share = share(f.areas.safe.n, now.people) }))
	end
	if f.rooms and f.rooms > 0 and now.home == 0 then put(list, 15, vacancies(f)) end
	if f.plain_jobs and f.plain_jobs > 0 and now.work == 0 then
		put(list, 10, S("{n} {n:job that requires|jobs that require} no schooling {n:is|are} open.", { n = f.plain_jobs }))
	end
	for i = 1, #list do list[i].w = list[i].w + 1000000 end	-- the needs first, then how people feel about the rest
	local s = f.feel
	if s then
		for i = 1, #FEEL do
			local n = s.high[FEEL[i][1]]
			if n > 0 and n * 10 >= now.people * 6 then
				put(list, n / 4, S(FEEL[i][2], { n = n, share = share(n, now.people) }))
			end
		end
	end
	return written(list, S("Nothing to report yet."))
end

local function bad_things(f)
	local list, now, Y = {}, f.now, f.Y
	local n = now.home
	if n > 0 and (f.rooms or 0) > 0 then
		local s = S("Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}.", { n = n, rooms = f.rooms })
		put(list, n * 3 + (f.out or 0) * 2, both(s, (f.out or 0) > 0 and rent_line(f)))
	elseif n > 0 then
		put(list, n * 3, both(S("Housing: {n} {n:person is|people are} without a home.", { n = n }), f.rooms and S("No home on the island has room for another family.")))
	end
	n = now.work
	if n > 0 then
		local s
		if f.jobs and f.jobs > 0 and f.plain_jobs == 0 then
			s = S("Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling.", { n = n, jobs = f.jobs })
		elseif f.jobs and f.jobs > 0 and f.plain_jobs >= n then
			s = S("Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open.", { n = n, jobs = f.plain_jobs })
		else
			s = both(S("Work: {n} {n:person is|people are} without work.", { n = n }), f.jobs and (f.jobs == 0 and S("No job on the island is open.")
				or S("{n} {n:job that requires|jobs that require} no schooling {n:is|are} open.", { n = f.plain_jobs })))
		end
		put(list, n * 3, s)
	end
	n = now.care
	if n > 0 then
		local s = S("Health care: {n} {n:person is|people are} without good health care{share}.", { n = n, share = share(n, now.people) })
		local dead = f.care_deaths or 0
		if dead > 0 then s = both(s, S("Poor health care played a part in {n} {n:death|deaths} in the last twelve months.", { n = dead })) end
		put(list, n * 2 + dead * 10, s)
	end
	n = now.food
	if n > 0 then
		local s = S("Food: {n} {n:person is|people are} poorly fed{share}.", { n = n, share = share(n, now.people) })
		if (f.skipped or 0) > 0 then s = both(s, S("People went without {n} {n:meal|meals} in the last twelve months.", { n = f.skipped })) end
		local dead = f.food_deaths or 0
		if dead > 0 then s = both(s, S("Lack of food played a part in {n} {n:death|deaths}.", { n = dead })) end
		put(list, n * 2 + dead * 10, s)
	end
	n = now.safety
	if n > 0 then
		local s = S("Safety: {n} {n:person is|people are} unsafe{share}.", { n = n, share = share(n, now.people) })
		local dead = f.crime_deaths or 0
		if dead > 0 then s = both(s, S("Criminals shot {n} {n:person|people} dead in the last twelve months.", { n = dead })) end
		put(list, n * 2 + dead * 10, s)
	end
	if Y and (Y.back or 0) > 0 then
		put(list, Y.back * 4, S("Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list}).", { n = Y.back, list = by_need(Y, BACK) }))
	end
	if Y and (Y.died or 0) + (Y.left or 0) > 0 then
		local died, left = Y.died or 0, Y.left or 0
		put(list, (died + left) * 5, S(left == 0 and W"Left or died in need: {died} {died:person|people} died this year."
			or died == 0 and W"Left or died in need: {left} {left:person|people} left the island this year."
			or W"Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year.", { died = died, left = left }))
	end
	local up, much = moved(f, 1)
	if up then put(list, much * 3 - 1, up) end
	local lasted, held, broke = lasted_line(Y)
	if lasted and held + broke >= 3 and held * 4 < (held + broke) * 3 then put(list, broke * 3, lasted) end
	if Y and (Y.jobs_cut or 0) > (Y.jobs_made or 0) then put(list, (Y.jobs_cut - (Y.jobs_made or 0)) * 2, jobs_line(Y)) end
	for _, a in ipairs{ { "crime", W"High-crime areas: {n} {n:person has|people have} a home there{share}." },
			{ "polluted", W"Polluted areas: {n} {n:person has|people have} a home there{share}." } } do
		local g = f.areas and f.areas[a[1]]
		if g and enough(f, g.n) then
			local s = S(a[2], { n = g.n, share = share(g.n, now.people) })
			if g.average and f.areas.all.average then s = both(s, S("The average pay there is ${pay}, while on the whole island it is ${all}.", { pay = g.average, all = f.areas.all.average })) end
			put(list, g.n * 2, s)
		end
	end
	local waits, longest = {}, 0
	for i = 1, #NEEDS do
		local k = NEEDS[i]
		local wait = f.longest[k] or 0
		if now[k] > 0 and wait >= 12 then
			waits[#waits + 1] = timed(WAITING[k], wait)
			if wait > longest then longest = wait end
		end
	end
	if #waits > 0 then
		put(list, longest, S(#waits == 1 and W"Longest wait on record: {list}." or W"Longest waits on record: {list}.", { list = join(waits) }))
	end
	if f.last_any and now.any > f.last_any and now.any - f.last_any >= Max(3, f.last_any / 10) then
		put(list, (now.any - f.last_any) * 3, S("{now} {now:person is|people are} in need, up from {last} last year.", { now = now.any, last = f.last_any }))
	end
	for i = 1, #list do list[i].w = list[i].w + 1000000 end	-- the needs first, then how people feel about the rest
	local s = f.feel
	if s then
		for i = 1, #FEEL do
			local h = FEEL[i][1]
			n = s.low[h]
			if enough(f, n) then
				local text = S(FEEL[i][3], { n = n, share = share(n, now.people) })
				if h == "Liberty" and (f.eliminated or 0) > 0 then
					text = both(text, S("{n} {n:person was|people were} eliminated in the last twelve months.", { n = f.eliminated }))
				elseif h == "Entertainment" then
					if not s.fun_price then
						text = both(text, S("No working building offers any."))
					elseif s.fun_priced > 0 then
						text = both(text, S("{n} of them earn less than the cheapest entrance, ${price}.", { n = s.fun_priced, price = s.fun_price }))
					end
				elseif h == "Religion" and not s.faith_price then
					text = both(text, S("No working church is open."))
				end
				put(list, n + (h == "Liberty" and (f.eliminated or 0) * 10 or 0), text)
			end
		end
		n = s.poor_housing
		if enough(f, n) then put(list, n, S("Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}.", { n = n, share = share(n, now.people) })) end
	end
	if (f.protests or 0) > 0 then put(list, f.protests * 2, S("There {n:was|were} {n} {n:protest|protests} in the last twelve months.", { n = f.protests })) end
	return written(list, S("No unmet need is on record."))
end

-- The headline of a written note: what the facts say about people, in one sentence.
--
-- A bank of situations. Each entry: the group or groups it belongs to, a test, and one or more ways to say it,
-- each a whole sentence. The test gets the facts and the feelings (f.feel, which may be missing) and answers how
-- heavily the situation weighs: about the number of people it touches, a death counting for ten; nothing when it is
-- not the case. The heaviest situations make the headline, and a group is named once
-- (so "work and still have no home" keeps "cannot afford the rent" out). Which way of saying it is used changes
-- with the month. To add a situation, add a line here, and its sentences in people-src.
local function over(f, more, less) return more and less and more > less and more - less >= Max(3, less / 10) end
local function waited(f)	-- the longest wait, in months, among the needs people are in now
	local m = 0
	for i = 1, #NEEDS do
		local k = NEEDS[i]
		if f.now[k] > 0 and (f.longest[k] or 0) > m then m = f.longest[k] end
	end
	return m
end
local function all_high(f, s, h)
	if s and s.high[h] > 0 and s.high[h] * 10 >= f.now.people * 6 then return s.high[h] / 4, s.high[h] end
end
-- this need holds far more people than it did on average last year: half as many again, and five people more
local function fast(f, k)
	local last = f.L and (f.L.months or 0) > 0 and T4PeopleYear(f.year - 1, k)
	return last and f.now[k] - last >= Max(5, last / 2) or false
end
-- The headline bank. One entry is one situation: the group or groups it belongs to (a headline names a group
-- once), a test, and the ways to say it, each a sentence about {who}. The test gives back how much
-- the situation weighs (nothing: it does not apply), then how many people it is about (the headline says "some
-- people", "many people", "most people" by their share of everyone; nothing: just "people", and the sentence then
-- begins with that word), then whether it is getting worse fast. A way that begins with "!" goes further than the count: it is said only when the
-- situation is bad (people died, two people in five or more are in it, or it is getting worse fast); the others
-- are said when it is not. Where people died, the number is the dead.
-- What comes first in a headline: a situation in which people died, then the five needs and what the count saw.
local DEATH, NEED = 2000000, 1000000
local UNMET = {
	-- afraid, or not free
	{ "liberty", function(f, s) if s and enough(f, s.low.Liberty) and (f.eliminated or 0) > 0 then return DEATH + (s.low.Liberty + f.eliminated * 10), s.low.Liberty end end,
		W"!{who} are afraid of the police.", W"!{who} are afraid of the government.", W"!{who} are afraid to speak freely." },
	{ "liberty", function(f, s) if s and enough(f, s.low.Liberty) and (f.protests or 0) > 0 then return s.low.Liberty + f.protests, s.low.Liberty end end,
		W"{who} are protesting for their liberty.", W"{who} are protesting in the streets." },
	{ "liberty", function(f, s) if s and enough(f, s.low.Liberty) then return s.low.Liberty, s.low.Liberty end end,
		W"{who} do not feel free.", W"{who} feel they have too little liberty.", W"!{who} are afraid to speak their minds.", W"!{who} watch what they say." },
	-- food
	{ "food food_dead", function(f) if (f.food_deaths or 0) > 0 then return DEATH + (f.now.food * 2 + f.food_deaths * 10), f.food_deaths end end,
		W"!{who} are starving.", W"!{who} are dying of hunger." },
	{ "food", function(f, s) if s and enough(f, f.now.food) and s.working_hungry * 2 >= f.now.food then return NEED + (f.now.food * 2 + 1), s.working_hungry, fast(f, "food") end end,
		W"{who} work and still go hungry.", W"{who} have work and not enough food." },
	{ "food", function(f) if enough(f, f.now.food) then return NEED + (f.now.food * 2), f.now.food, fast(f, "food") end end,
		W"{who} are not getting enough food.", W"{who} are poorly fed.", W"!{who} are going hungry.", W"!{who} are being left hungry." },
	-- fun
	{ "fun", function(f, s) if s and enough(f, s.fun_priced) then return s.fun_priced + 1, s.fun_priced end end,
		W"{who} cannot afford fun.", W"{who} cannot afford a night out.", W"{who} earn too little to get in anywhere fun." },
	{ "fun", function(f, s) if s and enough(f, s.fun_none) then return s.fun_none + 1, s.fun_none end end,
		W"{who} have nowhere to go for fun.", W"{who} have nothing to do after work." },
	{ "fun", function(f, s) if s and enough(f, s.low.Entertainment) then return s.low.Entertainment, s.low.Entertainment end end,
		W"{who} are unhappy with the entertainment.", W"{who} are not having much fun.", W"!{who} are bored.", W"!{who} are not having any fun." },
	-- a home
	{ "home work", function(f, s) if s and enough(f, s.neither) and s.neither * 2 >= f.now.home then return NEED + (f.now.home * 3 + f.now.work * 3), s.neither, fast(f, "home") end end,
		W"{who} have neither work nor a home.", W"!{who} are out of work and out of doors." },
	{ "home", function(f, s) if s and enough(f, s.working_homeless) and s.working_homeless * 2 >= f.now.home then return NEED + (f.now.home * 3 + 2), s.working_homeless, fast(f, "home") end end,
		W"{who} work and still have no home.", W"{who} have a job and no home." },
	{ "home", function(f) if enough(f, f.now.home) and f.rooms and f.rooms > 0 and (f.out or 0) > 0 then return NEED + (f.now.home * 3 + f.out * 2), f.now.home, fast(f, "home") end end,
		W"{who} cannot afford the rent.", W"{who} earn too little for the homes that stand empty.", W"!{who} are kept out of empty homes by the rent." },
	{ "home", function(f) if enough(f, f.now.home) and f.rooms == 0 then return NEED + (f.now.home * 3 + 1), f.now.home, fast(f, "home") end end,
		W"{who} have nowhere to live.", W"{who} have no home to go to.", W"!{who} are being left without a roof." },
	{ "home", function(f) if enough(f, f.now.home) then return NEED + (f.now.home * 3), f.now.home, fast(f, "home") end end,
		W"{who} are without a home.", W"{who} are living in shacks or in the open.", W"!{who} are being left without a roof." },
	{ "housing", function(f, s) if s and enough(f, s.poor_housing) then return s.poor_housing, s.poor_housing end end,
		W"{who} are unhappy with their homes.", W"!{who} live in poor housing." },
	-- work
	{ "work", function(f) if enough(f, f.now.work) and f.jobs == 0 then return NEED + (f.now.work * 3 + 1), f.now.work, fast(f, "work") end end,
		W"{who} cannot find work.", W"{who} have no work to go to." },
	{ "work", function(f) if enough(f, f.now.work) and f.jobs and f.jobs > 0 and f.plain_jobs == 0 then return NEED + (f.now.work * 3 + 1), f.now.work, fast(f, "work") end end,
		W"{who} lack the schooling for the open jobs.", W"{who} are out of work while jobs wait for the schooled." },
	{ "work", function(f) if enough(f, f.now.work) then return NEED + (f.now.work * 3), f.now.work, fast(f, "work") end end,
		W"{who} are out of work.", W"{who} are without work.", W"!{who} have been left without work." },
	{ "job", function(f, s) if s and enough(f, s.low.JobSatisfaction) then return s.low.JobSatisfaction, s.low.JobSatisfaction end end,
		W"{who} are unhappy at work.", W"!{who} dislike their jobs." },
	-- health care
	{ "care care_dead", function(f) if (f.care_deaths or 0) > 0 then return DEATH + (f.now.care * 2 + f.care_deaths * 10), f.care_deaths end end,
		W"!{who} are dying for want of a doctor.", W"!{who} are dying of what a doctor could treat." },
	{ "care", function(f, s) if s and enough(f, f.now.care) and not s.care_price then return NEED + (f.now.care * 2 + 1), f.now.care, fast(f, "care") end end,
		W"{who} have no doctor to go to.", W"{who} have no clinic to go to." },
	{ "care", function(f) if enough(f, f.now.care) then return NEED + (f.now.care * 2), f.now.care, fast(f, "care") end end,
		W"{who} are without good health care.", W"{who} cannot get good health care.", W"!{who} are waiting for a doctor.", W"!{who} are left to get well on their own." },
	-- safety
	{ "safety safety_dead", function(f) if (f.crime_deaths or 0) > 0 then return DEATH + (f.now.safety * 2 + f.crime_deaths * 10), f.crime_deaths end end,
		W"!{who} are being shot dead by criminals.", W"!{who} are dying in robberies." },
	{ "safety", function(f) if enough(f, f.now.safety) then return NEED + (f.now.safety * 2), f.now.safety, fast(f, "safety") end end,
		W"{who} do not feel safe from crime.", W"{who} worry about crime.", W"!{who} are afraid of crime.", W"!{who} live in fear of crime." },
	{ "safety", function(f) if f.areas and enough(f, f.areas.crime.n) then return NEED + f.areas.crime.n, f.areas.crime.n end end,
		W"{who} live where crime is high.", W"{who} have their homes in high-crime areas." },
	-- the rest of what the game asks people
	{ "faith", function(f, s) if s and enough(f, s.low.Religion) and not s.faith_price then return s.low.Religion + 1, s.low.Religion end end,
		W"{who} have no church to go to.", W"{who} have nowhere to pray." },
	{ "faith", function(f, s) if s and enough(f, s.low.Religion) then return s.low.Religion, s.low.Religion end end,
		W"{who} are unhappy with the churches.", W"{who} want more from their churches." },
	{ "surroundings", function(f, s) if s and enough(f, s.low.Environment) then return s.low.Environment, s.low.Environment end end,
		W"{who} are unhappy with their surroundings.", W"{who} are unhappy with the state of the island.", W"!{who} live in dirty surroundings." },
	{ "surroundings", function(f) if f.areas and enough(f, f.areas.polluted.n) then return f.areas.polluted.n * 2, f.areas.polluted.n end end,
		W"{who} live in polluted areas.", W"{who} have pollution at the door.", W"!{who} breathe bad air at home." },
	{ "respect", function(f, s) if s and enough(f, s.low.Respect) then return s.low.Respect, s.low.Respect end end,
		W"{who} have little respect for El Presidente.", W"!{who} do not trust El Presidente." },
	{ "luxury", function(f, s) if s and enough(f, s.low.Cosset) then return s.low.Cosset / 2, s.low.Cosset end end,
		W"{who} go without small luxuries.", W"{who} cannot buy anything nice." },
	-- what the count has seen this year
	-- (said only when none of the three kinds of death above is: it is the same people)
	{ "lost food_dead care_dead safety_dead", function(f) if f.Y and (f.Y.died or 0) > 0 then return DEATH + Min(f.Y.died, 9), f.Y.died end end,
		W"!{who} are dying while they wait.", W"!{who} are dying still in need." },
	{ "lost", function(f) if f.Y and (f.Y.left or 0) > 0 then return NEED + (f.Y.left * 5), f.Y.left end end,
		W"{who} are leaving the island still in need.", W"!{who} are giving up and leaving." },
	{ "back", function(f) if f.Y and (f.Y.back or 0) > 0 then return NEED + (f.Y.back * 4), f.Y.back end end,
		W"{who} are back in need after being helped.", W"!{who} are slipping back into need." },
	{ "jobs work", function(f) local Y = f.Y if Y and (Y.jobs_cut or 0) - (Y.jobs_made or 0) >= Max(5, f.now.people / 20) then return NEED + (Y.jobs_cut - (Y.jobs_made or 0)) * 2 end end,
		W"People have fewer jobs to choose from.", W"People are seeing jobs disappear." },
	{ "back", function(f) local Y = f.Y if Y and (Y.broke or 0) >= 3 and (Y.broke or 0) > (Y.held or 0) then return NEED + Y.broke * 4 + 1, Y.broke end end,
		W"{who} were helped and are back in need within the year.", W"{who} did not stay helped for a year." },
	{ "wait", function(f) return waited(f) >= 24 and NEED + (6 + waited(f) / 12) end,
		W"People have been waiting for years.", W"People have waited years for help." },
	{ "wait", function(f) return waited(f) >= 12 and NEED + (4) end,
		W"People have been waiting for more than a year.", W"People have waited more than a year for help." },
	{ "trend", function(f) if over(f, f.now.any, f.last_any) then return NEED + ((f.now.any - f.last_any) * 3), nil, f.now.any - f.last_any >= Max(5, f.last_any / 2) end end,
		W"People are in need in greater numbers than last year.", W"People are worse off than last year.", W"!People are falling into need fast." },
}
local MET = {
	{ "all", function(f) return f.now.people > 0 and f.now.any == 0 and NEED + (100000) end,
		W"People are all out of need.", W"People have what they need, every one of them." },
	{ "home", function(f)
			local _, total = into_line(f.Y)
			if total then return NEED + total * 3, total end
		end,
		W"{who} are moving into homes.", W"{who} are finding homes." },
	{ "work", function(f) if f.Y and (f.Y[HELPED.work] or 0) > 0 then return NEED + (f.Y[HELPED.work] * 3), f.Y[HELPED.work] end end,
		W"{who} are finding work.", W"{who} are getting jobs." },
	{ "food", function(f) if f.Y and (f.Y[HELPED.food] or 0) > 0 then return NEED + (f.Y[HELPED.food] * 2), f.Y[HELPED.food] end end,
		W"{who} are eating better.", W"{who} are getting enough food again." },
	{ "care", function(f) if f.Y and (f.Y[HELPED.care] or 0) > 0 then return NEED + (f.Y[HELPED.care] * 2), f.Y[HELPED.care] end end,
		W"{who} are getting health care.", W"{who} are getting to a doctor." },
	{ "safety", function(f) if f.Y and (f.Y[HELPED.safety] or 0) > 0 then return NEED + (f.Y[HELPED.safety] * 2), f.Y[HELPED.safety] end end,
		W"{who} are safer from crime.", W"!{who} feel safer." },
	{ "hold", function(f) local Y = f.Y if Y and (Y.held or 0) >= 3 and (Y.held or 0) >= (Y.broke or 0) * 3 then return NEED + Y.held * 2, Y.held end end,
		W"{who} were helped a year ago and are still out of need.", W"{who} have been out of need for a whole year." },
	{ "jobs", function(f) local Y = f.Y if Y and (Y.jobs_made or 0) - (Y.jobs_cut or 0) >= Max(5, f.now.people / 20) then return NEED + (Y.jobs_made - (Y.jobs_cut or 0)) end end,
		W"{who} have more jobs to choose from.", W"{who} are seeing new jobs open." },
	{ "safety", function(f) if f.areas and f.areas.safe.n * 10 >= f.now.people * 8 then return f.areas.safe.n / 4, f.areas.safe.n end end,
		W"{who} live where crime is low.", W"{who} have their homes in safer areas." },
	{ "hold", function(f) return f.Y and (f.Y.months or 0) >= 3 and (f.Y.helped or 0) > 0 and (f.Y.back or 0) == 0 and NEED + (5) end,
		W"People are staying out of need.", W"People are not slipping back." },
	{ "trend", function(f) return over(f, f.last_any, f.now.any) and NEED + ((f.last_any - f.now.any) * 3) end,
		W"People are in need in smaller numbers than last year.", W"People are better off than last year." },
	{ "home", function(f) return f.now.any > 0 and f.now.home == 0 and NEED + (4) end, W"People all have a home." },
	{ "work", function(f) return f.now.any > 0 and f.now.work == 0 and NEED + (4) end, W"People all have work." },
	{ "food", function(f) return f.now.any > 0 and f.now.food == 0 and NEED + (4) end, W"People all have enough to eat." },
	{ "care", function(f) return f.now.any > 0 and f.now.care == 0 and NEED + (4) end, W"People all have good health care." },
	{ "safety", function(f) return f.now.any > 0 and f.now.safety == 0 and NEED + (4) end, W"People all feel safe enough." },
	{ "fun", function(f, s) return all_high(f, s, "Entertainment") end, W"{who} are happy with the entertainment.", W"!{who} are having fun.", W"!{who} are enjoying themselves." },
	{ "liberty", function(f, s) return all_high(f, s, "Liberty") end, W"{who} are happy with their liberty.", W"!{who} feel free.", W"!{who} speak their minds." },
	{ "job", function(f, s) return all_high(f, s, "JobSatisfaction") end, W"{who} are happy at work.", W"!{who} like their jobs." },
	{ "housing", function(f, s) return all_high(f, s, "Housing") end, W"{who} are happy with their homes.", W"!{who} like their homes." },
	{ "faith", function(f, s) return all_high(f, s, "Religion") end, W"{who} are happy with their churches." },
	{ "surroundings", function(f, s) return all_high(f, s, "Environment") end, W"{who} are happy with their surroundings.", W"!{who} live on a clean island." },
	{ "respect", function(f, s) return all_high(f, s, "Respect") end, W"{who} respect El Presidente.", W"!{who} trust El Presidente." },
}
-- "People", by the share of everyone: under one in twenty a few, under one in five some, under half many, then
-- most, and from seventeen in twenty nearly all. The second form is for a later part of an English sentence.
local PEOPLE = W"People"
local SHARE = {
	{ 5, W"A few people", "a few" }, { 20, W"Some people", "some" }, { 50, W"Many people", "many" },
	{ 85, W"Most people", "most" }, { 100, W"Nearly all people", "nearly all" }, { 101, W"All people", "all" },
}
local function share_of(f, n)
	local all = f.now.people
	if type(n) ~= "number" or n < 2 or all < 1 then return end	-- one person is not "a few people"
	local percent = Min(100, MulDivRound(n, 100, all))
	for i = 1, #SHARE do
		if percent < SHARE[i][1] then return i end
	end
end
local HEAD_BAD, HEAD_GOOD, HEAD_OFF = "<color 150 32 28>", "<color 34 119 34>", "</color>"	-- the red of the almanac's headings, the green of its good numbers
-- The chosen situations in one English sentence. Their own sentences begin with the same words, so those are said once:
-- "Many people cannot afford the rent." and "Many people are bored." become "Many people cannot afford the rent and are bored."
local function one_sentence(said)
	-- parts about the same share of people make one clause: "Many people cannot afford the rent and are bored";
	-- a part about another share begins a new one: "..., and a few are starving."
	local clauses = {}
	for j = 1, #said do
		local last, text = clauses[#clauses], string.match(said[j].text, "^%S+ (.*)%.$")	-- (without "{who} " or "People ", and the full stop)
		if last and last.share == said[j].share then last[#last + 1] = text
		else clauses[#clauses + 1] = { share = said[j].share, text } end
	end
	for c = 1, #clauses do
		local parts = clauses[c]
		-- "are afraid of the police and are poorly fed" reads better without the second "are", and "have nowhere
		-- to live and have no doctor" without the second "have"; only when every part begins that way
		for _, word in ipairs{ "are ", "have no" } do
			local every = #parts > 1
			for j = 1, #parts do
				if string.sub(parts[j], 1, #word) ~= word then every = false end
			end
			if every then
				local cut = word == "are " and 5 or 6
				for j = 2, #parts do parts[j] = string.sub(parts[j], cut) end
				break
			end
		end
		local text = parts[1]
		for j = 2, #parts do text = text .. (j == #parts and " and " or ", ") .. parts[j] end
		local who = parts.share and SHARE[parts.share] or false
		if c == 1 then parts.text = (who and who[2] or PEOPLE) .. " " .. text
		else parts.text = (who and who[3] or "people") .. " " .. text end
	end
	local text = clauses[1].text
	for c = 2, #clauses do
		text = text .. (#clauses == 2 and ", and " or (c == #clauses and "; and " or "; ")) .. clauses[c].text
	end
	return text .. "."
end
local function headline(bank, f)
	local most = G.headline_parts or 2
	if most < 1 then return end
	local s, found, all = f.feel, {}, f.now.people
	for i = 1, #bank do
		local ok, w, n, worse = pcall(bank[i][2], f, s)
		if ok and type(w) == "number" and w > 0 then found[#found + 1] = { w = w, i = i, n = n, worse = worse } end
	end
	if #found == 0 then return end
	table.sort(found, function(a, b)
		if a.w ~= b.w then return a.w > b.w end
		return a.i < b.i
	end)
	local good = bank == MET
	local used, said, turn = {}, {}, GameTime() / MonthLength
	for j = 1, #found do
		if #said >= most then break end
		local e, x = bank[found[j].i], found[j]
		local free = true
		for g in string.gmatch(e[1], "%S+") do
			if used[g] then free = false end
		end
		if free then
			for g in string.gmatch(e[1], "%S+") do used[g] = true end
			-- the ways that go further than the count are for a situation that is bad (or, among the good news, very good)
			local n = type(x.n) == "number" and x.n or nil
			local bad
			if good then
				bad = n and all > 0 and n * 10 >= all * 8
			else
				bad = x.w >= DEATH or x.worse or (n and all > 0 and n * 5 >= all * 2)
			end
			local ways = {}
			for k = 3, #e do
				local strong = string.sub(e[k], 1, 1) == "!"
				if strong == (bad and true or false) then ways[#ways + 1] = strong and string.sub(e[k], 2) or e[k] end
			end
			if #ways == 0 then	-- a situation with ways of one kind only
				for k = 3, #e do ways[#ways + 1] = string.sub(e[k], 1, 1) == "!" and string.sub(e[k], 2) or e[k] end
			end
			said[#said + 1] = { share = G.headline_shares ~= false and share_of(f, n) or false, text = ways[1 + (turn + x.i) % #ways] }
		end
	end
	if not WORDS[language()] then return one_sentence(said) end
	-- in another language each situation keeps its own sentence
	for j = 1, #said do
		local i = said[j].share
		said[j] = S(said[j].text, { who = { text = S(i and SHARE[i][2] or PEOPLE), form = i and i + 1 or 1 } })
	end
	return table.concat(said, " ")
end
-- for a test: every way of saying every situation, and the headline of each written note as it stands
function T4PeopleHeadlines()
	local f = facts()
	local ways = 0
	for _, bank in ipairs{ UNMET, MET } do
		for i = 1, #bank do ways = ways + #bank[i] - 2 end
	end
	return headline(UNMET, f), headline(MET, f), #UNMET + #MET, ways
end

-- Prison, as a measure of what went before it. Counts and shares, and what they can and cannot say.
local function percent(n, of) return of > 0 and MulDivRound(n, 100, of) or 0 end
local BEFORE = { home = W"Without a home: {n} of {all}{share}, compared with {others}% of other adults.", work = W"Without work: {n} of {all}{share}, compared with {others}% of other adults.",
	food = W"Poor food: {n} of {all}{share}, compared with {others}% of other adults.", care = W"Poor health care: {n} of {all}{share}, compared with {others}% of other adults.",
	safety = W"Unsafe: {n} of {all}{share}, compared with {others}% of other adults.", two = W"Two or more of these: {n} of {all}{share}, compared with {others}% of other adults.",
	plain = W"No schooling: {n} of {all}{share}, compared with {others}% of other adults." }
local FEW = 5	-- fewer people than this are not turned into shares
local function beside(say, a, b)	-- two groups by the same questions, the largest difference first
	local order = {}
	for i = 1, #NEEDS do order[i] = NEEDS[i] end
	order[#order + 1] = "plain"
	table.sort(order, function(x, y)
		local dx, dy = percent(a[x], a.n) - percent(b[x], b.n), percent(a[y], a.n) - percent(b[y], b.n)
		if dx ~= dy then return dx > dy end
		return x < y
	end)
	order[#order + 1] = "two"
	local rows = {}
	for i = 1, #order do
		local k = order[i]
		rows[i] = S(BEFORE[k], { n = a[k], all = a.n, share = a.n >= FEW and share(a[k], a.n) or "", others = percent(b[k], b.n) })
	end
	say(table.concat(rows, NL))
	if a.n < FEW then say(S("Fewer than {n} people are on record, which is too few to compare.", { n = FEW })) end
end
local function prison_note(key, f, t)
	local lines = {}
	local function say(s) lines[#lines + 1] = s end
	if key == "prison" then
		say(S("Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."))
		if t.n == 0 then say(S("No one is in prison at present.")) else
			say(S("{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds.",
				{ n = t.n, all = f.now.people, share = share(t.n, f.now.people), crime = t.crime, other = t.n - t.crime }))
		end
		if t.way > 0 then say(S("{n} {n:person is|people are} under arrest and on the way there.", { n = t.way })) end
		if (f.Y and (f.Y.months_prison or 0) > 0) or (f.L and (f.L.months_prison or 0) > 0) then
			say(S("In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before.",
				{ n = T4PeopleLately("sent"), again = T4PeopleLately("sent_again"), released = T4PeopleLately("released") }))
		else
			say(no_count_yet())
		end
		if t.children > 0 then say(S("{n} {n:child has|children have} a parent in prison.", { n = t.children })) end
		if t.places > 0 then
			say(S("There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken.", { n = t.places, taken = t.taken }))
			say(S("The term for a person sent there today is: {list}.", { list = join(t.terms) }))
		end
		if f.Y and (f.Y.died_inside or 0) > 0 then say(S("{n} {n:person has|people have} died in prison this year.", { n = f.Y.died_inside })) end
	elseif key == "crime_work" then
		say(S("Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."))
		say(S("{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job.",
			{ n = t.crooks_all, turned = T4PeopleLately("turned"), found = T4PeopleLately(HELPED.work) }))
		if t.idle_n > 0 then say(timed(IDLE, Max(1, MulDivRound(t.idle, 1, t.idle_n)))) end
		if f.jobs then
			say(both(S(f.jobs > 0 and W"{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling." or W"No job on the island is open.", { n = f.jobs, plain = f.plain_jobs }),
				S("{n} {n:person is|people are} without work.", { n = f.now.work })))
		end
		if t.crooks.n > 0 then
			say(S("This is what they had gone without in the twelve months before, compared with all other adults:"))
			beside(say, t.crooks, t.others)
		end
	elseif key == "prison_before" then
		local a, b = t.inside, t.others
		if t.n == 0 then return { S("No one is in prison at present.") } end
		if a.n == 0 then return { S("The people in prison at present went in before this record began, so the year before is not known.") } end
		say(both(S("This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."),
			a.n < t.n and S("This is on record for {n} of {all}.", { n = a.n, all = t.n })))
		beside(say, a, b)
		if t.crime > 0 then say(S("Only people without a job turn to crime, so work stands high here for anyone arrested for crime.")) end
		say(S("A difference does not prove a cause."))
	else
		if t.out == 0 and t.again == 0 then return { S("No one has been released since this record began.") } end
		say(S("Of the people who were released, {n} {n:lives|live} on the island at present.", { n = t.out }))
		if t.out > 0 then
			local function of(text, n) return S(text, { n = n, all = t.out, share = t.out >= FEW and share(n, t.out) or "" }) end
			say(of(W"{n} of {all}{share} {n:has|have} a job or {n:is|are} retired.", t.out_job) .. NL .. of(W"{n} of {all}{share} {n:has|have} a home.", t.out_home) .. NL ..
				of(W"{n} of {all}{share} {n:has|have} both.", t.out_both))
		end
		say(S("{n} {n:person has|people have} been sent to prison more than once.", { n = t.again }))
	end
	return lines
end

-- The title and the paragraphs of one note. key: "any", a need, an area, "helped", "back", "lost", "lasted", "jobs",
-- "where", "good" or "bad", "prison", "prison_before", "prison_after" or "crime_work".
local function note_text(key)
	local f = facts()
	local now, Y, L = f.now, f.Y, f.L
	local line = G.poor_below or 40
	local lines = {}
	local function say(s) lines[#lines + 1] = s end
	if key == "good" then
		local parts = good_things(f)
		local head = try(headline, MET, f)
		if head then table.insert(parts, 1, HEAD_GOOD .. head .. HEAD_OFF) end
		return S(tostring(G.met_name)), parts
	elseif key == "bad" then
		local parts = bad_things(f)
		local head = try(headline, UNMET, f)
		if head then table.insert(parts, 1, HEAD_BAD .. head .. HEAD_OFF) end
		return S(tostring(G.unmet_name)), parts
	elseif RECORDED[key] then
		return S(TITLE[key]), need_note(f, key)
	elseif key == "helped" or key == "back" then
		local helped = key == "helped"
		say(helped and S("People Helped records each person who was in need last month and is no longer in need this month.")
			or S("Back in Need records each person who was helped and is in the same need again."))
		if Y or T4PeopleLately(key) > 0 then say(S("In the last twelve months it was {n} {n:person|people}.", { n = T4PeopleLately(key) })) end
		if Y then
			local n = Y[key] or 0
			say(both(S("This year it is {n} {n:person|people} so far.", { n = n }), n > 0 and S("By need: {list}.", { list = by_need(Y, helped and HELPED or BACK) })))
			if helped then say(try(into_line, Y)) end
		else
			say(no_count_yet())
		end
		if L then say(S("Last year it was {n} {n:person|people}.", { n = L[key] or 0 })) end
		if not helped then
			say(lasted_line(Y))
			say(S("People stay on record after they are helped."))
		end
		return S(TITLE[key]), lines
	elseif key == "lasted" then
		say(S("A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."))
		say(lasted_line(Y, W"Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}.")
			or S("No one's twelve months are up yet this year, and no one has come back into need before that."))
		if Y and (Y.broke or 0) > 0 then	-- (help that lasts twelve months has held, so this is never a year or more)
			say(S("{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average.",
				{ n = Y.broke, months = Max(1, MulDivRound(Y.broke_after or 0, 1, Y.broke)) }))
		end
		say(lasted_line(L, W"Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."))
		return S(TITLE.lasted), lines
	elseif key == "jobs" then
		say(S("A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."))
		local counted = Y and (Y.months_jobs or 0) > 0
		if counted or T4PeopleLately("jobs_made") + T4PeopleLately("jobs_cut") > 0 then
			say(S("In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime.",
				{ made = T4PeopleLately("jobs_made"), lost = T4PeopleLately("jobs_cut"), found = T4PeopleLately(HELPED.work), crime = T4PeopleLately("turned") }))
		end
		if counted then
			say(jobs_line(Y))
			local made, cut = try(buildings, Y.made_at), try(buildings, Y.cut_at)
			if made then say(S("Jobs were created at: {list}.", { list = made })) end
			if cut then say(S("Jobs were lost at: {list}.", { list = cut })) end
		else
			say(no_count_yet())
		end
		if L and (L.months_jobs or 0) > 0 then say(S("Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost.", { made = L.jobs_made or 0, lost = L.jobs_cut or 0 })) end
		if Y then say(S("This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present.", { found = Y[HELPED.work] or 0, crime = Y.turned or 0, n = now.work })) end
		if f.jobs then say(jobs_open(f)) end
		return S(TITLE.jobs), lines
	elseif key == "where" then
		local A = f.areas
		if not A then return S(TITLE.where), { S("No record at present.") } end
		local function area(k)
			if A[k].n > 0 then say(both(S(WHERE[k], { n = A[k].n, share = share(A[k].n, now.people) }), who_line(A[k]))) end
		end
		say(S("People are counted by the ground their home stands on."))
		area("crime") area("middle") area("safe")
		if A.third >= 5 and A.crime.n + A.safe.n > 0 then
			say(S("Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%.",
				{ low_crime = MulDivRound(A.crime.low, 100, A.third), low_safe = MulDivRound(A.safe.low, 100, A.third),
					top_crime = MulDivRound(A.crime.top, 100, A.third), top_safe = MulDivRound(A.safe.top, 100, A.third) }))
		end
		area("polluted")
		return S(TITLE.where), lines
	elseif WHERE[key] then
		local A = f.areas
		local g = A and A[key]
		if not g then return S(TITLE[key]), { S("No record at present.") } end
		local safe = G.safe_from or 60
		say(S(g.n == 0 and NONE_THERE[key] or LIVE_THERE[key], { n = g.n, share = share(g.n, now.people), top = safe - 1,
			line = key == "safe" and safe or key == "polluted" and (G.polluted_from or 50) or line }))
		if g.n > 0 then
			say(both(who_line(g), g.average and A.all.average and S("On the whole island it is ${pay}.", { pay = A.all.average })))
			local homes = try(buildings, g.homes)
			if homes then say(S("People by kind of home: {list}.", { list = homes })) end
			if A.third >= 5 and key ~= "polluted" then
				say(S("Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%.",
					{ low = MulDivRound(g.low, 100, A.third), top = MulDivRound(g.top, 100, A.third) }))
			end
		end
		if L and (L.months_live or 0) > 0 then say(S("In an average month last year it was {n} {n:person|people}.", { n = T4PeopleYear(f.year - 1, key) })) end
		return S(TITLE[key]), lines
	elseif key == "prison" or key == "prison_before" or key == "prison_after" or key == "crime_work" then
		return S(TITLE[key]), prison_note(key, f, prison_facts())
	elseif key == "lost" then
		say(S("Left or Died in Need records each person who died, or left the island, while still in need."))
		if Y or T4PeopleLately("lost") > 0 then
			say(S("In the last twelve months {died} {died:person|people} died and {left} left the island.", { died = T4PeopleLately("died"), left = T4PeopleLately("left") }))
		end
		if Y then
			say(S("This year {died} {died:person has|people have} died and {left} {left:has|have} left the island.", { died = Y.died or 0, left = Y.left or 0 }))
			local died, left = by_need(Y, DIED), by_need(Y, LEFT)
			if died ~= "" then say(S("Those who died were in need of: {list}.", { list = died })) end
			if left ~= "" then say(S("Those who left were in need of: {list}.", { list = left })) end
		else
			say(no_count_yet())
		end
		if L then say(S("Last year {died} {died:person|people} died and {left} left the island.", { died = L.died or 0, left = L.left or 0 })) end
		return S(TITLE.lost), lines
	end
	say(now.any == 0 and S("No one on the island is recorded in need.")
		or S("{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety.", { n = now.any, all = now.people }))
	say(S("Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red.", { line = line }))
	say(S("Click a row for the record behind its number, and tick a box to draw it on the graph."))
	return S(TITLE.any), lines
end

-- The same for anyone who wants to read a note without the almanac: title, text (or nothing, and the reason).
function T4PeopleText(key)
	local ok, title, parts = pcall(note_text, key)
	if ok then return title, table.concat(parts, GAP) end
	return nil, title
end

---------------------------------------------------------------------------------------------------
-- the almanac

-- The game's own right-hand page, "Almanac Controls": what is shown when a page of ours cannot be.
local function game_page(parent)
	local show = rawget(_G, "ShowAlmanacDefault")
	if show then return show(parent) end
end

-- One row of a page: a name, a number, a box for the graph, and the page it opens.
local function row(id, label, key, value, link, first, arrow)
	local last = Translate("[[13772][N/A][]]")	-- the game's own "N/A"
	local d = ledger()
	if d and type(d.years[GetYear() - 1]) == "table" then last = T4PeopleYear(GetYear() - 1, key) end
	-- The game's arrow rule (UI/uiAlmanacBasePage.lua, CreateValues) draws "far down" for 1 against 0: no arrow then.
	if value == 1 and last == 0 then arrow = false end
	return { id = id, text = function() return S(label) end, value1 = value, value2 = last, trend = arrow or false,
		graph_type = "amount", default = first or nil, graph_params = { fn = T4PeopleYear, type = { key } }, link = link }
end

-- A row of our page opens a note in the page's own place. No page of the game's does that, and the game's click
-- handler goes on using the page after the link has run (UI/uiAlmanacBasePage.lua, CreateText: on a second click
-- it looks for the row clicked before, on a page that is gone by then). So the page is turned a moment later,
-- when the handler is through.
local function turn_to(page, key)
	local function turn()
		local almanac = GetAlmanac()
		if almanac then almanac:SetRightPage(page, false, key) end
	end
	local thread = rawget(_G, "CreateRealTimeThread")
	if thread then thread(turn) else turn() end
end

-- The game's arrows are green for up and red for down. In these rows up means more people in need, so each
-- arrow is changed for the other colour's picture turned upside down: red points up, green points down.
-- after: only arrows made after this control (nil: all of the page). If it cannot be done the game's arrows stay.
local ARROWS = { ["ui/notebookarrows.up.tga"] = "Ui/notebookarrows.down.tga", ["ui/notebookarrows.doubleup.tga"] = "Ui/notebookarrows.doubledown.tga",
	["ui/notebookarrows.down.tga"] = "Ui/notebookarrows.up.tga", ["ui/notebookarrows.doubledown.tga"] = "Ui/notebookarrows.doubleup.tga" }
local function swap_arrows(dlg, after)
	local kids = rawget(dlg, "children")
	if type(kids) ~= "table" then return end
	local from = 1
	if after then
		from = #kids + 1
		for i = 1, #kids do
			if kids[i] == after then from = i + 1 break end
		end
	end
	for i = from, #kids do
		local w = kids[i]
		local image = type(w) == "table" and rawget(w, "image")
		local other = type(image) == "string" and ARROWS[string.lower(image)]
		if other and w.SetAngle then
			w:SetImage(other)
			w:SetAngle(180)
		end
	end
end

-- The graph has one point for every year of the island. In a city that was saved before this file was there,
-- nobody was counted in the earlier years, and a line lying on zero through them would say that nobody was in
-- need. So a line of ours starts at the first year that was counted: the points of the years before are put on
-- that year's point, where nothing is drawn for them. ours: the rows that are ours, each with the month count that
-- goes with it (nil: all of the page, with the needs').
local function first_counted_year(months)
	local d, first = ledger(), nil
	if d then
		for y, Y in pairs(d.years) do
			if type(y) == "number" and type(Y) == "table" and (Y[months] or 0) > 0 and (not first or y < first) then first = y end
		end
	end
	return first
end
local function start_lines_at_the_count(dlg, ours)
	local graph = rawget(dlg, "idGraph")
	if not graph or rawget(graph, "t4people_lines") then return end
	local calc = graph.CalcValuesPos
	if type(calc) ~= "function" then return end
	rawset(graph, "t4people_lines", true)
	graph.CalcValuesPos = function(self, ...)
		local lines
		pcall(function()
			local values = self:GetValues()
			lines = {}
			for i = 1, #values do
				local v = values[i]
				local months = not ours and "months" or ours[v.id]
				local skip = months and (first_counted_year(months) or GetYear()) - InitialYear or 0
				if skip > 0 then
					local n = Min(skip, #v - 1)
					for j = 1, n do v[j] = v[n + 1] end
					v.starts = n + 1	-- (ui4k.lua lets the graph itself start about here)
					lines[i] = n
				end
			end
		end)
		calc(self, ...)
		if lines then
			pcall(function()
				local places, values = self.values_pos, self:GetValues()
				for i, n in pairs(lines) do
					local p = places[i]
					-- (ui4k.lua leaves out the years before the graph's left edge, so there can be fewer points than years)
					local out = p and #values[i] - #p or -1
					if out >= 0 and p[n + 1 - out] then
						for j = 1, n - out do p[j] = p[n + 1 - out] end
					end
				end
			end)
		end
	end
	-- the lines that were drawn while the page was being made
	graph:CalcValuesPos()
	graph:UpdateYRange()
	graph:Invalidate()
end

local function lasted_share(y)	-- "85%", or the game's "N/A" while no one's year is up
	local d = ledger()
	local Y = d and d.years[y]
	if (type(Y) ~= "table" or (Y.held or 0) + (Y.broke or 0) == 0) and GetMonth() == 1 then	-- January is counted in its last days
		y = y - 1
		Y = d and d.years[y]
	end
	if type(Y) ~= "table" or (Y.held or 0) + (Y.broke or 0) == 0 then return Translate("[[13772][N/A][]]") end
	return S("{percent}%", { percent = T4PeopleYear(y, "lasted") })
end
local function show_page(parent)
	local dlg = ShowAlmanacBasePage("idPeopleInNeed", parent)
	local now, y = count_now(), GetYear()
	local function note(key)
		return function() turn_to("PeopleNote", key) end
	end
	dlg:SetData({
		title = "",	-- set below: the game would look a title up in its translation table
		graph = true,
		{ rows = 6, separator = "empty",
			row("Part11", TITLE.any, "any", now.any, note("any"), true, true),
			row("Part12", TITLE.home, "home", now.home, note("home"), false, true),
			row("Part13", TITLE.work, "work", now.work, note("work"), false, true),
			row("Part14", TITLE.food, "food", now.food, note("food"), false, true),
			row("Part15", TITLE.care, "care", now.care, note("care"), false, true),
			row("Part16", TITLE.safety, "safety", now.safety, note("safety"), false, true),
		},
		{ rows = 3, separator = "empty",
			row("Part21", W"People Helped (12 Months)", "helped", T4PeopleLately("helped"), note("helped")),
			row("Part22", W"Back in Need (12 Months)", "back", T4PeopleLately("back"), note("back")),
			row("Part23", W"Left or Died in Need (12 Months)", "lost", T4PeopleLately("lost"), note("lost")),
		},
		{ rows = 5, separator = "empty",
			{ id = "Part31", text = function() return S(tostring(G.met_name)) end, link = note("good") },
			{ id = "Part32", text = function() return S(tostring(G.unmet_name)) end, link = note("bad") },
			{ id = "Part33", text = function() return S(TITLE.where) end, link = function() turn_to("PeopleWhere") end },
			{ id = "Part34", text = function() return S(TITLE.lasted) end, value1 = lasted_share(y), link = note("lasted") },
			{ id = "Part35", text = function() return S(TITLE.prison) end, value1 = now.prison, link = function() turn_to("PeoplePrison") end },
		},
	})
	dlg.idTitle:SetText(S(TITLE.any))
	try(swap_arrows, dlg)
	try(start_lines_at_the_count, dlg)
	return dlg
end

-- The second page: where people live. Up is worse in the first and the last three rows and better in the third.
local function show_where(parent)
	local dlg = ShowAlmanacBasePage("idPeopleWhere", parent)
	local n = count_areas(UIPlayer:GetCitizens())
	local function area(id, key, first)
		return row(id, TITLE[key], key, n[key], function() turn_to("PeopleNote", key == "nowhere" and "home" or key) end, first)
	end
	dlg:SetData({
		title = "",
		graph = true,
		{ rows = 4, separator = "empty",
			area("Part11", "crime", true), area("Part12", "middle"), area("Part13", "safe"), area("Part14", "nowhere"),
		},
		{ rows = 1, separator = "empty", area("Part21", "polluted") },
		{ rows = 2, separator = "empty",
			{ id = "Part31", text = function() return S("Who Lives Where") end, link = function() turn_to("PeopleNote", "where") end },
			{ id = "Part32", text = function() return S(TITLE.any) end, link = function() turn_to("PeopleInNeed") end },
		},
	})
	dlg.idTitle:SetText(S(TITLE.where))
	local mine = {}
	for _, id in ipairs{ "Part11", "Part12", "Part13", "Part14", "Part21" } do mine[id] = "months_live" end
	try(start_lines_at_the_count, dlg, mine)
	return dlg
end

-- The third page: prison, with the numbers it can be read beside. No arrows: up or down is not good or bad here.
local function show_prison(parent)
	local dlg = ShowAlmanacBasePage("idPeoplePrison", parent)
	local now = count_now()
	local areas = count_areas(UIPlayer:GetCitizens())
	local function note(key) return function() turn_to("PeopleNote", key) end end
	dlg:SetData({
		title = "",
		graph = true,
		{ rows = 5, separator = "empty",
			row("Part11", W"People in Prison", "prison", now.prison, note("prison"), true),
			row("Part15", W"Turned to Crime (12 Months)", "turned", T4PeopleLately("turned"), note("crime_work")),
			row("Part12", W"Sent to Prison (12 Months)", "sent", T4PeopleLately("sent"), note("prison")),
			row("Part13", W"Had Been There Before (12 Months)", "sent_again", T4PeopleLately("sent_again"), note("prison")),
			row("Part14", W"Released (12 Months)", "released", T4PeopleLately("released"), note("prison_after")),
		},
		{ rows = 3, separator = "empty",
			row("Part21", TITLE.any, "any", now.any, note("any")),
			row("Part22", TITLE.work, "work", now.work, note("work")),
			row("Part23", TITLE.crime, "crime", areas.crime, note("crime")),
		},
		{ rows = 3, separator = "empty",
			{ id = "Part31", text = function() return S(TITLE.prison_before) end, link = note("prison_before") },
			{ id = "Part32", text = function() return S(TITLE.prison_after) end, link = note("prison_after") },
			{ id = "Part33", text = function() return S(TITLE.any) end, link = function() turn_to("PeopleInNeed") end },
		},
	})
	dlg.idTitle:SetText(S(TITLE.prison))
	try(start_lines_at_the_count, dlg, { Part11 = "months_prison", Part12 = "months_prison", Part13 = "months_prison", Part14 = "months_prison", Part15 = "months_prison",
		Part21 = "months", Part22 = "months", Part23 = "months_live" })
	return dlg
end

-- The game finds a page's functions by name (UI/uiAlmanac.lua, Almanac:SetPage): ShowAlmanac<Name>, CloseAlmanac<Name>.
function ShowAlmanacPeopleInNeed(parent)
	if on() then
		local ok, dlg = pcall(show_page, parent)
		if ok and dlg then return dlg end
		fail(dlg)
		pcall(CloseAlmanacBasePage, "idPeopleInNeed")	-- a page that was begun and not finished
	end
	return game_page(parent)
end
function CloseAlmanacPeopleInNeed()
	CloseAlmanacBasePage("idPeopleInNeed")
	CloseAlmanacBasePage("idText")	-- the game's page, when it was shown in our place
end

function ShowAlmanacPeopleWhere(parent)
	if on() then
		local ok, dlg = pcall(show_where, parent)
		if ok and dlg then return dlg end
		fail(dlg)
		pcall(CloseAlmanacBasePage, "idPeopleWhere")
	end
	return game_page(parent)
end
function CloseAlmanacPeopleWhere()
	CloseAlmanacBasePage("idPeopleWhere")
	CloseAlmanacBasePage("idText")
end

function ShowAlmanacPeoplePrison(parent)
	if on() then
		local ok, dlg = pcall(show_prison, parent)
		if ok and dlg then return dlg end
		fail(dlg)
		pcall(CloseAlmanacBasePage, "idPeoplePrison")
	end
	return game_page(parent)
end
function CloseAlmanacPeoplePrison()
	CloseAlmanacBasePage("idPeoplePrison")
	CloseAlmanacBasePage("idText")
end

-- A note: the game's text page, with the words set from the top left. If they are too many for the page, the last
-- paragraphs are left out one by one (the two written notes list the largest things first).
-- The almanac's back and forward arrows ask for the page again without saying which note: the last one.
local last_note = "any"
local function show_note(parent, title, parts)
	local dlg = ShowAlmanacText(parent, "<left>" .. table.concat(parts, GAP), "", true)
	dlg.idTitle:SetText(title)
	try(function()
		local body = dlg.idTextPlain_text
		local room, wide, n = G.note_room or body.box:sizey(), body.box:sizex(), #parts	-- note_room: only a test sets it
		local text
		while true do
			text = table.concat(parts, GAP, 1, n)
			local _, high = body:MeasureText(text, 100, 100, 100, wide)
			if n <= 1 or type(high) ~= "number" or high <= room then break end
			n = n - 1
		end
		body:SetTextPrefix("<left>")
		body:SetText(text)
	end)
	return dlg
end
function ShowAlmanacPeopleNote(parent, key)
	if type(key) ~= "string" then key = last_note end
	last_note = key
	if on() then
		local ok, title, parts = pcall(note_text, key)
		if ok then
			local shown, dlg = pcall(show_note, parent, title, parts)
			if shown and dlg then return dlg end
			fail(dlg)
			pcall(CloseAlmanacBasePage, "idText")
		else
			fail(title)
		end
	end
	return game_page(parent)
end
function CloseAlmanacPeopleNote()
	CloseAlmanacBasePage("idText")
end

-- The row on the People tab, and the page that tab opens with.
-- G.inner remembers, for every function of ours that stands in for one of the game's, the game's function: if a
-- class should still carry ours when this runs again, the game's is taken out and wrapped once, never ours.
local page_hooked, almanac_hooked = false, false
G.inner = G.inner or setmetatable({}, { __mode = "k" })
local function games_own(fn)
	local hops = 0
	while G.inner[fn] and hops < 20 do fn, hops = G.inner[fn], hops + 1 end
	return fn
end
local function left_row()
	return row("Part91", TITLE.any, "any", count_now().any, function() GetAlmanac():SetRightPage("PeopleInNeed") end, false, true)
end
-- Four rows for the game's Unemployment page (Economy tab), under its rows for men and women.
local JOB_ROWS = { Part91 = "months_jobs", Part92 = "months_jobs", Part93 = "months", Part94 = "months_prison" }
local function job_rows()
	local function job(id, label, key)
		return row(id, label, key, T4PeopleLately(key), function() turn_to("PeopleNote", key == "turned" and "crime_work" or "jobs") end)
	end
	return { rows = 4, separator = "empty",
		job("Part91", W"Jobs Created (12 Months)", "jobs_made"),
		job("Part92", W"Jobs Lost (12 Months)", "jobs_cut"),
		job("Part93", W"Found Work (12 Months)", HELPED.work),
		job("Part94", W"Turned to Crime (12 Months)", "turned"),
	}
end
local function wrap_almanac()
	local page = rawget(_G, "AlmanacBasePage")
	local set = type(page) == "table" and rawget(page, "SetData")
	if type(set) == "function" and page_hooked ~= page then
		page_hooked = page
		set = games_own(set)
		local ours = function(self, data, ...)
			if on() and type(data) == "table" and type(data[1]) == "table" and self.id == "idPeople" then
				local ok, r = pcall(left_row)
				if ok and r then
					data[1][#data[1] + 1] = r
					set(self, data, ...)
					local number = rawget(self, "idRow1Part91")
					if number then try(swap_arrows, self, number) end
					try(start_lines_at_the_count, self, { Part91 = "months" })
					return
				elseif not ok then
					fail(r)
				end
			elseif on() and type(data) == "table" and self.id == "idEconomyUnemployment" then
				local ok, r = pcall(job_rows)
				if ok and r then
					data[#data + 1] = r
					set(self, data, ...)
					try(start_lines_at_the_count, self, JOB_ROWS)
					return
				elseif not ok then
					fail(r)
				end
			end
			return set(self, data, ...)
		end
		G.inner[ours] = set
		page.SetData = ours
	end
	local almanac = rawget(_G, "Almanac")
	local right = type(almanac) == "table" and rawget(almanac, "SetRightPage")
	if type(right) == "function" and almanac_hooked ~= almanac then
		almanac_hooked = almanac
		right = games_own(right)
		local ours_right = function(self, id, dontaddtobrowser, ...)
			local ours = id == "PeopleInNeed" or id == "PeopleNote" or id == "PeopleWhere" or id == "PeoplePrison"
			if (not id or id == "Default") and on() and G.first_on_people_tab and rawget(self, "left") == "People" then
				local xbox = rawget(_G, "AreScreensXboxStyle")
				if not (xbox and xbox()) then id, ours = "PeopleInNeed", true end
			end
			right(self, id, dontaddtobrowser, ...)
			if ours then
				-- The game remembers each tab's last page in the save. Ours is not remembered: a game loaded without
				-- this file would look for a page that is not there (it would show an empty one).
				pcall(function()
					local left = rawget(self, "left")
					if left then UIPlayer.ui_cache.last_almanac_pages[left] = false end
				end)
			end
		end
		G.inner[ours_right] = right
		almanac.SetRightPage = ours_right
	end
end

function OnMsg.ClassesGenerate()
	local ok, err = pcall(wrap_almanac)
	if not ok then fail(err) end
end

function OnMsg.Autorun()
	print("[T4PEOPLE] people page loaded: counting " .. tostring(G.people_page) .. ", almanac page " ..
		tostring(page_hooked and true or false) .. ", People tab " .. tostring(almanac_hooked and true or false) ..
		", kept in saves " .. tostring(type(rawget(_G, "PersistableGlobals")) == "table" and PersistableGlobals.g_T4PeopleData == true) ..
		", game language " .. tostring(select(2, pcall(rawget(_G, "GetLanguage")))) .. ", in use " .. tostring(on()))
end

-- [words begin] made by people-src/build.py: change people-src/*.txt, not these lines
WORDS["french"] = {
	["People in Need"] = "Dans le besoin",
	["Without a Home"] = "Sans logement",
	["Without Work"] = "Sans travail",
	["Poor Food"] = "Mal nourris",
	["Poor Health Care"] = "Mal soignés",
	["Unsafe"] = "En insécurité",
	["People Helped (12 Months)"] = "Aidés (12 mois)",
	["Back in Need (12 Months)"] = "Retour dans le besoin (12 mois)",
	["Left or Died in Need (12 Months)"] = "Partis ou morts (12 mois)",
	["Report on Needs Met"] = "Besoins satisfaits",
	["Report on Needs Unmet"] = "Besoins non satisfaits",
	["Where People Live"] = "Où vivent les habitants",
	["Help That Lasted a Year"] = "Aide qui a tenu un an",
	["Incarceration"] = "Incarcération",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "En quartier dangereux",
	["In Areas Between"] = "En quartier moyen",
	["In Safer Areas"] = "En quartier plus sûr",
	["No Home at All"] = "Sans aucun toit",
	["In Polluted Areas"] = "En zone polluée",
	["Who Lives Where"] = "Qui habite où",
	["People in Prison"] = "Détenus",
	["Turned to Crime (12 Months)"] = "Passés au crime (12 mois)",
	["Sent to Prison (12 Months)"] = "Incarcérés (12 mois)",
	["Had Been There Before (12 Months)"] = "Récidivistes (12 mois)",
	["Released (12 Months)"] = "Libérés (12 mois)",
	["The Year Before Prison"] = "L'année avant la prison",
	["After Prison"] = "Après la prison",
	["Jobs Created (12 Months)"] = "Emplois créés (12 mois)",
	["Jobs Lost (12 Months)"] = "Emplois perdus (12 mois)",
	["Found Work (12 Months)"] = "Embauchés (12 mois)",
	["People Helped"] = "Habitants aidés",
	["Back in Need"] = "Retour dans le besoin",
	["Left or Died in Need"] = "Partis ou morts dans le besoin",
	["Jobs Created and Lost"] = "Emplois créés et perdus",
	["Turned to Crime"] = "Passés au crime",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} ou {b}",
	["{a}, and others"] = "{a}, et d'autres",
	["{name} {n}"] = "{name} ({n})",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "logement {n}",
	["work {n}"] = "travail {n}",
	["food {n}"] = "nourriture {n}",
	["health care {n}"] = "soins {n}",
	["safety {n}"] = "sécurité {n}",
	["This year's first count is made at the end of the month."] = "Le premier décompte de l'année est fait à la fin du mois.",
	["The count begins next month."] = "Le décompte commence le mois prochain.",
	["No record at present."] = "Aucune donnée pour le moment.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "{n} {n:habitant|habitants} sur {all} {n:est recensé|sont recensés} dans le besoin, faute de logement, de travail, de nourriture correcte, de soins ou de sécurité.",
	["No one on the island is recorded in need."] = "Aucun habitant de l'île n'est recensé dans le besoin.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "La situation de chaque habitant est vérifiée une fois par mois, et la nourriture, les soins et la sécurité sont jugés insuffisants quand la satisfaction de la personne est inférieure à {line}, seuil sous lequel les chiffres du jeu passent au rouge.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Cliquez sur une ligne pour voir le détail de son chiffre, et cochez une case pour la tracer sur le graphique.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "{n} {n:habitant est recensé|habitants sont recensés} sans logement, c'est-à-dire sans aucun toit ou dans une cabane.",
	["{n} {n:person is|people are} recorded without work."] = "{n} {n:habitant est recensé|habitants sont recensés} sans travail.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n} {n:habitant est recensé comme mal nourri, car sa|habitants sont recensés comme mal nourris, car leur} propre satisfaction alimentaire est inférieure à {line}.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n} {n:habitant est recensé comme privé de bons soins, car sa|habitants sont recensés comme privés de bons soins, car leur} propre satisfaction en matière de santé est inférieure à {line}.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n} {n:habitant est recensé en insécurité, car sa|habitants sont recensés en insécurité, car leur} propre satisfaction quant à la protection contre la criminalité est inférieure à {line}.",
	["No one is recorded without a home."] = "Aucun habitant n'est recensé sans logement.",
	["No one is recorded without work."] = "Aucun habitant n'est recensé sans travail.",
	["No one is recorded poorly fed."] = "Aucun habitant n'est recensé comme mal nourri.",
	["No one is recorded without good health care."] = "Aucun habitant n'est recensé comme privé de bons soins.",
	["No one is recorded unsafe."] = "Aucun habitant n'est recensé en insécurité.",
	["The longest wait on record is {months} {months:month|months}."] = "La plus longue attente enregistrée est de {months} mois.",
	["The longest wait on record is {years} {years:year|years}."] = "La plus longue attente enregistrée est de {years} {years:an|ans}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "La plus longue attente enregistrée est de {years} {years:an|ans} et {months} mois.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "Cette année, {helped} {helped:personne a été aidée|personnes ont été aidées}, {new} {new:est nouvellement tombée|sont nouvellement tombées} dans le besoin et {back} {back:y est retombée après avoir été aidée|y sont retombées après avoir été aidées}.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:personne ne cherche plus de travail, parce qu'elle est scolarisée, retraitée ou attend un enfant|personnes ne cherchent plus de travail, parce qu'elles sont scolarisées, retraitées ou attendent un enfant}.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:personne s'est tournée|personnes se sont tournées} vers la criminalité.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "{died} {died:personne est morte|personnes sont mortes} et {left} {left:a quitté|ont quitté} l'île pendant leur attente.",
	["The homes on the island have room for {n} more {n:family|families}."] = "Les logements de l'île peuvent encore accueillir {n} {n:famille|familles}.",
	["No home on the island has room for another family."] = "Aucun logement de l'île ne peut accueillir une famille de plus.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Chaque adulte sans logement gagne assez pour être admis dans au moins un logement libre.",
	["The one adult without a home earns too little to be admitted to any open home."] = "Le seul adulte sans logement gagne trop peu pour être admis dans l'un des logements libres.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Aucun des {adults} adultes sans logement ne gagne assez pour être admis dans un logement libre.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "{n} des {adults} adultes sans logement {n:gagne trop peu pour être admis|gagnent trop peu pour être admis} dans un logement libre.",
	["This is because a household's pay must be three times the rent."] = "En effet, un ménage doit gagner trois fois le montant du loyer.",
	["People moved into these homes this year: {list}."] = "Cette année, des habitants ont emménagé dans ces logements : {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:habitant est né sur l'île ou y est arrivé|habitants sont nés sur l'île ou y sont arrivés} cette année.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "Le chiffre \"Sans abris\" de l'almanach est actuellement de {n}, car il compte une personne par ménage, alors que cette ligne compte tout le monde.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:emploi est vacant|emplois sont vacants}, dont {plain} {plain:n'exige|n'exigent} aucune scolarité.",
	["No job on the island is open."] = "Aucun emploi n'est vacant sur l'île.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "Cette année, {made} {made:emploi a été créé|emplois ont été créés} et {lost} {lost:a été perdu|ont été perdus}.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:personne vit du crime et ne compte|personnes vivent du crime et ne comptent} pas parmi les sans-travail.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "Des habitants ont dû se passer de {n} repas au cours des douze derniers mois.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "Sur cette période, le manque de nourriture a contribué à {n} décès.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "L'insuffisance des soins a contribué à {n} décès au cours des douze derniers mois.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n} {n:personne habite|personnes habitent} là où la sécurité est inférieure à {line}.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "Des criminels ont abattu {n} {n:personne|personnes} au cours des douze derniers mois.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "Habitants aidés : on y inscrit toute personne qui était dans le besoin le mois dernier et qui ne l'est plus ce mois-ci.",
	["Back in Need records each person who was helped and is in the same need again."] = "Retour dans le besoin : on y inscrit toute personne qui a été aidée et qui connaît de nouveau le même besoin.",
	["In the last twelve months it was {n} {n:person|people}."] = "Au cours des douze derniers mois, le total a été de {n} {n:personne|personnes}.",
	["This year it is {n} {n:person|people} so far."] = "Cette année, le total est pour l'instant de {n} {n:personne|personnes}.",
	["By need: {list}."] = "Par besoin : {list}.",
	["Last year it was {n} {n:person|people}."] = "L'année dernière, le total a été de {n} {n:personne|personnes}.",
	["People stay on record after they are helped."] = "Les personnes aidées restent inscrites au registre.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "Toute personne aidée est suivie pendant douze mois, et l'aide est jugée durable si le même besoin ne revient pas pendant ce temps.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Bilan de cette année : l'aide a tenu un an entier pour {n} {n:personne|personnes} sur {all}{share}.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "L'aide a tenu un an entier pour {n} {n:personne|personnes} sur {all}{share}.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "Cette année, aucun délai de douze mois n'est encore arrivé à son terme, et personne n'est retombé dans le besoin avant cela.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:personne est retombée|personnes sont retombées} plus tôt dans le besoin, après {months} mois en moyenne.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Bilan de l'année dernière : l'aide a tenu un an entier pour {n} {n:personne|personnes} sur {all}{share}.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "Partis ou morts dans le besoin : on y inscrit toute personne qui est morte, ou qui a quitté l'île, alors qu'elle était encore dans le besoin.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "Au cours des douze derniers mois, {died} {died:personne est morte|personnes sont mortes} et {left} {left:a quitté|ont quitté} l'île.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "Cette année, {died} {died:personne est morte|personnes sont mortes} et {left} {left:a quitté|ont quitté} l'île.",
	["Those who died were in need of: {list}."] = "Besoins des personnes mortes : {list}.",
	["Those who left were in need of: {list}."] = "Besoins des personnes parties : {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "L'année dernière, {died} {died:personne est morte|personnes sont mortes} et {left} {left:a quitté|ont quitté} l'île.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Un emploi est créé quand un lieu de travail ouvre ou ajoute des places, et perdu quand il ferme ou en supprime. Les lieux de travail sont vérifiés une fois par mois.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "Au cours des douze derniers mois, {made} {made:emploi a été créé|emplois ont été créés} et {lost} {lost:a été perdu|ont été perdus}, tandis que {found} {found:personne a trouvé|personnes ont trouvé} du travail et que {crime} {crime:s'est tournée|se sont tournées} vers la criminalité.",
	["Jobs were created at: {list}."] = "Emplois créés : {list}.",
	["Jobs were lost at: {list}."] = "Emplois perdus : {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "L'année dernière, {made} {made:emploi a été créé|emplois ont été créés} et {lost} {lost:a été perdu|ont été perdus}.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "Cette année, {found} {found:personne a trouvé|personnes ont trouvé} du travail et {crime} {crime:s'est tournée|se sont tournées} vers la criminalité, tandis que {n} {n:est|sont} actuellement sans travail.",
	["People are counted by the ground their home stands on."] = "Les habitants sont comptés selon le terrain où se trouve leur logement.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Quartiers dangereux : {n} {n:personne|personnes}{share} y {n:habite|habitent}.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Quartiers moyens : {n} {n:personne|personnes}{share} y {n:habite|habitent}.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Quartiers plus sûrs : {n} {n:personne|personnes}{share} y {n:habite|habitent}.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Zones polluées : {n} {n:personne|personnes}{share} y {n:habite|habitent}.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "Cela représente {children} {children:enfant|enfants}, {adults} {adults:adulte|adultes} et {retired} {retired:retraité|retraités}.",
	["The average pay is ${pay}."] = "Le salaire moyen est de {pay} $.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "Parmi le tiers des travailleurs les moins payés, {low_crime}% habitent un quartier dangereux et {low_safe}% un quartier plus sûr, contre {top_crime}% et {top_safe}% dans le tiers le mieux payé.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n} {n:personne|personnes}{share} {n:habite|habitent} là où le chiffre du jeu pour la sécurité est inférieur à {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n} {n:personne|personnes}{share} {n:habite|habitent} là où le chiffre du jeu pour la sécurité est compris entre {line} et {top}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n} {n:personne|personnes}{share} {n:habite|habitent} là où le chiffre du jeu pour la sécurité est d'au moins {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n} {n:personne|personnes}{share} {n:habite|habitent} là où le chiffre du jeu pour la pollution est d'au moins {line}.",
	["No one has a home where the game's number for safety is under {line}."] = "Personne n'habite là où le chiffre du jeu pour la sécurité est inférieur à {line}.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Personne n'habite là où le chiffre du jeu pour la sécurité est compris entre {line} et {top}.",
	["No one has a home where the game's number for safety is {line} or more."] = "Personne n'habite là où le chiffre du jeu pour la sécurité est d'au moins {line}.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Personne n'habite là où le chiffre du jeu pour la pollution est d'au moins {line}.",
	["On the whole island it is ${pay}."] = "Sur l'ensemble de l'île, il est de {pay} $.",
	["People by kind of home: {list}."] = "Habitants par type de logement : {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "Parmi le tiers des travailleurs les moins payés, {low}% habitent ici, contre {top}% dans le tiers le mieux payé.",
	["In an average month last year it was {n} {n:person|people}."] = "L'année dernière, la moyenne mensuelle était de {n} {n:personne|personnes}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "La rubrique Incarcération recense les personnes détenues dans les prisons, les donjons et les camps de travail, et elle n'est comptée ni comme un besoin ni comme une aide.",
	["No one is in prison at present."] = "Personne n'est en prison actuellement.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "{n} {n:personne|personnes} sur {all}{share} {n:est|sont} actuellement en prison, {crime} pour des actes criminels et {other} pour d'autres motifs.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n} {n:personne est en état d'arrestation et en route|personnes sont en état d'arrestation et en route} vers la prison.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "Au cours des douze derniers mois, {n} {n:personne a été incarcérée|personnes ont été incarcérées} et {released} {released:a été libérée|ont été libérées}. Parmi les personnes incarcérées, {again} {again:avait|avaient} déjà fait de la prison.",
	["{n} {n:child has|children have} a parent in prison."] = "{n} {n:enfant a|enfants ont} un parent en prison.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "On compte {n} {n:place|places} avec un gardien en service, dont {taken} {taken:occupée|occupées}.",
	["The term for a person sent there today is: {list}."] = "Durée de la peine pour une incarcération aujourd'hui : {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "{n} {n:personne est morte|personnes sont mortes} en prison cette année.",
	["{name} {years} {years:year|years}"] = "{name} ({years} {years:an|ans})",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}, {years} {years:an|ans})",
	["{name} for life"] = "{name} (à vie)",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "La criminalité est inscrite comme une activité, car c'est d'elle qu'on vit quand la recherche d'un emploi n'a rien donné. Elle est distinguée des emplois et n'est pas comptée comme une aide.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "{n} {n:personne vit|personnes vivent} actuellement du crime. Au cours des douze derniers mois, {turned} {turned:personne s'est tournée|personnes se sont tournées} vers la criminalité et {found} {found:a trouvé|ont trouvé} un emploi.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:emploi est actuellement vacant|emplois sont actuellement vacants}, dont {plain} {plain:n'exige|n'exigent} aucune scolarité.",
	["{n} {n:person is|people are} without work."] = "{n} {n:personne est|personnes sont} sans travail.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Voici ce qui leur avait manqué au cours des douze mois précédents, par rapport à tous les autres adultes :",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "Avant de se tourner vers la criminalité, ces personnes avaient été sans travail pendant {months} mois en moyenne.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "Avant de se tourner vers la criminalité, ces personnes avaient été sans travail pendant {years} {years:an|ans} en moyenne.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "Avant de se tourner vers la criminalité, ces personnes avaient été sans travail pendant {years} {years:an|ans} et {months} mois en moyenne.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Sans logement : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Sans travail : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Mal nourris : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Mal soignés : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "En insécurité : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Au moins deux de ces manques : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Aucune scolarité : {n} sur {all}{share}, contre {others}% des autres adultes.",
	["Fewer than {n} people are on record, which is too few to compare."] = "Le registre compte moins de {n} personnes, ce qui est trop peu pour comparer.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Les personnes actuellement détenues sont entrées en prison avant le début de ce registre ; on ne sait donc rien de l'année qui a précédé.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Voici ce qui avait manqué aux détenus, à un moment ou à un autre, au cours des douze mois avant qu'ils se tournent vers la criminalité, ou avant leur incarcération en cas d'arrestation pour un autre motif. Pour tous les autres adultes, le décompte porte sur les douze derniers mois.",
	["This is on record for {n} of {all}."] = "Ces renseignements sont connus pour {n} sur {all}.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Seules les personnes sans emploi se tournent vers la criminalité ; le chiffre de la ligne \"Sans travail\" est donc élevé ici pour les personnes arrêtées pour des actes criminels.",
	["A difference does not prove a cause."] = "Une différence ne prouve pas une cause.",
	["No one has been released since this record began."] = "Personne n'a été libéré depuis le début de ce registre.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "Parmi les personnes libérées, {n} {n:vit|vivent} actuellement sur l'île.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{n} sur {all}{share} {n:a un emploi ou est à la retraite|ont un emploi ou sont à la retraite}.",
	["{n} of {all}{share} {n:has|have} a home."] = "{n} sur {all}{share} {n:a|ont} un logement.",
	["{n} of {all}{share} {n:has|have} both."] = "{n} sur {all}{share} {n:a|ont} les deux.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "{n} {n:personne a été incarcérée|personnes ont été incarcérées} plus d'une fois.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "{n} {n:personne a été aidée|personnes ont été aidées} cette année ({list}).",
	["No one is recorded {list}."] = "Aucun habitant n'est recensé {list}.",
	["without a home"] = "sans logement",
	["without work"] = "sans travail",
	["poorly fed"] = "mal nourri",
	["without good health care"] = "privé de bons soins",
	["unsafe"] = "en insécurité",
	["No one who was helped has returned to need this year."] = "Aucune personne aidée n'est retombée dans le besoin cette année.",
	["No one died or left the island while in need this year."] = "Cette année, personne n'est mort ni n'a quitté l'île en étant dans le besoin.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "{n} {n:emploi n'exigeant aucune scolarité est vacant|emplois n'exigeant aucune scolarité sont vacants}.",
	["Nothing to report yet."] = "Rien à signaler pour le moment.",
	["These numbers are up since last year: {list}."] = "Ces chiffres sont en hausse depuis l'année dernière : {list}.",
	["These numbers are down since last year: {list}."] = "Ces chiffres sont en baisse depuis l'année dernière : {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "Le nombre de personnes dans le besoin est tombé de {last} l'année dernière à {now}.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "Le nombre de personnes dans le besoin est passé de {last} l'année dernière à {now}.",
	["without a home {now} (from {last})"] = "sans logement {now} (contre {last})",
	["without work {now} (from {last})"] = "sans travail {now} (contre {last})",
	["poorly fed {now} (from {last})"] = "mal nourris {now} (contre {last})",
	["without good health care {now} (from {last})"] = "privés de bons soins {now} (contre {last})",
	["unsafe {now} (from {last})"] = "en insécurité {now} (contre {last})",
	["living in high-crime areas {now} (from {last})"] = "en quartier dangereux {now} (contre {last})",
	["living in polluted areas {now} (from {last})"] = "en zone polluée {now} (contre {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Logement : {n} {n:personne est|personnes sont} sans logement, alors qu'il reste de la place pour {rooms} {rooms:famille|familles}.",
	["Housing: {n} {n:person is|people are} without a home."] = "Logement : {n} {n:personne est|personnes sont} sans logement.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Travail : {n} {n:personne est|personnes sont} sans travail, alors que {jobs} {jobs:emploi est vacant, et il exige|emplois sont vacants, et tous exigent} une scolarité.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Travail : {n} {n:personne est|personnes sont} sans travail, alors que {jobs} {jobs:emploi n'exigeant aucune scolarité est vacant|emplois n'exigeant aucune scolarité sont vacants}.",
	["Work: {n} {n:person is|people are} without work."] = "Travail : {n} {n:personne est|personnes sont} sans travail.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Santé : {n} {n:personne|personnes}{share} {n:est privée|sont privées} de bons soins.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Nourriture : {n} {n:personne|personnes}{share} {n:est mal nourrie|sont mal nourries}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "Le manque de nourriture a contribué à {n} décès.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Sécurité : {n} {n:personne|personnes}{share} {n:est|sont} en insécurité.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Retour dans le besoin : {n} {n:personne aidée y est retombée|personnes aidées y sont retombées} cette année ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "Partis ou morts dans le besoin : {died} {died:personne est morte|personnes sont mortes} cette année.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "Partis ou morts dans le besoin : {left} {left:personne a quitté|personnes ont quitté} l'île cette année.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "Partis ou morts dans le besoin : {died} {died:personne est morte|personnes sont mortes} et {left} {left:personne a quitté|personnes ont quitté} l'île cette année.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "Le salaire moyen y est de {pay} $, contre {all} $ sur l'ensemble de l'île.",
	["Longest wait on record: {list}."] = "Plus longue attente enregistrée : {list}.",
	["Longest waits on record: {list}."] = "Plus longues attentes enregistrées : {list}.",
	["without a home for {months} {months:month|months}"] = "sans logement depuis {months} mois",
	["without a home for {years} {years:year|years}"] = "sans logement depuis {years} {years:an|ans}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "sans logement depuis {years} {years:an|ans} et {months} mois",
	["without work for {months} {months:month|months}"] = "sans travail depuis {months} mois",
	["without work for {years} {years:year|years}"] = "sans travail depuis {years} {years:an|ans}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "sans travail depuis {years} {years:an|ans} et {months} mois",
	["poorly fed for {months} {months:month|months}"] = "mal nourri depuis {months} mois",
	["poorly fed for {years} {years:year|years}"] = "mal nourri depuis {years} {years:an|ans}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "mal nourri depuis {years} {years:an|ans} et {months} mois",
	["without good health care for {months} {months:month|months}"] = "privé de bons soins depuis {months} mois",
	["without good health care for {years} {years:year|years}"] = "privé de bons soins depuis {years} {years:an|ans}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "privé de bons soins depuis {years} {years:an|ans} et {months} mois",
	["unsafe for {months} {months:month|months}"] = "en insécurité depuis {months} mois",
	["unsafe for {years} {years:year|years}"] = "en insécurité depuis {years} {years:an|ans}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "en insécurité depuis {years} {years:an|ans} et {months} mois",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Liberté : {n} {n:personne|personnes}{share} {n:est satisfaite de sa|sont satisfaites de leur} liberté.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Liberté : {n} {n:personne|personnes}{share} {n:est mécontente de sa|sont mécontentes de leur} liberté.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Divertissements : {n} {n:personne|personnes}{share} {n:est satisfaite|sont satisfaites} des divertissements.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Divertissements : {n} {n:personne|personnes}{share} {n:est mécontente|sont mécontentes} des divertissements.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Religion : {n} {n:personne|personnes}{share} {n:est satisfaite|sont satisfaites} en matière de religion.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Religion : {n} {n:personne|personnes}{share} {n:est mécontente|sont mécontentes} en matière de religion.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Emploi : {n} {n:personne|personnes}{share} {n:est satisfaite de son|sont satisfaites de leur} travail.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Emploi : {n} {n:personne|personnes}{share} {n:est mécontente de son|sont mécontentes de leur} travail.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Environnement : {n} {n:personne|personnes}{share} {n:est satisfaite de son|sont satisfaites de leur} cadre de vie.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Environnement : {n} {n:personne|personnes}{share} {n:est mécontente de son|sont mécontentes de leur} cadre de vie.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Respect : {n} {n:personne|personnes}{share} {n:est satisfaite|sont satisfaites} d'El Presidente.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Respect : {n} {n:personne|personnes}{share} {n:est mécontente|sont mécontentes} d'El Presidente.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Luxe : {n} {n:personne|personnes}{share} {n:est satisfaite|sont satisfaites} des produits de luxe.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Luxe : {n} {n:personne|personnes}{share} {n:est mécontente|sont mécontentes} des produits de luxe.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "{n} {n:personne a été éliminée|personnes ont été éliminées} au cours des douze derniers mois.",
	["No working building offers any."] = "Aucun bâtiment en service n'en propose.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} d'entre elles {n:gagne|gagnent} moins que le prix d'entrée le plus bas, {price} $.",
	["No working church is open."] = "Aucune église n'est en service.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Qualité du logement : {n} {n:personne logée|personnes logées}{share} {n:est mécontente de son|sont mécontentes de leur} logement.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "Il y a eu {n} {n:manifestation|manifestations} au cours des douze derniers mois.",
	["No unmet need is on record."] = "Aucun besoin non satisfait n'est enregistré.",
	["People"] = "Des habitants",
	["A few people"] = "Quelques habitants",
	["Some people"] = "Certains habitants",
	["Many people"] = "Beaucoup d'habitants",
	["Most people"] = "La plupart des habitants",
	["Nearly all people"] = "Presque tous les habitants",
	["All people"] = "Tous les habitants",
	["{who} are afraid of the police."] = "{who} ont peur de la police.",
	["{who} are afraid of the government."] = "{who} ont peur du gouvernement.",
	["{who} are afraid to speak freely."] = "{who} ont peur de parler librement.",
	["{who} are protesting for their liberty."] = "{who} manifestent pour leur liberté.",
	["{who} are protesting in the streets."] = "{who} manifestent dans les rues.",
	["{who} do not feel free."] = "{who} se sentent privés de liberté.",
	["{who} feel they have too little liberty."] = "{who} trouvent qu'ils ont trop peu de liberté.",
	["{who} are afraid to speak their minds."] = "{who} ont peur de dire ce qu'ils pensent.",
	["{who} watch what they say."] = "{who} surveillent leurs paroles.",
	["{who} are starving."] = "{who} sont affamés.",
	["{who} are dying of hunger."] = "{who} meurent de faim.",
	["{who} work and still go hungry."] = "{who} travaillent et ont pourtant faim.",
	["{who} have work and not enough food."] = "{who} ont du travail, mais trop peu à manger.",
	["{who} are not getting enough food."] = "{who} manquent de nourriture.",
	["{who} are poorly fed."] = "{who} sont mal nourris.",
	["{who} are going hungry."] = "{who} souffrent de la faim.",
	["{who} are being left hungry."] = "{who} sont abandonnés à la faim.",
	["{who} cannot afford fun."] = "{who} n'ont aucun argent pour les loisirs.",
	["{who} cannot afford a night out."] = "{who} sont trop pauvres pour sortir le soir.",
	["{who} earn too little to get in anywhere fun."] = "{who} gagnent trop peu pour entrer dans un lieu de divertissement.",
	["{who} have nowhere to go for fun."] = "{who} n'ont nulle part où se divertir.",
	["{who} have nothing to do after work."] = "{who} n'ont rien à faire après le travail.",
	["{who} are unhappy with the entertainment."] = "{who} sont mécontents des divertissements.",
	["{who} are not having much fun."] = "{who} s'amusent peu.",
	["{who} are bored."] = "{who} s'ennuient.",
	["{who} are not having any fun."] = "{who} n'ont aucune distraction.",
	["{who} have neither work nor a home."] = "{who} n'ont ni travail ni logement.",
	["{who} are out of work and out of doors."] = "{who} sont sans travail et à la rue.",
	["{who} work and still have no home."] = "{who} travaillent et restent pourtant sans logement.",
	["{who} have a job and no home."] = "{who} ont un emploi, mais aucun logement.",
	["{who} cannot afford the rent."] = "{who} sont incapables de payer un loyer.",
	["{who} earn too little for the homes that stand empty."] = "{who} gagnent trop peu pour les logements restés vides.",
	["{who} are kept out of empty homes by the rent."] = "{who} restent à la porte de logements vides à cause du loyer.",
	["{who} have nowhere to live."] = "{who} n'ont nulle part où vivre.",
	["{who} have no home to go to."] = "{who} n'ont aucun foyer où rentrer.",
	["{who} are being left without a roof."] = "{who} sont laissés sans toit.",
	["{who} are without a home."] = "{who} sont sans logement.",
	["{who} are living in shacks or in the open."] = "{who} vivent dans des cabanes ou dehors.",
	["{who} are unhappy with their homes."] = "{who} sont mécontents de leur logement.",
	["{who} live in poor housing."] = "{who} sont mal logés.",
	["{who} cannot find work."] = "{who} cherchent en vain du travail.",
	["{who} have no work to go to."] = "{who} n'ont aucun lieu de travail où aller.",
	["{who} lack the schooling for the open jobs."] = "{who} manquent de l'instruction qu'exigent les emplois vacants.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} restent sans travail alors que des emplois attendent des gens instruits.",
	["{who} are out of work."] = "{who} sont au chômage.",
	["{who} are without work."] = "{who} sont sans travail.",
	["{who} have been left without work."] = "{who} ont été laissés sans travail.",
	["{who} are unhappy at work."] = "{who} sont malheureux au travail.",
	["{who} dislike their jobs."] = "{who} aiment peu leur travail.",
	["{who} are dying for want of a doctor."] = "{who} meurent faute de médecin.",
	["{who} are dying of what a doctor could treat."] = "{who} meurent de maux qu'un médecin pourrait soigner.",
	["{who} have no doctor to go to."] = "{who} n'ont aucun médecin à consulter.",
	["{who} have no clinic to go to."] = "{who} n'ont aucune clinique où aller.",
	["{who} are without good health care."] = "{who} manquent de bons soins médicaux.",
	["{who} cannot get good health care."] = "{who} restent privés de bons soins.",
	["{who} are waiting for a doctor."] = "{who} attendent un médecin.",
	["{who} are left to get well on their own."] = "{who} doivent guérir par leurs propres moyens.",
	["{who} are being shot dead by criminals."] = "{who} tombent sous les balles des criminels.",
	["{who} are dying in robberies."] = "{who} meurent dans des vols à main armée.",
	["{who} do not feel safe from crime."] = "{who} se sentent menacés par la criminalité.",
	["{who} worry about crime."] = "{who} s'inquiètent de la criminalité.",
	["{who} are afraid of crime."] = "{who} ont peur des criminels.",
	["{who} live in fear of crime."] = "{who} vivent dans la peur du crime.",
	["{who} live where crime is high."] = "{who} vivent là où la criminalité est forte.",
	["{who} have their homes in high-crime areas."] = "{who} sont logés dans des quartiers dangereux.",
	["{who} have no church to go to."] = "{who} n'ont aucune église où aller.",
	["{who} have nowhere to pray."] = "{who} n'ont nulle part où prier.",
	["{who} are unhappy with the churches."] = "{who} sont mécontents des églises.",
	["{who} want more from their churches."] = "{who} attendent davantage de leurs églises.",
	["{who} are unhappy with their surroundings."] = "{who} sont mécontents de leur cadre de vie.",
	["{who} are unhappy with the state of the island."] = "{who} sont mécontents de l'état de l'île.",
	["{who} live in dirty surroundings."] = "{who} vivent dans la saleté.",
	["{who} live in polluted areas."] = "{who} vivent dans des zones polluées.",
	["{who} have pollution at the door."] = "{who} ont la pollution à leur porte.",
	["{who} breathe bad air at home."] = "{who} respirent chez eux un air malsain.",
	["{who} have little respect for El Presidente."] = "{who} ont peu de respect pour El Presidente.",
	["{who} do not trust El Presidente."] = "{who} se méfient d'El Presidente.",
	["{who} go without small luxuries."] = "{who} vivent sans le moindre petit luxe.",
	["{who} cannot buy anything nice."] = "{who} ne peuvent rien s'offrir d'agréable.",
	["{who} are dying while they wait."] = "{who} meurent en attendant.",
	["{who} are dying still in need."] = "{who} meurent avant d'être sortis du besoin.",
	["{who} are leaving the island still in need."] = "{who} quittent l'île sans être sortis du besoin.",
	["{who} are giving up and leaving."] = "{who} renoncent et s'en vont.",
	["{who} are back in need after being helped."] = "{who} retombent dans le besoin après avoir été aidés.",
	["{who} are slipping back into need."] = "{who} glissent à nouveau vers le besoin.",
	["People have fewer jobs to choose from."] = "Les habitants ont moins d'emplois au choix.",
	["People are seeing jobs disappear."] = "Les habitants voient des emplois disparaître.",
	["{who} were helped and are back in need within the year."] = "{who} avaient été aidés et sont retombés dans le besoin dans l'année.",
	["{who} did not stay helped for a year."] = "{who} ont perdu en moins d'un an le bénéfice de l'aide reçue.",
	["People have been waiting for years."] = "Des habitants attendent depuis des années.",
	["People have waited years for help."] = "Des habitants ont attendu une aide pendant des années.",
	["People have been waiting for more than a year."] = "Des habitants attendent depuis plus d'un an.",
	["People have waited more than a year for help."] = "Des habitants ont attendu une aide plus d'un an.",
	["People are in need in greater numbers than last year."] = "Les habitants dans le besoin sont plus nombreux que l'année dernière.",
	["People are worse off than last year."] = "Les habitants vivent moins bien que l'année dernière.",
	["People are falling into need fast."] = "Les habitants tombent vite dans le besoin.",
	["People are all out of need."] = "Plus personne n'est dans le besoin.",
	["People have what they need, every one of them."] = "Tous les habitants, sans exception, ont ce qu'il leur faut.",
	["{who} are moving into homes."] = "{who} s'installent dans un logement.",
	["{who} are finding homes."] = "{who} trouvent à se loger.",
	["{who} are finding work."] = "{who} trouvent du travail.",
	["{who} are getting jobs."] = "{who} obtiennent un emploi.",
	["{who} are eating better."] = "{who} mangent mieux.",
	["{who} are getting enough food again."] = "{who} mangent de nouveau à leur faim.",
	["{who} are getting health care."] = "{who} reçoivent des soins.",
	["{who} are getting to a doctor."] = "{who} arrivent à voir un médecin.",
	["{who} are safer from crime."] = "{who} sont mieux protégés contre la criminalité.",
	["{who} feel safer."] = "{who} se sentent plus en sécurité.",
	["{who} were helped a year ago and are still out of need."] = "{who} ont été aidés il y a un an et restent à l'abri du besoin.",
	["{who} have been out of need for a whole year."] = "{who} sont à l'abri du besoin depuis un an entier.",
	["{who} have more jobs to choose from."] = "{who} ont plus d'emplois au choix.",
	["{who} are seeing new jobs open."] = "{who} voient s'ouvrir de nouveaux emplois.",
	["{who} live where crime is low."] = "{who} vivent là où la criminalité est faible.",
	["{who} have their homes in safer areas."] = "{who} sont logés dans des quartiers plus sûrs.",
	["People are staying out of need."] = "Les habitants restent à l'abri du besoin.",
	["People are not slipping back."] = "Les habitants ne retombent pas dans le besoin.",
	["People are in need in smaller numbers than last year."] = "Les habitants dans le besoin sont moins nombreux que l'année dernière.",
	["People are better off than last year."] = "Les habitants vivent mieux que l'année dernière.",
	["People all have a home."] = "Tout le monde a un logement.",
	["People all have work."] = "Tout le monde a du travail.",
	["People all have enough to eat."] = "Tout le monde mange à sa faim.",
	["People all have good health care."] = "Tout le monde est bien soigné.",
	["People all feel safe enough."] = "Tout le monde se sent assez en sécurité.",
	["{who} are happy with the entertainment."] = "{who} sont satisfaits des divertissements.",
	["{who} are having fun."] = "{who} s'amusent.",
	["{who} are enjoying themselves."] = "{who} prennent du bon temps.",
	["{who} are happy with their liberty."] = "{who} sont satisfaits de leur liberté.",
	["{who} feel free."] = "{who} se sentent libres.",
	["{who} speak their minds."] = "{who} disent ce qu'ils pensent.",
	["{who} are happy at work."] = "{who} sont heureux au travail.",
	["{who} like their jobs."] = "{who} aiment leur travail.",
	["{who} are happy with their homes."] = "{who} sont satisfaits de leur logement.",
	["{who} like their homes."] = "{who} se plaisent chez eux.",
	["{who} are happy with their churches."] = "{who} sont satisfaits de leurs églises.",
	["{who} are happy with their surroundings."] = "{who} sont satisfaits de leur cadre de vie.",
	["{who} live on a clean island."] = "{who} vivent sur une île propre.",
	["{who} respect El Presidente."] = "{who} respectent El Presidente.",
	["{who} trust El Presidente."] = "{who} font confiance à El Presidente.",
}
WORDS["german"] = {
	["People in Need"] = "Menschen in Not",
	["Without a Home"] = "Ohne Wohnung",
	["Without Work"] = "Ohne Arbeit",
	["Poor Food"] = "Schlechte Nahrung",
	["Poor Health Care"] = "Mangelnde Arztversorgung",
	["Unsafe"] = "Ohne Sicherheit",
	["People Helped (12 Months)"] = "Geholfen (12 Monate)",
	["Back in Need (12 Months)"] = "Erneut in Not (12 Monate)",
	["Left or Died in Need (12 Months)"] = "Fort oder gestorben (12 Monate)",
	["Report on Needs Met"] = "Bericht: Gedeckter Bedarf",
	["Report on Needs Unmet"] = "Bericht: Ungedeckter Bedarf",
	["Where People Live"] = "Wo die Menschen wohnen",
	["Help That Lasted a Year"] = "Hilfe, die ein Jahr hielt",
	["Incarceration"] = "Haft",
	["{percent}%"] = "{percent} %",
	["In High-Crime Areas"] = "Bei hoher Kriminalität",
	["In Areas Between"] = "In mittleren Gegenden",
	["In Safer Areas"] = "In sichereren Gegenden",
	["No Home at All"] = "Ganz ohne Unterkunft",
	["In Polluted Areas"] = "In verschmutzten Gegenden",
	["Who Lives Where"] = "Wer wo wohnt",
	["People in Prison"] = "Menschen in Haft",
	["Turned to Crime (12 Months)"] = "Kriminell geworden (12 Monate)",
	["Sent to Prison (12 Months)"] = "Neu in Haft (12 Monate)",
	["Had Been There Before (12 Months)"] = "Schon früher in Haft (12 Monate)",
	["Released (12 Months)"] = "Entlassen (12 Monate)",
	["The Year Before Prison"] = "Das Jahr vor der Haft",
	["After Prison"] = "Nach der Haft",
	["Jobs Created (12 Months)"] = "Neue Stellen (12 Monate)",
	["Jobs Lost (12 Months)"] = "Verlorene Stellen (12 Monate)",
	["Found Work (12 Months)"] = "Arbeit gefunden (12 Monate)",
	["People Helped"] = "Aus der Not geholfen",
	["Back in Need"] = "Erneut in Not",
	["Left or Died in Need"] = "In Not gestorben oder fortgezogen",
	["Jobs Created and Lost"] = "Neue und verlorene Stellen",
	["Turned to Crime"] = "Kriminell geworden",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} oder {b}",
	["{a}, and others"] = "{a} und andere",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent} %)",
	["a home {n}"] = "Wohnung {n}",
	["work {n}"] = "Arbeit {n}",
	["food {n}"] = "Nahrung {n}",
	["health care {n}"] = "Gesundheitsversorgung {n}",
	["safety {n}"] = "Sicherheit {n}",
	["This year's first count is made at the end of the month."] = "Die erste Zählung dieses Jahres erfolgt am Monatsende.",
	["The count begins next month."] = "Die Zählung beginnt nächsten Monat.",
	["No record at present."] = "Zurzeit liegt kein Eintrag vor.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "Von {all} {all:Menschen|Menschen} {n:ist|sind} {n} als notleidend erfasst, weil ihnen eine Wohnung oder Arbeit fehlt oder weil es bei Nahrung, Gesundheitsversorgung oder Sicherheit schlecht steht.",
	["No one on the island is recorded in need."] = "Niemand auf der Insel ist als notleidend erfasst.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "Jeder Mensch wird einmal im Monat geprüft, und Nahrung, Gesundheitsversorgung und Sicherheit gelten als schlecht, wenn die eigene Zufriedenheit unter {line} liegt, also dort, wo die Zahlen im Spiel rot werden.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Ein Klick auf eine Zeile zeigt, was hinter ihrer Zahl steht, und ein Haken im Kästchen zeichnet sie in das Diagramm ein.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "{n} {n:Mensch ist|Menschen sind} als wohnungslos erfasst, das heißt ganz ohne Unterkunft oder in einer Hütte.",
	["{n} {n:person is|people are} recorded without work."] = "{n} {n:Mensch ist|Menschen sind} als arbeitslos erfasst.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n} {n:Mensch ist|Menschen sind} als schlecht ernährt erfasst, weil die eigene Zufriedenheit mit der Nahrung unter {line} liegt.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n} {n:Mensch ist|Menschen sind} ohne gute Gesundheitsversorgung erfasst, weil die eigene Zufriedenheit damit unter {line} liegt.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n} {n:Mensch ist|Menschen sind} ohne Sicherheit erfasst, weil die eigene Zufriedenheit mit dem Schutz vor Verbrechen unter {line} liegt.",
	["No one is recorded without a home."] = "Niemand ist als wohnungslos erfasst.",
	["No one is recorded without work."] = "Niemand ist als arbeitslos erfasst.",
	["No one is recorded poorly fed."] = "Niemand ist als schlecht ernährt erfasst.",
	["No one is recorded without good health care."] = "Niemand ist ohne gute Gesundheitsversorgung erfasst.",
	["No one is recorded unsafe."] = "Niemand ist ohne Sicherheit erfasst.",
	["The longest wait on record is {months} {months:month|months}."] = "Die längste erfasste Wartezeit beträgt {months} {months:Monat|Monate}.",
	["The longest wait on record is {years} {years:year|years}."] = "Die längste erfasste Wartezeit beträgt {years} {years:Jahr|Jahre}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "Die längste erfasste Wartezeit beträgt {years} {years:Jahr|Jahre} und {months} {months:Monat|Monate}.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "In diesem Jahr wurde {helped} {helped:Menschen|Menschen} geholfen, {new} {new:ist|sind} neu in Not geraten, und {back} {back:ist|sind} nach erhaltener Hilfe wieder in Not geraten.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:Mensch sucht|Menschen suchen} wegen Schule, Ruhestand oder Schwangerschaft nicht mehr.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:Mensch ist|Menschen sind} kriminell geworden.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "{died} {died:Mensch ist|Menschen sind} gestorben und {left} {left:hat|haben} die Insel verlassen, während sie noch auf Hilfe warteten.",
	["The homes on the island have room for {n} more {n:family|families}."] = "In den Wohnungen der Insel ist noch Platz für {n} weitere {n:Familie|Familien}.",
	["No home on the island has room for another family."] = "In keiner Wohnung der Insel ist noch Platz für eine weitere Familie.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Alle Erwachsenen ohne Wohnung verdienen genug, um in mindestens eine freie Wohnung einziehen zu dürfen.",
	["The one adult without a home earns too little to be admitted to any open home."] = "Der eine Erwachsene ohne Wohnung verdient zu wenig, um in eine der freien Wohnungen einziehen zu dürfen.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Keiner der {adults} Erwachsenen ohne Wohnung verdient genug, um in eine der freien Wohnungen einziehen zu dürfen.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "{n} der {adults} Erwachsenen ohne Wohnung {n:verdient|verdienen} zu wenig, um in eine der freien Wohnungen einziehen zu dürfen.",
	["This is because a household's pay must be three times the rent."] = "Der Grund ist, dass ein Haushalt das Dreifache der Miete verdienen muss.",
	["People moved into these homes this year: {list}."] = "In diese Wohnungen sind in diesem Jahr Menschen eingezogen: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:Mensch ist|Menschen sind} in diesem Jahr auf der Insel geboren worden oder angekommen.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "Die Zahl \"Obdachlos\" im Journal beträgt zurzeit {n}, weil dort nur eine Person je Haushalt zählt, während diese Zeile jeden Menschen zählt.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:Stelle ist|Stellen sind} frei, darunter {plain}, für die keine Schulbildung nötig ist.",
	["No job on the island is open."] = "Auf der Insel ist keine Stelle frei.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "In diesem Jahr {made:ist|sind} {made} {made:Stelle|Stellen} entstanden und {lost} {lost:ist|sind} verloren gegangen.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:Mensch lebt|Menschen leben} vom Verbrechen und {n:zählt|zählen} nicht zu den Menschen ohne Arbeit.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "In den letzten zwölf Monaten mussten Menschen auf {n} {n:Mahlzeit|Mahlzeiten} verzichten.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "In dieser Zeit spielte Nahrungsmangel bei {n} {n:Todesfall|Todesfällen} eine Rolle.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "In den letzten zwölf Monaten spielte schlechte Gesundheitsversorgung bei {n} {n:Todesfall|Todesfällen} eine Rolle.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n} {n:Mensch wohnt|Menschen wohnen} dort, wo die Sicherheit unter {line} liegt.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "Verbrecher haben in den letzten zwölf Monaten {n} {n:Menschen|Menschen} erschossen.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "\"Aus der Not geholfen\" erfasst alle, die im letzten Monat in Not waren und es in diesem Monat nicht mehr sind.",
	["Back in Need records each person who was helped and is in the same need again."] = "\"Erneut in Not\" erfasst alle, denen geholfen wurde und die wieder in derselben Not sind.",
	["In the last twelve months it was {n} {n:person|people}."] = "In den letzten zwölf Monaten {n:war|waren} es {n} {n:Mensch|Menschen}.",
	["This year it is {n} {n:person|people} so far."] = "In diesem Jahr {n:ist|sind} es bisher {n} {n:Mensch|Menschen}.",
	["By need: {list}."] = "Nach Bedarf: {list}.",
	["Last year it was {n} {n:person|people}."] = "Im letzten Jahr {n:war|waren} es {n} {n:Mensch|Menschen}.",
	["People stay on record after they are helped."] = "Auch nach erhaltener Hilfe bleiben die Menschen erfasst.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "Wem geholfen wurde, der wird noch zwölf Monate lang geprüft, und die Hilfe hat gehalten, wenn dieselbe Not in dieser Zeit nicht wiederkehrt.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Bei den in diesem Jahr Gezählten hielt die Hilfe für {n} von {all} {all:Menschen|Menschen}{share} ein volles Jahr.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Die Hilfe hielt für {n} von {all} {all:Menschen|Menschen}{share} ein volles Jahr.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "In diesem Jahr sind noch für niemanden die zwölf Monate um, und bisher ist auch niemand vorher wieder in Not geraten.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:Mensch war|Menschen waren} schon früher wieder in Not, im Durchschnitt nach {months} {months:Monat|Monaten}.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Bei den im letzten Jahr Gezählten hielt die Hilfe für {n} von {all} {all:Menschen|Menschen}{share} ein volles Jahr.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "\"In Not gestorben oder fortgezogen\" erfasst alle, die noch in Not waren, als sie starben oder die Insel verließen.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "In den letzten zwölf Monaten {died:ist|sind} {died} {died:Mensch|Menschen} gestorben und {left} {left:hat|haben} die Insel verlassen.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "In diesem Jahr {died:ist|sind} {died} {died:Mensch|Menschen} gestorben und {left} {left:hat|haben} die Insel verlassen.",
	["Those who died were in need of: {list}."] = "Den Verstorbenen fehlte: {list}.",
	["Those who left were in need of: {list}."] = "Den Fortgezogenen fehlte: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "Im letzten Jahr {died:ist|sind} {died} {died:Mensch|Menschen} gestorben und {left} {left:hat|haben} die Insel verlassen.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Eine Stelle entsteht, wenn ein Betrieb öffnet oder Platz für mehr Arbeitskräfte schafft, und sie geht verloren, wenn er schließt oder Plätze streicht. Die Betriebe werden einmal im Monat geprüft.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "In den letzten zwölf Monaten {made:ist|sind} {made} {made:Stelle|Stellen} entstanden und {lost} {lost:ist|sind} verloren gegangen, während {found} {found:Mensch|Menschen} Arbeit gefunden {found:hat|haben} und {crime} kriminell geworden {crime:ist|sind}.",
	["Jobs were created at: {list}."] = "Stellen sind hier entstanden: {list}.",
	["Jobs were lost at: {list}."] = "Stellen sind hier verloren gegangen: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "Im letzten Jahr {made:ist|sind} {made} {made:Stelle|Stellen} entstanden und {lost} {lost:ist|sind} verloren gegangen.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "In diesem Jahr {found:hat|haben} {found} {found:Mensch|Menschen} Arbeit gefunden und {crime} {crime:ist|sind} kriminell geworden, während zurzeit {n} ohne Arbeit {n:ist|sind}.",
	["People are counted by the ground their home stands on."] = "Gezählt wird nach dem Grund, auf dem die eigene Wohnung steht.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Gegenden mit hoher Kriminalität: Dort {n:wohnt|wohnen} {n} {n:Mensch|Menschen}{share}.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Mittlere Gegenden: Dort {n:wohnt|wohnen} {n} {n:Mensch|Menschen}{share}.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Sicherere Gegenden: Dort {n:wohnt|wohnen} {n} {n:Mensch|Menschen}{share}.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Verschmutzte Gegenden: Dort {n:wohnt|wohnen} {n} {n:Mensch|Menschen}{share}.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "Das sind {children} {children:Kind|Kinder}, {adults} {adults:Erwachsener|Erwachsene} und {retired} {retired:Mensch|Menschen} im Ruhestand.",
	["The average pay is ${pay}."] = "Der Durchschnittslohn beträgt ${pay}.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "Vom am schlechtesten bezahlten Drittel der Arbeitskräfte wohnen {low_crime} % in Gegenden mit hoher Kriminalität und {low_safe} % in sichereren Gegenden, beim am besten bezahlten Drittel sind es {top_crime} % und {top_safe} %.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n} {n:Mensch|Menschen}{share} {n:wohnt|wohnen} dort, wo der Sicherheitswert im Spiel unter {line} liegt.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n} {n:Mensch|Menschen}{share} {n:wohnt|wohnen} dort, wo der Sicherheitswert im Spiel zwischen {line} und {top} liegt.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n} {n:Mensch|Menschen}{share} {n:wohnt|wohnen} dort, wo der Sicherheitswert im Spiel {line} oder höher ist.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n} {n:Mensch|Menschen}{share} {n:wohnt|wohnen} dort, wo der Verschmutzungswert im Spiel {line} oder höher ist.",
	["No one has a home where the game's number for safety is under {line}."] = "Niemand wohnt dort, wo der Sicherheitswert im Spiel unter {line} liegt.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Niemand wohnt dort, wo der Sicherheitswert im Spiel zwischen {line} und {top} liegt.",
	["No one has a home where the game's number for safety is {line} or more."] = "Niemand wohnt dort, wo der Sicherheitswert im Spiel {line} oder höher ist.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Niemand wohnt dort, wo der Verschmutzungswert im Spiel {line} oder höher ist.",
	["On the whole island it is ${pay}."] = "Auf der ganzen Insel beträgt er ${pay}.",
	["People by kind of home: {list}."] = "Menschen nach Art der Wohnung: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "Vom am schlechtesten bezahlten Drittel der Arbeitskräfte wohnen {low} % hier, beim am besten bezahlten Drittel sind es {top} %.",
	["In an average month last year it was {n} {n:person|people}."] = "In einem durchschnittlichen Monat des letzten Jahres {n:war|waren} es {n} {n:Mensch|Menschen}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "Unter \"Haft\" werden die Menschen in Gefängnissen, Kerkern und Arbeitslagern erfasst, und das zählt weder als Not noch als Hilfe.",
	["No one is in prison at present."] = "Zurzeit ist niemand in Haft.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "{n} von {all} {all:Menschen|Menschen}{share} {n:ist|sind} zurzeit in Haft, {crime} wegen eines Verbrechens und {other} aus anderen Gründen.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n} {n:Mensch ist|Menschen sind} verhaftet und auf dem Weg dorthin.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "In den letzten zwölf Monaten {n:kam|kamen} {n} {n:Mensch|Menschen} in Haft und {released} {released:wurde|wurden} entlassen. Von den neu Inhaftierten {again:war|waren} {again} schon früher in Haft.",
	["{n} {n:child has|children have} a parent in prison."] = "{n} {n:Kind hat|Kinder haben} einen Elternteil in Haft.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "Bewachte Haftplätze gibt es {n}, davon {taken:ist|sind} {taken} belegt.",
	["The term for a person sent there today is: {list}."] = "Wer heute eingewiesen wird, bleibt so lange: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "{n} {n:Mensch ist|Menschen sind} in diesem Jahr in Haft gestorben.",
	["{name} {years} {years:year|years}"] = "{name} {years} {years:Jahr|Jahre}",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}) {years} {years:Jahr|Jahre}",
	["{name} for life"] = "{name} lebenslang",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "Das Verbrechen wird als eine Art Erwerb erfasst, denn davon leben Menschen, wenn es mit einer Arbeit nicht geklappt hat. Es wird getrennt von den Stellen geführt und zählt nicht als Hilfe.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "{n} {n:Mensch lebt|Menschen leben} zurzeit vom Verbrechen. In den letzten zwölf Monaten {turned:ist|sind} {turned} {turned:Mensch|Menschen} kriminell geworden und {found} {found:hat|haben} Arbeit gefunden.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:Stelle ist|Stellen sind} zurzeit frei, darunter {plain}, für die keine Schulbildung nötig ist.",
	["{n} {n:person is|people are} without work."] = "{n} {n:Mensch ist|Menschen sind} ohne Arbeit.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Daran hatte es ihnen in den zwölf Monaten davor gefehlt, im Vergleich zu allen anderen Erwachsenen:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "Bevor sie kriminell wurden, waren sie im Durchschnitt {months} {months:Monat|Monate} lang ohne Arbeit.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "Bevor sie kriminell wurden, waren sie im Durchschnitt {years} {years:Jahr|Jahre} lang ohne Arbeit.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "Bevor sie kriminell wurden, waren sie im Durchschnitt {years} {years:Jahr|Jahre} und {months} {months:Monat|Monate} lang ohne Arbeit.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Ohne Wohnung: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Ohne Arbeit: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Schlechte Nahrung: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Mangelnde Arztversorgung: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "Ohne Sicherheit: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Zwei oder mehr davon: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Keine Schulbildung: {n} von {all}{share}, bei anderen Erwachsenen {others} %.",
	["Fewer than {n} people are on record, which is too few to compare."] = "Erfasst sind weniger als {n} Menschen, und das sind zu wenige für einen Vergleich.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Wer jetzt in Haft ist, kam vor Beginn dieser Aufzeichnung dorthin, deshalb ist das Jahr davor nicht bekannt.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Daran hatte es den Menschen in Haft irgendwann in den zwölf Monaten gefehlt, bevor sie kriminell wurden oder, bei einer Verhaftung aus anderen Gründen, bevor sie in Haft kamen. Bei allen anderen Erwachsenen zählen die letzten zwölf Monate.",
	["This is on record for {n} of {all}."] = "Das ist für {n} von {all} erfasst.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Kriminell werden nur Menschen ohne Arbeit, deshalb ist der Wert bei \"Ohne Arbeit\" hier für alle hoch, die wegen eines Verbrechens verhaftet wurden.",
	["A difference does not prove a cause."] = "Ein Unterschied beweist noch keine Ursache.",
	["No one has been released since this record began."] = "Seit Beginn dieser Aufzeichnung wurde niemand entlassen.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "Von den Entlassenen {n:lebt|leben} zurzeit {n} auf der Insel.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{n} von {all}{share} {n:hat|haben} Arbeit oder {n:ist|sind} im Ruhestand.",
	["{n} of {all}{share} {n:has|have} a home."] = "{n} von {all}{share} {n:hat|haben} eine Wohnung.",
	["{n} of {all}{share} {n:has|have} both."] = "{n} von {all}{share} {n:hat|haben} beides.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "{n} {n:Mensch war|Menschen waren} schon mehr als einmal in Haft.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "In diesem Jahr wurde {n} {n:Menschen|Menschen} geholfen ({list}).",
	["No one is recorded {list}."] = "Es ist niemand erfasst, der {list} ist.",
	["without a home"] = "wohnungslos",
	["without work"] = "arbeitslos",
	["poorly fed"] = "schlecht ernährt",
	["without good health care"] = "ohne gute Gesundheitsversorgung",
	["unsafe"] = "ohne Sicherheit",
	["No one who was helped has returned to need this year."] = "Niemand, dem geholfen wurde, ist in diesem Jahr wieder in Not geraten.",
	["No one died or left the island while in need this year."] = "In diesem Jahr ist niemand in Not gestorben oder fortgezogen.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "Frei {n:ist|sind} {n} {n:Stelle|Stellen}, für die keine Schulbildung nötig ist.",
	["Nothing to report yet."] = "Noch gibt es nichts zu berichten.",
	["These numbers are up since last year: {list}."] = "Diese Zahlen sind seit dem letzten Jahr gestiegen: {list}.",
	["These numbers are down since last year: {list}."] = "Diese Zahlen sind seit dem letzten Jahr gesunken: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "{now} {now:Mensch ist|Menschen sind} in Not, im letzten Jahr waren es noch {last}.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "{now} {now:Mensch ist|Menschen sind} in Not, mehr als im letzten Jahr ({last}).",
	["without a home {now} (from {last})"] = "ohne Wohnung {now} (vorher {last})",
	["without work {now} (from {last})"] = "ohne Arbeit {now} (vorher {last})",
	["poorly fed {now} (from {last})"] = "schlecht ernährt {now} (vorher {last})",
	["without good health care {now} (from {last})"] = "ohne gute Gesundheitsversorgung {now} (vorher {last})",
	["unsafe {now} (from {last})"] = "ohne Sicherheit {now} (vorher {last})",
	["living in high-crime areas {now} (from {last})"] = "in Gegenden mit hoher Kriminalität {now} (vorher {last})",
	["living in polluted areas {now} (from {last})"] = "in verschmutzten Gegenden {now} (vorher {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Wohnen: {n} {n:Mensch ist|Menschen sind} ohne Wohnung, obwohl die Wohnungen noch Platz für {rooms} weitere {rooms:Familie|Familien} haben.",
	["Housing: {n} {n:person is|people are} without a home."] = "Wohnen: {n} {n:Mensch ist|Menschen sind} ohne Wohnung.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Arbeit: {n} {n:Mensch ist|Menschen sind} ohne Arbeit, während {jobs} {jobs:Stelle frei ist, die Schulbildung erfordert|Stellen frei sind, die alle Schulbildung erfordern}.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Arbeit: {n} {n:Mensch ist|Menschen sind} ohne Arbeit, während {jobs} {jobs:Stelle frei ist|Stellen frei sind}, für die keine Schulbildung nötig ist.",
	["Work: {n} {n:person is|people are} without work."] = "Arbeit: {n} {n:Mensch ist|Menschen sind} ohne Arbeit.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Gesundheit: {n} {n:Mensch ist|Menschen sind} ohne gute Gesundheitsversorgung{share}.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Nahrung: {n} {n:Mensch ist|Menschen sind} schlecht ernährt{share}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "Nahrungsmangel spielte bei {n} {n:Todesfall|Todesfällen} eine Rolle.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Sicherheit: {n} {n:Mensch ist|Menschen sind} ohne Sicherheit{share}.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Erneut in Not: {n} {n:Mensch, dem geholfen wurde, ist|Menschen, denen geholfen wurde, sind} in diesem Jahr wieder in Not geraten ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "In Not gestorben oder fortgezogen: {died} {died:Mensch ist|Menschen sind} in diesem Jahr gestorben.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "In Not gestorben oder fortgezogen: {left} {left:Mensch hat|Menschen haben} in diesem Jahr die Insel verlassen.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "In Not gestorben oder fortgezogen: {died} {died:Mensch ist|Menschen sind} in diesem Jahr gestorben und {left} {left:Mensch hat|Menschen haben} die Insel verlassen.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "Der Durchschnittslohn beträgt dort ${pay}, auf der ganzen Insel dagegen ${all}.",
	["Longest wait on record: {list}."] = "Längste erfasste Wartezeit: {list}.",
	["Longest waits on record: {list}."] = "Längste erfasste Wartezeiten: {list}.",
	["without a home for {months} {months:month|months}"] = "ohne Wohnung seit {months} {months:Monat|Monaten}",
	["without a home for {years} {years:year|years}"] = "ohne Wohnung seit {years} {years:Jahr|Jahren}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "ohne Wohnung seit {years} {years:Jahr|Jahren} und {months} {months:Monat|Monaten}",
	["without work for {months} {months:month|months}"] = "ohne Arbeit seit {months} {months:Monat|Monaten}",
	["without work for {years} {years:year|years}"] = "ohne Arbeit seit {years} {years:Jahr|Jahren}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "ohne Arbeit seit {years} {years:Jahr|Jahren} und {months} {months:Monat|Monaten}",
	["poorly fed for {months} {months:month|months}"] = "schlecht ernährt seit {months} {months:Monat|Monaten}",
	["poorly fed for {years} {years:year|years}"] = "schlecht ernährt seit {years} {years:Jahr|Jahren}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "schlecht ernährt seit {years} {years:Jahr|Jahren} und {months} {months:Monat|Monaten}",
	["without good health care for {months} {months:month|months}"] = "ohne gute Gesundheitsversorgung seit {months} {months:Monat|Monaten}",
	["without good health care for {years} {years:year|years}"] = "ohne gute Gesundheitsversorgung seit {years} {years:Jahr|Jahren}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "ohne gute Gesundheitsversorgung seit {years} {years:Jahr|Jahren} und {months} {months:Monat|Monaten}",
	["unsafe for {months} {months:month|months}"] = "ohne Sicherheit seit {months} {months:Monat|Monaten}",
	["unsafe for {years} {years:year|years}"] = "ohne Sicherheit seit {years} {years:Jahr|Jahren}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "ohne Sicherheit seit {years} {years:Jahr|Jahren} und {months} {months:Monat|Monaten}",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Freiheit: {n} {n:Mensch ist|Menschen sind} mit der eigenen Freiheit zufrieden{share}.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Freiheit: {n} {n:Mensch ist|Menschen sind} mit der eigenen Freiheit unzufrieden{share}.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Unterhaltung: {n} {n:Mensch ist|Menschen sind} mit der Unterhaltung zufrieden{share}.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Unterhaltung: {n} {n:Mensch ist|Menschen sind} mit der Unterhaltung unzufrieden{share}.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Religion: {n} {n:Mensch ist|Menschen sind} in Sachen Religion zufrieden{share}.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Religion: {n} {n:Mensch ist|Menschen sind} in Sachen Religion unzufrieden{share}.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Arbeitsplatz: {n} {n:Mensch ist|Menschen sind} mit der eigenen Arbeit zufrieden{share}.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Arbeitsplatz: {n} {n:Mensch ist|Menschen sind} mit der eigenen Arbeit unzufrieden{share}.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Umwelt: {n} {n:Mensch ist|Menschen sind} mit der Umgebung zufrieden{share}.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Umwelt: {n} {n:Mensch ist|Menschen sind} mit der Umgebung unzufrieden{share}.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Respekt: {n} {n:Mensch ist|Menschen sind} mit El Presidente zufrieden{share}.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Respekt: {n} {n:Mensch ist|Menschen sind} mit El Presidente unzufrieden{share}.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Luxus: {n} {n:Mensch ist|Menschen sind} mit den Luxusgütern zufrieden{share}.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Luxus: {n} {n:Mensch ist|Menschen sind} mit den Luxusgütern unzufrieden{share}.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "{n} {n:Mensch wurde|Menschen wurden} in den letzten zwölf Monaten eliminiert.",
	["No working building offers any."] = "Kein Betrieb, der zurzeit arbeitet, bietet Unterhaltung an.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} von ihnen {n:verdient|verdienen} weniger, als der günstigste Eintritt kostet: ${price}.",
	["No working church is open."] = "Keine Kirche ist in Betrieb.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Wohnqualität: {n} {n:Mensch mit Wohnung ist|Menschen mit Wohnung sind} damit unzufrieden{share}.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "In den letzten zwölf Monaten gab es {n} {n:Protest|Proteste}.",
	["No unmet need is on record."] = "Es ist kein ungedeckter Bedarf erfasst.",
	["People"] = "Die Menschen",
	["A few people"] = "Ein paar Menschen",
	["Some people"] = "Einige Menschen",
	["Many people"] = "Viele Menschen",
	["Most people"] = "Die meisten Menschen",
	["Nearly all people"] = "Fast alle Menschen",
	["All people"] = "Alle Menschen",
	["{who} are afraid of the police."] = "{who} haben Angst vor der Polizei.",
	["{who} are afraid of the government."] = "{who} haben Angst vor der Regierung.",
	["{who} are afraid to speak freely."] = "{who} trauen sich nicht, offen zu reden.",
	["{who} are protesting for their liberty."] = "{who} protestieren für ihre Freiheit.",
	["{who} are protesting in the streets."] = "{who} protestieren auf der Straße.",
	["{who} do not feel free."] = "{who} fühlen sich nicht frei.",
	["{who} feel they have too little liberty."] = "{who} finden, dass sie zu wenig Freiheit haben.",
	["{who} are afraid to speak their minds."] = "{who} haben Angst, ihre Meinung zu sagen.",
	["{who} watch what they say."] = "{who} passen auf, was sie sagen.",
	["{who} are starving."] = "{who} leiden schweren Hunger.",
	["{who} are dying of hunger."] = "{who} sterben vor Hunger.",
	["{who} work and still go hungry."] = "{who} arbeiten und hungern trotzdem.",
	["{who} have work and not enough food."] = "{who} haben Arbeit, aber nicht genug zu essen.",
	["{who} are not getting enough food."] = "{who} bekommen nicht genug zu essen.",
	["{who} are poorly fed."] = "{who} sind schlecht ernährt.",
	["{who} are going hungry."] = "{who} hungern.",
	["{who} are being left hungry."] = "{who} müssen Hunger leiden.",
	["{who} cannot afford fun."] = "{who} können sich kein Vergnügen leisten.",
	["{who} cannot afford a night out."] = "{who} können es sich nicht leisten, abends auszugehen.",
	["{who} earn too little to get in anywhere fun."] = "{who} verdienen zu wenig, um irgendwo Spaß zu haben.",
	["{who} have nowhere to go for fun."] = "{who} wissen nicht, wo sie sich vergnügen sollen.",
	["{who} have nothing to do after work."] = "{who} haben nach der Arbeit nichts zu tun.",
	["{who} are unhappy with the entertainment."] = "{who} sind mit der Unterhaltung unzufrieden.",
	["{who} are not having much fun."] = "{who} haben wenig Spaß.",
	["{who} are bored."] = "{who} langweilen sich.",
	["{who} are not having any fun."] = "{who} haben gar keinen Spaß.",
	["{who} have neither work nor a home."] = "{who} haben weder Arbeit noch Wohnung.",
	["{who} are out of work and out of doors."] = "{who} sind ohne Arbeit und ohne Dach über dem Kopf.",
	["{who} work and still have no home."] = "{who} arbeiten und haben trotzdem keine Wohnung.",
	["{who} have a job and no home."] = "{who} haben eine Stelle, aber keine Wohnung.",
	["{who} cannot afford the rent."] = "{who} können die Miete nicht bezahlen.",
	["{who} earn too little for the homes that stand empty."] = "{who} verdienen zu wenig für die leer stehenden Wohnungen.",
	["{who} are kept out of empty homes by the rent."] = "{who} kommen wegen der Miete nicht in die leeren Wohnungen.",
	["{who} have nowhere to live."] = "{who} wissen nicht, wo sie wohnen sollen.",
	["{who} have no home to go to."] = "{who} haben kein Zuhause.",
	["{who} are being left without a roof."] = "{who} bleiben ohne Dach über dem Kopf.",
	["{who} are without a home."] = "{who} sind ohne Wohnung.",
	["{who} are living in shacks or in the open."] = "{who} leben in Hütten oder im Freien.",
	["{who} are unhappy with their homes."] = "{who} sind mit ihrer Wohnung unzufrieden.",
	["{who} live in poor housing."] = "{who} wohnen schlecht.",
	["{who} cannot find work."] = "{who} finden keine Arbeit.",
	["{who} have no work to go to."] = "{who} haben keinen Arbeitsplatz.",
	["{who} lack the schooling for the open jobs."] = "{who:Den Menschen|Ein paar Menschen|Einigen Menschen|Vielen Menschen|Den meisten Menschen|Fast allen Menschen|Allen Menschen} fehlt die Schulbildung für die freien Stellen.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} sind arbeitslos, während Stellen auf Leute mit Schulbildung warten.",
	["{who} are out of work."] = "{who} sind arbeitslos.",
	["{who} are without work."] = "{who} sind ohne Arbeit.",
	["{who} have been left without work."] = "{who} stehen ohne Arbeit da.",
	["{who} are unhappy at work."] = "{who} sind bei der Arbeit unzufrieden.",
	["{who} dislike their jobs."] = "{who} mögen ihre Arbeit nicht.",
	["{who} are dying for want of a doctor."] = "{who} sterben, weil ein Arzt fehlt.",
	["{who} are dying of what a doctor could treat."] = "{who} sterben an Leiden, die ein Arzt behandeln könnte.",
	["{who} have no doctor to go to."] = "{who} haben keinen Arzt, zu dem sie gehen können.",
	["{who} have no clinic to go to."] = "{who} haben keine Klinik, zu der sie gehen können.",
	["{who} are without good health care."] = "{who} sind ohne gute Gesundheitsversorgung.",
	["{who} cannot get good health care."] = "{who} bekommen keine gute Gesundheitsversorgung.",
	["{who} are waiting for a doctor."] = "{who} warten auf einen Arzt.",
	["{who} are left to get well on their own."] = "{who} müssen ohne Hilfe wieder gesund werden.",
	["{who} are being shot dead by criminals."] = "{who} werden von Verbrechern erschossen.",
	["{who} are dying in robberies."] = "{who} sterben bei Raubüberfällen.",
	["{who} do not feel safe from crime."] = "{who} fühlen sich vor Verbrechen nicht sicher.",
	["{who} worry about crime."] = "{who} sorgen sich wegen der Kriminalität.",
	["{who} are afraid of crime."] = "{who} haben Angst vor Verbrechen.",
	["{who} live in fear of crime."] = "{who} leben in Angst vor Verbrechen.",
	["{who} live where crime is high."] = "{who} leben dort, wo die Kriminalität hoch ist.",
	["{who} have their homes in high-crime areas."] = "{who} wohnen in Gegenden mit hoher Kriminalität.",
	["{who} have no church to go to."] = "{who} haben keine Kirche, in die sie gehen können.",
	["{who} have nowhere to pray."] = "{who} haben keinen Ort zum Beten.",
	["{who} are unhappy with the churches."] = "{who} sind mit den Kirchen unzufrieden.",
	["{who} want more from their churches."] = "{who} erwarten mehr von ihren Kirchen.",
	["{who} are unhappy with their surroundings."] = "{who} sind mit ihrer Umgebung unzufrieden.",
	["{who} are unhappy with the state of the island."] = "{who} sind mit dem Zustand der Insel unzufrieden.",
	["{who} live in dirty surroundings."] = "{who} leben in einer schmutzigen Umgebung.",
	["{who} live in polluted areas."] = "{who} leben in verschmutzten Gegenden.",
	["{who} have pollution at the door."] = "{who} haben die Verschmutzung vor der Haustür.",
	["{who} breathe bad air at home."] = "{who} atmen zu Hause schlechte Luft.",
	["{who} have little respect for El Presidente."] = "{who} haben wenig Respekt vor El Presidente.",
	["{who} do not trust El Presidente."] = "{who} trauen El Presidente nicht.",
	["{who} go without small luxuries."] = "{who} müssen auf kleinen Luxus verzichten.",
	["{who} cannot buy anything nice."] = "{who} können sich nichts Schönes kaufen.",
	["{who} are dying while they wait."] = "{who} sterben, während sie auf Hilfe warten.",
	["{who} are dying still in need."] = "{who} sterben in Not.",
	["{who} are leaving the island still in need."] = "{who} verlassen in Not die Insel.",
	["{who} are giving up and leaving."] = "{who} geben auf und gehen fort.",
	["{who} are back in need after being helped."] = "{who} sind nach erhaltener Hilfe wieder in Not.",
	["{who} are slipping back into need."] = "{who} rutschen wieder in die Not ab.",
	["People have fewer jobs to choose from."] = "Die Menschen haben weniger Stellen zur Auswahl.",
	["People are seeing jobs disappear."] = "Die Menschen erleben, wie Stellen verschwinden.",
	["{who} were helped and are back in need within the year."] = "{who} haben Hilfe bekommen und sind vor Ablauf eines Jahres wieder in Not.",
	["{who} did not stay helped for a year."] = "{who:Den Menschen|Ein paar Menschen|Einigen Menschen|Vielen Menschen|Den meisten Menschen|Fast allen Menschen|Allen Menschen} hat die Hilfe kein Jahr lang gereicht.",
	["People have been waiting for years."] = "Die Menschen warten seit Jahren.",
	["People have waited years for help."] = "Die Menschen warten seit Jahren auf Hilfe.",
	["People have been waiting for more than a year."] = "Die Menschen warten seit mehr als einem Jahr.",
	["People have waited more than a year for help."] = "Die Menschen warten seit mehr als einem Jahr auf Hilfe.",
	["People are in need in greater numbers than last year."] = "Mehr Menschen als im letzten Jahr sind in Not.",
	["People are worse off than last year."] = "Den Menschen geht es schlechter als im letzten Jahr.",
	["People are falling into need fast."] = "Immer mehr Menschen geraten rasch in Not.",
	["People are all out of need."] = "Alle Menschen sind aus der Not heraus.",
	["People have what they need, every one of them."] = "Alle Menschen haben, was sie brauchen.",
	["{who} are moving into homes."] = "{who} ziehen in Wohnungen ein.",
	["{who} are finding homes."] = "{who} finden eine Wohnung.",
	["{who} are finding work."] = "{who} finden Arbeit.",
	["{who} are getting jobs."] = "{who} bekommen eine Stelle.",
	["{who} are eating better."] = "{who} essen besser.",
	["{who} are getting enough food again."] = "{who} bekommen wieder genug zu essen.",
	["{who} are getting health care."] = "{who} werden ärztlich versorgt.",
	["{who} are getting to a doctor."] = "{who} kommen zu einem Arzt.",
	["{who} are safer from crime."] = "{who} sind vor Verbrechen sicherer.",
	["{who} feel safer."] = "{who} fühlen sich sicherer.",
	["{who} were helped a year ago and are still out of need."] = "{who} haben vor einem Jahr Hilfe bekommen und sind noch immer nicht wieder in Not.",
	["{who} have been out of need for a whole year."] = "{who} sind seit einem ganzen Jahr nicht mehr in Not.",
	["{who} have more jobs to choose from."] = "{who} haben mehr Stellen zur Auswahl.",
	["{who} are seeing new jobs open."] = "{who} erleben, wie neue Stellen entstehen.",
	["{who} live where crime is low."] = "{who} leben dort, wo die Kriminalität niedrig ist.",
	["{who} have their homes in safer areas."] = "{who} wohnen in sichereren Gegenden.",
	["People are staying out of need."] = "Die Menschen geraten nicht erneut in Not.",
	["People are not slipping back."] = "Die Menschen rutschen nicht wieder ab.",
	["People are in need in smaller numbers than last year."] = "Weniger Menschen als im letzten Jahr sind in Not.",
	["People are better off than last year."] = "Den Menschen geht es besser als im letzten Jahr.",
	["People all have a home."] = "Alle Menschen haben eine Wohnung.",
	["People all have work."] = "Alle Menschen haben Arbeit.",
	["People all have enough to eat."] = "Alle Menschen haben genug zu essen.",
	["People all have good health care."] = "Alle Menschen haben eine gute Gesundheitsversorgung.",
	["People all feel safe enough."] = "Alle Menschen fühlen sich sicher genug.",
	["{who} are happy with the entertainment."] = "{who} sind mit der Unterhaltung zufrieden.",
	["{who} are having fun."] = "{who} haben Spaß.",
	["{who} are enjoying themselves."] = "{who} amüsieren sich.",
	["{who} are happy with their liberty."] = "{who} sind mit ihrer Freiheit zufrieden.",
	["{who} feel free."] = "{who} fühlen sich frei.",
	["{who} speak their minds."] = "{who} sagen offen ihre Meinung.",
	["{who} are happy at work."] = "{who} sind bei der Arbeit zufrieden.",
	["{who} like their jobs."] = "{who} mögen ihre Arbeit.",
	["{who} are happy with their homes."] = "{who} sind mit ihrer Wohnung zufrieden.",
	["{who} like their homes."] = "{who} mögen ihr Zuhause.",
	["{who} are happy with their churches."] = "{who} sind mit ihren Kirchen zufrieden.",
	["{who} are happy with their surroundings."] = "{who} sind mit ihrer Umgebung zufrieden.",
	["{who} live on a clean island."] = "{who} leben auf einer sauberen Insel.",
	["{who} respect El Presidente."] = "{who} respektieren El Presidente.",
	["{who} trust El Presidente."] = "{who} vertrauen El Presidente.",
}
WORDS["italian"] = {
	["People in Need"] = "Persone in difficoltà",
	["Without a Home"] = "Senza casa",
	["Without Work"] = "Senza lavoro",
	["Poor Food"] = "Alimentazione scarsa",
	["Poor Health Care"] = "Cure insufficienti",
	["Unsafe"] = "Poca sicurezza",
	["People Helped (12 Months)"] = "Persone aiutate (12 mesi)",
	["Back in Need (12 Months)"] = "Ricadute (12 mesi)",
	["Left or Died in Need (12 Months)"] = "Partiti o morti (12 mesi)",
	["Report on Needs Met"] = "Rapporto: bisogni coperti",
	["Report on Needs Unmet"] = "Rapporto: bisogni scoperti",
	["Where People Live"] = "Dove abita la gente",
	["Help That Lasted a Year"] = "Aiuto durato un anno",
	["Incarceration"] = "Detenzione",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "Zone ad alta criminalità",
	["In Areas Between"] = "Zone intermedie",
	["In Safer Areas"] = "Zone più sicure",
	["No Home at All"] = "Senza alcun alloggio",
	["In Polluted Areas"] = "Zone inquinate",
	["Who Lives Where"] = "Chi vive dove",
	["People in Prison"] = "In prigione",
	["Turned to Crime (12 Months)"] = "Passati al crimine (12 mesi)",
	["Sent to Prison (12 Months)"] = "Mandati in prigione (12 mesi)",
	["Had Been There Before (12 Months)"] = "Già detenuti prima (12 mesi)",
	["Released (12 Months)"] = "Rilasciati (12 mesi)",
	["The Year Before Prison"] = "L'anno prima della prigione",
	["After Prison"] = "Dopo la prigione",
	["Jobs Created (12 Months)"] = "Posti creati (12 mesi)",
	["Jobs Lost (12 Months)"] = "Posti persi (12 mesi)",
	["Found Work (12 Months)"] = "Trovato lavoro (12 mesi)",
	["People Helped"] = "Persone aiutate",
	["Back in Need"] = "Ricadute",
	["Left or Died in Need"] = "Partiti o morti in difficoltà",
	["Jobs Created and Lost"] = "Posti creati e persi",
	["Turned to Crime"] = "Passati al crimine",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} o {b}",
	["{a}, and others"] = "{a} e altri",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "casa {n}",
	["work {n}"] = "lavoro {n}",
	["food {n}"] = "cibo {n}",
	["health care {n}"] = "cure {n}",
	["safety {n}"] = "sicurezza {n}",
	["This year's first count is made at the end of the month."] = "Il primo conteggio di quest'anno si fa a fine mese.",
	["The count begins next month."] = "Il conteggio comincia il mese prossimo.",
	["No record at present."] = "Al momento non risulta nulla.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "Su {all} {all:persona|persone}, {n} {n:risulta|risultano} in difficoltà, perché {n:non ha|non hanno} casa o lavoro, oppure per cibo, cure o sicurezza insufficienti.",
	["No one on the island is recorded in need."] = "Sull'isola nessuno risulta in difficoltà.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "Ogni persona viene controllata una volta al mese, e cibo, cure e sicurezza risultano insufficienti quando la sua soddisfazione è sotto {line}, il punto in cui i numeri del gioco diventano rossi.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Clicca su una riga per vedere i dati che stanno dietro il numero, e spunta una casella per mostrarla nel grafico.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "{n} {n:persona risulta|persone risultano} senza casa, cioè senza alcun alloggio o in una baracca.",
	["{n} {n:person is|people are} recorded without work."] = "{n} {n:persona risulta|persone risultano} senza lavoro.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n} {n:persona risulta|persone risultano} con un'alimentazione scarsa, perché {n:la sua|la loro} soddisfazione per il cibo è sotto {line}.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n} {n:persona risulta|persone risultano} senza buone cure, perché {n:la sua|la loro} soddisfazione per le cure è sotto {line}.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n} {n:persona risulta|persone risultano} poco al sicuro, perché {n:la sua|la loro} soddisfazione per la sicurezza dalla criminalità è sotto {line}.",
	["No one is recorded without a home."] = "Nessuno risulta senza casa.",
	["No one is recorded without work."] = "Nessuno risulta senza lavoro.",
	["No one is recorded poorly fed."] = "Nessuno risulta con un'alimentazione scarsa.",
	["No one is recorded without good health care."] = "Nessuno risulta senza buone cure.",
	["No one is recorded unsafe."] = "Nessuno risulta poco al sicuro.",
	["The longest wait on record is {months} {months:month|months}."] = "L'attesa più lunga registrata è di {months} {months:mese|mesi}.",
	["The longest wait on record is {years} {years:year|years}."] = "L'attesa più lunga registrata è di {years} {years:anno|anni}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "L'attesa più lunga registrata è di {years} {years:anno|anni} e {months} {months:mese|mesi}.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "Quest'anno {helped} {helped:persona ha|persone hanno} ricevuto aiuto, {new} {new:è entrata|sono entrate} in difficoltà e {back} {back:vi è tornata dopo essere stata aiutata|vi sono tornate dopo essere state aiutate}.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:persona non cerca più, perché va a scuola, è in pensione o aspetta un bambino|persone non cercano più, perché vanno a scuola, sono in pensione o aspettano un bambino}.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:persona è passata|persone sono passate} al crimine.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "{died} {died:persona è morta|persone sono morte} e {left} {left:ha|hanno} lasciato l'isola prima che arrivasse l'aiuto.",
	["The homes on the island have room for {n} more {n:family|families}."] = "Nelle case dell'isola c'è posto per {n} {n:altra famiglia|altre famiglie}.",
	["No home on the island has room for another family."] = "Nessuna casa dell'isola ha posto per un'altra famiglia.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Ogni adulto senza casa guadagna abbastanza per essere ammesso in almeno un alloggio libero.",
	["The one adult without a home earns too little to be admitted to any open home."] = "L'unico adulto senza casa guadagna troppo poco per essere ammesso in un alloggio libero.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Nessuno dei {adults} adulti senza casa guadagna abbastanza per essere ammesso in un alloggio libero.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "Dei {adults} adulti senza casa, {n} {n:guadagna troppo poco per essere ammesso|guadagnano troppo poco per essere ammessi} in un alloggio libero.",
	["This is because a household's pay must be three times the rent."] = "Il motivo è che la paga di una famiglia deve essere tre volte l'affitto.",
	["People moved into these homes this year: {list}."] = "Persone andate ad abitare in queste case quest'anno: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:persona è nata sull'isola o vi è arrivata|persone sono nate sull'isola o vi sono arrivate} quest'anno.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "Il dato «Senzatetto» dell'almanacco è ora {n}, perché conta una sola persona per famiglia, mentre questa riga conta tutti.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:posto di lavoro è libero|posti di lavoro sono liberi}, tra cui {plain} che non {plain:richiede|richiedono} istruzione.",
	["No job on the island is open."] = "Sull'isola non c'è nessun posto di lavoro libero.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "Quest'anno {made} {made:posto di lavoro è stato creato|posti di lavoro sono stati creati} e {lost} {lost:è andato perso|sono andati persi}.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:persona vive di crimine e non è contata|persone vivono di crimine e non sono contate} tra i senza lavoro.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "Negli ultimi dodici mesi {n:è stato saltato|sono stati saltati} {n} {n:pasto|pasti}.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "Nello stesso periodo la mancanza di cibo ha contribuito a {n} {n:decesso|decessi}.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "Negli ultimi dodici mesi le cure insufficienti hanno contribuito a {n} {n:decesso|decessi}.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n} {n:persona ha|persone hanno} una casa dove la sicurezza è sotto {line}.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "Negli ultimi dodici mesi i criminali hanno ucciso a colpi d'arma da fuoco {n} {n:persona|persone}.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "«Persone aiutate» registra chi il mese scorso era in difficoltà e questo mese non lo è più.",
	["Back in Need records each person who was helped and is in the same need again."] = "«Ricadute» registra chi è stato aiutato e si trova di nuovo nello stesso bisogno.",
	["In the last twelve months it was {n} {n:person|people}."] = "Negli ultimi dodici mesi {n:si è contata|si sono contate} {n} {n:persona|persone}.",
	["This year it is {n} {n:person|people} so far."] = "Quest'anno finora {n:si conta|si contano} {n} {n:persona|persone}.",
	["By need: {list}."] = "Per tipo di bisogno: {list}.",
	["Last year it was {n} {n:person|people}."] = "L'anno scorso {n:si è contata|si sono contate} {n} {n:persona|persone}.",
	["People stay on record after they are helped."] = "Dopo l'aiuto le persone restano registrate.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "Chi viene aiutato resta sotto controllo per dodici mesi, e l'aiuto si considera duraturo se in questo periodo lo stesso bisogno non ritorna.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Nel conteggio di quest'anno l'aiuto è durato un anno intero per {n} su {all} {all:persona|persone}{share}.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "L'aiuto è durato un anno intero per {n} su {all} {all:persona|persone}{share}.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "Quest'anno i dodici mesi non sono ancora trascorsi per nessuno, e nessuno è ricaduto prima della scadenza.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:persona è ricaduta|persone sono ricadute} nel bisogno prima della scadenza, in media dopo {months} {months:mese|mesi}.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Nel conteggio dell'anno scorso l'aiuto è durato un anno intero per {n} su {all} {all:persona|persone}{share}.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "«Partiti o morti in difficoltà» registra chi è morto, o ha lasciato l'isola, mentre era ancora in difficoltà.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "Negli ultimi dodici mesi {died} {died:persona è morta|persone sono morte} e {left} {left:ha|hanno} lasciato l'isola.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "Quest'anno {died} {died:persona è morta|persone sono morte} e {left} {left:ha|hanno} lasciato l'isola.",
	["Those who died were in need of: {list}."] = "A chi è morto mancava: {list}.",
	["Those who left were in need of: {list}."] = "A chi è partito mancava: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "L'anno scorso {died} {died:persona è morta|persone sono morte} e {left} {left:ha|hanno} lasciato l'isola.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Un posto risulta creato quando un luogo di lavoro apre o fa spazio ad altri lavoratori, e perso quando chiude o riduce i posti. I luoghi di lavoro si controllano una volta al mese.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "Negli ultimi dodici mesi {made} {made:posto è stato creato|posti sono stati creati} e {lost} {lost:perso|persi}, mentre {found} {found:persona ha|persone hanno} trovato lavoro e {crime} {crime:è passata|sono passate} al crimine.",
	["Jobs were created at: {list}."] = "Posti creati presso: {list}.",
	["Jobs were lost at: {list}."] = "Posti persi presso: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "L'anno scorso {made} {made:posto è stato creato|posti sono stati creati} e {lost} {lost:è andato perso|sono andati persi}.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "Quest'anno {found} {found:persona ha|persone hanno} trovato lavoro e {crime} {crime:è passata|sono passate} al crimine, mentre al momento {n} {n:è|sono} senza lavoro.",
	["People are counted by the ground their home stands on."] = "Le persone sono contate in base al terreno su cui sorge la loro casa.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Zone ad alta criminalità: {n} {n:persona|persone}{share} {n:ha|hanno} casa lì.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Zone intermedie: {n} {n:persona|persone}{share} {n:ha|hanno} casa lì.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Zone più sicure: {n} {n:persona|persone}{share} {n:ha|hanno} casa lì.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Zone inquinate: {n} {n:persona|persone}{share} {n:ha|hanno} casa lì.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "Si tratta di {children} {children:bambino|bambini}, {adults} {adults:adulto|adulti} e {retired} {retired:pensionato|pensionati}.",
	["The average pay is ${pay}."] = "La paga media è di {pay} $.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "Nel terzo dei lavoratori pagati meno, la quota di chi vive in zone ad alta criminalità è {low_crime}% e in zone più sicure {low_safe}%, mentre nel terzo pagato meglio è {top_crime}% e {top_safe}%.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n} {n:persona|persone}{share} {n:ha|hanno} una casa dove il valore di sicurezza del gioco è sotto {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n} {n:persona|persone}{share} {n:ha|hanno} una casa dove il valore di sicurezza del gioco è compreso tra {line} e {top}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n} {n:persona|persone}{share} {n:ha|hanno} una casa dove il valore di sicurezza del gioco è {line} o più.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n} {n:persona|persone}{share} {n:ha|hanno} una casa dove il valore di inquinamento del gioco è {line} o più.",
	["No one has a home where the game's number for safety is under {line}."] = "Nessuno ha una casa dove il valore di sicurezza del gioco è sotto {line}.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Nessuno ha una casa dove il valore di sicurezza del gioco è compreso tra {line} e {top}.",
	["No one has a home where the game's number for safety is {line} or more."] = "Nessuno ha una casa dove il valore di sicurezza del gioco è {line} o più.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Nessuno ha una casa dove il valore di inquinamento del gioco è {line} o più.",
	["On the whole island it is ${pay}."] = "In tutta l'isola è di {pay} $.",
	["People by kind of home: {list}."] = "Persone per tipo di casa: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "Nel terzo dei lavoratori pagati meno, la quota di chi vive qui è {low}%, mentre nel terzo pagato meglio è {top}%.",
	["In an average month last year it was {n} {n:person|people}."] = "L'anno scorso, in un mese medio, {n:si contava|si contavano} {n} {n:persona|persone}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "«Detenzione» registra chi si trova in prigione, nelle segrete e nei campi di lavoro, e non conta né come bisogno né come aiuto.",
	["No one is in prison at present."] = "Al momento nessuno è in prigione.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "{n} su {all} {all:persona|persone}{share} {n:si trova|si trovano} ora in prigione, {crime} per reati e {other} per altri motivi.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n} {n:persona arrestata è|persone arrestate sono} ancora in viaggio verso la prigione.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "Negli ultimi dodici mesi {n} {n:persona è stata mandata|persone sono state mandate} in prigione e {released} {released:è stata rilasciata|sono state rilasciate}. Tra le persone entrate, {again} {again:c'era già stata|c'erano già state}.",
	["{n} {n:child has|children have} a parent in prison."] = "{n} {n:bambino ha|bambini hanno} un genitore in prigione.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "{n:C'è|Ci sono} {n} {n:posto|posti} con una guardia in servizio, e {taken} {taken:è occupato|sono occupati}.",
	["The term for a person sent there today is: {list}."] = "La durata della pena per chi entra oggi è: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "Quest'anno {n} {n:persona è morta|persone sono morte} in prigione.",
	["{name} {years} {years:year|years}"] = "{name} {years} {years:anno|anni}",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}) {years} {years:anno|anni}",
	["{name} for life"] = "{name} a vita",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "Il crimine è registrato come un mestiere, perché è ciò di cui si vive quando il lavoro non è arrivato. È tenuto separato dai posti di lavoro e non conta come aiuto.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "{n} {n:persona vive|persone vivono} ora di crimine. Negli ultimi dodici mesi {turned} {turned:persona è passata|persone sono passate} al crimine e {found} {found:ha|hanno} trovato un lavoro.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "{n} {n:posto di lavoro è|posti di lavoro sono} al momento {n:libero|liberi}, tra cui {plain} che non {plain:richiede|richiedono} istruzione.",
	["{n} {n:person is|people are} without work."] = "{n} {n:persona è|persone sono} senza lavoro.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Ecco che cosa era mancato a queste persone nei dodici mesi precedenti, a confronto con tutti gli altri adulti:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "Prima di passare al crimine erano rimaste senza lavoro in media per {months} {months:mese|mesi}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "Prima di passare al crimine erano rimaste senza lavoro in media per {years} {years:anno|anni}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "Prima di passare al crimine erano rimaste senza lavoro in media per {years} {years:anno|anni} e {months} {months:mese|mesi}.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Senza casa: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Senza lavoro: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Alimentazione scarsa: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Cure insufficienti: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "Poca sicurezza: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Due o più di questi bisogni: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Senza istruzione: {n} su {all}{share}; tra gli altri adulti {others}%.",
	["Fewer than {n} people are on record, which is too few to compare."] = "Risultano meno di {n} persone, troppo poche per fare un confronto.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Chi è in prigione adesso vi è entrato prima che cominciasse la registrazione, perciò l'anno precedente non si conosce.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Ecco che cosa era mancato a chi è in prigione, in un momento qualsiasi dei dodici mesi prima di passare al crimine, oppure prima di entrare se è stato arrestato per altri motivi. Per tutti gli altri adulti si contano gli ultimi dodici mesi.",
	["This is on record for {n} of {all}."] = "Il dato è noto per {n} su {all}.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Passa al crimine solo chi non ha un lavoro, perciò qui il dato «Senza lavoro» è alto per chiunque sia stato arrestato per reati.",
	["A difference does not prove a cause."] = "Una differenza non dimostra una causa.",
	["No one has been released since this record began."] = "Da quando è cominciata la registrazione nessuno è stato rilasciato.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "Tra le persone rilasciate, {n} {n:vive|vivono} ora sull'isola.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{n} su {all}{share} {n:ha un lavoro o è in pensione|hanno un lavoro o sono in pensione}.",
	["{n} of {all}{share} {n:has|have} a home."] = "{n} su {all}{share} {n:ha|hanno} una casa.",
	["{n} of {all}{share} {n:has|have} both."] = "{n} su {all}{share} {n:ha|hanno} entrambe le cose.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "{n} {n:persona è stata mandata|persone sono state mandate} in prigione più di una volta.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "Quest'anno {n} {n:persona ha|persone hanno} ricevuto aiuto ({list}).",
	["No one is recorded {list}."] = "Nessuno risulta {list}.",
	["without a home"] = "senza casa",
	["without work"] = "senza lavoro",
	["poorly fed"] = "con un'alimentazione scarsa",
	["without good health care"] = "senza buone cure",
	["unsafe"] = "poco al sicuro",
	["No one who was helped has returned to need this year."] = "Quest'anno nessuna delle persone aiutate è tornata in difficoltà.",
	["No one died or left the island while in need this year."] = "Quest'anno nessuno è morto o ha lasciato l'isola mentre era in difficoltà.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "{n:È libero|Sono liberi} {n} {n:posto di lavoro che non richiede|posti di lavoro che non richiedono} istruzione.",
	["Nothing to report yet."] = "Ancora nulla da segnalare.",
	["These numbers are up since last year: {list}."] = "Rispetto all'anno scorso sono in aumento: {list}.",
	["These numbers are down since last year: {list}."] = "Rispetto all'anno scorso sono in calo: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "{now} {now:persona è|persone sono} in difficoltà, in calo rispetto all'anno scorso, quando {last:era|erano} {last}.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "{now} {now:persona è|persone sono} in difficoltà, in aumento rispetto all'anno scorso, quando {last:era|erano} {last}.",
	["without a home {now} (from {last})"] = "senza casa {now} ({last:era|erano} {last})",
	["without work {now} (from {last})"] = "senza lavoro {now} ({last:era|erano} {last})",
	["poorly fed {now} (from {last})"] = "con un'alimentazione scarsa {now} ({last:era|erano} {last})",
	["without good health care {now} (from {last})"] = "senza buone cure {now} ({last:era|erano} {last})",
	["unsafe {now} (from {last})"] = "poco al sicuro {now} ({last:era|erano} {last})",
	["living in high-crime areas {now} (from {last})"] = "in zone ad alta criminalità {now} ({last:era|erano} {last})",
	["living in polluted areas {now} (from {last})"] = "in zone inquinate {now} ({last:era|erano} {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Alloggi: {n} {n:persona è|persone sono} senza casa, mentre nelle case c'è posto per {rooms} {rooms:altra famiglia|altre famiglie}.",
	["Housing: {n} {n:person is|people are} without a home."] = "Alloggi: {n} {n:persona è|persone sono} senza casa.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Lavoro: {n} {n:persona è|persone sono} senza lavoro, mentre {jobs} {jobs:posto è libero e richiede|posti sono liberi e richiedono tutti} istruzione.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Lavoro: {n} {n:persona è|persone sono} senza lavoro, mentre {jobs} {jobs:posto che non richiede istruzione è libero|posti che non richiedono istruzione sono liberi}.",
	["Work: {n} {n:person is|people are} without work."] = "Lavoro: {n} {n:persona è|persone sono} senza lavoro.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Cure: {n} {n:persona è|persone sono} senza buone cure{share}.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Cibo: {n} {n:persona ha|persone hanno} un'alimentazione scarsa{share}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "La mancanza di cibo ha contribuito a {n} {n:decesso|decessi}.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Sicurezza: {n} {n:persona è|persone sono} poco al sicuro{share}.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Ricadute: quest'anno {n} {n:persona aiutata è tornata|persone aiutate sono tornate} in difficoltà ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "Partiti o morti in difficoltà: quest'anno {died} {died:persona è morta|persone sono morte}.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "Partiti o morti in difficoltà: quest'anno {left} {left:persona ha|persone hanno} lasciato l'isola.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "Partiti o morti in difficoltà: quest'anno {died} {died:persona è morta|persone sono morte} e {left} {left:persona ha|persone hanno} lasciato l'isola.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "Lì la paga media è di {pay} $, mentre in tutta l'isola è di {all} $.",
	["Longest wait on record: {list}."] = "Attesa più lunga registrata: {list}.",
	["Longest waits on record: {list}."] = "Attese più lunghe registrate: {list}.",
	["without a home for {months} {months:month|months}"] = "senza casa da {months} {months:mese|mesi}",
	["without a home for {years} {years:year|years}"] = "senza casa da {years} {years:anno|anni}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "senza casa da {years} {years:anno|anni} e {months} {months:mese|mesi}",
	["without work for {months} {months:month|months}"] = "senza lavoro da {months} {months:mese|mesi}",
	["without work for {years} {years:year|years}"] = "senza lavoro da {years} {years:anno|anni}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "senza lavoro da {years} {years:anno|anni} e {months} {months:mese|mesi}",
	["poorly fed for {months} {months:month|months}"] = "con un'alimentazione scarsa da {months} {months:mese|mesi}",
	["poorly fed for {years} {years:year|years}"] = "con un'alimentazione scarsa da {years} {years:anno|anni}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "con un'alimentazione scarsa da {years} {years:anno|anni} e {months} {months:mese|mesi}",
	["without good health care for {months} {months:month|months}"] = "senza buone cure da {months} {months:mese|mesi}",
	["without good health care for {years} {years:year|years}"] = "senza buone cure da {years} {years:anno|anni}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "senza buone cure da {years} {years:anno|anni} e {months} {months:mese|mesi}",
	["unsafe for {months} {months:month|months}"] = "poco al sicuro da {months} {months:mese|mesi}",
	["unsafe for {years} {years:year|years}"] = "poco al sicuro da {years} {years:anno|anni}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "poco al sicuro da {years} {years:anno|anni} e {months} {months:mese|mesi}",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Libertà: {n} {n:persona è contenta|persone sono contente} della propria libertà{share}.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Libertà: {n} {n:persona è scontenta|persone sono scontente} della propria libertà{share}.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Intrattenimento: {n} {n:persona è contenta|persone sono contente} dell'intrattenimento{share}.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Intrattenimento: {n} {n:persona è scontenta|persone sono scontente} dell'intrattenimento{share}.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Religione: {n} {n:persona è contenta|persone sono contente} della religione{share}.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Religione: {n} {n:persona è scontenta|persone sono scontente} della religione{share}.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Impieghi: {n} {n:persona è contenta|persone sono contente} del proprio lavoro{share}.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Impieghi: {n} {n:persona è scontenta|persone sono scontente} del proprio lavoro{share}.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Ambiente: {n} {n:persona è contenta|persone sono contente} dell'ambiente in cui {n:vive|vivono}{share}.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Ambiente: {n} {n:persona è scontenta|persone sono scontente} dell'ambiente in cui {n:vive|vivono}{share}.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Rispetto: {n} {n:persona è contenta|persone sono contente} del Presidente{share}.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Rispetto: {n} {n:persona è scontenta|persone sono scontente} del Presidente{share}.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Lusso: {n} {n:persona è contenta|persone sono contente} dei beni di lusso{share}.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Lusso: {n} {n:persona è scontenta|persone sono scontente} dei beni di lusso{share}.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "Negli ultimi dodici mesi {n} {n:persona è stata eliminata|persone sono state eliminate}.",
	["No working building offers any."] = "Nessun edificio in funzione offre intrattenimento.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} di loro {n:guadagna|guadagnano} meno dell'ingresso più economico, {price} $.",
	["No working church is open."] = "Nessuna chiesa è in funzione.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Qualità abitazioni: {n} {n:persona con una casa ne è scontenta|persone con una casa ne sono scontente}{share}.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "Negli ultimi dodici mesi ci {n:è stata|sono state} {n} {n:protesta|proteste}.",
	["No unmet need is on record."] = "Non risultano bisogni scoperti.",
	["People"] = "I cittadini",
	["A few people"] = "Alcuni cittadini",
	["Some people"] = "Diversi cittadini",
	["Many people"] = "Molti cittadini",
	["Most people"] = "I più",
	["Nearly all people"] = "Quasi tutti i cittadini",
	["All people"] = "I cittadini, nessuno escluso,",
	["{who} are afraid of the police."] = "{who} hanno paura della polizia.",
	["{who} are afraid of the government."] = "{who} hanno paura del governo.",
	["{who} are afraid to speak freely."] = "{who} hanno paura di parlare liberamente.",
	["{who} are protesting for their liberty."] = "{who} protestano per la libertà.",
	["{who} are protesting in the streets."] = "{who} protestano per le strade.",
	["{who} do not feel free."] = "{who} non si sentono liberi.",
	["{who} feel they have too little liberty."] = "{who} sentono di avere troppo poca libertà.",
	["{who} are afraid to speak their minds."] = "{who} hanno paura di dire ciò che pensano.",
	["{who} watch what they say."] = "{who} stanno attenti a quello che dicono.",
	["{who} are starving."] = "{who} sono affamati.",
	["{who} are dying of hunger."] = "{who} stanno morendo di fame.",
	["{who} work and still go hungry."] = "{who} lavorano e fanno comunque la fame.",
	["{who} have work and not enough food."] = "{who} hanno un lavoro ma non abbastanza da mangiare.",
	["{who} are not getting enough food."] = "{who} non hanno abbastanza da mangiare.",
	["{who} are poorly fed."] = "{who} si nutrono male.",
	["{who} are going hungry."] = "{who} soffrono la fame.",
	["{who} are being left hungry."] = "{who} sono lasciati a digiuno.",
	["{who} cannot afford fun."] = "{who} non possono permettersi di divertirsi.",
	["{who} cannot afford a night out."] = "{who} non possono permettersi una serata fuori.",
	["{who} earn too little to get in anywhere fun."] = "{who} guadagnano troppo poco per entrare nei locali.",
	["{who} have nowhere to go for fun."] = "{who} non hanno un posto dove divertirsi.",
	["{who} have nothing to do after work."] = "{who} non hanno niente da fare dopo il lavoro.",
	["{who} are unhappy with the entertainment."] = "{who} sono scontenti degli svaghi.",
	["{who} are not having much fun."] = "{who} si divertono poco.",
	["{who} are bored."] = "{who} si annoiano.",
	["{who} are not having any fun."] = "{who} non si divertono affatto.",
	["{who} have neither work nor a home."] = "{who} non hanno né un lavoro né una casa.",
	["{who} are out of work and out of doors."] = "{who} sono senza lavoro e senza un tetto.",
	["{who} work and still have no home."] = "{who} lavorano e non hanno comunque una casa.",
	["{who} have a job and no home."] = "{who} hanno un lavoro ma non una casa.",
	["{who} cannot afford the rent."] = "{who} non possono permettersi l'affitto.",
	["{who} earn too little for the homes that stand empty."] = "{who} guadagnano troppo poco per le case rimaste vuote.",
	["{who} are kept out of empty homes by the rent."] = "{who} restano fuori dalle case vuote a causa dell'affitto.",
	["{who} have nowhere to live."] = "{who} non hanno dove abitare.",
	["{who} have no home to go to."] = "{who} non hanno una casa in cui tornare.",
	["{who} are being left without a roof."] = "{who} sono lasciati senza un tetto.",
	["{who} are without a home."] = "{who} sono senza casa.",
	["{who} are living in shacks or in the open."] = "{who} vivono in baracche o all'aperto.",
	["{who} are unhappy with their homes."] = "{who} sono scontenti della propria casa.",
	["{who} live in poor housing."] = "{who} vivono in alloggi scadenti.",
	["{who} cannot find work."] = "{who} non trovano lavoro.",
	["{who} have no work to go to."] = "{who} non hanno un lavoro a cui andare.",
	["{who} lack the schooling for the open jobs."] = "{who} non hanno l'istruzione richiesta dai posti liberi.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} sono senza lavoro mentre i posti aspettano chi ha studiato.",
	["{who} are out of work."] = "{who} sono disoccupati.",
	["{who} are without work."] = "{who} sono senza lavoro.",
	["{who} have been left without work."] = "{who} sono stati lasciati senza lavoro.",
	["{who} are unhappy at work."] = "{who} sono scontenti al lavoro.",
	["{who} dislike their jobs."] = "{who} non amano il proprio lavoro.",
	["{who} are dying for want of a doctor."] = "{who} muoiono perché manca un medico.",
	["{who} are dying of what a doctor could treat."] = "{who} muoiono di mali che un medico potrebbe curare.",
	["{who} have no doctor to go to."] = "{who} non hanno un medico da cui andare.",
	["{who} have no clinic to go to."] = "{who} non hanno una clinica dove andare.",
	["{who} are without good health care."] = "{who} sono senza buone cure.",
	["{who} cannot get good health care."] = "{who} non riescono a ottenere buone cure.",
	["{who} are waiting for a doctor."] = "{who} aspettano un medico.",
	["{who} are left to get well on their own."] = "{who} sono lasciati a guarire da soli.",
	["{who} are being shot dead by criminals."] = "{who} vengono uccisi a colpi d'arma da fuoco dai criminali.",
	["{who} are dying in robberies."] = "{who} muoiono durante le rapine.",
	["{who} do not feel safe from crime."] = "{who} non si sentono al sicuro dalla criminalità.",
	["{who} worry about crime."] = "{who} sono preoccupati per la criminalità.",
	["{who} are afraid of crime."] = "{who} hanno paura della criminalità.",
	["{who} live in fear of crime."] = "{who} vivono nel timore della criminalità.",
	["{who} live where crime is high."] = "{who} vivono dove la criminalità è alta.",
	["{who} have their homes in high-crime areas."] = "{who} hanno casa in zone ad alta criminalità.",
	["{who} have no church to go to."] = "{who} non hanno una chiesa dove andare.",
	["{who} have nowhere to pray."] = "{who} non hanno un posto dove pregare.",
	["{who} are unhappy with the churches."] = "{who} sono scontenti delle chiese.",
	["{who} want more from their churches."] = "{who} vorrebbero di più dalle loro chiese.",
	["{who} are unhappy with their surroundings."] = "{who} sono scontenti dell'ambiente in cui vivono.",
	["{who} are unhappy with the state of the island."] = "{who} sono scontenti dello stato dell'isola.",
	["{who} live in dirty surroundings."] = "{who} vivono nella sporcizia.",
	["{who} live in polluted areas."] = "{who} vivono in zone inquinate.",
	["{who} have pollution at the door."] = "{who} hanno l'inquinamento alla porta di casa.",
	["{who} breathe bad air at home."] = "{who} in casa respirano aria cattiva.",
	["{who} have little respect for El Presidente."] = "{who} hanno poco rispetto per il Presidente.",
	["{who} do not trust El Presidente."] = "{who} non si fidano del Presidente.",
	["{who} go without small luxuries."] = "{who} fanno a meno dei piccoli lussi.",
	["{who} cannot buy anything nice."] = "{who} non possono comprarsi niente di bello.",
	["{who} are dying while they wait."] = "{who} muoiono durante l'attesa.",
	["{who} are dying still in need."] = "{who} muoiono senza essere usciti dalle difficoltà.",
	["{who} are leaving the island still in need."] = "{who} lasciano l'isola ancora in difficoltà.",
	["{who} are giving up and leaving."] = "{who} si arrendono e se ne vanno.",
	["{who} are back in need after being helped."] = "{who} sono di nuovo in difficoltà dopo l'aiuto.",
	["{who} are slipping back into need."] = "{who} stanno ricadendo nel bisogno.",
	["People have fewer jobs to choose from."] = "La gente ha meno posti di lavoro tra cui scegliere.",
	["People are seeing jobs disappear."] = "La gente vede sparire posti di lavoro.",
	["{who} were helped and are back in need within the year."] = "{who} sono stati aiutati e sono ricaduti in meno di un anno.",
	["{who} did not stay helped for a year."] = "{who} hanno ricevuto un aiuto che non è durato un anno.",
	["People have been waiting for years."] = "La gente aspetta da anni.",
	["People have waited years for help."] = "La gente aspetta aiuto da anni.",
	["People have been waiting for more than a year."] = "La gente aspetta da più di un anno.",
	["People have waited more than a year for help."] = "La gente aspetta aiuto da più di un anno.",
	["People are in need in greater numbers than last year."] = "Le persone in difficoltà sono più dell'anno scorso.",
	["People are worse off than last year."] = "La gente sta peggio dell'anno scorso.",
	["People are falling into need fast."] = "Il numero di chi è in difficoltà cresce in fretta.",
	["People are all out of need."] = "Nessuno è più in difficoltà.",
	["People have what they need, every one of them."] = "Ognuno ha ciò che gli serve.",
	["{who} are moving into homes."] = "{who} vanno ad abitare in una casa.",
	["{who} are finding homes."] = "{who} trovano casa.",
	["{who} are finding work."] = "{who} trovano lavoro.",
	["{who} are getting jobs."] = "{who} vengono assunti.",
	["{who} are eating better."] = "{who} mangiano meglio.",
	["{who} are getting enough food again."] = "{who} tornano ad avere abbastanza da mangiare.",
	["{who} are getting health care."] = "{who} ricevono le cure.",
	["{who} are getting to a doctor."] = "{who} riescono a farsi visitare da un medico.",
	["{who} are safer from crime."] = "{who} sono più al sicuro dalla criminalità.",
	["{who} feel safer."] = "{who} si sentono più sicuri.",
	["{who} were helped a year ago and are still out of need."] = "{who} sono stati aiutati un anno fa e non sono ricaduti.",
	["{who} have been out of need for a whole year."] = "{who} sono fuori dalle difficoltà da un anno intero.",
	["{who} have more jobs to choose from."] = "{who} hanno più posti di lavoro tra cui scegliere.",
	["{who} are seeing new jobs open."] = "{who} vedono nascere nuovi posti di lavoro.",
	["{who} live where crime is low."] = "{who} vivono dove la criminalità è bassa.",
	["{who} have their homes in safer areas."] = "{who} hanno casa in zone più sicure.",
	["People are staying out of need."] = "La gente resta fuori dalle difficoltà.",
	["People are not slipping back."] = "La gente non sta ricadendo nel bisogno.",
	["People are in need in smaller numbers than last year."] = "Le persone in difficoltà sono meno dell'anno scorso.",
	["People are better off than last year."] = "La gente sta meglio dell'anno scorso.",
	["People all have a home."] = "Tutti hanno una casa.",
	["People all have work."] = "Tutti hanno un lavoro.",
	["People all have enough to eat."] = "Tutti hanno abbastanza da mangiare.",
	["People all have good health care."] = "Tutti hanno buone cure.",
	["People all feel safe enough."] = "Tutti si sentono abbastanza al sicuro.",
	["{who} are happy with the entertainment."] = "{who} sono contenti degli svaghi.",
	["{who} are having fun."] = "{who} si divertono.",
	["{who} are enjoying themselves."] = "{who} si godono la vita.",
	["{who} are happy with their liberty."] = "{who} sono contenti della propria libertà.",
	["{who} feel free."] = "{who} si sentono liberi.",
	["{who} speak their minds."] = "{who} dicono quello che pensano.",
	["{who} are happy at work."] = "{who} sono contenti al lavoro.",
	["{who} like their jobs."] = "{who} amano il proprio lavoro.",
	["{who} are happy with their homes."] = "{who} sono contenti della propria casa.",
	["{who} like their homes."] = "{who} amano la propria casa.",
	["{who} are happy with their churches."] = "{who} sono contenti delle loro chiese.",
	["{who} are happy with their surroundings."] = "{who} sono contenti dell'ambiente in cui vivono.",
	["{who} live on a clean island."] = "{who} vivono su un'isola pulita.",
	["{who} respect El Presidente."] = "{who} rispettano il Presidente.",
	["{who} trust El Presidente."] = "{who} si fidano del Presidente.",
}
WORDS["japanese"] = {
	["People in Need"] = "要支援の人々",
	["Without a Home"] = "住居なし",
	["Without Work"] = "仕事なし",
	["Poor Food"] = "食事の不足",
	["Poor Health Care"] = "医療の不足",
	["Unsafe"] = "治安の不安",
	["People Helped (12 Months)"] = "改善した人（12か月）",
	["Back in Need (12 Months)"] = "再び要支援（12か月）",
	["Left or Died in Need (12 Months)"] = "要支援で死亡・離島（12か月）",
	["Report on Needs Met"] = "充足の報告",
	["Report on Needs Unmet"] = "未充足の報告",
	["Where People Live"] = "住んでいる地域",
	["Help That Lasted a Year"] = "1年続いた支援",
	["Incarceration"] = "収監",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "治安の悪い地域",
	["In Areas Between"] = "中間の地域",
	["In Safer Areas"] = "比較的安全な地域",
	["No Home at All"] = "住まいが全くない",
	["In Polluted Areas"] = "汚染地域",
	["Who Lives Where"] = "地域ごとの住民",
	["People in Prison"] = "収監中の人",
	["Turned to Crime (12 Months)"] = "犯罪に転じた人（12か月）",
	["Sent to Prison (12 Months)"] = "収監された人（12か月）",
	["Had Been There Before (12 Months)"] = "うち再収監（12か月）",
	["Released (12 Months)"] = "釈放（12か月）",
	["The Year Before Prison"] = "収監前の1年",
	["After Prison"] = "釈放後",
	["Jobs Created (12 Months)"] = "増えた雇用（12か月）",
	["Jobs Lost (12 Months)"] = "失われた雇用（12か月）",
	["Found Work (12 Months)"] = "就職（12か月）",
	["People Helped"] = "改善した人",
	["Back in Need"] = "再び要支援",
	["Left or Died in Need"] = "要支援で死亡・離島",
	["Jobs Created and Lost"] = "雇用の増減",
	["Turned to Crime"] = "犯罪に転じた人",
	["{a}, {b}"] = "{a}、{b}",
	["{a} or {b}"] = "{a}または{b}",
	["{a}, and others"] = "{a}、ほか",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "（{percent}%）",
	["a home {n}"] = "住居{n}人",
	["work {n}"] = "仕事{n}人",
	["food {n}"] = "食事{n}人",
	["health care {n}"] = "医療{n}人",
	["safety {n}"] = "治安{n}人",
	["This year's first count is made at the end of the month."] = "今年最初の集計は月末に行います。",
	["The count begins next month."] = "集計は来月から始まります。",
	["No record at present."] = "現在、記録はありません。",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "{all}人のうち{n}人が、住居や仕事がないか、食事、医療、治安が不十分なため、要支援と記録されています。",
	["No one on the island is recorded in need."] = "島には、要支援と記録されている人はいません。",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "全員を月に1回調べています。食事、医療、治安については、本人の満足度が{line}を下回り、ゲームの数値が赤くなる状態を不十分と記録します。",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "行をクリックすると数字のもとになる記録が開き、チェックを入れるとグラフに表示されます。",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "住居がないと記録されている人は{n}人で、住まいが全くないか、掘っ立て小屋に住んでいます。",
	["{n} {n:person is|people are} recorded without work."] = "仕事がないと記録されている人は{n}人です。",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "食事の満足度が{line}未満のため、{n}人が食事の不足と記録されています。",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "医療の満足度が{line}未満のため、{n}人が医療の不足と記録されています。",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "犯罪に対する治安の満足度が{line}未満のため、{n}人が治安の不安と記録されています。",
	["No one is recorded without a home."] = "住居がないと記録されている人はいません。",
	["No one is recorded without work."] = "仕事がないと記録されている人はいません。",
	["No one is recorded poorly fed."] = "食事の不足と記録されている人はいません。",
	["No one is recorded without good health care."] = "医療の不足と記録されている人はいません。",
	["No one is recorded unsafe."] = "治安の不安と記録されている人はいません。",
	["The longest wait on record is {months} {months:month|months}."] = "記録上、最も長い待ち期間は{months}か月です。",
	["The longest wait on record is {years} {years:year|years}."] = "記録上、最も長い待ち期間は{years}年です。",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "記録上、最も長い待ち期間は{years}年{months}か月です。",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "今年は、状況が改善した人が{helped}人、新たに要支援となった人が{new}人、改善した後で再び要支援となった人が{back}人です。",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "通学、引退、出産を控えていることを理由に、仕事を探さなくなった人は{n}人です。",
	["{n} {n:person|people} turned to crime."] = "犯罪に転じた人は{n}人です。",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "また、支援を待っている間に亡くなった人は{died}人、島を離れた人は{left}人です。",
	["The homes on the island have room for {n} more {n:family|families}."] = "島の住居には、あと{n}世帯が入れる空きがあります。",
	["No home on the island has room for another family."] = "島の住居には、もう1世帯分の空きもありません。",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "住居のない大人は全員、少なくとも1つの空き住居に入れるだけの収入があります。",
	["The one adult without a home earns too little to be admitted to any open home."] = "住居のない大人は1人で、収入が足りないため、どの空き住居にも入れません。",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "住居のない大人{adults}人は、全員が収入不足のため、どの空き住居にも入れません。",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "住居のない大人{adults}人のうち{n}人は、収入が足りないため、どの空き住居にも入れません。",
	["This is because a household's pay must be three times the rent."] = "これは、入居するには世帯の収入が家賃の3倍必要なためです。",
	["People moved into these homes this year: {list}."] = "今年、次の住居に入居した人がいます：{list}。",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "島で生まれた人と今年やって来た人は、合わせて{n}人です。",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "年鑑の「ホームレス」の数は、現在{n}です。こちらは1世帯を1人として数えますが、この行では一人ひとりを数えています。",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "空いている仕事は{n}件で、そのうち{plain}件は学歴がなくても就けます。",
	["No job on the island is open."] = "島に空いている仕事はありません。",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "今年は、仕事が{made}件増え、{lost}件失われました。",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "犯罪で生計を立てている人は{n}人で、仕事がない人には含めていません。",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "この12か月間に、食事をとれなかったことが合わせて{n}回ありました。",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "同じ期間に、{n}件の死亡に食料の不足が関係していました。",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "この12か月間に、{n}件の死亡に医療の不足が関係していました。",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "治安が{line}未満の住居に住んでいる人は{n}人です。",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "この12か月間に、{n}人が犯罪者に撃たれて死亡しました。",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "「改善した人」には、先月は要支援で、今月はそうではなくなった人を一人ずつ記録します。",
	["Back in Need records each person who was helped and is in the same need again."] = "「再び要支援」には、支援を受けた後、同じ項目でまた要支援となった人を一人ずつ記録します。",
	["In the last twelve months it was {n} {n:person|people}."] = "この12か月間では{n}人でした。",
	["This year it is {n} {n:person|people} so far."] = "今年はこれまでに{n}人です。",
	["By need: {list}."] = "内訳：{list}。",
	["Last year it was {n} {n:person|people}."] = "昨年は{n}人でした。",
	["People stay on record after they are helped."] = "支援を受けた後も、記録は残ります。",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "支援を受けた人はその後12か月間確認を続け、その間に同じ問題が起きなければ、支援が続いたと判定します。",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "今年判定した{all}人のうち{n}人{share}は、支援の効果が丸1年続きました。",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "{all}人のうち{n}人{share}は、支援の効果が丸1年続きました。",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "今年はまだ12か月の期間を終えた人がおらず、それより早く再び要支援となった人もいません。",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "1年たたないうちに再び要支援となった人は{n}人で、それまでの期間は平均{months}か月でした。",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "昨年判定した{all}人のうち{n}人{share}は、支援の効果が丸1年続きました。",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "「要支援で死亡・離島」には、要支援のまま亡くなった人と島を離れた人を一人ずつ記録します。",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "この12か月間に亡くなった人は{died}人、島を離れた人は{left}人です。",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "今年亡くなった人は{died}人、島を離れた人は{left}人です。",
	["Those who died were in need of: {list}."] = "亡くなった人に足りなかったもの：{list}。",
	["Those who left were in need of: {list}."] = "島を離れた人に足りなかったもの：{list}。",
	["Last year {died} {died:person|people} died and {left} left the island."] = "昨年亡くなった人は{died}人、島を離れた人は{left}人です。",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "職場ができたり定員が増えたりすると雇用の増加、職場が閉じたり定員が減ったりすると雇用の喪失と数えます。職場の確認は月に1回です。",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "この12か月間に仕事は{made}件増え、{lost}件失われました。その間に{found}人が就職し、{crime}人が犯罪に転じました。",
	["Jobs were created at: {list}."] = "雇用が増えた職場：{list}。",
	["Jobs were lost at: {list}."] = "雇用が失われた職場：{list}。",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "昨年は、仕事が{made}件増え、{lost}件失われました。",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "今年は{found}人が就職し、{crime}人が犯罪に転じました。現在、仕事がない人は{n}人です。",
	["People are counted by the ground their home stands on."] = "人数は、住居がある場所ごとに数えています。",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "治安の悪い地域：{n}人{share}が住んでいます。",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "中間の地域：{n}人{share}が住んでいます。",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "比較的安全な地域：{n}人{share}が住んでいます。",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "汚染地域：{n}人{share}が住んでいます。",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "内訳は、子ども{children}人、大人{adults}人、引退した人{retired}人です。",
	["The average pay is ${pay}."] = "平均賃金は${pay}です。",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "労働者を賃金で3つの層に分けると、最も低い層では{low_crime}%が治安の悪い地域、{low_safe}%が比較的安全な地域に住んでいるのに対し、最も高い層ではそれぞれ{top_crime}%と{top_safe}%です。",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "ゲームの治安の数値が{line}未満の場所に住居がある人は、{n}人{share}です。",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "ゲームの治安の数値が{line}から{top}の場所に住居がある人は、{n}人{share}です。",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "ゲームの治安の数値が{line}以上の場所に住居がある人は、{n}人{share}です。",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "ゲームの汚染の数値が{line}以上の場所に住居がある人は、{n}人{share}です。",
	["No one has a home where the game's number for safety is under {line}."] = "ゲームの治安の数値が{line}未満の場所に住居がある人はいません。",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "ゲームの治安の数値が{line}から{top}の場所に住居がある人はいません。",
	["No one has a home where the game's number for safety is {line} or more."] = "ゲームの治安の数値が{line}以上の場所に住居がある人はいません。",
	["No one has a home where the game's number for pollution is {line} or more."] = "ゲームの汚染の数値が{line}以上の場所に住居がある人はいません。",
	["On the whole island it is ${pay}."] = "島全体では${pay}です。",
	["People by kind of home: {list}."] = "住居の種類ごとの人数：{list}。",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "労働者を賃金で3つの層に分けると、最も低い層の{low}%がここに住んでいるのに対し、最も高い層では{top}%です。",
	["In an average month last year it was {n} {n:person|people}."] = "昨年は、月平均で{n}人でした。",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "「収監」には、刑務所、地下牢、労働キャンプにいる人を記録します。要支援にも支援にも数えません。",
	["No one is in prison at present."] = "現在、収監されている人はいません。",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "現在、{all}人のうち{n}人{share}が収監されています。犯罪を理由とする人が{crime}人、その他の理由の人が{other}人です。",
	["{n} {n:person is|people are} under arrest and on the way there."] = "逮捕されて護送中の人は{n}人です。",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "この12か月間に収監された人は{n}人、釈放された人は{released}人です。収監された人のうち{again}人には、以前にも収監歴がありました。",
	["{n} {n:child has|children have} a parent in prison."] = "親が収監されている子どもは{n}人です。",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "看守がついている収容枠は{n}人分で、そのうち{taken}人分が使われています。",
	["The term for a person sent there today is: {list}."] = "今日収監される場合の刑期：{list}。",
	["{n} {n:person has|people have} died in prison this year."] = "今年、収監中に亡くなった人は{n}人です。",
	["{name} {years} {years:year|years}"] = "{name} {years}年",
	["{name} ({mode}) {years} {years:year|years}"] = "{name}（{mode}）{years}年",
	["{name} for life"] = "{name} 終身",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "犯罪は職業の一つとして記録しています。仕事がうまくいかなかった人が、それで生活しているためです。ただし、通常の仕事とは分けて扱い、支援には数えません。",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "現在、犯罪で生計を立てている人は{n}人です。この12か月間に{turned}人が犯罪に転じ、{found}人が仕事を見つけました。",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "現在、空いている仕事は{n}件で、そのうち{plain}件は学歴がなくても就けます。",
	["{n} {n:person is|people are} without work."] = "仕事がない人は{n}人です。",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "それまでの12か月間に欠けていたものを、ほかのすべての大人と比べると、次のとおりです：",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "犯罪に転じる前の失業期間は、平均{months}か月でした。",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "犯罪に転じる前の失業期間は、平均{years}年でした。",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "犯罪に転じる前の失業期間は、平均{years}年{months}か月でした。",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "住居なし：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "仕事なし：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "食事の不足：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "医療の不足：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "治安の不安：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "2つ以上に該当：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "学歴なし：{all}人中{n}人{share}、ほかの大人は{others}%。",
	["Fewer than {n} people are on record, which is too few to compare."] = "記録されている人が{n}人に満たないため、比較できません。",
	["The people in prison at present went in before this record began, so the year before is not known."] = "現在収監されている人は記録の開始前に収監されたため、それ以前の1年間は分かりません。",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "これは、収監されている人が、犯罪に転じる前の12か月間（ほかの理由で逮捕された場合は収監前の12か月間）に、一度でも欠いていたものです。ほかの大人は全員、直近の12か月間で数えています。",
	["This is on record for {n} of {all}."] = "記録があるのは、{all}人のうち{n}人です。",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "犯罪に転じるのは仕事のない人だけなので、犯罪で逮捕された人については「仕事なし」の割合が高くなります。",
	["A difference does not prove a cause."] = "差があっても、それが原因だとは限りません。",
	["No one has been released since this record began."] = "記録の開始以来、釈放された人はいません。",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "釈放された人のうち、現在島で暮らしている人は{n}人です。",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{all}人中{n}人{share}は、仕事があるか、引退しています。",
	["{n} of {all}{share} {n:has|have} a home."] = "{all}人中{n}人{share}は、住居があります。",
	["{n} of {all}{share} {n:has|have} both."] = "{all}人中{n}人{share}は、その両方に当てはまります。",
	["{n} {n:person has|people have} been sent to prison more than once."] = "2回以上収監されたことがある人は{n}人です。",
	["{n} {n:person has|people have} been helped this year ({list})."] = "今年は{n}人の状況が改善しました（{list}）。",
	["No one is recorded {list}."] = "{list}と記録されている人はいません。",
	["without a home"] = "住居なし",
	["without work"] = "仕事なし",
	["poorly fed"] = "食事の不足",
	["without good health care"] = "医療の不足",
	["unsafe"] = "治安の不安",
	["No one who was helped has returned to need this year."] = "今年は、改善した後で再び要支援となった人はいません。",
	["No one died or left the island while in need this year."] = "今年は、要支援のまま亡くなった人も、島を離れた人もいません。",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "学歴がなくても就ける仕事が、{n}件空いています。",
	["Nothing to report yet."] = "まだ報告することはありません。",
	["These numbers are up since last year: {list}."] = "昨年より増えた項目：{list}。",
	["These numbers are down since last year: {list}."] = "昨年より減った項目：{list}。",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "要支援の人は{now}人で、昨年の{last}人から減りました。",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "要支援の人は{now}人で、昨年の{last}人から増えました。",
	["without a home {now} (from {last})"] = "住居なし{now}人（昨年{last}人）",
	["without work {now} (from {last})"] = "仕事なし{now}人（昨年{last}人）",
	["poorly fed {now} (from {last})"] = "食事の不足{now}人（昨年{last}人）",
	["without good health care {now} (from {last})"] = "医療の不足{now}人（昨年{last}人）",
	["unsafe {now} (from {last})"] = "治安の不安{now}人（昨年{last}人）",
	["living in high-crime areas {now} (from {last})"] = "治安の悪い地域に居住{now}人（昨年{last}人）",
	["living in polluted areas {now} (from {last})"] = "汚染地域に居住{now}人（昨年{last}人）",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "住居：住居にはあと{rooms}世帯分の空きがある一方で、{n}人に住居がありません。",
	["Housing: {n} {n:person is|people are} without a home."] = "住居：住居がない人は{n}人です。",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "仕事：仕事がない人は{n}人です。仕事の空きは{jobs}件ありますが、就くには学歴が必要です。",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "仕事：仕事がない人は{n}人ですが、学歴がなくても就ける仕事が{jobs}件空いています。",
	["Work: {n} {n:person is|people are} without work."] = "仕事：仕事がない人は{n}人です。",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "医療：十分な医療を受けられていない人は{n}人{share}です。",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "食事：食事が足りていない人は{n}人{share}です。",
	["Lack of food played a part in {n} {n:death|deaths}."] = "食料の不足が関係した死亡は{n}件です。",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "治安：治安に不安を抱えている人は{n}人{share}です。",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "再び要支援：支援を受けた人のうち、今年再び要支援となった人は{n}人です（{list}）。",
	["Left or died in need: {died} {died:person|people} died this year."] = "要支援で死亡・離島：今年亡くなった人は{died}人です。",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "要支援で死亡・離島：今年島を離れた人は{left}人です。",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "要支援で死亡・離島：今年亡くなった人は{died}人、島を離れた人は{left}人です。",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "そこの平均賃金は${pay}ですが、島全体では${all}です。",
	["Longest wait on record: {list}."] = "記録上、最も長い待ち期間：{list}。",
	["Longest waits on record: {list}."] = "記録上、特に長い待ち期間：{list}。",
	["without a home for {months} {months:month|months}"] = "住居なし{months}か月",
	["without a home for {years} {years:year|years}"] = "住居なし{years}年",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "住居なし{years}年{months}か月",
	["without work for {months} {months:month|months}"] = "仕事なし{months}か月",
	["without work for {years} {years:year|years}"] = "仕事なし{years}年",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "仕事なし{years}年{months}か月",
	["poorly fed for {months} {months:month|months}"] = "食事の不足{months}か月",
	["poorly fed for {years} {years:year|years}"] = "食事の不足{years}年",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "食事の不足{years}年{months}か月",
	["without good health care for {months} {months:month|months}"] = "医療の不足{months}か月",
	["without good health care for {years} {years:year|years}"] = "医療の不足{years}年",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "医療の不足{years}年{months}か月",
	["unsafe for {months} {months:month|months}"] = "治安の不安{months}か月",
	["unsafe for {years} {years:year|years}"] = "治安の不安{years}年",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "治安の不安{years}年{months}か月",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "自由：自由に満足している人は{n}人{share}です。",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "自由：自由に不満がある人は{n}人{share}です。",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "娯楽：娯楽に満足している人は{n}人{share}です。",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "娯楽：娯楽に不満がある人は{n}人{share}です。",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "信仰：信仰の環境に満足している人は{n}人{share}です。",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "信仰：信仰の環境に不満がある人は{n}人{share}です。",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "職場：自分の仕事に満足している人は{n}人{share}です。",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "職場：自分の仕事に不満がある人は{n}人{share}です。",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "環境：周囲の環境に満足している人は{n}人{share}です。",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "環境：周囲の環境に不満がある人は{n}人{share}です。",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "尊敬：プレジデンテに満足している人は{n}人{share}です。",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "尊敬：プレジデンテに不満がある人は{n}人{share}です。",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "ぜいたく品：ぜいたく品に満足している人は{n}人{share}です。",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "ぜいたく品：ぜいたく品に不満がある人は{n}人{share}です。",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "この12か月間に抹殺された人は{n}人です。",
	["No working building offers any."] = "営業中の建物で、娯楽を提供しているところはありません。",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "そのうち{n}人は、収入が最も安い入場料の${price}に届きません。",
	["No working church is open."] = "開いている教会はありません。",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "住宅の質：住居がある人のうち{n}人{share}が、その住居に不満を持っています。",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "この12か月間に起きた抗議活動は{n}件です。",
	["No unmet need is on record."] = "未充足の記録はありません。",
	["People"] = "人々",
	["A few people"] = "ごく一部の人",
	["Some people"] = "一部の人",
	["Many people"] = "多くの人",
	["Most people"] = "大半の人",
	["Nearly all people"] = "ほぼ全員",
	["All people"] = "全員",
	["{who} are afraid of the police."] = "{who}が警察を恐れています。",
	["{who} are afraid of the government."] = "{who}が政府を恐れています。",
	["{who} are afraid to speak freely."] = "{who}が自由に話すことを恐れています。",
	["{who} are protesting for their liberty."] = "{who}が自由を求めて抗議しています。",
	["{who} are protesting in the streets."] = "{who}が街頭で抗議しています。",
	["{who} do not feel free."] = "{who}が不自由を感じています。",
	["{who} feel they have too little liberty."] = "{who}が自由の不足を感じています。",
	["{who} are afraid to speak their minds."] = "{who}が本音を言うのを怖がっています。",
	["{who} watch what they say."] = "{who}が言葉に気をつけて暮らしています。",
	["{who} are starving."] = "{who}が飢えに苦しんでいます。",
	["{who} are dying of hunger."] = "{who}が飢えで命を落としています。",
	["{who} work and still go hungry."] = "{who}が働いていても空腹を抱えています。",
	["{who} have work and not enough food."] = "{who}が、仕事があっても食べ物に事欠いています。",
	["{who} are not getting enough food."] = "{who}が十分な食べ物を手に入れられずにいます。",
	["{who} are poorly fed."] = "{who}が栄養の足りない食事をしています。",
	["{who} are going hungry."] = "{who}がお腹をすかせています。",
	["{who} are being left hungry."] = "{who}が空腹のまま放置されています。",
	["{who} cannot afford fun."] = "{who}が遊ぶお金に困っています。",
	["{who} cannot afford a night out."] = "{who}が夜に出かける余裕を持てずにいます。",
	["{who} earn too little to get in anywhere fun."] = "{who}が低収入のため、どの娯楽施設にも入れずにいます。",
	["{who} have nowhere to go for fun."] = "{who}が遊びに行く場所がなくて困っています。",
	["{who} have nothing to do after work."] = "{who}が仕事の後の楽しみがなくて困っています。",
	["{who} are unhappy with the entertainment."] = "{who}が娯楽に不満を持っています。",
	["{who} are not having much fun."] = "{who}があまり楽しめずにいます。",
	["{who} are bored."] = "{who}が退屈しています。",
	["{who} are not having any fun."] = "{who}が楽しみのない日々を送っています。",
	["{who} have neither work nor a home."] = "{who}が仕事も住まいもない状態です。",
	["{who} are out of work and out of doors."] = "{who}が失業し、屋外で寝起きしています。",
	["{who} work and still have no home."] = "{who}が働いていても住まいがないままです。",
	["{who} have a job and no home."] = "{who}が、仕事があっても家を持てずにいます。",
	["{who} cannot afford the rent."] = "{who}が家賃を払えずにいます。",
	["{who} earn too little for the homes that stand empty."] = "{who}が低収入のため、空き住居に入れずにいます。",
	["{who} are kept out of empty homes by the rent."] = "{who}が家賃のせいで空き住居から締め出されています。",
	["{who} have nowhere to live."] = "{who}が住む場所に困っています。",
	["{who} have no home to go to."] = "{who}が帰る家を持たずにいます。",
	["{who} are being left without a roof."] = "{who}が屋根のない暮らしを強いられています。",
	["{who} are without a home."] = "{who}が住居のない状態です。",
	["{who} are living in shacks or in the open."] = "{who}が掘っ立て小屋や屋外で暮らしています。",
	["{who} are unhappy with their homes."] = "{who}が自分の住まいに不満を持っています。",
	["{who} live in poor housing."] = "{who}が粗末な住宅で暮らしています。",
	["{who} cannot find work."] = "{who}が仕事を見つけられずにいます。",
	["{who} have no work to go to."] = "{who}が働き口に困っています。",
	["{who} lack the schooling for the open jobs."] = "{who}が空いた仕事に必要な学歴を持たずにいます。",
	["{who} are out of work while jobs wait for the schooled."] = "{who}が失業する一方、学歴を要する仕事は空いたままです。",
	["{who} are out of work."] = "{who}が失業しています。",
	["{who} are without work."] = "{who}が仕事のない状態です。",
	["{who} have been left without work."] = "{who}が仕事を失ったままになっています。",
	["{who} are unhappy at work."] = "{who}が職場に不満を持っています。",
	["{who} dislike their jobs."] = "{who}が自分の仕事を嫌っています。",
	["{who} are dying for want of a doctor."] = "{who}が医者にかかれず、命を落としています。",
	["{who} are dying of what a doctor could treat."] = "{who}が治せるはずの病気で命を落としています。",
	["{who} have no doctor to go to."] = "{who}が診てもらえる医者がいなくて困っています。",
	["{who} have no clinic to go to."] = "{who}が通える診療所がなくて困っています。",
	["{who} are without good health care."] = "{who}が十分な医療のない状態です。",
	["{who} cannot get good health care."] = "{who}がまともな医療を受けられずにいます。",
	["{who} are waiting for a doctor."] = "{who}が診察を待っています。",
	["{who} are left to get well on their own."] = "{who}が治療を受けられず、自力で治すほかない状態です。",
	["{who} are being shot dead by criminals."] = "{who}が犯罪者に撃たれて亡くなっています。",
	["{who} are dying in robberies."] = "{who}が強盗に遭って命を落としています。",
	["{who} do not feel safe from crime."] = "{who}が犯罪への不安を感じています。",
	["{who} worry about crime."] = "{who}が犯罪を心配しています。",
	["{who} are afraid of crime."] = "{who}が犯罪を恐れています。",
	["{who} live in fear of crime."] = "{who}が犯罪におびえて暮らしています。",
	["{who} live where crime is high."] = "{who}が犯罪の多い場所で暮らしています。",
	["{who} have their homes in high-crime areas."] = "{who}が治安の悪い地域に家を構えています。",
	["{who} have no church to go to."] = "{who}が通える教会がなくて困っています。",
	["{who} have nowhere to pray."] = "{who}が祈る場所がなくて困っています。",
	["{who} are unhappy with the churches."] = "{who}が教会に不満を持っています。",
	["{who} want more from their churches."] = "{who}が教会にもっと多くを求めています。",
	["{who} are unhappy with their surroundings."] = "{who}が周囲の環境に不満を持っています。",
	["{who} are unhappy with the state of the island."] = "{who}が島の現状に不満を持っています。",
	["{who} live in dirty surroundings."] = "{who}が汚れた環境で暮らしています。",
	["{who} live in polluted areas."] = "{who}が汚染地域で暮らしています。",
	["{who} have pollution at the door."] = "{who}が家のすぐそばの汚染に悩んでいます。",
	["{who} breathe bad air at home."] = "{who}が自宅で汚れた空気を吸っています。",
	["{who} have little respect for El Presidente."] = "{who}がプレジデンテに敬意をあまり持っていません。",
	["{who} do not trust El Presidente."] = "{who}がプレジデンテに不信感を持っています。",
	["{who} go without small luxuries."] = "{who}がささやかなぜいたくもできずにいます。",
	["{who} cannot buy anything nice."] = "{who}がすてきな物を何も買えずにいます。",
	["{who} are dying while they wait."] = "{who}が支援を待ちながら亡くなっています。",
	["{who} are dying still in need."] = "{who}が要支援のまま亡くなっています。",
	["{who} are leaving the island still in need."] = "{who}が要支援のまま島を離れています。",
	["{who} are giving up and leaving."] = "{who}があきらめて島を出ています。",
	["{who} are back in need after being helped."] = "{who}が支援を受けた後、再び要支援となっています。",
	["{who} are slipping back into need."] = "{who}がまた苦しい状態に戻りつつあります。",
	["People have fewer jobs to choose from."] = "人々が選べる仕事は少なくなっています。",
	["People are seeing jobs disappear."] = "人々の目の前で仕事が消えています。",
	["{who} were helped and are back in need within the year."] = "{who}が支援を受けても、1年以内に再び要支援となっています。",
	["{who} did not stay helped for a year."] = "{who}が支援の効果を1年保てずにいます。",
	["People have been waiting for years."] = "人々は何年も待ち続けています。",
	["People have waited years for help."] = "人々は何年も支援を待ってきました。",
	["People have been waiting for more than a year."] = "人々は1年以上待ち続けています。",
	["People have waited more than a year for help."] = "人々は1年以上も支援を待ってきました。",
	["People are in need in greater numbers than last year."] = "要支援の人は昨年より増えています。",
	["People are worse off than last year."] = "人々の暮らしは昨年より苦しくなっています。",
	["People are falling into need fast."] = "要支援となる人が急速に増えています。",
	["People are all out of need."] = "要支援の人は一人もいなくなりました。",
	["People have what they need, every one of them."] = "誰もが必要なものを得ています。",
	["{who} are moving into homes."] = "{who}が住まいに入居しつつあります。",
	["{who} are finding homes."] = "{who}が家を見つけています。",
	["{who} are finding work."] = "{who}が仕事を見つけています。",
	["{who} are getting jobs."] = "{who}が職に就いています。",
	["{who} are eating better."] = "{who}が以前より良い食事をとっています。",
	["{who} are getting enough food again."] = "{who}がまた十分に食べられるようになっています。",
	["{who} are getting health care."] = "{who}が医療を受けられるようになっています。",
	["{who} are getting to a doctor."] = "{who}が医者にかかれるようになっています。",
	["{who} are safer from crime."] = "{who}が以前より犯罪から守られています。",
	["{who} feel safer."] = "{who}が前より安心して暮らしています。",
	["{who} were helped a year ago and are still out of need."] = "{who}が1年前に支援を受け、今も安定して暮らしています。",
	["{who} have been out of need for a whole year."] = "{who}が丸1年、支援の要らない暮らしを続けています。",
	["{who} have more jobs to choose from."] = "{who}が前より多くの仕事から選べるようになっています。",
	["{who} are seeing new jobs open."] = "{who}が新しい仕事の募集を目にしています。",
	["{who} live where crime is low."] = "{who}が犯罪の少ない場所で暮らしています。",
	["{who} have their homes in safer areas."] = "{who}が比較的安全な地域に家を構えています。",
	["People are staying out of need."] = "人々は安定した暮らしを保っています。",
	["People are not slipping back."] = "人々は苦しい状態に逆戻りせずに済んでいます。",
	["People are in need in smaller numbers than last year."] = "要支援の人は昨年より減っています。",
	["People are better off than last year."] = "人々の暮らしは昨年より良くなっています。",
	["People all have a home."] = "すべての人に住まいがあります。",
	["People all have work."] = "すべての人に仕事があります。",
	["People all have enough to eat."] = "すべての人が十分に食べています。",
	["People all have good health care."] = "すべての人が十分な医療を受けています。",
	["People all feel safe enough."] = "すべての人が安心して暮らしています。",
	["{who} are happy with the entertainment."] = "{who}が娯楽に満足しています。",
	["{who} are having fun."] = "{who}が楽しく過ごしています。",
	["{who} are enjoying themselves."] = "{who}が余暇を満喫しています。",
	["{who} are happy with their liberty."] = "{who}が自由に満足しています。",
	["{who} feel free."] = "{who}が自由を感じています。",
	["{who} speak their minds."] = "{who}が思ったことを口にしています。",
	["{who} are happy at work."] = "{who}が職場で満足して働いています。",
	["{who} like their jobs."] = "{who}が自分の仕事を気に入っています。",
	["{who} are happy with their homes."] = "{who}が住まいに満足しています。",
	["{who} like their homes."] = "{who}が自分の家を気に入っています。",
	["{who} are happy with their churches."] = "{who}が教会に満足しています。",
	["{who} are happy with their surroundings."] = "{who}が周囲の環境に満足しています。",
	["{who} live on a clean island."] = "{who}がきれいな島で暮らしています。",
	["{who} respect El Presidente."] = "{who}がプレジデンテを敬っています。",
	["{who} trust El Presidente."] = "{who}がプレジデンテを信頼しています。",
}
WORDS["koreana"] = {
	["People in Need"] = "도움이 필요한 사람",
	["Without a Home"] = "집 없음",
	["Without Work"] = "일자리 없음",
	["Poor Food"] = "식생활 부실",
	["Poor Health Care"] = "의료 부실",
	["Unsafe"] = "치안 불안",
	["People Helped (12 Months)"] = "도움받은 사람 (12개월)",
	["Back in Need (12 Months)"] = "다시 어려움 (12개월)",
	["Left or Died in Need (12 Months)"] = "미해결 이주·사망 (12개월)",
	["Report on Needs Met"] = "충족 현황 보고",
	["Report on Needs Unmet"] = "미충족 현황 보고",
	["Where People Live"] = "거주 지역",
	["Help That Lasted a Year"] = "1년 이어진 도움",
	["Incarceration"] = "수감 현황",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "범죄 다발 지역",
	["In Areas Between"] = "중간 지역",
	["In Safer Areas"] = "비교적 안전한 지역",
	["No Home at All"] = "거처가 아예 없음",
	["In Polluted Areas"] = "오염 지역",
	["Who Lives Where"] = "지역별 거주자",
	["People in Prison"] = "수감자",
	["Turned to Crime (12 Months)"] = "범죄에 나섬 (12개월)",
	["Sent to Prison (12 Months)"] = "신규 수감 (12개월)",
	["Had Been There Before (12 Months)"] = "수감 경력자 (12개월)",
	["Released (12 Months)"] = "석방 (12개월)",
	["The Year Before Prison"] = "수감 전 1년",
	["After Prison"] = "석방 후",
	["Jobs Created (12 Months)"] = "생긴 일자리 (12개월)",
	["Jobs Lost (12 Months)"] = "사라진 일자리 (12개월)",
	["Found Work (12 Months)"] = "취업 (12개월)",
	["People Helped"] = "도움받은 사람",
	["Back in Need"] = "다시 어려워진 사람",
	["Left or Died in Need"] = "미해결 이주·사망",
	["Jobs Created and Lost"] = "일자리 증감",
	["Turned to Crime"] = "범죄에 나선 사람",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} 또는 {b}",
	["{a}, and others"] = "{a} 등",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "주거 {n}명",
	["work {n}"] = "일자리 {n}명",
	["food {n}"] = "식품 {n}명",
	["health care {n}"] = "의료 {n}명",
	["safety {n}"] = "치안 {n}명",
	["This year's first count is made at the end of the month."] = "올해 첫 집계는 이달 말에 합니다.",
	["The count begins next month."] = "집계는 다음 달에 시작합니다.",
	["No record at present."] = "현재 기록이 없습니다.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "전체 {all}명 가운데 {n}명이 집이나 일자리가 없거나 식품, 의료, 치안 여건이 나빠 도움이 필요한 것으로 기록되어 있습니다.",
	["No one on the island is recorded in need."] = "섬에는 도움이 필요한 것으로 기록된 사람이 없습니다.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "모든 사람을 한 달에 한 번 확인하며, 식품, 의료, 치안은 본인의 만족도가 게임에서 수치가 빨갛게 바뀌는 기준인 {line} 미만이면 부실로 기록합니다.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "항목을 클릭하면 수치의 근거가 된 기록을 볼 수 있고, 칸에 체크하면 그래프에 표시됩니다.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "{n}명이 집 없는 사람으로 기록되어 있는데, 거처가 아예 없거나 판잣집에 사는 경우입니다.",
	["{n} {n:person is|people are} recorded without work."] = "{n}명이 일자리가 없는 것으로 기록되어 있습니다.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n}명은 본인의 식품 만족도가 {line} 미만이어서 식생활이 부실한 것으로 기록되어 있습니다.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n}명은 본인의 의료 만족도가 {line} 미만이어서 좋은 의료를 받지 못하는 것으로 기록되어 있습니다.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n}명은 본인의 치안 만족도가 {line} 미만이어서 안전하지 않은 것으로 기록되어 있습니다.",
	["No one is recorded without a home."] = "집이 없는 것으로 기록된 사람은 없습니다.",
	["No one is recorded without work."] = "일자리가 없는 것으로 기록된 사람은 없습니다.",
	["No one is recorded poorly fed."] = "식생활이 부실한 것으로 기록된 사람은 없습니다.",
	["No one is recorded without good health care."] = "좋은 의료를 받지 못하는 것으로 기록된 사람은 없습니다.",
	["No one is recorded unsafe."] = "안전하지 않은 것으로 기록된 사람은 없습니다.",
	["The longest wait on record is {months} {months:month|months}."] = "기록상 가장 긴 대기 기간은 {months}개월입니다.",
	["The longest wait on record is {years} {years:year|years}."] = "기록상 가장 긴 대기 기간은 {years}년입니다.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "기록상 가장 긴 대기 기간은 {years}년 {months}개월입니다.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "올해 {helped}명이 도움을 받았고, {new}명이 새로 어려움에 놓였으며, 도움을 받았던 사람 중 {back}명이 다시 어려워졌습니다.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n}명은 학교에 다니거나 은퇴했거나 출산을 앞두고 있어 더는 일자리를 찾지 않습니다.",
	["{n} {n:person|people} turned to crime."] = "{n}명이 범죄에 나섰습니다.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "도움을 기다리던 중에 {died}명이 사망하고 {left}명이 섬을 떠났습니다.",
	["The homes on the island have room for {n} more {n:family|families}."] = "섬의 주택에는 {n}가구가 더 들어갈 자리가 있습니다.",
	["No home on the island has room for another family."] = "섬에는 가구를 더 받을 수 있는 주택이 없습니다.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "집 없는 성인은 모두 입주할 수 있는 집 가운데 적어도 한 곳에 들어갈 만큼 벌고 있습니다.",
	["The one adult without a home earns too little to be admitted to any open home."] = "집 없는 성인 1명은 소득이 너무 적어 입주할 수 있는 어느 집에도 들어가지 못합니다.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "집 없는 성인 {adults}명 가운데 입주할 수 있는 집에 들어갈 만큼 버는 사람은 한 명도 없습니다.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "집 없는 성인 {adults}명 가운데 {n}명은 소득이 너무 적어 입주할 수 있는 어느 집에도 들어가지 못합니다.",
	["This is because a household's pay must be three times the rent."] = "가구 소득이 집세의 세 배는 되어야 하기 때문입니다.",
	["People moved into these homes this year: {list}."] = "올해 사람들이 입주한 집: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n}명은 올해 섬에서 태어났거나 섬에 들어왔습니다.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "연감의 '부랑자' 수치는 현재 {n}명인데, 이 항목은 한 사람씩 모두 세지만 연감은 가구당 한 명만 세기 때문입니다.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "현재 빈 일자리는 {n}개이며, 이 가운데 {plain}개는 학력이 필요 없습니다.",
	["No job on the island is open."] = "섬에 빈 일자리가 없습니다.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "올해 일자리 {made}개가 생기고 {lost}개가 사라졌습니다.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n}명은 범죄로 생계를 이어 가고 있어 일자리 없는 사람에 포함하지 않습니다.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "지난 12개월 동안 사람들이 거른 끼니는 {n}끼입니다.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "같은 기간에 식량 부족이 영향을 미친 사망은 {n}건입니다.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "지난 12개월 동안 부실한 의료가 영향을 미친 사망은 {n}건입니다.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n}명은 치안 수치가 {line} 미만인 곳에 집이 있습니다.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "지난 12개월 동안 범죄자의 총에 맞아 숨진 사람은 {n}명입니다.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "'도움받은 사람'은 지난달에는 어려움이 있었으나 이번 달에는 벗어난 사람을 기록합니다.",
	["Back in Need records each person who was helped and is in the same need again."] = "'다시 어려워진 사람'은 도움을 받았다가 같은 어려움을 다시 겪는 사람을 기록합니다.",
	["In the last twelve months it was {n} {n:person|people}."] = "지난 12개월 동안에는 {n}명이었습니다.",
	["This year it is {n} {n:person|people} so far."] = "올해는 지금까지 {n}명입니다.",
	["By need: {list}."] = "분야별: {list}.",
	["Last year it was {n} {n:person|people}."] = "지난해에는 {n}명이었습니다.",
	["People stay on record after they are helped."] = "도움을 받은 뒤에도 기록은 남습니다.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "도움받은 사람은 12개월 동안 확인하며, 그동안 같은 어려움이 다시 생기지 않으면 도움이 유지된 것으로 봅니다.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "올해 집계에서 도움의 효과가 1년 내내 이어진 사람은 {all}명 가운데 {n}명{share}입니다.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "도움의 효과가 1년 내내 이어진 사람은 {all}명 가운데 {n}명{share}입니다.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "올해는 아직 12개월이 다 지난 사람이 없고, 그 전에 다시 어려워진 사람도 없습니다.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n}명은 1년이 되기 전에 다시 어려워졌으며, 평균 {months}개월 만이었습니다.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "지난해 집계에서 도움의 효과가 1년 내내 이어진 사람은 {all}명 가운데 {n}명{share}이었습니다.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "'미해결 이주·사망'은 어려움이 해결되지 않은 채 사망하거나 섬을 떠난 사람을 기록합니다.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "지난 12개월 동안 {died}명이 사망하고 {left}명이 섬을 떠났습니다.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "올해 {died}명이 사망하고 {left}명이 섬을 떠났습니다.",
	["Those who died were in need of: {list}."] = "사망한 사람들이 겪던 어려움: {list}.",
	["Those who left were in need of: {list}."] = "섬을 떠난 사람들이 겪던 어려움: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "지난해에는 {died}명이 사망하고 {left}명이 섬을 떠났습니다.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "직장이 문을 열거나 정원을 늘리면 일자리가 생긴 것으로, 문을 닫거나 정원을 줄이면 사라진 것으로 셉니다. 직장은 한 달에 한 번 확인합니다.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "지난 12개월 동안 일자리 {made}개가 생기고 {lost}개가 사라졌으며, {found}명이 일자리를 구하고 {crime}명이 범죄에 나섰습니다.",
	["Jobs were created at: {list}."] = "일자리가 생긴 곳: {list}.",
	["Jobs were lost at: {list}."] = "일자리가 사라진 곳: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "지난해에는 일자리 {made}개가 생기고 {lost}개가 사라졌습니다.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "올해 {found}명이 일자리를 구하고 {crime}명이 범죄에 나섰으며, 현재 일자리가 없는 사람은 {n}명입니다.",
	["People are counted by the ground their home stands on."] = "사람은 집이 서 있는 땅을 기준으로 셉니다.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "범죄 다발 지역: {n}명{share}이 이곳에 집이 있습니다.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "중간 지역: {n}명{share}이 이곳에 집이 있습니다.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "비교적 안전한 지역: {n}명{share}이 이곳에 집이 있습니다.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "오염 지역: {n}명{share}이 이곳에 집이 있습니다.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "이 가운데 아동은 {children}명, 성인은 {adults}명, 은퇴자는 {retired}명입니다.",
	["The average pay is ${pay}."] = "평균 임금은 ${pay}입니다.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "임금 하위 3분의 1에 드는 근로자 중 {low_crime}%는 범죄 다발 지역에, {low_safe}%는 비교적 안전한 지역에 살고 있으며, 상위 3분의 1에서는 각각 {top_crime}%와 {top_safe}%입니다.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n}명{share}은 게임의 치안 수치가 {line} 미만인 곳에 집이 있습니다.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n}명{share}은 게임의 치안 수치가 {line}에서 {top} 사이인 곳에 집이 있습니다.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n}명{share}은 게임의 치안 수치가 {line} 이상인 곳에 집이 있습니다.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n}명{share}은 게임의 공해 수치가 {line} 이상인 곳에 집이 있습니다.",
	["No one has a home where the game's number for safety is under {line}."] = "게임의 치안 수치가 {line} 미만인 곳에 집이 있는 사람은 없습니다.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "게임의 치안 수치가 {line}에서 {top} 사이인 곳에 집이 있는 사람은 없습니다.",
	["No one has a home where the game's number for safety is {line} or more."] = "게임의 치안 수치가 {line} 이상인 곳에 집이 있는 사람은 없습니다.",
	["No one has a home where the game's number for pollution is {line} or more."] = "게임의 공해 수치가 {line} 이상인 곳에 집이 있는 사람은 없습니다.",
	["On the whole island it is ${pay}."] = "섬 전체로는 ${pay}입니다.",
	["People by kind of home: {list}."] = "주택 종류별 거주자: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "임금 하위 3분의 1에 드는 근로자 중 {low}%가 이곳에 살고 있으며, 상위 3분의 1에서는 {top}%입니다.",
	["In an average month last year it was {n} {n:person|people}."] = "지난해에는 한 달 평균 {n}명이었습니다.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "'수감 현황'은 교도소, 지하 감옥, 강제 노동 수용소에 있는 사람을 기록하며, 어려움으로도 도움으로도 세지 않습니다.",
	["No one is in prison at present."] = "현재 수감된 사람은 없습니다.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "전체 {all}명 가운데 {n}명{share}이 현재 수감되어 있으며, 범죄 때문인 사람이 {crime}명, 다른 사유인 사람이 {other}명입니다.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n}명은 체포되어 이송 중입니다.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "지난 12개월 동안 {n}명이 수감되고 {released}명이 석방되었습니다. 수감된 사람 가운데 {again}명은 전에도 수감된 적이 있습니다.",
	["{n} {n:child has|children have} a parent in prison."] = "부모가 수감 중인 아이는 {n}명입니다.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "간수가 근무하는 수감 자리는 {n}개이며, 이 가운데 {taken}개가 차 있습니다.",
	["The term for a person sent there today is: {list}."] = "오늘 수감되는 사람의 형기: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "올해 수감 중에 사망한 사람은 {n}명입니다.",
	["{name} {years} {years:year|years}"] = "{name} {years}년",
	["{name} ({mode}) {years} {years:year|years}"] = "{name}({mode}) {years}년",
	["{name} for life"] = "{name} 종신",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "범죄는 일자리를 구하지 못한 사람이 생계로 삼는 일이므로 하나의 직업으로 기록합니다. 일자리와는 따로 세며, 도움으로 치지 않습니다.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "현재 {n}명이 범죄로 생계를 이어 가고 있습니다. 지난 12개월 동안 {turned}명이 범죄에 나섰고 {found}명이 일자리를 구했습니다.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "현재 빈 일자리는 {n}개이며, 이 가운데 {plain}개는 학력이 필요 없습니다.",
	["{n} {n:person is|people are} without work."] = "{n}명이 일자리가 없습니다.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "이들이 그 전 12개월 동안 겪은 어려움을 다른 모든 성인과 비교하면 다음과 같습니다:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "범죄에 나서기 전 이들이 일자리 없이 지낸 기간은 평균 {months}개월이었습니다.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "범죄에 나서기 전 이들이 일자리 없이 지낸 기간은 평균 {years}년이었습니다.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "범죄에 나서기 전 이들이 일자리 없이 지낸 기간은 평균 {years}년 {months}개월이었습니다.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "집 없음: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "일자리 없음: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "식생활 부실: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "의료 부실: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "치안 불안: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "두 가지 이상: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "학력 없음: {all}명 중 {n}명{share}, 다른 성인은 {others}%.",
	["Fewer than {n} people are on record, which is too few to compare."] = "기록된 사람이 {n}명 미만이어서 비교하기에는 너무 적습니다.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "현재 수감자는 이 기록이 시작되기 전에 들어왔기 때문에 수감 전 1년은 알 수 없습니다.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "수감자가 범죄에 나서기 전 12개월 동안, 다른 사유로 체포된 경우에는 수감 전 12개월 동안 한 번이라도 겪은 어려움입니다. 다른 모든 성인은 최근 12개월을 기준으로 셉니다.",
	["This is on record for {n} of {all}."] = "{all}명 가운데 {n}명에 대해 이 기록이 있습니다.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "일자리가 없는 사람만 범죄에 나서므로, 범죄로 체포된 사람은 '일자리 없음'이 높게 나옵니다.",
	["A difference does not prove a cause."] = "차이가 있다고 해서 원인이 증명되는 것은 아닙니다.",
	["No one has been released since this record began."] = "이 기록이 시작된 뒤로 석방된 사람은 없습니다.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "석방된 사람 가운데 {n}명이 현재 섬에 살고 있습니다.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{all}명 중 {n}명{share}은 일자리가 있거나 은퇴했습니다.",
	["{n} of {all}{share} {n:has|have} a home."] = "{all}명 중 {n}명{share}은 집이 있습니다.",
	["{n} of {all}{share} {n:has|have} both."] = "{all}명 중 {n}명{share}은 두 가지를 모두 갖췄습니다.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "두 번 이상 수감된 사람은 {n}명입니다.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "올해 {n}명이 도움을 받았습니다({list}).",
	["No one is recorded {list}."] = "다음에 해당하는 것으로 기록된 사람은 없습니다: {list}.",
	["without a home"] = "집 없음",
	["without work"] = "일자리 없음",
	["poorly fed"] = "식생활 부실",
	["without good health care"] = "의료 부실",
	["unsafe"] = "치안 불안",
	["No one who was helped has returned to need this year."] = "도움을 받은 사람 가운데 올해 다시 어려워진 사람은 없습니다.",
	["No one died or left the island while in need this year."] = "올해 어려움 속에서 사망하거나 섬을 떠난 사람은 없습니다.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "학력이 필요 없는 빈 일자리는 {n}개입니다.",
	["Nothing to report yet."] = "아직 보고할 내용이 없습니다.",
	["These numbers are up since last year: {list}."] = "지난해보다 늘어난 수치: {list}.",
	["These numbers are down since last year: {list}."] = "지난해보다 줄어든 수치: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "현재 도움이 필요한 사람은 {now}명으로, 지난해 {last}명에서 줄었습니다.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "현재 도움이 필요한 사람은 {now}명으로, 지난해 {last}명에서 늘었습니다.",
	["without a home {now} (from {last})"] = "집 없음 {now}명(지난해 {last}명)",
	["without work {now} (from {last})"] = "일자리 없음 {now}명(지난해 {last}명)",
	["poorly fed {now} (from {last})"] = "식생활 부실 {now}명(지난해 {last}명)",
	["without good health care {now} (from {last})"] = "의료 부실 {now}명(지난해 {last}명)",
	["unsafe {now} (from {last})"] = "치안 불안 {now}명(지난해 {last}명)",
	["living in high-crime areas {now} (from {last})"] = "범죄 다발 지역 거주 {now}명(지난해 {last}명)",
	["living in polluted areas {now} (from {last})"] = "오염 지역 거주 {now}명(지난해 {last}명)",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "주거: {n}명이 집이 없는데, 주택에는 {rooms}가구가 더 들어갈 자리가 있습니다.",
	["Housing: {n} {n:person is|people are} without a home."] = "주거: {n}명이 집이 없습니다.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "일자리: {n}명이 일자리가 없는데, 빈 일자리 {jobs}개에는 학력이 필요합니다.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "일자리: {n}명이 일자리가 없는데, 학력이 필요 없는 빈 일자리가 {jobs}개 있습니다.",
	["Work: {n} {n:person is|people are} without work."] = "일자리: {n}명이 일자리가 없습니다.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "의료: {n}명{share}이 좋은 의료를 받지 못합니다.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "식품: {n}명{share}이 제대로 먹지 못합니다.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "식량 부족이 영향을 미친 사망은 {n}건입니다.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "치안: {n}명{share}이 안전하지 않습니다.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "다시 어려움: 도움을 받았던 사람 가운데 {n}명이 올해 다시 어려워졌습니다({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "미해결 이주·사망: 올해 {died}명이 사망했습니다.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "미해결 이주·사망: 올해 {left}명이 섬을 떠났습니다.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "미해결 이주·사망: 올해 {died}명이 사망하고 {left}명이 섬을 떠났습니다.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "그곳의 평균 임금은 ${pay}이고, 섬 전체로는 ${all}입니다.",
	["Longest wait on record: {list}."] = "기록상 가장 긴 대기 기간: {list}.",
	["Longest waits on record: {list}."] = "기록상 가장 긴 대기 기간: {list}.",
	["without a home for {months} {months:month|months}"] = "집 없음 {months}개월",
	["without a home for {years} {years:year|years}"] = "집 없음 {years}년",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "집 없음 {years}년 {months}개월",
	["without work for {months} {months:month|months}"] = "일자리 없음 {months}개월",
	["without work for {years} {years:year|years}"] = "일자리 없음 {years}년",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "일자리 없음 {years}년 {months}개월",
	["poorly fed for {months} {months:month|months}"] = "식생활 부실 {months}개월",
	["poorly fed for {years} {years:year|years}"] = "식생활 부실 {years}년",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "식생활 부실 {years}년 {months}개월",
	["without good health care for {months} {months:month|months}"] = "의료 부실 {months}개월",
	["without good health care for {years} {years:year|years}"] = "의료 부실 {years}년",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "의료 부실 {years}년 {months}개월",
	["unsafe for {months} {months:month|months}"] = "치안 불안 {months}개월",
	["unsafe for {years} {years:year|years}"] = "치안 불안 {years}년",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "치안 불안 {years}년 {months}개월",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "자유: {n}명{share}이 자신이 누리는 자유에 만족합니다.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "자유: {n}명{share}이 자신이 누리는 자유에 불만이 있습니다.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "오락: {n}명{share}이 오락에 만족합니다.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "오락: {n}명{share}이 오락에 불만이 있습니다.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "종교: {n}명{share}이 종교 생활에 만족합니다.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "종교: {n}명{share}이 종교 생활에 불만이 있습니다.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "근무: {n}명{share}이 자기 일에 만족합니다.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "근무: {n}명{share}이 자기 일에 불만이 있습니다.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "환경: {n}명{share}이 주변 환경에 만족합니다.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "환경: {n}명{share}이 주변 환경에 불만이 있습니다.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "존경심: {n}명{share}이 각하께 만족합니다.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "존경심: {n}명{share}이 각하께 불만이 있습니다.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "사치품: {n}명{share}이 사치품에 만족합니다.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "사치품: {n}명{share}이 사치품에 불만이 있습니다.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "지난 12개월 동안 {n}명이 사살되었습니다.",
	["No working building offers any."] = "운영 중인 건물 가운데 오락을 제공하는 곳이 없습니다.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "이 가운데 {n}명은 벌이가 가장 싼 입장료인 ${price}에도 못 미칩니다.",
	["No working church is open."] = "운영 중인 교회가 없습니다.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "주거 환경: 집이 있는 사람 가운데 {n}명{share}이 자기 집에 불만이 있습니다.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "지난 12개월 동안 시위가 {n}건 있었습니다.",
	["No unmet need is on record."] = "기록된 미충족 항목이 없습니다.",
	["People"] = "사람들",
	["A few people"] = "몇몇 사람들",
	["Some people"] = "일부 사람들",
	["Many people"] = "많은 사람들",
	["Most people"] = "대부분의 사람들",
	["Nearly all people"] = "거의 모든 사람들",
	["All people"] = "모든 사람들",
	["{who} are afraid of the police."] = "{who}이 경찰을 두려워합니다.",
	["{who} are afraid of the government."] = "{who}이 정부를 두려워합니다.",
	["{who} are afraid to speak freely."] = "{who}이 자유롭게 말하기를 두려워합니다.",
	["{who} are protesting for their liberty."] = "{who}이 자유를 요구하며 시위하고 있습니다.",
	["{who} are protesting in the streets."] = "{who}이 거리에서 시위를 벌이고 있습니다.",
	["{who} do not feel free."] = "{who}이 자유롭지 않다고 느낍니다.",
	["{who} feel they have too little liberty."] = "{who}이 자유가 너무 적다고 느낍니다.",
	["{who} are afraid to speak their minds."] = "{who}이 속마음을 털어놓기를 두려워합니다.",
	["{who} watch what they say."] = "{who}이 말조심을 하며 지냅니다.",
	["{who} are starving."] = "{who}이 굶주리고 있습니다.",
	["{who} are dying of hunger."] = "{who}이 굶어 죽어 가고 있습니다.",
	["{who} work and still go hungry."] = "{who}이 일을 하면서도 배를 곯고 있습니다.",
	["{who} have work and not enough food."] = "{who}은 일자리가 있어도 먹을 것이 모자랍니다.",
	["{who} are not getting enough food."] = "{who}이 충분히 먹지 못하고 있습니다.",
	["{who} are poorly fed."] = "{who}의 식생활이 부실합니다.",
	["{who} are going hungry."] = "{who}이 허기진 채 지냅니다.",
	["{who} are being left hungry."] = "{who}이 굶주린 채 방치되어 있습니다.",
	["{who} cannot afford fun."] = "{who}은 즐길 거리에 쓸 돈이 없습니다.",
	["{who} cannot afford a night out."] = "{who}은 밤 나들이를 할 형편이 못 됩니다.",
	["{who} earn too little to get in anywhere fun."] = "{who}은 벌이가 적어 어느 오락시설에도 들어가지 못합니다.",
	["{who} have nowhere to go for fun."] = "{who}은 놀러 갈 곳이 없습니다.",
	["{who} have nothing to do after work."] = "{who}은 일을 마친 뒤에 할 거리가 없습니다.",
	["{who} are unhappy with the entertainment."] = "{who}이 오락에 불만이 있습니다.",
	["{who} are not having much fun."] = "{who}은 즐거운 일이 별로 없습니다.",
	["{who} are bored."] = "{who}이 지루해하고 있습니다.",
	["{who} are not having any fun."] = "{who}은 즐거운 일이 전혀 없습니다.",
	["{who} have neither work nor a home."] = "{who}은 일자리도 집도 없습니다.",
	["{who} are out of work and out of doors."] = "{who}이 일자리 없이 길에서 지냅니다.",
	["{who} work and still have no home."] = "{who}이 일을 하면서도 집을 얻지 못하고 있습니다.",
	["{who} have a job and no home."] = "{who}은 직장은 있지만 집이 없습니다.",
	["{who} cannot afford the rent."] = "{who}이 집세를 감당하지 못합니다.",
	["{who} earn too little for the homes that stand empty."] = "{who}은 빈집에 들어가기에는 벌이가 모자랍니다.",
	["{who} are kept out of empty homes by the rent."] = "{who}이 집세에 막혀 빈집에 들어가지 못합니다.",
	["{who} have nowhere to live."] = "{who}은 살 곳이 없습니다.",
	["{who} have no home to go to."] = "{who}은 돌아갈 집이 없습니다.",
	["{who} are being left without a roof."] = "{who}이 지붕 하나 없이 방치되어 있습니다.",
	["{who} are without a home."] = "{who}은 집이 없습니다.",
	["{who} are living in shacks or in the open."] = "{who}이 판잣집이나 한데에서 살고 있습니다.",
	["{who} are unhappy with their homes."] = "{who}이 자기 집에 불만이 있습니다.",
	["{who} live in poor housing."] = "{who}이 열악한 집에서 살고 있습니다.",
	["{who} cannot find work."] = "{who}이 일자리를 구하지 못하고 있습니다.",
	["{who} have no work to go to."] = "{who}은 출근할 일터가 없습니다.",
	["{who} lack the schooling for the open jobs."] = "{who}은 빈 일자리에 필요한 학력이 없습니다.",
	["{who} are out of work while jobs wait for the schooled."] = "학력을 갖춘 사람을 기다리는 일자리는 있는데 {who}은 일이 없습니다.",
	["{who} are out of work."] = "{who}이 실업 상태입니다.",
	["{who} are without work."] = "{who}은 일자리가 없습니다.",
	["{who} have been left without work."] = "{who}이 일자리를 잃은 채 지내고 있습니다.",
	["{who} are unhappy at work."] = "{who}이 직장 생활에 불만이 있습니다.",
	["{who} dislike their jobs."] = "{who}이 자기 일을 싫어합니다.",
	["{who} are dying for want of a doctor."] = "{who}이 의사가 없어 죽어 가고 있습니다.",
	["{who} are dying of what a doctor could treat."] = "{who}이 의사라면 고칠 수 있는 병으로 죽어 가고 있습니다.",
	["{who} have no doctor to go to."] = "{who}은 찾아갈 의사가 없습니다.",
	["{who} have no clinic to go to."] = "{who}은 찾아갈 진료소가 없습니다.",
	["{who} are without good health care."] = "{who}이 좋은 의료를 받지 못하고 있습니다.",
	["{who} cannot get good health care."] = "{who}은 좋은 의료를 받을 길이 없습니다.",
	["{who} are waiting for a doctor."] = "{who}이 의사를 기다리고 있습니다.",
	["{who} are left to get well on their own."] = "{who}은 혼자 힘으로 병을 이겨 내야 합니다.",
	["{who} are being shot dead by criminals."] = "{who}이 범죄자의 총에 맞아 숨지고 있습니다.",
	["{who} are dying in robberies."] = "{who}이 강도 사건으로 목숨을 잃고 있습니다.",
	["{who} do not feel safe from crime."] = "{who}이 범죄로부터 안전하지 않다고 느낍니다.",
	["{who} worry about crime."] = "{who}이 범죄를 걱정합니다.",
	["{who} are afraid of crime."] = "{who}이 범죄를 두려워합니다.",
	["{who} live in fear of crime."] = "{who}이 범죄의 공포 속에서 살고 있습니다.",
	["{who} live where crime is high."] = "{who}이 범죄가 많은 곳에서 살고 있습니다.",
	["{who} have their homes in high-crime areas."] = "{who}의 집이 범죄 다발 지역에 있습니다.",
	["{who} have no church to go to."] = "{who}은 다닐 교회가 없습니다.",
	["{who} have nowhere to pray."] = "{who}은 기도할 곳이 없습니다.",
	["{who} are unhappy with the churches."] = "{who}이 교회에 불만이 있습니다.",
	["{who} want more from their churches."] = "{who}이 교회에 더 많은 것을 바랍니다.",
	["{who} are unhappy with their surroundings."] = "{who}이 주변 환경에 불만이 있습니다.",
	["{who} are unhappy with the state of the island."] = "{who}이 섬의 형편에 불만이 있습니다.",
	["{who} live in dirty surroundings."] = "{who}이 지저분한 환경에서 살고 있습니다.",
	["{who} live in polluted areas."] = "{who}이 오염 지역에서 살고 있습니다.",
	["{who} have pollution at the door."] = "{who}의 집 앞까지 공해가 닥쳐 있습니다.",
	["{who} breathe bad air at home."] = "{who}이 집에서도 나쁜 공기를 마시고 있습니다.",
	["{who} have little respect for El Presidente."] = "{who}이 각하를 별로 존경하지 않습니다.",
	["{who} do not trust El Presidente."] = "{who}이 각하를 믿지 못합니다.",
	["{who} go without small luxuries."] = "{who}은 작은 사치도 누리지 못합니다.",
	["{who} cannot buy anything nice."] = "{who}은 좋은 물건을 살 형편이 못 됩니다.",
	["{who} are dying while they wait."] = "{who}이 도움을 기다리다 죽어 가고 있습니다.",
	["{who} are dying still in need."] = "{who}이 어려움을 벗어나지 못한 채 죽어 가고 있습니다.",
	["{who} are leaving the island still in need."] = "{who}이 어려움을 벗어나지 못한 채 섬을 떠나고 있습니다.",
	["{who} are giving up and leaving."] = "{who}이 견디다 못해 섬을 떠나고 있습니다.",
	["{who} are back in need after being helped."] = "{who}이 도움을 받고도 다시 어려워졌습니다.",
	["{who} are slipping back into need."] = "{who}이 다시 어려움에 빠지고 있습니다.",
	["People have fewer jobs to choose from."] = "사람들이 고를 수 있는 일자리가 줄었습니다.",
	["People are seeing jobs disappear."] = "사람들 주변에서 일자리가 사라지고 있습니다.",
	["{who} were helped and are back in need within the year."] = "{who}이 도움을 받았지만 1년 안에 다시 어려워졌습니다.",
	["{who} did not stay helped for a year."] = "{who}은 도움의 효과가 1년을 가지 못했습니다.",
	["People have been waiting for years."] = "사람들이 몇 년째 기다리고 있습니다.",
	["People have waited years for help."] = "사람들이 여러 해 동안 도움을 기다려 왔습니다.",
	["People have been waiting for more than a year."] = "사람들이 1년 넘게 기다리고 있습니다.",
	["People have waited more than a year for help."] = "사람들이 1년 넘게 도움을 기다려 왔습니다.",
	["People are in need in greater numbers than last year."] = "도움이 필요한 사람이 지난해보다 많아졌습니다.",
	["People are worse off than last year."] = "사람들의 형편이 지난해보다 나빠졌습니다.",
	["People are falling into need fast."] = "사람들이 빠르게 어려움에 빠지고 있습니다.",
	["People are all out of need."] = "모든 사람이 어려움에서 벗어났습니다.",
	["People have what they need, every one of them."] = "필요한 것을 갖추지 못한 사람이 한 명도 없습니다.",
	["{who} are moving into homes."] = "{who}이 새집에 들어가고 있습니다.",
	["{who} are finding homes."] = "{who}이 살 집을 얻고 있습니다.",
	["{who} are finding work."] = "{who}이 일자리를 얻고 있습니다.",
	["{who} are getting jobs."] = "{who}이 취업하고 있습니다.",
	["{who} are eating better."] = "{who}이 전보다 잘 먹게 되었습니다.",
	["{who} are getting enough food again."] = "{who}이 다시 충분히 먹게 되었습니다.",
	["{who} are getting health care."] = "{who}이 의료 혜택을 받고 있습니다.",
	["{who} are getting to a doctor."] = "{who}이 의사의 진료를 받게 되었습니다.",
	["{who} are safer from crime."] = "{who}이 범죄로부터 더 안전해졌습니다.",
	["{who} feel safer."] = "{who}이 전보다 안전하다고 느낍니다.",
	["{who} were helped a year ago and are still out of need."] = "{who}이 1년 전에 도움을 받은 뒤 지금도 어려움 없이 지냅니다.",
	["{who} have been out of need for a whole year."] = "{who}이 1년 내내 어려움 없이 지냈습니다.",
	["{who} have more jobs to choose from."] = "{who}에게 고를 수 있는 일자리가 늘었습니다.",
	["{who} are seeing new jobs open."] = "{who} 앞에 새 일자리가 열리고 있습니다.",
	["{who} live where crime is low."] = "{who}이 범죄가 적은 곳에서 살고 있습니다.",
	["{who} have their homes in safer areas."] = "{who}의 집이 비교적 안전한 지역에 있습니다.",
	["People are staying out of need."] = "사람들이 어려움 없이 지내고 있습니다.",
	["People are not slipping back."] = "사람들이 다시 어려움에 빠지지 않고 있습니다.",
	["People are in need in smaller numbers than last year."] = "도움이 필요한 사람이 지난해보다 줄었습니다.",
	["People are better off than last year."] = "사람들의 형편이 지난해보다 나아졌습니다.",
	["People all have a home."] = "모든 사람에게 집이 있습니다.",
	["People all have work."] = "모든 사람에게 일자리가 있습니다.",
	["People all have enough to eat."] = "모든 사람이 충분히 먹고 있습니다.",
	["People all have good health care."] = "모든 사람이 좋은 의료를 받고 있습니다.",
	["People all feel safe enough."] = "모든 사람이 충분히 안전하다고 느낍니다.",
	["{who} are happy with the entertainment."] = "{who}이 오락에 만족합니다.",
	["{who} are having fun."] = "{who}이 재미있게 지내고 있습니다.",
	["{who} are enjoying themselves."] = "{who}이 즐거운 시간을 보내고 있습니다.",
	["{who} are happy with their liberty."] = "{who}이 자신이 누리는 자유에 만족합니다.",
	["{who} feel free."] = "{who}이 자유롭다고 느낍니다.",
	["{who} speak their minds."] = "{who}이 하고 싶은 말을 하며 지냅니다.",
	["{who} are happy at work."] = "{who}이 직장에서 즐겁게 일합니다.",
	["{who} like their jobs."] = "{who}이 자기 일을 좋아합니다.",
	["{who} are happy with their homes."] = "{who}이 자기 집에 만족합니다.",
	["{who} like their homes."] = "{who}이 자기 집을 좋아합니다.",
	["{who} are happy with their churches."] = "{who}이 교회에 만족합니다.",
	["{who} are happy with their surroundings."] = "{who}이 주변 환경에 만족합니다.",
	["{who} live on a clean island."] = "{who}이 깨끗한 섬에서 살고 있습니다.",
	["{who} respect El Presidente."] = "{who}이 각하를 존경합니다.",
	["{who} trust El Presidente."] = "{who}이 각하를 믿습니다.",
}
WORDS["polish"] = {
	["People in Need"] = "Ludzie w potrzebie",
	["Without a Home"] = "Bez domu",
	["Without Work"] = "Bez pracy",
	["Poor Food"] = "Złe jedzenie",
	["Poor Health Care"] = "Zła opieka zdrowotna",
	["Unsafe"] = "Brak bezpieczeństwa",
	["People Helped (12 Months)"] = "Otrzymali pomoc (12 mies.)",
	["Back in Need (12 Months)"] = "Znów w potrzebie (12 mies.)",
	["Left or Died in Need (12 Months)"] = "Wyjazdy i zgony (12 mies.)",
	["Report on Needs Met"] = "Raport: co zapewniono",
	["Report on Needs Unmet"] = "Raport: czego brakuje",
	["Where People Live"] = "Gdzie ludzie mieszkają",
	["Help That Lasted a Year"] = "Pomoc na cały rok",
	["Incarceration"] = "Więziennictwo",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "W groźnych okolicach",
	["In Areas Between"] = "W okolicach pośrednich",
	["In Safer Areas"] = "W spokojniejszych okolicach",
	["No Home at All"] = "Bez żadnego domu",
	["In Polluted Areas"] = "W brudnych okolicach",
	["Who Lives Where"] = "Kto gdzie mieszka",
	["People in Prison"] = "Osoby w więzieniu",
	["Turned to Crime (12 Months)"] = "Nowi przestępcy (12 mies.)",
	["Sent to Prison (12 Months)"] = "Uwięzieni (12 mies.)",
	["Had Been There Before (12 Months)"] = "Uwięzieni ponownie (12 mies.)",
	["Released (12 Months)"] = "Wypuszczeni (12 mies.)",
	["The Year Before Prison"] = "Rok przed więzieniem",
	["After Prison"] = "Po więzieniu",
	["Jobs Created (12 Months)"] = "Nowe etaty (12 mies.)",
	["Jobs Lost (12 Months)"] = "Utracone etaty (12 mies.)",
	["Found Work (12 Months)"] = "Znaleźli pracę (12 mies.)",
	["People Helped"] = "Otrzymali pomoc",
	["Back in Need"] = "Znów w potrzebie",
	["Left or Died in Need"] = "Wyjechali lub zmarli w potrzebie",
	["Jobs Created and Lost"] = "Nowe i utracone miejsca pracy",
	["Turned to Crime"] = "Nowi przestępcy",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} ani {b}",
	["{a}, and others"] = "{a} i inne",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "dom {n}",
	["work {n}"] = "praca {n}",
	["food {n}"] = "jedzenie {n}",
	["health care {n}"] = "opieka zdrowotna {n}",
	["safety {n}"] = "bezpieczeństwo {n}",
	["This year's first count is made at the end of the month."] = "Pierwsze w tym roku liczenie odbędzie się pod koniec miesiąca.",
	["The count begins next month."] = "Liczenie zacznie się w przyszłym miesiącu.",
	["No record at present."] = "Obecnie brak wpisów.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "W potrzebie {n:jest|są|jest} {n} z {all} {all:osoby|osób|osób}, ponieważ {n:brakuje jej|brakuje im|brakuje im} domu albo pracy lub źle jest z {n:jej|ich|ich} jedzeniem, opieką zdrowotną czy bezpieczeństwem.",
	["No one on the island is recorded in need."] = "Nikogo na wyspie nie zapisano jako osoby w potrzebie.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "Każdą osobę sprawdza się raz w miesiącu, a jedzenie, opiekę zdrowotną i bezpieczeństwo uznaje się za złe, gdy jej własne zadowolenie jest niższe niż {line}, czyli tam, gdzie liczby w grze robią się czerwone.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Kliknij wiersz, aby zobaczyć, co kryje się za jego liczbą, lub zaznacz pole, aby narysować go na wykresie.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "Bez domu {n:jest|są|jest} {n} {n:osoba, która nie ma|osoby, które nie mają|osób, które nie mają} gdzie mieszkać albo {n:mieszka|mieszkają|mieszkają} w szałasie.",
	["{n} {n:person is|people are} recorded without work."] = "Bez pracy {n:jest|są|jest} {n} {n:osoba|osoby|osób}.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n} {n:osoba jest źle odżywiona|osoby są źle odżywione|osób jest źle odżywionych}, ponieważ {n:jej|ich|ich} własne zadowolenie z jedzenia jest niższe niż {line}.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n} {n:osoba nie ma|osoby nie mają|osób nie ma} dobrej opieki zdrowotnej, ponieważ {n:jej|ich|ich} własne zadowolenie z niej jest niższe niż {line}.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n} {n:osoba nie czuje|osoby nie czują|osób nie czuje} się bezpiecznie, ponieważ {n:jej|ich|ich} własne zadowolenie z ochrony przed przestępczością jest niższe niż {line}.",
	["No one is recorded without a home."] = "Nikomu nie brakuje domu.",
	["No one is recorded without work."] = "Nikomu nie brakuje pracy.",
	["No one is recorded poorly fed."] = "Nikt nie jest źle odżywiony.",
	["No one is recorded without good health care."] = "Nikomu nie brakuje dobrej opieki zdrowotnej.",
	["No one is recorded unsafe."] = "Nikomu nie brakuje poczucia bezpieczeństwa.",
	["The longest wait on record is {months} {months:month|months}."] = "Najdłuższe zapisane czekanie to {months} {months:miesiąc|miesiące|miesięcy}.",
	["The longest wait on record is {years} {years:year|years}."] = "Najdłuższe zapisane czekanie to {years} {years:rok|lata|lat}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "Najdłuższe zapisane czekanie to {years} {years:rok|lata|lat} i {months} {months:miesiąc|miesiące|miesięcy}.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "W tym roku pomoc {helped:otrzymała|otrzymały|otrzymało} {helped} {helped:osoba|osoby|osób}, w potrzebie po raz pierwszy {new:znalazła|znalazły|znalazło} się {new} {new:osoba|osoby|osób}, a {back} {back:wróciła|wróciły|wróciło} do niej mimo wcześniejszej pomocy.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:osoba już nie szuka|osoby już nie szukają|osób już nie szuka} pracy, ponieważ {n:uczy się, jest na emeryturze lub spodziewa|uczą się, są na emeryturze lub spodziewają|uczy się, jest na emeryturze lub spodziewa} się dziecka.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:osoba zeszła|osoby zeszły|osób zeszło} na drogę przestępstwa.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "Nie doczekawszy się pomocy, {died} {died:osoba zmarła|osoby zmarły|osób zmarło}, a {left} {left:opuściła|opuściły|opuściło} wyspę.",
	["The homes on the island have room for {n} more {n:family|families}."] = "W domach na wyspie jest jeszcze miejsce dla {n} {n:rodziny|rodzin|rodzin}.",
	["No home on the island has room for another family."] = "W żadnym domu na wyspie nie ma już miejsca dla kolejnej rodziny.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Każda dorosła osoba bez domu zarabia dość, aby dostać miejsce w co najmniej jednym wolnym domu.",
	["The one adult without a home earns too little to be admitted to any open home."] = "Jedyna dorosła osoba bez domu zarabia za mało, aby dostać miejsce w którymkolwiek wolnym domu.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Żadna z {adults} dorosłych osób bez domu nie zarabia dość, aby dostać miejsce w którymkolwiek wolnym domu.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "{n} z {adults} dorosłych osób bez domu {n:zarabia|zarabiają|zarabia} za mało, aby dostać miejsce w którymkolwiek wolnym domu.",
	["This is because a household's pay must be three times the rent."] = "Dzieje się tak, ponieważ płaca gospodarstwa domowego musi być trzy razy wyższa niż czynsz.",
	["People moved into these homes this year: {list}."] = "W tym roku ludzie wprowadzili się do tych domów: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:osoba urodziła się na wyspie lub przybyła|osoby urodziły się na wyspie lub przybyły|osób urodziło się na wyspie lub przybyło} na nią w tym roku.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "W samym almanachu w rubryce „Bez domu” jest obecnie {n}, ponieważ liczy się tam jedną osobę na gospodarstwo domowe, a w tym wierszu każdą osobę.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "{n:Wolne jest|Wolne są|Wolnych jest} {n} {n:miejsce|miejsca|miejsc} pracy, w tym {plain} bez wymaganego wykształcenia.",
	["No job on the island is open."] = "Na wyspie nie ma ani jednego wolnego miejsca pracy.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "W tym roku {made:powstało|powstały|powstało} {made} {made:miejsce|miejsca|miejsc} pracy, a {lost} {lost:ubyło|ubyły|ubyło}.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:osoba żyje|osoby żyją|osób żyje} z przestępstw i nie {n:jest liczona|są liczone|jest liczonych} wśród osób bez pracy.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "W ostatnich dwunastu miesiącach ludziom zabrakło {n} {n:posiłku|posiłków|posiłków}.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "W tym czasie brak jedzenia przyczynił się do {n} {n:zgonu|zgonów|zgonów}.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "W ostatnich dwunastu miesiącach zła opieka zdrowotna przyczyniła się do {n} {n:zgonu|zgonów|zgonów}.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n} {n:osoba ma|osoby mają|osób ma} dom tam, gdzie bezpieczeństwo jest niższe niż {line}.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "W ostatnich dwunastu miesiącach przestępcy zastrzelili {n} {n:osobę|osoby|osób}.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "Rubryka „Otrzymali pomoc” obejmuje każdą osobę, która w zeszłym miesiącu była w potrzebie, a w tym już nie jest.",
	["Back in Need records each person who was helped and is in the same need again."] = "Rubryka „Znów w potrzebie” obejmuje każdą osobę, której udzielono pomocy i która ponownie ma tę samą potrzebę.",
	["In the last twelve months it was {n} {n:person|people}."] = "W ostatnich dwunastu miesiącach {n:była to|były to|było to} {n} {n:osoba|osoby|osób}.",
	["This year it is {n} {n:person|people} so far."] = "W tym roku {n:jest to|są to|jest to} jak dotąd {n} {n:osoba|osoby|osób}.",
	["By need: {list}."] = "Według potrzeb: {list}.",
	["Last year it was {n} {n:person|people}."] = "W zeszłym roku {n:była to|były to|było to} {n} {n:osoba|osoby|osób}.",
	["People stay on record after they are helped."] = "Po udzieleniu pomocy ludzie pozostają w ewidencji.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "Osobę, której udzielono pomocy, obserwuje się przez dwanaście miesięcy, a pomoc uznaje się za trwałą, jeśli ta sama potrzeba w tym czasie nie wróci.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Według tegorocznego liczenia pomoc wystarczyła na cały rok {n} z {all} {all:osoby|osób|osób}{share}.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Pomoc wystarczyła na cały rok {n} z {all} {all:osoby|osób|osób}{share}.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "W tym roku nikomu nie minęło jeszcze dwanaście miesięcy od udzielenia pomocy i nikt przed ich upływem nie znalazł się znów w potrzebie.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:osoba znalazła|osoby znalazły|osób znalazło} się znów w potrzebie wcześniej, średnio po {months} {months:miesiącu|miesiącach|miesiącach}.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Według zeszłorocznego liczenia pomoc wystarczyła na cały rok {n} z {all} {all:osoby|osób|osób}{share}.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "Rubryka „Wyjechali lub zmarli w potrzebie” obejmuje każdą osobę, która zmarła albo opuściła wyspę, gdy nadal była w potrzebie.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "W ostatnich dwunastu miesiącach {died} {died:osoba zmarła|osoby zmarły|osób zmarło}, a {left} {left:opuściła|opuściły|opuściło} wyspę.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "W tym roku {died} {died:osoba zmarła|osoby zmarły|osób zmarło}, a {left} {left:opuściła|opuściły|opuściło} wyspę.",
	["Those who died were in need of: {list}."] = "Czego brakowało zmarłym: {list}.",
	["Those who left were in need of: {list}."] = "Czego brakowało tym, którzy wyjechali: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "W zeszłym roku {died} {died:osoba zmarła|osoby zmarły|osób zmarło}, a {left} {left:opuściła|opuściły|opuściło} wyspę.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Miejsce pracy powstaje, gdy otwiera się zakład albo przybywa w nim etatów, a ubywa go, gdy zakład się zamyka lub likwiduje etaty. Zakłady sprawdza się raz w miesiącu.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "W ostatnich dwunastu miesiącach {made:powstało|powstały|powstało} {made} {made:miejsce|miejsca|miejsc} pracy, a {lost} {lost:ubyło|ubyły|ubyło}, natomiast pracę {found:znalazła|znalazły|znalazło} {found} {found:osoba|osoby|osób}, a na drogę przestępstwa {crime:zeszła|zeszły|zeszło} {crime}.",
	["Jobs were created at: {list}."] = "Nowe miejsca pracy: {list}.",
	["Jobs were lost at: {list}."] = "Ubyło miejsc pracy: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "W zeszłym roku {made:powstało|powstały|powstało} {made} {made:miejsce|miejsca|miejsc} pracy, a {lost} {lost:ubyło|ubyły|ubyło}.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "W tym roku pracę {found:znalazła|znalazły|znalazło} {found} {found:osoba|osoby|osób}, a na drogę przestępstwa {crime:zeszła|zeszły|zeszło} {crime}, natomiast bez pracy {n:jest|są|jest} obecnie {n}.",
	["People are counted by the ground their home stands on."] = "Ludzi liczy się według terenu, na którym stoi ich dom.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Groźne okolice: dom {n:ma|mają|ma} tam {n} {n:osoba|osoby|osób}{share}.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Okolice pośrednie: dom {n:ma|mają|ma} tam {n} {n:osoba|osoby|osób}{share}.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Spokojniejsze okolice: dom {n:ma|mają|ma} tam {n} {n:osoba|osoby|osób}{share}.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Brudne okolice: dom {n:ma|mają|ma} tam {n} {n:osoba|osoby|osób}{share}.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "To {children} {children:dziecko|dzieci|dzieci}, {adults} {adults:osoba dorosła|osoby dorosłe|osób dorosłych} i {retired} {retired:osoba|osoby|osób} na emeryturze.",
	["The average pay is ${pay}."] = "Średnia płaca wynosi {pay}$.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "Z jednej trzeciej najsłabiej opłacanych pracowników {low_crime}% mieszka w groźnych okolicach, a {low_safe}% w spokojniejszych, natomiast wśród jednej trzeciej najlepiej opłacanych jest to {top_crime}% i {top_safe}%.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n} {n:osoba|osoby|osób}{share} {n:ma|mają|ma} dom tam, gdzie według gry bezpieczeństwo jest niższe niż {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n} {n:osoba|osoby|osób}{share} {n:ma|mają|ma} dom tam, gdzie według gry bezpieczeństwo wynosi od {line} do {top}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n} {n:osoba|osoby|osób}{share} {n:ma|mają|ma} dom tam, gdzie według gry bezpieczeństwo wynosi co najmniej {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n} {n:osoba|osoby|osób}{share} {n:ma|mają|ma} dom tam, gdzie według gry zanieczyszczenie wynosi co najmniej {line}.",
	["No one has a home where the game's number for safety is under {line}."] = "Nikt nie ma domu tam, gdzie według gry bezpieczeństwo jest niższe niż {line}.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Nikt nie ma domu tam, gdzie według gry bezpieczeństwo wynosi od {line} do {top}.",
	["No one has a home where the game's number for safety is {line} or more."] = "Nikt nie ma domu tam, gdzie według gry bezpieczeństwo wynosi co najmniej {line}.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Nikt nie ma domu tam, gdzie według gry zanieczyszczenie wynosi co najmniej {line}.",
	["On the whole island it is ${pay}."] = "Na całej wyspie jest to {pay}$.",
	["People by kind of home: {list}."] = "Ludzie według rodzaju domu: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "Z jednej trzeciej najsłabiej opłacanych pracowników mieszka tu {low}%, a z jednej trzeciej najlepiej opłacanych {top}%.",
	["In an average month last year it was {n} {n:person|people}."] = "W przeciętnym miesiącu zeszłego roku {n:była to|były to|było to} {n} {n:osoba|osoby|osób}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "Rubryka „Więziennictwo” obejmuje ludzi w więzieniach, lochach i obozach pracy i nie liczy się ani jako potrzeba, ani jako pomoc.",
	["No one is in prison at present."] = "Obecnie nikt nie przebywa w więzieniu.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "W więzieniu {n:przebywa|przebywają|przebywa} obecnie {n} z {all} {all:osoby|osób|osób}{share}, w tym {crime} za przestępczość, a {other} z innych powodów.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n} {n:osoba została aresztowana i jest|osoby zostały aresztowane i są|osób zostało aresztowanych i jest} w drodze do więzienia.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "W ostatnich dwunastu miesiącach do więzienia {n:trafiła|trafiły|trafiło} {n} {n:osoba|osoby|osób}, a {released} {released:wyszła|wyszły|wyszło} na wolność. Z osób, które tam trafiły, {again} {again:była|były|było} w więzieniu już wcześniej.",
	["{n} {n:child has|children have} a parent in prison."] = "{n} {n:dziecko ma|dzieci mają|dzieci ma} rodzica w więzieniu.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "{n:Jest|Są|Jest} {n} {n:miejsce|miejsca|miejsc} ze strażnikiem na służbie, a {taken} {taken:jest zajęte|są zajęte|jest zajętych}.",
	["The term for a person sent there today is: {list}."] = "Wyrok dla osoby, która trafiłaby tam dzisiaj: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "W tym roku w więzieniu {n:zmarła|zmarły|zmarło} {n} {n:osoba|osoby|osób}.",
	["{name} {years} {years:year|years}"] = "{name} {years} {years:rok|lata|lat}",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}) {years} {years:rok|lata|lat}",
	["{name} for life"] = "{name} dożywotnio",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "Przestępczość zapisuje się jako rodzaj zajęcia, ponieważ to z niej ludzie żyją, gdy z pracą się nie udało. Ujmuje się ją osobno od pracy i nie liczy jako pomocy.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "Z przestępstw {n:żyje|żyją|żyje} obecnie {n} {n:osoba|osoby|osób}. W ostatnich dwunastu miesiącach na drogę przestępstwa {turned:zeszła|zeszły|zeszło} {turned} {turned:osoba|osoby|osób}, a {found} {found:znalazła|znalazły|znalazło} pracę.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "Obecnie {n:wolne jest|wolne są|wolnych jest} {n} {n:miejsce|miejsca|miejsc} pracy, w tym {plain} bez wymaganego wykształcenia.",
	["{n} {n:person is|people are} without work."] = "Bez pracy {n:jest|są|jest} {n} {n:osoba|osoby|osób}.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Oto czego brakowało im w poprzedzających dwunastu miesiącach, w zestawieniu ze wszystkimi innymi dorosłymi:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "Zanim zeszli na drogę przestępstwa, byli bez pracy średnio przez {months} {months:miesiąc|miesiące|miesięcy}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "Zanim zeszli na drogę przestępstwa, byli bez pracy średnio przez {years} {years:rok|lata|lat}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "Zanim zeszli na drogę przestępstwa, byli bez pracy średnio przez {years} {years:rok|lata|lat} i {months} {months:miesiąc|miesiące|miesięcy}.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Bez domu: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Bez pracy: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Złe jedzenie: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Zła opieka zdrowotna: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "Brak bezpieczeństwa: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Co najmniej dwa z tych braków: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Bez wykształcenia: {n} z {all}{share}, wśród innych dorosłych {others}%.",
	["Fewer than {n} people are on record, which is too few to compare."] = "W ewidencji jest mniej niż {n} osób, a to za mało, aby porównywać.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Osoby, które są teraz w więzieniu, trafiły tam przed rozpoczęciem tej ewidencji, więc ich wcześniejszy rok nie jest znany.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Tego brakowało więźniom w którymkolwiek momencie dwunastu miesięcy przed zejściem na drogę przestępstwa, a jeśli aresztowano ich z innych powodów, przed uwięzieniem. U pozostałych dorosłych liczy się ostatnie dwanaście miesięcy.",
	["This is on record for {n} of {all}."] = "Wiadomo to o {n} z {all}.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Na drogę przestępstwa schodzą tylko ludzie bez pracy, dlatego u aresztowanych za przestępczość liczba w wierszu „Bez pracy” jest wysoka.",
	["A difference does not prove a cause."] = "Różnica nie dowodzi przyczyny.",
	["No one has been released since this record began."] = "Od początku tej ewidencji nikogo nie wypuszczono.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "Z wypuszczonych osób {n} {n:mieszka|mieszkają|mieszka} obecnie na wyspie.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{n} z {all}{share} {n:ma pracę lub jest|mają pracę lub są|ma pracę lub jest} na emeryturze.",
	["{n} of {all}{share} {n:has|have} a home."] = "{n} z {all}{share} {n:ma|mają|ma} dom.",
	["{n} of {all}{share} {n:has|have} both."] = "{n} z {all}{share} {n:ma|mają|ma} i jedno, i drugie.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "{n} {n:osoba trafiła|osoby trafiły|osób trafiło} do więzienia więcej niż raz.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "W tym roku pomoc {n:otrzymała|otrzymały|otrzymało} {n} {n:osoba|osoby|osób} ({list}).",
	["No one is recorded {list}."] = "W ewidencji nie ma nikogo {list}.",
	["without a home"] = "bez domu",
	["without work"] = "bez pracy",
	["poorly fed"] = "źle odżywionego",
	["without good health care"] = "bez dobrej opieki zdrowotnej",
	["unsafe"] = "bez poczucia bezpieczeństwa",
	["No one who was helped has returned to need this year."] = "W tym roku nikt z tych, którym udzielono pomocy, nie znalazł się znów w potrzebie.",
	["No one died or left the island while in need this year."] = "W tym roku nikt w potrzebie nie zmarł ani nie opuścił wyspy.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "{n:Wolne jest|Wolne są|Wolnych jest} {n} {n:miejsce|miejsca|miejsc} pracy bez wymaganego wykształcenia.",
	["Nothing to report yet."] = "Na razie nie ma o czym informować.",
	["These numbers are up since last year: {list}."] = "Od zeszłego roku wzrosły te liczby: {list}.",
	["These numbers are down since last year: {list}."] = "Od zeszłego roku spadły te liczby: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "W potrzebie {now:jest|są|jest} {now} {now:osoba|osoby|osób}, a w zeszłym roku było więcej: {last}.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "W potrzebie {now:jest|są|jest} {now} {now:osoba|osoby|osób}, a w zeszłym roku było mniej: {last}.",
	["without a home {now} (from {last})"] = "bez domu {now} (było {last})",
	["without work {now} (from {last})"] = "bez pracy {now} (było {last})",
	["poorly fed {now} (from {last})"] = "źle odżywieni {now} (było {last})",
	["without good health care {now} (from {last})"] = "bez dobrej opieki zdrowotnej {now} (było {last})",
	["unsafe {now} (from {last})"] = "bez poczucia bezpieczeństwa {now} (było {last})",
	["living in high-crime areas {now} (from {last})"] = "mieszkający w groźnych okolicach {now} (było {last})",
	["living in polluted areas {now} (from {last})"] = "mieszkający w brudnych okolicach {now} (było {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Mieszkania: bez domu {n:jest|są|jest} {n} {n:osoba|osoby|osób}, choć w domach jest jeszcze miejsce dla {rooms} {rooms:rodziny|rodzin|rodzin}.",
	["Housing: {n} {n:person is|people are} without a home."] = "Mieszkania: bez domu {n:jest|są|jest} {n} {n:osoba|osoby|osób}.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Praca: bez pracy {n:jest|są|jest} {n} {n:osoba|osoby|osób}, choć {jobs:jest|są|jest} {jobs} {jobs:wolne miejsce pracy, które wymaga|wolne miejsca pracy, a wszystkie wymagają|wolnych miejsc pracy, a wszystkie wymagają} wykształcenia.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Praca: bez pracy {n:jest|są|jest} {n} {n:osoba|osoby|osób}, choć {jobs:jest|są|jest} {jobs} {jobs:wolne miejsce|wolne miejsca|wolnych miejsc} pracy bez wymaganego wykształcenia.",
	["Work: {n} {n:person is|people are} without work."] = "Praca: bez pracy {n:jest|są|jest} {n} {n:osoba|osoby|osób}.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Opieka zdrowotna: {n} {n:osoba nie ma|osoby nie mają|osób nie ma} dobrej opieki{share}.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Jedzenie: {n} {n:osoba jest źle odżywiona|osoby są źle odżywione|osób jest źle odżywionych}{share}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "Brak jedzenia przyczynił się do {n} {n:zgonu|zgonów|zgonów}.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Bezpieczeństwo: {n} {n:osoba nie czuje|osoby nie czują|osób nie czuje} się bezpiecznie{share}.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Znów w potrzebie: {n} {n:osoba, której udzielono pomocy, znów jej w tym roku potrzebowała|osoby, którym udzielono pomocy, znów jej w tym roku potrzebowały|osób, którym udzielono pomocy, znów jej w tym roku potrzebowało} ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "Wyjechali lub zmarli w potrzebie: w tym roku {died} {died:osoba zmarła|osoby zmarły|osób zmarło}.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "Wyjechali lub zmarli w potrzebie: w tym roku {left} {left:osoba opuściła|osoby opuściły|osób opuściło} wyspę.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "Wyjechali lub zmarli w potrzebie: w tym roku {died} {died:osoba zmarła|osoby zmarły|osób zmarło}, a {left} {left:osoba opuściła|osoby opuściły|osób opuściło} wyspę.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "Średnia płaca wynosi tam {pay}$, a na całej wyspie {all}$.",
	["Longest wait on record: {list}."] = "Najdłuższe zapisane czekanie: {list}.",
	["Longest waits on record: {list}."] = "Najdłuższe zapisane okresy czekania: {list}.",
	["without a home for {months} {months:month|months}"] = "bez domu od {months} {months:miesiąca|miesięcy|miesięcy}",
	["without a home for {years} {years:year|years}"] = "bez domu od {years} {years:roku|lat|lat}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "bez domu od {years} {years:roku|lat|lat} i {months} {months:miesiąca|miesięcy|miesięcy}",
	["without work for {months} {months:month|months}"] = "bez pracy od {months} {months:miesiąca|miesięcy|miesięcy}",
	["without work for {years} {years:year|years}"] = "bez pracy od {years} {years:roku|lat|lat}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "bez pracy od {years} {years:roku|lat|lat} i {months} {months:miesiąca|miesięcy|miesięcy}",
	["poorly fed for {months} {months:month|months}"] = "złe odżywianie od {months} {months:miesiąca|miesięcy|miesięcy}",
	["poorly fed for {years} {years:year|years}"] = "złe odżywianie od {years} {years:roku|lat|lat}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "złe odżywianie od {years} {years:roku|lat|lat} i {months} {months:miesiąca|miesięcy|miesięcy}",
	["without good health care for {months} {months:month|months}"] = "bez dobrej opieki zdrowotnej od {months} {months:miesiąca|miesięcy|miesięcy}",
	["without good health care for {years} {years:year|years}"] = "bez dobrej opieki zdrowotnej od {years} {years:roku|lat|lat}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "bez dobrej opieki zdrowotnej od {years} {years:roku|lat|lat} i {months} {months:miesiąca|miesięcy|miesięcy}",
	["unsafe for {months} {months:month|months}"] = "brak bezpieczeństwa od {months} {months:miesiąca|miesięcy|miesięcy}",
	["unsafe for {years} {years:year|years}"] = "brak bezpieczeństwa od {years} {years:roku|lat|lat}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "brak bezpieczeństwa od {years} {years:roku|lat|lat} i {months} {months:miesiąca|miesięcy|miesięcy}",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Wolność: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} ze swojej wolności{share}.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Wolność: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} ze swojej wolności{share}.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Rozrywka: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} z rozrywki{share}.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Rozrywka: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} z rozrywki{share}.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Religia: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} z religii{share}.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Religia: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} z religii{share}.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Zatrudnienie: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} ze swojej pracy{share}.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Zatrudnienie: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} ze swojej pracy{share}.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Środowisko: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} ze swojego otoczenia{share}.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Środowisko: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} ze swojego otoczenia{share}.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Szacunek: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} z El Presidente{share}.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Szacunek: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} z El Presidente{share}.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Luksus: {n} {n:osoba jest zadowolona|osoby są zadowolone|osób jest zadowolonych} z dóbr luksusowych{share}.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Luksus: {n} {n:osoba jest niezadowolona|osoby są niezadowolone|osób jest niezadowolonych} z dóbr luksusowych{share}.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "W ostatnich dwunastu miesiącach wyeliminowano {n} {n:osobę|osoby|osób}.",
	["No working building offers any."] = "Żaden działający budynek nie zapewnia rozrywki.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} z nich {n:zarabia|zarabiają|zarabia} mniej, niż kosztuje najtańszy wstęp, czyli {price}$.",
	["No working church is open."] = "Nie działa żaden kościół.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Jakość mieszkań: {n} {n:osoba mająca dom jest z niego niezadowolona|osoby mające dom są z niego niezadowolone|osób mających dom jest z niego niezadowolonych}{share}.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "W ostatnich dwunastu miesiącach {n:odbył|odbyły|odbyło} się {n} {n:protest|protesty|protestów}.",
	["No unmet need is on record."] = "Nie odnotowano żadnej niezaspokojonej potrzeby.",
	["People"] = "Mieszkańcy",
	["A few people"] = "Pojedynczy mieszkańcy",
	["Some people"] = "Niektórzy mieszkańcy",
	["Many people"] = "Liczni mieszkańcy",
	["Most people"] = "Mieszkańcy w większości",
	["Nearly all people"] = "Prawie wszyscy mieszkańcy",
	["All people"] = "Wszyscy mieszkańcy",
	["{who} are afraid of the police."] = "{who} boją się policji.",
	["{who} are afraid of the government."] = "{who} boją się rządu.",
	["{who} are afraid to speak freely."] = "{who} boją się mówić otwarcie.",
	["{who} are protesting for their liberty."] = "{who} protestują w obronie swojej wolności.",
	["{who} are protesting in the streets."] = "{who} protestują na ulicach.",
	["{who} do not feel free."] = "{who} nie czują się wolni.",
	["{who} feel they have too little liberty."] = "{who} uważają, że mają za mało wolności.",
	["{who} are afraid to speak their minds."] = "{who} boją się mówić, co myślą.",
	["{who} watch what they say."] = "{who} uważają na słowa.",
	["{who} are starving."] = "{who} głodują.",
	["{who} are dying of hunger."] = "{who} umierają z głodu.",
	["{who} work and still go hungry."] = "{who} pracują, a mimo to chodzą głodni.",
	["{who} have work and not enough food."] = "{who} mają pracę, ale za mało jedzenia.",
	["{who} are not getting enough food."] = "{who} nie dostają dość jedzenia.",
	["{who} are poorly fed."] = "{who} są źle odżywieni.",
	["{who} are going hungry."] = "{who} cierpią głód.",
	["{who} are being left hungry."] = "{who} są pozostawiani bez jedzenia.",
	["{who} cannot afford fun."] = "{who} nie mogą sobie pozwolić na rozrywkę.",
	["{who} cannot afford a night out."] = "{who} nie mogą sobie pozwolić na wieczorne wyjście.",
	["{who} earn too little to get in anywhere fun."] = "{who} zarabiają za mało, aby gdziekolwiek się zabawić.",
	["{who} have nowhere to go for fun."] = "{who} nie mają gdzie się zabawić.",
	["{who} have nothing to do after work."] = "{who} nie mają co robić po pracy.",
	["{who} are unhappy with the entertainment."] = "{who} są niezadowoleni z rozrywek.",
	["{who} are not having much fun."] = "{who} nie bawią się najlepiej.",
	["{who} are bored."] = "{who} się nudzą.",
	["{who} are not having any fun."] = "{who} w ogóle się nie bawią.",
	["{who} have neither work nor a home."] = "{who} nie mają ani pracy, ani domu.",
	["{who} are out of work and out of doors."] = "{who} są bez pracy i bez dachu nad głową.",
	["{who} work and still have no home."] = "{who} pracują, a mimo to nie mają domu.",
	["{who} have a job and no home."] = "{who} mają pracę, ale nie mają domu.",
	["{who} cannot afford the rent."] = "{who} nie mogą opłacić czynszu.",
	["{who} earn too little for the homes that stand empty."] = "{who} zarabiają za mało na domy, które stoją puste.",
	["{who} are kept out of empty homes by the rent."] = "{who} z powodu czynszu nie mogą zająć pustych domów.",
	["{who} have nowhere to live."] = "{who} nie mają gdzie mieszkać.",
	["{who} have no home to go to."] = "{who} nie mają domu, do którego mogliby wrócić.",
	["{who} are being left without a roof."] = "{who} zostają bez dachu nad głową.",
	["{who} are without a home."] = "{who} są bezdomni.",
	["{who} are living in shacks or in the open."] = "{who} żyją w szałasach lub pod gołym niebem.",
	["{who} are unhappy with their homes."] = "{who} są niezadowoleni ze swoich domów.",
	["{who} live in poor housing."] = "{who} żyją w domach złej jakości.",
	["{who} cannot find work."] = "{who} nie mogą znaleźć pracy.",
	["{who} have no work to go to."] = "{who} nie mają pracy, do której mogliby chodzić.",
	["{who} lack the schooling for the open jobs."] = "{who} nie mają wykształcenia wymaganego na wolnych stanowiskach.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} są bez pracy, choć posady czekają na wykształconych.",
	["{who} are out of work."] = "{who} są bezrobotni.",
	["{who} are without work."] = "{who} nie mają pracy.",
	["{who} have been left without work."] = "{who} zostali bez pracy.",
	["{who} are unhappy at work."] = "{who} są nieszczęśliwi w pracy.",
	["{who} dislike their jobs."] = "{who} nie lubią swojej pracy.",
	["{who} are dying for want of a doctor."] = "{who} umierają z braku lekarza.",
	["{who} are dying of what a doctor could treat."] = "{who} umierają na choroby, które lekarz mógłby wyleczyć.",
	["{who} have no doctor to go to."] = "{who} nie mają lekarza, do którego mogliby pójść.",
	["{who} have no clinic to go to."] = "{who} nie mają przychodni, do której mogliby pójść.",
	["{who} are without good health care."] = "{who} nie mają dobrej opieki zdrowotnej.",
	["{who} cannot get good health care."] = "{who} nie mogą uzyskać dobrej opieki zdrowotnej.",
	["{who} are waiting for a doctor."] = "{who} czekają na lekarza.",
	["{who} are left to get well on their own."] = "{who} muszą zdrowieć na własną rękę.",
	["{who} are being shot dead by criminals."] = "{who} giną od kul przestępców.",
	["{who} are dying in robberies."] = "{who} giną w napadach rabunkowych.",
	["{who} do not feel safe from crime."] = "{who} nie czują się bezpieczni przed przestępcami.",
	["{who} worry about crime."] = "{who} martwią się przestępczością.",
	["{who} are afraid of crime."] = "{who} boją się przestępców.",
	["{who} live in fear of crime."] = "{who} żyją w strachu przed przestępczością.",
	["{who} live where crime is high."] = "{who} żyją tam, gdzie przestępczość jest wysoka.",
	["{who} have their homes in high-crime areas."] = "{who} mają domy w groźnych okolicach.",
	["{who} have no church to go to."] = "{who} nie mają kościoła, do którego mogliby chodzić.",
	["{who} have nowhere to pray."] = "{who} nie mają gdzie się modlić.",
	["{who} are unhappy with the churches."] = "{who} są niezadowoleni z kościołów.",
	["{who} want more from their churches."] = "{who} oczekują od swoich kościołów czegoś więcej.",
	["{who} are unhappy with their surroundings."] = "{who} są niezadowoleni ze swojego otoczenia.",
	["{who} are unhappy with the state of the island."] = "{who} są niezadowoleni ze stanu wyspy.",
	["{who} live in dirty surroundings."] = "{who} żyją w brudnym otoczeniu.",
	["{who} live in polluted areas."] = "{who} mają domy w brudnych okolicach.",
	["{who} have pollution at the door."] = "{who} mają zanieczyszczenia tuż za progiem.",
	["{who} breathe bad air at home."] = "{who} oddychają w domu złym powietrzem.",
	["{who} have little respect for El Presidente."] = "{who} nie darzą El Presidente większym szacunkiem.",
	["{who} do not trust El Presidente."] = "{who} nie ufają El Presidente.",
	["{who} go without small luxuries."] = "{who} obywają się bez drobnych luksusów.",
	["{who} cannot buy anything nice."] = "{who} nie mogą sobie kupić nic ładnego.",
	["{who} are dying while they wait."] = "{who} umierają, czekając na pomoc.",
	["{who} are dying still in need."] = "{who} umierają, nie doczekawszy się pomocy.",
	["{who} are leaving the island still in need."] = "{who} opuszczają wyspę, wciąż będąc w potrzebie.",
	["{who} are giving up and leaving."] = "{who} tracą nadzieję i wyjeżdżają.",
	["{who} are back in need after being helped."] = "{who} znów są w potrzebie, choć otrzymali pomoc.",
	["{who} are slipping back into need."] = "{who} ponownie znajdują się w potrzebie.",
	["People have fewer jobs to choose from."] = "Ludzie mają mniejszy wybór pracy.",
	["People are seeing jobs disappear."] = "Ludzie widzą, jak znikają miejsca pracy.",
	["{who} were helped and are back in need within the year."] = "{who} otrzymali pomoc, a przed upływem roku znów są w potrzebie.",
	["{who} did not stay helped for a year."] = "{who} dostali pomoc, która nie wystarczyła na rok.",
	["People have been waiting for years."] = "Ludzie czekają od lat.",
	["People have waited years for help."] = "Ludzie od lat czekają na pomoc.",
	["People have been waiting for more than a year."] = "Ludzie czekają już ponad rok.",
	["People have waited more than a year for help."] = "Ludzie ponad rok czekają na pomoc.",
	["People are in need in greater numbers than last year."] = "W potrzebie jest więcej ludzi niż w zeszłym roku.",
	["People are worse off than last year."] = "Ludziom powodzi się gorzej niż w zeszłym roku.",
	["People are falling into need fast."] = "Szybko przybywa ludzi w potrzebie.",
	["People are all out of need."] = "Nikt nie jest już w potrzebie.",
	["People have what they need, every one of them."] = "Wszyscy bez wyjątku mają to, czego im trzeba.",
	["{who} are moving into homes."] = "{who} wprowadzają się do domów.",
	["{who} are finding homes."] = "{who} znajdują domy.",
	["{who} are finding work."] = "{who} znajdują pracę.",
	["{who} are getting jobs."] = "{who} dostają posady.",
	["{who} are eating better."] = "{who} jedzą lepiej.",
	["{who} are getting enough food again."] = "{who} znów mają dość jedzenia.",
	["{who} are getting health care."] = "{who} otrzymują opiekę zdrowotną.",
	["{who} are getting to a doctor."] = "{who} trafiają do lekarza.",
	["{who} are safer from crime."] = "{who} są lepiej chronieni przed przestępczością.",
	["{who} feel safer."] = "{who} czują się bezpieczniej.",
	["{who} were helped a year ago and are still out of need."] = "{who} otrzymali pomoc rok temu i nadal nie są w potrzebie.",
	["{who} have been out of need for a whole year."] = "{who} od całego roku nie są w potrzebie.",
	["{who} have more jobs to choose from."] = "{who} mają większy wybór pracy.",
	["{who} are seeing new jobs open."] = "{who} widzą, jak powstają nowe miejsca pracy.",
	["{who} live where crime is low."] = "{who} żyją tam, gdzie przestępczość jest niska.",
	["{who} have their homes in safer areas."] = "{who} mają domy w spokojniejszych okolicach.",
	["People are staying out of need."] = "Ludzie, którym pomożono, nie są już w potrzebie.",
	["People are not slipping back."] = "Nikt nie znalazł się ponownie w potrzebie.",
	["People are in need in smaller numbers than last year."] = "W potrzebie jest mniej ludzi niż w zeszłym roku.",
	["People are better off than last year."] = "Ludziom powodzi się lepiej niż w zeszłym roku.",
	["People all have a home."] = "Wszyscy mają dom.",
	["People all have work."] = "Wszyscy mają pracę.",
	["People all have enough to eat."] = "Wszyscy mają dość jedzenia.",
	["People all have good health care."] = "Wszyscy mają dobrą opiekę zdrowotną.",
	["People all feel safe enough."] = "Wszyscy czują się dość bezpiecznie.",
	["{who} are happy with the entertainment."] = "{who} są zadowoleni z rozrywek.",
	["{who} are having fun."] = "{who} dobrze się bawią.",
	["{who} are enjoying themselves."] = "{who} korzystają z życia.",
	["{who} are happy with their liberty."] = "{who} są zadowoleni ze swojej wolności.",
	["{who} feel free."] = "{who} czują się wolni.",
	["{who} speak their minds."] = "{who} mówią, co myślą.",
	["{who} are happy at work."] = "{who} są szczęśliwi w pracy.",
	["{who} like their jobs."] = "{who} lubią swoją pracę.",
	["{who} are happy with their homes."] = "{who} są zadowoleni ze swoich domów.",
	["{who} like their homes."] = "{who} lubią swoje domy.",
	["{who} are happy with their churches."] = "{who} są zadowoleni ze swoich kościołów.",
	["{who} are happy with their surroundings."] = "{who} są zadowoleni ze swojego otoczenia.",
	["{who} live on a clean island."] = "{who} żyją na czystej wyspie.",
	["{who} respect El Presidente."] = "{who} szanują El Presidente.",
	["{who} trust El Presidente."] = "{who} ufają El Presidente.",
}
WORDS["russian"] = {
	["People in Need"] = "Нуждающиеся",
	["Without a Home"] = "Без жилья",
	["Without Work"] = "Без работы",
	["Poor Food"] = "Плохое питание",
	["Poor Health Care"] = "Плохое лечение",
	["Unsafe"] = "В опасности",
	["People Helped (12 Months)"] = "Получили помощь (12 мес.)",
	["Back in Need (12 Months)"] = "Снова в нужде (12 мес.)",
	["Left or Died in Need (12 Months)"] = "Не дождались (12 мес.)",
	["Report on Needs Met"] = "Отчёт о решённых нуждах",
	["Report on Needs Unmet"] = "Отчёт о нерешённых нуждах",
	["Where People Live"] = "Где живут люди",
	["Help That Lasted a Year"] = "Помощь на целый год",
	["Incarceration"] = "Тюрьмы",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "В криминальных районах",
	["In Areas Between"] = "В средних районах",
	["In Safer Areas"] = "В спокойных районах",
	["No Home at All"] = "Нет даже лачуги",
	["In Polluted Areas"] = "В загрязнённых районах",
	["Who Lives Where"] = "Кто где живёт",
	["People in Prison"] = "В тюрьме",
	["Turned to Crime (12 Months)"] = "Стали преступниками (12 мес.)",
	["Sent to Prison (12 Months)"] = "Отправлены в тюрьму (12 мес.)",
	["Had Been There Before (12 Months)"] = "Сидели и раньше (12 мес.)",
	["Released (12 Months)"] = "Освобождены (12 мес.)",
	["The Year Before Prison"] = "Год до тюрьмы",
	["After Prison"] = "После тюрьмы",
	["Jobs Created (12 Months)"] = "Создано мест (12 мес.)",
	["Jobs Lost (12 Months)"] = "Потеряно мест (12 мес.)",
	["Found Work (12 Months)"] = "Нашли работу (12 мес.)",
	["People Helped"] = "Получили помощь",
	["Back in Need"] = "Снова в нужде",
	["Left or Died in Need"] = "Не дождались помощи",
	["Jobs Created and Lost"] = "Новые и потерянные места",
	["Turned to Crime"] = "Стали преступниками",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} или {b}",
	["{a}, and others"] = "{a} и другие",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "жильё {n}",
	["work {n}"] = "работа {n}",
	["food {n}"] = "питание {n}",
	["health care {n}"] = "лечение {n}",
	["safety {n}"] = "безопасность {n}",
	["This year's first count is made at the end of the month."] = "Первый подсчёт за этот год будет в конце месяца.",
	["The count begins next month."] = "Подсчёт начнётся в следующем месяце.",
	["No record at present."] = "Пока записей нет.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "По записям {n:нуждается|нуждаются|нуждаются} {n} из {all} {all:человека|человек|человек}, потому что нет жилья или работы либо плохо с питанием, лечением или безопасностью.",
	["No one on the island is recorded in need."] = "По записям, на острове никто не нуждается.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "Каждого проверяют раз в месяц, и питание, лечение или безопасность записывают как плохие, когда удовлетворённость самого человека ниже {line}: с этой черты числа в игре становятся красными.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Нажмите на строку, чтобы увидеть записи за её числом, и поставьте галочку, чтобы показать её на графике.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "По записям {n:живёт|живут|живут} без жилья {n} {n:человек|человека|человек}, то есть вовсе без дома или в лачуге.",
	["{n} {n:person is|people are} recorded without work."] = "По записям {n:сидит|сидят|сидят} без работы {n} {n:человек|человека|человек}.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "По записям плохо {n:питается|питаются|питаются} {n} {n:человек|человека|человек}, поскольку собственная удовлетворённость питанием ниже {line}.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "По записям {n:остаётся|остаются|остаются} без хорошего лечения {n} {n:человек|человека|человек}, поскольку собственная удовлетворённость здравоохранением ниже {line}.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "По записям не {n:чувствует|чувствуют|чувствуют} себя в безопасности {n} {n:человек|человека|человек}, поскольку собственная удовлетворённость защитой от преступности ниже {line}.",
	["No one is recorded without a home."] = "Без жилья никто не числится.",
	["No one is recorded without work."] = "Без работы никто не числится.",
	["No one is recorded poorly fed."] = "Плохо питающихся по записям нет.",
	["No one is recorded without good health care."] = "Без хорошего лечения никто не числится.",
	["No one is recorded unsafe."] = "В опасности никто не числится.",
	["The longest wait on record is {months} {months:month|months}."] = "Самое долгое ожидание по записям: {months} {months:месяц|месяца|месяцев}.",
	["The longest wait on record is {years} {years:year|years}."] = "Самое долгое ожидание по записям: {years} {years:год|года|лет}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "Самое долгое ожидание по записям: {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "В этом году помощь {helped:получил|получили|получили} {helped} {helped:человек|человека|человек}, впервые в нужду {new:попал|попали|попали} {new}, а после помощи в неё {back:вернулся|вернулись|вернулись} {back}.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:человек больше не ищет работу, потому что учится, вышел на пенсию или ждёт ребёнка|человека больше не ищут работу, потому что учатся, вышли на пенсию или ждут ребёнка|человек больше не ищут работу, потому что учатся, вышли на пенсию или ждут ребёнка}.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:человек стал преступником|человека стали преступниками|человек стали преступниками}.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "Так и не дождавшись помощи, {died:умер|умерли|умерли} {died} {died:человек|человека|человек} и {left:уехал|уехали|уехали} с острова {left}.",
	["The homes on the island have room for {n} more {n:family|families}."] = "В домах на острове есть место ещё для {n} {n:семьи|семей|семей}.",
	["No home on the island has room for another family."] = "Ни в одном доме на острове нет места ещё для одной семьи.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Каждый взрослый без жилья зарабатывает достаточно, чтобы его приняли хотя бы в один свободный дом.",
	["The one adult without a home earns too little to be admitted to any open home."] = "Единственный взрослый без жилья зарабатывает слишком мало, чтобы его приняли в какой-нибудь свободный дом.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Из {adults} {adults:взрослого|взрослых|взрослых} без жилья никто не зарабатывает достаточно, чтобы его приняли в какой-нибудь свободный дом.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "{n} из {adults} {adults:взрослого|взрослых|взрослых} без жилья {n:зарабатывает|зарабатывают|зарабатывают} слишком мало, чтобы попасть в какой-нибудь свободный дом.",
	["This is because a household's pay must be three times the rent."] = "Дело в том, что доход семьи должен быть втрое больше платы за жильё.",
	["People moved into these homes this year: {list}."] = "В этом году люди въехали в эти дома: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:человек родился|человека родились|человек родились} на острове или {n:прибыл|прибыли|прибыли} в этом году.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "В самом альманахе в графе «Бездомные» сейчас {n}, потому что там считают по одному человеку от семьи, а в этой строке каждого.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "{n:Свободна|Свободны|Свободно} {n} {n:вакансия|вакансии|вакансий}, в том числе {plain} без требований к образованию.",
	["No job on the island is open."] = "Свободных мест на острове нет.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "В этом году {made:создано|созданы|создано} {made} {made:рабочее место|рабочих места|рабочих мест}, а {lost:потеряно|потеряны|потеряно} {lost}.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:человек живёт преступлениями и не входит|человека живут преступлениями и не входят|человек живут преступлениями и не входят} в число безработных.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "За последние двенадцать месяцев люди пропустили {n} {n:приём|приёма|приёмов} пищи.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "За это время нехватка еды сыграла роль в {n} {n:смерти|смертях|смертях}.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "За последние двенадцать месяцев плохое здравоохранение сыграло роль в {n} {n:смерти|смертях|смертях}.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "У {n} {n:человека|человек|человек} дом там, где безопасность ниже {line}.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "За последние двенадцать месяцев преступники застрелили {n} {n:человека|человек|человек}.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "«Получили помощь»: здесь записывают каждого, кто в прошлом месяце нуждался, а в этом уже нет.",
	["Back in Need records each person who was helped and is in the same need again."] = "«Снова в нужде»: здесь записывают каждого, кому помогли и кто опять нуждается в том же.",
	["In the last twelve months it was {n} {n:person|people}."] = "За последние двенадцать месяцев: {n} {n:человек|человека|человек}.",
	["This year it is {n} {n:person|people} so far."] = "В этом году пока {n} {n:человек|человека|человек}.",
	["By need: {list}."] = "По нуждам: {list}.",
	["Last year it was {n} {n:person|people}."] = "В прошлом году: {n} {n:человек|человека|человек}.",
	["People stay on record after they are helped."] = "Получив помощь, люди остаются в записях.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "Того, кому помогли, проверяют ещё двенадцать месяцев, и если за это время та же нужда не возвращается, помощь считается удержавшейся.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "По подсчётам этого года, помощь удержалась целый год у {n} из {all} {all:человека|человек|человек}{share}.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "Помощь удержалась целый год у {n} из {all} {all:человека|человек|человек}{share}.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "В этом году двенадцать месяцев ещё ни у кого не истекли, и раньше срока в нужду никто не вернулся.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:человек снова оказался|человека снова оказались|человек снова оказались} в нужде раньше срока, в среднем через {months} {months:месяц|месяца|месяцев}.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "По подсчётам прошлого года, помощь удержалась целый год у {n} из {all} {all:человека|человек|человек}{share}.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "«Не дождались помощи»: здесь записывают каждого, кто умер или уехал с острова, всё ещё оставаясь в нужде.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "За последние двенадцать месяцев {died:умер|умерли|умерли} {died} {died:человек|человека|человек}, а {left:уехал|уехали|уехали} с острова {left}.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "В этом году {died:умер|умерли|умерли} {died} {died:человек|человека|человек}, а {left:уехал|уехали|уехали} с острова {left}.",
	["Those who died were in need of: {list}."] = "Нужды умерших: {list}.",
	["Those who left were in need of: {list}."] = "Нужды уехавших: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "В прошлом году {died:умер|умерли|умерли} {died} {died:человек|человека|человек}, а {left:уехал|уехали|уехали} с острова {left}.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Рабочее место считается созданным, когда открывается предприятие или на нём прибавляются места, и потерянным, когда предприятие закрывается или сокращает их. Предприятия проверяют раз в месяц.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "За последние двенадцать месяцев {made:создано|созданы|создано} {made} {made:рабочее место|рабочих места|рабочих мест} и {lost:потеряно|потеряны|потеряно} {lost}, а за то же время {found:нашёл|нашли|нашли} работу {found} {found:человек|человека|человек} и {crime:преступником стал|преступниками стали|преступниками стали} {crime}.",
	["Jobs were created at: {list}."] = "Рабочие места созданы здесь: {list}.",
	["Jobs were lost at: {list}."] = "Рабочие места потеряны здесь: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "В прошлом году {made:создано|созданы|создано} {made} {made:рабочее место|рабочих места|рабочих мест}, а {lost:потеряно|потеряны|потеряно} {lost}.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "В этом году {found:нашёл|нашли|нашли} работу {found} {found:человек|человека|человек} и {crime:преступником стал|преступниками стали|преступниками стали} {crime}, а без работы сейчас {n} {n:человек|человека|человек}.",
	["People are counted by the ground their home stands on."] = "Людей считают по месту, где стоит их дом.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Криминальные районы: здесь дом у {n} {n:человека|человек|человек}{share}.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Средние районы: здесь дом у {n} {n:человека|человек|человек}{share}.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Спокойные районы: здесь дом у {n} {n:человека|человек|человек}{share}.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Загрязнённые районы: здесь дом у {n} {n:человека|человек|человек}{share}.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "Это {children} {children:ребёнок|ребёнка|детей}, {adults} {adults:взрослый|взрослых|взрослых} и {retired} {retired:пенсионер|пенсионера|пенсионеров}.",
	["The average pay is ${pay}."] = "Средний заработок: ${pay}.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "Из трети работников с самыми низкими заработками {low_crime}% живут в криминальных районах и {low_safe}% в спокойных, а из трети с самыми высокими {top_crime}% и {top_safe}%.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "У {n} {n:человека|человек|человек}{share} дом там, где показатель безопасности в игре ниже {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "У {n} {n:человека|человек|человек}{share} дом там, где показатель безопасности в игре от {line} до {top}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "У {n} {n:человека|человек|человек}{share} дом там, где показатель безопасности в игре {line} или выше.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "У {n} {n:человека|человек|человек}{share} дом там, где показатель загрязнения в игре {line} или выше.",
	["No one has a home where the game's number for safety is under {line}."] = "Ни у кого нет дома там, где показатель безопасности в игре ниже {line}.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Ни у кого нет дома там, где показатель безопасности в игре от {line} до {top}.",
	["No one has a home where the game's number for safety is {line} or more."] = "Ни у кого нет дома там, где показатель безопасности в игре {line} или выше.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Ни у кого нет дома там, где показатель загрязнения в игре {line} или выше.",
	["On the whole island it is ${pay}."] = "По всему острову он составляет ${pay}.",
	["People by kind of home: {list}."] = "Люди по видам жилья: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "Из трети работников с самыми низкими заработками здесь живут {low}%, а из трети с самыми высокими {top}%.",
	["In an average month last year it was {n} {n:person|people}."] = "В прошлом году в среднем по месяцам: {n} {n:человек|человека|человек}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "В разделе «Тюрьмы» учитывают людей в тюрьмах, темницах и трудовых лагерях, и это не считается ни нуждой, ни помощью.",
	["No one is in prison at present."] = "Сейчас в тюрьме никого нет.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "Сейчас в тюрьме {n} из {all} {all:человека|человек|человек}{share}: {crime} за преступления и {other} по другим причинам.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "Под арестом по дороге туда {n} {n:человек|человека|человек}.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "За последние двенадцать месяцев в тюрьму {n:отправлен|отправлены|отправлено} {n} {n:человек|человека|человек}, а {released:освобождён|освобождены|освобождено} {released}. Из отправленных туда уже {again:сидел|сидели|сидели} раньше {again}.",
	["{n} {n:child has|children have} a parent in prison."] = "У {n} {n:ребёнка|детей|детей} отец или мать в тюрьме.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "Мест, где дежурит охранник: {n}, из них занято {taken}.",
	["The term for a person sent there today is: {list}."] = "Срок для тех, кого отправят туда сегодня: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "В этом году в тюрьме {n:умер|умерли|умерли} {n} {n:человек|человека|человек}.",
	["{name} {years} {years:year|years}"] = "{name} {years} {years:год|года|лет}",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}) {years} {years:год|года|лет}",
	["{name} for life"] = "{name} пожизненно",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "Преступность записывают как род занятий, потому что ею живут, когда с работой не вышло. Её учитывают отдельно от рабочих мест, и помощью она не считается.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "Преступлениями сейчас {n:живёт|живут|живут} {n} {n:человек|человека|человек}. За последние двенадцать месяцев {turned:преступником стал|преступниками стали|преступниками стали} {turned} {turned:человек|человека|человек}, а работу {found:нашёл|нашли|нашли} {found}.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "Сейчас {n:свободна|свободны|свободно} {n} {n:вакансия|вакансии|вакансий}, в том числе {plain} без требований к образованию.",
	["{n} {n:person is|people are} without work."] = "Без работы {n} {n:человек|человека|человек}.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Вот чего им не хватало за двенадцать месяцев до этого, в сравнении с остальными взрослыми:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "До того как стать преступниками, они в среднем были без работы {months} {months:месяц|месяца|месяцев}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "До того как стать преступниками, они в среднем были без работы {years} {years:год|года|лет}.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "До того как стать преступниками, они в среднем были без работы {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Без жилья: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Без работы: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Плохое питание: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Плохое лечение: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "В опасности: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Два пункта и более: {n} из {all}{share}, у остальных взрослых {others}%.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Без образования: {n} из {all}{share}, у остальных взрослых {others}%.",
	["Fewer than {n} people are on record, which is too few to compare."] = "В записях меньше {n} {n:человека|человек|человек}, а для сравнения этого мало.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Те, кто сейчас в тюрьме, попали туда до начала этих записей, поэтому их предыдущий год неизвестен.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Здесь показано, чего людям в тюрьме хотя бы раз не хватало за двенадцать месяцев до того, как они стали преступниками, а если их арестовали по другой причине, то до тюрьмы. Остальных взрослых считают за последние двенадцать месяцев.",
	["This is on record for {n} of {all}."] = "Записи об этом есть для {n} из {all}.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Преступниками становятся только люди без работы, поэтому среди арестованных за преступление люди без работы встречаются здесь особенно часто.",
	["A difference does not prove a cause."] = "Разница ещё не доказывает причину.",
	["No one has been released since this record began."] = "С начала этих записей никого не освободили.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "Из освобождённых на острове сейчас {n:живёт|живут|живут} {n}.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "Работа или пенсия есть у {n} из {all}{share}.",
	["{n} of {all}{share} {n:has|have} a home."] = "Жильё есть у {n} из {all}{share}.",
	["{n} of {all}{share} {n:has|have} both."] = "И то и другое есть у {n} из {all}{share}.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "Больше одного раза в тюрьму отправляли {n} {n:человека|человек|человек}.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "В этом году помощь {n:получил|получили|получили} {n} {n:человек|человека|человек} ({list}).",
	["No one is recorded {list}."] = "В записях нет никого {list}.",
	["without a home"] = "без жилья",
	["without work"] = "без работы",
	["poorly fed"] = "с плохим питанием",
	["without good health care"] = "без хорошего лечения",
	["unsafe"] = "в опасности",
	["No one who was helped has returned to need this year."] = "В этом году никто из получивших помощь не оказался в нужде снова.",
	["No one died or left the island while in need this year."] = "В этом году никто не умер и не уехал с острова, оставаясь в нужде.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "Свободных мест, где не нужно образование: {n}.",
	["Nothing to report yet."] = "Пока сообщать не о чем.",
	["These numbers are up since last year: {list}."] = "С прошлого года эти числа выросли: {list}.",
	["These numbers are down since last year: {list}."] = "С прошлого года эти числа снизились: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "Нуждающихся стало меньше: {now} {now:человек|человека|человек}, а в прошлом году было {last}.",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "Нуждающихся стало больше: {now} {now:человек|человека|человек}, а в прошлом году было {last}.",
	["without a home {now} (from {last})"] = "без жилья {now} (было {last})",
	["without work {now} (from {last})"] = "без работы {now} (было {last})",
	["poorly fed {now} (from {last})"] = "с плохим питанием {now} (было {last})",
	["without good health care {now} (from {last})"] = "без хорошего лечения {now} (было {last})",
	["unsafe {now} (from {last})"] = "в опасности {now} (было {last})",
	["living in high-crime areas {now} (from {last})"] = "в криминальных районах {now} (было {last})",
	["living in polluted areas {now} (from {last})"] = "в загрязнённых районах {now} (было {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Жильё: без жилья {n} {n:человек|человека|человек}, а в домах есть место ещё для {rooms} {rooms:семьи|семей|семей}.",
	["Housing: {n} {n:person is|people are} without a home."] = "Жильё: без жилья {n} {n:человек|человека|человек}.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Работа: без работы {n} {n:человек|человека|человек}, а {jobs:свободна|свободны|свободно} {jobs} {jobs:вакансия|вакансии|вакансий}, и {jobs:там|везде|везде} нужно образование.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Работа: без работы {n} {n:человек|человека|человек}, хотя {jobs:свободна|свободны|свободно} {jobs} {jobs:вакансия|вакансии|вакансий} без требований к образованию.",
	["Work: {n} {n:person is|people are} without work."] = "Работа: без работы {n} {n:человек|человека|человек}.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Здравоохранение: без хорошего лечения {n} {n:человек|человека|человек}{share}.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Питание: плохо {n:питается|питаются|питаются} {n} {n:человек|человека|человек}{share}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "Нехватка еды сыграла роль в {n} {n:смерти|смертях|смертях}.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Безопасность: в опасности {n} {n:человек|человека|человек}{share}.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Снова в нужде: в этом году после помощи в нужду {n:вернулся|вернулись|вернулись} {n} {n:человек|человека|человек} ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "Не дождались помощи: в этом году {died:умер|умерли|умерли} {died} {died:человек|человека|человек}.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "Не дождались помощи: в этом году с острова {left:уехал|уехали|уехали} {left} {left:человек|человека|человек}.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "Не дождались помощи: в этом году {died:умер|умерли|умерли} {died} {died:человек|человека|человек} и {left:уехал|уехали|уехали} с острова {left} {left:человек|человека|человек}.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "Средний заработок там ${pay}, а по всему острову ${all}.",
	["Longest wait on record: {list}."] = "Самое долгое ожидание по записям: {list}.",
	["Longest waits on record: {list}."] = "Самые долгие ожидания по записям: {list}.",
	["without a home for {months} {months:month|months}"] = "без жилья {months} {months:месяц|месяца|месяцев}",
	["without a home for {years} {years:year|years}"] = "без жилья {years} {years:год|года|лет}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "без жилья {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}",
	["without work for {months} {months:month|months}"] = "без работы {months} {months:месяц|месяца|месяцев}",
	["without work for {years} {years:year|years}"] = "без работы {years} {years:год|года|лет}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "без работы {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}",
	["poorly fed for {months} {months:month|months}"] = "с плохим питанием {months} {months:месяц|месяца|месяцев}",
	["poorly fed for {years} {years:year|years}"] = "с плохим питанием {years} {years:год|года|лет}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "с плохим питанием {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}",
	["without good health care for {months} {months:month|months}"] = "без хорошего лечения {months} {months:месяц|месяца|месяцев}",
	["without good health care for {years} {years:year|years}"] = "без хорошего лечения {years} {years:год|года|лет}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "без хорошего лечения {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}",
	["unsafe for {months} {months:month|months}"] = "в опасности {months} {months:месяц|месяца|месяцев}",
	["unsafe for {years} {years:year|years}"] = "в опасности {years} {years:год|года|лет}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "в опасности {years} {years:год|года|лет} и {months} {months:месяц|месяца|месяцев}",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Свобода: своей свободой {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Свобода: своей свободой {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Развлечения: развлечениями {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Развлечения: развлечениями {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Религия: положением религии {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Религия: положением религии {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Условия труда: своей работой {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Условия труда: своей работой {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Экология: окружающей средой {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Экология: окружающей средой {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Уважение: властью Эль Президенте {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Уважение: властью Эль Президенте {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Роскошь: предметами роскоши {n:доволен|довольны|довольны} {n} {n:человек|человека|человек}{share}.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Роскошь: предметами роскоши {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "За последние двенадцать месяцев {n:ликвидирован|ликвидированы|ликвидировано} {n} {n:человек|человека|человек}.",
	["No working building offers any."] = "Развлечений не предлагает ни одно работающее здание.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} из них {n:зарабатывает|зарабатывают|зарабатывают} меньше, чем стоит самый дешёвый вход: ${price}.",
	["No working church is open."] = "Ни одна церковь не работает.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Качество жилья: своим домом {n:недоволен|недовольны|недовольны} {n} {n:человек|человека|человек}{share}.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "За последние двенадцать месяцев {n:прошёл|прошли|прошло} {n} {n:протест|протеста|протестов}.",
	["No unmet need is on record."] = "Нерешённых нужд в записях нет.",
	["People"] = "Люди",
	["A few people"] = "Отдельные люди",
	["Some people"] = "Некоторые",
	["Many people"] = "Многие",
	["Most people"] = "Большинство людей",
	["Nearly all people"] = "Почти все",
	["All people"] = "Все",
	["{who} are afraid of the police."] = "{who} боятся полиции.",
	["{who} are afraid of the government."] = "{who} боятся властей.",
	["{who} are afraid to speak freely."] = "{who} боятся говорить свободно.",
	["{who} are protesting for their liberty."] = "{who} протестуют, требуя свободы.",
	["{who} are protesting in the streets."] = "{who} выходят на улицы с протестом.",
	["{who} do not feel free."] = "{who} не чувствуют себя свободными.",
	["{who} feel they have too little liberty."] = "{who} считают, что свободы им не хватает.",
	["{who} are afraid to speak their minds."] = "{who} боятся высказывать своё мнение.",
	["{who} watch what they say."] = "{who} следят за каждым своим словом.",
	["{who} are starving."] = "{who} голодают.",
	["{who} are dying of hunger."] = "{who} умирают от голода.",
	["{who} work and still go hungry."] = "{who} работают и всё равно голодают.",
	["{who} have work and not enough food."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} есть работа, но не хватает еды.",
	["{who} are not getting enough food."] = "{who} недоедают.",
	["{who} are poorly fed."] = "{who} плохо питаются.",
	["{who} are going hungry."] = "{who} ходят голодными.",
	["{who} are being left hungry."] = "{who} остаются без еды.",
	["{who} cannot afford fun."] = "{who} не могут позволить себе развлечения.",
	["{who} cannot afford a night out."] = "{who} не могут позволить себе вечер вне дома.",
	["{who} earn too little to get in anywhere fun."] = "{who} зарабатывают слишком мало, чтобы пойти туда, где весело.",
	["{who} have nowhere to go for fun."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} негде развлечься.",
	["{who} have nothing to do after work."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} нечем заняться после работы.",
	["{who} are unhappy with the entertainment."] = "{who} недовольны развлечениями.",
	["{who} are not having much fun."] = "{who} почти не веселятся.",
	["{who} are bored."] = "{who} скучают.",
	["{who} are not having any fun."] = "{who} совсем не веселятся.",
	["{who} have neither work nor a home."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет ни работы, ни жилья.",
	["{who} are out of work and out of doors."] = "{who} сидят без работы и без крыши над головой.",
	["{who} work and still have no home."] = "{who} работают и всё равно не имеют жилья.",
	["{who} have a job and no home."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} есть работа, но нет дома.",
	["{who} cannot afford the rent."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} не по карману плата за жильё.",
	["{who} earn too little for the homes that stand empty."] = "{who} зарабатывают слишком мало для домов, которые стоят пустыми.",
	["{who} are kept out of empty homes by the rent."] = "{who:Людей|Отдельных людей|Некоторых|Многих|Большинство людей|Почти всех|Всех} не пускает в пустые дома высокая плата за жильё.",
	["{who} have nowhere to live."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} негде жить.",
	["{who} have no home to go to."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет дома, куда можно вернуться.",
	["{who} are being left without a roof."] = "{who} остаются без крыши над головой.",
	["{who} are without a home."] = "{who} живут без жилья.",
	["{who} are living in shacks or in the open."] = "{who} живут в лачугах или под открытым небом.",
	["{who} are unhappy with their homes."] = "{who} недовольны своим жильём.",
	["{who} live in poor housing."] = "{who} живут в плохих домах.",
	["{who} cannot find work."] = "{who} не могут найти работу.",
	["{who} have no work to go to."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} некуда ходить на работу.",
	["{who} lack the schooling for the open jobs."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} не хватает образования для свободных мест.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} сидят без работы, пока вакансии ждут образованных.",
	["{who} are out of work."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет работы.",
	["{who} are without work."] = "{who} сидят без работы.",
	["{who} have been left without work."] = "{who} остались без работы.",
	["{who} are unhappy at work."] = "{who} несчастливы на работе.",
	["{who} dislike their jobs."] = "{who} не любят свою работу.",
	["{who} are dying for want of a doctor."] = "{who} умирают, потому что нет врача.",
	["{who} are dying of what a doctor could treat."] = "{who} умирают от того, что врач мог бы вылечить.",
	["{who} have no doctor to go to."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет врача, к которому можно пойти.",
	["{who} have no clinic to go to."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет поликлиники, куда можно пойти.",
	["{who} are without good health care."] = "{who} остаются без хорошего лечения.",
	["{who} cannot get good health care."] = "{who} не могут получить хорошее лечение.",
	["{who} are waiting for a doctor."] = "{who} ждут врача.",
	["{who} are left to get well on their own."] = "{who} вынуждены поправляться без чужой помощи.",
	["{who} are being shot dead by criminals."] = "{who} гибнут от пуль преступников.",
	["{who} are dying in robberies."] = "{who} гибнут при грабежах.",
	["{who} do not feel safe from crime."] = "{who} не чувствуют себя защищёнными от преступников.",
	["{who} worry about crime."] = "{who} тревожатся из-за преступности.",
	["{who} are afraid of crime."] = "{who} боятся преступников.",
	["{who} live in fear of crime."] = "{who} живут в страхе перед преступностью.",
	["{who} live where crime is high."] = "{who} живут там, где преступность высока.",
	["{who} have their homes in high-crime areas."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} дом в криминальном районе.",
	["{who} have no church to go to."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} нет церкви, куда можно пойти.",
	["{who} have nowhere to pray."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} негде помолиться.",
	["{who} are unhappy with the churches."] = "{who} недовольны церквями.",
	["{who} want more from their churches."] = "{who} ждут от церквей большего.",
	["{who} are unhappy with their surroundings."] = "{who} недовольны тем, что их окружает.",
	["{who} are unhappy with the state of the island."] = "{who} недовольны состоянием острова.",
	["{who} live in dirty surroundings."] = "{who} живут в грязи.",
	["{who} live in polluted areas."] = "{who} живут в загрязнённых районах.",
	["{who} have pollution at the door."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} грязь и дым прямо у порога.",
	["{who} breathe bad air at home."] = "{who} дышат дома плохим воздухом.",
	["{who} have little respect for El Presidente."] = "{who} почти не уважают Эль Президенте.",
	["{who} do not trust El Presidente."] = "{who} не доверяют Эль Президенте.",
	["{who} go without small luxuries."] = "{who} обходятся без маленьких радостей.",
	["{who} cannot buy anything nice."] = "{who} не могут купить себе ничего приятного.",
	["{who} are dying while they wait."] = "{who} умирают, так и не дождавшись.",
	["{who} are dying still in need."] = "{who} умирают, всё ещё нуждаясь.",
	["{who} are leaving the island still in need."] = "{who} уезжают с острова, так и не получив помощи.",
	["{who} are giving up and leaving."] = "{who} опускают руки и уезжают.",
	["{who} are back in need after being helped."] = "{who} после помощи снова оказались в нужде.",
	["{who} are slipping back into need."] = "{who} опять скатываются в нужду.",
	["People have fewer jobs to choose from."] = "У людей стало меньше выбора работы.",
	["People are seeing jobs disappear."] = "Люди видят, как исчезают рабочие места.",
	["{who} were helped and are back in need within the year."] = "{who} получили помощь, но не прошло и года, как они снова в нужде.",
	["{who} did not stay helped for a year."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} помощи не хватило на год.",
	["People have been waiting for years."] = "Люди ждут уже годами.",
	["People have waited years for help."] = "Люди годами ждут помощи.",
	["People have been waiting for more than a year."] = "Люди ждут уже больше года.",
	["People have waited more than a year for help."] = "Люди ждут помощи больше года.",
	["People are in need in greater numbers than last year."] = "Нуждающихся стало больше, чем в прошлом году.",
	["People are worse off than last year."] = "Людям живётся хуже, чем в прошлом году.",
	["People are falling into need fast."] = "Люди быстро впадают в нужду.",
	["People are all out of need."] = "Никто из людей не нуждается.",
	["People have what they need, every one of them."] = "У всех людей есть всё необходимое.",
	["{who} are moving into homes."] = "{who} въезжают в дома.",
	["{who} are finding homes."] = "{who} находят жильё.",
	["{who} are finding work."] = "{who} находят работу.",
	["{who} are getting jobs."] = "{who} устраиваются на работу.",
	["{who} are eating better."] = "{who} стали лучше питаться.",
	["{who} are getting enough food again."] = "{who} снова едят досыта.",
	["{who} are getting health care."] = "{who} получают лечение.",
	["{who} are getting to a doctor."] = "{who} попадают к врачу.",
	["{who} are safer from crime."] = "{who} теперь лучше защищены от преступников.",
	["{who} feel safer."] = "{who} чувствуют себя спокойнее.",
	["{who} were helped a year ago and are still out of need."] = "{who} получили помощь год назад и с тех пор не нуждаются.",
	["{who} have been out of need for a whole year."] = "{who} уже целый год не знают нужды.",
	["{who} have more jobs to choose from."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} стало больше выбора работы.",
	["{who} are seeing new jobs open."] = "{who} видят, как открываются новые рабочие места.",
	["{who} live where crime is low."] = "{who} живут там, где преступность низка.",
	["{who} have their homes in safer areas."] = "У {who:людей|отдельных людей|некоторых|многих|большинства людей|почти всех|всех} дом в спокойном районе.",
	["People are staying out of need."] = "Люди больше не возвращаются в нужду.",
	["People are not slipping back."] = "Люди не скатываются обратно.",
	["People are in need in smaller numbers than last year."] = "Нуждающихся стало меньше, чем в прошлом году.",
	["People are better off than last year."] = "Людям живётся лучше, чем в прошлом году.",
	["People all have a home."] = "У всех людей есть жильё.",
	["People all have work."] = "У всех людей есть работа.",
	["People all have enough to eat."] = "Всем людям хватает еды.",
	["People all have good health care."] = "Всем людям доступно хорошее лечение.",
	["People all feel safe enough."] = "Все люди чувствуют себя в достаточной безопасности.",
	["{who} are happy with the entertainment."] = "{who} довольны развлечениями.",
	["{who} are having fun."] = "{who} весело проводят время.",
	["{who} are enjoying themselves."] = "{who} отдыхают в своё удовольствие.",
	["{who} are happy with their liberty."] = "{who} довольны своей свободой.",
	["{who} feel free."] = "{who} чувствуют себя свободными.",
	["{who} speak their minds."] = "{who} говорят то, что думают.",
	["{who} are happy at work."] = "{who} счастливы на работе.",
	["{who} like their jobs."] = "{who} любят свою работу.",
	["{who} are happy with their homes."] = "{who} довольны своим жильём.",
	["{who} like their homes."] = "{who:Людям|Отдельным людям|Некоторым|Многим|Большинству людей|Почти всем|Всем} нравятся их дома.",
	["{who} are happy with their churches."] = "{who} довольны церквями.",
	["{who} are happy with their surroundings."] = "{who} довольны тем, что их окружает.",
	["{who} live on a clean island."] = "{who} живут на чистом острове.",
	["{who} respect El Presidente."] = "{who} уважают Эль Президенте.",
	["{who} trust El Presidente."] = "{who} доверяют Эль Президенте.",
}
WORDS["spanish"] = {
	["People in Need"] = "Personas necesitadas",
	["Without a Home"] = "Sin vivienda",
	["Without Work"] = "Sin trabajo",
	["Poor Food"] = "Mala alimentación",
	["Poor Health Care"] = "Mala sanidad",
	["Unsafe"] = "Inseguridad",
	["People Helped (12 Months)"] = "Personas ayudadas (12 meses)",
	["Back in Need (12 Months)"] = "Necesitadas otra vez (12 meses)",
	["Left or Died in Need (12 Months)"] = "Se fueron o murieron (12 meses)",
	["Report on Needs Met"] = "Informe: necesidades cubiertas",
	["Report on Needs Unmet"] = "Informe: necesidades sin cubrir",
	["Where People Live"] = "Dónde vive la gente",
	["Help That Lasted a Year"] = "Ayuda que duró un año",
	["Incarceration"] = "Encarcelamiento",
	["{percent}%"] = "{percent}%",
	["In High-Crime Areas"] = "En zonas peligrosas",
	["In Areas Between"] = "En zonas intermedias",
	["In Safer Areas"] = "En zonas más seguras",
	["No Home at All"] = "Sin ningún techo",
	["In Polluted Areas"] = "En zonas contaminadas",
	["Who Lives Where"] = "Quién vive dónde",
	["People in Prison"] = "Personas presas",
	["Turned to Crime (12 Months)"] = "Pasaron a delinquir (12 meses)",
	["Sent to Prison (12 Months)"] = "Enviadas a la cárcel (12 meses)",
	["Had Been There Before (12 Months)"] = "Ya habían estado antes (12 meses)",
	["Released (12 Months)"] = "Salieron en libertad (12 meses)",
	["The Year Before Prison"] = "El año antes de la cárcel",
	["After Prison"] = "Después de la cárcel",
	["Jobs Created (12 Months)"] = "Empleos creados (12 meses)",
	["Jobs Lost (12 Months)"] = "Empleos perdidos (12 meses)",
	["Found Work (12 Months)"] = "Hallaron trabajo (12 meses)",
	["People Helped"] = "Personas ayudadas",
	["Back in Need"] = "Necesitadas otra vez",
	["Left or Died in Need"] = "Se fueron o murieron necesitadas",
	["Jobs Created and Lost"] = "Empleos creados y perdidos",
	["Turned to Crime"] = "Pasaron a delinquir",
	["{a}, {b}"] = "{a}, {b}",
	["{a} or {b}"] = "{a} o {b}",
	["{a}, and others"] = "{a} y otros",
	["{name} {n}"] = "{name} {n}",
	["({percent}%)"] = "({percent}%)",
	["a home {n}"] = "vivienda {n}",
	["work {n}"] = "trabajo {n}",
	["food {n}"] = "comida {n}",
	["health care {n}"] = "sanidad {n}",
	["safety {n}"] = "seguridad {n}",
	["This year's first count is made at the end of the month."] = "El primer recuento de este año se hace a final de mes.",
	["The count begins next month."] = "El recuento empieza el mes que viene.",
	["No record at present."] = "Por ahora no hay registro.",
	["{n} of {all} {all:person|people} {n:is|are} recorded in need, because they have no home, no work, or poor food, health care or safety."] = "{n} de {all} {all:persona|personas} {n:consta como necesitada|constan como necesitadas}, porque no {n:tiene|tienen} vivienda o trabajo, o porque su alimentación, su atención médica o su seguridad son malas.",
	["No one on the island is recorded in need."] = "En la isla no consta nadie con necesidades.",
	["Every person is checked once a month, and food, health care and safety are recorded as poor when the person's own satisfaction is under {line}, which is where the game's numbers turn red."] = "Cada persona se revisa una vez al mes, y la alimentación, la atención médica y la seguridad constan como malas cuando su propia satisfacción está por debajo de {line}, que es donde las cifras del juego se ponen en rojo.",
	["Click a row for the record behind its number, and tick a box to draw it on the graph."] = "Haz clic en una fila para ver el registro que hay detrás de su cifra y marca una casilla para dibujarla en la gráfica.",
	["{n} {n:person is|people are} recorded without a home, which means no home at all or a shack."] = "{n} {n:persona consta|personas constan} sin vivienda, es decir, sin ningún techo o en una chabola.",
	["{n} {n:person is|people are} recorded without work."] = "{n} {n:persona consta|personas constan} sin trabajo.",
	["{n} {n:person is|people are} recorded poorly fed, since their own satisfaction with food is under {line}."] = "{n} {n:persona consta como mal alimentada|personas constan como mal alimentadas}, porque su propia satisfacción con la comida está por debajo de {line}.",
	["{n} {n:person is|people are} recorded without good health care, since their own satisfaction with it is under {line}."] = "{n} {n:persona consta|personas constan} sin buena atención médica, porque su propia satisfacción con ella está por debajo de {line}.",
	["{n} {n:person is|people are} recorded unsafe, since their own satisfaction with safety from crime is under {line}."] = "{n} {n:persona consta|personas constan} en situación de inseguridad, porque su propia satisfacción con la seguridad frente a la delincuencia está por debajo de {line}.",
	["No one is recorded without a home."] = "No consta nadie sin vivienda.",
	["No one is recorded without work."] = "No consta nadie sin trabajo.",
	["No one is recorded poorly fed."] = "No consta nadie mal alimentado.",
	["No one is recorded without good health care."] = "No consta nadie sin buena atención médica.",
	["No one is recorded unsafe."] = "No consta nadie en situación de inseguridad.",
	["The longest wait on record is {months} {months:month|months}."] = "La espera más larga registrada es de {months} {months:mes|meses}.",
	["The longest wait on record is {years} {years:year|years}."] = "La espera más larga registrada es de {years} {years:año|años}.",
	["The longest wait on record is {years} {years:year|years} and {months} {months:month|months}."] = "La espera más larga registrada es de {years} {years:año|años} y {months} {months:mes|meses}.",
	["This year {helped} {helped:person has|people have} been helped, {new} {new:has|have} newly come into need, and {back} {back:has|have} come back into need after being helped."] = "Este año se ha ayudado a {helped} {helped:persona|personas}, {new} {new:ha|han} empezado a pasar necesidad y {back} {back:ha|han} vuelto a pasarla después de recibir ayuda.",
	["{n} {n:person is|people are} no longer looking, because they are at school, retired, or expecting a child."] = "{n} {n:persona ya no busca trabajo, porque estudia, se ha jubilado o espera|personas ya no buscan trabajo, porque estudian, se han jubilado o esperan} un hijo.",
	["{n} {n:person|people} turned to crime."] = "{n} {n:persona ha pasado|personas han pasado} a delinquir.",
	["{died} {died:person|people} died and {left} left the island while they were still waiting."] = "{died} {died:persona murió|personas murieron} y {left} {left:se fue|se fueron} de la isla mientras todavía esperaban.",
	["The homes on the island have room for {n} more {n:family|families}."] = "En las viviendas de la isla hay sitio para {n} {n:familia|familias} más.",
	["No home on the island has room for another family."] = "En ninguna vivienda de la isla hay sitio para otra familia.",
	["Every adult without a home earns enough to be admitted to at least one open home."] = "Todas las personas adultas sin vivienda ganan lo suficiente para que las admitan al menos en una vivienda con sitio libre.",
	["The one adult without a home earns too little to be admitted to any open home."] = "La única persona adulta sin vivienda gana demasiado poco para que la admitan en alguna vivienda con sitio libre.",
	["None of the {adults} adults without a home earns enough to be admitted to any open home."] = "Ninguna de las {adults} personas adultas sin vivienda gana lo suficiente para que la admitan en alguna vivienda con sitio libre.",
	["{n} of the {adults} adults without a home {n:earns|earn} too little to be admitted to any open home."] = "{n} de las {adults} personas adultas sin vivienda {n:gana demasiado poco para que la admitan|ganan demasiado poco para que las admitan} en alguna vivienda con sitio libre.",
	["This is because a household's pay must be three times the rent."] = "Esto se debe a que los ingresos de un hogar tienen que ser el triple del alquiler.",
	["People moved into these homes this year: {list}."] = "Este año ha entrado gente a vivir en estas viviendas: {list}.",
	["{n} {n:person was|people were} born on the island or arrived this year."] = "{n} {n:persona ha nacido en la isla o ha llegado|personas han nacido en la isla o han llegado} este año.",
	["The almanac's own Homeless number is {n} at present, because it counts one person per household while this row counts every person."] = "La cifra \"Sin techo\" del almanaque es ahora {n}, porque cuenta una persona por hogar, mientras que esta fila cuenta a todas las personas.",
	["{n} {n:job is|jobs are} open, including {plain} that {plain:requires|require} no schooling."] = "Hay {n} {n:puesto libre|puestos libres}, entre ellos {plain} que no {plain:exige|exigen} estudios.",
	["No job on the island is open."] = "No hay ningún puesto libre en la isla.",
	["This year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "Este año se {made:ha creado|han creado} {made} {made:puesto|puestos} de trabajo y se {lost:ha perdido|han perdido} {lost}.",
	["{n} {n:person lives|people live} by crime and {n:is|are} not counted among the people without work."] = "{n} {n:persona vive del delito y no se cuenta|personas viven del delito y no se cuentan} entre las personas sin trabajo.",
	["People went without {n} {n:meal|meals} in the last twelve months."] = "En los últimos doce meses la gente se ha quedado sin {n} {n:comida|comidas}.",
	["In that time, lack of food played a part in {n} {n:death|deaths}."] = "En ese tiempo, la falta de comida influyó en {n} {n:muerte|muertes}.",
	["Poor health care played a part in {n} {n:death|deaths} in the last twelve months."] = "La mala atención médica influyó en {n} {n:muerte|muertes} en los últimos doce meses.",
	["{n} {n:person has|people have} a home where safety is under {line}."] = "{n} {n:persona tiene|personas tienen} su casa donde la seguridad está por debajo de {line}.",
	["Criminals shot {n} {n:person|people} dead in the last twelve months."] = "En los últimos doce meses los delincuentes mataron a tiros a {n} {n:persona|personas}.",
	["People Helped records each person who was in need last month and is no longer in need this month."] = "\"Personas ayudadas\" recoge a cada persona que el mes pasado tenía una necesidad y este mes ya no la tiene.",
	["Back in Need records each person who was helped and is in the same need again."] = "\"Necesitadas otra vez\" recoge a cada persona que recibió ayuda y vuelve a tener la misma necesidad.",
	["In the last twelve months it was {n} {n:person|people}."] = "En los últimos doce meses, la cifra fue de {n} {n:persona|personas}.",
	["This year it is {n} {n:person|people} so far."] = "Este año son por ahora {n} {n:persona|personas}.",
	["By need: {list}."] = "Por necesidad: {list}.",
	["Last year it was {n} {n:person|people}."] = "El año pasado fueron {n} {n:persona|personas}.",
	["People stay on record after they are helped."] = "Las personas siguen en el registro después de recibir ayuda.",
	["A person who is helped is checked on for twelve months, and the help has lasted if the same need does not come back in that time."] = "A cada persona ayudada se la sigue durante doce meses, y la ayuda ha durado si en ese tiempo no vuelve a tener la misma necesidad.",
	["Counted this year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "En el recuento de este año, la ayuda duró un año entero en {n} de {all} {all:persona|personas}{share}.",
	["Help lasted a full year for {n} of {all} {all:person|people}{share}."] = "La ayuda duró un año entero en {n} de {all} {all:persona|personas}{share}.",
	["No one's twelve months are up yet this year, and no one has come back into need before that."] = "Este año todavía no se han cumplido los doce meses de nadie, y nadie ha vuelto a pasar necesidad antes de cumplirlos.",
	["{n} {n:person was|people were} back in need sooner, after {months} {months:month|months} on average."] = "{n} {n:persona volvió|personas volvieron} a pasar necesidad antes, al cabo de {months} {months:mes|meses} de media.",
	["Counted last year, help lasted a full year for {n} of {all} {all:person|people}{share}."] = "En el recuento del año pasado, la ayuda duró un año entero en {n} de {all} {all:persona|personas}{share}.",
	["Left or Died in Need records each person who died, or left the island, while still in need."] = "\"Se fueron o murieron necesitadas\" recoge a cada persona que murió o se fue de la isla cuando todavía tenía una necesidad.",
	["In the last twelve months {died} {died:person|people} died and {left} left the island."] = "En los últimos doce meses {died} {died:persona murió|personas murieron} y {left} {left:se fue|se fueron} de la isla.",
	["This year {died} {died:person has|people have} died and {left} {left:has|have} left the island."] = "Este año {died} {died:persona ha muerto|personas han muerto} y {left} {left:se ha ido|se han ido} de la isla.",
	["Those who died were in need of: {list}."] = "Las personas que murieron necesitaban: {list}.",
	["Those who left were in need of: {list}."] = "Las personas que se fueron necesitaban: {list}.",
	["Last year {died} {died:person|people} died and {left} left the island."] = "El año pasado {died} {died:persona murió|personas murieron} y {left} {left:se fue|se fueron} de la isla.",
	["A job is created when a workplace opens or makes room for more workers, and lost when it closes or cuts places. Workplaces are checked once a month."] = "Un puesto de trabajo se crea cuando un centro de trabajo abre o amplía su plantilla, y se pierde cuando cierra o recorta puestos. Los centros de trabajo se revisan una vez al mes.",
	["In the last twelve months {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost, while {found} {found:person|people} found work and {crime} turned to crime."] = "En los últimos doce meses se {made:ha creado|han creado} {made} {made:puesto|puestos} de trabajo y se {lost:ha perdido|han perdido} {lost}, mientras que {found} {found:persona encontró|personas encontraron} trabajo y {crime} {crime:pasó|pasaron} a delinquir.",
	["Jobs were created at: {list}."] = "Se crearon puestos en: {list}.",
	["Jobs were lost at: {list}."] = "Se perdieron puestos en: {list}.",
	["Last year {made} {made:job was|jobs were} created and {lost} {lost:was|were} lost."] = "El año pasado se {made:creó|crearon} {made} {made:puesto|puestos} de trabajo y se {lost:perdió|perdieron} {lost}.",
	["This year {found} {found:person|people} found work and {crime} turned to crime, while {n} {n:is|are} without work at present."] = "Este año {found} {found:persona ha encontrado|personas han encontrado} trabajo y {crime} {crime:ha pasado|han pasado} a delinquir, mientras que ahora {n} {n:está|están} sin trabajo.",
	["People are counted by the ground their home stands on."] = "Cada persona se cuenta según el terreno en el que está su casa.",
	["High-crime areas: {n} {n:person has|people have} a home there{share}."] = "Zonas peligrosas: {n} {n:persona tiene|personas tienen} allí su casa{share}.",
	["Areas between: {n} {n:person has|people have} a home there{share}."] = "Zonas intermedias: {n} {n:persona tiene|personas tienen} allí su casa{share}.",
	["Safer areas: {n} {n:person has|people have} a home there{share}."] = "Zonas más seguras: {n} {n:persona tiene|personas tienen} allí su casa{share}.",
	["Polluted areas: {n} {n:person has|people have} a home there{share}."] = "Zonas contaminadas: {n} {n:persona tiene|personas tienen} allí su casa{share}.",
	["That is {children} {children:child|children}, {adults} {adults:adult|adults} and {retired} retired {retired:person|people}."] = "Por edades: {children} {children:niño|niños}, {adults} {adults:adulto|adultos} y {retired} {retired:jubilado|jubilados}.",
	["The average pay is ${pay}."] = "El sueldo medio es de {pay} $.",
	["Of the lowest-paid third of workers, {low_crime}% live in high-crime areas and {low_safe}% in safer areas, while of the best-paid third it is {top_crime}% and {top_safe}%."] = "En el tercio de trabajadores que menos gana, el {low_crime}% vive en zonas peligrosas y el {low_safe}% en zonas más seguras, mientras que en el tercio que más gana son el {top_crime}% y el {top_safe}%.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is under {line}."] = "{n} {n:persona|personas}{share} {n:tiene|tienen} su casa donde la cifra de seguridad del juego está por debajo de {line}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is from {line} to {top}."] = "{n} {n:persona|personas}{share} {n:tiene|tienen} su casa donde la cifra de seguridad del juego está entre {line} y {top}.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for safety is {line} or more."] = "{n} {n:persona|personas}{share} {n:tiene|tienen} su casa donde la cifra de seguridad del juego es de {line} o más.",
	["{n} {n:person|people}{share} {n:has|have} a home where the game's number for pollution is {line} or more."] = "{n} {n:persona|personas}{share} {n:tiene|tienen} su casa donde la cifra de polución del juego es de {line} o más.",
	["No one has a home where the game's number for safety is under {line}."] = "Nadie tiene su casa donde la cifra de seguridad del juego está por debajo de {line}.",
	["No one has a home where the game's number for safety is from {line} to {top}."] = "Nadie tiene su casa donde la cifra de seguridad del juego está entre {line} y {top}.",
	["No one has a home where the game's number for safety is {line} or more."] = "Nadie tiene su casa donde la cifra de seguridad del juego es de {line} o más.",
	["No one has a home where the game's number for pollution is {line} or more."] = "Nadie tiene su casa donde la cifra de polución del juego es de {line} o más.",
	["On the whole island it is ${pay}."] = "En toda la isla es de {pay} $.",
	["People by kind of home: {list}."] = "Personas según el tipo de vivienda: {list}.",
	["Of the lowest-paid third of workers, {low}% live here, while of the best-paid third it is {top}%."] = "En el tercio de trabajadores que menos gana, el {low}% vive aquí, mientras que en el tercio que más gana es el {top}%.",
	["In an average month last year it was {n} {n:person|people}."] = "En un mes medio del año pasado eran {n} {n:persona|personas}.",
	["Incarceration records people in prisons, dungeons and labor camps, and it is counted neither as a need nor as help."] = "\"Encarcelamiento\" recoge a las personas que están en prisiones, mazmorras y campamentos de trabajos forzados, y no se cuenta ni como necesidad ni como ayuda.",
	["No one is in prison at present."] = "Ahora no hay nadie en la cárcel.",
	["{n} of {all} {all:person|people}{share} {n:is|are} in prison at present, {crime} for crime and {other} on other grounds."] = "{n} de {all} {all:persona|personas}{share} {n:está|están} ahora en la cárcel, {crime} por delinquir y {other} por otros motivos.",
	["{n} {n:person is|people are} under arrest and on the way there."] = "{n} {n:persona detenida va|personas detenidas van} de camino a la cárcel.",
	["In the last twelve months {n} {n:person was|people were} sent to prison and {released} {released:was|were} released. Of those sent, {again} had been there before."] = "En los últimos doce meses {n} {n:persona fue enviada|personas fueron enviadas} a la cárcel y {released} {released:salió|salieron} en libertad. De las enviadas, {again} ya {again:había|habían} estado antes.",
	["{n} {n:child has|children have} a parent in prison."] = "{n} {n:niño tiene|niños tienen} a su padre o a su madre en la cárcel.",
	["There {n:is|are} {n} {n:place|places} with a guard on duty, and {taken} {taken:is|are} taken."] = "Hay {n} {n:plaza|plazas} con guardia de servicio, y {taken} {taken:está ocupada|están ocupadas}.",
	["The term for a person sent there today is: {list}."] = "La pena para quien ingrese hoy es: {list}.",
	["{n} {n:person has|people have} died in prison this year."] = "{n} {n:persona ha muerto|personas han muerto} en la cárcel este año.",
	["{name} {years} {years:year|years}"] = "{name} {years} {years:año|años}",
	["{name} ({mode}) {years} {years:year|years}"] = "{name} ({mode}) {years} {years:año|años}",
	["{name} for life"] = "{name} de por vida",
	["Crime is recorded as a line of work, since it is what people live by when a job has not worked out. It is kept apart from jobs and is not counted as help."] = "La delincuencia se anota como un tipo de trabajo, porque es de lo que vive la gente cuando no ha tenido suerte con el empleo. Se lleva aparte de los empleos y no se cuenta como ayuda.",
	["{n} {n:person lives|people live} by crime at present. In the last twelve months {turned} {turned:person|people} turned to crime and {found} found a job."] = "{n} {n:persona vive|personas viven} ahora del delito. En los últimos doce meses {turned} {turned:persona pasó|personas pasaron} a delinquir y {found} {found:encontró|encontraron} trabajo.",
	["{n} {n:job is|jobs are} open at present, including {plain} that {plain:requires|require} no schooling."] = "Ahora hay {n} {n:puesto libre|puestos libres}, entre ellos {plain} que no {plain:exige|exigen} estudios.",
	["{n} {n:person is|people are} without work."] = "{n} {n:persona está|personas están} sin trabajo.",
	["This is what they had gone without in the twelve months before, compared with all other adults:"] = "Esto es lo que les había faltado en los doce meses anteriores, comparado con todos los demás adultos:",
	["Before they turned to crime, they had been without work for {months} {months:month|months} on average."] = "Antes de pasar a delinquir, habían estado sin trabajo {months} {months:mes|meses} de media.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} on average."] = "Antes de pasar a delinquir, habían estado sin trabajo {years} {years:año|años} de media.",
	["Before they turned to crime, they had been without work for {years} {years:year|years} and {months} {months:month|months} on average."] = "Antes de pasar a delinquir, habían estado sin trabajo {years} {years:año|años} y {months} {months:mes|meses} de media.",
	["Without a home: {n} of {all}{share}, compared with {others}% of other adults."] = "Sin vivienda: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Without work: {n} of {all}{share}, compared with {others}% of other adults."] = "Sin trabajo: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Poor food: {n} of {all}{share}, compared with {others}% of other adults."] = "Mala alimentación: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Poor health care: {n} of {all}{share}, compared with {others}% of other adults."] = "Mala sanidad: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Unsafe: {n} of {all}{share}, compared with {others}% of other adults."] = "Inseguridad: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Two or more of these: {n} of {all}{share}, compared with {others}% of other adults."] = "Dos o más de estas carencias: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["No schooling: {n} of {all}{share}, compared with {others}% of other adults."] = "Sin estudios: {n} de {all}{share}, frente al {others}% de los demás adultos.",
	["Fewer than {n} people are on record, which is too few to compare."] = "Constan menos de {n} personas, demasiado pocas para comparar.",
	["The people in prison at present went in before this record began, so the year before is not known."] = "Las personas que están ahora en la cárcel entraron antes de que empezara este registro, así que no se sabe cómo fue su año anterior.",
	["This is what people in prison had gone without at any time in the twelve months before they turned to crime, or before they went in if they were arrested on other grounds. All other adults are counted over the last twelve months."] = "Esto es lo que les había faltado a las personas presas en algún momento de los doce meses antes de que pasaran a delinquir, o antes de ingresar si las detuvieron por otros motivos. Para los demás adultos se cuentan los últimos doce meses.",
	["This is on record for {n} of {all}."] = "Este dato consta para {n} de {all}.",
	["Only people without a job turn to crime, so work stands high here for anyone arrested for crime."] = "Solo pasa a delinquir quien no tiene trabajo, por eso la cifra de \"Sin trabajo\" es alta aquí entre las personas detenidas por delinquir.",
	["A difference does not prove a cause."] = "Una diferencia no demuestra una causa.",
	["No one has been released since this record began."] = "Nadie ha salido en libertad desde que empezó este registro.",
	["Of the people who were released, {n} {n:lives|live} on the island at present."] = "De las personas que salieron en libertad, {n} {n:vive|viven} ahora en la isla.",
	["{n} of {all}{share} {n:has|have} a job or {n:is|are} retired."] = "{n} de {all}{share} {n:tiene trabajo o está jubilada|tienen trabajo o están jubiladas}.",
	["{n} of {all}{share} {n:has|have} a home."] = "{n} de {all}{share} {n:tiene|tienen} vivienda.",
	["{n} of {all}{share} {n:has|have} both."] = "{n} de {all}{share} {n:tiene|tienen} las dos cosas.",
	["{n} {n:person has|people have} been sent to prison more than once."] = "{n} {n:persona ha sido enviada|personas han sido enviadas} a la cárcel más de una vez.",
	["{n} {n:person has|people have} been helped this year ({list})."] = "Este año se ha ayudado a {n} {n:persona|personas} ({list}).",
	["No one is recorded {list}."] = "No consta nadie {list}.",
	["without a home"] = "sin vivienda",
	["without work"] = "sin trabajo",
	["poorly fed"] = "mal alimentado",
	["without good health care"] = "sin buena atención médica",
	["unsafe"] = "sin seguridad",
	["No one who was helped has returned to need this year."] = "Nadie que haya recibido ayuda ha vuelto a pasar necesidad este año.",
	["No one died or left the island while in need this year."] = "Este año no ha muerto ni se ha ido de la isla nadie con necesidades.",
	["{n} {n:job that requires|jobs that require} no schooling {n:is|are} open."] = "Hay {n} {n:puesto libre que no exige|puestos libres que no exigen} estudios.",
	["Nothing to report yet."] = "Todavía no hay nada de lo que informar.",
	["These numbers are up since last year: {list}."] = "Estas cifras han subido desde el año pasado: {list}.",
	["These numbers are down since last year: {list}."] = "Estas cifras han bajado desde el año pasado: {list}.",
	["{now} {now:person is|people are} in need, down from {last} last year."] = "{now} {now:persona pasa|personas pasan} necesidad, menos que el año pasado ({last}).",
	["{now} {now:person is|people are} in need, up from {last} last year."] = "{now} {now:persona pasa|personas pasan} necesidad, más que el año pasado ({last}).",
	["without a home {now} (from {last})"] = "sin vivienda {now} (antes {last})",
	["without work {now} (from {last})"] = "sin trabajo {now} (antes {last})",
	["poorly fed {now} (from {last})"] = "con mala alimentación {now} (antes {last})",
	["without good health care {now} (from {last})"] = "sin buena atención médica {now} (antes {last})",
	["unsafe {now} (from {last})"] = "sin seguridad {now} (antes {last})",
	["living in high-crime areas {now} (from {last})"] = "en zonas peligrosas {now} (antes {last})",
	["living in polluted areas {now} (from {last})"] = "en zonas contaminadas {now} (antes {last})",
	["Housing: {n} {n:person is|people are} without a home while homes have room for {rooms} more {rooms:family|families}."] = "Vivienda: {n} {n:persona no tiene|personas no tienen} casa, mientras que en las viviendas hay sitio para {rooms} {rooms:familia|familias} más.",
	["Housing: {n} {n:person is|people are} without a home."] = "Vivienda: {n} {n:persona no tiene|personas no tienen} casa.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job is open, which requires|jobs are open, all of which require} schooling."] = "Trabajo: {n} {n:persona está|personas están} sin trabajo mientras hay {jobs} {jobs:puesto libre, que exige|puestos libres, y todos exigen} estudios.",
	["Work: {n} {n:person is|people are} without work while {jobs} {jobs:job that requires no schooling is|jobs that require no schooling are} open."] = "Trabajo: {n} {n:persona está|personas están} sin trabajo mientras hay {jobs} {jobs:puesto libre que no exige|puestos libres que no exigen} estudios.",
	["Work: {n} {n:person is|people are} without work."] = "Trabajo: {n} {n:persona está|personas están} sin trabajo.",
	["Health care: {n} {n:person is|people are} without good health care{share}."] = "Sanidad: {n} {n:persona no tiene|personas no tienen} buena atención médica{share}.",
	["Food: {n} {n:person is|people are} poorly fed{share}."] = "Alimentación: {n} {n:persona está mal alimentada|personas están mal alimentadas}{share}.",
	["Lack of food played a part in {n} {n:death|deaths}."] = "La falta de comida influyó en {n} {n:muerte|muertes}.",
	["Safety: {n} {n:person is|people are} unsafe{share}."] = "Seguridad: {n} {n:persona sufre|personas sufren} inseguridad{share}.",
	["Back in need: {n} {n:person who was helped has|people who were helped have} returned to need this year ({list})."] = "Necesitadas otra vez: {n} {n:persona que recibió ayuda ha|personas que recibieron ayuda han} vuelto a pasar necesidad este año ({list}).",
	["Left or died in need: {died} {died:person|people} died this year."] = "Se fueron o murieron necesitadas: {died} {died:persona ha muerto|personas han muerto} este año.",
	["Left or died in need: {left} {left:person|people} left the island this year."] = "Se fueron o murieron necesitadas: {left} {left:persona se ha ido|personas se han ido} de la isla este año.",
	["Left or died in need: {died} {died:person|people} died and {left} {left:person|people} left the island this year."] = "Se fueron o murieron necesitadas: {died} {died:persona ha muerto|personas han muerto} y {left} {left:persona se ha ido|personas se han ido} de la isla este año.",
	["The average pay there is ${pay}, while on the whole island it is ${all}."] = "El sueldo medio allí es de {pay} $, mientras que en toda la isla es de {all} $.",
	["Longest wait on record: {list}."] = "La espera más larga registrada: {list}.",
	["Longest waits on record: {list}."] = "Las esperas más largas registradas: {list}.",
	["without a home for {months} {months:month|months}"] = "sin vivienda durante {months} {months:mes|meses}",
	["without a home for {years} {years:year|years}"] = "sin vivienda durante {years} {years:año|años}",
	["without a home for {years} {years:year|years} and {months} {months:month|months}"] = "sin vivienda durante {years} {years:año|años} y {months} {months:mes|meses}",
	["without work for {months} {months:month|months}"] = "sin trabajo durante {months} {months:mes|meses}",
	["without work for {years} {years:year|years}"] = "sin trabajo durante {years} {years:año|años}",
	["without work for {years} {years:year|years} and {months} {months:month|months}"] = "sin trabajo durante {years} {years:año|años} y {months} {months:mes|meses}",
	["poorly fed for {months} {months:month|months}"] = "con mala alimentación durante {months} {months:mes|meses}",
	["poorly fed for {years} {years:year|years}"] = "con mala alimentación durante {years} {years:año|años}",
	["poorly fed for {years} {years:year|years} and {months} {months:month|months}"] = "con mala alimentación durante {years} {years:año|años} y {months} {months:mes|meses}",
	["without good health care for {months} {months:month|months}"] = "sin buena atención médica durante {months} {months:mes|meses}",
	["without good health care for {years} {years:year|years}"] = "sin buena atención médica durante {years} {years:año|años}",
	["without good health care for {years} {years:year|years} and {months} {months:month|months}"] = "sin buena atención médica durante {years} {years:año|años} y {months} {months:mes|meses}",
	["unsafe for {months} {months:month|months}"] = "sin seguridad durante {months} {months:mes|meses}",
	["unsafe for {years} {years:year|years}"] = "sin seguridad durante {years} {years:año|años}",
	["unsafe for {years} {years:year|years} and {months} {months:month|months}"] = "sin seguridad durante {years} {years:año|años} y {months} {months:mes|meses}",
	["Liberty: {n} {n:person is|people are} happy with their liberty{share}."] = "Libertad: {n} {n:persona está contenta|personas están contentas} con su libertad{share}.",
	["Liberty: {n} {n:person is|people are} unhappy with their liberty{share}."] = "Libertad: {n} {n:persona está descontenta|personas están descontentas} con su libertad{share}.",
	["Entertainment: {n} {n:person is|people are} happy with entertainment{share}."] = "Ocio: {n} {n:persona está contenta|personas están contentas} con el ocio{share}.",
	["Entertainment: {n} {n:person is|people are} unhappy with entertainment{share}."] = "Ocio: {n} {n:persona está descontenta|personas están descontentas} con el ocio{share}.",
	["Religion: {n} {n:person is|people are} happy with religion{share}."] = "Religión: {n} {n:persona está contenta|personas están contentas} con la religión{share}.",
	["Religion: {n} {n:person is|people are} unhappy with religion{share}."] = "Religión: {n} {n:persona está descontenta|personas están descontentas} con la religión{share}.",
	["Jobs: {n} {n:person is|people are} happy with their jobs{share}."] = "Empleo: {n} {n:persona está contenta|personas están contentas} con su trabajo{share}.",
	["Jobs: {n} {n:person is|people are} unhappy with their jobs{share}."] = "Empleo: {n} {n:persona está descontenta|personas están descontentas} con su trabajo{share}.",
	["Environment: {n} {n:person is|people are} happy with their surroundings{share}."] = "Medio ambiente: {n} {n:persona está contenta|personas están contentas} con su entorno{share}.",
	["Environment: {n} {n:person is|people are} unhappy with their surroundings{share}."] = "Medio ambiente: {n} {n:persona está descontenta|personas están descontentas} con su entorno{share}.",
	["Respect: {n} {n:person is|people are} happy with El Presidente{share}."] = "Respeto: {n} {n:persona está contenta|personas están contentas} con El Presidente{share}.",
	["Respect: {n} {n:person is|people are} unhappy with El Presidente{share}."] = "Respeto: {n} {n:persona está descontenta|personas están descontentas} con El Presidente{share}.",
	["Luxury: {n} {n:person is|people are} happy with luxury goods{share}."] = "Lujo: {n} {n:persona está contenta|personas están contentas} con los bienes de lujo{share}.",
	["Luxury: {n} {n:person is|people are} unhappy with luxury goods{share}."] = "Lujo: {n} {n:persona está descontenta|personas están descontentas} con los bienes de lujo{share}.",
	["{n} {n:person was|people were} eliminated in the last twelve months."] = "En los últimos doce meses {n} {n:persona fue eliminada|personas fueron eliminadas}.",
	["No working building offers any."] = "Ningún edificio en funcionamiento ofrece ocio.",
	["{n} of them earn less than the cheapest entrance, ${price}."] = "{n} de ellas {n:gana|ganan} menos de lo que cuesta la entrada más barata, {price} $.",
	["No working church is open."] = "No hay ninguna iglesia en funcionamiento.",
	["Housing quality: {n} {n:person with a home is|people with a home are} unhappy with it{share}."] = "Calidad de la vivienda: {n} {n:persona con casa está descontenta|personas con casa están descontentas} con ella{share}.",
	["There {n:was|were} {n} {n:protest|protests} in the last twelve months."] = "En los últimos doce meses ha habido {n} {n:protesta|protestas}.",
	["No unmet need is on record."] = "No consta ninguna necesidad sin cubrir.",
	["People"] = "Los habitantes",
	["A few people"] = "Unos pocos habitantes",
	["Some people"] = "Algunos habitantes",
	["Many people"] = "Muchos habitantes",
	["Most people"] = "La mayoría de los habitantes",
	["Nearly all people"] = "Casi todos los habitantes",
	["All people"] = "Todos los habitantes",
	["{who} are afraid of the police."] = "{who} tienen miedo de la policía.",
	["{who} are afraid of the government."] = "{who} tienen miedo del gobierno.",
	["{who} are afraid to speak freely."] = "{who} tienen miedo de hablar con libertad.",
	["{who} are protesting for their liberty."] = "{who} protestan por su libertad.",
	["{who} are protesting in the streets."] = "{who} protestan en las calles.",
	["{who} do not feel free."] = "{who} se sienten privados de libertad.",
	["{who} feel they have too little liberty."] = "{who} sienten que tienen muy poca libertad.",
	["{who} are afraid to speak their minds."] = "{who} temen decir lo que piensan.",
	["{who} watch what they say."] = "{who} miden sus palabras.",
	["{who} are starving."] = "{who} sufren un hambre extrema.",
	["{who} are dying of hunger."] = "{who} se están muriendo de hambre.",
	["{who} work and still go hungry."] = "{who} trabajan y aun así pasan hambre.",
	["{who} have work and not enough food."] = "{who} tienen trabajo, pero no comida suficiente.",
	["{who} are not getting enough food."] = "{who} reciben demasiado poca comida.",
	["{who} are poorly fed."] = "{who} están mal alimentados.",
	["{who} are going hungry."] = "{who} están pasando hambre.",
	["{who} are being left hungry."] = "{who} se están quedando sin comer.",
	["{who} cannot afford fun."] = "{who} carecen de dinero para divertirse.",
	["{who} cannot afford a night out."] = "{who} carecen de dinero para salir por la noche.",
	["{who} earn too little to get in anywhere fun."] = "{who} ganan demasiado poco para entrar en un local de ocio.",
	["{who} have nowhere to go for fun."] = "{who} carecen de un sitio donde divertirse.",
	["{who} have nothing to do after work."] = "{who} se quedan sin nada que hacer después del trabajo.",
	["{who} are unhappy with the entertainment."] = "{who} están descontentos con la oferta de ocio.",
	["{who} are not having much fun."] = "{who} se divierten poco.",
	["{who} are bored."] = "{who} se aburren.",
	["{who} are not having any fun."] = "{who} carecen de toda diversión.",
	["{who} have neither work nor a home."] = "{who} carecen de trabajo y de casa.",
	["{who} are out of work and out of doors."] = "{who} están sin trabajo y en la calle.",
	["{who} work and still have no home."] = "{who} trabajan y siguen sin casa.",
	["{who} have a job and no home."] = "{who} tienen empleo, pero no casa.",
	["{who} cannot afford the rent."] = "{who} son incapaces de pagar el alquiler.",
	["{who} earn too little for the homes that stand empty."] = "{who} ganan demasiado poco para las casas que siguen vacías.",
	["{who} are kept out of empty homes by the rent."] = "{who} se quedan fuera de las casas vacías a causa del alquiler.",
	["{who} have nowhere to live."] = "{who} carecen de un lugar donde vivir.",
	["{who} have no home to go to."] = "{who} carecen de un hogar al que volver.",
	["{who} are being left without a roof."] = "{who} se están quedando sin techo.",
	["{who} are without a home."] = "{who} están sin vivienda.",
	["{who} are living in shacks or in the open."] = "{who} viven en chabolas o a la intemperie.",
	["{who} are unhappy with their homes."] = "{who} están descontentos con su casa.",
	["{who} live in poor housing."] = "{who} viven en viviendas de mala calidad.",
	["{who} cannot find work."] = "{who} buscan trabajo sin encontrarlo.",
	["{who} have no work to go to."] = "{who} carecen de un trabajo al que ir.",
	["{who} lack the schooling for the open jobs."] = "{who} carecen de los estudios que piden los puestos libres.",
	["{who} are out of work while jobs wait for the schooled."] = "{who} están sin trabajo mientras hay puestos esperando a gente con estudios.",
	["{who} are out of work."] = "{who} están en paro.",
	["{who} are without work."] = "{who} están sin trabajo.",
	["{who} have been left without work."] = "{who} se han quedado sin trabajo.",
	["{who} are unhappy at work."] = "{who} están a disgusto en el trabajo.",
	["{who} dislike their jobs."] = "{who} están descontentos con su empleo.",
	["{who} are dying for want of a doctor."] = "{who} se están muriendo por falta de médico.",
	["{who} are dying of what a doctor could treat."] = "{who} se están muriendo de males que un médico podría curar.",
	["{who} have no doctor to go to."] = "{who} carecen de un médico al que acudir.",
	["{who} have no clinic to go to."] = "{who} carecen de una clínica a la que acudir.",
	["{who} are without good health care."] = "{who} carecen de buena atención médica.",
	["{who} cannot get good health care."] = "{who} se quedan sin buena atención médica.",
	["{who} are waiting for a doctor."] = "{who} están esperando a un médico.",
	["{who} are left to get well on their own."] = "{who} tienen que curarse por su cuenta.",
	["{who} are being shot dead by criminals."] = "{who} mueren a tiros a manos de los delincuentes.",
	["{who} are dying in robberies."] = "{who} están muriendo en atracos.",
	["{who} do not feel safe from crime."] = "{who} se sienten amenazados por la delincuencia.",
	["{who} worry about crime."] = "{who} están preocupados por la delincuencia.",
	["{who} are afraid of crime."] = "{who} tienen miedo de la delincuencia.",
	["{who} live in fear of crime."] = "{who} viven con temor a la delincuencia.",
	["{who} live where crime is high."] = "{who} viven donde hay mucha delincuencia.",
	["{who} have their homes in high-crime areas."] = "{who} tienen su casa en zonas peligrosas.",
	["{who} have no church to go to."] = "{who} carecen de una iglesia a la que ir.",
	["{who} have nowhere to pray."] = "{who} carecen de un lugar donde rezar.",
	["{who} are unhappy with the churches."] = "{who} están descontentos con las iglesias.",
	["{who} want more from their churches."] = "{who} esperan más de sus iglesias.",
	["{who} are unhappy with their surroundings."] = "{who} están descontentos con su entorno.",
	["{who} are unhappy with the state of the island."] = "{who} están descontentos con el estado de la isla.",
	["{who} live in dirty surroundings."] = "{who} viven rodeados de suciedad.",
	["{who} live in polluted areas."] = "{who} viven en zonas contaminadas.",
	["{who} have pollution at the door."] = "{who} tienen la polución a la puerta de casa.",
	["{who} breathe bad air at home."] = "{who} respiran aire malo en casa.",
	["{who} have little respect for El Presidente."] = "{who} sienten poco respeto por El Presidente.",
	["{who} do not trust El Presidente."] = "{who} desconfían de El Presidente.",
	["{who} go without small luxuries."] = "{who} viven sin pequeños lujos.",
	["{who} cannot buy anything nice."] = "{who} son incapaces de comprarse nada bonito.",
	["{who} are dying while they wait."] = "{who} se están muriendo mientras esperan.",
	["{who} are dying still in need."] = "{who} se están muriendo sin haber salido de la necesidad.",
	["{who} are leaving the island still in need."] = "{who} se van de la isla sin haber salido de la necesidad.",
	["{who} are giving up and leaving."] = "{who} se rinden y se marchan.",
	["{who} are back in need after being helped."] = "{who} vuelven a pasar necesidad después de recibir ayuda.",
	["{who} are slipping back into need."] = "{who} están recayendo en la necesidad.",
	["People have fewer jobs to choose from."] = "La gente tiene menos empleos entre los que elegir.",
	["People are seeing jobs disappear."] = "La gente está viendo desaparecer empleos.",
	["{who} were helped and are back in need within the year."] = "{who} recibieron ayuda y en menos de un año vuelven a pasar necesidad.",
	["{who} did not stay helped for a year."] = "{who} recibieron una ayuda que no duró un año.",
	["People have been waiting for years."] = "Hay personas que llevan años esperando.",
	["People have waited years for help."] = "Hay personas que han esperado años para recibir ayuda.",
	["People have been waiting for more than a year."] = "Hay personas que llevan más de un año esperando.",
	["People have waited more than a year for help."] = "Hay personas que han esperado más de un año para recibir ayuda.",
	["People are in need in greater numbers than last year."] = "Hay más personas necesitadas que el año pasado.",
	["People are worse off than last year."] = "La gente está peor que el año pasado.",
	["People are falling into need fast."] = "La gente está cayendo en la necesidad muy deprisa.",
	["People are all out of need."] = "Ya nadie pasa necesidad.",
	["People have what they need, every one of them."] = "Todo el mundo tiene lo que necesita, sin excepción.",
	["{who} are moving into homes."] = "{who} se están instalando en viviendas.",
	["{who} are finding homes."] = "{who} están encontrando casa.",
	["{who} are finding work."] = "{who} están encontrando trabajo.",
	["{who} are getting jobs."] = "{who} están consiguiendo empleo.",
	["{who} are eating better."] = "{who} comen mejor.",
	["{who} are getting enough food again."] = "{who} vuelven a tener comida suficiente.",
	["{who} are getting health care."] = "{who} están recibiendo atención médica.",
	["{who} are getting to a doctor."] = "{who} están consiguiendo que los vea un médico.",
	["{who} are safer from crime."] = "{who} están más a salvo de la delincuencia.",
	["{who} feel safer."] = "{who} se sienten más seguros.",
	["{who} were helped a year ago and are still out of need."] = "{who} recibieron ayuda hace un año y siguen sin pasar necesidad.",
	["{who} have been out of need for a whole year."] = "{who} llevan un año entero sin pasar necesidad.",
	["{who} have more jobs to choose from."] = "{who} tienen más empleos entre los que elegir.",
	["{who} are seeing new jobs open."] = "{who} ven que se abren nuevos puestos de trabajo.",
	["{who} live where crime is low."] = "{who} viven donde hay poca delincuencia.",
	["{who} have their homes in safer areas."] = "{who} tienen su casa en zonas más seguras.",
	["People are staying out of need."] = "La gente está consiguiendo no volver a pasar necesidad.",
	["People are not slipping back."] = "Nadie está recayendo en la necesidad.",
	["People are in need in smaller numbers than last year."] = "Hay menos personas necesitadas que el año pasado.",
	["People are better off than last year."] = "La gente está mejor que el año pasado.",
	["People all have a home."] = "Todo el mundo tiene casa.",
	["People all have work."] = "Todo el mundo tiene trabajo.",
	["People all have enough to eat."] = "Todo el mundo tiene suficiente para comer.",
	["People all have good health care."] = "Todo el mundo tiene buena atención médica.",
	["People all feel safe enough."] = "Todo el mundo se siente bastante seguro.",
	["{who} are happy with the entertainment."] = "{who} están contentos con la oferta de ocio.",
	["{who} are having fun."] = "{who} se divierten.",
	["{who} are enjoying themselves."] = "{who} lo están pasando bien.",
	["{who} are happy with their liberty."] = "{who} están contentos con su libertad.",
	["{who} feel free."] = "{who} se sienten libres.",
	["{who} speak their minds."] = "{who} dicen lo que piensan.",
	["{who} are happy at work."] = "{who} están a gusto en el trabajo.",
	["{who} like their jobs."] = "{who} disfrutan de su empleo.",
	["{who} are happy with their homes."] = "{who} están contentos con su casa.",
	["{who} like their homes."] = "{who} se sienten a gusto en su casa.",
	["{who} are happy with their churches."] = "{who} están contentos con sus iglesias.",
	["{who} are happy with their surroundings."] = "{who} están contentos con su entorno.",
	["{who} live on a clean island."] = "{who} viven en una isla limpia.",
	["{who} respect El Presidente."] = "{who} respetan a El Presidente.",
	["{who} trust El Presidente."] = "{who} confían en El Presidente.",
}
-- [words end]
