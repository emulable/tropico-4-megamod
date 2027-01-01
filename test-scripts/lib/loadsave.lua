-- Loads a saved city for a look or a count and leaves it running: returns true when the game clock moves.
-- A script that uses this saves nothing (a save that is asked for is refused); run it with tools/savetest.sh.
--   local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
--   if not load("Heaven Island 2", say, 2) then return end
return function(save, say, speed)
	rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
	local file = string.find(save, "^AppData/") and save or save_folder_path .. "/" .. save .. ".sav"	-- (a scratch file outside the save folder, or one of the player's)
	say("loading " .. file .. " (found: " .. tostring(io.exists(file)) .. ")")
	local t0 = RealTime()
	ExecuteLoadGame(file)
	for i = 1, 200 do
		Sleep(1000)
		if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
			Sleep(3000)	-- the load routine's last steps
			hr.CameraRTSDisableMouseScroll = 1
			PopupNotificationsSuspend("test script")	-- questions to the player pause the game: they wait
			for k = 1, 5 do
				if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
			end
			SetActiveSpeedIdx(speed or 2, true)
			if IsPaused() then Resume() end
			local g = GameTime()
			Sleep(2000)
			say("loaded after " .. (RealTime() - t0) / 1000 .. " s; game clock moved " .. (GameTime() - g) .. " ms in 2 s; " ..
				#GetObjects{ classes = "Building" } .. " buildings")
			return GameTime() > g
		end
	end
	say("NOT RUNNING")
	return false
end
