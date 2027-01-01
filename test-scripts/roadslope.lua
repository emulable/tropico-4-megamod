-- Road terrain rule: the engine refuses a road when it climbs more than const.RoadMaxSlopeAngle or leans sideways
-- more than const.RoadMaxTiltAngle (both in minutes of arc; no game script sets them, the program's defaults apply).
-- Part 1 asks the engine's own test about straight 40 m road pieces all over the island under several limits.
-- Part 2 builds one piece that the stock limits refuse, with looser limits, and takes pictures. Nothing is saved.
local function say(s) print("[UI4K] TEST: " .. s) end
local SETTINGS = { { 1800, 1200 }, { 2400, 1200 }, { 1800, 1800 }, { 2400, 1800 }, { 2700, 2400 }, { 3600, 3000 }, { 5400, 5400 } }
local shift = false
local best = false
return {
	scenario = "game",
	steps = {
		function(h)
			local slope0, tilt0 = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
			say("stock limits: climb " .. tostring(slope0) .. ", sideways tilt " .. tostring(tilt0) .. " (minutes of arc); smooth step " ..
				tostring(const.RoadSmoothStep) .. ", blur radius " .. tostring(const.RoadBlurRadius) .. "; buildings: max height difference " ..
				tostring(const.PlaceMaxHeightDiversion))
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4000, 0), point(0, 4000), point(2828, 2828), point(2828, -2828) }
			local counts, climb = {}, {}
			for si = 1, #SETTINGS do counts[si] = { ok = 0, SteepTerrain = 0, Underwater = 0, OutsideMap = 0 } end
			local t0, n = RealTime(), 0
			for y = 6000, H - 6000, 4500 do
				for x = 6000, W - 6000, 4500 do
					for di = 1, 4 do
						local d = dirs[di]
						local p1 = point(x - d:x() / 2, y - d:y() / 2)
						local p2 = point(x + d:x() / 2, y + d:y() / 2)
						obj:CreateSmoothSpline(p1, d, p2, -d)
						local first
						for si = 1, #SETTINGS do
							const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = SETTINGS[si][1], SETTINGS[si][2]
							local err = RoadSmoothTerrain(obj, "test") or "ok"
							counts[si][err] = (counts[si][err] or 0) + 1
							if si == 1 then first = err end
							if si == 5 and first == "SteepTerrain" and err == "ok" then
								local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
								if not best or dh > best.dh then best = { p1 = p1, p2 = p2, dh = dh } end
							end
						end
						if first == "SteepTerrain" then -- how much does the refused piece really climb, end to end?
							local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
							local b = dh < 705 and "under 10 deg" or dh < 1456 and "10-20 deg" or dh < 2309 and "20-30 deg" or "over 30 deg"
							climb[b] = (climb[b] or 0) + 1
						end
						n = n + 1
					end
				end
				Sleep(1)
			end
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
			DoneObject(obj)
			say(n .. " road pieces tested in " .. (RealTime() - t0) .. " ms")
			for si = 1, #SETTINGS do
				local c = counts[si]
				local land = c.ok + c.SteepTerrain
				say("RESULT climb limit " .. SETTINGS[si][1] / 60 .. " deg, tilt limit " .. SETTINGS[si][2] / 60 .. " deg: on land " .. land ..
					", allowed " .. c.ok .. ", refused as too steep " .. c.SteepTerrain .. " (" .. (land > 0 and c.SteepTerrain * 100 / land or 0) ..
					"%); underwater " .. c.Underwater .. ", outside map " .. c.OutsideMap)
			end
			local line = ""
			for _, b in ipairs{ "under 10 deg", "10-20 deg", "20-30 deg", "over 30 deg" } do line = line .. b .. ": " .. (climb[b] or 0) .. "; " end
			say("RESULT end-to-end climb of the pieces the stock limits refuse: " .. line)
			say("limits back to " .. tostring(const.RoadMaxSlopeAngle) .. " / " .. tostring(const.RoadMaxTiltAngle))
		end,
		function(h)
			if not best then say("no piece found that only the looser limits allow") return end
			local rc = road_construction
			local real = terminal.IsKeyPressed
			terminal.IsKeyPressed = function(...)
				if (...) == const.vkShift then return shift end
				return real(...)
			end
			local slope0, tilt0 = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
			local mid = point((best.p1:x() + best.p2:x()) / 2, (best.p1:y() + best.p2:y()) / 2)
			mid = mid:SetZ(terrain.GetHeight(mid))
			say("showcase piece: (" .. best.p1:x() .. "," .. best.p1:y() .. ") to (" .. best.p2:x() .. "," .. best.p2:y() .. "), climbs " .. best.dh .. " over 4000")
			cameraRTS.SetCamera(mid + point(5200, 5200, 5200), mid)
			Sleep(2500)
			h.shot("hill_before")
			shift = true
			rc:Activate()
			-- with the stock limits, through the real tool
			rc:UpdatePos(true, best.p1)
			say("stock limits, start point: " .. tostring(rc.road_error))
			if not rc.road_error then
				rc:PlaceAction()
				rc:UpdatePos(true, best.p2)
				say("stock limits, whole piece: " .. tostring(rc.road_error))
				Sleep(600)
				h.shot("hill_stock_preview")
				if #rc.cursor_objects > 0 then rc:Cancel() end
			end
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = 2700, 2400
			rc:UpdatePos(true, best.p1)
			say("looser limits, start point: " .. tostring(rc.road_error))
			if not rc.road_error then
				rc:PlaceAction()
				rc:UpdatePos(true, best.p2)
				say("looser limits, whole piece: " .. tostring(rc.road_error))
				Sleep(600)
				h.shot("hill_loose_preview")
				if not rc.road_error then
					rc:PlaceAction()
					say("built; roads now " .. #GetObjects{ classes = "RoadSpline", flags = const.efRoad })
				end
				if #rc.cursor_objects > 0 then rc:Cancel() end
			end
			rc:Inactivate()
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
			terminal.IsKeyPressed = real
			Sleep(2500)
			h.shot("hill_built")
			cameraRTS.SetCamera(mid + point(-3000, 6000, 2600), mid)
			Sleep(2000)
			h.shot("hill_built_low")
		end,
	},
}
