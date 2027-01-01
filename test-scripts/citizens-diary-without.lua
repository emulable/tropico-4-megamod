-- Run as citizens-diary-without:nocitizens after citizens-diary: a save with a diary in it, loaded without the file.
local function say(s) print("[UI4K] TEST: DIARY " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			say("the thought file: " .. tostring(rawget(_G, "g_T4CITIZENS")))
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4diary-test.sav", say, 3) then return end
			local list = UIPlayer:GetCitizens()
			say("people " .. #list .. ", the first says " .. tostring(list[1]:GetThought(1)) .. "; END")
		end,
	},
}
