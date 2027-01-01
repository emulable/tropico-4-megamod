-- "Where you may build" back at Normal: land under something the player built stays open, and closes once it is gone.
-- Then the metro before its year with "Less driving". In a new city, through the player's own tool. Saves nothing.
local function say(s) print("[UI4K] TEST: KEEP " .. s) FlushLogFile() end
local built, spots, closed = {}, {}, {}
local function doors(b)
	local open = 0
	b:UpdateEntrances(true) b:UpdateEntrances()	-- ask the ground again, not the answer of before
	for i = 1, #b.entrances do if b:IsEntranceAvailable(i) then open = open + 1 end end
	return open .. "/" .. #b.entrances
end
local function report(when)
	local shut, t = 0, {}
	for i = 1, #closed do if terrain.IsForcedImpassable(closed[i]) then shut = shut + 1 end end
	for i = 1, #built do if IsValid(built[i]) then t[#t + 1] = doors(built[i]) end end
	say(when .. ": closed " .. shut .. " of " .. #closed .. ", land " .. tostring(g_T4RulesData.land) .. ", kept " .. tostring(g_T4RulesData.land_kept) .. ", doors open " .. table.concat(t, " ") .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
end
local function metro(when)
	local shown = false
	for _, list in ipairs(GetCategoryUnlockedBuildings("Infrastructure")) do
		for _, class in ipairs(list) do if class == "MetroStation" then shown = true end end
	end
	say("METRO " .. when .. ": in the menu " .. tostring(shown) .. ", locked " .. tostring(IsDisabledBuilding("MetroStation")) .. ", year " .. GetYear() .. ", price " .. tostring(GetMoneyCost("MetroStation", UIPlayer)))
end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("land test")
			UIPlayer:Payment(5000000, false, "other_income")
			local g0 = GameTime()
			while GameTime() - g0 < 3000 do Sleep(50) end
			local W, H = terrain.GetMapSize()
			for try = 1, 60000 do
				if #closed >= 400 then break end
				local p = point(AsyncRand(W), AsyncRand(H))
				if not terrain.IsPointUnderWater(p) and terrain.IsForcedImpassable(p) then closed[#closed + 1] = p end
			end
			report("as the map comes")
			T4RulesSet("ground", "more")
			report("opened")
			T4RulesSet("ground", "game")
			report("closed again, nothing built there")
			T4RulesSet("ground", "more")
			Cheats.Construction = true	-- finished at once
			construction:Activate{ class_list = { "House" }, player = UIPlayer }
			for i = 1, #closed do
				if #built >= 6 then break end
				construction:UpdatePos(true, closed[i])
				if i % 8 == 0 then WaitNextFrame() end
				if construction.can_place then
					local at = construction.pos
					construction:Place()
					local list = GetObjects{ class = "House" }
					for k = 1, #list do if list[k]:GetPos():Dist2D(at) < 50 then built[#built + 1] = list[k] end end
				end
			end
			construction:Inactivate()
			Cheats.Construction = false
			Sleep(500)
			report("houses on opened land " .. #built)
			local c0 = GetClock()
			T4RulesSet("ground", "game")
			say("going back took " .. GetClock() - c0 .. " ms")
			report("Normal chosen, houses there")
			T4RulesPreset("standard")
			report("Standard chosen")
			for i = 1, #built do DoneObject(built[i]) end
			Sleep(500)
			T4RulesSet("ground", "more") T4RulesSet("ground", "game")
			report("houses gone")
		end,
		function(h)
			metro("as the game starts")
			T4RulesSet("travel", "less")
			metro("less driving")
			T4RulesSet("travel", "game")
			metro("as made again")
			T4RulesPreset("cozy")
			metro("Cozy")
			T4RulesPreset("standard")
			metro("Standard")
			say("END errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
