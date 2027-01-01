-- The building lights at night: one picture of every kind in the list, and how many lamps it has. Saves nothing.
-- T4_LOOK (params.lua) may name the kinds; "all" in front lights all buildings.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			local L = g_T4GFX.lamps
			P("sky", T4RulesSet("sky", "Night"), "lamps", T4RulesSet("lamps", "some"), T4RulesSet("lampstrength", "medium"), "shade", T4RulesGet("shade"))
			SetActiveSpeedIdx(3)	-- (the night comes on in game time)
			for i = 1, 100 do if string.find(tostring(DayNightCycle.current), "Night", 1, true) then break end Sleep(100) end
			Sleep(4000)
			P("now", DayNightCycle.current)
			ShowInGameInterface(false)
			SetActiveSpeedIdx(1)
			for k, class in ipairs{ "FerrisWheel", "CosmicPin", "SkyscraperHotel", "ChristStatue", "Airport", "AquaPark", "Apartment_01" } do
				local bld = (ClassBuildingsLists[class] or {})[1]
				if class == "Apartment_01" then T4RulesSet("lamps", "all") Sleep(500) end
				if bld then
					local parts, r = g_T4GFX.parts_of(bld:GetEntity(), bld:GetState()), Max(bld:GetRadius(), 2500)
					local tall = parts[1] and parts[1].h or 1000
					local far = Max(r * 6 / 5, tall * 3 / 4)
					local at = bld:GetPos():SetZ(terrain.GetHeight(bld:GetPos()) + tall * 2 / 5)
					cameraRTS.SetCamera(at + point(far, far * 4 / 5, far * 3 / 4), at, 0)
					for i = 1, 50 do
						local e = L.lit[bld]
						if e and e.now == 20 and i > 20 then break end
						Sleep(100)
					end
					local entry, low, high, dry = L.lit[bld], 0, 0, 0
					P(class, "lamps", entry and #entry.lamps, "all", L.count, "errors", L.errors, "left out", entry and #entry.left_out, "height", tall)
					h.shot(class)
				else
					P(class, "not here")
				end
			end
		end,
	},
}
