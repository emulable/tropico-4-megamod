-- T4TRAFFIC: traffic rules.
--
-- Five rules are switched on. Each one adds to the answer of one of the game's own functions and gives the game's
-- own answer when it is switched off or fails; none of the game's functions is replaced.
--
-- 1. Cars keep junctions clear. The game never looks at the road a car will leave a junction on, so when that road
--    is full the car drives in anyway and stops in the middle, blocking every lane that crosses its own. Here the
--    car waits at the junction's edge until there is room for it on the way out.
-- 2. A quick start. A car that may go again starts at its slowest driving speed (9 m/s) instead of creeping up
--    from nothing, so a queue gets moving sooner.
-- 3. Empty cars disappear where nobody sees them. When a driver gets out at the roadside, the game sends the empty
--    car to the nearest garage, where it disappears; in a busy city a third of all drives are such empty cars.
--    Here an empty car is removed as soon as it is nowhere on the screen. One that is on the screen drives on as
--    in the game.
-- 4. People walk past a queue. The game sends a person to the nearest garage whenever a car saves 50 m of walking,
--    however many cars are waiting to get out of it. Here every car waiting there raises those 50 m by 20 m.
-- 5. Routes around jams. The game always plans the shortest route. Here a route that leads along a street where
--    cars are standing is planned again around such streets, and taken if it is not much longer.
--
-- Written and measured, but switched off: taking turns at junctions (no gain), a time limit for empty cars that
-- are on the screen, faster building exits (they let out more cars than the roads take), walking every short trip.
--
-- Measured with test-scripts/lib/trafficwatch.lua in three busy saved cities; the numbers are in the project notes.
-- Nothing is stored in save games: a save made with this file loads without it and the other way round.

g_T4TRAFFIC = rawget(_G, "g_T4TRAFFIC") or {}
local G = g_T4TRAFFIC
local function default(k, v) if G[k] == nil then G[k] = v end end
default("keep_junctions_clear", true)	-- false: cars may stop inside a junction behind a queue (the game's own rule)
default("quick_start", true)		-- false: a car that may go again creeps up from nothing (the game's own rule); true: it starts at 9 m/s
default("take_turns", false)		-- true: a car that has waited turn_after at a junction makes crossing traffic let it through
default("turn_after", 12000)		-- that wait, in ms (the game deletes a car that has waited 20 seconds in all)
default("give_way_to_moving", false)	-- true (needs take_turns): a car does not pull into a junction in front of a faster car on a crossing lane
default("empty_cars_vanish_after", false)	-- seconds an empty car may drive after its driver got out at the roadside; 0 = it disappears at once; false = it drives to a garage (the game's own rule)
default("empty_cars_vanish_unseen", true)	-- true: an empty car disappears as soon as it is nowhere on the screen; one on the screen does what the line above says
default("walk_past_queues", 20)	-- metres: for every car queueing at the garage, a car trip has to save this much more walking before a person takes the car; false = queues are ignored (the game's own rule)
default("car_must_save", false)		-- metres of walking a car trip has to save before a person takes the car; false = the game's 50
default("quick_exits", false)		-- "pull_away": a building lets its next car out as soon as the one before has left the kerb; "kerb": as soon as it is out of the door; false = when it is on the road (the game's own rule)
default("avoid_jams", true)		-- true: a car plans its route around streets where cars are standing, if that is not much longer; false = always the shortest route (the game's own rule)
default("door_speed", false)		-- percent: how fast cars drive out of a building's door, 100 = the game's own speed
default("held", 0)			-- times a car waited because its way out of the junction was full
default("yielded", 0)			-- times a car waited to give another car its turn
default("gave_way", 0)			-- times a car waited for a faster car on a crossing lane
default("vanished", 0)			-- empty cars removed by the time limit
default("unseen", 0)			-- empty cars removed because they were off the screen
default("walked", 0)			-- times a person chose to walk because of the queue at the garage
default("rerouted", 0)			-- routes planned around a jam
default("errors", 0)			-- times a rule failed (the game's own answer was used); last_error says how

local SLOW = 700	-- a car slower than this is standing or only just moving off (cars drive at 900 to 4000)
local COMING = 2000	-- a moving car this close to a junction (20 m) is about to drive into it
local HALF = 500	-- half the size of a junction, RoadPath.HALF_CROSSROAD_SIZE
local nothing = {}
local function abs(x) return x < 0 and -x or x end
local wrap_should_use_car	-- written further down, used by T4TrafficApply
local weak = { __mode = "k" }

-- Rule 1. Is the way out of the junction full? crossroad, rail_id: what the car's route says about the junction ahead.
local function exit_is_full(self, crossroad, rail_id)
	local path = self.path.path
	if path[2] ~= crossroad then return false end
	local exit = path[3]	-- the road piece after the junction
	if not exit or not IsValid(exit) or exit.is_crossroad then return false end
	local need = self:GetRadius() * 3	-- room for this car behind a standing one, clear of the junction
	-- cars already inside the junction on this car's own lane come first; one standing there means no room at all
	for v, r in pairs(crossroad.vehicles or nothing) do
		if r == rail_id and v ~= self then
			if v.speed < SLOW then return true end
			need = need + v:GetRadius() * 3
		end
	end
	-- the back of the nearest standing car on the way out, measured from the junction's edge
	local lane = exit:Road_GetNeighbours() == crossroad and 1 or 4
	local edge = HALF * 4096 / Max(exit.RoadLength, 1)
	local room
	for v, r in pairs(exit.vehicles or nothing) do
		if r == lane and v.speed < SLOW then
			local vp = v.path
			if vp and vp.onroad_position then
				local back = (vp.onroad_position - edge) * vp.road_spline_len / 4096 - v:GetRadius()
				if not room or back < room then room = back end
			end
		end
	end
	return room and room < need or false
end

-- Taking turns (switched off; measured: no gain). A car standing at a junction's edge for crossing traffic is noted with the time it began
-- to wait. Once it has waited turn_after, cars coming on lanes that cross its lane stop at the edge too (and are
-- noted in their turn), the junction empties, and the car that waited longest goes. Cars behind it follow it
-- through until someone on a crossing lane has waited turn_after, and so on: the roads take turns.
-- The notes live only in this table; nothing of them is saved.
local waiting_at = setmetatable({}, weak)	-- junction -> { car -> note }
local note_of = setmetatable({}, weak)		-- car -> note { junction, lane, since, seen, ready }

local function forget(car)
	local n = note_of[car]
	if n then
		note_of[car] = nil
		local t = waiting_at[n.junction]
		if t then t[car] = nil end
	end
end

local function note(car, crossroad, rail_id, now, ready)
	local n = note_of[car]
	if not n then
		local t = waiting_at[crossroad]
		if not t then t = setmetatable({}, weak) waiting_at[crossroad] = t end
		local since = now
		for _, o in pairs(t) do	-- no two cars at one junction share a time, so one of them always goes first
			if o.since >= since then since = o.since + 1 end
		end
		n = { junction = crossroad, since = since }
		note_of[car] = n
		t[car] = n
	end
	n.lane, n.seen, n.ready = rail_id, now, ready
end

-- Is a car on a crossing lane inside the junction, and is one of them standing there?
local function crossing_cars_inside(crossroad, rail_id)
	local any, standing = false, false
	for v, r in pairs(crossroad.vehicles or nothing) do
		if crossroad:AreRailsCrossed(rail_id, r) then
			any = true
			if v.speed < SLOW then standing = true end
		end
	end
	return any, standing
end

-- Who has waited longer on a lane that crosses this car's lane?
local function must_give_way(self, crossroad, rail_id, now)
	local t = waiting_at[crossroad]
	if not t then return false end
	local mine = note_of[self]
	local my_since = mine and mine.since or now + 1
	local after = G.turn_after
	for car, n in pairs(t) do
		if car ~= self then
			if not IsValid(car) or now - n.seen > 2000 then
				t[car] = nil	-- gone, or no longer waiting there
			elseif n.ready and n.since < my_since and now - n.since >= after and crossroad:AreRailsCrossed(rail_id, n.lane) then
				return true
			end
		end
	end
	return false
end

-- The road pieces that meet at a junction, each with the lane on it that leads into the junction.
local arms_of = setmetatable({}, weak)
local function arms(crossroad)
	local a = arms_of[crossroad]
	local version = rawget(_G, "RoadVersion")
	if not a or a.version ~= version then
		a = { version = version }
		local list = { crossroad:Road_GetNeighbours() }
		for i = 1, 4 do
			local r = list[i]
			if r and IsValid(r) and not r.is_crossroad then
				a[#a + 1] = r
				a[#a + 1] = (r:Road_GetNeighbours() == crossroad) and 4 or 1
			end
		end
		arms_of[crossroad] = a
	end
	return a
end

-- Is a car on a crossing lane about to drive into the junction, faster than this one?
local function faster_car_coming(self, crossroad, rail_id)
	local a = arms(crossroad)
	local faster = self.speed + 300
	for i = 1, #a, 2 do
		local lane = a[i + 1]
		for v, r in pairs(a[i].vehicles or nothing) do
			if r == lane and v ~= self and v.speed > faster then
				local vp = v.path
				if vp then
					local c, d, rail = vp:GetApproachingCrossroad()
					if c == crossroad and d and d - v:GetRadius() < COMING and crossroad:AreRailsCrossed(rail_id, rail) then
						return true
					end
				end
			end
		end
	end
	return false
end

-- The game's own way of stopping a car at the junction's edge (what it does for crossing traffic).
local function hold_at_edge(self, dist, dist_limit, speed_limit)
	local radius = self.collision_radius
	local d = Max(dist - self:GetRadius(), 0)
	if d < radius then
		dist_limit = Min(dist_limit, d / 2)
		speed_limit = Min(speed_limit, d * self.max_speed / radius)
	end
	if dist_limit < 200 or speed_limit < 500 then speed_limit = 0 end
	return dist_limit, speed_limit
end

local function junction_rules(self, crossroad, dist, rail_id, dist_limit, speed_limit)
	local now = GameTime()
	local mine = note_of[self]
	if mine and mine.junction ~= crossroad then forget(self) mine = nil end
	if speed_limit == 0 then
		-- the game has stopped the car: at the edge for crossing traffic (it starts or keeps its wait), or behind another car
		if G.take_turns and dist - self:GetRadius() < 450 then
			local any, standing = crossing_cars_inside(crossroad, rail_id)
			if any then
				-- while a car stands in its way inside the junction it could not go anyway, so nobody waits for it yet
				note(self, crossroad, rail_id, now, not standing)
				return dist_limit, speed_limit
			end
		end
		if mine then forget(self) end
		return dist_limit, speed_limit
	end
	if G.keep_junctions_clear and exit_is_full(self, crossroad, rail_id) then
		dist_limit, speed_limit = hold_at_edge(self, dist, dist_limit, speed_limit)
		if speed_limit == 0 then G.held = G.held + 1 end
		if mine then mine.seen, mine.ready = now, false end	-- it keeps its place, but nobody waits for a car that cannot go
		return dist_limit, speed_limit
	end
	if G.take_turns and must_give_way(self, crossroad, rail_id, now) then
		dist_limit, speed_limit = hold_at_edge(self, dist, dist_limit, speed_limit)
		if speed_limit == 0 then
			G.yielded = G.yielded + 1
			note(self, crossroad, rail_id, now, true)
		end
		return dist_limit, speed_limit
	end
	if G.take_turns and G.give_way_to_moving and not (mine and mine.ready and now - mine.since >= G.turn_after)
		and faster_car_coming(self, crossroad, rail_id) then
		dist_limit, speed_limit = hold_at_edge(self, dist, dist_limit, speed_limit)
		if speed_limit == 0 then
			G.gave_way = G.gave_way + 1
			note(self, crossroad, rail_id, now, true)	-- its wait counts: after turn_after the others stop for it
		end
		return dist_limit, speed_limit
	end
	if mine then mine.seen, mine.ready = now, true end	-- its turn: the note stays until the car is inside the junction
	return dist_limit, speed_limit
end

-- Rule 3, empty cars. When a driver gets out at the roadside, the game sends the empty car to the nearest garage,
-- where it disappears (cars are not owned or kept; one that waits 5 seconds in a queue on the way is deleted where
-- it stands). In the busiest test city a third of all drives were such empty cars.
local vanish_at = setmetatable({}, weak)	-- car -> game time
local watched = setmetatable({}, weak)		-- empty cars to remove once they are off the screen

-- Is a car at this spot on the screen, or close enough to its edge that a part of it could show? When in doubt: yes.
local function on_screen(pos)
	local ok, seen = pcall(function()
		local eye, dir = camera.GetEye(), SetLen(camera.GetDirection(), 100)
		local z = pos:IsValidZ() and pos:z() or terrain.GetHeight(pos)
		if (pos:x() - eye:x()) / 100 * dir:x() + (pos:y() - eye:y()) / 100 * dir:y() + (z - eye:z()) / 100 * dir:z() <= 0 then
			return false	-- behind the camera
		end
		local s = GameToScreen(pos)
		local sx, sy = GameToScreen(point(pos:x() + 500, pos:y(), z)), GameToScreen(point(pos:x(), pos:y() + 500, z))
		if not IsPoint(s) or not IsPoint(sx) or not IsPoint(sy) then return true end	-- the game could not say where on the screen it is
		-- how large 5 m of ground are on the screen at this spot (a car is 5 to 8 m long)
		local span = Max(Max(abs(sx:x() - s:x()), abs(sx:y() - s:y())), Max(abs(sy:x() - s:x()), abs(sy:y() - s:y())))
		local size = UIL.GetScreenSize():size()
		local mx, my = size:x() / 50 + span * 2, size:y() / 50 + span * 2
		return s:x() > -mx and s:x() < size:x() + mx and s:y() > -my and s:y() < size:y() + my
	end)
	if not ok then
		G.errors, G.last_error = G.errors + 1, tostring(seen)
		return true
	end
	return seen
end

local function wrap_speed_rule(orig)
	return function(self, nearby_vehicles, ...)
		local due = vanish_at[self]
		if due or watched[self] then
			if IsValid(self.driver) then
				vanish_at[self], watched[self] = nil, nil
			else
				local late = due and GameTime() >= due
				if late or (watched[self] and not on_screen(self:GetVisualPos())) then
					vanish_at[self], watched[self] = nil, nil
					forget(self)
					if late then G.vanished = G.vanished + 1 else G.unseen = G.unseen + 1 end
					if not late and G.on_unseen then pcall(G.on_unseen, self) end	-- (for the test scripts)
					self:SetCommand("Disapear")	-- the game's own "remove this car" command (its spelling)
					return 0, 0
				end
			end
		end
		local dist_limit, speed_limit = orig(self, nearby_vehicles, ...)
		if G.keep_junctions_clear or G.take_turns then
			local crossroad, dist, rail_id = self.path:GetApproachingCrossroad()
			if not dist or dist >= self.collision_radius + self:GetRadius() then
				if note_of[self] then forget(self) end
			else
				local ok, d, s = pcall(junction_rules, self, crossroad, dist, rail_id, dist_limit, speed_limit)
				if ok then
					dist_limit, speed_limit = d, s
				else
					G.errors, G.last_error = G.errors + 1, tostring(d)
				end
			end
		end
		-- Rule 2, a quick start: the game's own speed-up from standstill takes 0.8 s for the first step, however short
		if G.quick_start and speed_limit > 0 and self.speed < self.min_speed then
			self.speed = self.min_speed
		end
		return dist_limit, speed_limit
	end
end

local function wrap_setdriver(orig)
	return function(self, driver)
		local after, unseen = G.empty_cars_vanish_after, G.empty_cars_vanish_unseen
		if (after or unseen) and not driver and IsValid(self.driver) then
			local dest = self.goto
			if IsValid(dest) and dest:IsKindOf("RoadBase") and IsValid(self.garage) then
				local hidden = unseen and not on_screen(self:GetVisualPos())
				if hidden or (after and after <= 0) then
					-- the game removes a car on the spot when it has no garage to go back to (Cars.lua, end of Goto)
					if hidden then
						G.unseen = G.unseen + 1
						if G.on_unseen then pcall(G.on_unseen, self) end	-- (for the test scripts)
					end
					self:SetGarage(false)
				else
					if after then vanish_at[self] = GameTime() + 2000 + after * 1000 end	-- the game lets it stand 2 s before it drives off
					if unseen then watched[self] = true end
				end
			end
		end
		return orig(self, driver)
	end
end

-- Building exits (switched off). A building lets one car out at a time: the next car's turn starts when the one before is on the
-- road (it has driven out of the door, waited for a gap and driven onto its lane). In the busiest test city a car
-- waited 25 to 30 seconds inside its building for that turn.
local function wrap_exit(orig)
	return function(self, building, ...)
		local pct = G.door_speed
		local old = self.enter_exit_speed
		if pct then self.enter_exit_speed = old * pct / 100 end
		local a, b, c = orig(self, building, ...)
		if pct then self.enter_exit_speed, self.speed = old, old end
		local mode = G.quick_exits
		if mode and IsValid(building) and self.garage == building then
			if mode == "kerb" then
				building:CarExited(self)
			else
				local car, at = self, self:GetVisualPos()
				CreateGameTimeThread(function()
					for i = 1, 80 do
						Sleep(250)
						if not IsValid(car) or not IsValid(building) or car.garage ~= building then return end
						if car:GetVisualPos():Dist2D(at) > 300 then
							building:CarExited(car)
							return
						end
					end
				end)
			end
		end
		return a, b, c
	end
end

-- Rule 5, routes around jams. The game plans every route as the shortest way (Road_FindPath, in the program itself); the one
-- thing it can be told is a list of road pieces to keep off (it uses that for road blocks). Here: how many cars stand
-- on each lane of each road piece is counted every two seconds and averaged; when the shortest way leads along a lane
-- where cars are standing, the route is planned again with all such pieces kept off, and that route is taken unless
-- it is more than half as long again.
local jam_time, jam_version, jam_roads = -100000, false, false
local jam1, jam4 = setmetatable({}, weak), setmetatable({}, weak)	-- road piece -> cars standing on its lane 1 / lane 4, averaged, times 16
local jam_list = {}
local JAM = 40	-- two and a half standing cars

local function update_jams()
	local now = GameTime()
	if now - jam_time < 2000 and now >= jam_time then return end
	jam_time = now
	local version = rawget(_G, "RoadVersion")
	if not jam_roads or jam_version ~= version then
		jam_roads, jam_version = GetObjects{ classes = "RoadSpline", flags = const.efRoad }, version
	end
	local list = {}
	for i = 1, #jam_roads do
		local r = jam_roads[i]
		if IsValid(r) then
			local n1, n4 = 0, 0
			for v, lane in pairs(r.vehicles or nothing) do
				if v.speed < SLOW then
					if lane == 1 then n1 = n1 + 1 else n4 = n4 + 1 end
				end
			end
			local a1 = ((jam1[r] or 0) * 3 + n1 * 16) / 4
			local a4 = ((jam4[r] or 0) * 3 + n4 * 16) / 4
			jam1[r], jam4[r] = a1, a4
			if a1 >= JAM or a4 >= JAM then list[#list + 1] = r end
		end
	end
	jam_list = list
end

local function route_length(path)
	local len = 0
	for i = 1, #path do
		local r = path[i]
		len = len + (r.is_crossroad and 1000 or (r.RoadLength or 5000))
	end
	return len
end

local function jams_on(path)	-- how many pieces of this route have cars standing in the car's own direction
	local n = 0
	for i = 2, #path do
		local r = path[i]
		if not r.is_crossroad then
			local a = (r:Road_GetNeighbours() == path[i - 1]) and jam1[r] or jam4[r]
			if a and a >= JAM then n = n + 1 end
		end
	end
	return n
end

local function way_round(self, orig, direct, from, to, pt, dir, prev)
	update_jams()
	if #jam_list == 0 or jams_on(direct.path) == 0 then return false end
	local stock = self.blocked_roads
	local all = objlist:new()
	for i = 1, #stock do all[#all + 1] = stock[i] end
	for i = 1, #jam_list do
		local r = jam_list[i]
		if r ~= from and r ~= to then all[#all + 1] = r end
	end
	self.blocked_roads = all
	local ok, other = pcall(orig, self, from, to, pt, dir, prev)
	self.blocked_roads = stock
	if ok and other and other.path and route_length(other.path) <= route_length(direct.path) * 3 / 2 + 5000 then return other end
	return false
end

local function wrap_getpath(orig)
	return function(self, from, to, pt, dir, prev, ...)
		local direct = orig(self, from, to, pt, dir, prev, ...)
		if not G.avoid_jams or not direct or not pt or not direct.path then return direct end
		local ok, other = pcall(way_round, self, orig, direct, from, to, pt, dir, prev)
		if not ok then
			G.errors, G.last_error = G.errors + 1, tostring(other)
			return direct
		end
		if other then
			G.rerouted = G.rerouted + 1
			return other
		end
		return direct
	end
end

-- Every car class holds its own copy of a rule, so the new one goes into each of them.
local function put(base, classes, name, wrapper)
	local orig = base[name]
	if not orig then return 0 end
	local new = wrapper(orig)
	local n = 0
	for _, cls in pairs(classes) do
		if type(cls) == "table" and rawget(cls, name) == orig then
			cls[name] = new
			n = n + 1
		end
	end
	if base[name] == orig then base[name] = new end
	return n
end

function T4TrafficApply()
	local base = rawget(_G, "RoadVehicle")
	local classes = rawget(_G, "g_Classes")
	if not base or not classes or rawget(base, "T4TrafficWrapped") then return 0 end
	local n = put(base, classes, "AdjustSpeedToRoadAhead", wrap_speed_rule)
	put(base, classes, "SetDriver", wrap_setdriver)
	put(base, classes, "Exit", wrap_exit)
	local planner = rawget(_G, "RoadTransport")
	if planner and planner.GetPath then planner.GetPath = wrap_getpath(planner.GetPath) end
	if planner and planner.ShouldUseCar then planner.ShouldUseCar = wrap_should_use_car(planner.ShouldUseCar) end
	base.T4TrafficWrapped = true
	return n
end

-- Rule 4, walking instead of queueing. The game sends a person to the nearest garage whenever a car saves more than 50 m of
-- walking, however many cars are waiting to get out of that garage (only above a load of 16 does it skip the garage).
-- Here every car in the queue raises that 50 m by walk_past_queues metres, so the longer the queue, the more of the
-- short trips are walked. The player's own character is left alone.
function wrap_should_use_car(orig)	-- (a local, named near the top of the file)
	return function(self, u, dest, ...)
		local use_car, garage, node = orig(self, u, dest, ...)
		local per_car = G.walk_past_queues
		if use_car and per_car and IsValid(garage) and garage:HasMember("waiting_to_exit") then
			local ok, walk = pcall(function()
				if u:CheckCar() or u:IsKindOf("Avatar") then return false end
				local load = garage:GetLoadCoeficent()
				if load <= 0 then return false end
				local from = IsValid(u.holder) and u.holder or u:GetLogicPos()
				local last = 0
				if node ~= dest then last = IsValid(node) and self:GetDist(node, dest) or node.dist or 0 end
				local saved = self:GetDist(from, dest) - self:GetDist(from, garage) - last
				return saved <= UseCarThreshold + load * per_car * 100
			end)
			if not ok then
				G.errors, G.last_error = G.errors + 1, tostring(walk)
			elseif walk then
				G.walked = G.walked + 1
				return
			end
		end
		return use_car, garage, node
	end
end

-- People take a car when it saves them more than this much walking (Classes/Transport.lua, UseCarThreshold).
function T4TrafficWalking()
	if G.car_must_save and rawget(_G, "UseCarThreshold") then
		UseCarThreshold = G.car_must_save * 100
	end
end

function OnMsg.Autorun()
	local ok, n = pcall(T4TrafficApply)
	pcall(T4TrafficWalking)
	if ok and n and n > 0 then
		local said = {}
		for _, k in ipairs{ "keep_junctions_clear", "quick_start", "take_turns", "turn_after", "give_way_to_moving", "empty_cars_vanish_after", "empty_cars_vanish_unseen", "walk_past_queues", "car_must_save", "quick_exits", "door_speed", "avoid_jams" } do
			said[#said + 1] = k .. " " .. tostring(G[k])
		end
		print("[T4TRAFFIC] traffic rules loaded (" .. n .. " car classes): " .. table.concat(said, ", "))
	elseif not ok then
		print("[T4TRAFFIC] not applied: " .. tostring(n))
	end
end
