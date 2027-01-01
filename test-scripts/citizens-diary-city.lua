-- The citizens' diary in a grown, troubled city: a save made without a diary is loaded (AppData/t4trouble.sav), about
-- fourteen months go by, and the diary is held against a second record; how often it is spoken of, what a child, a
-- storm and "again" sound like, what the recording costs, three failures on purpose. Nothing is saved.
local function say(s)
	s = "[UI4K] TEST: DIARY " .. s
	while #s > 0 do print(string.sub(s, 1, 215)) s = string.sub(s, 216) if #s > 0 then s = "[UI4K] TEST: DIARY  .. " .. s end end
	FlushLogFile()
end
return {
	scenario = "game",
	steps = {
		function(h)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4trouble.sav", say, 2) then return end
			local G = g_T4CITIZENS
			local _, lib = pdofile("ui4k-dev/test-scripts/lib/diarylook.lua")
			local L = lib(say)
			PopupNotificationsSuspend("diary test")
			rawset(_G, "GameOver", function() end)
			say("a save without a diary: " .. tostring(rawget(_G, "g_T4CitizenDiary")) .. ", people " .. #UIPlayer:GetCitizens())
			local m0, r0, last = GameTime() / MonthLength, RealTime(), -1
			local works = GetObjects{ classes = "Workplace" }
			while GameTime() / MonthLength - m0 < 14 and RealTime() - r0 < 75000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
				local list = UIPlayer:GetCitizens()
				for i = 1, #list do if rawget(list[i], "cloned_in") then L.cloned(list[i], list[i].cloned_in) end end
				L.watch(list)
				local m = GameTime() / MonthLength - m0
				if m ~= last then
					last = m
					if m == 1 or m == 7 then	-- the game's own firing, twelve people, the same ones twice if they found work
						local k = 0
						for i = 1, #list do
							local c = list[i]
							if k < 12 and IsValid(c) and IsValid(c.workplace) and not c.is_child and not c.is_student and not c.is_military and c.GetFired then
								k = k + 1
								CreateGameTimeThread(function() c:GetFired(true) end)
							end
						end
					end
					if m == 3 or m == 6 or m == 9 then	-- a cut made with many clicks, three times
						for _, b in ipairs(works) do if IsValid(b) then for k = 1, 3 do pcall(b.SetSalary, b, Max(1, b.salary - 1)) end end end
					end
				end
				Sleep(20)
			end
			SetTimeFactor(1000)
			PauseGame()
			local list = UIPlayer:GetCitizens()
			local _, D = T4CitizenPage(list[1])
			say("played " .. (GameTime() / MonthLength - m0) .. " months in " .. (RealTime() - r0) / 1000 .. " s, people " .. #list .. ", errors " .. tostring(G.errors) .. " " .. tostring(G.last_error))
			local cuts = {}
			for i = 1, #list do local p = T4CitizenPage(list[i]) local k = p and p.r and p.r.cut and p.r.cut[1] or 0 cuts[k] = (cuts[k] or 0) + 1 end
			say("pay cuts in a row, people: none " .. (cuts[0] or 0) .. ", 1: " .. (cuts[1] or 0) .. ", 2: " .. (cuts[2] or 0) .. ", 3: " .. (cuts[3] or 0) .. ", 4 and more: " .. ((cuts[4] or 0) + (cuts[5] or 0) + (cuts[6] or 0) + (cuts[9] or 0)))
			L.compare(list)
			local t0 = GetClock()
			L.census(list, 4, 1)
			local t1 = GetClock()
			say("CLOCK the census of " .. #list .. " people, 4 clicks each: " .. (t1 - t0))
			T4CitizenLook()
			say("CLOCK the monthly look at everybody: " .. (GetClock() - t1))
			Sleep(1000)
			say("CLOCK a second and a bit is " .. (GetClock() - t1))
			L.again(list)
			-- the price of listening
			local c = list[1]
			local ours, games = Unit.LogThought, G.inner[Unit.LogThought]
			t0 = GetClock() for i = 1, 20000 do games(c, i % 2 == 0 and "no service: Fun" or "no service: Faith") end
			local a = GetClock() - t0
			t0 = GetClock() for i = 1, 20000 do ours(c, i % 2 == 0 and "no service: Fun" or "no service: Faith") end
			say("20,000 events: CLOCK the game alone " .. a .. ", with the diary " .. (GetClock() - t0))
		end,
		function(h)
			local G, list, m = g_T4CITIZENS, UIPlayer:GetCitizens(), GameTime() / MonthLength
			local _, D = T4CitizenPage(list[1])
			local child, adult
			for i = 1, #list do
				local c = list[i]
				if not child and c.is_child and not c.is_toddler and IsValid(c.workplace) then child = c end
				if not adult and not c.is_child and IsValid(c.workplace) and IsValid(c.home) then adult = c end
			end
			local function life(c, title, p)
				if not c then say("LIFE " .. title .. ": nobody fits") return end
				p.b, p.m, p.new = m - 100, m, true
				D.P[c] = p
				local topics = T4CitizenTopics(c)
				for i = 1, #topics do
					if topics[i].words then
						local lines, label = T4CitizenSay(c, topics[i].key)
						for k = 1, #lines do say("SAY [" .. topics[i].key .. "] (" .. tostring(label) .. ") " .. lines[k]) end
					end
				end
			end
			life(child, "a child", { sc = child and child.workplace, scm = m - 26, moves = 2, h = child and child.home, par = { list[1].name, m - 7, "Male" }, r = { Food = { 2, m - 11 } }, up = 1, y = 70, y2 = 50 })
			D.isl = { hurricane = { m - 50, m - 30, m - 10 }, tornado = { m - 5 } }
			life(adult, "storms", { w = adult and adult.workplace, h = adult and adult.home })
			-- failures
			G.errors, G.stopped = 0, false
			local c = list[2]
			for i = 1, 4 do
				D.P[c] = { b = m, n = setmetatable({}, { __index = function() local x = nil return x.y end }) }
				c:LogThought(i % 2 == 0 and "fired" or "am robbed")
				local e, s = tostring(G.errors), tostring(G.stopped)
				say("failure " .. i .. ": errors " .. e .. ", stopped " .. s .. "; logged all the same: " .. tostring(c.thoughts[c.thoughts_index]))
			end
			D.P[c] = nil
			c:LogThought("no food")
			say("after the stop: page " .. tostring(D.P[c]) .. "; the panel says " .. tostring(c:GetThought(1)))
			ResumeGame(true)
			say("END")
		end,
	},
}
