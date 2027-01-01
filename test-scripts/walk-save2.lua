-- The save of walk-save, loaded in a game without any of the mod's files. Run as walk-save2:bare, after walk-save.
local function say(s) print("[UI4K] TEST: WALKSAVE2 " .. s) FlushLogFile() end
return {
	scenario = "screens",
	steps = {
		function(h)
			local here = {}
			for _, name in ipairs{ "g_UI4K", "g_T4GFX", "g_T4RULES", "g_T4WALK", "g_T4TOUCH", "g_T4PEOPLE", "g_T4CITIZENS", "g_T4ROADS", "g_T4TRAFFIC" } do if rawget(_G, name) then here[#here + 1] = name end end
			say("parts of the mod here (should be none): [" .. table.concat(here, " ") .. "]")
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			local ok2, state = pdofile("ui4k-dev/test-scripts/lib/savestate.lua")
			if not load("AppData/t4walk_test.sav", say, 2) then return end
			PopupNotificationsResume("test script")
			state(say, "the save, loaded without the mod")
			h.shot("loaded")
			say("END")
		end,
	},
}
