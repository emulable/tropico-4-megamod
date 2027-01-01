-- Does the People in Need count (mod\t4people.lua) come through a save and a load?
-- A new sandbox city runs 8 months, is saved to a scratch file OUTSIDE the player's save folder
-- (%APPDATA%\Tropico 4\t4people_test.sav), the count in memory is thrown away, the scratch file is loaded, and
-- the count has to be back as it was and go on counting. Run through tools/savetest.sh (it checks that the
-- profile and the save folder are untouched). The second half is test-scripts\people-save2.lua, run as
-- people-save2:nopeople: the same scratch file has to load in a game without the mod file.
-- Delete the scratch file afterwards.
local FILE = "AppData/t4people_test.sav"
local function say(s) print("[UI4K] TEST: PEOPLESAVE " .. s) FlushLogFile() end
local function summary(d)
	if type(d) ~= "table" then return "no table (" .. type(d) .. ")" end
	local records, in_need, ys, parts = 0, 0, {}, {}
	for _, p in pairs(d.P) do
		records = records + 1
		if p.home or p.work or p.food or p.care or p.safety then in_need = in_need + 1 end
	end
	for y in pairs(d.years) do ys[#ys + 1] = y end
	table.sort(ys)
	for _, y in ipairs(ys) do
		local Y = d.years[y]
		parts[#parts + 1] = y .. ": months " .. tostring(Y.months) .. ", sum in need " .. tostring(Y.sum_any) .. ", helped " .. tostring(Y.helped) ..
			", new " .. tostring(Y.new) .. ", back " .. tostring(Y.back) .. ", arrived " .. tostring(Y.arrived) .. ", gone " .. tostring(Y.gone)
	end
	local places, held = 0, 0
	for _, o in pairs(d.B or {}) do places = places + o[1] end
	for _, Y in pairs(d.years) do held = held + (Y.live_middle or 0) + (Y.live_safe or 0) + (Y.live_crime or 0) end
	parts[#parts + 1] = "places in workplaces " .. places .. ", people counted by area " .. held
	return "version " .. tostring(d.v) .. ", month " .. tostring(d.month) .. ", people on record " .. records .. " (" .. in_need .. " in need), " .. table.concat(parts, "; ")
end
-- the house rules (mod\t4rules.lua) that write into a save, and what they do to this city
local function rules()
	if not rawget(_G, "g_T4RULES") then return "the rules file is not loaded" end
	local palace = GetObjects{ class = "Palace" }[1]
	local ours = 0
	for prop, targets in pairs(rawget(_G, "modifiers") or {}) do
		for target, sources in pairs(type(targets) == "table" and targets or {}) do
			if type(sources) == "table" and rawget(sources, "t4rules") then ours = ours + 1 end
		end
	end
	return "palace upkeep " .. palace:GetUpkeep() .. ", a turbine costs " .. GetMoneyCost("WindTurbine", UIPlayer) .. ", god mode " .. tostring(GameSettings.GodMode) ..
		", lighting " .. tostring(DayNightCycle.current) .. ", errors " .. g_T4RULES.errors
end
local function run_months(G, months, seconds)
	local keep, r0, n0 = GetTimeFactor(), RealTime(), G.notes
	SetTimeFactor(32000)
	while G.notes - n0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return G.notes - n0
end

return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then say("the mod file is not loaded") return end
			local homes = rawget(_G, "HomesList") or {}
			for i = 1, #homes do
				if not homes[i]:IsKindOf("Shack") then homes[i].num_families = homes[i].num_families + 8 break end
			end
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local got = run_months(G, 8, 60)
			local before = summary(rawget(_G, "g_T4PeopleData"))
			say(got .. " months counted. BEFORE THE SAVE: " .. before)
			if rawget(_G, "g_T4RULES") then
				say("rules before: " .. rules())
				for id, v in pairs{ upkeep = 50, cost = 75, god = "on", sky = "Night", police = "shoot", turbine = 200, haze = 0 } do T4RulesSet(id, v) end
				Sleep(2000)
				say("rules set: " .. rules())
			end
			-- save to the scratch file (the last argument: the name is a full path, and the profile is not told about it)
			say("saving to " .. FILE .. " (there already: " .. tostring(io.exists(FILE)) .. ")")
			ExecuteSaveGame(FILE, "t4people test", nil, nil, true)
			local saved = false
			for i = 1, 90 do
				Sleep(1000)
				if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then saved = true break end
			end
			Sleep(3000)
			say("saved: " .. tostring(saved) .. "; file there: " .. tostring(io.exists(FILE)) .. "; errors " .. tostring(G.errors))
			if not saved then return end
			-- throw the count away, then load
			rawset(_G, "g_T4PeopleData", false)
			say("count thrown away: " .. summary(rawget(_G, "g_T4PeopleData")))
			ExecuteLoadGame(FILE)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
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
			say("rules after the load: " .. rules())
			local after = summary(rawget(_G, "g_T4PeopleData"))
			say("AFTER THE LOAD:  " .. after)
			say("the count came through the save: " .. tostring(after == before))
			-- the people on record have to be the people of the loaded city
			local d, list, known = rawget(_G, "g_T4PeopleData"), UIPlayer:GetCitizens(), 0
			if type(d) == "table" then
				for i = 1, #list do
					if d.P[list[i]] then known = known + 1 end
				end
			end
			say("citizens of the loaded city " .. #list .. ", of them on record " .. known)
			got = run_months(G, 4, 40)
			say(got .. " months counted after the load: " .. summary(rawget(_G, "g_T4PeopleData")))
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			if almanac then
				almanac:SetTab("People") Sleep(1200)
				say("almanac after the load: People tab right page '" .. tostring(almanac.right) .. "', our row there: " ..
					tostring(rawget(almanac.left_dlg, "idTextPart91") ~= nil))
				h.shot("after_load")
				CloseAlmanac() Sleep(500)
			end
			say("errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error) .. ", stopped " .. tostring(G.stopped))
		end,
	},
}
