-- The preset Cozy in a grown city (1,463 people): the island before, and month by month for a year after the click.
-- Then Standard again. Saves nothing. Run through tools/savetest.sh.
local function say(s) print("[UI4K] TEST: COZY2 " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("1463_2000", say, 2) then return end
			PopupNotificationsSuspend("cozy test")
			rawset(_G, "GameOver", function() end)
			local months, metro = 0, 0
			local function share()
				local D = select(2, T4CitizenPage(UIPlayer:GetCitizens()[1]))
				return D and D.road and D.road[#D.road] and D.road[#D.road] / 10 or "?"
			end
			local function state(when)
				local lo, hi = Grids.Pollution.grid:minmax()
				local n, sum = 0, 0
				for _, c in ipairs(UIPlayer:GetCitizens()) do if not c.is_child then n, sum = n + 1, sum + c:GetOverallHappiness() end end
				say(when .. ": people " .. #UIPlayer:GetCitizens() .. ", happiness " .. (n > 0 and sum / n or 0) .. ", treasury " .. tostring(UIPlayer.money) .. ", worst pollution " .. tostring(hi) ..
					", time in cars " .. share() .. " in a thousand, errors " .. g_T4RULES.errors .. " " .. g_T4CITIZENS.errors .. " " .. g_T4PEOPLE.errors)
			end
			local function run(k, secs)
				local g0, r0 = GameTime(), RealTime()
				while GameTime() - g0 < k * MonthLength and RealTime() - r0 < secs * 1000 do
					if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
					if IsPaused() then for i = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
					Sleep(50)
				end
				return (GameTime() - g0) / MonthLength
			end
			run(3, 25) state("before")
			T4RulesPreset("cozy")
			say("Cozy in use " .. tostring(T4RulesPresetInUse("cozy")))
			for i = 1, 4 do local m = run(3, 25) state("after " .. i * 3 .. " months (" .. m .. " ran)") end
			SetTimeFactor(1000)
			T4RulesPreset("standard")
			Sleep(500)
			say("END standard " .. tostring(T4RulesPresetInUse("standard")) .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
