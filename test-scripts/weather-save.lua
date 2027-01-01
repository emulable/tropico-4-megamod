-- A storm in first person (the sky is drawn there), then saved and loaded: none of the mod's rain may be in the save.
-- Writes and deletes one scratch file; only in the separate copy (tools/beside.sh).
local FILE = "AppData/t4weather-test.sav"
return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	local save_game = ExecuteSaveGame
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("Heaven Island 2", P, 2) then return end
	local W, G = g_T4WALK, g_T4RULES
	terminal.IsKeyPressed = function() return false end
	terminal.desktop.inactive = false
	local function rain() local t = {} for i = 1, 5 do local p = DayNightCycle.rain.particles and DayNightCycle.rain.particles[i] t[i] = p and IsValid(p) and p:GetParticlesName() or "-" end return table.concat(t, " ") end
	T4RulesSet("sky", "h18") T4RulesSet("weather", "storm")
	SetActiveSpeedIdx(4) Sleep(1500) SetActiveSpeedIdx(2)
	P("rain", rain(), "errors", G.errors)
	local who
	for _, c in ipairs(GetObjects{ classes = "Citizen", area = "realm" }) do
		if not IsValid(c.car) and not IsValid(c.holder) and c:GetPos() ~= InvalidPos() then
			local a = c:GetVisualPos() Sleep(100)
			if IsValid(c) and c:GetPos() ~= InvalidPos() and (c:GetVisualPos() - a):Len() > 8 then who = c break end
		end
	end
	if who then
		local at = who:GetPos()
		local z = terrain.GetHeight(at)
		cameraRTS.SetCamera(point(at:x() + 3000, at:y() + 3000, z + 4000), point(at:x(), at:y(), z), 0) Sleep(200)
		P("first person", W.begin(who))
		for i = 1, 40 do if not W.state or W.state.phase == "on" then break end Sleep(100) end
		Sleep(700) h.shot("storm_6pm_eyes")
		for _, w in ipairs{ { "h12", "clear" }, { "h12", "mist" }, { "h8", "light" } } do
			if W.state then T4RulesSet("sky", w[1]) T4RulesSet("weather", w[2]) Sleep(1200) h.shot(w[1] .. "_" .. w[2] .. "_eyes") end
		end
		if W.state then W.leave() for i = 1, 40 do if not W.state then break end Sleep(100) end end
	end
	T4RulesSet("sky", "h18") T4RulesSet("weather", "storm") Sleep(2500)
	P("before the save", rain())
	save_game(FILE, "weather test", nil, nil, true)
	for i = 1, 60 do Sleep(500) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
	Sleep(1500)
	P("saved", io.exists(FILE), "rain now", rain(), "errors", G.errors, G.last_error)
	T4RulesSet("sky", "game") T4RulesSet("weather", "game")
	if load(FILE, P, 2) then
		P("after loading, nothing chosen", rain())
		local left = 0
		for _, o in ipairs(GetObjects{ classes = "ParSystem", area = "realm" }) do if string.find(o:GetParticlesName(), "T4", 1, true) then left = left + 1 end end
		P("the mod's rain found in the save", left, "errors", G.errors, G.last_error)
	end
	os.remove(ConvertToOSPath(FILE))
end } }
