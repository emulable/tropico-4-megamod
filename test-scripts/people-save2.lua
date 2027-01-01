-- Second half of test-scripts\people-save.lua: the scratch save made WITH the People in Need count has to load in a game
-- WITHOUT the mod file. Run as people-save2:nopeople, through tools/savetest.sh, after people-save.
-- Loads %APPDATA%\Tropico 4\t4people_test.sav, runs three months, opens the almanac's People tab. Saves nothing.
local FILE = "AppData/t4people_test.sav"
local function say(s) print("[UI4K] TEST: PEOPLESAVE2 " .. s) FlushLogFile() end
return {
	scenario = "screens",
	steps = {
		function(h)
			rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
			say("mod file loaded: " .. tostring(rawget(_G, "g_T4PEOPLE") ~= nil) .. " (this run is meant to be without it); scratch save there: " .. tostring(io.exists(FILE)))
			if not io.exists(FILE) then return end
			ExecuteLoadGame(FILE)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)	-- the load routine's last steps
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("people test")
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
			say("loaded: year " .. GetYear() .. ", citizens " .. UIPlayer:CountCitizens() .. ", homeless " .. GetHomelessCount() ..
				"; the count's table in this game: " .. type(rawget(_G, "g_T4PeopleData")))
			do
				local palace = GetObjects{ class = "Palace" }[1]
				local ok, cost = pcall(function() return GetMoneyCost("WindTurbine", UIPlayer) end)
				say("rules file loaded: " .. tostring(rawget(_G, "g_T4RULES") ~= nil) .. "; what the save kept of the rules: palace upkeep " .. palace:GetUpkeep() ..
					", a turbine costs " .. tostring(cost) .. ", god mode " .. tostring(GameSettings.GodMode))
			end
			local months = 0
			local inner = UIPlayer.AddHistory
			rawset(UIPlayer, "AddHistory", function(self, amount, building, kind, ...)
				if kind == "homeless_count" then months = months + 1 end
				return inner(self, amount, building, kind, ...)
			end)
			local keep, r0 = GetTimeFactor(), RealTime()
			SetTimeFactor(32000)
			while months < 3 and RealTime() - r0 < 40000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				Sleep(100)
			end
			SetTimeFactor(keep)
			rawset(UIPlayer, "AddHistory", nil)
			say(months .. " months played; year " .. GetYear() .. ", citizens " .. UIPlayer:CountCitizens())
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			if not almanac then say("the almanac did not open") return end
			almanac:SetTab("People") Sleep(1200)
			local rd = almanac.right_dlg
			say("almanac: People tab right page '" .. tostring(almanac.right) .. "' (dialog " .. tostring(rd and rawget(rd, "id")) .. "); a People in Need row there: " ..
				tostring(rawget(almanac.left_dlg, "idTextPart91") ~= nil))
			h.shot("without_the_mod")
			for _, tab in ipairs{ "Overview", "Economy", "People" } do almanac:SetTab(tab) Sleep(500) end
			CloseAlmanac() Sleep(500)
			say("almanac opened and closed")
		end,
	},
}
