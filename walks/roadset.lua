-- The road mod's own settings, end to end: with each setting applied through T4RoadsApply (no test overrides),
-- how many of the straight 42 m test pieces does the road tool accept? Nothing is built or saved.
local function say(s) print("[UI4K] WALK: " .. s) end
return {
	scenario = "game",
	steps = {
		function(h)
			local G = g_T4ROADS
			local rc = road_construction
			rc:Activate()
			say("as installed: ignore_mask " .. tostring(G.ignore_mask) .. ", side_slope " .. tostring(G.side_slope) .. ", exe switch " .. tostring(G.patched) ..
				"; after picking up the tool: RoadWidth " .. const.RoadWidth .. ", climb limit " .. const.RoadMaxSlopeAngle .. ", sideways limit " .. const.RoadMaxTiltAngle)
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
			local function count()
				local n = 0
				for y = 6000, H - 6000, 4500 do
					for x = 6000, W - 6000, 4500 do
						for di = 1, 4 do
							local d = dirs[di]
							obj:CreateSmoothSpline(point(x - d:x() / 2, y - d:y() / 2), d, point(x + d:x() / 2, y + d:y() / 2), -d)
							if not rc:GetPlaceError(obj, {}) then n = n + 1 end
						end
					end
					Sleep(1)
				end
				return n
			end
			local keep_mask, keep_slope = G.ignore_mask, G.side_slope
			for _, s in ipairs{ { true, 1 }, { true, 0 }, { true, 2 }, { false, 1 }, { false, 0 } } do
				G.ignore_mask, G.side_slope = s[1], s[2]
				T4RoadsApply()
				say("RESULT ignore_mask " .. tostring(s[1]) .. ", side_slope " .. s[2] .. " (RoadWidth " .. const.RoadWidth .. ", sideways limit " ..
					const.RoadMaxTiltAngle / 60 .. " degrees): tool accepts " .. count() .. " pieces")
			end
			G.ignore_mask, G.side_slope = keep_mask, keep_slope
			T4RoadsApply()
			DoneObject(obj)
			rc:Inactivate()
			say("settings back as installed: RoadWidth " .. const.RoadWidth .. ", sideways limit " .. const.RoadMaxTiltAngle)
		end,
	},
}
