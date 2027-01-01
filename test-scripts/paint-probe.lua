-- What the tints of the buildings are in a real city, and what the painter makes of them. Writes one scratch save; only in the separate copy.
return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	local save_game = ExecuteSaveGame
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("Heaven Island 2", P, 2) then return end
	P("option", T4RulesGet("paint"), "neutral", RGB(100, 100, 100), "thread", g_T4RULES.paint_thread, IsValidThread(g_T4RULES.paint_thread or false))
	local function count(name)
		local n, list = {}, GetObjects{ classes = "Building", area = "realm" }
		for _, b in ipairs(list) do local c = b:GetColorModifier() local r, g, bl, a = GetRGBA(c) local k = c .. "=" .. r .. "," .. g .. "," .. bl .. "," .. tostring(a) n[k] = (n[k] or 0) + 1 end
		P(name, #list) for k, v in sorted_pairs(n) do P("  ", k, v) end
	end
	count("as loaded")
	P("painted", g_T4RULES.paint(true)) count("painted")
	P("off", g_T4RULES.paint(false)) count("off")
	local FILE = "AppData/t4paint-test.sav"
	g_T4RULES.paint(true)
	save_game(FILE, "paint test", nil, nil, true)
	for i = 1, 60 do Sleep(500) if io.exists(FILE) and not IsGameSaving() and not GetDialog("idSaveGameScreen") then break end end
	Sleep(1000) count("after the save")
	local keep = g_T4RULES.paint
	DeveloperStorage.T4Rules.paint = "off"	-- (asked for quietly, so that nobody cleans up: what is seen is what the save holds)
	for id, r in ipairs(g_T4RULES.rules) do if r.id == "paint" then r.apply = function() end end end
	if load(FILE, P, 2) then count("in the save") end
	P("errors", g_T4RULES.errors, g_T4RULES.last_error)
end } }
