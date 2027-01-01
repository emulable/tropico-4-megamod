-- Incarceration in the almanac (mod\t4people.lua): the troubled city (AppData/t4trouble.sav) gets prisons, people turn
-- to crime and are arrested with the game's own functions, others are arrested by order, three years go by until the
-- sentences are over. The mod's numbers are held against a second record made here from the prisons' own lists.
-- It also counts what became of people who stopped being "unemployed", for the row Found Work. Saves nothing.
local function say(s)
	s = "[UI4K] TEST: PRISON " .. s
	while #s > 0 do print(string.sub(s, 1, 215)) s = string.sub(s, 216) if #s > 0 then s = "[UI4K] TEST: PRISON  .. " .. s end end
	FlushLogFile()
end
local NEEDS = { "home", "work", "food", "care", "safety" }
local function look(c)
	local hp = c.happiness
	local function low(k) return type(hp) == "table" and type(hp[k]) == "number" and hp[k] < 40 end
	return { home = not c.home or c.home:IsKindOf("Shack"), work = c:IsKindOf("Unemployed"),
		food = low("FoodQuality"), care = low("HealthCare"), safety = low("CrimeSafety") }
end
local function plain(s) return tostring(s and string.gsub(string.gsub(s, "<newline>", " / "), "<[^>]*>", "")) end
return {
	scenario = "game", ui_size = 160,
	steps = {
		function(h)
			local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4trouble.sav", say, 2) then return end
			local G = g_T4PEOPLE
			PopupNotificationsSuspend("prison test")
			rawset(_G, "GameOver", function() end)
			UIPlayer:Payment(500000, false, "other_income")
			local function build(class)
				local x, y = terrain.GetMapSize()
				for try = 1, 4000 do
					local ok, can, pos, angle = pcall(CanPlaceAtPos, class, point(AsyncRand(x), AsyncRand(y)), UIPlayer)
					if ok and can then
						local b = PlaceObject(class)
						b:SetPos(pos) b:SetAngle(angle or 0)
						if b.SetPlayer then pcall(b.SetPlayer, b, UIPlayer) end
						if b.GameInit then pcall(b.GameInit, b) end
						return b
					end
				end
			end
			local function cells() local n, full = 0, 0 for _, b in ipairs(GetObjects{ classes = "PrisonImpl" }) do n, full = n + b.max_customers, full + #b.customers end return n, full end
			-- (cells open with the guards at work; here every prison has fourteen from the start)
			for i = 1, 2 do build("Prison") end
			for _, b in ipairs(GetObjects{ classes = "Prison" }) do
				rawset(b, "RecalcMaxCustomers", function(self) self.max_customers = 14 end)
				rawset(b, "SetMaxCustomers", function(self) self.max_customers = 14 end)
				b.max_customers = 14
			end
			local n, full = cells()
			say("cells " .. n .. ", taken " .. full .. ", saved count had prisons: " .. tostring(g_T4PeopleData and g_T4PeopleData.prison_from))
			-- the second record
			local inside, own, history, ended = {}, { sent = 0, released = 0, again = 0 }, {}, {}
			local before, terms, last_unemployed, went_in, stay, turned = {}, {}, {}, {}, {}, {}
			local function follow(t)	-- a person who changed jobs is a new object: move what is kept about them along
				local moved = {}
				for c in pairs(t) do if rawget(c, "cloned_in") then moved[#moved + 1] = c end end
				for i = 1, #moved do local c, to = moved[i], moved[i].cloned_in if t[to] == nil then t[to] = t[c] end t[c] = nil end
				return #moved > 0
			end
			local months, agree, differ, first = 0, 0, 0, nil
			local function month_check()
				months = months + 1
				local m = GameTime() / MonthLength
				for _, t in ipairs{ inside, history, before, terms, last_unemployed, went_in, turned } do while follow(t) do end end
				local list = {}
				for _, b in ipairs(GetObjects{ classes = { "PrisonImpl", "Dungeon", "LaborCamp" } }) do for i = 1, #b.customers do local c = b.customers[i] if c.prison == b then list[c] = true end end end
				local function lately(c, m)
					local t = {}
					for _, seen in ipairs(history[c] or {}) do if m - seen.m <= 12 then for _, x in ipairs(NEEDS) do if seen[x] then t[x] = true end end end end
					return t
				end
				for _, c in ipairs(UIPlayer:GetCitizens()) do
					if c:IsKindOf("Criminal") and not turned[c] and months > 1 then turned[c] = lately(c, m) own.turned = (own.turned or 0) + 1 end
				end
				local k = 0
				for c in pairs(list) do
					k = k + 1
					if not inside[c] then
						inside[c] = true
						own.sent = own.sent + 1
						if terms[c] then own.again = own.again + 1 end
						terms[c] = true
						went_in[c] = GameTime()
						before[c] = turned[c] or lately(c, m)
					end
				end
				for c in pairs(inside) do
					if not list[c] then
						inside[c] = nil
						if IsValid(c) and not c.death_reason then
							own.released = own.released + 1
							local months_in = (GameTime() - went_in[c]) / MonthLength
							stay[months_in] = (stay[months_in] or 0) + 1
						end
					end
				end
				for _, c in ipairs(UIPlayer:GetCitizens()) do
					local h2 = history[c] or {}
					history[c] = h2
					local s = look(c)
					s.m = m
					h2[#h2 + 1] = s
					if #h2 > 13 then table.remove(h2, 1) end
					if c:IsKindOf("Unemployed") then last_unemployed[c] = true
					elseif last_unemployed[c] then
						last_unemployed[c] = nil
						local how = c.prison and "prison" or c:IsKindOf("Criminal") and "crime" or c.is_retiree and "retired" or c.is_student and "school" or c.workplace and "a job" or "other: " .. c.class
						ended[how] = (ended[how] or 0) + 1
					end
				end
				local d = g_T4PeopleData
				if d.now.prison == k then agree = agree + 1 else differ = differ + 1 first = first or ("month " .. months .. ": mod " .. tostring(d.now.prison) .. ", here " .. k) end
			end
			local inner = UIPlayer.AddHistory
			rawset(UIPlayer, "AddHistory", function(self, amount, building, kind, ...)
				local r = inner(self, amount, building, kind, ...)
				if kind == "homeless_count" then local ok, err = pcall(month_check) if not ok then say("check failed: " .. tostring(err)) end end
				return r
			end)
			local function pick(k, test, act)
				local list = UIPlayer:GetCitizens()
				list:Shuffle()
				for i = 1, #list do
					local c = list[i]
					if k > 0 and IsValid(c) and not c.is_child and not c.prison and not c.is_retiree and test(c) then k = k - 1 CreateGameTimeThread(function() act(c) end) end
				end
			end
			local function run(want, secs)
				local r0, m0 = RealTime(), months
				while months - m0 < want and RealTime() - r0 < secs * 1000 do
					if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
					if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
					Sleep(50)
				end
			end
			local function jail(c) local cell = GetPrisonCell(c) if cell then c:GetOffCar() c:LogThought("arrested") c:SetCommand("GoPrisoner", cell) end end
			run(3, 30)
			say("prisons " .. #GetObjects{ classes = "Prison" })
			-- twelve out of work turn to crime by the game's own rule, and are taken in two months later
			pick(12, function(c) return c:IsKindOf("Unemployed") and c:CanBecomeCriminal(true) end, function(c) c:GetOffCar() c:BecomeCriminal(true) end)
			run(2, 20)
			say("criminals " .. GetCriminalCount())
			pick(12, function(c) return c:IsKindOf("Criminal") end, jail)
			-- and six people with a job, by order
			pick(6, function(c) return c.workplace and not c.is_student and not c:IsKindOf("Military") end, jail)
			run(9, 45)	-- (the walk to the prison takes months)
			local Y = g_T4PeopleData.years[GetYear()]
			say("after the arrests: mod now " .. g_T4PeopleData.now.prison .. ", sent " .. T4PeopleLately("sent") .. "; here " .. own.sent)
			rawset(_G, "prison_test", { own = own, before = before, inside = inside, ended = ended, stay = stay, run = run, jail = jail, pick = pick,
				result = function() return agree, differ, first, months end })
			SetTimeFactor(1000)
		end,
		function(h)
			local T, G = prison_test, g_T4PEOPLE
			PauseGame()
			-- the year before prison: the mod's page against the second record
			local same, other, first = 0, 0, nil
			for c in pairs(T.inside) do
				local p = g_T4PeopleData.P[c]
				for _, k in ipairs(NEEDS) do
					local a, b = p and p.before and p.before[k] or false, T.before[c][k] or false
					if a == b then same = same + 1 else other = other + 1 first = first or (k .. ": mod " .. tostring(a) .. ", here " .. tostring(b) .. ", " .. c.class) end
				end
			end
			say("the year before prison, five needs a person: same " .. same .. ", different " .. other .. " " .. tostring(first))
			for _, key in ipairs{ "prison", "prison_before", "prison_after", "crime_work", "work", "jobs" } do local title, text = T4PeopleText(key) say("NOTE " .. tostring(title) .. ": " .. plain(text)) end
			local jailed, held, shown = 0, 0, 0
			for c in pairs(T.inside) do
				held = held + 1
				local p = T4CitizenPage(c)
				if p and p.jail then jailed = jailed + 1 end
				if shown < 5 then
					shown = shown + 1
					local topics, keys = T4CitizenTopics(c), {}
					for i = 1, #topics do if topics[i].words then keys[#keys + 1] = topics[i].key end end
					T4CitizenClick()
					say("INMATE " .. c.class .. ": " .. table.concat(keys, " ") .. " | " .. plain(T4CitizenMind(c)))
				end
			end
			say("inside " .. held .. ", of whom the citizens' diary says so " .. jailed)
			ShowAlmanac() Sleep(2500)
			local almanac = dlgAlmanac
			almanac:SetTab("People") Sleep(1500)
			h.shot("people_tab")
			local function rows(tag)
				local page, out, n = almanac.right_dlg, 0, 0
				for a = 1, 3 do for b = 1, 6 do
					local t = rawget(page, "idTextPart" .. a .. b)
					if t then n = n + 1 if t.box:maxy() > page.box:maxy() then out = out + 1 if out == 1 then say("row " .. a .. b .. " " .. tostring(t.box) .. " page " .. tostring(page.box)) end end end
				end end
				say(tag .. ": right page " .. tostring(almanac.right) .. ", rows " .. n .. ", outside the page " .. out)
			end
			rows("PeopleInNeed")
			local link = rawget(almanac.right_dlg, "idTextPart35")
			if link then link:OnClick() Sleep(900) end
			rows("Incarceration")
			h.shot("prison_page")
			for _, part in ipairs{ "Part11", "Part15", "Part31", "Part32" } do
				local t = rawget(almanac.right_dlg, "idText" .. part)
				if t then t:OnClick() Sleep(800) end
				local body = rawget(almanac.right_dlg, "idTextPlain_text")
				if body then
					local _, high = body:MeasureText(body:GetText(), 100, 100, 100, body.box:sizex())
					say("note behind " .. part .. ": needs " .. tostring(high) .. " of " .. body.box:sizey())
				end
				h.shot("prison_note_" .. part)
				almanac:SetRightPage("PeoplePrison") Sleep(500)
			end
			CloseAlmanac() Sleep(500)
			ResumeGame(true)
			say("errors " .. tostring(G.errors) .. " " .. tostring(G.last_error) .. ", soft " .. tostring(G.soft_errors))
		end,
		function(h)
			local T, G = prison_test, g_T4PEOPLE
			T.run(34, 70)
			-- some of the released are sent back
			local back = {}
			for c, p in pairs(g_T4PeopleData.P) do if p.out and IsValid(c) and not c.prison and #back < 3 then back[#back + 1] = c end end
			for i = 1, #back do local c = back[i] CreateGameTimeThread(function() T.jail(c) end) end
			T.run(8, 30)
			SetTimeFactor(1000)
			PauseGame()
			local agree, differ, first, months = T.result()
			say("people in prison, month by month: the same in " .. agree .. " of " .. months .. ", different in " .. differ .. " " .. tostring(first))
			local t = { sent = 0, sent_crime = 0, sent_again = 0, released = 0, helped_work = 0, ended_work = 0, died_inside = 0, turned = 0, ended_crime = 0 }
			for _, Y in pairs(g_T4PeopleData.years) do if (Y.months_prison or 0) > 0 then for k in pairs(t) do t[k] = t[k] + (Y[k] or 0) end end end
			say("in all: mod sent " .. t.sent .. " (for crime " .. t.sent_crime .. ", again " .. t.sent_again .. "), released " .. t.released .. ", died inside " .. t.died_inside ..
				"; here sent " .. T.own.sent .. ", again " .. T.own.again .. ", released " .. T.own.released)
			local s = {}
			for k, n in pairs(T.stay) do s[#s + 1] = k .. " months: " .. n end
			table.sort(s)
			say("time served: " .. table.concat(s, ", "))
			s = {}
			for k, n in pairs(T.ended) do s[#s + 1] = k .. " " .. n end
			table.sort(s)
			say("people who stopped being unemployed: " .. table.concat(s, ", ") .. "; the mod: found work " .. t.helped_work .. " (this year's tables), ended otherwise " .. t.ended_work .. " (of these to crime " .. t.ended_crime .. "); turned to crime: mod " .. t.turned .. ", here " .. tostring(T.own.turned))
			for _, key in ipairs{ "prison", "prison_before", "prison_after" } do local title, text = T4PeopleText(key) say("NOTE " .. tostring(title) .. ": " .. plain(text)) end
			local out = 0
			for _, c in ipairs(UIPlayer:GetCitizens()) do
				local p = T4CitizenPage(c)
				if p and p.out then
					out = out + 1
					if out <= 6 then
						local topics, keys = T4CitizenTopics(c), {}
						for i = 1, #topics do if string.find(topics[i].key, "free") or string.find(topics[i].key, "jail") then keys[#keys + 1] = topics[i].key .. ": " .. tostring(T4CitizenSay(c, topics[i].key)[1]) end end
						T4CitizenClick()
						say("RELEASED " .. c.class .. ", month " .. tostring(p.out) .. ": " .. table.concat(keys, " | ") .. " || on their mind: " .. plain(T4CitizenMind(c)))
					end
				end
			end
			say("released, by the citizens' diary: " .. out .. "; its errors " .. tostring(g_T4CITIZENS.errors) .. " " .. tostring(g_T4CITIZENS.last_error))
			ResumeGame(true)
			say("END errors " .. tostring(G.errors) .. " " .. tostring(G.last_error) .. ", soft " .. tostring(G.soft_errors))
		end,
	},
}
