-- The citizens' diary (mod\t4citizens.lua) in a new small city over about eight years at top speed: what the diary
-- wrote down against a second record kept by the test; every topic with every line it can say, from pages made up
-- by hand; a save to a scratch file and a load of it; three failures on purpose. Nothing goes into the save folder.
local function say(s) print("[UI4K] TEST: DIARY " .. s) FlushLogFile() end
local FILE = "AppData/t4diary-test.sav"
return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4CITIZENS")
			if not G or not rawget(_G, "T4CitizenPage") then say("the mod file is not loaded") return end
			local ok, lib = pdofile("ui4k-dev/test-scripts/lib/diarylook.lua")
			local L = lib(say)
			PopupNotificationsSuspend("diary test")
			rawset(_G, "GameOver", function() end)
			local n = T4CitizenBank()
			say("bank: topics " .. n.topics .. " with " .. n.topic_lines .. " lines, wrong " .. #n.wrong .. " " .. tostring(n.wrong[1]))

			-- years at top speed; the police and the food are taken away for a while so that there is something to write
			local clones = 0
			local old_msg = Msg
			local function crooks(k)
				local list = UIPlayer:GetCitizens()
				list:Shuffle()
				for i = 1, #list do
					local c = list[i]
					if k > 0 and IsValid(c) and not c.is_child and c.CanBecomeCriminal and not c.criminal and c:CanBecomeCriminal(true) then
						k = k - 1
						CreateGameTimeThread(function() c:GetOffCar() c:BecomeCriminal(true) end)
					end
				end
			end
			local docks = GetObjects{ classes = "Dock" }
			for i = 1, 60 do SpawnImmigrant(docks[1 + i % #docks]) end
			UIPlayer:Payment(200000, false, "other_income")
			local m0, last, r0 = GameTime() / MonthLength, -1, RealTime()
			while GameTime() / MonthLength - m0 < 100 and RealTime() - r0 < 170000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
				local list = UIPlayer:GetCitizens()
				for i = 1, #list do
					local c = list[i]
					if rawget(c, "cloned_in") then L.cloned(c, c.cloned_in) end
				end
				L.watch(list)
				local m = GameTime() / MonthLength - m0
				if m ~= last then
					last = m
					if m % 12 == 5 and m > 20 then crooks(2) end
					if m == 30 or m == 42 then for _, b in ipairs(GetObjects{ classes = "Workplace" }) do pcall(b.SetSalary, b, Max(1, b.salary * 7 / 10)) end end
					if m == 60 or m == 70 then for _, b in ipairs(GetObjects{ classes = "Workplace" }) do pcall(b.SetSalary, b, b.salary * 14 / 10 + 1) end end
					if UIPlayer.money < 20000 then UIPlayer:Payment(100000, false, "other_income") end
				end
				Sleep(30)
			end
			SetTimeFactor(1000)
			PauseGame()
			local list = UIPlayer:GetCitizens()
			local _, D = T4CitizenPage(list[1])
			say("played " .. (GameTime() / MonthLength - m0) .. " months in " .. (RealTime() - r0) / 1000 .. " s; year " .. GetYear() .. ", people " .. #list .. ", errors " .. tostring(G.errors) .. " " .. tostring(G.last_error) .. "; diary from month " .. tostring(D and D.from) .. ", last look " .. tostring(D and D.m))
			L.compare(list)
			L.census(list, 10, 2)
			L.again(list)

			-- jobs and homes: the page against the person
			local right, wrong = 0, 0
			for i = 1, #list do
				local c, p = list[i], T4CitizenPage(list[i])
				if p and not c.is_child and not c.is_student then
					if (p.w or false) == (IsValid(c.workplace) and c.workplace or false) and (p.h or false) == (IsValid(c.home) and c.home or false) then right = right + 1 else wrong = wrong + 1 end
				end
			end
			say("job and home on the page as they are: " .. right .. ", changed since the last look or wrong: " .. wrong)
		end,
		function(h)
			-- pages made up by hand, one kind of life each, and everything such a person can say
			local G, list = g_T4CITIZENS, UIPlayer:GetCitizens()
			local adult, child, retiree
			for i = 1, #list do
				local c = list[i]
				if not adult and not c.is_child and IsValid(c.workplace) and IsValid(c.home) and not c.is_student and c.spouse and IsValid(c.spouse) then adult = c end
				if not child and c.is_child and not c.is_toddler and IsValid(c.workplace) then child = c end
			end
			local _, D = T4CitizenPage(list[1])
			local m = GameTime() / MonthLength
			local mate = false
			local function life(c, title, p)
				if not c then say("LIFE " .. title .. ": nobody fits") return end
				p.b, p.m = p.b or m - 100, m
				if p.w == nil then p.w, p.wm, p.wn, p.wp = c.workplace, m - 40, c.workplace and c.workplace.display_name, 0 end
				if p.h == nil then p.h, p.hm = c.home, m - 70 end
				local keep = D.P[c]
				D.P[c] = p
				local topics, keys = T4CitizenTopics(c), {}
				for i = 1, #topics do if topics[i].words then keys[#keys + 1] = topics[i].key end end
				say("LIFE " .. title .. ": " .. table.concat(keys, " "))
				for i = 1, #keys do
					local lines, label = T4CitizenSay(c, keys[i])
					for k = 1, #lines do say("SAY [" .. keys[i] .. "] (" .. tostring(label) .. ") " .. lines[k]) end
				end
				D.P[c] = keep
			end
			local someone = adult and adult.name
			local function ev(...) local t = {} for i, what in ipairs{ ... } do t[i] = { m - 8 + i, what } end return t end
			life(adult, "nothing works", { new = true, r = { Food = { 3, m - 20 }, Fun = { 2, m - 30 }, Faith = { 4, m - 50 }, Health = { 2, m - 25 }, Lux = { 3, m - 40 }, cut = { 2, m - 5 } }, t = { cut = m - 5 }, down = 3, lo = 14, is_worst = true, y = 30, y2 = 45, ny = 7, isl = 1 })
			life(adult, "it works again", { new = true, got = { Food = { 2, m - 20, m - 1 }, Fun = { 3, m - 30, m }, Faith = { 2, m - 40, m }, Health = { 3, m - 22, m - 2 }, Lux = { 3, m - 40, m }, Work = { 4, m - 9, m - 1 } }, up = 3, hi = 30, is_best = true, y = 75, y2 = 60, ny = 6, r = { raise = { 2, m - 3 } }, t = { raise = m - 3 } })
			life(adult, "a hard one", { new = true, n = { robbed = 3, fired = 2, arrested = 2, protest = 3, speech = 4, widowed = 1, lost_child = 1, lost_parent = 1, married = 2 }, t = { robbed = m - 4, fired = m - 3, arrested = m - 2, protest = m - 9, speech = m - 1 }, jobs = 4, moves = 3, late = { someone, m - 14 }, kid = { someone, m - 8 }, par = { someone, m - 30, "Female" }, ev = ev("fired", "robbed", "robbed", "widowed", "cut"), up = 1, y = 60, y2 = 40, ny = 3 })
			life(adult, "a long one", { new = true, wm = m - 100, wn = adult and adult.workplace.display_name, wp = 1000, w = adult and adult.workplace, h = adult and adult.home, hm = m - 90, sm = m - 60, n = { robbed = 1, arrested = 1, married = 1, baby = 2 }, t = { robbed = m - 40, arrested = m - 50, baby = m - 5 }, jobs = 2, moves = 1, late = { someone, m - 80 }, at = { Fun = { adult and adult.workplace, 4 }, Food = { adult and adult.workplace, 6 }, Faith = { adult and adult.workplace, 3 } }, ev = ev("house", "raise", "baby"), down = 1, y = 40, y2 = 60, ny = 3 })
			life(adult, "a mixed year, no job", { new = true, w = false, old = { adult and adult.workplace.display_name, 60 }, r = { Work = { 4, m - 20 } }, ev = ev("lost_parent", "married", "fired", "house") })
			if adult then
				local keep = adult.prison
				life(adult, "out of prison, no work", { new = true, w = false, out = m - 9, n = { arrested = 1 }, t = { arrested = m - 45 } })
				adult.prison = adult.workplace	-- (only for the look)
				life(adult, "in prison", { new = true, w = false, jail = m - 14, r = { Food = { 4, m - 9 }, Fun = { 3, m - 9 } }, n = { arrested = 1 }, t = { arrested = m - 14 } })
				adult.prison = keep
			end
			life(child, "a child", { new = true, sc = child and child.workplace, scm = m - 26, moves = 2, par = { someone, m - 7, "Male" }, r = { Food = { 2, m - 11 } }, up = 1, y = 70, y2 = 50 })
			-- the names of the people beside them, checked: do they work, live or study there
			local named, right = 0, 0
			for i = 1, #list do
				local c = list[i]
				local topics = T4CitizenTopics(c)
				for j = 1, #topics do
					local t = topics[j]
					if t.words and rawget(t.words, "mate") then
						named = named + 1
						local at = t.key == "h_neighbour" and c.home.tenants or t.key == "c_mate" and c.workplace.customers or c.workplace.workers
						for k = 1, #at do if at[k] ~= c and string.find(Translate(at[k].name), t.words.mate, 1, true) then right = right + 1 break end end
						if named <= 3 then say("BESIDE " .. t.key .. ": " .. tostring(T4CitizenSay(c, t.key)[1])) end
					end
				end
			end
			say("people named by others: " .. named .. ", found at that place " .. right)
			say("errors " .. tostring(G.errors) .. " " .. tostring(G.last_error))
		end,
		function(h)
			-- saved to a scratch file and loaded again
			local list = UIPlayer:GetCitizens()
			local function sum()
				local all, pages, robbed, jobs, happy, months, late = UIPlayer:GetCitizens(), 0, 0, 0, 0, 0, 0
				for i = 1, #all do
					local p = T4CitizenPage(all[i])
					if p then
						pages = pages + 1
						robbed, jobs, happy = robbed + (p.n and p.n.robbed or 0), jobs + (p.jobs or 0), happy + (p.y or 0)
						months, late = months + (p.wm or 0) + (p.hm or 0), late + (p.late and 1 or 0)
					end
				end
				return pages .. " pages, robbed " .. robbed .. ", jobs " .. jobs .. ", happiness " .. happy .. ", months " .. months .. ", widowed " .. late
			end
			local before = sum()
			local t0 = RealTime()
			ExecuteSaveGame(FILE, "diary test", nil, nil, true)
			for i = 1, 60 do Sleep(500) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
			say("saved: " .. tostring(io.exists(FILE)) .. ", " .. tostring(io.getsize(FILE, true)) .. " bytes, " .. (RealTime() - t0) .. " ms")
			Sleep(1500)
			rawset(_G, "g_T4CitizenDiary", { v = 1, from = 0, looked = true, m = 0, P = {}, isl = {} })	-- (as if another city had been played)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load(FILE, say, 2) then return end
			PauseGame()
			say("BEFORE " .. before)
			say("AFTER  " .. sum())
			local G = g_T4CITIZENS
			-- three failures: the game goes on, and the thoughts are the game's own
			local c = UIPlayer:GetCitizens()[1]
			local _, D = T4CitizenPage(c)
			say("errors before the failures " .. tostring(G.errors) .. " " .. tostring(G.last_error))
			D.P[c] = { b = "not a month", r = 7, n = 7 }
			for i = 1, 4 do c:LogThought(i % 2 == 0 and "no food" or "am robbed") end
			say("failed on purpose: errors " .. tostring(G.errors) .. ", stopped " .. tostring(G.stopped) .. "; the panel still says: " .. tostring(c:GetThought(1)))
			ResumeGame(true)
			G.errors, G.stopped, D.P[c] = 0, false, nil
			-- and without the diary nothing is kept
			G.diary = false
			c:LogThought("am robbed")
			say("switched off: the page after a robbery " .. tostring(D.P[c]))
			G.diary = true
			say("END errors " .. tostring(G.errors))
		end,
	},
}
