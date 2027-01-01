-- Road terrain rule, part 2: is the "terrain is unsuitable" refusal really the map's painted no-go mask
-- (terrain.IsForcedImpassable)? And can a script clear that mask along a road, the way the game's own map editor
-- does when terrain is edited (editor.HeightOperationClearsForcedPassability)? Nothing is saved.
local function say(s) print("[UI4K] TEST: " .. s) end
local shift, pick = false, false
local function masked(p1, p2)	-- any painted no-go cell under a 12 m wide strip from p1 to p2?
	local d = p2 - p1
	local len = d:Len2D()
	local side = SetLen(point(-d:y(), d:x()), 600)
	for s = 0, len, 100 do
		local c = p1 + SetLen(d, s)
		if terrain.IsForcedImpassable(c) or terrain.IsForcedImpassable(c + side) or terrain.IsForcedImpassable(c - side) then return true end
	end
	return false
end
return {
	scenario = "game",
	steps = {
		function(h)
			say("tile sizes: pass " .. tostring(terrain.PassTileSize()) .. ", height " .. tostring(terrain.HeightTileSize()) .. ", road " ..
				tostring(terrain.RoadTileSize()) .. ", type " .. tostring(terrain.TypeTileSize()) .. "; editor switch now " ..
				tostring(editor.HeightOperationClearsForcedPassability))
			local slope0, tilt0 = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4000, 0), point(0, 4000), point(2828, 2828), point(2828, -2828) }
			local tab = {}
			local function add(k) tab[k] = (tab[k] or 0) + 1 end
			local palace = GetObjects{ class = "Palace" }[1]
			local home = palace and palace:GetPos():SetInvalidZ() or point(W / 2, H / 2)
			local land, land_masked, land_impass = 0, 0, 0
			for y = 6000, H - 6000, 4500 do
				for x = 6000, W - 6000, 4500 do
					local c = point(x, y)
					if not terrain.IsPointUnderWater(c) then
						land = land + 1
						if terrain.IsForcedImpassable(c) then land_masked = land_masked + 1 end
						if not terrain.IsPassable(c) then land_impass = land_impass + 1 end
					end
					for di = 1, 4 do
						local d = dirs[di]
						local p1 = point(x - d:x() / 2, y - d:y() / 2)
						local p2 = point(x + d:x() / 2, y + d:y() / 2)
						obj:CreateSmoothSpline(p1, d, p2, -d)
						const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = 5400, 5400
						local free = RoadSmoothTerrain(obj, "test") or "ok"
						const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
						local stock = RoadSmoothTerrain(obj, "test") or "ok"
						if stock == "ok" or stock == "SteepTerrain" then
							local m = masked(p1, p2)
							add("stock limits: " .. (stock == "ok" and "allowed" or "refused") .. ", mask " .. (m and "under it" or "not under it"))
							add("no angle limits: " .. (free == "ok" and "allowed" or "refused") .. ", mask " .. (m and "under it" or "not under it"))
							local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
							if stock == "SteepTerrain" and m and dh < 500 then
								local dist = c:Dist2D(home)
								if not pick or dist < pick.dist then pick = { p1 = p1, p2 = p2, dist = dist, dh = dh } end
							end
						end
					end
				end
				Sleep(1)
			end
			DoneObject(obj)
			say("land points " .. land .. ", of them painted no-go " .. land_masked .. ", not walkable " .. land_impass)
			local keys = {}
			for k in pairs(tab) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do say("RESULT " .. k .. ": " .. tab[k]) end
		end,
		function(h)
			if not pick then say("no piece to try") return end
			local p1, p2 = pick.p1, pick.p2
			local d = p2 - p1
			local mid = p1 + SetLen(d, 2000)
			local mid3 = mid:SetZ(terrain.GetHeight(mid))
			say("trial piece (" .. p1:x() .. "," .. p1:y() .. ") to (" .. p2:x() .. "," .. p2:y() .. "), climbs " .. pick.dh .. " over 4000, " ..
				pick.dist .. " from the palace")
			cameraRTS.SetCamera(mid3 + point(5200, 5200, 5200), mid3)
			Sleep(2500)
			h.shot("mask_before")
			local function state(label)
				local s = ""
				for off = 0, 4000, 500 do
					local c = p1 + SetLen(d, off)
					s = s .. (terrain.IsForcedImpassable(c) and "X" or ".") .. (terrain.IsPassable(c) and "p" or "-") .. " "
				end
				say(label .. ": no-go mask (X) and walkable (p) every 5 m along the piece: " .. s)
			end
			state("before")
			-- how far does one height edit clear the mask? Edit at a point well off the piece first.
			local side = SetLen(point(-d:y(), d:x()), 1)
			local function reach(label, c)
				local s = ""
				for off = 0, 1500, 150 do
					local q = c + SetLen(side, Max(off, 1))
					s = s .. (terrain.IsForcedImpassable(off == 0 and c or q) and "X" or ".")
				end
				say(label .. ", mask at 0, 1.5, 3 ... 15 m from the edit: " .. s)
			end
			local saved = editor.HeightOperationClearsForcedPassability
			local probe = p1 + SetLen(d, 2000) + SetLen(side, 2500)
			local hz = terrain.GetHeight(probe)
			reach("switch " .. tostring(saved) .. ", before any edit", probe)
			terrain.ChangeHeightCircle(probe, 100, 100, 0)
			reach("switch " .. tostring(saved) .. ", after a zero height change of radius 1 m", probe)
			editor.HeightOperationClearsForcedPassability = 1
			terrain.ChangeHeightCircle(probe, 100, 100, 0)
			say("height at the edit before " .. hz .. ", after " .. terrain.GetHeight(probe))
			reach("switch 1, after a zero height change of radius 1 m", probe)
			terrain.ChangeHeightCircle(probe, 600, 600, 0)
			reach("switch 1, after a zero height change of radius 6 m", probe)
			-- now along the piece itself: small edits every 3 m, on the centre line and both edges
			local n = 0
			for off = 0, 4000, 300 do
				for lat = -900, 900, 300 do
					local c = p1 + SetLen(d, Max(off, 1))
					if lat ~= 0 then c = c + SetLen(side, lat) end
					terrain.ChangeHeightCircle(c, 100, 100, 0)
					n = n + 1
				end
			end
			editor.HeightOperationClearsForcedPassability = saved
			say(n .. " small edits made along the piece; switch back to " .. tostring(editor.HeightOperationClearsForcedPassability))
			state("after")
			h.shot("mask_after_edits")
			-- the engine's own test again, stock limits
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			obj:CreateSmoothSpline(p1, d, p2, -d)
			say("engine test after clearing, stock limits: " .. tostring(RoadSmoothTerrain(obj, "test") or "ok"))
			DoneObject(obj)
			-- and through the real road tool
			local rc = road_construction
			local real = terminal.IsKeyPressed
			terminal.IsKeyPressed = function(...)
				if (...) == const.vkShift then return shift end
				return real(...)
			end
			shift = true
			rc:Activate()
			rc:UpdatePos(true, p1)
			say("road tool, start point: " .. tostring(rc.road_error))
			if not rc.road_error then
				rc:PlaceAction()
				rc:UpdatePos(true, p2)
				say("road tool, whole piece: " .. tostring(rc.road_error))
				Sleep(600)
				h.shot("mask_preview")
				if not rc.road_error then
					rc:PlaceAction()
					say("built; roads now " .. #GetObjects{ classes = "RoadSpline", flags = const.efRoad })
				end
				if #rc.cursor_objects > 0 then rc:Cancel() end
			end
			rc:Inactivate()
			terminal.IsKeyPressed = real
			state("after building")
			Sleep(2500)
			h.shot("mask_built")
			cameraRTS.SetCamera(mid3 + point(-3000, 6000, 2600), mid3)
			Sleep(2000)
			h.shot("mask_built_low")
		end,
	},
}
