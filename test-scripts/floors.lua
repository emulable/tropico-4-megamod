-- How high the floor of the open places is over the ground: the spots people use, the things standing in them, and a line down.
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
			for name in pairs(_G) do if type(name) == "string" and (string.find(name, "Intersect") or string.find(name, "RayCast") or string.find(name, "Walkable") or string.find(name, "Collision")) then P("global", name) end end
			local cls = g_Classes.AquaPark
			for _, n in ipairs{ "GetSpotsNearestPos", "GetSpotBeginIndex", "GetSpotEndIndex", "GetSpotRange", "GetSpotName", "GetSpotPos", "IntersectSegment", "GetEntityBBox", "GetObjectBBox" } do P("method", n, type(cls[n])) end
			local G = g_T4GFX
			for class, list in pairs(ClassBuildingsLists) do
				local bld = list[1]
				if bld and IsValid(bld) then
					local places = 0
					for _, p in ipairs(G.ground_places(G.ground_of(bld:GetEntity(), bld:GetState()), G.parts_of(bld:GetEntity(), bld:GetState()), true, 4)) do places = places + 1 end
					local d = g_Classes[class]
					local cat = d and d.category
					if cat == "Luxury Attractions" or cat == "Tourist Attractions" or cat == "Landmarks" or cat == "Entertainment" or class == "Zoo" or class == "SportsComplex" or class == "ColonialFort" or class == "Airport" then
						local base, zs = terrain.GetHeight(bld:GetPos()), {}
						local ok, err = pcall(function()
							for i = 0, 400 do
								local name = bld:GetSpotName(i)
								if not name or name == "" then break end
								local z = bld:GetSpotPos(i):z()
								if z then local k = name .. "@" .. (z - base) zs[k] = (zs[k] or 0) + 1 end
							end
						end)
						local t = {}
						for k, n in pairs(zs) do t[#t + 1] = k .. "x" .. n end
						table.sort(t)
						P(class, cat, "places", places, "spots", ok and table.concat(t, " ") or err)
						t = {}
						pcall(function() for _, a in ipairs(bld:GetAttaches() or {}) do local z = a:GetVisualPos():z() t[#t + 1] = a.class .. "@" .. tostring(z and z - base) end end)
						table.sort(t)
						P(class, "things", string.sub(table.concat(t, " "), 1, 500))
					end
				end
			end
		end,
	},
}
