-- "Where you may build" (mod\t4rules.lua) as a player would use it: in a running city the rule goes from step to
-- step (how much land is open, how many of 600 places take a building), houses and a farm go up on land that was
-- closed, building workers finish some of them, and the city is saved; land-rule2.lua goes on from that save in a
-- freshly started game. Run through tools/savetest.sh, the two one after the other.
-- Scratch save: %APPDATA%\Tropico 4\t4land_test.sav.
local function say(s) print("[UI4K] WALK: LAND " .. s) FlushLogFile() end
local SAVE = "AppData/t4land_test.sav"
local land, spots, was_closed, built = {}, {}, {}, {}
local function run() if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end end
local function count(label)
	local forced, walk = 0, 0
	for i = 1, #land do
		if terrain.IsForcedImpassable(land[i]) then forced = forced + 1 end
		if terrain.IsPassable(land[i]) then walk = walk + 1 end
	end
	say(label .. ": rule " .. tostring(T4RulesGet("ground")) .. ", land points " .. #land .. ", closed " .. forced .. ", walkable " .. walk .. ", kept in the city " .. tostring((g_T4RulesData or {}).land) .. ", errors " .. g_T4RULES.errors)
end
local function put(class, p, cheat)
	Cheats.Construction = cheat
	construction:Activate{ class_list = { class }, player = UIPlayer }
	construction:UpdatePos(true, p)
	local at, can = construction.pos, construction.can_place
	if can then construction:Place() end
	construction:Inactivate()
	Cheats.Construction = false
	return can and at
end
local function here(at)
	for _, o in ipairs(GetObjects{ classes = { "Building", "Scaffolding" } }) do if o:GetPos():Dist2D(at) < 60 then return o end end
end
-- people at a place they could not walk to under the map's own mask
local function on_new_land()
	local n = 0
	for _, c in ipairs(UIPlayer:GetCitizens()) do
		if not c.holder then
			local p = c:GetPos()
			for _, b in ipairs(built) do if p:Dist2D(b.at) < 1500 then n = n + 1 break end end
		end
	end
	return n
end
local function play(months, seconds, label)
	local m0, r0, seen = GameTime() / MonthLength, RealTime(), 0
	while GameTime() / MonthLength - m0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 24000 then SetTimeFactor(24000) end
		run() seen = seen + on_new_land() Sleep(300)
	end
	SetTimeFactor(1000)
	say(label .. ": " .. (GameTime() / MonthLength - m0) .. " months in " .. (RealTime() - r0) / 1000 .. " s, people " .. #UIPlayer:GetCitizens() .. ", seen walking beside the new buildings " .. seen .. " times")
	for i, b in ipairs(built) do
		local o = here(b.at)
		local inside = 0
		if o then for _, c in ipairs(UIPlayer:GetCitizens()) do if c.holder == o then inside = inside + 1 end end end
		say("  " .. b.class .. (b.cheat and "" or " by workers") .. ": " .. (o and o.class or "gone") .. ", workers " .. (o and rawget(o, "workers") and #o.workers or 0) .. ", families " .. (o and rawget(o, "tenants") and #o.tenants or 0) .. ", people inside now " .. inside)
	end
end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("land test")
			UIPlayer:Payment(5000000, false, "other_income")
			T4RulesSet("ground", "game")
			local W, H = terrain.GetMapSize()
			for y = 1000, H - 1000, 1500 do for x = 1000, W - 1000, 1500 do
				local p = point(x, y)
				if not terrain.IsPointUnderWater(p) then land[#land + 1] = p was_closed[#land] = terrain.IsForcedImpassable(p) end
			end end
			while #spots < 600 do
				local p = point(AsyncRand(W), AsyncRand(H))
				if not terrain.IsPointUnderWater(p) then spots[#spots + 1] = p end
			end
			for _, v in ipairs{ "game", "more", "much", "all", "game", "all" } do
				local c0 = GetClock()
				local ok = T4RulesSet("ground", v)
				local ms, t = GetClock() - c0, {}
				for _, class in ipairs{ "House", "Tenement", "HousingComplex", "FarmCorn" } do
					if rawget(g_Classes, class) then
						construction:Activate{ class_list = { class }, player = UIPlayer }
						local yes = 0
						for i = 1, #spots do construction:UpdatePos(true, spots[i]) if construction.can_place then yes = yes + 1 end end
						construction:Inactivate()
						t[#t + 1] = class .. " " .. yes
					end
				end
				count(v .. " (taken " .. tostring(ok) .. ", " .. ms .. " ms); of 600 places: " .. table.concat(t, ", "))
			end
		end,
		function(h)
			local palace = GetObjects{ class = "Palace" }[1]:GetPos()
			local order = {}
			for i = 1, #land do if was_closed[i] and terrain.IsPassable(land[i]) then order[#order + 1] = land[i] end end
			table.sort(order, function(a, b) return a:Dist2D(palace) < b:Dist2D(palace) end)
			local want = { { "Tenement", true }, { "Tenement", true }, { "ConstructionOffice", true }, { "TeamstersOffice", true }, { "House", false }, { "Tenement", false } }
			for i = 1, #order do
				local w = want[#built + 1]
				if not w then break end
				local near = false
				for _, b in ipairs(built) do if b.at:Dist2D(order[i]) < 4000 then near = true end end
				if not near and rawget(g_Classes, w[1]) then
					local at = put(w[1], order[i], w[2])
					if at then built[#built + 1] = { at = at, class = w[1], cheat = w[2] } end
				end
			end
			for i, b in ipairs(built) do say("placed " .. b.class .. (b.cheat and "" or " for the workers") .. ", " .. b.at:Dist2D(palace) / 100 .. " m from the palace") end
			cameraRTS.SetCamera(built[1].at + point(6000, 6000, 6000), built[1].at) Sleep(1200)
			h.shot("placed")
			local docks = GetObjects{ classes = "Dock" }
			for i = 1, 80 do SpawnImmigrant(docks[1 + i % #docks]) end
			play(14, 22, "played with the land open")
			h.shot("played")
		end,
		function(h)
			ExecuteSaveGame(SAVE, "t4land test", nil, nil, true)
			for i = 1, 90 do Sleep(500) if io.exists(SAVE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
			say("saved: " .. tostring(io.exists(SAVE)) .. ", END errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
