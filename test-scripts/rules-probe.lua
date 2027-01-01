-- Which rule changes take effect at once in a running game? Tries one of each kind and puts each back:
-- game speed, the game's modifier system (upkeep, building cost), a class number on things that already exist,
-- the God Mode switch, and forced weather and time of day (with pictures). Saves nothing.
local function say(s) print("[UI4K] TEST: RULE " .. s) FlushLogFile() end
local function try(name, f)
	local ok, err = pcall(f)
	if not ok then say(name .. " FAILED: " .. tostring(err)) end
end
return {
	scenario = "game",
	steps = {
		function(h) -- game speed
			do
				local keep = GetTimeFactor()
				say("SPEED time factor at start " .. tostring(keep) .. ", the game's own steps " .. table.concat(const.GameSpeeds, " "))
				for _, f in ipairs{ 1000, 4000, 8000, 16000, 32000 } do
					SetTimeFactor(f)
					Sleep(400)
					local g0, r0 = GameTime(), RealTime()
					local frames = 0
					while RealTime() - r0 < 2000 do WaitNextFrame() frames = frames + 1 end
					local dr = RealTime() - r0
					say("SPEED factor " .. f .. ": game time ran " .. MulDivRound(GameTime() - g0, 100, dr) .. " hundredths of real time, " .. MulDivRound(frames, 1000, dr) .. " frames a second")
				end
				SetTimeFactor(keep)
			end
		end,
		function(h) -- modifiers and class numbers on things that already exist
			try("upkeep", function()
				local blds = GetObjects{ class = "Building" }
				local b
				for i = 1, #blds do if blds[i].upkeep and blds[i].upkeep > 0 then b = blds[i] break end end
				if not b then say("no building with upkeep on this map") return end
				local before = b:GetUpkeep()
				SetModifier(-50, "Upkeep", b.class, "t4probe")
				local half = b:GetUpkeep()
				SetModifier(0, "Upkeep", b.class, "t4probe")
				local cls = g_Classes[b.class]
				local keep = cls.upkeep
				cls.upkeep = keep * 3
				local triple = b:GetUpkeep()
				cls.upkeep = keep
				say("UPKEEP of an existing " .. b.class .. ": " .. before .. "; with a -50% modifier " .. half .. "; with the class number tripled " .. triple .. "; put back " .. b:GetUpkeep() ..
					"; the building holds its own copy of the number: " .. tostring(rawget(b, "upkeep") ~= nil))
			end)
			try("cost", function()
				local fn = rawget(_G, "GetBuildingCost") or rawget(_G, "GetConstructionCost")
				local names = {}
				for k, v in pairs(_G) do
					if type(k) == "string" and type(v) == "function" and string.find(k, "Cost") and string.find(k, "Build") then names[#names + 1] = k end
				end
				table.sort(names)
				local c0 = GetMoneyCost("WindTurbine", UIPlayer)
				SetModifier(-50, "MoneyCost", "", "t4probe")
				local c1 = GetMoneyCost("WindTurbine", UIPlayer)
				SetModifier(-100, "MoneyCost", "", "t4probe")
				local c2 = GetMoneyCost("WindTurbine", UIPlayer)
				SetModifier(0, "MoneyCost", "", "t4probe")
				say("COST of a wind turbine " .. c0 .. "; with -50% on everything " .. c1 .. "; with -100% " .. c2 .. " (the game keeps a 10% floor); put back " .. GetMoneyCost("WindTurbine", UIPlayer))
			end)
			try("cars", function()
				local cars = GetObjects{ class = "RoadVehicle" }
				local cls = g_Classes.RoadVehicle
				local keep = cls.max_speed
				local c = cars[1]
				local before = c and c.max_speed
				cls.max_speed = keep * 2
				local after = c and c.max_speed
				cls.max_speed = keep
				say("CARS on the map " .. #cars .. "; top speed of one that exists " .. tostring(before) .. ", after doubling the class number " .. tostring(after) .. ", put back " .. tostring(c and c.max_speed))
			end)
			try("godmode", function()
				local keep = GameSettings.GodMode
				local before = tostring(ElectionsForbidden() or "no")
				GameSettings.GodMode = true
				local on = tostring(ElectionsForbidden() or "no")
				GameSettings.GodMode = keep
				say("GODMODE elections forbidden: before '" .. before .. "', with the switch on '" .. on .. "', put back '" .. tostring(ElectionsForbidden() or "no") .. "'")
			end)
			try("happy", function()
				local before = AverageOverallHappiness()
				SetModifier(20, "Happiness", "", "t4probe")
				local cs = GetObjects{ class = "Citizen" }
				for i = 1, #cs do if cs[i].UpdateHappiness then pcall(cs[i].UpdateHappiness, cs[i]) end end
				local after = AverageOverallHappiness()
				SetModifier(0, "Happiness", "", "t4probe")
				for i = 1, #cs do if cs[i].UpdateHappiness then pcall(cs[i].UpdateHappiness, cs[i]) end end
				say("HAPPY average happiness " .. tostring(before) .. ", with +20 for everyone " .. tostring(after) .. ", put back " .. tostring(AverageOverallHappiness()) .. " (" .. #cs .. " citizens)")
			end)
		end,
		function(h) -- weather and time of day
			do
				say("WEATHER now '" .. tostring(DayNightCycle.current) .. "'")
				h.shot("weather_as_is")
				for _, lm in ipairs{ "Night", "Sunset", "Rainy", "Lightning" } do
					DayNightCycle:StartForcedLightmodel("t4probe", lm, DayNightCycle.PriorityNuclearTest, 300)
					Sleep(2500)
					say("WEATHER forced '" .. lm .. "', the game reports '" .. tostring(DayNightCycle.current) .. "'")
					h.shot("weather_" .. lm)
				end
				DayNightCycle:EndForcedLightmodel("t4probe", 300)
				Sleep(1500)
				say("WEATHER ended, now '" .. tostring(DayNightCycle.current) .. "', cycle running " .. tostring(DayNightCycle.enabled))
			end
		end,
	},
}
