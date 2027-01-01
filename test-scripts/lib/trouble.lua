-- The troubled test city: a saved city gets a crowd of new people and is then put through one trouble after the
-- other and out again, so that every almanac chart has something to draw. It uses what a player could do or what
-- the game does itself (places closed and opened again, pay cut and raised, arrivals, orders to kill, martial law,
-- rebels, criminals, dirtier factories, an empty treasury) and nothing is written into the statistics by hand.
-- Nothing here ends the game: a lost election or a coup is noted and the city goes on.
--   opts.save      the city to start from (tools\savetest.sh; the file itself is only read)
--   opts.years     how long;  opts.seconds  give up after so many seconds of real time
--   opts.file      where the finished city is saved: a full path outside the player's save folder
--   opts.squeeze   true: all troubles in the first two years (a quick check that each one bites)
return function(opts, h)
	local function say(s) print("[UI4K] TEST: TROUBLE " .. s) FlushLogFile() end
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	local save_game = ExecuteSaveGame	-- (loadsave refuses saves)
	if not load(opts.save, say, 4) then return false end
	local ended = 0
	rawset(_G, "GameOver", function(status, msg) ended = ended + 1 say("the game would have ended here (" .. tostring(status) .. ", " .. tostring(msg and Translate(msg)) .. "): it goes on") end)
	local NAME = "t4trouble"
	local shut, pay = {}, {}
	local function each(classes, f)
		local n = 0
		for _, class in ipairs(classes) do
			local list = g_Classes[class] and GetObjects{ classes = class } or {}
			for i = 1, #list do
				local b = list[i]
				if IsValid(b) and b:IsKindOf("Workplace") then
					local ok, err = pcall(f, b)
					if ok then n = n + 1 else say(class .. " FAILED: " .. tostring(err)) end
				end
			end
		end
		return n
	end
	local function close(...)
		return each({ ... }, function(b) if not shut[b] then shut[b] = b.max_workers b:SetMaxWorkers(0) end end)
	end
	local function open(...)
		return each({ ... }, function(b) if shut[b] then b:SetMaxWorkers(shut[b]) shut[b] = nil end end)
	end
	local function wages(percent)
		return each({ "Workplace" }, function(b)
			pay[b] = pay[b] or b.salary
			b:SetSalary(Max(1, pay[b] * percent / 100))
		end)
	end
	local function dirt(n) SetModifier(n, "Pollution", "", NAME) end
	local function fear(n) SetModifier(n, "Safety", "", NAME) RebuildGrid("Safety") end
	local function grip(n) SetModifier(n, "LibertyGlobal", "", NAME) RebuildGrid("Liberty") end
	local function martial(on)
		if on and not ActiveEdicts.MartialLaw then EdictMartialLaw:Create()
		elseif not on and ActiveEdicts.MartialLaw then DoneObject(ActiveEdicts.MartialLaw) end
	end
	local function adults(want, test)
		local list, out = UIPlayer:GetCitizens(), {}
		list:Shuffle()
		for i = 1, #list do
			local c = list[i]
			if IsValid(c) and not IsDead(c) and not c.is_child and test(c) then out[#out + 1] = c if #out >= want then break end end
		end
		return out
	end
	local function arrive(n)
		local docks = GetObjects{ classes = "Dock" }
		for i = 1, n do SpawnImmigrant(docks[1 + i % #docks]) end
	end
	local function crooks(n)
		for _, c in ipairs(adults(n, function(c) return c.CanBecomeCriminal and not c.criminal and not c:IsKindOf("Military") and c:CanBecomeCriminal(true) end)) do
			CreateGameTimeThread(function() c:GetOffCar() c:BecomeCriminal(true) end)
		end
	end
	local function rebels(n) MakeRebels(n, (function() local l = UIPlayer:GetCitizens() l:Shuffle() return l end)()) end
	local function kill(n)
		for _, c in ipairs(adults(n, function(c) return not c.killorder and not c:IsKindOf("Military") end)) do UIPlayer:IssueSpecialEdict(c, "killorder", true) end
	end
	local function treasury(to)
		local d = to - UIPlayer.money
		if d ~= 0 then UIPlayer:Payment(d, false, d > 0 and "other_income" or "other_expenses") end
	end
	-- a building placed the way the build menu does it with instant construction: a logging camp where the trees
	-- are thickest, a mine beside ore nobody digs
	local function build(class)
		local best, w, hgt = {}, terrain.GetMapSize()
		if class == "Mine" then
			local ore = GetObjects{ classes = "ResourceMarker" }
			for i = 1, #ore do
				local m = ore[i]
				if not m.profiteer and (m.Type == "Iron" or m.Type == "Gold" or m.Type == "Bauxite") then
					for k = 1, 8 do best[#best + 1] = { AsyncRand(100), m:GetPos() + point(AsyncRand(24000) - 12000, AsyncRand(24000) - 12000), m.Type } end
				end
			end
		else
			for i = 1, 1500 do
				local pt = point(AsyncRand(w), AsyncRand(hgt))
				local v = GetLoggingValue(pt)
				if v > 0 then best[#best + 1] = { v, pt, "trees" } end
			end
		end
		table.sort(best, function(a, b) return a[1] > b[1] end)
		for i = 1, Min(#best, 80) do
			local ok, can, pos, angle = pcall(CanPlaceAtPos, class, best[i][2], UIPlayer)
			if ok and can then
				local b = PlaceObject(class)
				b:SetFlags(const.gofPermanent)
				b:SetAngle((angle or 0) * 60)
				b:SetPos(pos or best[i][2])
				return class .. " built, " .. best[i][3] .. ", place " .. i .. " of " .. #best
			end
		end
		return class .. " not built (" .. #best .. " places looked at)"
	end

	local HEALTH, FOOD = { "HealthClinic", "Hospital" }, { "Marketplace", "AnimalFarm", "FishermansWharf", "FishFarm", "Supermarket", "Restaurant", "GourmetRestaurant" }
	local TOURISM = { "Airport", "SkyscraperHotel", "PassengerDock" }
	local INDUSTRY = { "Cannery", "CarFactory", "CementFactory", "ChemicalPlant", "CigarFactory", "ElectronicsFactory", "FurnitureFactory", "JewelryFactory", "LumberMill", "OilRefinery", "RumDistillery", "WeaponsFactory" }
	local CLEANERS = { "GarbageDump", "WaterTreatment" }	-- (a working dump holds the dirt around it down, whatever the factories do)
	local MEDIA = { "Newspaper", "RadioStation", "TVStation" }	-- (they hold liberty at the ceiling)
	local year0 = GetYear()
	-- what happens in month m (0 = the first January); every line is said in the log, so a bend in a chart can be traced
	local plan = {
		{ 1, "a crowd arrives", function() arrive(220) end },
		{ 2, "logging camps and a mine", function() say(build("LoggingCamp")) say(build("LoggingCamp")) say(build("Mine")) say(build("Mine")) end },
		{ 12, "police stations close, crime starts", function() close("PoliceStation") fear(-45) end },
		{ 20, "clinics close", function() close(unpack(HEALTH)) end },
		{ 24, "everything dirtier, garbage dumps close", function() dirt(250) close(unpack(CLEANERS)) end },
		{ 33, "food places close", function() close(unpack(FOOD)) end },
		{ 36, "pay cut to 60%", function() wages(60) end },
		{ 42, "food places open", function() open(unpack(FOOD)) end },
		{ 46, "half the clinics open", function() open("HealthClinic") end },
		{ 48, "martial law, orders to kill, newspapers and stations closed, rebels", function() martial(true) grip(-50) close(unpack(MEDIA)) rebels(4) end },
		{ 49, "dirtier still", function() dirt(500) end },
		{ 50, "schools and banks close", function() close("HighSchool", "College", "Bank") end },
		{ 54, "the treasury is emptied", function() treasury(20000) end },
		{ 60, "factories, airport and hotel close", function() close(unpack(INDUSTRY)) close(unpack(TOURISM)) end },
		{ 66, "a second crowd arrives", function() arrive(120) end },
		{ 72, "martial law ends, police open", function() martial(false) grip(-25) open("PoliceStation") fear(-15) end },
		{ 78, "factories, airport, hotel and hospital open", function() open(unpack(INDUSTRY)) open(unpack(TOURISM)) open("Hospital") end },
		{ 80, "schools and banks open", function() open("HighSchool", "College", "Bank") end },
		{ 84, "pay at 100%, half the dirt, safe again", function() wages(100) dirt(200) fear(0) end },
		{ 88, "garbage dumps, newspapers and stations open", function() dirt(0) grip(0) open(unpack(CLEANERS)) open(unpack(MEDIA)) end },
		{ 90, "churches and places of fun close", function() close("Cathedral", "Church", "Cabaret", "Casino", "Pub", "MovieTheater", "SportsComplex") end },
		{ 102, "churches and places of fun open", function() open("Cathedral", "Church", "Cabaret", "Casino", "Pub", "MovieTheater", "SportsComplex") end },
		{ 108, "pay at 130%", function() wages(130) end },
		{ 112, "newspapers and stations close again", function() close(unpack(MEDIA)) grip(-20) end },
		{ 114, "a smaller crime wave", function() close("PoliceStation") fear(-35) end },
		{ 126, "police open", function() open("PoliceStation") open(unpack(MEDIA)) grip(0) fear(0) wages(110) end },
		{ 132, "a small dirty spell, half the clinics closed", function() dirt(300) close(unpack(CLEANERS)) close("HealthClinic") end },
		{ 144, "all well", function() dirt(0) open(unpack(CLEANERS)) open(unpack(HEALTH)) end },
	}
	local function monthly(m)
		if m >= 12 and m < 72 and m % 2 == 0 then crooks(m < 36 and 3 or 2) end
		if m >= 114 and m < 126 then crooks(2) end
		if m >= 48 and m < 72 and m % 2 == 1 then kill(2) end
		if m >= 48 and m < 78 and m % 3 == 0 then rebels(2) end
		if m >= 54 and m < 84 then if UIPlayer.money > 45000 then treasury(30000) elseif UIPlayer.money < 0 then treasury(8000) end end
		if m >= 84 and UIPlayer.money < 100000 then treasury(250000) end
	end
	local at = opts.squeeze and function(m) return m / 6 end or function(m) return m end
	local first = GameTime() / MonthLength
	first = first + (12 - first % 12) % 12	-- the next January
	local last, r0, wall, done, stuck = first - 1, RealTime(), opts.seconds * 1000, {}, 0
	local months = opts.years * 12
	local palace = UIPlayer:GetPalace()
	if palace then palace.indestructable = true end
	local clock, seen = GameTime(), RealTime()
	local own = { off = 0, checks = 0, n = 0, base = 0 }
	while RealTime() - r0 < wall do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		local now = GameTime() / MonthLength
		-- a second count of what happens, kept by the test itself each time the mod has counted a month: the last
		-- twelve months have to agree with the mod's
		local d = rawget(_G, "g_T4PeopleData")
		if type(d) == "table" and d.month and d.month ~= own.month then
			local Y = d.years[GetYear()]
			if own.month and Y then
				if own.year ~= GetYear() then own.base = 0 end
				own[d.month % 12] = (Y.helped or 0) - own.base
				own.n = own.n + 1
				if own.n >= 12 then
					local sum = 0
					for k = 0, 11 do sum = sum + own[k] end
					own.checks = own.checks + 1
					if T4PeopleLately("helped") ~= sum then own.off = own.off + 1 end
				end
			end
			own.month, own.year, own.base = d.month, GetYear(), Y and Y.helped or 0
		end
		if now > last then
			last = now
			local m = now - first
			if m >= 0 then
				if successful_attacks > 1 then successful_attacks = 1 end	-- (after two the rebels go for the palace)
				for i = 1, #plan do
					if not done[i] and m >= at(plan[i][1]) then
						done[i] = true
						say(GetYear() .. " month " .. m % 12 + 1 .. ": " .. plan[i][2])
						local ok, err = pcall(plan[i][3])
						if not ok then say(plan[i][2] .. " FAILED: " .. tostring(err)) end
					end
				end
				local ok, err = pcall(monthly, opts.squeeze and m * 6 or m)
				if not ok then say("the month's troubles FAILED: " .. tostring(err)) end
				if m % 6 == 5 then
					local d, G = rawget(_G, "g_T4PeopleData"), rawget(_G, "g_T4PEOPLE")
					local n = type(d) == "table" and type(d.now) == "table" and d.now or {}
					local all, dirty, free = UIPlayer:GetCitizens(), 0, 0
					for i = 1, #all do
						local home = all[i].home
						if home and GetAreaEffect("Pollution", home:GetPos()) >= 50 then dirty = dirty + 1 end
						free = free + (all[i]:GetLibertyValue() or 0)
					end
					say("STATE " .. GetYear() .. "-" .. m % 12 + 1 .. ": people " .. UIPlayer:CountCitizens() .. ", happiness " .. AverageOverallHappiness() .. ", in need " .. tostring(n.any) ..
						" (home " .. tostring(n.home) .. " work " .. tostring(n.work) .. " food " .. tostring(n.food) .. " care " .. tostring(n.care) .. " safety " .. tostring(n.safety) ..
						"), criminals " .. GetCriminalCount() .. ", rebels " .. UIPlayer:CountRebels() .. ", money " .. UIPlayer.money .. ", helped in 12 months " .. tostring(T4PeopleLately and T4PeopleLately("helped")) .. ", homes in dirt " .. dirty .. ", liberty " .. free / Max(1, #all) .. ", mod errors " .. tostring(G and G.errors) ..
						", real " .. (RealTime() - r0) / 1000 .. " s")
				end
				if m >= months then break end
			end
		end
		if GameTime() ~= clock then clock, seen = GameTime(), RealTime()
		elseif RealTime() - seen > 4000 then
			stuck, seen = stuck + 1, RealTime()
			local open_ones = {}
			for name, dlg in pairs(Dialogs) do if type(name) == "string" then open_ones[#open_ones + 1] = name end end
			say("the clock stands still (" .. stuck .. "): paused " .. tostring(IsPaused()) .. ", windows " .. table.concat(open_ones, " "))
			for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end
			SetActiveSpeedIdx(4, true)
			if IsPaused() then Resume() end
			if stuck > 20 then break end
		end
		Sleep(50)
	end
	SetTimeFactor(1000)
	say("stopped in " .. GetYear() .. ", " .. last - first .. " months of trouble, people " .. UIPlayer:CountCitizens() .. ", the end was held off " .. ended .. " times, clock stuck " .. stuck .. " times; helped in the last twelve months, the mod against the test's own sum: " .. own.off .. " differences in " .. own.checks .. " months")
	if opts.file then
		if palace and IsValid(palace) then palace.indestructable = nil end
		save_game(opts.file, "Trouble Town", nil, nil, true)
		local saved = false
		for i = 1, 90 do
			Sleep(1000)
			if io.exists(opts.file) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then saved = true break end
		end
		Sleep(3000)
		say("saved to " .. opts.file .. ": " .. tostring(saved))
	end
	return true, year0, say
end
