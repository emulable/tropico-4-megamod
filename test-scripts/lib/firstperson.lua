-- First person: the road at the feet, how steady the view is on foot and in a car, and where the player can walk. The keys are
-- pressed from script. Saves nothing.
return function(part) return {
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
			local G, held = g_T4WALK, {}
			terminal.IsKeyPressed = function(code) return held[code] or false end
			terminal.desktop.inactive = false
			SetActiveSpeedIdx(2)
			local function over(pos)
				local z = terrain.GetHeight(pos)
				cameraRTS.SetCamera(point(pos:x() + 3000, pos:y() + 3000, z + 4000), point(pos:x(), pos:y(), z), 0)
				G.click = pos
				Sleep(300)
			end
			local function start(pos, who)
				over(pos)
				local done = G.begin(who)
				for i = 1, 60 do if G.state and G.state.phase == "on" then break end Sleep(100) end
				return done and G.state and G.state.phase == "on"
			end
			local function stop()
				if not G.state then return end
				G.leave()
				for i = 1, 60 do if not G.state then break end Sleep(100) end
				Sleep(300)
			end
			-- how steady: the largest change of speed from one frame to the next, in hundredths of a centimeter per frame squared, and turns
			local function steady(name, time)
				local S, t0, n, jerk, most, nod, last, v, yaw, spin, turn, was = G.state, RealTime(), 0, 0, 0, 0
				while S and G.state == S and RealTime() - t0 < time do
					local x, y, z, w = S.x, S.y, S.z, S.cam_fine
					local gone = S.now - (was or S.now)
					if last and gone > 0 then
						local d = { (x - last[1]) * 1000 / 64 / gone, (y - last[2]) * 1000 / 64 / gone, (z - last[3]) * 1000 / 64 / gone }
						if v then
							local a = abs(d[1] - v[1]) + abs(d[2] - v[2])
							jerk, most, nod = jerk + a, Max(most, a), Max(nod, abs(d[3] - v[3]))
							n = n + 1
						end
						v = d
						local s = w - yaw
						if abs(s) < 1000000 then turn = Max(turn or 0, abs(s) * 1000 / 64 / gone / 60) end
					end
					last, yaw, was = { x, y, z }, w, S.now
					WaitNextFrame()
				end
				P("steady", name, "frames", n, "change of speed from frame to frame: average", n > 0 and jerk / n, "most", most, "up and down most", nod, "(cm a second)", "place", S and S.place, "turning at most", turn or 0, "degrees a second", "errors", G.errors)
			end
			if part == 1 then
			-- 1. the ground at the feet, on a road
			local road = GetObjects{ classes = "Road_X", area = "realm" }[1] or GetObjects{ classes = "RoadSpline", area = "realm" }[1]
			P("road", road and road.class, "started", start(road:GetPos()))
			if G.state then
				for _, pitch in ipairs{ -8, -35, -60 } do G.state.pitch = pitch * 60 * 64 Sleep(500) h.shot("road_down_" .. -pitch) end
				G.state.pitch = -5 * 60 * 64
				held[38] = true
				Sleep(500) steady("the player walking", 4000)
				held[16] = true
				Sleep(500) steady("the player running", 3000)
				held[38], held[16] = nil, nil
			end
			stop()
			P("back in the city: mode", UserActions.GetMode(), "camera", cameraRTS.IsActive(), "errors", G.errors, G.last_error)
			-- 2. a person on foot, one in a car
			local foot, car
			for _, c in ipairs(GetObjects{ classes = "Citizen", area = "realm" }) do
				if not foot and c:GetPos() ~= InvalidPos() and not IsValid(c.car) and not IsValid(c.holder) and string.find(tostring(c.command), "^Go") and c.command ~= "GoWork" then
					local at = c:GetPos() Sleep(30)
					if c:GetPos() ~= at and not IsValid(c.car) and c:GetPos() ~= InvalidPos() then foot = c end
				end
				if not car and IsValid(c.car) and c.car:GetPos() ~= InvalidPos() and c.car.closest_road then car = c end
			end
			for _, one in ipairs{ { "on foot", foot }, { "in a car", car } } do
				if one[2] then
					P(one[1], one[2].class, one[2].command, "started", start(one[2]:GetPos() ~= InvalidPos() and one[2]:GetPos() or one[2].car:GetPos(), one[2]))
					if G.state then Sleep(1500) h.shot("person_" .. string.gsub(one[1], " ", "_")) steady("a person " .. one[1], 9000) end
					stop()
				else P(one[1], "nobody") end
			end
			end
			if part == 2 then
			-- 3. from outside toward the middle of a building: how far in, and how fast
			for _, class in ipairs{ "AquaPark", "Farm", "Plantation", "Dock", "FerrisWheel", "Apartment_01", "Church", "Ranch" } do
				local bld = (ClassBuildingsLists[class] or {})[1]
				if bld then
					local at, r = bld:GetPos(), Min(bld:GetRadius(), 4000)
					local from
					for a = 0, 330, 30 do
						local p = at + Rotate(point(r + 1500, 0), a * 60)
						if not from and terrain.IsPointInBounds(p) and not terrain.IsPointUnderWater(p) and terrain.IsPassable(p) then from = p end
					end
					if from and start(from) then
						local S = G.state
						local dx, dy = at:x() - S.x / 64, at:y() - S.y / 64
						local d0 = point(dx, dy):Len()
						S.yaw = CalcOrientation(point(0, 0), point(dx, dy)) * 64
						held[38], held[16] = true, true
						local near = d0
						for i = 1, 45 do Sleep(100) if G.state ~= S then break end near = Min(near, point(at:x() - S.x / 64, at:y() - S.y / 64):Len()) end
						held[38], held[16] = nil, nil
						P(class, "open", G.open_to_all(class), "from", d0 / 100, "m to", near / 100, "m of the middle; radius", bld:GetRadius() / 100)
						h.shot("into_" .. class)
						stop()
					else P(class, "no way to start") end
				else P(class, "not here") end
			end
			-- 4. straight up the steepest slope near the middle of the map
			local best, where = 0
			for x = 20000, terrain.GetMapWidth() - 20000, 4000 do
				for y = 20000, terrain.GetMapHeight() - 20000, 4000 do
					local p, q = point(x, y), point(x + 1500, y)
					if not terrain.IsPointUnderWater(p) then
						local rise = terrain.GetHeight(q) - terrain.GetHeight(p)
						if rise > best and rise < 3000 then best, where = rise, p end
					end
				end
			end
			if where and start(where) then
				local S = G.state
				local z0 = terrain.GetHeight(point(S.x / 64, S.y / 64))
				S.yaw = CalcOrientation(point(0, 0), point(1000, 0)) * 64
				held[38] = true
				Sleep(500) steady("up a slope", 5000)
				held[38] = nil
				P("slope", best, "cm on 15 m; climbed", (terrain.GetHeight(point(S.x / 64, S.y / 64)) - z0) / 100, "m")
				h.shot("slope")
				stop()
			end
			end
			P("end: errors", G.errors, G.last_error)
		end,
	},
} end
