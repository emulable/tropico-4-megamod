-- Read-only look at what a monthly note per person would find and cost, in a big saved city (loads a save; saves
-- nothing; changes nothing in the game). Run with tools/savetest.sh.
local SAVE = "Heaven Island 2"
local function say(s) print("[UI4K] TEST: PEOPLE " .. s) FlushLogFile() end
return {
	scenario = "screens",
	steps = {
		function(h)
			rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
			local file = save_folder_path .. "/" .. SAVE .. ".sav"
			say("loading " .. file .. " (found: " .. tostring(io.exists(file)) .. ")")
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("people test")
					for k = 1, 5 do
						if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
					end
					if IsPaused() then Resume() end
					up = true
					break
				end
			end
			if not up then say("NOT LOADED") return end
			local list = UIPlayer:GetCitizens()
			say("year " .. GetYear() .. ", citizens " .. UIPlayer:CountCitizens() .. " (" .. #list .. " on the list); the game's counts: homeless " ..
				GetHomelessCount() .. ", open family slots " .. GetFreeHousingRooms() .. ", unemployed " .. tostring(UIPlayer:CountCitizens("Unemployed")))
			local kinds = rawget(_G, "CitizenHappinesses") or {}
			local function sweep()
				local n = { shack = 0, nohome = 0, child = 0, nowork = 0, smin = false, smax = false, s = { 0, 0, 0, 0, 0 }, s_shack = { 0, 0, 0, 0, 0 },
					low = {}, pay = { 0, 0, 0, 0, 0 }, pay_shack = { 0, 0, 0, 0, 0 } }
				for i = 1, #list do
					local c = list[i]
					local home = c.home
					local shack = home and home:IsKindOf("Shack") or false
					if not home then n.nohome = n.nohome + 1 elseif shack then n.shack = n.shack + 1 end
					if c.is_child then n.child = n.child + 1
					else
						if not c.workplace then n.nowork = n.nowork + 1 end
						local pay = c.salary or 0
						local band = pay <= 0 and 1 or pay <= 5 and 2 or pay <= 10 and 3 or pay <= 20 and 4 or 5
						n.pay[band] = n.pay[band] + 1
						if shack or not home then n.pay_shack[band] = n.pay_shack[band] + 1 end
					end
					local hp = c.happiness
					if type(hp) == "table" then
						for k = 1, #kinds do
							local v = hp[kinds[k]]
							if type(v) == "number" and v < 40 then n.low[kinds[k]] = (n.low[kinds[k]] or 0) + 1 end
						end
					end
					if home then
						local s = GetAreaEffect("Safety", home:GetPos())
						if type(s) == "number" then
							if not n.smin or s < n.smin then n.smin = s end
							if not n.smax or s > n.smax then n.smax = s end
							local band = s < 20 and 1 or s < 40 and 2 or s < 60 and 3 or s < 80 and 4 or 5
							n.s[band] = n.s[band] + 1
							if shack then n.s_shack[band] = n.s_shack[band] + 1 end
						end
					end
				end
				return n
			end
			local n = sweep()
			say("homes: in shacks " .. n.shack .. ", no home " .. n.nohome .. "; children " .. n.child .. "; adults without a workplace " .. n.nowork)
			say("safety at home, people in bands under 20 / 20-39 / 40-59 / 60-79 / 80 and up: " .. table.concat(n.s, " / ") ..
				" (lowest " .. tostring(n.smin) .. ", highest " .. tostring(n.smax) .. "); of them in shacks: " .. table.concat(n.s_shack, " / "))
			say("adults by monthly pay 0 / 1-5 / 6-10 / 11-20 / over 20: " .. table.concat(n.pay, " / ") .. "; of them in shacks or without a home: " ..
				table.concat(n.pay_shack, " / "))
			local low = {}
			for k = 1, #kinds do low[#low + 1] = kinds[k] .. " " .. (n.low[kinds[k]] or 0) end
			say("people with a satisfaction under 40, by kind: " .. table.concat(low, ", "))
			-- what the game already counts: deaths in the last twelve months, by cause
			local causes = {}
			for cause in pairs(rawget(_G, "DeathReasonsTexts") or {}) do
				local v = UIPlayer:GetBalanceValue("yearly", "death_reason", cause)
				if type(v) == "number" and v > 0 then causes[#causes + 1] = cause .. " " .. v end
			end
			table.sort(causes)
			say("deaths in the last twelve months the game has on record: " .. (#causes > 0 and table.concat(causes, ", ") or "none"))
			say("hooks present: SetHouseholdHome " .. type(Citizen.SetHouseholdHome) .. ", GoDie " .. type(Citizen.GoDie) .. ", IsAllowedInHouse " ..
				type(Citizen.IsAllowedInHouse) .. ", SetWorkplace " .. type(Citizen.SetWorkplace))
			-- the cost: the frame that holds 50 passes over everyone, against ordinary frames
			local function frame() local t = RealTime() Sleep(1) return RealTime() - t end
			local base = {}
			for i = 1, 5 do base[#base + 1] = tostring(frame()) end
			local t = RealTime()
			for k = 1, 50 do sweep() end
			Sleep(1)
			local heavy = RealTime() - t
			say("cost: ordinary frames took " .. table.concat(base, " ") .. " ms; the frame with 50 passes over " .. #list .. " people took " .. heavy .. " ms")
		end,
	},
}
