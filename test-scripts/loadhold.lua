-- A city loaded at night: the loading screen waits for the night lights. Needs AppData/t4stadium.sav (a copy of a city).
return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("AppData/t4stadium.sav", P, 2) then return end
	T4RulesSet("weather", "clear") T4RulesSet("sky", "h0") T4RulesSet("lamps", "all")
	local M = g_T4GFX.map
	Sleep(12000)
	P("the loading screen is held by the mod", LoadingScreenClose == g_T4GFX.close_screen, "ready now", M.ready())
	for round = 1, 2 do
		ShowInGameInterface(false)
		LoadingScreenOpen("idLoadingScreen", "t4test")
		ExecuteLoadGame("AppData/t4stadium.sav")
		for i = 1, 100 do Sleep(100) if rawget(_G, "dlgInGameInterface") and not IsGameLoading() then break end end
		if round == 2 then M.hold_was, M.HOLD = M.HOLD, 0 end	-- (for comparison: as the game would have it)
		P("round", round, "before closing: ready", M.ready(), "map built", M.built and true or false, "shown", M.shown)
		local from = RealTime()
		LoadingScreenClose("idLoadingScreen", "t4test")
		P("closing took", RealTime() - from, "ms; ready", M.ready(), "shown", M.shown)
		ShowInGameInterface(false)
		h.shot("round" .. round .. "_at_once")
		Sleep(7000)
		h.shot("round" .. round .. "_later")
	end
	M.HOLD = M.hold_was or M.HOLD
	P("done")
end } }
