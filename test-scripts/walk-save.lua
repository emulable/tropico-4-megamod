-- A save made in first person with "No Interruptions", at night and with all lights on: what is in it? This part makes it
-- (scratch file AppData/t4walk_test.sav) and loads it with the mod; walk-save2:bare loads it without.
local FILE = "AppData/t4walk_test.sav"
local function say(s) print("[UI4K] TEST: WALKSAVE " .. s) FlushLogFile() end
return {
	scenario = "screens",
	steps = {
		function(h)
			local save = ExecuteSaveGame	-- (loadsave takes it away)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			local ok2, state = pdofile("ui4k-dev/test-scripts/lib/savestate.lua")
			if not load("Heaven Island 2", say, 2) then return end
			PopupNotificationsResume("test script")
			state(say, "the city as it is")
			for id, v in pairs{ lamps = "all", headlights = "on", sky = "Night" } do T4RulesSet(id, v) end
			Sleep(6000)
			state(say, "at night, lights on")
			local G = g_T4WALK
			terminal.desktop.inactive = false
			G.can_save = function() return false end	-- (no save before it goes quiet: that one would go into the save folder)
			local _, look = cameraRTS.GetPosLookAt()	-- (from the view the player has: a camera put somewhere by hand is not one the game would save)
			G.click = GetPassablePointNearby(look) or look
			G.begin()
			for i = 1, 60 do if G.state and G.state.phase == "on" then break end Sleep(100) end
			G.go_quiet()
			Sleep(1500)
			state(say, "in first person, quiet")
			local seen = false
			CreateRealTimeThread(function() while not IsGameSaving() do Sleep(1) end state(say, "while it is written") seen = true end)
			save(FILE, "t4walk test", nil, nil, true)
			for i = 1, 60 do Sleep(1000) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
			Sleep(1500)
			say("file there: " .. tostring(io.exists(FILE)) .. ", looked at while written: " .. tostring(seen))
			state(say, "after the save, still in first person")
			G.leave()
			for i = 1, 60 do if not G.state then break end Sleep(100) end
			Sleep(1500)
			state(say, "back in the city")
			for id, v in pairs{ lamps = "off", headlights = "off" } do T4RulesSet(id, v) end
			Sleep(1200)
			state(say, "all lights off")
			if not load(FILE, say, 2) then return end
			PopupNotificationsResume("test script")
			state(say, "the save, loaded with the mod")
			h.shot("loaded")
			if io.exists("AppData/t4walk_old.sav") then	-- (a save of version 4, with the camera of first person in it)
				if not load("AppData/t4walk_old.sav", say, 2) then return end
				state(say, "an old save, loaded with the mod")
				h.shot("old")
			end
			say("END errors: rules " .. g_T4RULES.errors .. ", first person " .. G.errors .. " " .. tostring(G.last_error) .. ", lamps " .. g_T4GFX.lamps.errors .. ", headlights " .. g_T4GFX.heads.errors)
		end,
	},
}
