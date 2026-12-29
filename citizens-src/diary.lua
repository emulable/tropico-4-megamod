---------------------------------------------------------------------------------------------------
-- the diary: what has happened to each person, so that a pattern can be spoken of
--
-- The game forgets: it keeps a person's last eight events and nothing before them. The diary keeps, for every
-- Tropican, how often a thing has happened, how many times in a row, and since when: meals missed, doors found
-- closed, robberies, jobs, homes, who died and when, whether the years are getting better. It only listens. It
-- changes nothing about what people do.
--
-- It is one table in the saved game (GlobalVar), so it goes on where it was after a load, and a save made with it
-- loads without this file. It begins when this file first sees an island. What it cannot know it does not say: a
-- person who was there before has jobs and homes "since before the diary", and lines with a number are left out.
--
--   D.P[person]  their page:
--     b, new        the month the page began; true when their whole life here is on it (they came or were born later)
--     n, t          how often each thing happened, and the month it last did (robbed, fired, arrested ...)
--     r[need]       { times in a row it was not to be had, the month that began }
--     got[need]     { how many times it had not been, the month that began, the month it was had again }
--     at[need]      { the place, times in a row they went there }
--     a[id]         how many in a row (or in all) it was when the game last logged this id; only from two
--     w, wm, wn, wp the place they work at, the month they began (nothing: before the diary), its name, the pay then
--     old           the job before: { name, months }
--     h, hm         where they live and since when      jobs, moves   how many they have begun
--     jail, out     the month they went to prison (true: before the diary), the month they were last let out
--     sc, scm       a child's school and since when     sm            the month they married
--     late, kid, par  who died: { name, month, gender }
--     ev            the last few things worth telling: { month, what }
--     s, k          this year's happiness added up, and the months in it;  y  last year's average, y2 the one before
--     up, down      years in a row better or worse than the one before;  ny, best, worst  years known and their ends
--     lo, hi        months in a row unhappy (under 40) and happy (65 or more)
--     rd            game time spent in a car since the last look; rs, rk  their share of time on the road, in ten
--                   thousandths, evened out over about six months, and the months it is made of
--   D.road        the same share for all grown people together, month by month, the last eighteen
--   D.isl[kind]  the months in which a disaster of that kind began

if rawget(_G, "GlobalVar") and type(rawget(_G, "PersistableGlobals")) == "table" then
	if not PersistableGlobals.g_T4CitizenDiary then GlobalVar("g_T4CitizenDiary", false) end
end

local remember, again_line, wrap_diary, island_event, year_line, life_line, time_on_road	-- what the rest of the file uses
do

local function month_now()
	local len = rawget(_G, "MonthLength")
	return GameTime() / (type(len) == "number" and len > 0 and len or 1)
end
local function keeping() return G.diary and G.thoughts and not G.stopped and speaks() end

local function diary(create)
	local D = rawget(_G, "g_T4CitizenDiary")
	if type(D) ~= "table" or D.v ~= 1 or type(D.P) ~= "table" or type(D.isl) ~= "table" then
		if not create then return end
		D = { v = 1, from = month_now(), looked = false, P = {}, isl = {} }
		rawset(_G, "g_T4CitizenDiary", D)
	end
	return D
end
local function page(D, c)
	local p = D.P[c]
	if not p then
		p = { b = month_now(), new = D.looked and true or nil }
		D.P[c] = p
	end
	return p
end
local function sub(p, k)	-- a part of a page, made when first needed
	local t = p[k]
	if type(t) ~= "table" then t = {} p[k] = t end
	return t
end
local function count(p, what, m)
	local n, t = sub(p, "n"), sub(p, "t")
	n[what], t[what] = (n[what] or 0) + 1, m
	return n[what]
end
local EVENTS_KEPT = 6
local function event(p, what, m)
	local ev = sub(p, "ev")
	ev[#ev + 1] = { m, what }
	if #ev > EVENTS_KEPT then table.remove(ev, 1) end
end
local function was_dead(o)
	local dead = rawget(_G, "IsDead")
	local ok, is = pcall(dead, o)
	return ok and is and true or false
end
local function same_place(p, need, bld)
	if not bld then return end
	local at = sub(p, "at")
	local was = at[need]
	if type(was) == "table" and was[1] == bld then was[2] = was[2] + 1 else at[need] = { bld, 1 } end
end
local function missed(p, need, id, m)
	local r = sub(p, "r")
	local run = r[need]
	if type(run) ~= "table" then run = { 0, m } r[need] = run end
	run[1] = run[1] + 1
	sub(p, "a")[id] = run[1] >= 2 and run[1] or nil
end
local function had(p, need, m)
	local run = type(p.r) == "table" and p.r[need]
	if type(run) == "table" then
		if run[1] >= 2 then sub(p, "got")[need] = { run[1], run[2], m } end
		p.r[need] = nil
	end
end

-- the place a person is on the way to: the game looks it up (Citizen:FindService) just before it logs the errand
local found = setmetatable({}, { __mode = "k" })

-- what is worth telling about a year, and whether it is good or bad
local EVENT_IS = { fired = "bad", robbed = "bad", arrested = "bad", kin_arrested = "bad", widowed = "bad", lost_child = "bad",
	lost_parent = "bad", cut = "bad", raise = "good", house = "good", married = "good", baby = "good", job = "good",
	graduated = "good" }

local HEARD	-- the game's id -> what the diary makes of it: function(page, person, month, id)
local function told(what, again)	-- counted, and told about
	return function(p, c, m, id)
		local n = count(p, what, m)
		if again then sub(p, "a")[id] = n >= 2 and n or nil end
		if EVENT_IS[what] then event(p, what, m) end
	end
end
local function gone(need) return function(p, c, m, id) missed(p, need, id, m) end end
local function going(need) return function(p, c, m, id) same_place(p, need, found[c]) end end
local function got(need) return function(p, c, m, id) had(p, need, m) end end
local function pay_change(what, other)
	return function(p, c, m, id)
		if type(p.t) == "table" and p.t[what] == m then return end	-- five clicks on the arrow are one raise
		count(p, what, m)
		local r = sub(p, "r")
		r[other] = nil
		local run = r[what]
		if type(run) ~= "table" then run = { 0, m } r[what] = run end
		run[1] = run[1] + 1
		sub(p, "a")[id] = run[1] >= 2 and run[1] or nil
		event(p, what, m)
	end
end
local function protested(p, c, m) count(p, "protest", m) end
HEARD = {
	["no food"] = gone("Food"), ["suppling food"] = going("Food"), ["going to satisfy need: Food"] = got("Food"),
	["no service: Fun"] = gone("Fun"), ["going to satisfy need: Fun"] = going("Fun"), ["need satisfied: Fun"] = got("Fun"),
	["no service: Faith"] = gone("Faith"), ["going to satisfy need: Faith"] = going("Faith"), ["need satisfied: Faith"] = got("Faith"),
	["no service: Health"] = gone("Health"), ["need satisfied: Health"] = got("Health"),
	["no service: Lux"] = gone("Lux"), ["need satisfied: Lux"] = got("Lux"),
	["no work"] = gone("Work"), ["can not find home"] = gone("Home"), ["going to rest"] = got("Home"),
	["am robbed"] = told("robbed", true), ["arrested"] = told("arrested", true), ["fired"] = told("fired", true),
	["family member arrested"] = told("kin_arrested"), ["graduate"] = told("graduated"), ["watch speech"] = told("speech"),
	["salary increase"] = pay_change("raise", "cut"), ["salary decrease"] = pay_change("cut", "raise"),
	["start protest"] = protested, ["start students protest"] = protested, ["start environmentalists protest"] = protested,
	["start teacher protest"] = protested,
	["got married"] = function(p, c, m) count(p, "married", m) p.sm = m event(p, "married", m) end,
	["gave birth"] = function(p, c, m)
		count(p, "baby", m)
		event(p, "baby", m)
		local D, father = diary(), c.spouse
		if D and living(father) then
			local q = page(D, father)
			count(q, "baby", m)
			event(q, "baby", m)
		end
	end,
	["new house"] = function(p, c, m) count(p, "house", m) event(p, "house", m) end,
	["spouse death"] = function(p, c, m)
		count(p, "widowed", m)
		event(p, "widowed", m)
		local s = c.spouse
		p.late, p.sm = { type(s) == "table" and s.name or false, m }, nil
	end,
	["child death"] = function(p, c, m)
		count(p, "lost_child", m)
		event(p, "lost_child", m)
		local name = false
		for i = 1, type(c.children) == "table" and #c.children or 0 do
			local k = c.children[i]
			if type(k) == "table" and was_dead(k) then name = k.name or name end
		end
		p.kid = { name, m }
	end,
	["parent death"] = function(p, c, m)
		count(p, "lost_parent", m)
		event(p, "lost_parent", m)
		local a = c.parent
		local b = type(a) == "table" and a.spouse or nil
		local who = type(a) == "table" and was_dead(a) and a or type(b) == "table" and was_dead(b) and b or nil
		p.par = { who and who.name or false, m, who and who.gender or false }
	end,
}

-- Time on the road: exact, from the moment the game puts a person into a car to the moment it lets them out
-- (Unit:OnEnterCar, Unit:OnExitCar). Who sits in a car just now is not saved: after a load that one trip is not
-- counted. A ride on the metro is over when the game asks for the next step from inside a station (Unit:GoTo).
local wheel = setmetatable({}, { __mode = "k" })	-- person -> in a car since (game time)
local function into_car(c) wheel[c] = GameTime() end
local function road_so_far(c, stays)	-- the time since they got in, or since the last look
	local since, now = wheel[c], GameTime()
	wheel[c] = stays and since and now or nil
	return since and now > since and now - since or 0
end
local function out_of_car(c)
	local ms = road_so_far(c, false)
	if ms > 0 then
		local p = page(diary(true), c)
		p.rd = (p.rd or 0) + ms
	end
end
local ROAD_MONTHS = 18
local function road_month(D, c, p, first)	-- once a month, a grown person
	local len = rawget(_G, "MonthLength")
	local ms = (p.rd or 0) + road_so_far(c, true)
	p.rd = nil
	if alive(c.car) then wheel[c] = wheel[c] or GameTime() else wheel[c] = nil end	-- (in a car since before we listened)
	if first or type(len) ~= "number" or len < 1000 then return end	-- (the first month is not a whole one)
	local share = Min(10000, ms * 10 / (len / 1000))
	p.rk = Min((p.rk or 0) + 1, 99)
	p.rs = p.rk == 1 and share or ((p.rs or 0) * 5 + share) / 6
	D.rsum, D.rn = (D.rsum or 0) + share, (D.rn or 0) + 1
end
-- the island's last six months and the twelve before them (nothing: not known yet)
local function island_road(D)
	local list = type(D.road) == "table" and D.road or {}
	local n = #list
	local function mean(a, b)
		local sum = 0
		for i = a, b do sum = sum + list[i] end
		return b >= a and sum / (b - a + 1) or 0
	end
	if n == 0 then return end
	return mean(Max(1, n - 5), n), n >= 12 and mean(1, n - 6) or nil
end
-- how much of their time a person spends in a car, in ten thousandths; have they been on the metro lately
function time_on_road(c)
	local D = keeping() and diary()
	local p = D and D.P[c]
	if not p then return 0, false end
	local rode = type(p.t) == "table" and p.t.metro
	return (p.rk or 0) >= 3 and p.rs or 0, rode and month_now() - rode <= 2 or false
end
local LONG_ROAD = 1250	-- three hours a day

local function hear(c, id)
	local f = HEARD[id]
	if f then f(page(diary(true), c), c, month_now(), id) end
end

-- one person, once a month: where they work and live, and how they are
local function look_in(D, c, m)
	local p = page(D, c)
	local first = p.m == nil	-- the first look: what is found was there before, unless the person is new
	p.m = m
	local known = (not first or p.new) and m or nil
	local place = alive(c.workplace) and c.workplace or false
	if c.is_child then
		if p.sc ~= place then p.sc, p.scm = place, known end
		p.w = nil
	else
		p.sc, p.scm = nil, nil
		if c.is_student then place = false end
		if p.w == nil then p.w = false end
		if p.w ~= place then
			local idle = not p.w
			if p.w and p.wn and p.wm then p.old = { p.wn, m - p.wm } end
			p.w = place
			if place then
				p.wm, p.wn, p.wp = known, place.display_name, c.salary
				if known then p.jobs = (p.jobs or 0) + 1 end
				if known and idle then event(p, "job", m) end	-- (from one job to the next is not finding work)
				had(p, "Work", m)
			else
				p.wm, p.wn, p.wp = nil, nil, nil
			end
		end
	end
	local home = alive(c.home) and c.home or false
	if p.h ~= home then
		if home then
			p.hm = known
			if p.homed and known then p.moves = (p.moves or 0) + 1 end	-- (the first home is not a move)
			p.homed = true
		else
			p.hm = nil
		end
		p.h = home
	end
	local cell = c.prison
	if cell then	-- (set at the arrest; inside is who stands in the building's own list)
		if not p.jail and type(cell.customers) == "table" and table.find(cell.customers, c) then p.jail = known or true end
	elseif p.jail then
		p.jail, p.out = nil, m
	end
	if type(p.at) == "table" then	-- a place that was pulled down is not kept
		for need, at in pairs(p.at) do
			if not alive(at[1]) then p.at[need] = nil end
		end
	end
	if c.is_toddler then return end
	if not c.is_child then road_month(D, c, p, first) end
	local ok, v = pcall(c.GetOverallHappiness, c)
	if not ok or type(v) ~= "number" then return end
	p.lo = v < 40 and (p.lo or 0) + 1 or nil
	p.hi = v >= 65 and (p.hi or 0) + 1 or nil
	p.s, p.k = (p.s or 0) + v, (p.k or 0) + 1
	if m % 12 == 11 then	-- the year is over
		if p.k >= 9 then
			local avg = p.s / p.k
			local last = p.y
			if last then
				p.up = avg >= last + 2 and (p.up or 0) + 1 or nil
				p.down = avg <= last - 2 and (p.down or 0) + 1 or nil
			end
			p.is_best = p.best and avg > p.best + 2 or nil
			p.is_worst = p.worst and avg < p.worst - 2 or nil
			if not p.best or avg > p.best then p.best = avg end
			if not p.worst or avg < p.worst then p.worst = avg end
			p.ny, p.y2, p.y = (p.ny or 0) + 1, last, avg
		end
		p.s, p.k = 0, 0
	end
end

local function look_at_all()
	local player = rawget(_G, "UIPlayer")
	if not player then return end
	local m = month_now()
	local D = diary(true)
	-- months were missed (the file was away or switched off): "in a row" cannot be said any more, so a new diary
	if D.m and (m < D.m or m - D.m > 2) then
		rawset(_G, "g_T4CitizenDiary", false)
		D = diary(true)
	end
	if D.m == m then return end
	D.m = m
	local list, here = player:GetCitizens(), {}
	D.rsum, D.rn = 0, 0
	for i = 1, #list do
		here[list[i]] = true
		look_in(D, list[i], m)
	end
	for c in pairs(D.P) do
		if not here[c] then D.P[c] = nil end
	end
	if D.rn > 0 then
		local road = sub(D, "road")
		road[#road + 1] = D.rsum / D.rn
		if #road > ROAD_MONTHS then table.remove(road, 1) end
	end
	D.rsum, D.rn = nil, nil
	D.looked = true
end

function OnMsg.NewMonth()
	if not keeping() then return end
	local ok, err = pcall(look_at_all)
	if not ok then fail(err) end
end

-- A person who changes jobs, grows up or retires is a new object to the game: the old one is copied and taken away
-- (Classes/Needs.lua, Citizen:CloneInNewClass). The page goes along.
function OnMsg.CitizenCloned(old, new)
	local D = diary()
	if D and old and new and D.P[old] then D.P[new], D.P[old] = D.P[old], nil end
	if old and new and wheel[old] then wheel[new], wheel[old] = wheel[old], nil end
end

-- Another game is loaded: a save made without the diary must not get the one of the city played before.
function OnMsg.PersistLoad(data)
	if type(data) == "table" and data.g_T4CitizenDiary == nil then rawset(_G, "g_T4CitizenDiary", false) end
	for c in pairs(wheel) do wheel[c] = nil end	-- (people of the city played before)
end

function island_event(topic)	-- a disaster was announced
	if not keeping() then return end
	local D = diary(true)
	local list = sub(D.isl, topic)
	list[#list + 1] = month_now()
end

---------------------------------------------------------------------------------------------------
-- the diary read back

local function number(n) return SAY.number(n) end
local function times(n) return SAY.times(n) end
local function nth(n) return SAY.nth(n) end
local function text_of(name)	-- a name as the game stores it, in words
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

-- somebody who has been at the same place as long: a real person, by name
local function mate_of(D, c, list, field, since, least, turn, taken)
	local m, fit = month_now(), {}
	for i = 1, type(list) == "table" and #list or 0 do
		local o = list[i]
		if o ~= c and not taken[o] and living(o) and o.people_group == "Tropicans" then
			local q = D.P[o]
			if q and first_name(o) then
				local both = m - Max(since or m, q[field] or q.b)
				if both >= least then fit[#fit + 1] = { o, q[field] and both or false } end
			end
		end
	end
	if #fit == 0 then return end
	local one = fit[1 + turn % #fit]
	return first_name(one[1]), one[2] and span(one[2]) or nil
end

-- a year told in one sentence: "I lost my job, was robbed and buried Rosa."
local function year_told(p, m, st, want)
	local ev = type(p.ev) == "table" and p.ev or {}
	local list, by, bad, good = {}, {}, 0, 0
	for i = 1, #ev do
		local when, what = ev[i][1], ev[i][2]
		if m - when < 12 and YEAR[what] then
			if by[what] then
				by[what] = by[what] + 1
			else
				by[what] = 1
				list[#list + 1] = what
				if EVENT_IS[what] == "bad" then bad = bad + 1 else good = good + 1 end
			end
		end
	end
	-- a move or a new job on the same day as the wedding is one thing, not three
	local kind = bad >= 2 and good == 0 and "bad" or good >= 2 and bad == 0 and "good" or bad >= 1 and good >= 1 and "mixed" or nil
	if not kind then return end
	return { kind = kind, list = list, by = by, bad = bad, good = good }
end
local function joined(parts)
	local text = parts[1]
	for i = 2, #parts do text = text .. (i == #parts and SAY.last or ", ") .. parts[i] end
	return text
end
function year_line(y, words, n)
	local parts = {}
	for i = Max(1, #y.list - 3), #y.list do	-- the last four things at most
		local what = y.list[i]
		local part = fill(nth_of(YEAR[what], n / (i * 3 + 1)), words) or fill(nth_of(YEAR[what], 0), words)
		if part then
			if y.by[what] >= 2 and (what == "robbed" or what == "fired" or what == "arrested") then part = SAY.repeated(part, times(y.by[what]), y.by[what], what) end
			parts[#parts + 1] = part
		end
	end
	if #parts < 2 then return end
	local open = nth_of(YEAR.open, n / 5)
	return open and open .. SAY.year .. joined(parts) .. ". " .. (fill(nth_of(YEAR["close_" .. y.kind], n / 7), words) or "")
end
-- a life in numbers: "Since 1954: three jobs, two homes and one robbery."
local function life_told(D, p)
	local parts, n = {}, p.n or {}
	local function put(k, what) if (k or 0) >= 1 then parts[#parts + 1] = SAY.counted(k, what) end end
	put(p.jobs, "jobs")
	put(p.moves, "moves")
	put(n.married, "married")
	put(n.baby, "baby")
	put(n.robbed, "robbed")
	put(n.arrested, "arrested")
	put((n.widowed or 0) + (n.lost_child or 0) + (n.lost_parent or 0), "dead")
	put(n.protest, "protest")
	if #parts < 3 then return end
	return parts
end
function life_line(parts, year, n, words)
	local some = {}
	for i = 1, Min(#parts, 4) do some[i] = parts[1 + (n + i) % #parts] end
	return SAY.since(year) .. joined(some) .. ". " .. (fill(nth_of(YEAR.close_life, n / 7), words) or "")
end

-- everything the diary makes true of a person: past(topic, weight, words, label)
-- (a label may hold the same words in braces as the line)
function remember(c, st, keep)
	local function past(topic, weight, words, label) keep(topic, weight, words, label and put_label(label)) end
	local D = keeping() and diary()
	local p = D and D.P[c]
	if not p then return end
	local m = month_now()
	local n, t, r, had_again = p.n or {}, p.t or {}, p.r or {}, p.got or {}
	local free = not (c.prison or c.arrested or c.inside_labor_camp)	-- in prison nobody goes out for supper or to church
	local function run(need) local x = r[need] return x and x[1] or 0, x and span(m - x[2]) end
	local function ago(k) return t[k] and m - t[k] or 100000 end
	local function on(need, least, topic, weight, label)
		local k, since = run(need)
		if free and k >= least then keep(topic, weight + Min(k * 4, 24), { times = times(k), count = number(k), nth = nth(k), ago = since }, put_label(label) and put_label(label) .. (put_label(", {times} in a row") or "")) end
	end
	local function again(need, least, topic, weight, label)
		local x = had_again[need]
		if free and x and x[1] >= least and m - x[3] <= 5 then past(topic, weight, { count = number(x[1]), times = times(x[1]), ago = span(Max(1, x[3] - x[2])) }, label) end
	end
	local adult = st.band == "adult"
	local name_of = text_of

	------------------------------------------------------------ the young
	if not adult then
		on("Food", 2, "c_hungry_again", 24, "Nothing to eat")
		if (p.moves or 0) >= 2 then past("c_moved", 10, { times = times(p.moves), nth = p.new and nth(p.moves + 1) or nil }, "Moved") end
		local dead = p.par
		if dead then
			past("c_lost_parent", m - dead[2] < 24 and 45 or 16, { parent = dead[3] == "Female" and SAY.mama or dead[3] == "Male" and SAY.papa or nil,
				ago = m > dead[2] and span(m - dead[2]) or nil }, "Lost a parent")
		end
		if st.school and p.sc then
			local long = m - (p.scm or p.b)
			if long >= 24 then past("c_school_years", 10, { ago = p.scm and span(long) or nil }, "Same school") end
			local mate = mate_of(D, c, p.sc.customers, "scm", p.scm or p.b, 6, mix(st.seed, m / 6), {})
			if mate then past("c_mate", 16, { mate = mate }, false) end
		end
		do	-- a mother or father who is always on the road
			local a = living(c.parent) and c.parent or nil
			local b = a and living(a.spouse) and a.spouse or nil
			local x, y = a and time_on_road(a) or 0, b and time_on_road(b) or 0
			local who = Max(x, y) >= LONG_ROAD and (x >= y and a or b)
			if who then past("c_road", 16, { parent = who.gender == "Female" and SAY.mama or SAY.papa }, "A parent always on the road") end
		end
		if (p.up or 0) >= 1 and p.y and p.y2 and p.y - p.y2 >= 8 then past("c_years_up", 12, {}, "Better than last year") end
		if (p.down or 0) >= 1 and p.y and p.y2 and p.y2 - p.y >= 8 then past("c_years_down", 14, {}, "Worse than last year") end
		return
	end

	------------------------------------------------------------ the same thing again and again, and the end of it
	on("Food", 2, "h_hungry", 40, "Nothing to eat")
	on("Fun", 2, "h_shut_fun", 14, "Nowhere to go")
	on("Faith", 2, "h_shut_faith", 12, "No church")
	on("Health", 2, "h_shut_care", 24, "No doctor")
	on("Lux", 3, "h_shut_lux", 6, "No small luxuries")
	if not p.w and c:IsKindOf("Unemployed") then on("Work", 3, "h_nowork_run", 24, "Asked for work") end
	again("Food", 2, "h_fed_again", 45, "Food again")
	again("Fun", 2, "h_fun_again", 24, "Fun again")
	again("Faith", 2, "h_faith_again", 20, "Church again")
	again("Health", 2, "h_care_again", 34, "A doctor at last")
	again("Lux", 3, "h_lux_again", 12, "A small luxury at last")
	if p.w then again("Work", 3, "h_work_again", 40, "Work at last") end

	if (n.robbed or 0) >= 2 then
		past("h_robbed2", ago("robbed") < 24 and 34 or 14, { times = times(n.robbed), nth = nth(n.robbed) }, "Robbed {times}")
	elseif n.robbed and ago("robbed") >= 12 then
		past("h_robbed_since", ago("robbed") < 60 and 14 or 6, { ago = span(ago("robbed")) }, "Robbed once")
	end
	if (n.fired or 0) >= 2 then past("h_fired2", ago("fired") < 24 and 28 or 10, { times = times(n.fired), nth = nth(n.fired) }, "Fired {times}") end
	if (n.arrested or 0) >= 2 then
		past("h_arrested2", ago("arrested") < 24 and 34 or 16, { times = times(n.arrested), nth = nth(n.arrested) }, "Arrested {times}")
	end
	if not free then
		if p.jail and not (alive(c.prison) and c.prison:IsKindOf("LaborCamp")) then	-- (the lines are about a cell)
			local long = type(p.jail) == "number" and m - p.jail or nil
			if not long or long >= 2 then past("h_inside", 60, { ago = long and span(long) or nil }, long and "In prison: {ago}" or "In prison") end
			if c:IsKindOf("Criminal") then past("h_inside_nowork", 60, {}, "Before prison") end
		end
	elseif p.out and m > p.out then
		past("h_free_since", m - p.out < 24 and 40 or 16, { ago = span(m - p.out) }, "Out of prison")
		if not p.w and not c.is_retiree then past("h_free_nowork", 40, { ago = span(m - p.out) }, "Out of prison, no work") end
	end
	if (n.protest or 0) >= 2 then past("h_protest2", ago("protest") < 24 and 18 or 8, { times = times(n.protest), nth = nth(n.protest) }, "Protested {times}") end
	if (n.speech or 0) >= 2 then past("h_speech2", ago("speech") < 24 and 12 or 5, { times = times(n.speech), nth = nth(n.speech), count = number(n.speech) }, "Heard {count} speeches") end

	------------------------------------------------------------ work and pay
	local cuts, raises = run("cut"), run("raise")
	if p.w and cuts >= 2 and ago("cut") < 36 then past("h_cut2", 24, { times = times(cuts), nth = nth(cuts) }, "Pay cut {times}") end
	if p.w and raises >= 2 and ago("raise") < 36 then past("h_raise2", 16, { times = times(raises) }, "Raised {times}") end
	if (p.jobs or 0) >= 3 then past("h_jobs", 12, { count = p.new and number(p.jobs) or nil, nth = p.new and nth(p.jobs) or nil }, "Changed jobs") end
	if p.w then
		local long = m - (p.wm or p.b)
		local ago_text = p.wm and span(long) or nil
		if long >= 96 then past("h_job_long", 14, { ago = ago_text }, ago_text and "Same job: {ago}" or "Same job")
		elseif long >= 36 then past("h_job_years", 11, { ago = ago_text }, ago_text and "Same job: {ago}" or "Same job") end
		if p.wm and long >= 48 and type(p.wp) == "number" and type(c.salary) == "number" and c.salary <= p.wp then
			past("h_no_raise", 12, { ago = ago_text }, "No raise in {ago}")
		end
		if long >= 24 then
			local mate, both = mate_of(D, c, p.w.workers, "wm", p.wm or p.b, 24, mix(st.seed, m / 6), {})
			if mate then past("h_beside", 13, { mate = mate, ago = p.wm and both or nil }, false) end
		end
	elseif p.old and p.old[2] >= 36 then
		past("h_old_job", 20, { oldwork = name_of(p.old[1]), ago = span(p.old[2]) }, "Used to work")
	end

	------------------------------------------------------------ the road: the more the whole island drives, the more it is spoken of
	if free then
		local mine, all, before = time_on_road(c), island_road(D)
		all = all or 0
		if mine >= LONG_ROAD then
			local hours = SAY.hours(Min((mine * 24 + 5000) / 10000, 18))	-- (stuck for the whole month: nobody would believe 24)
			if c.working_car then	-- the game gives them the car: teamsters, police, builders, firemen, soldiers
				past("h_road_job", 14, { hours = hours }, "Drives for the job, {hours} hours a day")
			else
				past("h_road", 8 + Min(40, all / 50) + Min(20, mine / 200), { hours = hours }, "On the road {hours} hours a day")
			end
		end
		if before and mine >= 400 then	-- (an hour a day)
			if all >= 300 and all * 4 >= before * 5 then past("h_road_more", 14 + Min(30, all / 60), {}, "More time in traffic than last year")
			elseif before >= 300 and all * 4 <= before * 3 then past("h_road_less", 20, {}, "Less time in traffic than last year") end
		end
	end

	------------------------------------------------------------ home and habits
	local shack = p.h and p.h:IsKindOf("Shack")
	if (p.moves or 0) >= 3 then past("h_moved", 12, { times = times(p.moves), nth = p.new and nth(p.moves + 1) or nil }, "Moved {times}") end
	if p.h and not shack and free then
		local long = m - (p.hm or p.b)
		if long >= 60 then past("h_home_years", 9, { ago = p.hm and span(long) or nil }, p.hm and "Same home: {ago}" or "Same home") end
		if long >= 36 then
			local family = {}
			if c.spouse then family[c.spouse] = true end
			if c.parent then family[c.parent] = true end
			local mate, both = mate_of(D, c, p.h.tenants, "hm", p.hm or p.b, 36, mix(st.seed + 1, m / 6), family)
			if mate then past("h_neighbour", 11, { mate = mate, ago = p.hm and both or nil }, false) end
		end
	end
	local function regular(need, least, topic, weight, label)
		local at = p.at and p.at[need]
		if free and at and at[2] >= least and alive(at[1]) then
			local place = shown_name(at[1])
			past(topic, weight, { place = place, count = number(at[2]), times = times(at[2]) }, label)
		end
	end
	regular("Fun", 3, "h_regular_fun", 11, "A regular")
	regular("Food", 4, "h_regular_food", 6, "A regular")
	regular("Faith", 3, "h_regular_faith", 9, "A regular")

	------------------------------------------------------------ the family
	if living(c.spouse) and p.sm and m - p.sm >= 36 then
		past("h_married_years", 14, { ago = span(m - p.sm) }, "Married {ago}")
	end
	if p.late and m > p.late[2] then
		local since = m - p.late[2]
		local words, label = { late = name_of(p.late[1]), ago = span(since) }, "Widowed: {ago}"
		if since < 36 then past("h_widowed", since < 12 and 60 or 34, words, label) else past("h_widowed_long", living(c.spouse) and 5 or 14, words, label) end
	end
	if p.kid and m > p.kid[2] then
		local since = m - p.kid[2]
		past("h_lost_child", since < 24 and 50 or 18, { late = name_of(p.kid[1]), ago = span(since) }, "Lost a child")
	end
	if p.par and m > p.par[2] then
		local since = m - p.par[2]
		past("h_lost_parent", since < 24 and 24 or 8, { late = name_of(p.par[1]), ago = span(since) }, "Lost a parent")
	end
	if n.baby and ago("baby") >= 1 and ago("baby") < 14 then past("h_newborn", 26, { ago = span(ago("baby")) }, "A baby in the house") end
	if p.new and st.foreign and m - p.b >= 12 then
		past("h_arrival", 12, { ago = span(m - p.b) }, "Arrived {ago} ago")
	end

	------------------------------------------------------------ how the years go
	if (p.up or 0) >= 2 then past("h_years_up", 18, { count = number(p.up) }, "Better every year")
	elseif p.up and p.y2 and p.y - p.y2 >= 12 then past("h_turned_up", 20, {}, "Better than last year") end
	if (p.down or 0) >= 2 then past("h_years_down", 24, { count = number(p.down) }, "Worse every year")
	elseif p.down and p.y2 and p.y2 - p.y >= 12 then past("h_turned_down", 24, {}, "Worse than last year") end
	if (p.ny or 0) >= 4 then
		if p.is_best and p.y >= 55 then past("h_best_year", 16, { ago = span(p.ny * 12) }, "Best year so far") end
		if p.is_worst and p.y < 55 then past("h_worst_year", 22, { ago = span(p.ny * 12) }, "Worst year so far") end
	end
	if (p.lo or 0) >= 6 then past("h_low_months", 18 + Min(p.lo, 24), { ago = span(p.lo) }, "Unhappy: {ago}") end
	if (p.hi or 0) >= 18 then past("h_high_months", 12, { ago = span(p.hi) }, "Happy: {ago}") end
	local kind, most = nil, 1
	for topic in pairs(ENGLISH.storm) do
		local list, k = D.isl[topic], 0
		for i = 1, type(list) == "table" and #list or 0 do if list[i] >= p.b then k = k + 1 end end
		if k > most or (k == most and kind and topic < kind) then kind, most = topic, k end
	end
	if kind then past("h_storms", 12, { count = number(most), nth = nth(most), storm = SAY.storm[kind] }, false) end

	local y = year_told(p, m, st)
	if y then
		local all = y.bad + y.good
		st.year = y
		past("h_year", all >= 3 and 44 or 24, { late = p.late and name_of(p.late[1]) or nil }, y.kind == "bad" and "A bad year" or y.kind == "good" and "A good year" or "Quite a year")
	end
	if m - p.b >= 72 then
		local life = life_told(D, p)
		if life then
			local ok, year = pcall(function() return InitialYear + p.b / 12 end)
			st.life = { life, ok and year or nil }
			if ok then past("h_life", 12, {}, false) end
		end
	end
end

-- "for the third time running": the newest line about a thing that keeps happening
function again_line(c, st, id, slot_seed)
	local list = AGAIN[id]
	local D = list and st.band == "adult" and keeping() and diary()
	local p = D and D.P[c]
	local k = p and type(p.a) == "table" and p.a[id]
	if not k then return end
	return pick(list, 1, st.seed + slot_seed + k * 31, { times = times(k), nth = nth(k), count = number(k), she = st.words.she })
end

local log_hooked, find_hooked, road_hooked = false, false, false
function wrap_diary(games_own)
	local unit = rawget(_G, "Unit")
	local log = type(unit) == "table" and rawget(unit, "LogThought")
	if type(log) == "function" and log_hooked ~= unit then
		log_hooked = unit
		log = games_own(log)
		local ours = function(self, id, ...)
			if HEARD[id or false] and self.people_group == "Tropicans" and keeping() then
				local ok, err = pcall(hear, self, id)
				if not ok then fail(err) end
			end
			return log(self, id, ...)
		end
		G.inner[ours] = log
		unit.LogThought = ours
	end
	-- in and out of cars, and the metro (none of these three waits, so nothing of ours ends up in a saved game)
	if type(unit) == "table" and road_hooked ~= unit then
		road_hooked = unit
		local function also(name, what)
			local fn = rawget(unit, name)
			if type(fn) ~= "function" then return end
			fn = games_own(fn)
			local ours = function(self, ...)
				if self:HasMember("people_group") and self.people_group == "Tropicans" and keeping() then	-- (cows and El Presidente come by here too)
					local ok, err = pcall(what, self)
					if not ok then fail(err) end
				end
				return fn(self, ...)
			end
			G.inner[ours] = fn
			unit[name] = ours
		end
		also("OnEnterCar", into_car)
		also("OnExitCar", out_of_car)
		also("ShouldUseMetro", function(c)
			if alive(c.holder) and c.holder:IsKindOf("MetroStation") then sub(page(diary(true), c), "t").metro = month_now() end
		end)
	end
	local citizen = rawget(_G, "Citizen")
	local find = type(citizen) == "table" and rawget(citizen, "FindService")
	if type(find) == "function" and find_hooked ~= citizen then
		find_hooked = citizen
		find = games_own(find)
		local ours = function(self, ...)
			local bld = find(self, ...)
			found[self] = bld or nil
			return bld
		end
		G.inner[ours] = find
		citizen.FindService = ours
	end
end

-- for a test: a person's page, and the diary itself
function T4CitizenPage(c)
	local D = diary()
	return D and D.P[c], D
end
function T4CitizenLook()	-- the monthly look once more
	local D = diary()
	if D and D.m then D.m = D.m - 1 look_at_all() end
end

end
