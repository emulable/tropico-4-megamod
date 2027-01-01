-- The water park at night from three sides and from inside, with what its lamps are and where. Saves nothing.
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
			local L, G = g_T4GFX.lamps, g_T4GFX
			T4RulesSet("sky", "Night") T4RulesSet("lampstrength", "medium")
			P("lamps now", T4RulesGet("lamps"))
			SetActiveSpeedIdx(3)
			for i = 1, 100 do if string.find(tostring(DayNightCycle.current), "Night", 1, true) then break end Sleep(100) end
			Sleep(1500)
			G.dusk.turned = false	-- (no waiting for each building's own moment)
			ShowInGameInterface(false)
			SetActiveSpeedIdx(1)
			for class, list in pairs(ClassBuildingsLists) do
				local d = g_Classes[class]
				if d and #list > 0 and (d.category == "Luxury Attractions" or d.category == "Tourist Attractions") then P("here", class, #list) end
			end
			local bld = (ClassBuildingsLists.AquaPark or {})[1]
			if not bld then P("no park") return end
			local e, s = bld:GetEntity(), bld:GetState()
			for _, b in ipairs(G.parts_of(e, s)) do P("part", b.x, b.y, "u", b.u, "v", b.v, "h", b.h) end
			local g = G.ground_of(e, s)
			P("ground", g and g.x, g and g.y, g and g.u, g and g.v)
			local r, at0 = Max(bld:GetRadius(), 2500), bld:GetPos()
			for _, mode in ipairs{ "all" } do
				T4RulesSet("lamps", mode)
				local at = at0:SetZ(terrain.GetHeight(at0) + 200)
				for k, d in ipairs{ point(1, 1, 1), point(-1, 1, 1), point(0, -1, 1) } do
					cameraRTS.SetCamera(at + point(d:x() * r, d:y() * r, d:z() * r * 3 / 4), at, 0)
					for i = 1, k == 1 and 140 or 9 do	-- (they come on one by one, each building when its turn comes)
						local e = L.lit[bld]
						if k == 1 and e and e.now == 20 and i > 10 then break end
						Sleep(100)
					end
					h.shot("aqua_" .. mode .. "_" .. k)
				end
				local entry = L.lit[bld]
				P("shown", entry and entry.shown, "now", entry and entry.now, "part", entry and table.concat(entry.part, " "), "share", entry and table.concat(entry.share, " "))
				P(mode, "lamps", entry and #entry.lamps, "all", L.count, "errors", L.errors, "left out", entry and #entry.left_out)
				for i = 1, entry and #entry.lamps or 0 do
					local l = entry.lamps[i]
					if IsValid(l) then
						local p = l:GetPos()
						local q = p - at0
						P("lamp", i, q:x(), q:y(), "over ground", p:z() - terrain.GetHeight(p), "water", terrain.GetWaterHeight(p), "range", l.attenuation_radius)
					end
				end
			end
			T4RulesSet("lamps", "all")
			for _, class in ipairs{ "Pool", "RollerCoaster", "BotanicalGarden" } do
				local b = (ClassBuildingsLists[class] or {})[1]
				if b then
					local r = Max(b:GetRadius(), 2000)
					local at = b:GetPos():SetZ(terrain.GetHeight(b:GetPos()) + 200)
					cameraRTS.SetCamera(at + point(r, r * 3 / 4, r * 9 / 10), at, 0)
					Sleep(3300)
					h.shot("open_" .. class)
				end
			end
		end,
	},
}
