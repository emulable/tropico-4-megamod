-- Steeper roads: what the two slope limits unlock, what the roads look like, and whether cars drive them.
-- The island is scanned with straight 42 m pieces (painted no-go areas ignored); for each level one piece that
-- needs the higher CLIMB limit and one that needs the higher sideways TILT limit is built with the road tool,
-- measured, photographed and driven by a test car. Nothing is saved.
local RUN = { 1, 2, 3 }	-- which levels this run builds (a second file runs the rest)
local LEVELS = {
	{ name = "30-20", slope = 1800, tilt = 1200 },	-- the game's own limits
	{ name = "35-25", slope = 2100, tilt = 1500 },
	{ name = "40-30", slope = 2400, tilt = 1800 },
	{ name = "45-45", slope = 2700, tilt = 2700 },
	{ name = "60-60", slope = 3600, tilt = 3600 },
}
local function say(s) print("[UI4K] TEST: " .. s) end
local ERR = { ["11289"] = "junction too near", ["11290"] = "blocked by road", ["11291"] = "too short", ["11292"] = "too sharp",
	["11288"] = "objects in the way", ["11293"] = "outside map", ["11294"] = "underwater", ["11286"] = "terrain", ["15097"] = "no money" }
local function errname(e)
	if not e then return "ok" end
	return ERR[string.match(tostring(e), "%[%[(%d+)%]") or ""] or tostring(e)
end
local function roads()
	local t = {}
	for _, r in ipairs(GetObjects{ classes = "RoadSpline", flags = const.efRoad }) do
		if r:GetFlags(const.gofPermanent) ~= 0 then t[#t + 1] = r end
	end
	return t
end
local function on_ground(p) return p:SetZ(terrain.GetHeight(p)) end
local function limits(l) const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = l.slope, l.tilt end
local function piece(rc, a, b)	-- one drag with the tool, a to b; returns nil or what stopped it
	rc:UpdatePos(true, a)
	if rc.road_error then return "start: " .. errname(rc.road_error) end
	if rc.snap_pos:Dist2D(a) > 300 then return "start moved" end
	rc:PlaceAction()
	if #rc.cursor_objects == 0 then return "no drag started" end
	rc:UpdatePos(true, b)
	local e = rc.road_error and errname(rc.road_error) or (rc.snap_pos:Dist2D(b) > 300 and "end moved")
	if e then rc:Cancel() return "end: " .. e end
	local n = #roads()
	rc:PlaceAction()
	if #rc.cursor_objects > 0 then rc:Cancel() end
	if #roads() <= n then return "nothing was built" end
end
-- heights on the centre line and 5 m to each side, at 15 stations
local function profile(p1, p2)
	local d, len = p2 - p1, p1:Dist2D(p2)
	local side = point(-d:y() * 500 / len, d:x() * 500 / len)
	local t = { len = len }
	for i = 0, 14 do
		local c = p1 + point(d:x() * i / 14, d:y() * i / 14)
		t[i] = { terrain.GetHeight(c), terrain.GetHeight(c + side), terrain.GetHeight(c - side), c }
	end
	return t
end
local function steepest(t)	-- percent: along the centre line between stations, and across (10 m apart)
	local along, across = 0, 0
	for i = 0, 14 do
		if i < 14 then along = Max(along, abs(t[i + 1][1] - t[i][1]) * 100 * 14 / t.len) end
		across = Max(across, abs(t[i][2] - t[i][3]) / 10)
	end
	return along, across
end
local cand = {}	-- cand[level][kind] = list
local function build_one(h, li, kind)
	local rc = road_construction
	local L = LEVELS[li]
	local list = cand[li] and cand[li][kind] or {}
	local tag = L.name .. "_" .. kind
	limits(L)
	for i = 1, Min(#list, 25) do
		local c = list[i]
		local before = profile(c.p1, c.p2)
		local old = {}
		for _, o in ipairs(roads()) do old[o] = true end
		local e = piece(rc, c.p1, c.p2)
		if not e then
			local road
			for _, o in ipairs(roads()) do if not old[o] then road = o end end
			local after = profile(c.p1, c.p2)
			local a0, x0 = steepest(before)
			local a1, x1 = steepest(after)
			local dig, masked, walk = 0, 0, 0
			for k = 0, 14 do
				dig = Max(dig, abs(after[k][1] - before[k][1]))
				if terrain.IsForcedImpassable(after[k][4]) then masked = masked + 1 end
				if terrain.IsPassable(after[k][4]) then walk = walk + 1 end
			end
			say("BUILT " .. tag .. ": end to end " .. c.dh .. " over " .. before.len .. " (" .. c.dh * 100 / before.len .. "%); steepest along " ..
				a0 .. "% -> " .. a1 .. "%, across " .. x0 .. "% -> " .. x1 .. "% (ground -> road); ground moved up to " .. dig ..
				"; of 15 points " .. masked .. " in no-go land, " .. walk .. " walkable")
			rc:Inactivate()
			-- pictures: from the lower side, from below the low end, and close with a car on it
			local p1, p2 = c.p1, c.p2
			if terrain.GetHeight(p1) > terrain.GetHeight(p2) then p1, p2 = p2, p1 end	-- p1 is the low end
			local d, len = p2 - p1, p1:Dist2D(p2)
			local mid = on_ground(p1 + d / 2)
			local perp = point(-d:y(), d:x())
			if terrain.GetHeight(mid + perp / 2) > terrain.GetHeight(mid - perp / 2) then perp = point(0, 0) - perp end	-- the downhill side
			local function cam(pos2, up, least)
				local z = Max(terrain.GetHeight(pos2) + up, mid:z() + least)
				cameraRTS.SetCamera(pos2:SetZ(z), mid)
			end
			cam(mid:SetInvalidZ() + point(perp:x() * 3600 / len, perp:y() * 3600 / len), 700, 1600)
			Sleep(1500)
			h.shot(tag .. "_side")
			cam(p1 - point(d:x() * 2600 / len, d:y() * 2600 / len), 600, -200)
			Sleep(1500)
			h.shot(tag .. "_from_below")
			cam(mid:SetInvalidZ() + point(perp:x() * 1700 / len, perp:y() * 1700 / len), 400, 700)
			local a, b = p1 + d / 8, p2 - d / 8
			local ok, path = pcall(function() return g_RoadTransport:GetPath(road, road, b) end)
			if not (ok and path) then
				say("CAR " .. tag .. ": route planner " .. (ok and "found no path" or ("error " .. tostring(path))))
			else
				local car = PlaceObject("Car_01")
				car:SetPos(on_ground(a))
				car.closest_road = road
				car.road = road
				car:SetCommand("Goto", road, b)
				local t0, last, far, shot = GameTime(), a, 0, false
				for k = 1, 150 do
					Sleep(100)
					if not IsValid(car) then break end
					last = car:GetVisualPos()
					far = Max(far, last:Dist2D(a))
					if not shot and last:Dist2D(mid) < 500 then
						shot = true
						say("CAR " .. tag .. " at the middle: height " .. last:z() .. ", ground " .. terrain.GetHeight(last))
						h.shot(tag .. "_car")
					end
				end
				local t = GameTime() - t0
				say("CAR " .. tag .. ": " .. (IsValid(car) and "STILL ON THE ROAD after 15 s" or "arrived and was removed") .. ", " .. far .. " of " .. a:Dist2D(b) ..
					" driven in " .. t .. " ms (" .. (t > 0 and far * 1000 / t or 0) .. " per second), uphill")
				if IsValid(car) then DoneObject(car) end
			end
			rc:Activate()
			return
		end
	end
	say("NOT BUILT " .. tag .. ": none of " .. Min(#list, 25) .. " candidates went through the tool")
end
local steps = {
	function(h)
		local rc = road_construction
		local real = terminal.IsKeyPressed
		terminal.IsKeyPressed = function(...)
			if (...) == const.vkShift then return true end	-- free placement
			return real(...)
		end
		rc:Activate()
		local update = rc.UpdatePos	-- the tool follows the real mouse pointer on its own: only the test's calls count
		rc.UpdatePos = function(self, force, newpos)
			if newpos then return update(self, force, newpos) end
		end
		const.RoadWidth = 401
		local obj = PlaceObject("RoadSpline")
		obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
		local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
		local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
		local count = {}
		local function add(k) count[k] = (count[k] or 0) + 1 end
		local function ok(slope, tilt)
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope, tilt
			return errname((rc:GetPlaceError(obj, {}))) == "ok"
		end
		for i = 1, #LEVELS do cand[i] = { climb = {}, tilt = {}, both = {} } end
		for y = 6000, H - 6000, 4500 do
			for x = 6000, W - 6000, 4500 do
				for di = 1, 4 do
					local d = dirs[di]
					local p1, p2 = point(x - d:x() / 2, y - d:y() / 2), point(x + d:x() / 2, y + d:y() / 2)
					obj:CreateSmoothSpline(p1, d, p2, -d)
					limits(LEVELS[1])
					local e = errname((rc:GetPlaceError(obj, {})))
					if e == "ok" or e == "terrain" then
						local need
						for i = 1, #LEVELS do
							if ok(LEVELS[i].slope, LEVELS[i].tilt) then need = i break end
						end
						add(need and ("allowed from level " .. need .. " (" .. LEVELS[need].name .. ")") or "refused at every level")
						if need then
							local kind = "climb"
							if need > 1 then
								kind = ok(LEVELS[need].slope, 1200) and "climb" or ok(1800, LEVELS[need].tilt) and "tilt" or "both"
								add("level " .. need .. " needed for " .. kind)
							end
							local list = cand[need][kind]
							list[#list + 1] = { p1 = p1, p2 = p2, dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2)) }
						end
					elseif e ~= "underwater" then
						add("stopped by something else (" .. e .. ")")
					end
				end
			end
			Sleep(1)
		end
		DoneObject(obj)
		local keys = {}
		for k in pairs(count) do keys[#keys + 1] = k end
		table.sort(keys)
		for _, k in ipairs(keys) do say("RESULT " .. k .. ": " .. count[k]) end
		for i = 1, #LEVELS do
			table.sort(cand[i].climb, function(a, b) return a.dh > b.dh end)	-- the biggest climbs first
			table.sort(cand[i].tilt, function(a, b) return a.dh < b.dh end)	-- the most level side-hill pieces first
			table.sort(cand[i].both, function(a, b) return a.dh > b.dh end)
		end
	end,
}
for _, li in ipairs(RUN) do
	steps[#steps + 1] = function(h) build_one(h, li, "climb") end
	if li > 1 then steps[#steps + 1] = function(h) build_one(h, li, "tilt") end end
end
steps[#steps + 1] = function(h)
	road_construction:Inactivate()
	limits(LEVELS[1])
	T4RoadsApply()
	say("limits back to " .. const.RoadMaxSlopeAngle .. " / " .. const.RoadMaxTiltAngle)
end
return { scenario = "game", steps = steps }
