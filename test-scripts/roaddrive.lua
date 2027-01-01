-- Do cars use a road built through painted no-go land? Two joined 42 m pieces are built with the road tool where
-- the stock rule refuses both (so the joint between them is in no-go land too), then a car is put on the first
-- piece and sent to the far end of the second. Nothing is saved.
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
local routes, built = {}, false
local function piece(rc, a, b)	-- one drag with the tool, a to b; returns nil or what stopped it
	rc:UpdatePos(true, a)
	if rc.road_error then return "start: " .. errname(rc.road_error) end
	if rc.snap_pos:Dist2D(a) > 300 then return "start moved by " .. rc.snap_pos:Dist2D(a) end
	rc:PlaceAction()
	if #rc.cursor_objects == 0 then return "no drag started" end
	rc:UpdatePos(true, b)
	local e = rc.road_error and errname(rc.road_error) or (rc.snap_pos:Dist2D(b) > 300 and ("end moved by " .. rc.snap_pos:Dist2D(b)))
	if e then rc:Cancel() return "end: " .. e end
	local n = #roads()
	rc:PlaceAction()
	if #rc.cursor_objects > 0 then rc:Cancel() end
	if #roads() <= n then return "nothing was built" end
end
return {
	scenario = "game",
	steps = {
		function(h)
			local T = rawget(_G, "g_T4ROADS")
			say("mod: " .. (T and ("exe switch " .. tostring(T.patched) .. ", ignore mask " .. tostring(T.ignore_mask)) or "not loaded") ..
				"; const.RoadWidth " .. tostring(const.RoadWidth))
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
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
			local palace = GetObjects{ class = "Palace" }[1]
			local home = palace and palace:GetPos():SetInvalidZ() or point(W / 2, H / 2)
			local function check(a, b, width)
				obj:CreateSmoothSpline(a, b - a, b, a - b)
				const.RoadWidth = width
				return errname((rc:GetPlaceError(obj, {})))
			end
			for y = 9000, H - 9000, 3000 do
				for x = 9000, W - 9000, 3000 do
					local p2 = point(x, y)
					if terrain.IsForcedImpassable(p2) then
						for di = 1, 4 do
							local p1, p3 = p2 - dirs[di], p2 + dirs[di]
							if terrain.IsForcedImpassable(p1) and terrain.IsForcedImpassable(p3)
								and check(p1, p2, 401) == "ok" and check(p2, p3, 401) == "ok"
								and check(p1, p2, 400) == "terrain" and check(p2, p3, 400) == "terrain" then
								routes[#routes + 1] = { p1 = p1, p2 = p2, p3 = p3, dist = p2:Dist2D(home) }
							end
						end
					end
				end
				Sleep(1)
			end
			const.RoadWidth = 401
			DoneObject(obj)
			table.sort(routes, function(a, b) return a.dist < b.dist end)
			say(#routes .. " two-piece routes found that lie in no-go land and that only the switch allows")
		end,
		function(h)
			local rc = road_construction
			for i = 1, Min(#routes, 40) do
				local r = routes[i]
				local before = roads()
				local e = piece(rc, r.p1, r.p2)
				if e then
					say("route " .. i .. ": first piece not built (" .. e .. ")")
				else
					e = piece(rc, r.p2, r.p3)
					if e then
						say("route " .. i .. ": first piece built, second not (" .. e .. ")")
					else
						local old = {}
						for _, o in ipairs(before) do old[o] = true end
						local new = {}
						for _, o in ipairs(roads()) do if not old[o] then new[#new + 1] = o end end
						say("route " .. i .. " built: (" .. r.p1:x() .. "," .. r.p1:y() .. ") - (" .. r.p2:x() .. "," .. r.p2:y() .. ") - (" .. r.p3:x() .. "," ..
							r.p3:y() .. "), heights " .. terrain.GetHeight(r.p1) .. " / " .. terrain.GetHeight(r.p2) .. " / " .. terrain.GetHeight(r.p3) ..
							"; new road pieces " .. #new .. "; " .. r.dist / 100 .. " m from the palace")
						built = { r = r, new = new }
						break
					end
				end
			end
			rc:Inactivate()
			if not built then say("no route could be built") return end
			local r = built.r
			cameraRTS.SetCamera(on_ground(r.p2) + point(5200, 5200, 5600), on_ground(r.p2))
			Sleep(3000)
			h.shot("route")
			pcall(function()
				for _, o in ipairs(GetObjects{ classes = "Road_End,Road_X,Road_T,Road_G" }) do
					if o:GetPos():Dist2D(r.p2) < 6000 then
						say("junction object " .. o.class .. " at (" .. o:GetPos():x() .. "," .. o:GetPos():y() .. ")")
					end
				end
			end)
			say("no-go mask after building, at start / joint / end: " .. tostring(terrain.IsForcedImpassable(r.p1)) .. " / " ..
				tostring(terrain.IsForcedImpassable(r.p2)) .. " / " .. tostring(terrain.IsForcedImpassable(r.p3)) ..
				"; walkable at the joint: " .. tostring(terrain.IsPassable(r.p2)))
		end,
		function(h)
			if not built then return end
			local r = built.r
			local function nearest(p)	-- the built piece whose spline passes nearest p
				local best, bd
				for _, o in ipairs(built.new) do
					local sp = o.RoadSpline
					if sp then
						for k = 0, 10 do
							local q = BS3_GetSplinePos and BS3_GetSplinePos(sp, k * 100, 1000)
							local d = q and q:Dist2D(p)
							if d and (not bd or d < bd) then best, bd = o, d end
						end
					end
				end
				return best, bd
			end
			local a = r.p1 + (r.p2 - r.p1) / 6	-- 7 m in from each end
			local b = r.p3 + (r.p2 - r.p3) / 6
			local ra, da = nearest(a)
			local rb, db = nearest(b)
			if not ra or not rb then
				ra, rb = built.new[1], built.new[#built.new]
				say("could not read the splines; using the first and last new piece")
			else
				say("start piece " .. tostring(da) .. " from the start point, end piece " .. tostring(db) .. " from the end point, " ..
					(ra == rb and "the SAME piece" or "two different pieces"))
			end
			local ok, path = pcall(function() return g_RoadTransport:GetPath(ra, rb, b) end)
			say("route planner: " .. (ok and (path and "path found" or "NO PATH") or ("error " .. tostring(path))))
			local car = PlaceObject("Car_01")
			car:SetPos(on_ground(a))
			car.closest_road = ra
			car.road = ra	-- as for a car already on that piece (Goto reads the route's lane only when the piece changes)
			car:SetCommand("Goto", rb, b)
			local t0, last, far, shot = GameTime(), a, 0, false
			for i = 1, 80 do
				Sleep(500)
				if not IsValid(car) then break end
				last = car:GetVisualPos()
				far = Max(far, last:Dist2D(a))
				if not shot and last:Dist2D(r.p2) < 900 then
					shot = true
					h.shot("car_at_joint")
				end
				if i % 4 == 0 then say("car at (" .. last:x() .. "," .. last:y() .. "," .. last:z() .. "), ground " .. terrain.GetHeight(last) ..
					", " .. last:Dist2D(b) .. " from its goal") end
			end
			say("car " .. (IsValid(car) and "STILL ON THE ROAD after 40 s" or "finished and was removed") .. ": game time " .. (GameTime() - t0) ..
				" ms, got " .. far .. " from its start, last seen " .. last:Dist2D(b) .. " from its goal (route length " .. a:Dist2D(b) .. ")")
			if IsValid(car) then DoneObject(car) end
			T4RoadsApply()
		end,
	},
}
