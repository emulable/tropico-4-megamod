-- Steeper roads: what the two slope limits unlock, what the roads look like, and whether cars drive them.
-- The island is scanned with straight 42 m pieces (painted no-go areas ignored); for each level one piece that
-- needs the higher CLIMB limit and one that needs the higher sideways TILT limit is built with the road tool,
-- measured, photographed and driven by a test car. Nothing is saved.
local SLOPES = {}	-- (grid already measured: { 1800, 1950, 2100 })	-- climb limits tried: 30, 32.5 and 35 degrees (the game's is 30)
local TILTS = {}	-- ({ 1200, 1500, 1800, 2100, 2400 })	-- sideways limits tried: 20 to 40 degrees (the game's is 20)
-- what gets built: the worst piece a setting allows that the setting before it refuses
local BUILDS = {
	{ tag = "30-30_most_tilted", slope = 1800, tilt = 1800, was = { 1800, 1500 }, pick = "across" },
	{ tag = "30-30_biggest_climb", slope = 1800, tilt = 1800, was = { 1800, 1200 }, pick = "climb" },
	{ tag = "32-30_biggest_climb", slope = 1950, tilt = 1800, was = { 1800, 1800 }, pick = "climb" },
	{ tag = "35-30_biggest_climb", slope = 2100, tilt = 1800, was = { 1950, 1800 }, pick = "climb" },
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
local function limits(l) const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = l.slope or l[1], l.tilt or l[2] end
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
local function build_one(h, B)
	local rc = road_construction
	local list, tag = B.list or {}, B.tag
	limits(B)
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
			local dig, masked = 0, 0
			for k = 0, 14 do
				dig = Max(dig, abs(after[k][1] - before[k][1]))
				if terrain.IsForcedImpassable(after[k][4]) then masked = masked + 1 end
			end
			say("BUILT " .. tag .. " (candidate " .. i .. " of " .. #list .. "): end to end " .. c.dh .. " over " .. before.len .. " (" .. c.dh * 100 / before.len ..
				"%); steepest along " .. a0 .. "% -> " .. a1 .. "%, across " .. x0 .. "% -> " .. x1 .. "% (ground -> road); ground moved up to " .. dig ..
				"; " .. masked .. " of 15 points in no-go land")
			rc:Inactivate()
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
			local a, b = p1 + d / 8, p2 - d / 8
			local function drive()
				local car = PlaceObject("Car_01")
				car:SetPos(on_ground(a))
				car.closest_road = road
				car.road = road
				car:SetCommand("Goto", road, b)
				return car
			end
			local ok, path = pcall(function() return g_RoadTransport:GetPath(road, road, b) end)
			say("CAR " .. tag .. ": route planner " .. (ok and (path and "path found" or "NO PATH") or ("error " .. tostring(path))))
			cam(mid:SetInvalidZ() + point(perp:x() * 3600 / len, perp:y() * 3600 / len), 700, 1600)
			Sleep(1500)
			h.shot(tag .. "_side")
			cam(mid:SetInvalidZ() + point(perp:x() * 1700 / len, perp:y() * 1700 / len), 400, 700)
			Sleep(700)
			if ok and path then	-- a second car for the picture
				local car = drive()
				for k = 1, 100 do
					Sleep(50)
					if not IsValid(car) or car:GetVisualPos():Dist2D(mid) < 400 then break end
				end
				say("CAR " .. tag .. ": " .. (IsValid(car) and ("photographed " .. car:GetVisualPos():Dist2D(a) .. " from its start, height " ..
					car:GetVisualPos():z() .. ", ground " .. terrain.GetHeight(car:GetVisualPos())) or "gone before the picture"))
				h.shot(tag .. "_car")
				if IsValid(car) then
					for k = 1, 60 do Sleep(100) if not IsValid(car) then break end end
					say("CAR " .. tag .. ": " .. (IsValid(car) and "still driving 6 s later" or "arrived and was removed"))
				end
				if IsValid(car) then DoneObject(car) end
			end
			rc:Activate()
			return
		end
	end
	say("NOT BUILT " .. tag .. ": none of " .. Min(#list, 25) .. " candidates went through the tool (" .. #list .. " in the list)")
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
		local function ok(slope, tilt)
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope, tilt
			return errname((rc:GetPlaceError(obj, {}))) == "ok"
		end
		local grid = {}	-- grid[si][ti] = { n, maxclimb, over = pieces climbing more than the game's own worst }
		for si = 1, #SLOPES do
			grid[si] = {}
			for ti = 1, #TILTS do grid[si][ti] = { n = 0, climb = 0, hist = { 0, 0, 0, 0, 0 } } end
		end
		for _, B in ipairs(BUILDS) do B.list = {} end
		local land, other = 0, 0
		for y = 6000, H - 6000, 4500 do
			for x = 6000, W - 6000, 4500 do
				for di = 1, 4 do
					local d = dirs[di]
					local p1, p2 = point(x - d:x() / 2, y - d:y() / 2), point(x + d:x() / 2, y + d:y() / 2)
					obj:CreateSmoothSpline(p1, d, p2, -d)
					limits{ 1800, 1200 }
					local e = errname((rc:GetPlaceError(obj, {})))
					if e == "ok" or e == "terrain" then
						land = land + 1
						local len = p1:Dist2D(p2)
						local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
						local pct = dh * 100 / len
						local band = pct < 10 and 1 or pct < 25 and 2 or pct < 40 and 3 or pct < 55 and 4 or 5
						for si = 1, #SLOPES do
							for ti = 1, #TILTS do
								if ok(SLOPES[si], TILTS[ti]) then
									local g = grid[si][ti]
									g.n = g.n + 1
									g.climb = Max(g.climb, pct)
									g.hist[band] = g.hist[band] + 1
								end
							end
						end
						for _, B in ipairs(BUILDS) do
							if ok(B.slope, B.tilt) and not ok(B.was[1], B.was[2]) then
								local _, across = steepest(profile(p1, p2))
								B.list[#B.list + 1] = { p1 = p1, p2 = p2, dh = dh, across = across }
							end
						end
					elseif e ~= "underwater" then
						other = other + 1
					end
				end
			end
			Sleep(1)
		end
		DoneObject(obj)
		say("RESULT " .. land .. " land pieces not stopped by objects or roads (" .. other .. " are)")
		for si = 1, #SLOPES do
			for ti = 1, #TILTS do
				local g = grid[si][ti]
				say("RESULT climb limit " .. SLOPES[si] / 60 .. "." .. (SLOPES[si] % 60) / 6 .. ", sideways limit " .. TILTS[ti] / 60 .. ": allowed " .. g.n ..
					"; end-to-end climb under 10% / 10-25 / 25-40 / 40-55 / over 55: " .. table.concat(g.hist, " / ") .. "; biggest " .. g.climb .. "%")
			end
		end
		for _, B in ipairs(BUILDS) do
			if B.pick == "across" then table.sort(B.list, function(a, b) return a.across > b.across end)
			else table.sort(B.list, function(a, b) return a.dh > b.dh end) end
			say("RESULT " .. B.tag .. ": " .. #B.list .. " pieces only this setting allows")
		end
	end,
}
for _, B in ipairs(BUILDS) do
	steps[#steps + 1] = function(h) build_one(h, B) end
end
steps[#steps + 1] = function(h)
	road_construction:Inactivate()
	limits{ 1800, 1200 }
	T4RoadsApply()
	say("limits back to " .. const.RoadMaxSlopeAngle .. " / " .. const.RoadMaxTiltAngle)
end
return { scenario = "game", steps = steps }
