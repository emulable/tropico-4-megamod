-- Loads a saved city and plays a little, with the almanac and a few windows opened, for the game's log only: the
-- log says "Access of an undefined member" whenever a script asks for something that is not there. Count the lines
-- that name one of the mod's files (last-run.log). Also: how long the mod's own steps after a load take, and that
-- the edict names are still found. Saves nothing. Run through tools/savetest.sh.
local function say(s) print("[UI4K] TEST: NOISE " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 3) then return end
			local lines, sample = 0, {}
			for name, list in pairs(rawget(_G, "g_PoliticEdicts") or {}) do
				for _, line in pairs(type(list) == "table" and list or {}) do
					if type(line) == "table" and line.text then lines = lines + 1 if #sample < 8 then sample[#sample + 1] = tostring(line.id) .. "=" .. tostring(line.text) end end
				end
			end
			say("politics lines from edicts: " .. lines .. "; " .. table.concat(sample, " | "))
			local n, probe = 0, false
			for _, class in pairs(g_Classes) do
				local a = type(class) == "table" and rawget(class, "__ancestors")
				if type(a) == "table" and a.Edict and class ~= Edict then n = n + 1 probe = probe or class end
			end
			say("edict classes found by their ancestors: " .. n .. ", for example " .. tostring(probe and probe.id) .. " = " .. tostring(probe and Translatef(probe.display_name)))
			Sleep(6000)
			for i = 1, 6 do
				local list = UIPlayer:GetCitizens()
				local c = list[1 + AsyncRand(#list)]
				Select(c) Sleep(700)
			end
			Select(false)
			say("END")
		end,
	},
}
