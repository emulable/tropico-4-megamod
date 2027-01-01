-- Shared by the traffic walks: loads a save, watches the roads and reports where cars stand still and why.
-- The session cannot save (the save routine is switched off first) and nothing in the city is changed.
--   opts.save   file name in the save folder, without .sav
--   opts.game_seconds  how long to watch, on the game's clock;  opts.speed  speed button 2..4 (1x, 2x, 4x)
--   opts.fix    true: load mod/t4traffic.lua (cars keep junctions clear) before measuring
return function(opts)
	local SAVE, GAME_S, SPEED, MAX_REAL = opts.save, opts.game_seconds or 300, opts.speed or 2, opts.max_real or 700
	local function say(s) print("[UI4K] TEST: " .. s) end
	local S = { started = 0, ended = 0, failed = 0, stuck = 0, steps = 0, blocked = 0,
		why = {}, root = {}, kinds = {}, stuck_where = {}, stuck_why = {}, stand_junction = {}, stand_road = {},
		e_n = 0, e_time = 0, e_hist = {}, t_started = 0, T = {}, ph_queue = 0, ph_door = 0, ph_join = 0, ph_road = 0, ph_stand = 0, ph_in = 0, ph_n = 0,
		p_started = 0, p_arrived = 0, p_short = 0, p_short_left = 0, p_time = 0, p_dist = 0, p_short_time = 0, p_short_done = 0 }
	local W = setmetatable({}, { __mode = "k" })	-- per car: a copy of the wait counter kept inside Goto, and the trip
	local function bump(t, k, n) t[k] = (t[k] or 0) + (n or 1) end
	local function spot(o)
		if not IsValid(o) then return "nowhere" end
		local p = o:GetPos()
		return o.class .. " " .. p:x() / 100 .. "," .. p:y() / 100
	end
	local function top(t, n, label)
		local keys = {}
		for k in pairs(t) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b) return t[a] > t[b] end)
		for i = 1, Min(n, #keys) do say(label .. " " .. i .. ": " .. keys[i] .. " = " .. t[keys[i]]) end
		return keys
	end
	local function everywhere(name, wrapper_of, base)	-- classes hold their own copy of an inherited function
		local orig = (base or RoadVehicle)[name]
		local new = wrapper_of(orig)
		local n = 0
		for _, cls in pairs(g_Classes) do
			if type(cls) == "table" and rawget(cls, name) == orig then
				cls[name] = new
				n = n + 1
			end
		end
		return n
	end
	local function rec(car)
		local w = W[car]
		if not w then w = { wait = 0 } W[car] = w end
		return w
	end
	local function instrument()
		local n1 = everywhere("AdjustSpeedToRoadAhead", function(orig)
			return function(self, nearby, ...)
				local dist_limit, speed_limit = orig(self, nearby, ...)
				S.steps = S.steps + 1
				local w = rec(self)
				if w.t0 and not w.road0 then w.road0 = GameTime() end
				if speed_limit == 0 then
					w.stops = (w.stops or 0) + 1
					S.blocked = S.blocked + 1
					-- the tests the game just made: a car close in front, a crossing car inside the junction ahead
					local front, junction = false, false
					local radius = self:GetRadius()
					for i = 1, #nearby do
						local v, d = nearby[i][1], nearby[i][2]
						if d > 0 and d - v:GetRadius() - radius * 2 < 400 then front = v end
					end
					local cross, dist, rail = self.path:GetApproachingCrossroad()
					local near = dist and dist - radius < 400
					if near then
						for v, r in pairs(cross.vehicles) do
							if cross:AreRailsCrossed(rail, r) then junction = cross break end
						end
					end
					local here = IsValid(self.road) and self.road.is_crossroad and "INSIDE a junction" or "on a road"
					local why = (front and junction) and "car in front and junction busy" or front and "car in front" or junction and "junction busy" or
						near and "at a junction, held by the new rules" or "other"
					if front and IsValid(front.road) and front.road.is_crossroad then why = why .. " (that car is inside a junction)" end
					w.why = here .. ", " .. why
					local now = GameTime()
					w.stop_t, w.front = now, front or false
					w.kind = junction and "waiting for crossing traffic at a junction" or (near and not front) and "held at a junction by the new rules (way out full, or giving a turn)" or
						front and "car in front" or "other"
					if front and not junction then	-- a queue: what is at its head?
						local head = front
						for i = 1, 40 do
							local hw = W[head]
							local f = hw and hw.front
							if f and IsValid(f) and hw.stop_t and now - hw.stop_t < 1500 then head = f else break end
						end
						local hw = W[head]
						local cause
						if hw and hw.stop_t and now - hw.stop_t < 1500 then
							cause = hw.kind == "car in front" and "a car standing for no reason I can see" or ("a car " .. hw.kind)
						elseif hw and hw.dropped and now - hw.dropped < 2600 then
							cause = "a car standing at the roadside after its driver got out"
						else
							local p, dest = head.path, head.goto
							if p and not p.done and p.mode == "move" and IsValid(dest) and p:GetDistToTarget() < 4500 then
								cause = dest:IsKindOf("GarageBase") and "a car slowing down to turn into a building" or "a car slowing down to stop at the roadside"
							elseif IsValid(head.road) and head.road.is_crossroad then
								cause = "a car driving through a junction"
							else
								cause = "a car that is moving (the queue is only closing up)"
							end
						end
						bump(S.root, cause)
					end
					w.at = (junction or near) and spot(cross) or spot(self.road)
					bump(S.why, w.why)
					if S.view and (S.view[w.at] or S.view_road[w.at]) then bump(S.at_why, w.at .. " | " .. w.why) end
					w.wait = w.wait + 1300
				else
					w.wait = Max(w.wait - 500, 0)
				end
				return dist_limit, speed_limit
			end
		end)
		local n2 = everywhere("Goto", function(orig)
			return function(self, dest, target_pt, ...)
				S.started = S.started + 1
				local w = rec(self)
				w.wait = 0
				if IsValid(self.driver) and not w.t0 then	-- a trip with someone in the car
					local from = self:GetVisualPos()
					if (not from or from == InvalidPos()) and IsValid(self.garage) then from = self.garage:GetPos() end
					local to = target_pt or (IsValid(dest) and dest:GetPos())
					if from and to and from ~= InvalidPos() then
						w.t0, w.from, w.to = GameTime(), from, to
						w.door0, w.door1, w.road0, w.in0, w.stops = false, false, false, false, 0
						S.p_started = S.p_started + 1
					end
				end
				local had_driver = IsValid(self.driver)
				w.had_driver = had_driver
				bump(S.kinds, (had_driver and "with a person, to " or "EMPTY, to ") .. ((IsValid(dest) and dest:IsKindOf("GarageBase")) and "a building with a car door" or "a point at the roadside"))
				local e0 = GameTime()
				local r = orig(self, dest, target_pt, ...)
				if not had_driver and r ~= false then
					local s = (GameTime() - e0) / 1000
					S.e_n, S.e_time = S.e_n + 1, S.e_time + (GameTime() - e0) / 100
					bump(S.e_hist, s <= 5 and "a: up to 5 s" or s <= 10 and "b: 5-10 s" or s <= 20 and "c: 10-20 s" or s <= 30 and "d: 20-30 s" or "e: over 30 s")
				end
				if r == false then
					if w.wait > (had_driver and 20000 or 5000) - 1300 then
						S.stuck = S.stuck + 1
						bump(S.stuck_where, w.at or "?")
						bump(S.stuck_why, (had_driver and "with driver: " or "empty car: ") .. (w.why or "?"))
					else
						S.failed = S.failed + 1
					end
				else
					S.ended = S.ended + 1
				end
				return r
			end
		end)
		-- the moment the person leaves the car: at the destination, or short of it (the car was removed and they walk on)
		local n3 = everywhere("SetDriver", function(orig)
			return function(self, driver)
				if not driver and IsValid(self.driver) then
					local w = W[self]
					if w then w.dropped = GameTime() end
					if w and w.t0 then
						local pos = self:GetVisualPos()
						local left = pos and pos ~= InvalidPos() and pos:Dist2D(w.to) or 0
						local whole = w.from:Dist2D(w.to)
						local t = GameTime() - w.t0
						if left < 3000 then
							S.p_arrived = S.p_arrived + 1
							local now = GameTime()
							if w.road0 then	-- where the time went (trips that reached a road)
								local door0 = w.door0 or w.road0
								local door1 = w.door1 or door0
								local in0 = w.in0 or now
								S.ph_n = S.ph_n + 1
								S.ph_queue = S.ph_queue + (door0 - w.t0)
								S.ph_door = S.ph_door + (door1 - door0)
								S.ph_join = S.ph_join + Max(w.road0 - door1, 0)
								S.ph_road = S.ph_road + Max(in0 - w.road0, 0)
								S.ph_stand = S.ph_stand + (w.stops or 0) * 1300
								S.ph_in = S.ph_in + (now - in0)
							end
							S.p_time, S.p_dist = S.p_time + t / 100, S.p_dist + whole / 100
						else
							S.p_short = S.p_short + 1
							S.p_short_left = S.p_short_left + left / 100
							S.p_short_time = S.p_short_time + t / 100
							S.p_short_done = S.p_short_done + Max(whole - left, 0) / 100
						end
						w.t0 = false
					end
				end
				return orig(self, driver)
			end
		end)
		everywhere("Exit", function(orig)
			return function(self, ...)
				local w = rec(self)
				if w.t0 and not w.door0 then w.door0 = GameTime() end
				local a, b, c = orig(self, ...)
				if w.t0 and not w.door1 then w.door1 = GameTime() end
				return a, b, c
			end
		end)
		everywhere("Enter", function(orig)
			return function(self, ...)
				local w = rec(self)
				if w.t0 and not w.in0 then w.in0 = GameTime() end
				return orig(self, ...)
			end
		end)
		-- People: every trip to a building, on foot or by car, from the moment the person sets off to the moment they are inside.
		local P = setmetatable({}, { __mode = "k" })
		local function band(d) return d < 15000 and "1: under 150 m" or d < 30000 and "2: 150-300 m" or d < 60000 and "3: 300-600 m" or "4: over 600 m" end
		local function finish(u, r, dest, ...)
			if P[u] == r then
				P[u] = nil
				if IsValid(dest) and u.holder == dest then
					local k = band(r.dist) .. (r.metro and (r.car and ", by metro and car" or ", by metro") or r.car and ", by car" or ", on foot")
					if r.metro then S.metro_trips = (S.metro_trips or 0) + 1 end
					local e = S.T[k]
					if not e then e = { n = 0, time = 0, dist = 0 } S.T[k] = e end
					e.n, e.time, e.dist = e.n + 1, e.time + (GameTime() - r.t0) / 100, e.dist + r.dist / 100
				end
			end
			return ...
		end
		local n4 = everywhere("GoToBuilding", function(orig)
			return function(self, dest, ...)
				local cur = P[self]
				if (cur and cur.thread == CurrentThread()) or not IsValid(dest) or self.holder == dest then
					return orig(self, dest, ...)	-- a later leg of the same trip, or nothing to do
				end
				local pos = self:GetLogicPos()
				if not pos or pos == InvalidPos() then return orig(self, dest, ...) end
				local r = { thread = CurrentThread(), t0 = GameTime(), dist = pos:Dist2D(dest:GetPos()), car = IsValid(self.car) }
				P[self] = r
				S.t_started = S.t_started + 1
				return finish(self, r, dest, orig(self, dest, ...))
			end
		end, Unit)
		everywhere("OnEnterCar", function(orig)
			return function(self, ...)
				local r = P[self]
				if r then r.car = true end
				return orig(self, ...)
			end
		end, Unit)
		everywhere("UseMetro", function(orig)
			return function(self, ...)
				local r = P[self]
				if r then r.metro = true end
				S.metro_rides = (S.metro_rides or 0) + 1
				return orig(self, ...)
			end
		end, Unit)
		say("measuring: people's trips to buildings wrapped in " .. n4 .. " classes")
		say("measuring: speed rule wrapped in " .. n1 .. " classes, drive routine in " .. n2 .. ", leave-the-car in " .. n3)
	end
	return {
		scenario = "screens",
		steps = {
			function(h)
				rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
				local file = save_folder_path .. "/" .. SAVE .. ".sav"
				say("loading " .. file .. " (found: " .. tostring(io.exists(file)) .. ")")
				local t0 = RealTime()
				ExecuteLoadGame(file)
				local up = false
				for i = 1, 200 do
					Sleep(1000)
					if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
						Sleep(3000)	-- the load routine's last steps
						hr.CameraRTSDisableMouseScroll = 1
						PopupNotificationsSuspend("traffic test")	-- questions to the player pause the game: they wait
						for k = 1, 5 do
							if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
						end
						SetActiveSpeedIdx(SPEED, true)
						if IsPaused() then Resume() end
						local g = GameTime()
						Sleep(2000)
						up = GameTime() > g
						say("loaded after " .. (RealTime() - t0) / 1000 .. " s; speed button " .. tostring(rawget(_G, "ActiveGameSpeedIdx")) .. ", time factor " ..
							tostring(GetTimeFactor()) .. ", game clock moved " .. (GameTime() - g) .. " ms in 2 s")
						break
					end
				end
				if not up then say("NOT RUNNING") return end
				local count = function(q) return #GetObjects(q) end
				say("city: " .. count{ classes = "Unit" } .. " people and animals, " .. count{ classes = "Building" } .. " buildings, " ..
					count{ classes = "RoadSpline", flags = const.efRoad } .. " road pieces, " .. count{ classes = "RoadCrossroad" } .. " junctions and road ends, " ..
					count{ classes = "GarageBase" } .. " buildings with a car door, " .. count{ classes = "Garage" } .. " garages, " ..
					count{ classes = "RoadVehicle", area = "realm" } .. " cars out, " .. count{ classes = "MetroStation" } .. " metro stations")
				local radii = {}
				for _, c in ipairs(GetObjects{ classes = "RoadVehicle", area = "realm" }) do radii[c.class] = c:GetRadius() end
				local list = {}
				for k, v in pairs(radii) do list[#list + 1] = k .. " " .. v end
				table.sort(list)
				say("car sizes (radius): " .. table.concat(list, ", "))
				local G = rawget(_G, "g_T4TRAFFIC")
				if not G and opts.fix then	-- the mod file is not installed in this run: load it now
					pdofile("ui4k-dev/mod/t4traffic.lua")
					G = rawget(_G, "g_T4TRAFFIC")
					say("mod file loaded for this run, put into " .. tostring(rawget(_G, "T4TrafficApply") and T4TrafficApply() or -1) .. " car classes")
				end
				if G then
					-- everything off, then what this script asks for
					local keys = { "keep_junctions_clear", "quick_start", "take_turns", "turn_after", "give_way_to_moving", "empty_cars_vanish_after", "empty_cars_vanish_unseen", "walk_past_queues", "car_must_save", "quick_exits", "door_speed", "avoid_jams" }
					if not opts.as_installed then	-- as_installed: the switches stay as the mod file sets them
						for _, k in ipairs(keys) do G[k] = false end
						G.keep_junctions_clear, G.turn_after = opts.fix and true or false, 12000
						for k, v in pairs(opts.set or {}) do G[k] = v end
					end
					G.held, G.yielded, G.gave_way, G.vanished, G.errors, G.last_error, G.rerouted, G.unseen, G.walked, G.metro = 0, 0, 0, 0, 0, false, 0, 0, 0, 0
					local said = {}
					for _, k in ipairs(keys) do if G[k] then said[#said + 1] = k .. " " .. tostring(G[k]) end end
					say("SWITCHES: " .. (#said > 0 and table.concat(said, ", ") or "all off") .. " (rules in place: " .. tostring(rawget(RoadVehicle, "T4TrafficWrapped") == true) .. ")")
					for k, v in pairs(opts.globals or {}) do
						say("GAME SETTING " .. k .. ": " .. tostring(rawget(_G, k)) .. " -> " .. tostring(v))
						rawset(_G, k, v)
					end
				else
					say("the game's own rules (mod file not loaded)")
				end
				for id, v in pairs(opts.rules or {}) do	-- rules of the Mod Options menu
					say("RULE " .. id .. ": " .. tostring(rawget(_G, "T4RulesGet") and T4RulesGet(id)) .. " -> " .. tostring(v) .. ", taken " .. tostring(rawget(_G, "T4RulesSet") and T4RulesSet(id, v)))
				end
				for k, v in pairs(opts.after_rules or {}) do	-- a game setting that a rule has just changed, once more
					say("GAME SETTING " .. k .. ": " .. tostring(rawget(_G, k)) .. " -> " .. tostring(v))
					rawset(_G, k, v)
				end
				if opts.metro then	-- metro stations where the buildings stand closest together (in memory only; nothing is saved)
					local cell, spacing = 10000, opts.metro_spacing or 30000
					local density = {}
					for _, b in ipairs(GetObjects{ classes = "Building" }) do
						local p = b:GetPos()
						local cx, cy = p:x() / cell, p:y() / cell
						for dx = -1, 1 do for dy = -1, 1 do
							local k = (cx + dx) * 10000 + (cy + dy)
							density[k] = (density[k] or 0) + 1
						end end
					end
					local cells = {}
					for k, v in pairs(density) do cells[#cells + 1] = { k = k, n = v } end
					table.sort(cells, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.k < b.k end)
					local offs = {}
					for dx = -10, 10 do for dy = -10, 10 do offs[#offs + 1] = { dx * 1200, dy * 1200, dx * dx + dy * dy } end end
					table.sort(offs, function(a, b) if a[3] ~= b[3] then return a[3] < b[3] end if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
					local chosen, tried = {}, 0
					-- a free spot: on the map, walkable there and 7 m around, and not on a road
					local function free(p)
						if not terrain.IsPointInBounds(p) or not terrain.IsPassable(p) then return false end
						for _, d in ipairs{ { 700, 0 }, { -700, 0 }, { 0, 700 }, { 0, -700 } } do
							local q = point(p:x() + d[1], p:y() + d[2])
							if not terrain.IsPointInBounds(q) or not terrain.IsPassable(q) then return false end
						end
						local dist = Road_GetRoads(p, RoadSearchRadius, MaxDistToRoad, "closest+permanents only")
						return not dist or dist > 1800
					end
					for i = 1, #cells do
						if #chosen >= opts.metro then break end
						local c = cells[i]
						local centre = point((c.k / 10000) * cell + cell / 2, (c.k % 10000) * cell + cell / 2)
						local far = true
						for j = 1, #chosen do if chosen[j]:Dist2D(centre) < spacing then far = false break end end
						if far then
							for j = 1, #offs do
								tried = tried + 1
								local pos = point(centre:x() + offs[j][1], centre:y() + offs[j][2])
								local ok, can = pcall(free, pos)
								if not ok then say("METRO: free-spot check failed: " .. tostring(can)) break end
								if can then
									-- a finished building, the way the game's own build cheat places one (construction.lua, PlaceFinalObject)
									local ok2, res = pcall(function()
										local obj = PlaceObject("MetroStation")
										obj:SetFlags(const.gofPermanent)
										obj:SetAngle(0)
										obj:SetPos(pos)
										return obj.class
									end)
									say("METRO: station " .. (#chosen + 1) .. " at " .. pos:x() / 100 .. "," .. pos:y() / 100 .. " (" .. c.n .. " buildings within about 150 m): " .. tostring(ok2) .. " " .. tostring(res))
									chosen[#chosen + 1] = centre
									break
								end
							end
						end
					end
					Sleep(500)
					local list = rawget(_G, "ClassBuildingsLists") and ClassBuildingsLists.MetroStation
					say("METRO: asked for " .. opts.metro .. ", places checked " .. tried .. ", stations the game now lists: " .. tostring(list and #list or 0) ..
						", scaffolds " .. #GetObjects{ classes = "Scaffolding" })
				end
				if opts.camera == "city" then	-- look down on the middle of the roads from high up, so that most cars are on the screen
					local ok, err = pcall(function()
						local roads = GetObjects{ classes = "RoadSpline", flags = const.efRoad }
						local sx, sy = 0, 0
						for i = 1, #roads do local p = roads[i]:GetPos() sx, sy = sx + p:x() / 100, sy + p:y() / 100 end
						local mid = point(sx / #roads * 100, sy / #roads * 100)
						local far = 0
						for i = 1, #roads do far = Max(far, roads[i]:GetPos():Dist2D(mid)) end
						local pos, look = cameraRTS.GetPosLookAt()
						local off = pos - look
						local target = mid:SetZ(terrain.GetHeight(mid))
						cameraRTS.SetCamera(target + off, target, 0)
						local _, max_zoom = cameraRTS.GetZoomLimits()
						cameraRTS.SetZoom(opts.zoom or max_zoom, 0)
						say("CAMERA: over the middle of the roads at " .. mid:x() / 100 .. "," .. mid:y() / 100 .. " (farthest road piece " .. far / 100 .. " m away)")
					end)
					if not ok then say("CAMERA: not moved: " .. tostring(err)) end
					Sleep(500)
					local ok2, err2 = pcall(function()
						local p2, l2 = cameraRTS.GetPosLookAt()
						local lo, hi = cameraRTS.GetZoomLimits()
						local roads = GetObjects{ classes = "RoadSpline", flags = const.efRoad }
						local size = UIL.GetScreenSize():size()
						local seen = 0
						for i = 1, #roads do
							local s = GameToScreen(roads[i]:GetPos())
							if IsPoint(s) and s:x() > 0 and s:x() < size:x() and s:y() > 0 and s:y() < size:y() then seen = seen + 1 end
						end
						say("CAMERA: now " .. p2:Dist(l2) / 100 .. " m from the point it looks at (" .. l2:x() / 100 .. "," .. l2:y() / 100 .. "), zoom " .. tostring(cameraRTS.GetZoom()) ..
							" of " .. tostring(lo) .. " to " .. tostring(hi) .. "; road pieces on the screen: " .. seen .. " of " .. #roads)
					end)
					if not ok2 then say("CAMERA: view not read: " .. tostring(err2)) end
				end
				if opts.screen_probe then	-- is the mod's "nowhere on the screen" right? (answers checked against screenshots)
					local ok, err = pcall(function()
						local at = opts.screen_probe
						if type(at) == "table" then
							local p = point(at[1] * 100, at[2] * 100)
							ViewPos(p:SetZ(terrain.GetHeight(p)), at[3] or 6000)
						end
					end)
					if not ok then say("PROBE: camera not moved: " .. tostring(err)) end
					Sleep(1500)
					local size = UIL.GetScreenSize():size()
					local function inside(s) return IsPoint(s) and s:x() >= 0 and s:x() < size:x() and s:y() >= 0 and s:y() < size:y() end
					local ok2, err2 = pcall(function()
						local eye, look = cameraRTS.GetPosLookAt()
						say("PROBE: screen " .. size:x() .. "x" .. size:y() .. "; camera.GetEye " .. tostring(camera.GetEye()) .. "; RTS camera " .. tostring(eye) .. " looking at " .. tostring(look) ..
							"; that point is drawn at " .. tostring(GameToScreen(look)))
						for _, f in ipairs{ { 50, 50 }, { 10, 10 }, { 90, 10 }, { 10, 90 }, { 90, 90 } } do
							local sp = point(size:x() * f[1] / 100, size:y() * f[2] / 100)
							local g = GetTerrainCursorXY(sp)
							say("PROBE: screen point " .. tostring(sp) .. " is ground point " .. tostring(g) .. ", which is drawn at " .. tostring(IsPoint(g) and GameToScreen(g:SetZ(terrain.GetHeight(g)))))
						end
						local cars = GetObjects{ classes = "RoadVehicle", area = "realm" }
						local n_in, list = 0, {}
						for _, c in ipairs(cars) do
							local s = GameToScreen(c:GetVisualPos())
							if inside(s) then
								n_in = n_in + 1
								if #list < 14 then list[#list + 1] = c.class .. " at " .. s:x() .. "," .. s:y() end
							end
						end
						say("PROBE: cars out " .. #cars .. ", drawn inside the screen " .. n_in .. ": " .. table.concat(list, "; "))
					end)
					if not ok2 then say("PROBE: failed: " .. tostring(err2)) end
					h.shot("probe_view")
					local G2 = rawget(_G, "g_T4TRAFFIC")
					if G2 then
						S.un_n, S.un_in, S.un_list = 0, 0, {}
						G2.on_unseen = function(car)
							S.un_n = S.un_n + 1
							local s = GameToScreen(car:GetVisualPos())
							if inside(s) then
								S.un_in = S.un_in + 1
								if #S.un_list < 8 then S.un_list[#S.un_list + 1] = car.class .. " at " .. s:x() .. "," .. s:y() .. " (game time " .. GameTime() / 1000 .. " s)" end
							end
						end
					end
				end
				if opts.removals then	-- every car taken off the map: by which rule, and was it drawn inside the screen?
					local size = UIL.GetScreenSize():size()
					local function inside(p, part)	-- part: how many hundredths of the screen's edge do not count
						local mx, my = size:x() * (part or 0) / 100, size:y() * (part or 0) / 100
						return IsPoint(p) and p:x() >= mx and p:x() < size:x() - mx and p:y() >= my and p:y() < size:y() - my
					end
					S.rm, S.rm_in, S.rm_well, S.rm_ex, S.rm_where, S.view, S.view_road, S.at_why = {}, {}, {}, {}, {}, {}, {}, {}
					local nv, nr = 0, 0
					for _, c in ipairs(GetObjects{ classes = "RoadCrossroad" }) do
						local q = c:GetPos()
						local p = GameToScreen(q:SetZ(terrain.GetHeight(q)))
						if inside(p) then S.view[spot(c)] = p nv = nv + 1 end
					end
					for _, c in ipairs(GetObjects{ classes = "RoadSpline", flags = const.efRoad }) do
						local q = c:GetPos()
						local p = GameToScreen(q:SetZ(terrain.GetHeight(q)))
						if inside(p) then S.view_road[spot(c)] = p nr = nr + 1 end
					end
					local eye, look = cameraRTS.GetPosLookAt()
					say("VIEW: screen " .. size:x() .. "x" .. size:y() .. " (the size the interface works in); camera " .. tostring(eye) .. " looking at " .. tostring(look) ..
						", " .. eye:Dist(look) / 100 .. " m away; drawn inside the screen: " .. nv .. " junctions and road ends, " .. nr .. " road pieces")
					local mark = setmetatable({}, { __mode = "k" })
					local G2 = rawget(_G, "g_T4TRAFFIC")
					if G2 then
						local prev = G2.on_unseen
						G2.on_unseen = function(car) mark[car] = true if prev then prev(car) end end
					end
					local oDone = DoneObject
					rawset(_G, "DoneObject", function(obj, ...)
						if type(obj) == "table" and IsValid(obj) and obj:IsKindOf("RoadVehicle") then
							local ok, err = pcall(function()
								local w, now = W[obj] or {}, GameTime()
								local pos = obj:GetVisualPos()
								local dest = obj.goto
								local cause
								if mark[obj] then
									cause = (w.dropped and now - w.dropped < 300) and "MOD: empty car removed the moment its driver got out (judged off the screen)" or
										"MOD: empty car removed on its way to a garage (judged off the screen)"
								elseif (w.wait or 0) > (w.had_driver and 20000 or 5000) - 1300 then
									cause = w.had_driver and "GAME: car with a driver removed after standing 20 s (the driver walks on)" or "GAME: empty car removed after standing 5 s"
								elseif IsValid(dest) and dest:IsKindOf("GarageBase") and pos and pos ~= InvalidPos() and pos:Dist2D(dest:GetPos()) < 4000 then
									cause = "drove into a building"
								elseif w.dropped and now - w.dropped < 300 then
									cause = "removed the moment its driver got out (no garage to go back to)"
								else
									cause = "other"
								end
								bump(S.rm, cause)
								local p = pos and pos ~= InvalidPos() and GameToScreen(pos)
								if inside(p) then
									bump(S.rm_in, cause)
									if inside(p, 10) then bump(S.rm_well, cause) end
									local ex = S.rm_ex[cause]
									if not ex then ex = {} S.rm_ex[cause] = ex end
									if #ex < 5 then ex[#ex + 1] = obj.class .. " drawn at " .. p:x() .. "," .. p:y() .. " at game " .. (now - S.g0) / 1000 .. " s, " .. spot(obj.road) end
									if string.sub(cause, 1, 4) == "GAME" or string.sub(cause, 1, 3) == "MOD" then bump(S.rm_where, cause .. " | " .. (w.at or spot(obj.road))) end
								end
							end)
							if not ok then S.rm_err = tostring(err) end
						end
						return oDone(obj, ...)
					end)
					S.g0 = GameTime()
				end
				if opts.plain then say("PLAIN: no measuring hooks") else instrument() end
				if opts.probe then	-- does Wakeup cut a Sleep short? (it would let a waiting car be told the moment it may go)
					local t0 = GameTime()
					local th = CreateGameTimeThread(function() Sleep(5000) say("PROBE: Sleep(5000) ended after " .. (GameTime() - t0) .. " ms of game time") end)
					CreateGameTimeThread(function() Sleep(500) Wakeup(th) end)
				end
			end,
			function(h)
				if not rawget(_G, "dlgInGameInterface") then say("no game interface, not measuring") return end
				local g0, r0 = GameTime(), RealTime()
				local seen = {}
				local N = { looks = 0, cars = 0, moving = 0, road = 0, junction = 0, queue = 0, joining = 0, leaving = 0, garage_q = 0, garage_q_max = 0 }
				local garages = GetObjects{ classes = "GarageBase" }
				local done, frames = false, 0
				CreateRealTimeThread(function()	-- how fast the PC is drawing: a slow PC makes a slow test, not different traffic
					while not done do WaitNextFrame(1) frames = frames + 1 end
				end)
				-- the looks are taken on the game's own clock, every 2 game seconds, so a slow PC does not change them
				CreateGameTimeThread(function()
					local looks = GAME_S / 2
					for s = 1, looks do
						Sleep(2000)
						local cars = GetObjects{ classes = "RoadVehicle", area = "realm" }
						local moving, st_road, st_junc, queue, joining, leaving = 0, 0, 0, 0, 0, 0
						for _, c in ipairs(cars) do
							seen[c] = true
							local p = c.path
							local mode = p and p.mode
							if not p then
								queue = queue + 1	-- driving out of a building's door, or no route yet
							elseif mode == "enter" then
								joining = joining + 1
							elseif mode == "exit" then
								leaving = leaving + 1
							elseif c.speed == 0 then
								local road = c.road
								if IsValid(road) and road.is_crossroad then
									st_junc = st_junc + 1
									bump(S.stand_junction, spot(road))
								else
									st_road = st_road + 1
									bump(S.stand_road, spot(road))
								end
							else
								moving = moving + 1
							end
						end
						local gq = 0
						for _, g in ipairs(garages) do
							if IsValid(g) and g.waiting_to_exit then gq = gq + #g.waiting_to_exit end
						end
						N.looks, N.cars, N.moving, N.road, N.junction = N.looks + 1, N.cars + #cars, N.moving + moving, N.road + st_road, N.junction + st_junc
						N.queue, N.joining, N.leaving, N.garage_q, N.garage_q_max = N.queue + queue, N.joining + joining, N.leaving + leaving, N.garage_q + gq, Max(N.garage_q_max, gq)
						if s % 30 == 0 then
							say("game " .. s * 2 .. " s (real " .. (RealTime() - r0) / 1000 .. " s): " .. #cars .. " cars: " .. moving .. " moving, " .. st_road ..
								" standing on a road, " .. st_junc .. " standing inside a junction, " .. joining .. " joining, " .. leaving .. " leaving, " .. queue ..
								" at a door; " .. gq .. " waiting in buildings | removed as stuck " .. S.stuck .. ", people put out short " .. S.p_short)
						end
					end
					done = true
				end)
				local slowest, last_f, last_g = 1000, 0, GameTime()
				local mark_f, mark_g, mark_r = 0, GameTime(), os.time() * 1000
				for i = 1, MAX_REAL do
					Sleep(1000)
					if done then break end
					slowest = Min(slowest, frames - last_f)
					last_f = frames
					if i % 20 == 0 then	-- the PC's side of it: frames drawn, game clock, wall clock
						say("pace: in 20 s of game-loop time " .. (frames - mark_f) .. " frames, game clock +" .. (GameTime() - mark_g) / 1000 .. " s, wall clock +" ..
							(os.time() * 1000 - mark_r) / 1000 .. " s, Lua memory " .. collectgarbage("count") / 1024 .. " MB")
						mark_f, mark_g, mark_r = frames, GameTime(), os.time() * 1000
					end
				end
				local real_s = Max((RealTime() - r0) / 1000, 1)
				say("PC: " .. frames / real_s .. " frames a second on average, slowest second " .. slowest .. " frames" .. (done and "" or "; STOPPED EARLY, the PC was too slow"))
				done = true
				local n = 0
				for _ in pairs(seen) do n = n + 1 end
				local game_s = (GameTime() - g0) / 1000
				local L = Max(N.looks, 1)
				local function avg(x) return (x * 10 / L) / 10 .. "." .. (x * 10 / L) % 10 end
				say("RESULT " .. (opts.label or (opts.fix and "NEW RULE" or "GAME'S RULE")) .. ": watched " .. (RealTime() - r0) / 1000 .. " s real, " .. game_s .. " s game; " .. n .. " different cars seen")
				say("RESULT cars on average: " .. avg(N.cars) .. " out, " .. avg(N.moving) .. " moving, " .. avg(N.road) .. " standing on a road, " ..
					avg(N.junction) .. " standing INSIDE a junction, " .. avg(N.joining) .. " joining a road, " .. avg(N.leaving) .. " leaving it, " .. avg(N.queue) ..
					" at a door; waiting inside buildings for their turn " .. avg(N.garage_q) .. " (most " .. N.garage_q_max .. ")")
				say("RESULT drives started " .. S.started .. ", ended " .. S.ended .. ", removed as stuck " .. S.stuck .. ", ended early for another reason " .. S.failed)
				say("RESULT people in cars: trips started " .. S.p_started .. ", reached the destination " .. S.p_arrived .. ", put out short of it " .. S.p_short ..
					(S.p_short > 0 and (" (on average " .. S.p_short_left / S.p_short .. " m still to go, after " .. S.p_short_time / S.p_short / 10 .. " s in the car)") or ""))
				if S.p_arrived > 0 then
					say("RESULT trips that arrived: on average " .. S.p_dist / S.p_arrived .. " m in a straight line in " .. S.p_time / S.p_arrived / 10 ..
						" s = " .. (S.p_time > 0 and S.p_dist * 10 / S.p_time or 0) .. " m/s door to door")
				end
				if S.ph_n > 0 then
					local function s10(x) local v = x / S.ph_n / 100 return v / 10 .. "." .. v % 10 end
					say("RESULT where a trip's time goes (" .. S.ph_n .. " trips): " .. s10(S.ph_queue) .. " s waiting inside the building for a turn, " ..
						s10(S.ph_door) .. " s driving out of the door, " .. s10(S.ph_join) .. " s waiting to join the road, " .. s10(S.ph_road) ..
						" s on the road (of that " .. s10(S.ph_stand) .. " s standing), " .. s10(S.ph_in) .. " s driving into the destination")
				end
				if S.rm then
					local keys = {}
					for k in pairs(S.rm) do keys[#keys + 1] = k end
					table.sort(keys)
					for _, k in ipairs(keys) do
						say("RESULT REMOVED " .. k .. ": " .. S.rm[k] .. ", of those drawn inside the screen " .. (S.rm_in[k] or 0) .. " (well inside, not in the outer tenth: " .. (S.rm_well[k] or 0) .. ")" ..
							(S.rm_ex[k] and (" e.g. " .. table.concat(S.rm_ex[k], "; ")) or ""))
					end
					if S.rm_err then say("RESULT REMOVED: counting failed once: " .. S.rm_err) end
					top(S.rm_where, 8, "RESULT removed in view, where")
					local list = {}
					for k, p in pairs(S.view) do list[#list + 1] = { k = k, n = S.stand_junction[k] or 0, p = p } end
					table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.k < b.k end)
					for i = 1, Min(8, #list) do
						say("RESULT IN VIEW junction " .. i .. ": " .. list[i].k .. " drawn at " .. list[i].p:x() .. "," .. list[i].p:y() .. ": cars standing inside it at " .. list[i].n .. " looks")
					end
					list = {}
					for k, p in pairs(S.view_road) do list[#list + 1] = { k = k, n = S.stand_road[k] or 0, p = p } end
					table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.k < b.k end)
					for i = 1, Min(8, #list) do
						say("RESULT IN VIEW road piece " .. i .. ": " .. list[i].k .. " drawn at " .. list[i].p:x() .. "," .. list[i].p:y() .. ": cars standing on it at " .. list[i].n .. " looks")
					end
					top(S.at_why, 14, "RESULT IN VIEW stop reason")
					h.shot("view_end")
				end
				say("RESULT speed rule asked " .. S.steps .. " times, answered STOP " .. S.blocked .. " times" ..
					(rawget(_G, "g_T4TRAFFIC") and ("; new rules: waited for room on the way out " .. g_T4TRAFFIC.held .. " times, to give a turn " ..
						tostring(g_T4TRAFFIC.yielded) .. ", for a faster crossing car " .. tostring(g_T4TRAFFIC.gave_way) .. "; empty cars removed by the time limit " .. tostring(g_T4TRAFFIC.vanished) .. "; routes planned around a jam " .. tostring(g_T4TRAFFIC.rerouted) .. "; empty cars removed off screen " .. tostring(g_T4TRAFFIC.unseen) .. "; walked because of a queue " .. tostring(g_T4TRAFFIC.walked) ..
						"; RULE ERRORS " .. tostring(g_T4TRAFFIC.errors) .. (g_T4TRAFFIC.last_error and (" (" .. tostring(g_T4TRAFFIC.last_error) .. ")") or "")) or ""))
				top(S.kinds, 6, "RESULT drives")
				if S.e_n > 0 then
					local h = {}
					for _, k in ipairs{ "a: up to 5 s", "b: 5-10 s", "c: 10-20 s", "d: 20-30 s", "e: over 30 s" } do h[#h + 1] = string.sub(k, 4) .. " = " .. (S.e_hist[k] or 0) end
					say("RESULT empty cars that reached a garage: " .. S.e_n .. ", on average " .. S.e_time / S.e_n / 10 .. " s of driving; " .. table.concat(h, ", "))
				end
				if S.un_n then say("RESULT PROBE: empty cars removed as unseen " .. S.un_n .. "; of those drawn inside the screen at that moment " .. S.un_in ..
					(#S.un_list > 0 and (": " .. table.concat(S.un_list, "; ")) or "")) end
				if opts.metro then say("RESULT METRO: rides " .. (S.metro_rides or 0) .. ", completed trips to a building that used it " .. (S.metro_trips or 0) ..
					(rawget(_G, "g_T4TRAFFIC") and ("; sent to the metro instead of a car by the new rule " .. tostring(g_T4TRAFFIC.metro)) or "")) end
				do	-- people
					local keys, all_n, all_t, all_d = {}, 0, 0, 0
					for k, e in pairs(S.T) do keys[#keys + 1] = k all_n, all_t, all_d = all_n + e.n, all_t + e.time, all_d + e.dist end
					table.sort(keys)
					say("RESULT PEOPLE: trips to a building started " .. S.t_started .. ", completed " .. all_n .. "; all together " .. all_d .. " m in " .. all_t / 10 ..
						" s = " .. (all_t > 0 and (all_d * 100 / all_t) or 0) .. " dm/s door to door")
					for _, k in ipairs(keys) do
						local e = S.T[k]
						say("RESULT people " .. k .. ": " .. e.n .. " trips, on average " .. e.dist / e.n .. " m in " .. e.time / e.n / 10 .. " s = " .. (e.dist * 100 / Max(e.time, 1)) .. " dm/s")
					end
				end
				top(S.why, 10, "RESULT stop reason")
				top(S.root, 10, "RESULT at the head of the queue")
				top(S.stuck_why, 6, "RESULT removed-as-stuck reason")
				top(S.stuck_where, 5, "RESULT removed-as-stuck place")
				top(S.stand_road, 4, "RESULT standing-on-road place (looks)")
				local worst = top(S.stand_junction, 6, "RESULT standing-in-junction place (looks)")
				local key = worst[1] or top(S.stuck_where, 1, "RESULT camera goes to")[1]
				if key and opts.shots ~= false then
					local x, y = string.match(key, "(%-?%d+),(%-?%d+)$")
					if x then
						local p = point(tonumber(x) * 100, tonumber(y) * 100)
						p = p:SetZ(terrain.GetHeight(p))
						ViewPos(p, 6000)
						local eye, look = cameraRTS.GetPosLookAt()
						say("camera asked to look at " .. tostring(p) .. "; now eye " .. tostring(eye) .. " looking at " .. tostring(look) .. ", RTS camera active " .. tostring(cameraRTS.IsActive()))
						Sleep(1500)
						h.shot("worst_junction")
						Sleep(4000)
						ViewPos(p, 6000)
						Sleep(500)
						h.shot("worst_junction_later")
					end
				end
			end,
		},
	}
end
