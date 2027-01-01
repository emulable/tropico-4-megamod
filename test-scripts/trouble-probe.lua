-- What a saved city offers for the troubled test city (test-scripts\trouble-city.lua): its workplaces, how fast it can
-- run, how quickly people can be added, and what its charts hold. Loads a save, saves nothing; tools\savetest.sh.
local function say(s) print("[UI4K] TEST: PROBE " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 4) then return end
			say("year " .. GetYear() .. ", first " .. InitialYear .. ", game " .. tostring(GameType) .. ", people " .. UIPlayer:CountCitizens() .. ", money " .. UIPlayer.money .. ", god " .. tostring(GameSettings.GodMode) ..
				", expansion " .. tostring(IsDlcAvailable("Expansion")) .. ", rules changed: elections " .. tostring(GameSettings.Elections))
			local by, blds = {}, GetObjects{ class = "Building" }
			for i = 1, #blds do
				local b = blds[i]
				local t = by[b.class] or { n = 0, max = 0, work = 0, cat = tostring(b.category) }
				by[b.class] = t
				t.n = t.n + 1
				if b:IsKindOf("Workplace") then t.max = t.max + (b.max_workers or 0) t.work = t.work + #(b.workers or {}) end
			end
			local out = {}
			for k, t in pairs(by) do out[#out + 1] = k .. "[" .. t.cat .. "] " .. t.n .. (t.max > 0 and (" (" .. t.work .. "/" .. t.max .. ")") or "") end
			table.sort(out)
			for i = 1, #out, 12 do
				local part = {}
				for j = i, Min(i + 11, #out) do part[#part + 1] = out[j] end
				say("buildings: " .. table.concat(part, ", "))
			end
			-- how fast
			for _, f in ipairs{ 32, 96 } do
				SetTimeFactor(f * 1000) Sleep(200)
				local g0, r0 = GameTime(), RealTime()
				Sleep(8000)
				if GetTimeFactor() ~= f * 1000 then say("the factor was changed to " .. GetTimeFactor()) end
				say("asked " .. f .. "x, got " .. (GameTime() - g0) * 10 / (RealTime() - r0) .. " tenths; a year is " .. YearLength / 1000 .. " s of game time")
			end
			SetTimeFactor(1000)
			-- people
			local dock
			for i = 1, #blds do if IsValid(blds[i]) and blds[i]:IsKindOf("Dock") then dock = blds[i] break end end
			say("dock " .. tostring(dock and dock.class) .. ", spawn " .. tostring(SpawnImmigrant) .. ", MakeRebels " .. tostring(MakeRebels))
			if dock then
				local before = UIPlayer:CountCitizens()
				local ok, err = pcall(function() for i = 1, 60 do SpawnImmigrant(dock) end end)
				say("60 arrivals: " .. tostring(ok) .. " " .. tostring(err) .. ", people " .. before .. " -> " .. UIPlayer:CountCitizens())
			end
			say("prison cell free " .. tostring(GetPrisonCell() and true or false) .. ", rebels " .. UIPlayer:CountRebels() .. ", criminals " .. GetCriminalCount())
			local t = {}
			for id, e in pairs(ActiveEdicts) do t[#t + 1] = tostring(id) end
			say("edicts in force: " .. table.concat(t, " "))
		end,
		function(h)
			local ok, charts = pdofile("ui4k-dev/test-scripts/lib/charts.lua")
			local list, notes = charts(GetYear() - 12)
			for i = 1, #list do
				local c = list[i]
				say("CHART " .. c.page .. " | " .. c.row .. " | " .. c.kind .. " | " .. table.concat(c.vals, " "))
			end
			say(#list .. " chart lines; not read: " .. table.concat(notes, "; "))
		end,
	},
}
