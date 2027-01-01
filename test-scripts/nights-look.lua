-- Nights: with "Sky" on Default the night takes the share of the day that was picked. Picked in a pause it shows at once; then a
-- day goes by with half of it night (test-scripts/nights-90.lua: nine tenths). Saves nothing.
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
			P("sky", T4RulesSet("sky", "game"), "lamps", T4RulesSet("lamps", "all"), "headlights", T4RulesSet("headlights", "on"), "hour", DayNightCycle.transition_interval)
			SetActiveSpeedIdx(1) Sleep(500)
			P("paused", IsPaused(), "day", DayNightCycle.day, "part", DayNightCycle.tod, DayNightCycle.current)
			for _, share in ipairs{ 0, 100, 50, 0 } do
				T4RulesSet("nightfall", share) Sleep(3000)
				P("paused:", share, "%", DayNightCycle.current, "game", GameTime() / 1000) h.shot("paused_" .. share)
			end
			for _, c in ipairs{ { 50, 620 } } do
				T4RulesSet("nightfall", c[1])
				SetActiveSpeedIdx(4) SetTimeFactor(16000)
				local from, last, since, seen, dark, n = GameTime(), DayNightCycle.current, GameTime(), {}, 0, 0
				local own = false
				while GameTime() - from < c[2] * 1000 and n < 600 do
					n = n + 1
					local now, part = DayNightCycle.current, DayNightCycle.day .. "/" .. DayNightCycle.tod
					if part ~= own then P(c[1], "%", "the game's part of the day", part, DayNightCycle.Days[DayNightCycle.day][DayNightCycle.tod].lightmodel, "at", (GameTime() - from) / 1000) own = part end
					if now ~= last then
						P(c[1], "%", last, "for", (GameTime() - since) / 1000, "s, then", now, "at", (GameTime() - from) / 1000)
						if last == "Night" then dark = dark + GameTime() - since end
						last, since = now, GameTime()
					end
					if not seen[now] and GameTime() - since > 25000 then seen[now] = true h.shot("at" .. c[1] .. "_" .. string.gsub(now, "%W", "")) end
					Sleep(100)
				end
				if last == "Night" then dark = dark + GameTime() - since end
				P(c[1], "%: night for", dark * 1 / 1000, "of", (GameTime() - from) / 1000, "s; errors", g_T4RULES.errors, g_T4RULES.last_error, g_T4GFX.heads.errors, g_T4GFX.lamps.errors)
			end
			SetActiveSpeedIdx(1)
			P("end")
		end,
	},
}
