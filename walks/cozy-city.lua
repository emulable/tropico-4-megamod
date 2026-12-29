-- The preset Cozy (Mod Options) in a new sandbox city: a street of homes built with the player's own tool, two years of
-- play with everything the preset switches on, and what the island makes of it. Saves nothing.
local function say(s) print("[UI4K] WALK: COZY " .. s) FlushLogFile() end
local homes, start, disasters = {}, nil, 0
local function build(class, near, far)	-- one building on a free spot near a place, with the building tool
	local list = ClassLeafDescendantsList(class)
	if #list == 0 then list = { class } end
	StartConstruction(list)
	for try = 1, 1500 do
		if not construction.class_list then break end
		local reach = far * Min(try + 200, 1500) / 1500
		construction:UpdatePos(true, near + point(AsyncRand(2 * reach) - reach, AsyncRand(2 * reach) - reach))
		if try % 8 == 0 then WaitNextFrame() end	-- (thousands of tries in one frame overfill the game's list of things to clear away: it crashed on 2026-12-26)
		if construction.can_place then
			local name, at = construction.class.class, construction.pos
			construction:PlaceAction()
			construction:Inactivate()
			return name, at
		end
	end
	construction:Inactivate()
end
local function state(when)
	local lo, hi = Grids.Pollution.grid:minmax()
	local all, sum = UIPlayer:GetCitizens(), 0
	for i = 1, #all do sum = sum + all[i]:GetOverallHappiness() end
	say(when .. ": " .. GetDateTranslated() .. ", people " .. #UIPlayer:GetCitizens() .. ", happiness " .. sum / Max(#all, 1) .. ", treasury " .. tostring(UIPlayer.money) ..
		", worst pollution " .. tostring(hi) .. ", disasters begun " .. disasters .. ", rebels " .. UIPlayer:CountRebels() .. ", errors: rules " .. g_T4RULES.errors .. " thoughts " .. g_T4CITIZENS.errors .. " people " .. g_T4PEOPLE.errors)
end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("cozy test")
			rawset(_G, "GameOver", function() end)
			local exec = Disasters
			T4RulesPreset("cozy")
			say("in use " .. tostring(T4RulesPresetInUse("cozy")) .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
			say("treasury on the first day " .. tostring(UIPlayer.money))
			SetTimeFactor(16000)	-- god mode fills the treasury at the end of the month
			local g0, r0 = GameTime(), RealTime()
			while GameTime() - g0 < MonthLength * 2 and RealTime() - r0 < 15000 do Sleep(50) end
			SetTimeFactor(1000)
			say("two months later " .. tostring(UIPlayer.money))
			local palace = GetObjects{ classes = "Palace" }[1]
			start = palace:GetPos()
			local t = {}
			for i = 1, 12 do
				local name, at = build(i <= 6 and "Tenement" or "Apartment", homes[1] and homes[1][2] or start, homes[1] and 7000 or 14000)
				if name then homes[#homes + 1] = { name, at } t[#t + 1] = name end
			end
			local twice = 0
			for i = 2, #t do if t[i] == t[i - 1] then twice = twice + 1 end end
			say("homes, in the order built: " .. table.concat(t, " ") .. "; the same twice in a row: " .. twice)
			t = {}
			for _, class in ipairs{ "PlantFarm", "HealthClinic", "Church", "Marketplace", "Garage", "Garage", "MetroStation", "MetroStation", "WindTurbine", "ConstructionOffice", "TeamstersOffice", "Park", "Pub" } do
				if g_Classes[class] then
					local name = build(class, start, 20000)
					t[#t + 1] = class .. (name and "" or " (no room)")
				else t[#t + 1] = class .. " (no such building)" end
			end
			say("built besides: " .. table.concat(t, ", ") .. "; the next metro station costs " .. GetMoneyCost("MetroStation", UIPlayer))
			state("at the start")
			local at = homes[1][2]
			cameraRTS.SetCamera(at + point(6500, 6500, 6500), at) Sleep(500)
		end,
		function(h)
			local function run(months, secs)
				local g0, r0 = GameTime(), RealTime()
				while GameTime() - g0 < months * MonthLength and RealTime() - r0 < secs * 1000 do
					if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
					if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
					Sleep(50)
				end
			end
			run(12, 45) state("after a year")
			SetTimeFactor(1000)
			local done, looks = 0, {}
			for _, b in ipairs(GetObjects{ classes = "Home" }) do
				if string.find(b.class, "^Tenement") or string.find(b.class, "^Apartment") then done = done + 1 looks[b.class] = (looks[b.class] or 0) + 1 end
			end
			local t = {}
			for k, v in pairs(looks) do t[#t + 1] = k .. " " .. v end
			table.sort(t)
			say("homes finished " .. done .. ": " .. table.concat(t, ", "))
			local D = select(2, T4CitizenPage(UIPlayer:GetCitizens()[1]))
			say("time in cars, in a thousand: " .. tostring(D and D.road and D.road[#D.road] and D.road[#D.road] / 10) .. "; music: " .. #Playlists.AllTracks .. " songs")
			Sleep(1500)
			h.shot("street")
			T4RulesPreset("standard")
			say("END standard again " .. tostring(T4RulesPresetInUse("standard")) .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
