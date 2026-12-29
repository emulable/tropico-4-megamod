-- What a saved game does with the painted no-go mask (see paint-probe.lua): the mask is emptied, the city saved to a
-- scratch file and loaded. Is the mask still empty, or the map's own again? Then houses are placed on land that was
-- closed, one of them left to the building workers, and the city runs for a while: do people reach them?
-- Run through tools/savetest.sh. Scratch files: %APPDATA%\Tropico 4\t4paint_*.
local function say(s) print("[UI4K] WALK: PAINT " .. s) FlushLogFile() end
local WAS, EMPTY, SAVE = "AppData/t4paint_was.grid", "AppData/t4paint_empty.grid", "AppData/t4paint_test.sav"
local function run() if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end end
local land = {}
local function count(label)
	local forced, walk = 0, 0
	for i = 1, #land do
		if terrain.IsForcedImpassable(land[i]) then forced = forced + 1 end
		if terrain.IsPassable(land[i]) then walk = walk + 1 end
	end
	say(label .. ": land points " .. #land .. ", painted no-go " .. forced .. ", walkable " .. walk)
end
local function open_land()
	terrain.SaveForcedImpassableMap(WAS)
	terrain.LoadForcedImpassableMap(EMPTY)
	terrain.RebuildPassability()
end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("paint test")
			local W, H = terrain.GetMapSize()
			for y = 1000, H - 1000, 1500 do for x = 1000, W - 1000, 1500 do
				local p = point(x, y)
				if not terrain.IsPointUnderWater(p) then land[#land + 1] = p end
			end end
			count("as drawn")
			open_land()
			count("opened")
			OnMsg.LoadGame = function() count("inside the message 'a save was loaded'") end
			ExecuteSaveGame(SAVE, "t4paint test", nil, nil, true)
			for i = 1, 90 do Sleep(500) if io.exists(SAVE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
			Sleep(1500)
			ExecuteLoadGame(SAVE)
			for i = 1, 400 do Sleep(250) if i > 12 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then break end end
			Sleep(2000)
			count("after the load")
			PopupNotificationsSuspend("paint test") run()
		end,
		function(h)
			UIPlayer:Payment(5000000, false, "other_income")
			local W, H = terrain.GetMapSize()
			local closed = {}
			if not terrain.IsForcedImpassable(land[1]) then
				-- which land was closed: ask the map's own mask once more
				terrain.LoadForcedImpassableMap(WAS)
			end
			for i = 1, #land do closed[i] = terrain.IsForcedImpassable(land[i]) end
			open_land()
			T4RulesSet("ground", "loose")
			local palace = GetObjects{ class = "Palace" }[1]:GetPos()
			local order = {}
			for i = 1, #land do if closed[i] then order[#order + 1] = land[i] end end
			table.sort(order, function(a, b) return a:Dist2D(palace) < b:Dist2D(palace) end)
			local built = {}
			local function put(p, cheat)
				Cheats.Construction = cheat
				construction:Activate{ class_list = { "House" }, player = UIPlayer }
				construction:UpdatePos(true, p)
				local at, can = construction.pos, construction.can_place
				if can then construction:Place() end
				construction:Inactivate()
				Cheats.Construction = false
				return can and at
			end
			for i = 1, #order do
				if #built >= 10 then break end
				local near = false
				for _, b in ipairs(built) do if b.at:Dist2D(order[i]) < 2500 then near = true end end
				if not near then
					local at = put(order[i], #built < 8)
					if at then built[#built + 1] = { at = at, site = #built >= 8 } end
				end
			end
			T4RulesSet("ground", "game")
			local function find(b)
				for _, o in ipairs(GetObjects{ classes = { "House", "Scaffolding" } }) do if o:GetPos():Dist2D(b.at) < 50 then return o end end
			end
			cameraRTS.SetCamera(built[1].at + point(5000, 5000, 5000), built[1].at) Sleep(1200)
			h.shot("houses")
			local docks = GetObjects{ classes = "Dock" }
			for i = 1, 60 do SpawnImmigrant(docks[1 + i % #docks]) end
			local m0, r0, seen = GameTime() / MonthLength, RealTime(), 0
			while GameTime() / MonthLength - m0 < 16 and RealTime() - r0 < 40000 do
				if GetTimeFactor() ~= 24000 then SetTimeFactor(24000) end
				run()
				for _, c in ipairs(UIPlayer:GetCitizens()) do
					if not c.holder then
						local p = c:GetPos()
						for _, b in ipairs(built) do if p:Dist2D(b.at) < 1500 then seen = seen + 1 break end end
					end
				end
				Sleep(300)
			end
			SetTimeFactor(1000)
			say("played " .. (GameTime() / MonthLength - m0) .. " months, people " .. #UIPlayer:GetCitizens() .. ", walkers seen beside the new houses " .. seen)
			for i, b in ipairs(built) do
				local o = find(b)
				local doors, open = 0, 0
				if o and o:IsKindOf("House") then for k = 1, #o.entrances do doors = doors + 1 if o:IsEntranceAvailable(k) then open = open + 1 end end end
				say("house " .. i .. (b.site and " (built by workers)" or "") .. ", " .. b.at:Dist2D(palace) / 100 .. " m from the palace: " .. (o and o.class or "gone") .. ", families " .. (o and o.tenants and #o.tenants or 0) .. ", doors open " .. open .. " of " .. doors)
			end
			say("END errors " .. tostring(g_T4RULES.errors))
		end,
	},
}
