-- The accessibility rules (mod\t4rules.lua) in a new city: an earthquake with the camera shake on and off, a save
-- to a scratch file while the ground still shakes and a load of it, how long a message stays, lightning, and an
-- almanac graph with the game's Colorblind Mode on and off. Run through tools/savetest.sh.
-- Delete %APPDATA%\Tropico 4\t4comfort_test.sav afterwards.
local FILE = "AppData/t4comfort_test.sav"
local function say(s) print("[UI4K] WALK: COMFORT " .. s) FlushLogFile() end
local function camera_moves(ms)	-- how often the camera stands somewhere else than a moment before
	local r0, n, frames, last = RealTime(), 0, 0
	while RealTime() - r0 < ms do
		local pos = cameraRTS:GetPosLookAt()
		if last and pos ~= last then n = n + 1 end
		last, frames = pos, frames + 1
		WaitNextFrame()
	end
	return n .. " of " .. frames .. " pictures"
end
local function quake()
	Disasters:Earthquake(0, true)	-- no damage, no forecast
	Sleep(2500)
	return Disasters.active.Earthquake
end
local function run() if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end SetTimeFactor(1000) end
return {
	scenario = "game",
	steps = {
		function(h)
			if not rawget(_G, "T4RulesSet") then say("mod\\t4rules.lua is not loaded") return end
			PopupNotificationsSuspend("comfort test")
			run()
			for _, choice in ipairs{ "game", "off" } do
				T4RulesSet("shake", choice)
				local on = quake()
				say("SHAKE '" .. choice .. "': earthquake running " .. tostring(on) .. ", the camera moved in " .. camera_moves(3000))
				local r0 = RealTime()
				while Disasters.active.Earthquake and RealTime() - r0 < 40000 do Sleep(250) end
				say("  over after " .. (RealTime() - r0) / 1000 .. " s more: " .. tostring(not Disasters.active.Earthquake))
				Sleep(3000)
			end
		end,
		function(h)	-- a save in the middle of one, with the rule on
			T4RulesSet("shake", "off")
			quake()
			ExecuteSaveGame(FILE, "t4comfort test", nil, nil, true)
			local saved = false
			for i = 1, 90 do Sleep(1000) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then saved = true break end end
			Sleep(2000)
			say("SAVED during an earthquake: " .. tostring(saved))
			if not saved then return end
			OnMsg.LoadGame = function() say("the save says: earthquake running " .. tostring(Disasters.active.Earthquake) .. ", at game time " .. GameTime()) end
			say("game time at the save about " .. GameTime() .. ", earthquake running " .. tostring(Disasters.active.Earthquake))
			ExecuteLoadGame(FILE)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then up = true break end
			end
			Sleep(3000)
			if not up then say("NOT LOADED") return end
			PopupNotificationsSuspend("comfort test") run()
			say("LOADED: earthquake running " .. tostring(Disasters.active.Earthquake) .. ", the camera moved in " .. camera_moves(3000))
			local r0 = RealTime()
			while Disasters.active.Earthquake and RealTime() - r0 < 60000 do run() Sleep(500) end
			say("  it ended by itself: " .. tostring(not Disasters.active.Earthquake))
			T4RulesSet("shake", "game")
		end,
		function(h)	-- messages
			local dlg = GetDialog("OnScreenNotesDlg") or rawget(_G, "dlgOnScreenNotes")
			for _, share in ipairs{ 100, 200 } do
				T4RulesSet("messages", share)
				AddOnScreenNotification("Building Permit Money", 1000)
				local r0 = RealTime()
				Sleep(1500)
				dlg = dlg or GetDialog("OnScreenNotesDlg")
				if not dlg then say("MESSAGES: the window was not found") break end
				say("MESSAGES " .. share .. "%: shown " .. #dlg.notifications .. ", limits " .. tostring(dlg.min_time) .. " to " .. tostring(dlg.max_time))
				while #dlg.notifications > 0 and RealTime() - r0 < 70000 do Sleep(250) end
				say("  gone after " .. (RealTime() - r0) / 1000 .. " s")
			end
			T4RulesSet("messages", 100)
			for _, choice in ipairs{ "off", "full", "soft" } do T4RulesSet("flash", choice) say("LIGHTNING " .. choice .. ": " .. tostring(rawget(_G, "g_T4GFX") and g_T4GFX.lightning_flash)) end
		end,
		function(h)	-- graph colors
			local options = AccountStorage.GeneralOptions
			local was = options.Colorblind
			for _, on in ipairs{ false, true } do
				options.Colorblind = on
				local t = {}
				for i = 1, 11 do t[i] = tostring(GetColor(i)) end
				say("COLORS, Colorblind Mode " .. tostring(on) .. ": " .. table.concat(t, " "))
				ShowAlmanac() Sleep(2500)
				local almanac = rawget(_G, "dlgAlmanac")
				if almanac then almanac:SetTab("People") Sleep(1500) h.shot("graph_" .. (on and "colorblind" or "normal")) CloseAlmanac() Sleep(700) end
			end
			options.Colorblind = was
			say("END errors " .. tostring(g_T4RULES.errors) .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
