-- Long runs of one saved city at several settings of Same-sex couples, to see what becomes of the population. Each
-- run loads the save afresh. The same for every run: God mode (the treasury refills, no elections, rebels or coups),
-- no random disasters, wages doubled so that nobody is too poor to have a child, and the population ceiling of 1500
-- lifted, which would otherwise hide any difference. Nothing is saved. For test copies only (tools/beside.sh).
--   arms: { { name, percent, edict }, ... }   edict: Same-Sex Marriages is passed
return function(arms, years, save, opts)
	opts = opts or {}
	local function say(s) print("[UI4K] TEST: TRIAL " .. s) FlushLogFile() end
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	years, save = years or 40, save or "Heaven Island 2"
	local born, came = 0, 0

	-- every class that holds the game's own function gets the counting one
	local spawn = g_Classes.Citizen.SpawnChild
	local function counted(self, ...) born = born + 1 return spawn(self, ...) end
	for _, class in pairs(g_Classes) do
		if rawget(class, "SpawnChild") == spawn then rawset(class, "SpawnChild", counted) end
	end
	local arrive = SpawnImmigrant
	rawset(_G, "SpawnImmigrant", function(...) came = came + 1 return arrive(...) end)
	rawset(_G, "GameOver", function() end)

	-- Only the figures are wanted: all that is there to be looked at goes down or off. None of it touches the rules.
	local function turn_down()
		for _, one in ipairs{ { "shade", 0 }, { "sharp", 0 }, { "bloom", 0 }, { "lamps", "off" }, { "headlights", "off" }, { "weather", "clear" } } do
			pcall(T4RulesSet, one[1], one[2])
		end
		if not opts.engine then return end
		local D = EngineOptionsData
		for option, level in pairs(D.PresetValues.Low or {}) do
			local over = D[option .. "Overrides"]
			for k, v in pairs(over and over[level] or {}) do pcall(function() hr[k] = v end) end
		end
		for k, v in pairs(D.RenderSizeOverrides and D.RenderSizeOverrides["33%"] or {}) do pcall(function() hr[k] = v end) end
		pcall(ShowInGameInterface, false)
		pcall(function() local low = cameraRTS.GetZoomLimits() cameraRTS.SetZoom(low, 0) ViewPos(point(3000, 3000)) end)
	end

	local function row(arm, year0, w0)
		local all = GetObjects{ class = "Citizen" }
		local n, gay, same, mixed, kids, old, homeless = 0, 0, 0, 0, 0, 0, 0
		for i = 1, #all do
			local c = all[i]
			if IsValid(c) and not IsDead(c) then
				n = n + 1
				if c.is_gay then gay = gay + 1 end
				if c.is_child then kids = kids + 1 end
				if c:Age() >= 65 then old = old + 1 end
				if not c.home then homeless = homeless + 1 end
				local s = c.spouse
				if s and IsValid(s) and c.gender == "Female" then
					if s.gender == "Female" then same = same + 1 else mixed = mixed + 1 end
				elseif s and IsValid(s) and s.gender == "Male" then
					same = same + 1
				end
			end
		end
		say(string.format("%s after %d: people %d born %d arrived %d children %d old %d gay %d couples-same %d couples-mixed %d homeless %d money %d wall %d",
			arm, GetYear() - year0, n, born, came, kids, old, gay, same / 2, mixed, homeless, UIPlayer.money, os.time() - w0))
	end

	for _, arm in ipairs(arms) do
		local name, percent, edict = arm[1], arm[2], arm[3]
		if load(save, say, 4) then
			T4RulesSet("god", "on")
			T4RulesSet("disasters", "off")
			T4RulesSet("couples", percent)
			for _, id in ipairs{ "rampyears", "rampincome", "rampmoney" } do T4RulesSet(id, "off") end
			UIPlayer.money = 5000000
			rawset(_G, "GetMapMaxCitizens", function() return 100000 end)
			rawset(_G, "MigrationMaxCitizens", 100000)
			if edict and not ActiveEdicts.SameSexMarriages then EdictSameSexMarriages:Create() end
			local places = GetObjects{ classes = "Building" }
			for i = 1, #places do
				local b = places[i]
				if IsValid(b) and b:IsKindOf("Workplace") and b.salary then pcall(b.SetSalary, b, b.salary * 2) end
			end
			turn_down()
			born, came = 0, 0
			local year0, mark, w0, ticks = GetYear(), 0, os.time(), 0
			PopupNotificationsSuspend("test script")
			say(name .. " starts: couples " .. tostring(T4RulesGet("couples")) .. " marriages " .. tostring(ActiveEdicts.SameSexMarriages and true or false))
			row(name, year0, w0)
			while GetYear() - year0 < years and os.time() - w0 < 10000 do
				if UIPlayer.money < 2000000 then UIPlayer.money = 5000000 end
				if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
				if IsPaused() then Resume() end
				if GetTimeFactor() ~= 128000 then SetTimeFactor(128000) end
				Sleep(200)
				-- (at this speed used-up objects pile up faster than they are cleared, and the game dies at some 20,000)
				ticks = ticks + 1
				if ticks % 5 == 0 then collectgarbage("collect") end
				if opts.watch and ticks % 10 == 0 then say("tick " .. ticks .. " year " .. (GetYear() - year0) .. " game " .. GameTime() .. " lua " .. collectgarbage("count")) end
				if GetYear() - year0 >= mark + 1 then
					mark = GetYear() - year0
					row(name, year0, w0)
				end
			end
			SetTimeFactor(1000)
			say(name .. " ended after " .. (GetYear() - year0) .. " years and " .. (os.time() - w0) .. " s")
		else
			say(name .. " did not load")
		end
	end
	T4RulesSet("couples", 20)
	T4RulesSet("god", "game")
	T4RulesSet("disasters", "game")
	say("END")
end
