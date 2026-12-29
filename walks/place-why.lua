-- Why does the building tool refuse a spot? 600 random land spots are asked under the game's rule and with no slope
-- limit; every refusal is counted by its reason, and set against the map's painted no-go mask
-- (terrain.IsForcedImpassable) under the building. Saves nothing.
local function say(s) print("[UI4K] WALK: WHY " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			UIPlayer:Payment(5000000, false, "other_income")
			local W, H = terrain.GetMapSize()
			local spots = {}
			while #spots < 600 do
				local p = point(AsyncRand(W), AsyncRand(H))
				if not terrain.IsPointUnderWater(p) then spots[#spots + 1] = p end
			end
			for _, class in ipairs{ "House", "Tenement" } do
				for _, choice in ipairs{ "game", "all" } do
					T4RulesSet("ground", choice)
					construction:Activate{ class_list = { class }, player = UIPlayer }
					local why, spread, example = {}, {}, nil
					for i = 1, #spots do
						construction:UpdatePos(true, spots[i])
						local at, r = construction.pos, construction.class:GetRadius() or 1000
						local masked, impass, wet, n, low, high = 0, 0, 0, 0
						for dx = -2, 2 do for dy = -2, 2 do
							local c = at + point(dx * 500, dy * 500)
							n = n + 1
							if terrain.IsForcedImpassable(c) then masked = masked + 1 end
							if not terrain.IsPassable(c) then impass = impass + 1 end
							if terrain.IsPointUnderWater(c) then wet = wet + 1 end
							local z = terrain.GetHeight(c)
							low, high = Min(low or z, z), Max(high or z, z)
						end end
						local reason = "allowed"
						if not construction.can_place then
							reason = construction.steep_terrain and "ground" or construction.not_ocean and "ocean" or
								#construction.new_forbid_objects > 0 and ("object " .. tostring(construction.new_forbid_objects[1].class)) or
								#construction.new_road_blockers > 0 and "road" or "other"
						end
						local key = reason .. ((reason == "ground" or reason == "allowed") and (masked > 0 and ", mask under it" or impass > 0 and ", not walkable" or wet > 0 and ", water beside it" or ", clean") or "")
						why[key] = (why[key] or 0) + 1
						if reason == "ground" and masked == 0 and #spread < 12 then spread[#spread + 1] = (high - low) .. "/" .. wet .. "/" .. impass end
					end
					construction:Inactivate()
					local t = {}
					for k, n in pairs(why) do t[#t + 1] = { n, k } end
					table.sort(t, function(a, b) return a[1] > b[1] end)
					for i = 1, #t do t[i] = t[i][1] .. " " .. t[i][2] end
					say(class .. ", " .. choice .. ": " .. table.concat(t, "; "))
					if #spread > 0 then say("  refused for the ground without a mask, height difference in 20 m / wet / not walkable points: " .. table.concat(spread, ", ")) end
				end
			end
			T4RulesSet("ground", "game")
			say("END")
		end,
	},
}
