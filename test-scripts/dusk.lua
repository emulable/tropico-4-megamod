-- Dusk and dawn with building lights and headlights: how many burn as the sky changes. Saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 4) then return end
			local L, H = g_T4GFX.lamps, g_T4GFX.heads
			local function count()
				local all, on, cars = 0, 0, 0
				for _, e in pairs(L.lit) do all = all + 1 if e.now > 0 then on = on + 1 end end
				for _, e in pairs(H.lit) do if e.now > 0 then cars = cars + 1 end end
				return all, on, cars
			end
			P("sky", T4RulesSet("sky", "game"), "lamps", T4RulesSet("lamps", "all"), "headlights", T4RulesSet("headlights", "on"))
			-- in a pause: at once, sky and lights, and the held sky too
			SetActiveSpeedIdx(1) T4RulesSet("nightfall", 0) Sleep(3000) h.shot("pause_day")
			T4RulesSet("nightfall", 100) Sleep(2800) P("paused, 100%:", DayNightCycle.current, "buildings, on, cars:", count()) h.shot("pause_night")
			T4RulesSet("nightfall", 0) Sleep(2800) P("paused, 0%:", DayNightCycle.current, "buildings, on, cars:", count()) h.shot("pause_back")
			T4RulesSet("sky", "Sunset") Sleep(2800) P("paused, sky held:", DayNightCycle.current, "buildings, on, cars:", count()) h.shot("pause_held")
			T4RulesSet("sky", "game") Sleep(2800) P("paused, let go:", DayNightCycle.current, "buildings, on, cars:", count())
			-- on the game's own clock at normal speed: the sunset comes, later the morning
			-- (the game's own next sky may come in between: nothing should flicker then)
			SetActiveSpeedIdx(2) SetTimeFactor(2000) Sleep(1000)
			for _, sky in ipairs{ "Sunset", "Night", "Morning" } do
				g_T4RULES.set_sky(DayNightCycle, sky, DayNightCycle.transition_interval)
				local from = GameTime()
				local D, before = g_T4GFX.dusk, false
				local watch = CreateRealTimeThread(function()	-- every change of what the lights go by
					while true do
						local s = tostring(DayNightCycle.current) .. " dark " .. tostring(D.dark) .. " turned " .. tostring(D.turned and D.turned - from) .. " part " .. DayNightCycle.day .. "/" .. DayNightCycle.tod
						if s ~= before then P("   ", sky, (GameTime() - from) / 100, "tenths:", s) before = s end
						Sleep(30)
					end
				end)
				for i = 0, sky == "Night" and 2 or 6 do
					while GameTime() - from < i * 4500 do Sleep(50) end
					P(sky, (GameTime() - from) / 1000, "s: buildings, on, cars:", count())
					if sky ~= "Night" and i < 6 and i > 0 then h.shot(sky .. "_" .. i) end
				end
				DeleteThread(watch)
			end
			P("end errors", L.errors, L.last, H.errors, g_T4RULES.errors, g_T4RULES.last_error)
		end,
	},
}
