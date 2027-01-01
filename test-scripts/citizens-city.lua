-- More citizen thoughts (mod\t4citizens.lua) in a big saved city (loads a save; saves nothing; run with
-- tools/savetest.sh). About 1,470 people of every age and job: everyone is asked for all the lines, twice;
-- what is true of how many people and what is on how many minds is counted, with a line shown for each topic;
-- how often people in need speak of their need; people clicked twenty times over; "but" and "and" lines;
-- a line for every job; the names of new arrivals and of people named again from each country; pictures of the
-- panel for a grown-up, a child and a toddler.
local SAVE = "1463_2000"
local function say(s) print("[UI4K] TEST: CITIZENSCITY " .. s) FlushLogFile() end
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/citizenlook.lua")
if not ok then error("citizenlook.lua: " .. tostring(lib)) end
local function run_months(months, seconds)
	local keep, m0, r0 = GetTimeFactor(), GameTime() / MonthLength, RealTime()
	SetTimeFactor(32000)
	while GameTime() / MonthLength - m0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return GameTime() / MonthLength - m0
end
return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4CITIZENS")
			if not G then say("the mod file is not loaded") return end
			local L = lib(say)
			local plain = L.plain
			rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local file = save_folder_path .. "/" .. SAVE .. ".sav"
			say("loading " .. SAVE .. " (found: " .. tostring(io.exists(file)) .. ")")
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)	-- the load routine's last steps
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("citizens test")
					for k = 1, 5 do
						if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
					end
					SetActiveSpeedIdx(4, true)
					if IsPaused() then Resume() end
					up = true
					break
				end
			end
			if not up then say("NOT LOADED") return end
			local before = {}
			local list = UIPlayer:GetCitizens()
			for i = 1, #list do before[list[i]] = true end
			say("loaded: year " .. GetYear() .. ", citizens " .. #list)
			L.bank()
			local played = run_months(4, 150)
			list = UIPlayer:GetCitizens()
			say("months played " .. played .. ", citizens " .. #list)

			local r = L.everyone(list)
			say("time for everyone, about four times over: " .. tostring(r.ms) .. " ms")
			L.need_share(list, 6)

			-- people in full: three in need, three not, four children, two toddlers, two of sixty or more
			local shown = { need = 0, fine = 0, child = 0, toddler = 0, old = 0 }
			local want = { need = 3, fine = 3, child = 4, toddler = 2, old = 2 }
			for i = 1, #list, 7 do
				local c = list[i]
				local _, _, need, band = T4CitizenMind(c)
				local kind = band == "toddler" and "toddler" or band ~= "adult" and "child" or need and "need" or "fine"
				local age = 0
				pcall(function() age = c:Age() end)
				if band == "adult" and age >= 60 and shown.old < want.old then kind = "old" end
				if shown[kind] < want[kind] then
					shown[kind] = shown[kind] + 1
					L.person(c, "PERSON (" .. kind .. ")")
					if kind ~= "toddler" then L.clicks(c, 20, "   CLICKED") end
				end
			end

			-- "but" and "and"
			local buts, ands = 0, 0
			for i = 1, #list, 11 do
				local c = list[i]
				if not c.is_child and not c.is_toddler then
					if buts < 5 and L.pairs_of(c, "but", 5) > 0 then buts = buts + 1 end
					if ands < 5 and L.pairs_of(c, "and", 5) > 0 then ands = ands + 1 end
				end
			end

			-- a line or two for every job
			local by_class = {}
			for i = 1, #list do
				local c = list[i]
				if not by_class[c.class] then
					local ours = T4CitizenThoughts(c)
					if #ours >= 3 then by_class[c.class] = plain(ours[2]) .. " / " .. plain(ours[3]) end
				end
			end
			for _, k in ipairs(L.sorted(by_class)) do say("JOB " .. k .. ": " .. by_class[k]) end

			-- tourists
			local tourists, told = {}, 0
			pcall(function()
				local all = GetObjects{ classes = "Tourist" }
				for i = 1, #all do tourists[#tourists + 1] = all[i] end
			end)
			for i = 1, #tourists do
				local t = tourists[i]
				local okt, ours, games = pcall(T4CitizenThoughts, t)
				if not okt then
					say("TOURIST FAILED: " .. tostring(ours))
					break
				elseif told < 5 and #ours >= 2 then
					told = told + 1
					say("TOURIST " .. tostring(t.class) .. ": " .. plain(ours[1]) .. " / " .. plain(ours[2]) .. "   (the game: " .. plain(games[1]) .. ")")
				end
			end
			say("tourists on the island: " .. #tourists)

			-- names: the people who came after the load, and people named again as arrivals from each country
			local new = {}
			for i = 1, #list do
				if not before[list[i]] and #new < 40 then new[#new + 1] = plain(GetFullName(list[i])) end
			end
			say("arrived or born since the load (first " .. #new .. "): " .. table.concat(new, ", "))
			for _, from in ipairs{ { "Tropico", 100 }, { "Jamaica", 10 }, { "Bahamas", 6 }, { "Haiti", 10 }, { "Cuba", 10 }, { "Venezuela", 6 }, { "US", 4 } } do
				local names, ours = L.named(from[1], from[2])
				say("named as from " .. from[1] .. " (" .. ours .. " of " .. #names .. " with a name of ours): " .. table.concat(names, ", "))
			end
			say("errors " .. tostring(G.errors) .. ", stopped " .. tostring(G.stopped) .. ", last " .. tostring(G.last_error))

			-- the panel: a grown-up with a pair line or a place line if there is one, a child, a toddler
			local grown, child, toddler
			for i = 1, #list do
				local c = list[i]
				local _, topic, _, band = T4CitizenMind(c)
				if band == "adult" and #T4CitizenThoughts(c) >= 6 then
					if not grown or topic == "but" or topic == "pollution_here" then grown = c end
				end
				if band == "child" and not child and #T4CitizenThoughts(c) >= 4 then child = c end
				if band == "toddler" and not toddler and #T4CitizenThoughts(c) >= 3 then toddler = c end
			end
			if grown then L.panel(h, grown, "city_thoughts_panel") end
			if child then L.panel(h, child, "city_thoughts_child") end
			if toddler then L.panel(h, toddler, "city_thoughts_toddler") end
			-- the panel left open over a few months: how often the line on the person's mind changed
			if grown then
				pcall(ShowInfoPanel, grown, true)
				local seen, changes, last = 0, 0, nil
				local keep = GetTimeFactor()
				SetTimeFactor(3000)
				local m0 = GameTime() / MonthLength
				for i = 1, 60 do
					Sleep(200)
					local text = grown:GetThought(1)
					seen = seen + 1
					if last and text ~= last then changes = changes + 1 end
					last = text
				end
				SetTimeFactor(keep)
				say("panel left open for " .. (GameTime() / MonthLength - m0) .. " months, looked at " .. seen .. " times: the line on the person's mind changed " ..
					changes .. " times; clicks counted so far " .. tostring(G.roll))
			end
		end,
	},
}
