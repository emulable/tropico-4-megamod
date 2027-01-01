-- Several scripts in one game window, one after another, for whoever is working at the PC while tests run.
-- Each script runs in a thread of its own, so that one that dies does not take the rest along; between two scripts the
-- mod's error counts start again and the rules go back to Standard. The first scripts share one new city, the last ones load a save.
-- Order matters: the scripts that load a save switch saving off for the rest of the session, so people-save comes before.
-- Run with tools/savetest.sh (people-save, travel-*). Not in the list: citizens-diary needs a city without a past,
-- people-save2 needs a game without the mod.
local LIST = { "weather", "land-keep", "place-probe", "cozy-city", "citizens", "people-save", "travel-heaven-100", "travel-heaven-metro" }
local function say(s) print("[UI4K] TEST: ONE WINDOW " .. s) FlushLogFile() end
local TABLES = { "g_UI4K", "g_T4GFX", "g_T4ROADS", "g_T4TRAFFIC", "g_T4PEOPLE", "g_T4CITIZENS", "g_T4RULES" }
local function plain(v) return type(v) == "number" or type(v) == "boolean" or type(v) == "string" end
local kept
local function keep()
	kept = {}
	for _, name in ipairs(TABLES) do
		kept[name] = {}
		for k, v in pairs(rawget(_G, name) or {}) do if plain(v) then kept[name][k] = v end end
	end
end
local function put_back()
	for name, was in pairs(kept) do
		local t = rawget(_G, name)
		if t then
			if (t.errors or 0) > 0 then say("errors in " .. name .. ": " .. t.errors .. " " .. tostring(t.last_error)) end
			for _, k in ipairs{ "errors", "stopped", "last_error" } do t[k] = was[k] end
		end
	end
	if rawget(_G, "T4RulesPreset") then T4RulesPreset("standard") end
	SetTimeFactor(1000)
end
local steps = {}
steps[1] = function() keep() end
for _, name in ipairs(LIST) do
	steps[#steps + 1] = function(h)
		say("BEGINS " .. name)
		local ok, walk = pdofile("ui4k-dev/test-scripts/" .. name .. ".lua")
		if not ok or type(walk) ~= "table" then say("NOT LOADED " .. name .. ": " .. tostring(walk)) return end
		local done = false
		local thread = CreateRealTimeThread(function()
			for i = 1, #walk.steps do walk.steps[i](h) end
			done = true
		end)
		local t0 = RealTime()
		while not done and IsValidThread(thread) and RealTime() - t0 < 330000 do Sleep(200) end
		if not done and IsValidThread(thread) then DeleteThread(thread) end
		say((done and "ENDED " or "FAILED ") .. name .. " after " .. (RealTime() - t0) / 1000 .. " s")
		put_back()
		Sleep(1000)
	end
end
return { scenario = "game", ui_size = 675, steps = steps }
