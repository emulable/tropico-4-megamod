-- Does the game run and draw on a desktop nobody sees? Loads a downloaded city, takes one picture. Saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			h.shot("menu")
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			h.shot("city")
			P("rules", #g_T4RULES.rules, "walk", rawget(_G, "g_T4WALK") ~= nil, "touch", rawget(_G, "g_T4TOUCH") ~= nil, "errors", g_T4RULES.errors)
			for _, r in ipairs(g_T4RULES.rules) do if g_T4RULES.is_changed(r) then P("changed", r.id, T4RulesGet(r.id)) end end
		end,
	},
}
