-- A built set: buildings, ornaments, paving and people put into a loaded city, only to be photographed.
-- test-scripts/lib/refshots.lua calls this when a views file has `origin`. test-scripts/views/set-entertainment.lua is a set on open
-- ground, test-scripts/views/set-strip.lua one that takes the place of a street's buildings inside the town.
-- Nothing of it is saved: the walk refuses every save (test-scripts/lib/loadsave.lua), and the game is quit afterwards.
--
-- THE SET'S OWN MEASURE. Everything in a set file is in centimeters from `origin`, as on a stage plan with the audience
-- at the bottom: x to the right, y toward the viewer (so the back row has the smallest y), z above the ground at
-- `origin`. `backdrop` is a place on the map that is to stand straight behind the set; the plan is turned to suit.
--   origin = { x, y }, backdrop = { x, y }                      both on the map
--   paving = { { "square1", x1, y1, x2, y2 }, ... }             ground textures (Game/core/Terrain.lua), painted first
--   buildings = { { class, x, y, facing, turn }, ... }          facing: "front", "back", "left" or "right" is where the
--       door looks (door = 2 takes the second door), or where one looks from a bench; { x, y } turns it to that place
--       instead. A number, or nothing, is the model's own angle in degrees, for things with neither. turn: degrees
--       more. Built in this order, and people name a building by its place here.
--   rows = { { from = { x, y }, to = { x, y }, facing = "left", gap = 250, "Casino", { "MovieTheater", door = 2 }, ... } }
--       a street front: each building in turn with its front edge on the line, however deep it is
--   clear = { { x1, y1, x2, y2 }, ... }, keep = { "Class", ... }   for a set inside a town: every building whose middle
--       is in one of those patches is taken away first, except the classes in `keep`
--   people = { ... }                                            see PEOPLE below
--   views = { { name, eye = { x, y, z }, at = { x, y, z } } }   as in the other views files, in the set's measure;
--       { name, street = { x, y, look_x, look_y, pitch } } is first person, standing at x, y and looking at the other place
return function(set, say)
	local S = { built = {}, cast = {}, errors = 0 }
	local origin = point(set.origin[1], set.origin[2])
	local behind = set.backdrop and point(set.backdrop[1], set.backdrop[2]) or point(origin:x(), origin:y() - 10000)
	local b = SetLen(point(behind:x() - origin:x(), behind:y() - origin:y()), 4096)
	-- the plan's x and y on the map, 4096 long. (Seen from above the map has x to the right and y toward the viewer too.)
	local ax, ay = point(-b:y(), b:x()), point(-b:x(), -b:y())
	local ground = terrain.GetHeight(origin)
	local function flat(x, y)
		return point(origin:x() + (x * ax:x() + y * ay:x()) / 4096, origin:y() + (x * ax:y() + y * ay:y()) / 4096)
	end
	local function onto(p) return p:SetZ(terrain.GetHeight(p)) end
	local function spot(x, y) return onto(flat(x, y)) end
	local function way(x, y) return point((x * ax:x() + y * ay:x()) / 4096, (x * ax:y() + y * ay:y()) / 4096) end	-- a direction
	-- the engine's angle (in minutes) of a direction on the map: found by trying, so that no sign has to be known
	local function angle_of(v)
		v = SetLen(point(v:x(), v:y()), 4096)
		local best, at = -2000000000, 0
		local function try(a)
			local r = Rotate(point(4096, 0), a)
			local d = r:x() * v:x() + r:y() * v:y()
			if d > best then best, at = d, a end
		end
		for a = 0, 21540, 60 do try(a) end
		for a = at - 55, at + 55, 5 do try(a) end
		return (at + 21600) % 21600
	end
	local turn = angle_of(ax)	-- what the plan is turned by
	S.spot, S.turn = spot, turn
	local function fail(what, err) S.errors = S.errors + 1 say("SET " .. what .. " failed: " .. tostring(err)) end

	-- a view of the set, in the measure the camera takes
	function S.view(v)
		if v.street then
			local s = v.street
			local p, look = flat(s[1], s[2]), flat(s[3], s[4])
			return { name = v.name, street = { p:x(), p:y(), angle_of(point(look:x() - p:x(), look:y() - p:y())) / 60, s[5] or 0 } }
		end
		if not v.eye then return v end
		local e, a = flat(v.eye[1], v.eye[2]), flat(v.at[1], v.at[2])
		return { name = v.name, eye = { e:x(), e:y(), ground + v.eye[3] }, at = { a:x(), a:y(), ground + v.at[3] } }
	end

	-- BUILDINGS. As the building tool does it (Game/construction.lua, Place and PlaceFinalObject): level the ground,
	-- clear trees and grass, put the finished building down. No construction site, no workers, no money.
	local FACING = { front = { 0, 4096 }, back = { 0, -4096 }, left = { -4096, 0 }, right = { 4096, 0 } }
	local function door_of(o, which)
		if not (o.HasMember and o:HasMember("entrances")) then return false end
		local n, other = 0, false
		for _, one in ipairs(o.entrances or {}) do
			if one.name == "Door" then
				n = n + 1
				if n == (which or 1) then return one.waypoints[#one.waypoints] end
			elseif one.name ~= "Cardoor" and one.waypoints and #one.waypoints > 0 then
				other = other or one.waypoints[#one.waypoints]	-- (a hotel's way in is not called a door)
			end
		end
		return other
	end
	-- chairs and benches say themselves where one sits and which way: the spots named "Useposition" of a building's
	-- tables (Game/GameLib.lua, GetTableSeats) or of a bench
	local function seats_of(o)
		local list = {}
		local function look(part)
			if part:HasSpot("Useposition") then
				local first, last = part:GetSpotRange("Useposition")
				for k = first, last do list[#list + 1] = { pos = part:GetSpotPos(k), angle = part:GetSpotRotation(k) } end
			end
		end
		look(o)
		for k = 1, o:GetNumAttaches() do look(o:GetAttach(k)) end
		return list
	end
	-- Puts one building down and returns it. `where` is its middle on the map; with `front` it is the middle of its
	-- front edge, and the building stands behind that line however deep it is. `where` may be a function: it is
	-- then asked for the place once half the building's width along its front is known (a row needs that).
	local function put(class, where, facing, opts)
		local def = g_Classes[class]
		local o = PlaceObject(class)
		local first = type(where) == "function" and opts.measure_at or where
		o:SetAngle(0) o:SetPos(onto(first))
		local angle = turn + (type(facing) == "number" and facing or 0) * 60
		local to = FACING[facing] and way(FACING[facing][1], FACING[facing][2])
		if type(facing) == "table" then
			local there = flat(facing[1], facing[2])
			to = point(there:x() - first:x(), there:y() - first:y())
		end
		local deep, half = 0, 0
		if to then
			-- the side of the model its door is on, squared off, is turned to where the door is to look
			local door = door_of(o, opts.door)
			local seat = not door and seats_of(o)[1]
			if door then
				local d = o:GetSpotPos(door)
				local dx, dy = d:x() - first:x(), d:y() - first:y()
				local side = abs(dx) >= abs(dy) and point(dx > 0 and 4096 or -4096, 0) or point(0, dy > 0 and 4096 or -4096)
				angle = angle_of(to) - angle_of(side)
				local box = o:GetEntityBBox()
				if side:x() ~= 0 then
					deep, half = side:x() > 0 and box:maxx() or -box:minx(), Max(box:maxy(), -box:miny())
				else
					deep, half = side:y() > 0 and box:maxy() or -box:miny(), Max(box:maxx(), -box:minx())
				end
			elseif seat then
				angle = angle_of(to) - seat.angle
			else
				say("SET " .. class .. " has no door or seat to turn by: put its angle as a number")
			end
			if half == 0 then	-- (for a row: as wide as it is at its widest)
				local box = o:GetEntityBBox()
				half = Max(Max(box:maxx(), -box:minx()), Max(box:maxy(), -box:miny()))
			end
		end
		angle = (angle + (opts.turn or 0) * 60 + 43200) % 21600
		local pos = type(where) == "function" and where(half, deep) or where
		if opts.front and to then
			local unit, back = SetLen(point(to:x(), to:y()), 4096), deep + (opts.back or 0)
			pos = point(pos:x() - unit:x() * back / 4096, pos:y() - unit:y() * back / 4096)
		end
		o:SetAngle(angle)
		SuspendPassEdits()
		o:SetPos(onto(pos))
		if def.change_terrain_height then TerrainFlatten(o, "real") end
		o:SetPos(onto(pos))
		RemoveObjectsAround(o)
		o:SetFlags(const.gofPermanent)
		RemoveGrassAround(o)
		ResumePassEdits()
		if o.HasMember and o:HasMember("OnBuildMenuPlace") then o:OnBuildMenuPlace() end
		if o:IsKindOf("Building") then Msg("PlaceObject", o) end
		if set.survey then	-- where each thing ended up and where its doors look, in the set's measure
			local line = "SET " .. class .. " angle " .. angle / 60 .. " half " .. half .. " deep " .. deep
			if o.HasMember and o:HasMember("entrances") then
				for _, one in ipairs(o.entrances or {}) do
					if one.name == "Door" then
						local d = o:GetSpotPos(one.waypoints[#one.waypoints])
						local dx, dy = d:x() - pos:x(), d:y() - pos:y()
						line = line .. " door " .. (dx * ax:x() + dy * ax:y()) / 4096 .. "," .. (dx * ay:x() + dy * ay:y()) / 4096
					end
				end
			end
			say(line)
		end
		return o
	end
	local function build(i, entry)
		local class = entry[1]
		if not g_Classes[class] then fail("building " .. i .. " " .. tostring(class), "no such class") return end
		S.built[i] = put(class, flat(entry[2], entry[3]), entry[4], { turn = entry[5], door = entry.door, front = entry.front, back = entry.back })
	end
	-- A ROW of fronts along a line, as on a street.
	local function row(r)
		local a, b = flat(r.from[1], r.from[2]), flat(r.to[1], r.to[2])
		local along, at, gap = SetLen(point(b:x() - a:x(), b:y() - a:y()), 4096), 0, r.gap or 250
		for _, item in ipairs(r) do
			local class = type(item) == "table" and item[1] or item
			local opts = type(item) == "table" and item or {}
			if not g_Classes[class] then
				fail("row building " .. tostring(class), "no such class")
			else
				local ok, o = pcall(put, class, function(half)
					local mid = at + half
					at = at + 2 * half + gap
					return point(a:x() + along:x() * mid / 4096, a:y() + along:y() * mid / 4096)
				end, r.facing, { door = opts.door, front = true, back = opts.back, measure_at = a })
				if ok then S.built[#S.built + 1] = o else fail("row building " .. class, o) end
				Sleep(30)
			end
		end
		say("SET row of " .. #r .. ": " .. (at - gap) / 100 .. " m used of " .. a:Dist2D(b) / 100)
	end
	-- CLEARING, for a set inside a town: as the demolish tool does it in the end (Game/Classes/Buildings/Building.lua,
	-- SetDemolishing), without the wait and without rubble.
	function S.clear()
		local keep, gone = {}, 0
		for _, class in ipairs(set.keep or {}) do keep[class] = true end
		for _, o in ipairs(GetObjects{ classes = "Building", area = "realm" } or {}) do
			if IsValid(o) and not keep[o.class] then
				local p = o:GetPos()
				local dx, dy = p:x() - origin:x(), p:y() - origin:y()
				local x, y = (dx * ax:x() + dy * ax:y()) / 4096, (dx * ay:x() + dy * ay:y()) / 4096
				for _, c in ipairs(set.clear) do
					if abs(dx) < 400000 and abs(dy) < 400000 and x >= Min(c[1], c[3]) and x <= Max(c[1], c[3]) and y >= Min(c[2], c[4]) and y <= Max(c[2], c[4]) then
						local ok, err = pcall(function()
							rawset(o, "place_ruins", false)
							Msg("DemolishObject", o)
							DoneObject(o)
						end)
						if ok then gone = gone + 1 else fail("clearing " .. tostring(o.class), err) end
						if gone % 5 == 0 then Sleep(30) end
						break
					end
				end
			end
		end
		say("SET cleared " .. gone .. " buildings")
	end
	function S.build()
		local got = 0
		-- the game's own switch (Game/Classes/Buildings/ShackImpl.lua): the staff of a new place far from town would
		-- put their shacks up right beside it
		if rawget(_G, "ShacksDisabled") ~= nil then ShacksDisabled = true end
		if set.clear then S.clear() Sleep(500) end
		for _, patch in ipairs(set.paving or {}) do
			local ok, err = pcall(function()
				local kind = GetTerrainTextureIndex(patch[1])
				local x1, y1, x2, y2 = Min(patch[2], patch[4]), Min(patch[3], patch[5]), Max(patch[2], patch[4]), Max(patch[3], patch[5])
				for y = y1, y2, 250 do
					for x = x1, x2, 250 do terrain.SetTypeCircle(flat(x, y), 300, kind) end
				end
			end)
			if not ok then fail("paving " .. tostring(patch[1]), err) end
		end
		for i, entry in ipairs(set.buildings or {}) do
			local ok, err = pcall(build, i, entry)
			if not ok then fail("building " .. i .. " " .. tostring(entry[1]), err) end
			if S.built[i] then got = got + 1 end
			if i % 6 == 0 then Sleep(50) end
		end
		for _, r in ipairs(set.rows or {}) do
			local before = #S.built
			row(r)
			got = got + #S.built - before
		end
		say("SET built " .. got .. ", turned by " .. turn / 60 .. " degrees, ground " .. ground)
		return got
	end

	-- The signs the game hangs over a place with no staff or no power are not for a photograph: those of the set,
	-- and those of the town around it (a place whose workers lived in a house that was cleared has one too).
	function S.tidy()
		local n = 0
		for _, o in ipairs(GetObjects{ classes = "Building", area = "realm" } or {}) do
			for k = 1, IsValid(o) and o:GetNumAttaches() or 0 do
				local part = o:GetAttach(k)
				if IsValid(part) and part:IsKindOf("PropertyIcon") then part:ClearEnumFlags(const.efVisible) n = n + 1 end
			end
		end
		say("SET signs hidden " .. n)
	end

	-- PEOPLE. Stand-ins: plain objects that wear a person's model. They are nobody: no home, no job, no thoughts, and
	-- they stay where they are put, whether the game runs or not. Put in `people`, each line one of
	--   { "chat", x, y, n }               n people in a ring, turned to each other, one of them talking
	--   { "stroll", x, y, heading, n }    n side by side in mid-step; heading in degrees, 0 to the right, 90 to the viewer
	--   { "watch", x, y, tx, ty, n }      n standing loosely, all looking at (tx, ty): a line at a door, an audience
	--   { "one", x, y, model, state, heading }   one figure exactly; heading as above, or { tx, ty } to look at
	--   { "sit", building, n }            n at the tables or benches of that building (its number in `buildings`);
	--                                     "*" for the building is every one that has seats, n at each
	--   { "doors", n }                    a knot of up to n people before the door of every building of the set
	--   { "mingle", x1, y1, x2, y2, n }   n spread over that patch as they come: pairs and threes talking, some walking
	--       along it, one or two alone. It keeps clear of the people before it in the list, not of buildings.
	-- and `models = { ... }` in a line names who may be in it (the names are the game's entities).
	local FOLK = { "Tourist_M", "Tourist_F", "EcoTourist_M", "EcoTourist_F", "SpringBreak_Tourist_M", "SpringBreak_Tourist_F",
		"TouristSlob_M", "TouristSlob_F", "Student_M", "Student_F", "Journalist_F", "Banker", "Professor", "Teacher",
		"Shopkeeper", "Bureaucrat_F", "Doctor", "Retiree_M", "Retiree_F", "Engineer", "Attendant" }
	local seed = set.seed or 4711
	local function roll(n)	-- 1 to n, the same every time (the pictures are to come out alike)
		seed = (seed * 171) % 30269
		return seed % n + 1
	end
	local forward = (set.forward or 0) * 60	-- the angle a person's model looks along when its own angle is 0
	local lens = {}	-- where a first person view is taken from, and the two steps before it: nobody stands there
	local function stand_in(model, pos, angle, state)
		for i = 1, #lens do
			if abs(lens[i]:x() - pos:x()) < 170 and abs(lens[i]:y() - pos:y()) < 170 then return false end
		end
		local o = PlaceObject("Shapeshifter")
		o:ChangeEntity(model)
		o:SetPos(pos)
		o:SetAngle((angle + 43200) % 21600)
		if state and o:HasState(state) then o:SetState(state) elseif o:HasState("idle") then o:SetState("idle") end
		local long = o:GetAnimDuration()
		if long and long > 1 then o:SetAnimPhase(1, roll(long) - 1) end
		S.cast[#S.cast + 1] = o
		return o
	end
	local checked = {}	-- a list of models with the names the game does not have left out
	local function pick(line)
		local list = line.models or set.models or FOLK
		if not checked[list] then
			local good = {}
			for _, model in ipairs(list) do
				if IsValidEntity(model) then good[#good + 1] = model else say("SET nobody looks like " .. tostring(model)) end
			end
			checked[list] = #good > 0 and good or { "Tourist_M" }
		end
		list = checked[list]
		return list[roll(#list)]
	end
	local taken = {}	-- where a group stands already
	local function claim(p) taken[#taken + 1] = p end
	local function free(p, room)
		for i = 1, #taken do
			if abs(taken[i]:x() - p:x()) < room and abs(taken[i]:y() - p:y()) < room then return false end
		end
		return true
	end
	local function facing(from, to) return angle_of(point(to:x() - from:x(), to:y() - from:y())) + forward end
	local function along(h) return way(cos((h or 0) * 60), sin((h or 0) * 60)) end	-- a heading in degrees as a direction on the map
	local function heading_of(h) return angle_of(along(h)) + forward end
	local STANDING = { "idle", "idle", "idle2", "idle2", "idle3", "talk" }
	local SITTING = { "sitIdle", "sitEat1", "sitDrink", "sitTalk", "sitIdle1", "sitEat2", "sitIdle2" }
	local cast = {}
	function cast.chat(line)
		local x, y, n = line[2], line[3], line[4] or 2
		local mid = flat(x, y)
		claim(mid)
		local start, reach = roll(360), 45 + n * 12
		for i = 1, n do
			local at = Rotate(point(reach + roll(14), 0), (start + (i - 1) * 360 / n + roll(24)) * 60)
			local p = point(mid:x() + at:x(), mid:y() + at:y())
			stand_in(pick(line), onto(p), facing(p, mid), i == 1 and "talk" or STANDING[roll(#STANDING)])
		end
	end
	function cast.stroll(line)
		local x, y, h, n = line[2], line[3], line[4] or 0, line[5] or 2
		local a = heading_of(h)
		local side = along(h + 90)	-- to one side of the way they go
		claim(flat(x, y))
		for i = 1, n do
			local off = (i - 1) * 62 - (n - 1) * 31
			local p = flat(x, y)
			p = point(p:x() + side:x() * off / 4096 + roll(16) - 8, p:y() + side:y() * off / 4096 + roll(16) - 8)
			stand_in(pick(line), onto(p), a + (roll(9) - 5) * 60, "walk")
		end
	end
	local function crowd(mid, to, n, line)	-- n standing loosely around `mid`, looking at `to` (both on the map)
		claim(mid)
		for i = 1, n do
			local at = Rotate(point(35 + roll(20) + (i - 1) * 28, 0), (roll(360) + i * 137) * 60)
			local p = point(mid:x() + at:x(), mid:y() + at:y())
			stand_in(pick(line), onto(p), facing(p, to) + (roll(21) - 11) * 60, line.state or STANDING[roll(#STANDING)])
		end
	end
	function cast.watch(line)
		crowd(flat(line[2], line[3]), flat(line[4], line[5]), line[6] or 3, line)
	end
	function cast.doors(line)
		for _, o in pairs(S.built) do
			local door = IsValid(o) and door_of(o, 1)
			if door then
				local d, mid = o:GetSpotPos(door), o:GetPos()
				local out = SetLen(point(d:x() - mid:x(), d:y() - mid:y()), 260)
				local n = roll(line[2] or 5)
				if n > 1 then crowd(point(d:x() + out:x(), d:y() + out:y()), d, n, line) end
			end
		end
	end
	function cast.one(line)
		local x, y, model, state, h = line[2], line[3], line[4], line[5], line[6]
		local p = flat(x, y)
		local a = type(h) == "table" and facing(p, flat(h[1], h[2])) or heading_of(h)
		claim(p)
		stand_in(model, onto(p), a, state)
	end
	function cast.mingle(line)
		local x1, y1, x2, y2 = Min(line[2], line[4]), Min(line[3], line[5]), Max(line[2], line[4]), Max(line[3], line[5])
		local left, tries = line[6] or 6, 0
		local length = (x2 - x1) >= (y2 - y1) and 0 or 90	-- the way the patch runs
		while left > 0 and tries < 400 do
			tries = tries + 1
			local x, y = x1 + roll(x2 - x1 + 1) - 1, y1 + roll(y2 - y1 + 1) - 1
			if free(flat(x, y), 230) then
				local kind = roll(10)
				if left == 1 or kind == 10 then
					cast.one{ "one", x, y, pick(line), STANDING[roll(#STANDING)], roll(360) }
					left = left - 1
				elseif kind <= 6 then
					local n = Min(left, kind <= 3 and 2 or kind <= 5 and 3 or 4)
					cast.chat{ "chat", x, y, n, models = line.models }
					left = left - n
				else
					local n = Min(left, kind == 9 and 3 or kind == 8 and 1 or 2)
					cast.stroll{ "stroll", x, y, length + (roll(2) - 1) * 180 + roll(41) - 21, n, models = line.models }
					left = left - n
				end
			end
		end
		if left > 0 then say("SET mingle: no room for " .. left .. " more") end
	end
	local function seat(o, n, line)
		local seats = seats_of(o)
		local bench = #seats > 0 and #seats <= 3
		for i = 1, Min(n, #seats) do
			local one = table.remove(seats, roll(#seats))
			stand_in(pick(line), one.pos, one.angle, line.state or (bench and "sitBenchIdle") or SITTING[roll(#SITTING)])
		end
		return #seats
	end
	function cast.sit(line)
		if line[2] == "*" then
			for _, o in pairs(S.built) do if IsValid(o) then seat(o, line[3] or 2, line) end end
			return
		end
		local o = S.built[line[2]]
		if not IsValid(o) then say("SET sit: building " .. tostring(line[2]) .. " is not there") return end
		seat(o, line[3] or 2, line)
	end
	function S.people()
		-- nobody stands where a first person view is taken from, nor right in front of it
		for _, v in ipairs(set.views or {}) do
			if v.street then
				local p, look = flat(v.street[1], v.street[2]), flat(v.street[3], v.street[4])
				local ahead = SetLen(point(look:x() - p:x(), look:y() - p:y()), 220)
				for step = 0, 2 do
					local spot = point(p:x() + step * ahead:x(), p:y() + step * ahead:y())
					claim(spot)
					lens[#lens + 1] = spot
				end
			end
		end
		for i, line in ipairs(set.people or {}) do
			local how = cast[line[1]]
			local ok, err = true, "no such kind"
			if how then ok, err = pcall(how, line) end
			if not how or not ok then fail("people " .. i .. " " .. tostring(line[1]), err) end
		end
		say("SET people " .. #S.cast)
		return #S.cast
	end

	-- the lie of the land around `origin`, for laying out a set: a file with one letter for every 5 m, north being
	-- the backdrop. Digits are meters above or below the origin's ground (9 for more), # is rock or water or a building.
	function S.survey(file, reach)
		local f = io.open(file, "w")
		if not f then return end
		reach = reach or 15000
		f:write("origin " .. origin:x() .. " " .. origin:y() .. " ground " .. ground .. ", turned " .. turn / 60 .. " degrees; x from " .. -reach .. " to " .. reach ..
			" left to right, y from " .. -reach .. " (top, the backdrop) to " .. reach .. ", a letter for 5 m\n")
		for y = -reach, reach, 500 do
			local row = {}
			for x = -reach, reach, 500 do
				local p = flat(x, y)
				local c = "#"
				if terrain.IsPointInBounds(p) and terrain.IsPassable(p) and not terrain.IsPointUnderWater(p) then
					local d = abs(terrain.GetHeight(p) - ground) / 100
					c = (x == 0 and y == 0) and "O" or (d == 0 and ".") or tostring(Min(d, 9))
				end
				row[#row + 1] = c
			end
			f:write(table.concat(row) .. "  " .. y .. "\n")
		end
		f:close()
	end

	function S.strike()
		for _, o in ipairs(S.cast) do if IsValid(o) then DoneObject(o) end end
		S.cast = {}
	end
	return S
end
