-- For comparison with walk-save: an ordinary save with the usual camera, saved and loaded. Where is the view afterwards?
local FILE = "AppData/t4walk_test.sav"
local function say(s) print("[UI4K] TEST: SAVEPLAIN " .. s) FlushLogFile() end
return {
	scenario = "screens",
	steps = {
		function(h)
			local save = ExecuteSaveGame	-- (loadsave takes it away)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			local ok2, state = pdofile("ui4k-dev/test-scripts/lib/savestate.lua")
			if not load("Heaven Island 2", say, 2) then return end
			state(say, "the city as it is")
			save(FILE, "t4walk test", nil, nil, true)
			for i = 1, 60 do Sleep(1000) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
			Sleep(1500)
			state(say, "after the save")
			if not load(FILE, say, 2) then return end
			state(say, "the save, loaded")
			say("END")
		end,
	},
}
