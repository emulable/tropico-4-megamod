-- Loads a saved city and writes down what its people think, beside what is true of each of them, to
-- AppData\thought-dump.txt (saves nothing; test copy, tools/beside.sh). For reading the lines in bulk: does anybody
-- say what does not fit them, and what comes up over and over. The save's name: AppData\thought-dump-save.txt.
--   P|<number>|key=value|...      one person
--   M|<number>|<topic>|<line>     what is on their mind, at several clicks
--   L|<number>|<event id>|<line>  the lines of their panel, newest first, with the event each comes from
local function say(s) print("[UI4K] TEST: DUMP " .. s) FlushLogFile() end
local function save_name()
	local f = io.open("AppData/thought-dump-save.txt", "rb")
	if not f then return "1463_2000" end
	local s = f:read("*a") f:close()
	return (string.gsub(s, "%s+$", ""))
end
local function run_months(months, seconds)
	local keep, m0, r0 = GetTimeFactor(), GameTime() / MonthLength, RealTime()
	SetTimeFactor(32000)
	while GameTime() / MonthLength - m0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return GameTime() / MonthLength - m0
end
local function plain(s) return (string.gsub(string.gsub(tostring(s), "<[^>]*>", ""), "[\r\n|]", " ")) end
local function get(f) local ok, v = pcall(f) if ok then return v end end

local function facts(c)
	local out = {}
	local function put(k, v) if v ~= nil and v ~= false and v ~= "" then out[#out + 1] = k .. "=" .. plain(v) end end
	put("group", c.people_group)
	put("class", c.class)
	put("gender", c.gender)
	put("age", get(function() return c:Age() end))
	put("origin", c.origin)
	put("edu", c.education)
	put("work", c.workplace and IsValid(c.workplace) and c.workplace.class)
	put("home", c.home and IsValid(c.home) and c.home.class)
	put("at", c.holder and IsValid(c.holder) and c.holder.class)
	put("pay", get(function() return c:GetSalary() end))
	put("spouse", c.spouse and IsValid(c.spouse) and (c.spouse.gender or "yes"))
	put("parent", c.parent and IsValid(c.parent) and "yes")
	local young, grown = 0, 0
	for _, k in ipairs(c.children or {}) do
		if IsValid(k) then if k.is_child or k.is_toddler then young = young + 1 else grown = grown + 1 end end
	end
	put("young_kids", young > 0 and young)
	put("grown_kids", grown > 0 and grown)
	put("pregnant", c.is_pregnant and "yes")
	put("car", c.car and IsValid(c.car) and "yes")
	put("arrested", c.arrested and "yes")
	put("in_prison", c.prison and "yes")
	put("labor_camp", c.inside_labor_camp and "yes")
	local f = {}
	for name, level in pairs(c.factions or {}) do if level then f[#f + 1] = name end end
	put("factions", table.concat(f, ","))
	return table.concat(out, "|")
end

return {
	scenario = "game",
	steps = {
		function(h)
			if not rawget(_G, "g_T4CITIZENS") then say("the mod file is not loaded") return end
			rawset(_G, "ExecuteSaveGame", function(name) say("a save was asked for and not made (" .. tostring(name) .. ")") end)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local name = save_name()
			local file = save_folder_path .. "/" .. name .. ".sav"
			say("loading " .. name .. " (found: " .. tostring(io.exists(file)) .. ")")
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("thought dump")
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
			local months = run_months(14, 200)
			local list = {}
			for _, c in ipairs(UIPlayer:GetCitizens()) do list[#list + 1] = c end
			local tourists = get(function() return UIPlayer:GetTourists() end) or {}
			for _, c in ipairs(tourists) do list[#list + 1] = c end
			say("year " .. GetYear() .. ", months played " .. months .. ", people " .. #list .. ", of them tourists " .. #tourists)
			local out, failed = io.open("AppData/thought-dump.txt", "wb"), 0
			if not out then say("cannot write the dump") return end
			for i = 1, #list do
				local c = list[i]
				local ok, err = pcall(function()
					local _, _, need, band = T4CitizenMind(c)
					local keys = {}
					for _, t in ipairs(T4CitizenTopics(c)) do keys[#keys + 1] = t.key end
					out:write("P|", i, "|band=", tostring(band), "|need=", tostring(need), "|", facts(c), "|true=", table.concat(keys, ","), "\n")
					for click = 1, 5 do
						T4CitizenClick()
						local mind, topic = T4CitizenMind(c)
						if mind then out:write("M|", i, "|", tostring(topic), "|", plain(mind), "\n") end
					end
					local ours = T4CitizenThoughts(c)
					local log, max, at = c.thoughts, c.MaxThoughtsLog, c.thoughts_index
					local first = (ours[1] and T4CitizenMind(c) == ours[1]) and 2 or 1
					for n = first, #ours do
						local slot = n - first + 1
						local id = log and log[1 + (max + at - slot) % max]
						out:write("L|", i, "|", tostring(id), "|", plain(ours[n]), "\n")
					end
				end)
				if not ok then failed = failed + 1 if failed <= 5 then say("failed: " .. tostring(err)) end end
				if i % 100 == 0 then out:flush() Sleep(1) end
			end
			out:close()
			say("written for " .. #list .. " people, failed for " .. failed)
		end,
	},
}
