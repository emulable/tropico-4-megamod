-- Second half of land-rule.lua, in a freshly started game: the city with buildings on opened land is loaded and
-- plays on, then the land is closed again under everybody's feet: does the city go on, do people still get to work
-- there, does anything fail? Saves nothing. Run through tools/savetest.sh.
local function say(s) print("[UI4K] WALK: LAND2 " .. s) FlushLogFile() end
local SAVE = "AppData/t4land_test.sav"
local new = {}
local function count(label)
	local W, H = terrain.GetMapSize()
	local n, forced, walk = 0, 0, 0
	for y = 1000, H - 1000, 1500 do for x = 1000, W - 1000, 1500 do
		local p = point(x, y)
		if not terrain.IsPointUnderWater(p) then
			n = n + 1
			if terrain.IsForcedImpassable(p) then forced = forced + 1 end
			if terrain.IsPassable(p) then walk = walk + 1 end
		end
	end end
	say(label .. ": rule " .. tostring(T4RulesGet("ground")) .. ", land points " .. n .. ", closed " .. forced .. ", walkable " .. walk .. ", kept in the city " .. tostring((g_T4RulesData or {}).land) .. ", errors " .. g_T4RULES.errors)
end
local function state()
	local t = {}
	for _, id in ipairs{ "idLoadingScreen", "TasksPopUp", "PopupNotification", "InGameMainMenu", "MainMenuWizard" } do if GetDialog(id) then t[#t + 1] = id end end
	return "paused " .. tostring(IsPaused()) .. ", counter " .. tostring(PauseGameCounter) .. ", speed " .. tostring(ActiveGameSpeedIdx) .. ", factor " .. tostring(GetTimeFactor()) .. ", windows " .. table.concat(t, " ")
end
local function run()
	for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end
	for k = 1, 5 do if IsPaused() then Resume() end end
	if GetTimeFactor() ~= 24000 then SetTimeFactor(24000) end
end
local function play(months, seconds, label)
	local m0, r0, beside, stuck, last = GameTime() / MonthLength, RealTime(), 0, {}, {}
	while GameTime() / MonthLength - m0 < months and RealTime() - r0 < seconds * 1000 do
		run()
		for _, c in ipairs(UIPlayer:GetCitizens()) do
			if not c.holder then
				local p = c:GetPos()
				for _, b in ipairs(new) do if p:Dist2D(b:GetPos()) < 1500 then beside = beside + 1 break end end
				if last[c] and last[c]:Dist2D(p) < 10 then stuck[c] = (stuck[c] or 0) + 1 else stuck[c] = 0 end
				last[c] = p
			else stuck[c], last[c] = 0, nil end
		end
		Sleep(300)
	end
	local s = 0
	for _, n in pairs(stuck) do if n > 15 then s = s + 1 end end
	SetTimeFactor(1000)
	say(label .. ": " .. (GameTime() / MonthLength - m0) .. " months in " .. (RealTime() - r0) / 1000 .. " s; people " .. #UIPlayer:GetCitizens() .. ", seen walking beside the new buildings " .. beside .. " times, standing still outdoors for the last 5 s " .. s .. "; " .. state())
	for _, b in ipairs(new) do
		local class = b.class
		local inside, workers, families = 0, rawget(b, "workers") and #b.workers or 0, rawget(b, "tenants") and #b.tenants or 0
		for _, c in ipairs(UIPlayer:GetCitizens()) do if c.holder == b then inside = inside + 1 end end
		if workers + families + inside > 0 then say("  " .. class .. ": workers " .. workers .. ", families " .. families .. ", people inside now " .. inside) end
	end
end
return {
	scenario = "game",
	steps = {
		function(h)
			OnMsg.LoadGame = function() count("inside the message 'a save was loaded'") end
			ExecuteLoadGame(SAVE)
			for i = 1, 60 do Sleep(1000) if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then break end end
			Sleep(3000)
			PopupNotificationsSuspend("land test")
			say("just loaded: " .. state())
			-- the buildings that stand on land the map closes: its own mask for a moment, then the open one again
			T4RulesSet("ground", "game")
			for _, b in ipairs(GetObjects{ classes = "Building" }) do
				if terrain.IsForcedImpassable(b:GetPos()) and (b:IsKindOf("Residence") or b:IsKindOf("Workplace")) then new[#new + 1] = b end
			end
			T4RulesSet("ground", "all")
			local t = {}
			for _, b in ipairs(new) do t[#t + 1] = b.class end
			say(#new .. " homes and workplaces on land the map keeps closed: " .. table.concat(t, ", "))
			play(8, 14, "played after the load")
		end,
		function(h)
			say("taken " .. tostring(T4RulesSet("ground", "game")))
			count("closed again")
			local before = #UIPlayer:GetCitizens()
			play(10, 18, "played with the land closed again")
			say("people " .. before .. " before, " .. #UIPlayer:GetCitizens() .. " after")
			h.shot("closed_again")
			T4RulesSet("ground", "more")
			count("opened once more")
			say("END errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
