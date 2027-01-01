-- t4walk.lua - part of "Tropico 4 Megamod"
--
-- First person. Two ways in:
--   * walk the city: "First Person" in the pause menu, or the F key. It starts where the player last clicked. The way is
--     free up any slope and into any place where the island's people stay in sight; the walls of houses hold.
--   * a person's eyes: "First Person" at the foot of a citizen's, a tourist's or El Presidente's window, or F while
--     one of them is selected. The view goes where they go, on foot and by car, with their thoughts in a box at the side.
-- The game's interface fades out on the way in and back in on the way out. Its messages still come up over the view, as
-- they always do. Escape, or a tap on the gray word in the corner, opens a small menu: Exit, or No Interruptions. That
-- one saves the game and then keeps the screen empty: messages wait until the player leaves. The city goes on as ever,
-- disasters and all, for they are worth seeing from the street. Escape then asks whether to leave.
--
-- The game's films (a tsunami, the space shuttle) need the camera for themselves: first person makes room, and goes on
-- at the same spot when the film is over. The volcano's film only shows the volcano, so that one is left out. An
-- earthquake is felt here too, as strongly as Mod Options has it (t4rules.lua calls G.shake).
--
-- How it is done. The game has a second camera without the limits of the usual one, cameraMax; its own films use it
-- (Classes/Volcano.lua, SetCam and RestoreCam). While that one is active the usual camera (cameraRTS) rests, and
-- with it the rule that turns buildings see-through (HGE/CameraMakeTransparent.lua). This file moves cameraMax once a
-- frame. The films hide the interface with EnterInGameCutScene (Classes/Disasters.lua), which is not used here, for two
-- reasons: the game's messages are part of the interface and would be hidden too, and it leaves its mark in saved
-- games, so that a game saved in first person would open without an interface. Here the interface stays, and the
-- things in it are hidden one by one (hud_off).
--
-- Everything that has to be put back afterwards is in one table, G.state, and finish() puts it back: at the end,
-- after an error, when one of the game's films starts, and when the map goes away. While the game writes a save (its
-- messages Presave and Postsave) nothing of this is on the map or in the game's own tables.
--
-- Lengths are in centimeters (100 = 1 m), angles in minutes (60 = 1 degree), times in thousandths of a second. The
-- game's Lua has whole numbers only, so positions and angles are kept in 64ths (FINE), or slow steps would be lost.

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4WALK")
if not G then
	G = { state = false, resume = false, click = false, errors = 0, links = setmetatable({}, { __mode = "k" }) }
	rawset(_G, "g_T4WALK", G)
end
local function default(k, v) if G[k] == nil then G[k] = v end end
default("key", "F")			-- the key; false = none. A key that something else uses is left alone
default("walk", 500)			-- how fast one walks, per second
default("run", 1400)			-- and with Shift held
default("eye", 200)			-- how high the eyes are (the game draws its people a quarter larger than life)
default("eye_car", 105)		-- and in a car: a camera just above the headlights, this high
default("car_ahead", -20)	-- and this far before the end of the front bumper (below 0: behind it)
default("mouse", 150)			-- how far the view turns when the mouse crosses the whole screen, in degrees
default("near", "0.3")		-- nothing closer to the eye than this is drawn, in meters (the game has 1.5)
default("glide_in", 1700)	-- how long the way down takes
default("glide_out", 1400)	-- and the way back up
default("fade", 350)			-- how long the interface takes to fade
default("look_rest", 2500)	-- a citizen's view turns straight ahead again when the mouse has been still for this long
-- How softly the view follows, in thousandths of a second: about how far behind it is. Larger is softer.
default("soft_foot", 450)		-- somebody on foot
default("soft_foot_up", 900)	-- and their ups and downs: no dip for every curb
default("soft_foot_turn", 1000)
default("soft_car", 150)		-- a car (the camera is on the car, so it keeps close)
default("soft_car_up", 500)
default("soft_car_turn", 650)
-- What the view goes after is eased too, before the spring: a turn then begins gently, and a little wiggle hardly shows.
default("ease_foot", 300)		-- where somebody on foot is
default("ease_foot_turn", 450)	-- which way they face
default("ease_car_turn", 200)	-- and a car
default("soft_walk_up", 350)	-- the player's own walk: ups and downs
default("indoors", 3000)		-- somebody who goes into a building is waited for this long
default("garage", 9000)		-- and this long in a garage, where people get into a car or out of one
default("new_thought", 20)	-- seconds until something else comes to mind
default("lines", 6)			-- how many thoughts the box shows at most
default("save_name", "firstperson.sav")	-- the save made for No Interruptions; each one takes the place of the last

-- The player's language: T(text) is the text in the language the game is set to, or in English if there is none for it. The
-- words stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
local function language()
	if G.test_language ~= nil then return G.test_language end	-- (only a test sets this)
	if rawget(_G, "g_T4Tongue") then return rawget(_G, "g_T4Tongue") end	-- (t4_lang.lua)
	local ok, name = pcall(rawget(_G, "GetLanguage"))
	return ok and type(name) == "string" and name or ""
end
local function T(text)
	local words = WORDS[string.lower(language())]
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(language(), shown, text) or shown
end

local FINE = 64
local TURN = 360 * 60

local function failed(where, err)
	G.errors = G.errors + 1
	G.last_error = where .. ": " .. tostring(err)
	print("[T4WALK] " .. G.last_error)
end
local function known(name) return rawget(_G, name) end

---------------------------------------------------------------------------------------------------
-- numbers

-- an angle between half a turn to one side and half a turn to the other
local function norm(a)
	a = a % TURN
	if a < 0 then a = a + TURN end
	if a >= TURN / 2 then a = a - TURN end
	return a
end
-- 0 to 1000 in, 0 to 1000 out, slow at both ends
local function ease(t)
	t = Clamp(t, 0, 1000)
	return t * t / 1000 * (3000 - 2 * t) / 1000
end
local function between(a, b, part)
	local d = b - a
	local way = abs(d)
	way = way / 1000 * part + way % 1000 * part / 1000
	return d < 0 and a - way or a + way
end
-- the part of the way to go in this frame when something is caught up with softly: most of it within `time`
-- (the length of a frame, dt, is in 64ths of a thousandth of a second here and in glide: see steady)
local function catch_up(dt, time) return Min(1000, dt * 1000 / (Max(time, 1) * FINE)) end
local function toward(a, b, part)	-- (reckoned with the distance, never with a number below zero: Luas differ in how they round those)
	local d = b - a
	local way = abs(d)
	if way < 8 then return b end
	way = Max(1, way / 1000 * part + way % 1000 * part / 1000)
	return d < 0 and a - way or a + way
end
-- a direction in 64ths, between half a turn to one side and half a turn to the other
local function norm_fine(a)
	local whole = TURN * FINE
	while a >= whole / 2 do a = a - whole end
	while a < -whole / 2 do a = a + whole end
	return a
end

-- Something moves, and the view follows it like a weight on a soft spring: it starts gently, stops gently and never
-- swings past. x and v are where the view is and how fast it goes (per second), and both come back; `time` is about how
-- far behind it is, in thousandths of a second. The usual formula for this (Game Programming Gems 4, 1.10), in whole
-- numbers. More than `most` behind and it only sees that much of the way, so long ways are taken at an even speed.
local function glide(x, v, goal, dt, time, most)
	local off = Clamp(x - goal, -most, most)
	local r = 2000 * dt / time	-- (in 64ths, as dt)
	local square = (r / 8) * (r / 8) / 1000
	local fade = 8000000 / 1000 * 64000 / (64000 + r + square * 48 / 100 + square * (r / FINE) / 1000 * 235 / 1000)
	local go = MulDivRound(v + MulDivRound(off, 2000, time), dt, 1000 * FINE)
	local x2 = x - off + MulDivRound(off + go, fade, 8000)
	return x2, MulDivRound(v - MulDivRound(go, 2000, time), fade / 8, 1000)
end
local FAR = 1000 * FINE	-- `most` for a way: 10 m

-- How long this frame is, for whatever moves the view, in 64ths of a thousandth of a second. The game's clock goes on in
-- steps of about 5 thousandths: pictures that come evenly every 14.5 are told as 10, then 16, then 23 long (measured).
-- With those lengths the view went now too far, now not far enough, about 30 percent from one picture to the next, and the
-- whole street juddered. So it goes by the usual length of the last frames, and what the clock says more or less is made
-- up for bit by bit. Both clocks stay together.
local EVEN, REPAY = 16, 16
local function steady(S, dt)
	dt = dt * FINE
	local even = S.even
	if not even then S.even, S.owed = dt, 0 return dt end
	even = even + (dt - even) / EVEN
	local owed = Clamp(S.owed + dt - even, -250 * FINE, 250 * FINE)
	local len = Clamp(even + owed / REPAY, even / 2, even * 2)
	S.even, S.owed = even, owed - (len - even)
	return len
end

-- a point turned by an angle in 64ths of a minute
local function turned(p, angle)
	local whole = TURN * FINE
	angle = norm_fine(angle)
	if angle < 0 then angle = angle + whole end
	local a, b, rest = Rotate(p, angle / FINE), nil, angle % FINE
	if rest == 0 then return a:x(), a:y() end
	b = Rotate(p, angle / FINE + 1)
	return a:x() + (b:x() - a:x()) * rest / FINE, a:y() + (b:y() - a:y()) * rest / FINE
end
-- 20 m along a direction, in thousandths of a centimeter: yaw on the ground, pitch up and down, both in 64ths
local function ahead(yaw, pitch)
	local flat, up = turned(point(2000000, 0), pitch)
	local x, y = turned(point(flat, 0), yaw)
	return x, y, up
end
local function thousandths(n)	-- of a centimeter, from 64ths
	local way = abs(n)
	way = way / FINE * 1000 + way % FINE * 1000 / FINE
	return n < 0 and -way or way
end
local function yaw_pitch(from, to)
	local dx, dy, dz = to:x() - from:x(), to:y() - from:y(), to:z() - from:z()
	local flat = point(dx, dy):Len()
	local yaw = flat > 0 and CalcOrientation(point(0, 0), point(dx, dy)) or 0
	return norm(yaw), Clamp(norm(CalcOrientation(point(0, 0), point(flat, dz))), -80 * 60, 80 * 60)
end

---------------------------------------------------------------------------------------------------
-- the ground

local function ground(x, y, last)
	local p = point(x, y)
	local h = terrain.GetHeight(p)
	-- a pavement, a pier or a bridge, but not a roof
	local ok, w = pcall(rawget(_G, "GetWalkableZ"), p)
	if ok and type(w) == "number" and w > h and w < h + 3000 and w <= (last or h) + 120 then return w end
	return h
end

-- How high somebody stands: the height the game draws them at. A step up or down on the way is in it; what lies beside
-- the way is not. (GetVisualPos leaves the height out for whoever simply stands on the ground, and the fine one has it
-- only while they move.)
local function stands_at(S, thing, pos)
	local x, y = pos:x(), pos:y()
	local h = terrain.GetHeight(point(x, y))
	local ok, z = pcall(function() return thing:GetVisualPosPrecise(1):z() end)
	if ok and type(z) == "number" and z > h - 300 and z < h + 5000 then
		S.stood_x, S.stood_y, S.stood_z = x, y, z
		return z
	end
	z = pos:z()
	if z then return z end
	if S.stood_z and abs(S.stood_x - x) + abs(S.stood_y - y) < 30 then return S.stood_z end
	return ground(x, y, S.floor)
end

-- Where the player may walk: wherever the island's people stay in sight. They walk about in a water park, at the pool, at
-- the zoo, on a farm or a plantation, so the player does too, straight through a hedge or a slide. In a house they are
-- taken off the map at the door (Units/Unit.lua, SetHolder), and behind that door there is nothing to see: its walls
-- hold. Any slope can be climbed. The sea is the end of the walk, except on a pier.
local OPEN_KINDS = { ["Tourist Attractions"] = true, ["Luxury Attractions"] = true, Landmarks = true, ["Farms & Mines"] = true }
local OPEN = { Zoo = true, GourmetRestaurant = true, MuseumOfModernArt = true, SportsComplex = true,
	GarbageDump = true, WindTurbine = true, SolarPlant = true, Substation = true, AncientRuins = true, ExcavationSite = true, ColonialFort = true }
-- Under the piers of a dock is a strip of sand nobody walks on, below a deck that has no underside, and the deck reaches
-- farther out than the boxes. There the player goes where the dockers go, which is all of the yard, and nowhere else.
local PIERS = { Dock = true, PassengerDock = true }
local HOUSES = { IslandTourOffice = true, Museum = true, VoodooManor = true, NationalShelter = true, Supermarket = true }	-- in an open kind, but no less a house

local function open_to_all(class)
	local def = rawget(_G, "g_Classes") and g_Classes[class]
	if not def or type(def.category) ~= "string" then return true end	-- (a field, a building site)
	return OPEN[class] or OPEN_KINDS[def.category] and not HOUSES[class] or false
end
G.open_to_all = open_to_all	-- (for the tests)

-- The walls are the boxes a building's scaffolding is put up in: for each three corners, the last one with the height.
local box_cache = {}
local function boxes_of(bld)
	local entity, state = bld:GetEntity(), bld:GetState()
	local key = tostring(entity) .. " " .. tostring(state)
	if not box_cache[key] then
		local corners, boxes = GetSurfacesAsBoxes(entity, state, EntitySurfaces.ScafHeight) or {}, {}
		for i = 1, #corners - 2, 3 do
			local flat = {}
			for k = 0, 2 do flat[k + 1] = point(corners[i + k]:x(), corners[i + k]:y(), 0) end
			boxes[#boxes + 1] = flat
		end
		box_cache[key] = boxes
	end
	return box_cache[key]
end

local AROUND = 3000	-- the walls this near are kept at hand, and looked for again after half of the way or two seconds
local function find_walls(x, y)
	local walls = {}
	for class, list in pairs(rawget(_G, "ClassBuildingsLists") or {}) do
		if not open_to_all(class) then
			for _, bld in ipairs(list) do
				local at = IsValid(bld) and bld:GetPos()
				local radius = at and bld:GetRadius() or 0
				if at and at ~= InvalidPos() and abs(at:x() - x) < AROUND + radius and abs(at:y() - y) < AROUND + radius then
					local boxes = PIERS[class] and {} or boxes_of(bld)
					for _, b in ipairs(boxes) do
						local p, q, c = bld:GetRelativePoint(b[1]), bld:GetRelativePoint(b[2]), bld:GetRelativePoint(b[3])
						local w = { x = c:x(), y = c:y(), ux = p:x() - c:x(), uy = p:y() - c:y(), vx = q:x() - c:x(), vy = q:y() - c:y() }
						w.u, w.v = point(w.ux, w.uy):Len(), point(w.vx, w.vy):Len()
						if w.u > 0 and w.v > 0 then walls[#walls + 1] = w end
					end
					if #boxes == 0 then walls[#walls + 1] = { x = at:x(), y = at:y(), r = radius } end	-- (a shack or a dock: all of it)
				end
			end
		end
	end
	return walls
end
local function in_a_house(x, y)
	local W = G.walls
	if not W or abs(W.x - x) + abs(W.y - y) > AROUND / 2 or abs(RealTime() - W.t) > 2000 then
		local ok, found = pcall(find_walls, x, y)
		if not ok then
			if not G.walls_failed then G.walls_failed = true print("[T4WALK] the walls around the player were not found: " .. tostring(found)) end
			found = false	-- (then whatever the game's own people cannot walk on is a wall)
		end
		W = { x = x, y = y, t = RealTime(), list = found }
		G.walls = W
	end
	if not W.list then return true end
	for i = 1, #W.list do
		local w = W.list[i]
		local dx, dy = x - w.x, y - w.y
		if w.r then
			if point(dx, dy):Len() < w.r then return true end
		else
			local pu, pv = (dx * w.ux + dy * w.uy) / w.u, (dx * w.vx + dy * w.vy) / w.v
			if pu > 0 and pu < w.u and pv > 0 and pv < w.v then return true end
		end
	end
	return false
end

local function passable(x, y)
	local p = point(x, y)
	if not terrain.IsPointInBounds(p) then return false end
	if terrain.IsPassable(p) then return true end
	if terrain.IsPointUnderWater(p) then
		local ok, w = pcall(rawget(_G, "GetWalkableZ"), p)
		if not (ok and type(w) == "number" and w > terrain.GetWaterHeight(p)) then return false end
	end
	return not in_a_house(x, y)
end

-- one step from x, y (in 64ths). Where a wall is in the way, along the wall.
local SIDEWAYS = { 0, 1000, 20, 940, -20, 940, 40, 766, -40, 766, 60, 500, -60, 500, 80, 174, -80, 174 }
local function step(x, y, dx, dy)
	if dx == 0 and dy == 0 then return x, y, true end
	local stuck = not passable(x / FINE, y / FINE)	-- (then every way out is open)
	for i = 1, #SIDEWAYS, 2 do
		local d = Rotate(point(dx, dy), SIDEWAYS[i] * 60)
		local nx, ny = x + d:x() * SIDEWAYS[i + 1] / 1000, y + d:y() * SIDEWAYS[i + 1] / 1000
		if stuck then
			if terrain.IsPointInBounds(point(nx / FINE, ny / FINE)) then return nx, ny, true end
		else
			local feel = SetLen(d, 45 * FINE)	-- the wall itself stays half a step away, or the eye would be in it
			local fx, fy = (nx + feel:x()) / FINE, (ny + feel:y()) / FINE
			if passable(nx / FINE, ny / FINE) and passable(fx, fy) then
				return nx, ny, true
			end
		end
	end
	return x, y, false
end

-- where to start: the last click, if it is anywhere near what is on the screen; or the middle of the screen
local function start_spot()
	local eye, look = cameraRTS.GetPosLookAt()
	local spot, click = look, G.click
	if click then
		local far = Max(12000, 2 * point(eye:x() - look:x(), eye:y() - look:y()):Len())
		if point(click:x() - look:x(), click:y() - look:y()):Len() <= far then spot = click end
	end
	local x, y = spot:x(), spot:y()
	if not passable(x, y) and known("GetPassablePointNearby") then
		local ok, near = pcall(GetPassablePointNearby, point(x, y))
		if ok and near and IsPoint(near) and near ~= InvalidPos() and terrain.IsPointInBounds(near) then
			x, y = near:x(), near:y()
		end
	end
	return x, y
end

---------------------------------------------------------------------------------------------------
-- the person whose eyes these are

local function valid(o) return o and IsValid(o) end

-- "foot" or "car" and the thing that moves; "inside" and the building; "gone"
local function whereabouts(who)
	if not valid(who) or IsDead(who) then return "gone" end
	local car = who.car
	if valid(car) and car:GetPos() ~= InvalidPos() then return "car", car end
	if valid(who.holder) then return "inside", who.holder end
	if who:GetPos() == InvalidPos() then return "inside", false end
	return "foot", who
end

local function head_height(who, floor)
	local ok, h = pcall(function()
		if not who:HasSpot("Head") then return end
		return who:GetSpotPos(who:GetSpotBeginIndex("Head")):z() - floor
	end)
	local child = false
	pcall(function() child = who.is_child end)
	-- (it is measured once, and they may be bending down just then)
	if ok and type(h) == "number" and h >= 60 and h <= 260 then return child and Max(h, 100) or Max(h, 160) end
	return child and 140 or G.eye
end

-- What is around the eye is not drawn: the person, or the car. This is how much of a thing one view draws, which
-- the game uses for see-through buildings; it is not the thing's own opacity.
local function show_all(o, percent)
	if not valid(o) then return end
	for v = 1, camera.GetViewCount() do o:SetViewOpacity(v, percent) end
	local parts = o:GetAttaches()
	for i = 1, parts and #parts or 0 do
		if valid(parts[i]) then
			for v = 1, camera.GetViewCount() do parts[i]:SetViewOpacity(v, percent) end
		end
	end
end
local function hide(S, o)
	if S.hidden and S.hidden ~= o then
		pcall(show_all, S.hidden, 100)
		S.hidden = false
	end
	if o and not S.saving and (S.hidden ~= o or S.now - S.hidden_at > 500) then	-- (again and again: people pick things up)
		S.hidden, S.hidden_at = o, S.now
		show_all(o, 0)
	end
end

---------------------------------------------------------------------------------------------------
-- the mouse

-- The pointer's own place on the screen. ui4k.lua counts the screen in larger units; the functions from before that
-- are used here, because every pixel counts for a smooth turn.
local function raw(where, name)
	local rtl = known("g_T4RTL")	-- (t4_rtl.lua, an Arabic game: its mirrored mouse would turn the head the wrong way)
	if type(rtl) == "table" and rtl.orig[where .. "." .. name] then return rtl.orig[where .. "." .. name] end
	local ui = known("g_UI4K")
	local own = type(ui) == "table" and type(ui.orig) == "table" and ui.orig[where .. "." .. name]
	return own or known(where)[name]
end
local function screen_size()
	local size = raw("UIL", "GetScreenSize")():size()
	return Max(size:x(), 320), Max(size:y(), 200)
end

-- How far the mouse has moved since the last frame. The hidden pointer is put back in the middle whenever it comes
-- near an edge. The game may report the old place for another frame after that: whichever of the two places is nearer
-- to the new one is the one it moved from.
local function mouse_moved(S)
	local at = raw("terminal", "GetMousePos")()
	if not at then return 0, 0 end
	local w, h = screen_size()
	local x, y = at:x(), at:y()
	local last = S.mouse
	if not last then
		S.mouse = { x = x, y = y }
		return 0, 0
	end
	if last.to_x then
		local jump = abs(x - last.to_x) + abs(y - last.to_y)
		if jump <= abs(x - last.x) + abs(y - last.y) then
			last.x, last.y, last.to_x, last.to_y = last.to_x, last.to_y, nil, nil
		end
	end
	local dx, dy = x - last.x, y - last.y
	last.x, last.y = x, y
	if not last.to_x and (abs(x - w / 2) > w / 4 or abs(y - h / 2) > h / 4) then
		last.to_x, last.to_y = w / 2, h / 2
		raw("terminal", "SetMousePos")(point(w / 2, h / 2))
	end
	return dx, dy
end

local function look_around(S, dt)
	local dx, dy = mouse_moved(S)
	if dx == 0 and dy == 0 then return false end
	local w = screen_size()
	local per_pixel = G.mouse * 60 * FINE / w
	S.yaw_off = S.yaw_off + dx * per_pixel * S.right
	S.pitch_off = S.pitch_off - dy * per_pixel
	return true
end

---------------------------------------------------------------------------------------------------
-- what is on the screen meanwhile

if rawget(_G, "DefineClass") then
	DefineClass.T4WalkMind =
	{
		__parents = { "TropicoFrameWindow" },
	}
	function T4WalkMind:Init()	-- made like a citizen's window (UI/uiInfoPanelEx.designer.lua)
		self:SetHorizontalResize(false)
		self:SetVerticalResize(false)
		self:SetSize(point(336, 300))
		self:SetFrameCenterRectangle(box(148, 142, 253, 266))
		self:SetBackgroundImage("")
		local function text(y, h, font, center)
			local t = TropicoStaticText:new(self)
			t:SetPos(self:GetPos() + point(31, y))
			t:SetSize(point(276, h))
			t:SetFontStyle(font)
			if center then t:SetTextPrefix("<center>") end
			return t
		end
		self.idName = text(32, 28, "Pregame20Bold", true)
		self.idWork = text(58, 25, "Pregame18Bold", true)
		self.idThoughts = text(92, 170, "InfoPanelDefault")
		self.idThoughts:SetTextColor(RGBA(60, 60, 60, 128))
	end
	T4WalkMind.idName, T4WalkMind.idWork, T4WalkMind.idThoughts = false, false, false
end

-- the small menu in the middle of the screen
local MENU_W, MENU_TEXT = 440, 360
if rawget(_G, "DefineClass") then
	DefineClass.T4WalkMenu =
	{
		__parents = { "TropicoFrameWindow" },
	}
	function T4WalkMenu:Init()
		self:SetHorizontalResize(false)
		self:SetVerticalResize(false)
		self:SetSize(point(MENU_W, 300))
		self:SetFrameCenterRectangle(box(148, 142, 253, 266))
		self:SetBackgroundImage("")
		local y = 40
		local function add(class, text, font, tall)
			local t = class:new(self)
			t:SetFontStyle(font)
			t:SetTextPrefix("<center>")
			t:SetText(text)
			if not tall then
				local _, h = t:MeasureText(text, 100, 100, 100, MENU_TEXT)
				tall = h + 6
			end
			t:SetPos(self:GetPos() + point((MENU_W - MENU_TEXT) / 2, y))
			t:SetSize(point(MENU_TEXT, tall))
			y = y + tall
			return t
		end
		local function entry(text, act)
			local e = add(SelectionStaticText, utf8.upper(text), "Pregame25Bold", 40)
			e.OnClick = function()
				self:destroy()
				if act then act() end
				return "break"
			end
			return e
		end
		add(TropicoStaticText, T("First Person"), "Pregame20Bold", 34)
		self.idExit = entry(T("Exit"), G.leave)
		self.idQuiet = entry(T("No Interruptions"), G.go_quiet)
		self.idAbout = add(TropicoStaticText, T("Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave.") .. " " ..
			(G.can_save() and T("Autosaves your game.") or T("Save your game first.")), "Pregame18")
		y = y + 8
		self.idClose = entry(Translate("[[14043][Close][]]"))
		self:SetSize(point(MENU_W, y + 40))
		self:Center()
		self:SetModal()
		self:SetFocus()
	end
	function T4WalkMenu:OnKbdKeyDown(char, virtual_key)
		if G.is_back(virtual_key) then self:destroy() end
		return "break"
	end
	function T4WalkMenu:OnXButtonDown(button)
		if button == "B" or button == "Start" then self:destroy() end
		return "break"
	end
	T4WalkMenu.idExit, T4WalkMenu.idQuiet, T4WalkMenu.idAbout, T4WalkMenu.idClose = false, false, false, false
end

local function fade_in(window, time)
	window:CreateTransition{ time = time, fadeIn = true, keeprender = true }
end
local function take_down(window)
	if window and not window.destroying then pcall(window.destroy, window) end
end

local function note(text, y)	-- quiet gray words in the upper left corner
	local t = TropicoStaticText:new(terminal.desktop)
	t:SetFontStyle("Pregame18")
	t:SetTextColor(RGBA(215, 215, 215, 190))
	t:SetShadowColor(RGBA(0, 0, 0, 170))
	t:SetText(text)
	local w, h = t:MeasureText(text, 100, 100, 100, 1000)
	t:SetSize(point(w + 12, h + 4))
	t:SetPos(point(24, y))
	fade_in(t, 500)
	return t, h
end

-- the same thought, though the game may have put a few words after it by now
local function same_thought(a, b)
	local n = Min(#a, #b)
	return n > 0 and string.sub(a, 1, n) == string.sub(b, 1, n)
end

local function update_mind(S)
	local who, w = S.who, S.mind
	if not valid(who) or not w or w.destroying then return end
	local C = known("g_T4CITIZENS")
	if not S.mind_ready then	-- (El Presidente keeps his thoughts to himself: no box for somebody without any)
		local ok, first = pcall(who.GetThought, who, 1)
		if not ok or type(first) ~= "string" or first == "" then return end
		S.mind_ready = true
		w:SetVisible(true)
		fade_in(w, 500)
	end
	if type(C) == "table" and S.now - S.thought_at > G.new_thought * 1000 then	-- something else comes to mind
		S.thought_at = S.now
		C.roll = ((C.roll or 0) + 1) % 1000000
	end
	local list, new = S.thoughts, false
	for i = #list > 0 and 2 or G.lines, 1, -1 do	-- (oldest first)
		local text = who:GetThought(i)
		if type(text) == "string" and text ~= "" then
			local old = false
			for k = 1, #list do old = old or same_thought(list[k], text) end
			if not old then list[#list + 1], new = text, true end
		end
	end
	while #list > 12 do table.remove(list, 1) end
	local title, _, work = who:GetInfoPanelTitle()
	if title ~= S.title or work ~= S.work then
		S.title, S.work = title, work
		w.idName:SetText(title or "")
		w.idWork:SetText(work or "")
	end
	if not new then return end
	local shown, tall = "", 0
	for i = #list, Max(1, #list - G.lines + 1), -1 do
		local text = i == #list and "<color 0 0 0>" .. list[i] .. "</color>" or list[i] .. "\n" .. shown
		local _, h = w.idThoughts:MeasureText(text, 100, 100, 100, 276)
		if i < #list and h > 300 then break end
		shown, tall = text, h
	end
	w.idThoughts:SetText(shown)
	w:SetSize(point(336, 92 + tall + 38))
	w.idThoughts:SetSize(point(276, tall + 4))
	local screen = UIL.GetScreenSize():size()
	w:SetPos(point(screen:x() - 336 - 8, Max(8, (screen:y() - 92 - tall - 38) / 2)))
	fade_in(w.idThoughts, 400)
end

---------------------------------------------------------------------------------------------------
-- in and out

-- one of the game's films is running (not: is about to)
local function film() return known("InGameCutscene") and not known("InGameCutsceneReserved") and true or false end

local function interface_up()
	local ui = GetInGameInterface()
	return ui and ui:IsVisible() and ui
end

-- One of the game's own windows that asks for attention: a message, a question, a task.
local function calls_for_player()
	if known("AreKeybindingsEnabled") and not AreKeybindingsEnabled() then return true end
	local last = known("dlgVictoryDlg")	-- (the end of the mission)
	if last and not last.destroying then return true end
	local desk = terminal.desktop
	local modal = desk:GetModalWindow()
	return modal and modal ~= desk and true or false
end

-- The interface itself stays, for the game's messages are drawn in it; what else is in it is hidden, piece by piece.
-- Whatever comes up later is hidden as well, unless it is a window that waits for an answer. The game goes on showing
-- and hiding these things meanwhile ("Paused", for one): what it asks for is kept, and done on the way out.
local function shut(S, w)
	S.shut[#S.shut + 1] = { window = w, own = rawget(w, "SetVisible"), on = true }
	local kept = S.shut[#S.shut]
	w:SetVisible(false, true)
	w.SetVisible = function(self, on) kept.on = on and true or false end
end
local function open_again(S)
	for i = 1, #S.shut do
		local kept = S.shut[i]
		local w = kept.window
		w.SetVisible = kept.own
		if kept.on and not w.destroying then w:SetVisible(true, true) end
	end
	S.shut = {}
end
local function hud_off(S, first)
	local ui = GetInGameInterface()
	if not ui then return end
	if first then
		ui:Show(false)	-- (closes the small map, the buttons and the info window)
		ui:SetVisible(true, true)
	end
	for i = 1, #ui.children do
		local w = ui.children[i]
		if w.visible and not w.destroying then shut(S, w) end
	end
end

local function may_start()
	if G.state or G.errors >= 3 then return false end
	local kind = known("GameType")
	if kind == "Tutorial" or kind == "ChallengeOnline" or kind == "ChallengeTest" then return false end
	if film() or not interface_up() or not cameraRTS.IsActive() then return false end
	return not calls_for_player()
end
G.may_start = may_start

-- Which way is right? A turn of 90 degrees goes to the right on the game's small map; what the screen says counts.
local function right_side(eye, look)
	local ok, side = pcall(function()
		local along = point(look:x() - eye:x(), look:y() - eye:y())
		if along:Len() < 100 then return 1 end
		local off = Rotate(SetLen(along, 1000), 90 * 60)
		local a = GameToScreen(look)
		local b = GameToScreen(point(look:x() + off:x(), look:y() + off:y(), look:z()))
		local mirrored = known("T4Mirrored")	-- (an Arabic game: the screen's places are mirrored, the island is not)
		return (b:x() < a:x()) ~= (mirrored and mirrored() or false) and -1 or 1
	end)
	return ok and side or 1
end

local function events(name, a, b)
	local S = G.state
	if not S or S.busy then return "continue" end
	local kind = string.sub(name, 1, 1)
	if kind == "S" or name == "XNewPacket" then return "continue" end	-- (what Windows tells the game)
	local ask = (name == "KbdKeyDown" and G.is_back(b)) or (name == "XButtonDown" and (a == "B" or a == "Start"))
	if name == "LButtonDown" and a and IsPoint(a) and S.note and not S.note.destroying then	-- a tap on the word in the corner
		local at = S.note.box
		ask = a:x() >= at:minx() - 24 and a:x() <= at:maxx() + 24 and a:y() >= at:miny() - 24 and a:y() <= at:maxy() + 24
	end
	if ask and S.phase ~= "out" and not S.saving then G.ask() end
	return "break"	-- no other key and no click does anything
end

-- Escape; or Back, as tablets, some keyboards and a remote have it
function G.is_back(key) return key == const.vkEsc or key == 27 or key == 166 or key == 8 end

-- everything back as it was. `how` is "end" (the way back up is done), "film" (one of the game's films begins: it has
-- hidden the interface itself, and shows it again), "map" (the map goes away), or "error"
local function finish(how)
	local S = G.state
	if not S then return end
	G.state = false
	local function try(f, ...)
		local ok, err = pcall(f, ...)
		if not ok then failed("putting things back", err) end
	end
	pcall(terminal.RemoveTarget, "T4Walk")
	if S.hidden then try(show_all, S.hidden, 100) end
	take_down(S.note)
	take_down(S.keys)
	take_down(S.mind)
	if S.menu then take_down(S.menu) end
	if S.near then try(function() hr.NearZ = S.near end) end
	try(engineShowMouseCursor)
	if how ~= "map" then
		try(function()
			local eye, look = S.back_eye or S.eye0, S.back_look or S.look0
			cameraMax.SetCamera(eye, look)
			cameraRTS.Activate()
			cameraRTS.SetCamera(eye, look, 0)
		end)
	end
	try(UnlockCamera, "t4walk")
	if how ~= "film" and how ~= "map" then
		try(function() if UserActions.GetMode() == "T4Walk" then UserActions.SetMode("Game") end end)
		try(function()
			open_again(S)
			ShowInGameInterface(true)
			local ui = GetInGameInterface()
			ui:CancelTransition()
			ui:CreateTransition{ time = G.fade, fadeIn = true, keeprender = true }
			CreateRealTimeThread(function()
				Sleep(G.fade + 50)
				if not ui.destroying and not G.state then ui:CancelTransition() end
			end)
		end)
	end
	if how == "film" then try(open_again, S) end
	if how ~= "map" then
		if S.speed then try(SetActiveSpeedIdx, S.speed) end
		if how == "end" and S.who and valid(S.who) and not IsDead(S.who) then try(Select, S.who) end
	end
	if S.quiet and not G.resume then try(PopupNotificationsResume, "t4walk") end	-- (the messages that waited come now)
end
G.finish = finish

-- A film of the game begins. When it is over, first person goes on where it was.
function G.make_room()
	local S = G.state
	local back = { who = S.who, quiet = S.quiet, x = S.x, y = S.y, yaw = S.yaw, pitch = S.pitch }
	G.resume = S.phase ~= "out" and back or false
	finish("film")
	if not G.resume then return end
	CreateRealTimeThread(function()
		while G.resume == back and (film() or not cameraRTS.IsActive()) do Sleep(100) end
		for i = 1, 60 do	-- (the interface comes back a moment later)
			if G.resume ~= back or G.may_start() then break end
			Sleep(100)
		end
		if G.resume ~= back then return end
		local ok, started = pcall(G.begin, back.who or nil, back)
		G.resume = false
		if not ok then
			failed("after a film", started)
			finish("error")
		end
		if (not ok or not started) and back.quiet then pcall(PopupNotificationsResume, "t4walk") end
	end)
end

-- where the usual camera belongs now: as it stood before, but over the place where first person has got to
local function city_view(S)
	local eye, look = S.eye0, S.look0
	local x, y = S.x / FINE, S.y / FINE
	local z = look:z() - terrain.GetHeight(look) + terrain.GetHeight(point(x, y))
	return point(x + eye:x() - look:x(), y + eye:y() - look:y(), z + eye:z() - look:z()), point(x, y, z)
end

local function leave()
	local S = G.state
	if not S or S.phase == "out" then return end
	S.phase, S.since, S.even_since = "out", S.now, S.even_now
	S.from = { x = S.x, y = S.y, z = S.z, yaw = S.cam_fine, pitch = S.cam_pitch_fine }
	S.back_eye, S.back_look = city_view(S)
	for _, w in pairs{ S.note, S.keys or nil, S.mind or nil } do
		if w and not w.destroying then w:CreateTransition{ time = 300, fadeOut = true, keeprender = true } end
	end
end
G.leave = leave

function G.can_save()
	local ok, yes = pcall(function()
		return rawget(_G, "ExecuteSaveGame") and not known("g_ObserverMode") and not XPlayerPlayWithoutStorage(XPlayerGetActive()) and not IsDemo()
	end)
	return ok and yes and true or false
end

-- nothing on the screen, and nothing that comes up
local function quiet_now(S)
	S.quiet = true
	take_down(S.note)
	take_down(S.keys)
	take_down(S.mind)
	S.note, S.keys, S.mind = false, false, false
	PopupNotificationsSuspend("t4walk")
end
function G.go_quiet()
	local S = G.state
	if not S or S.phase == "out" or S.quiet then return end
	if not G.can_save() then return quiet_now(S) end
	S.then_quiet = true	-- (once the save is written: Postsave)
	if not ExecuteSaveGame(G.save_name, T("First Person") .. " (" .. GetDateTranslated() .. ")") then
		S.then_quiet = false
		ShowMessage(Translate("[[28632][Save error][]]"), Translate("[[28631][Saving game failed. Please try again later.][]]"))
	end
end
-- A save is about to be written: what this file has put into the game's own tables comes out for that long.
function OnMsg.Presave()
	local S = G.state
	if G.resume and G.resume.quiet then g_NotificationsSuspendReasons.t4walk = nil end
	if not S then return end
	S.saving = true
	hide(S, false)
	-- The camera in use is part of a save as well. With this one in it the city would load at eye level, with a camera that no
	-- key moves. (The "Saving" screen is up already; nobody sees the change.) The engine writes down the view it drew last, so the
	-- city loads over the place where one stood, as low as the usual camera goes; from there it moves as always.
	pcall(function()
		local eye, look = city_view(S)
		cameraRTS.Activate()
		if S.zoom0 then cameraRTS.SetZoom(S.zoom0, 0) end
		cameraRTS.SetCamera(eye, look, 0)
	end)
	if S.quiet then g_NotificationsSuspendReasons.t4walk = nil end
end
function OnMsg.Postsave(written)
	local S = G.state
	if G.resume and G.resume.quiet then g_NotificationsSuspendReasons.t4walk = true end
	if not S or not S.saving then return end
	S.saving, S.mouse = false, false
	pcall(cameraMax.Activate)	-- (the next frame puts it where it was)
	if S.quiet then g_NotificationsSuspendReasons.t4walk = true end
	if S.then_quiet then
		S.then_quiet = false
		if written == false then
			ShowMessage(Translate("[[28632][Save error][]]"), Translate("[[28631][Saving game failed. Please try again later.][]]"))
		else
			quiet_now(S)
		end
	end
end

function G.ask()
	local S = G.state
	if not S or S.phase == "out" then return end
	if not S.quiet then
		if S.menu and not S.menu.destroying then return end
		S.menu = T4WalkMenu:new(terminal.desktop)
		return
	end
	TropicoQuestion("", T("Do you want to leave first person?"), function(answer)
		if answer == "ok" and G.state == S then leave() end
	end)
end

local function down(name, code) return terminal.IsKeyPressed(rawget(const, name) or code) and true or false end
local function keys_held()
	local fr = string.lower(language()) == "french"	-- (Z and Q are where English keyboards have W and A)
	local f = down("vkUp", 38) or down("vkW", 87) or (fr and down("vkZ", 90))
	local b = down("vkDown", 40) or down("vkS", 83)
	local l = down("vkLeft", 37) or down("vkA", 65) or (fr and down("vkQ", 81))
	local r = down("vkRight", 39) or down("vkD", 68)
	return (f and 1 or 0) - (b and 1 or 0), (r and 1 or 0) - (l and 1 or 0), down("vkShift", 16)
end

-- never into the ground, however steep it gets
local function above(S, least)
	if S.z < least * FINE then S.z, S.vz = least * FINE, Max(S.vz, 0) end
end

-- walking: S.x, S.y, S.z, S.yaw, S.pitch
local function walk_frame(S, dt)
	if look_around(S, dt) then
		S.yaw = norm_fine(S.yaw + S.yaw_off)
		S.pitch = Clamp(S.pitch + S.pitch_off, -75 * 60 * FINE, 75 * 60 * FINE)
		S.yaw_off, S.pitch_off = 0, 0
	end
	local f, r, fast = 0, 0, false
	if S.phase == "on" and not S.busy and not S.away then f, r, fast = keys_held() end
	local want = point(0, 0)
	if f ~= 0 or r ~= 0 then
		local speed = fast and G.run or G.walk
		if f ~= 0 and r ~= 0 then speed = speed * 707 / 1000 end
		want = Rotate(point(f * speed, r * speed * S.right), S.yaw / FINE)
	end
	local part = catch_up(dt, 180)
	S.vx, S.vy = toward(S.vx, want:x(), part), toward(S.vy, want:y(), part)
	local x, y, moved = step(S.x, S.y, S.vx * dt / 1000, S.vy * dt / 1000)
	if not moved then S.vx, S.vy = 0, 0 end
	S.x, S.y = x, y
	S.floor = ground(x / FINE, y / FINE, S.floor)
	-- The view rises and falls softly, and so a little late. It goes by the ground where the player will be by then.
	local time = G.soft_walk_up
	local px, py = x / FINE + S.vx * time / 1000, y / FINE + S.vy * time / 1000
	local floor = terrain.IsPointInBounds(point(px, py)) and ground(px, py, S.floor) or S.floor
	S.z, S.vz = glide(S.z, S.vz, (floor + G.eye) * FINE, dt, time, FAR)
	above(S, S.floor + 60)
end

-- how far a car's front bumper is from its middle (a car drives toward its own -x; t4gfx.lua reckons the headlights so)
local function bumper(car)
	local ok, far = pcall(function() return -GetEntityBoundingBox(car:GetEntity()):minx() end)
	return ok and type(far) == "number" and Clamp(far, 150, 600) or 290
end

-- Where the car's camera is, from the car's middle (where S.x and S.y follow it): forward the way the view faces, and on
-- by what the soft spring lags behind a moving car, or the camera would fall back into the car. mount: 0 on foot, 1000 in a
-- car, in between while getting in or out.
local function on_bumper(S, x, y, z)
	if S.mount <= 0 then return x, y, z end
	if S.place == "car" then	-- (getting out, the last of it is taken back: how fast they walk over does not come into it)
		-- (turned in thousandths: a turned point is in whole units, and whole centimeters tick as the car goes round)
		local ox, oy = turned(point(S.reach * 1000, 0), S.yaw)
		S.lead_x, S.lead_y = MulDivRound(ox, FINE, 1000) + MulDivRound(S.vx or 0, G.soft_car, 1000), MulDivRound(oy, FINE, 1000) + MulDivRound(S.vy or 0, G.soft_car, 1000)
	end
	x, y = x + MulDivRound(S.lead_x, S.mount, 1000), y + MulDivRound(S.lead_y, S.mount, 1000)
	local at = point(x / FINE, y / FINE)	-- (the road may climb in front of the car)
	if terrain.IsPointInBounds(at) then z = Max(z, (terrain.GetHeight(at) + 60) * FINE) end
	return x, y, z
end

-- a person's eyes
local function ride_frame(S, dt)
	local place, thing = whereabouts(S.who)
	if place == "gone" then return leave() end
	if place == "inside" then
		-- They have gone in somewhere. The view stays at the door for a moment, in case they come out again.
		hide(S, false)
		if not IsPaused() then S.inside = S.inside + S.took end
		local garage = false
		pcall(function() garage = thing and thing:IsKindOf("GarageBase") end)
		if S.inside > (garage and G.garage or G.indoors) then return leave() end
		return
	end
	S.inside = 0
	hide(S, thing)
	local pos = thing:GetVisualPos()
	local x, y = pos:x(), pos:y()
	local floor = stands_at(S, thing, pos)
	local car = place == "car"
	if car then S.reach = bumper(thing) + G.car_ahead end
	if S.first then
		S.mount_fine, S.mount_v = car and 1000 * FINE or 0, 0
	else
		S.mount_fine, S.mount_v = glide(S.mount_fine, S.mount_v, car and 1000 * FINE or 0, dt, 900, 1000 * FINE)
	end
	S.mount = Clamp(S.mount_fine / FINE, 0, 1000)
	if S.place ~= place then	-- got into a car, or out of one: the view goes over there, slowly at first
		S.settle = S.place and 1200 or 0
		S.place = place
		S.tall = car and G.eye_car or head_height(S.who, floor)
		S.trail_x, S.trail_y, S.heading = x, y, false
	end
	S.floor = floor
	local tx, ty, tz = x * FINE, y * FINE, (floor + S.tall) * FINE
	if S.first then
		S.x, S.y, S.z = tx, ty, tz
		S.aim_x, S.aim_y = tx, ty
	else
		S.settle = Max(S.settle - S.took, 0)
		local time = (car and G.soft_car or G.soft_foot) + S.settle / 2
		local part = car and 1000 or catch_up(dt, G.ease_foot)	-- (the camera is on the car: nothing eased there)
		S.aim_x, S.aim_y = toward(S.aim_x, tx, part), toward(S.aim_y, ty, part)
		S.x, S.vx = glide(S.x, S.vx, S.aim_x, dt, time, FAR)
		S.y, S.vy = glide(S.y, S.vy, S.aim_y, dt, time, FAR)
		-- up and down softer still, but not on a steep road: the further behind, the faster
		local behind = abs(tz - S.z) / FINE
		time = car and G.soft_car_up or G.soft_foot_up
		if behind > 60 then time = Max(time * 60 / Min(behind, 2000), 200) end
		S.z, S.vz = glide(S.z, S.vz, tz, dt, time, FAR)
		above(S, Min(terrain.GetHeight(point(S.x / FINE, S.y / FINE)) + 50, floor + S.tall))
	end
	-- Which way they face. A car's own angle points backward (Classes/Units/Cars.lua), so where it is going counts.
	local facing
	if car then
		local dx, dy = x - S.trail_x, y - S.trail_y
		if abs(dx) + abs(dy) > 150 then
			S.heading = CalcOrientation(point(0, 0), point(dx, dy))
			S.trail_x, S.trail_y = x, y
		end
		facing = S.heading or thing:GetVisualAngle() + TURN / 2
	else
		facing = thing:GetVisualAngle()
	end
	-- People snap around on the spot. The view turns after them gently, and at most about 70 degrees in a second (a car: 90).
	if S.first then
		S.yaw, S.spin = norm(facing) * FINE, 0
		S.aim = S.yaw
	else
		local part = catch_up(dt, car and G.ease_car_turn or G.ease_foot_turn)
		S.aim = norm_fine(S.aim + toward(0, norm_fine(norm(facing) * FINE - S.aim), part))
		local off = norm_fine(S.aim - S.yaw)	-- (the short way round)
		local yaw, spin = glide(S.yaw, S.spin, S.yaw + off, dt, car and G.soft_car_turn or G.soft_foot_turn, 240000)
		S.yaw, S.spin = norm_fine(yaw), spin
	end
	S.first = false
	-- The mouse looks around. When it rests, the view goes back to straight ahead.
	if S.phase == "on" and not S.busy and not S.away and look_around(S, dt) then
		S.looked = S.now
		S.yaw_off = Clamp(S.yaw_off, -170 * 60 * FINE, 170 * 60 * FINE)
		S.pitch_off = Clamp(S.pitch_off, -70 * 60 * FINE, 70 * 60 * FINE)
	elseif S.now - S.looked > G.look_rest and (S.yaw_off ~= 0 or S.pitch_off ~= 0) then
		local part = catch_up(dt, 600)
		S.yaw_off, S.pitch_off = toward(S.yaw_off, 0, part), toward(S.pitch_off, 0, part)
	end
end

-- An earthquake or an eruption, for `time` thousandths of a second. The game throws its own camera, high above the
-- ground, up to `force` centimeters around; for somebody standing there it is a matter of centimeters.
function G.shake(time, force, gentle)
	local S = G.state
	if not S then return end
	S.shake = { left = time, all = Max(time, 1), size = Clamp(force * (gentle and 5 or 14) / 1000, 1, 20), slow = gentle and 2 or 1, at = 0 }
end
local function shaken(S)	-- how far off, in thousandths of a centimeter, and how much the view nods, in 64ths of a minute
	local q = S.shake
	if not q then return 0, 0, 0 end
	if not IsPaused() then q.left, q.at = q.left - S.took, q.at + S.took end
	if q.left <= 0 then
		S.shake = false
		return 0, 0, 0
	end
	local size = q.size * Min(1000, Min(q.left, q.all - q.left) * 1000 / Max(Min(q.all / 3, 1500), 1))	-- (it swells, and dies down)
	local t = q.at / q.slow
	local function wave(period) return sin(t % period * TURN / period) end	-- (-4096 to 4096)
	return size * wave(230) / 4096, size * wave(310) / 4096, size / 10 * 3 * (wave(270) + wave(410)) / 8192 * FINE / 100
end

-- once a frame
local function frame()
	local S = G.state
	local now = RealTime()
	S.took = Clamp(now - S.now, 0, S.who and 250 or 100)	-- (on a slow PC the view must not fall behind a car; a walker's steps stay short)
	S.now = now
	local dt = steady(S, S.took)
	S.even_now = S.even_now + dt	-- (the same for the way down and the way back up)
	if film() then return G.make_room() end
	-- a window of the game is open (the question, for one): the pointer is there for it, and the view stands still
	local was = S.busy
	S.busy = S.saving or calls_for_player()
	if S.busy ~= was then
		if S.busy then engineShowMouseCursor() else engineHideMouseCursor() end
		S.mouse = false
	end
	local away = terminal.desktop.inactive and true or false	-- (the player is in another program: the pointer is theirs)
	if away ~= S.away then S.away, S.mouse = away, false end

	local t
	if S.phase ~= "out" then
		if S.who then
			ride_frame(S, dt)
		elseif not S.busy and not away then
			walk_frame(S, dt)
		end
	end
	if S.phase ~= "out" then
		if S.ui and now - S.begun >= G.fade then	-- the interface has faded: now it is taken away
			S.ui = false
			Select(false)
			hud_off(S, true)
			local ui = GetInGameInterface()
			if ui then ui:CancelTransition() end
			local h
			if not S.quiet then S.note, h = note(T("Menu") .. " (Esc)", 20) end
			if not S.who and not S.quiet then S.keys = note(T("W A S D: walk, Shift: run, mouse: look around"), 20 + h + 8) end
		elseif not S.ui and not S.busy then
			hud_off(S)
		end
		if S.keys and now - S.begun > 9000 then
			take_down(S.keys)
			S.keys = false
		end
		if S.who and not S.ui and not S.quiet and now - S.mind_at > 1000 then
			S.mind_at = now
			if not S.mind then
				S.mind = T4WalkMind:new(terminal.desktop)
				S.mind:SetVisible(false)
			end
			update_mind(S)
		end
	end
	if G.state ~= S or S.saving then return end

	-- from here on everything is in 64ths, the angles too
	local up = 75 * 60 * FINE
	local yaw, pitch = S.yaw + S.yaw_off, Clamp(S.pitch + S.pitch_off, -up, up)
	local x, y, z = on_bumper(S, S.x, S.y, S.z)
	t = (S.even_now - S.even_since) / FINE
	if S.phase == "in" then
		-- first over the place, then down, or the way would lead through the houses
		local part = t * 1000 / Max(G.glide_in, 1)
		local flat, fall = ease(part * 14 / 10), ease(part)
		local a = S.from
		x, y, z = between(a.x, x, flat), between(a.y, y, flat), between(a.z, z, fall)
		yaw, pitch = a.yaw + between(0, norm_fine(yaw - a.yaw), fall), between(a.pitch, pitch, fall)
		if part >= 1000 then
			S.phase = "on"
			S.near = hr.NearZ
			hr.NearZ = G.near
		end
	elseif S.phase == "out" then
		local part = t * 1000 / Max(G.glide_out, 1)
		local flat, rise = ease(part * 14 / 10 - 400), ease(part)
		local a, to = S.from, S.back_eye
		x, y, z = between(a.x, to:x() * FINE, flat), between(a.y, to:y() * FINE, flat), between(a.z, to:z() * FINE, rise)
		local to_yaw, to_pitch = yaw_pitch(S.back_eye, S.back_look)
		yaw, pitch = a.yaw + between(0, norm_fine(to_yaw * FINE - a.yaw), rise), between(a.pitch, to_pitch * FINE, rise)
		if part > 300 then
			if S.near then hr.NearZ, S.near = S.near, false end
			hide(S, false)
		end
		if part >= 1000 then return finish("end") end
	end
	S.cam_fine, S.cam_pitch_fine = norm_fine(yaw), pitch
	S.cam_yaw, S.cam_pitch = S.cam_fine / FINE, pitch / FINE	-- (for the tests)
	-- SetCamera takes whole centimeters. At walking speed that is one or two of them a frame, now more, now less, and the
	-- ground close by trembles. SetCameraPrecise takes thousandths; the game's own films use it (Scenes/ActionPhrase.lua).
	local sx, sz, nod = shaken(S)
	local ex, ey, ez = thousandths(x) + sx, thousandths(y) + sx, thousandths(z) + sz
	local ax, ay, az = ahead(yaw, pitch + nod)
	if cameraMax.SetCameraPrecise then
		cameraMax.SetCameraPrecise(point(ex, ey, ez), point(ex + ax, ey + ay, ez + az))
	else
		cameraMax.SetCamera(point(ex / 1000, ey / 1000, ez / 1000), point((ex + ax) / 1000, (ey + ay) / 1000, (ez + az) / 1000))
	end
end
G.frame = frame	-- (for the tests)

-- who: a citizen, a tourist or El Presidente; nothing to walk. back: what make_room kept, after a film
local function begin(who, back)
	if not may_start() then return false end
	if who then
		local place = whereabouts(who)
		if place ~= "foot" and place ~= "car" then return false end
	end
	local eye, look = cameraRTS.GetPosLookAt()
	local yaw, pitch = yaw_pitch(eye, look)
	local now = RealTime()
	local S = {
		phase = "in", now = now, since = now, begun = now, who = who or false, took = 0, even = false, owed = 0, even_now = 0, even_since = 0,
		eye0 = eye, look0 = look, right = right_side(eye, look),
		from = { x = eye:x() * FINE, y = eye:y() * FINE, z = eye:z() * FINE, yaw = yaw * FINE, pitch = pitch * FINE },
		yaw = yaw * FINE, pitch = -3 * 60 * FINE, yaw_off = 0, pitch_off = 0, cam_yaw = yaw, cam_pitch = pitch, cam_fine = yaw * FINE, cam_pitch_fine = pitch * FINE,
		x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, floor = false, stood_x = 0, stood_y = 0, stood_z = false, settle = 0, spin = 0, aim = 0, aim_x = 0, aim_y = 0, looked = now, first = true,
		place = false, tall = G.eye, inside = 0, heading = false, trail_x = 0, trail_y = 0, mount = 0, mount_fine = 0, mount_v = 0, reach = 0, lead_x = 0, lead_y = 0,
		hidden = false, hidden_at = 0, near = false, mouse = false, busy = false, away = false,
		ui = true, note = false, keys = false, mind = false, mind_at = 0, thoughts = {}, thought_at = now, title = false, work = false,
		speed = false, back_eye = false, back_look = false,
		zoom0 = cameraRTS.GetZoom and cameraRTS.GetZoom() or false,
		shut = {}, quiet = back and back.quiet or false, shake = false, then_quiet = false, saving = false, menu = false, mind_ready = false,
	}
	if who then
		local _, thing = whereabouts(who)
		local pos = thing:GetVisualPos()
		S.x, S.y = pos:x() * FINE, pos:y() * FINE
	elseif back then
		S.x, S.y, S.yaw, S.pitch = back.x, back.y, back.yaw, back.pitch
	else
		local x, y = start_spot()
		S.x, S.y = x * FINE, y * FINE
	end
	S.floor = ground(S.x / FINE, S.y / FINE)
	S.z = (S.floor + G.eye) * FINE
	G.state = S
	local ok, err = pcall(function()
		-- at most normal speed, and not paused when there is somebody to follow
		local speed = known("ActiveGameSpeedIdx")
		if type(speed) == "number" and (speed > 2 or (who and speed == 1)) then
			if SetActiveSpeedIdx(2) then S.speed = speed end
		end
		LockCamera("t4walk")
		UserActions.SetMode("T4Walk")
		terminal.AddTarget(events, 1000, "T4Walk")
		engineHideMouseCursor()
		cameraMax.Activate()
		cameraMax.SetCamera(eye, look)
		local ui = GetInGameInterface()
		ui:CreateTransition{ time = G.fade, fadeOut = true, keeprender = true }
	end)
	if not ok then
		failed("start", err)
		finish("error")
		return false
	end
	CreateRealTimeThread(function()
		while G.state == S do
			local fine, why = pcall(frame)
			if not fine then
				failed("frame", why)
				finish("error")
				return
			end
			WaitNextFrame()
		end
	end)
	return true
end
G.begin = begin

-- once the window that was clicked is gone
local function begin_soon(who)
	CreateRealTimeThread(function()
		if IsFollowing() then	-- the game's own camera that follows a person gives the camera back first
			StopFollowing()
			Sleep(300)
		end
		for i = 1, 40 do
			if may_start() then break end
			Sleep(50)
		end
		local ok, err = pcall(begin, who)
		if not ok then
			failed("start", err)
			finish("error")
		end
	end)
end
G.begin_soon = begin_soon

local function person(o)
	if not valid(o) or o:IsKindOf("AvatarDouble") then return nil end
	return (o:IsKindOf("Citizen") or o:IsKindOf("Tourist") or o:IsKindOf("Avatar")) and o or nil
end

---------------------------------------------------------------------------------------------------
-- the ways in

-- "First Person" at the foot of a person's window
local function link(panel)
	local own = G.links[panel]
	local who = person(panel.object)
	local screen = UIL.GetScreenSize():size()
	local wanted = who and panel.active_tab and panel:GetPos():y() + panel:GetSize():y() + 30 <= screen:y()
	if not wanted then
		if own then own:SetVisible(false) end
		return
	end
	panel:SetSize(panel:GetSize() + point(0, 30))
	local tab = panel.idTabFrame
	if not own then
		own = LinkStaticText:new(panel)
		G.links[panel] = own
		own:SetFontStyle("Pregame20")
		own:SetTextPrefix("<center>")
		own:SetText(T("First Person"))
		own.OnClick = function()
			local c = person(panel.object)
			if c then begin_soon(c) end
			return "break"
		end
	end
	own:SetVisible(true)
	own:SetPos(tab:GetPos() + point(0, tab:GetSize():y() + 2))
	own:SetSize(point(tab:GetSize():x(), 28))
	local place = whereabouts(who)
	local out = place == "foot" or place == "car"
	own:SetEnabled(out)
	own:SetHint(out and "" or T("Not while they are indoors."))
end

function OnMsg.ClassesGenerate(classdefs)
	local panel = classdefs and classdefs.InfoPanel
	if panel and panel.SetTabSize and not rawget(panel, "T4WalkLink") then
		local own = panel.SetTabSize
		panel.T4WalkLink = true
		panel.SetTabSize = function(self, ...)
			own(self, ...)
			if G.errors < 3 then
				local ok, err = pcall(link, self)
				if not ok then failed("the link in a person's window", err) end
			end
		end
	end
	local volcano = classdefs and classdefs.VolcanoDisaster
	if volcano and volcano.SetCam and not rawget(volcano, "T4WalkFilm") then
		local own = volcano.SetCam
		volcano.T4WalkFilm = true
		volcano.SetCam = function(self, ...)	-- (without it RestoreCam has nothing to do)
			if G.state and known("InGameCutscene") == "volcano" and known("InGameCutsceneReserved") then
				InGameCutscene, InGameCutsceneReserved = false, false	-- (it had asked for its turn: Classes/Volcano.lua)
				Msg("InGameCutSceneLeft", "volcano")
				return
			end
			return own(self, ...)
		end
	end
	local ui = classdefs and classdefs.InGameInterface
	if ui and ui.OnLButtonDown and not rawget(ui, "T4WalkClick") then
		local own = ui.OnLButtonDown
		ui.T4WalkClick = true
		ui.OnLButtonDown = function(self, ...)	-- (only clicks on the city come here)
			pcall(function()
				local at = GetTerrainCursorXY(terminal.GetMousePos())
				if at and IsPoint(at) and at ~= InvalidPos() then G.click = point(at:x(), at:y()) end
			end)
			local answer = own(self, ...)
			pcall(function()	-- a building is more than the ground behind it
				local o = sel and sel[1]
				if valid(o) and o:IsKindOf("Building") then
					local at = o:GetPos()
					G.click = point(at:x(), at:y())
				end
			end)
			return answer
		end
	end
end

-- the key, if nothing else has it
local function add_key()
	local actions = known("UserActions")
	if not G.key or type(actions) ~= "table" or type(actions.Actions) ~= "table" then return end
	for id, action in pairs(actions.Actions) do
		local keys = type(action) == "table" and action.key
		local here = keys and (action.mode == nil or action.mode == "" or action.mode == "Game")	-- (the developers' editor has an F of its own)
		if here and id ~= "T4FirstPerson" and (keys == G.key or (type(keys) == "table" and table.find(keys, G.key))) then return end
	end
	actions.AddActions{
		T4FirstPerson = {
			key = G.key,
			mode = "Game",
			action = function() begin_soon(person(sel and sel[1])) end,
		},
	}
end

function OnMsg.Autorun()
	local ok, err = pcall(add_key)
	if not ok then failed("the key", err) end
end

local function map_gone()
	G.resume = false
	finish("map")
	G.click = false
end
function OnMsg.DoneMap() map_gone() end
-- A save made in first person before v5 has our camera in it (Presave). The city gets the usual one back, over the same place.
-- Only a free camera at eye level is meant: the game has films of its own that a save may have caught.
local function camera_back()
	if G.state or film() or known("IsFollowing") and IsFollowing() or cameraRTS.IsActive() or not cameraMax.IsActive() then return false end
	local eye, look = cameraMax.GetPosLookAt()
	if eye:z() - terrain.GetHeight(eye) > 1000 then return false end
	local x, y, z = eye:x(), eye:y(), terrain.GetHeight(eye)
	local way = SetLen(point(look:x() - x, look:y() - y), 3500)
	cameraRTS.Activate()
	cameraRTS.SetCamera(point(x - way:x(), y - way:y(), z + 3500), point(x, y, z), 0)
	return true
end
G.camera_back = camera_back	-- (for the tests)
function OnMsg.LoadGame()
	map_gone()
	-- No save should hold back the game's messages for this. If one does, they are let go here.
	local reasons = known("g_NotificationsSuspendReasons")
	if type(reasons) == "table" and reasons.t4walk then pcall(PopupNotificationsResume, "t4walk") end
	CreateRealTimeThread(function()
		for i = 1, 20 do	-- (the load sets the camera somewhere on its way)
			local ok, done = pcall(camera_back)
			if done then return end
			Sleep(250)
		end
	end)
end

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["First Person"] = "ﻣﻨﻈﻮر اﻟﺸﺨﺺ اﻷول",
	["Menu"] = "اﻟﻘﺎﺋﻤﺔ",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: اﻟﻤﺸﻲ، Shift: اﻟﺠﺮي، اﻟﻔﺄرة: اﻟﻨﻈﺮ ﺣﻮﻟﻚ",
	["Exit"] = "ﺧﺮوج",
	["No Interruptions"] = "ﺑﻼ ﻣﻘﺎﻃﻌﺎت",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "ﻳﺨﻔﻲ واﺟﻬﺔ اﻟﻠﻌﺐ ﺗﻤﺎﻣﺎ. ﺗﻨﺘﻈﺮ اﻟﺮﺳﺎﺋﻞ ﺣﺘﻰ ﺗﺨﺮج. اﺿﻐﻂ Esc أو Back ﻟﻠﺨﺮوج.",
	["Autosaves your game."] = "ﻳﺤﻔﻆ ﻟﻌﺒﺘﻚ ﺗﻠﻘﺎﺋﻴﺎ.",
	["Save your game first."] = "اﺣﻔﻆ ﻟﻌﺒﺘﻚ أوﻻ.",
	["Do you want to leave first person?"] = "ﻫﻞ ﺗﺮﻳﺪ اﻟﺨﺮوج ﻣﻦ ﻣﻨﻈﻮر اﻟﺸﺨﺺ اﻷول؟",
	["Not while they are indoors."] = "ﻟﻴﺲ أﺛﻨﺎء وﺟﻮد اﻟﺸﺨﺺ داﺧﻞ ﻣﺒﻨﻰ.",
}
WORDS["chinese"] = {
	["First Person"] = "第一人称",
	["Menu"] = "菜单",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D：行走，Shift：奔跑，鼠标：环顾四周",
	["Exit"] = "退出",
	["No Interruptions"] = "免打扰",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "彻底关闭游戏画面上的界面。消息会等到你退出后再显示。按 Esc 或 Back 退出。",
	["Autosaves your game."] = "自动保存你的游戏。",
	["Save your game first."] = "请先保存游戏。",
	["Do you want to leave first person?"] = "要退出第一人称吗？",
	["Not while they are indoors."] = "人在室内时不行。",
}
WORDS["french"] = {
	["First Person"] = "Vue à la première personne",
	["W A S D: walk, Shift: run, mouse: look around"] = "Z Q S D : marcher, Maj : courir, souris : regarder",
	["Exit"] = "Quitter",
	["No Interruptions"] = "Sans interruption",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Désactive entièrement l'interface. Les messages attendent votre retour. Echap ou Retour pour quitter.",
	["Autosaves your game."] = "Votre partie est sauvegardée automatiquement.",
	["Save your game first."] = "Sauvegardez d'abord votre partie.",
	["Do you want to leave first person?"] = "Quitter la vue à la première personne ?",
	["Not while they are indoors."] = "Impossible tant que la personne est dans un bâtiment.",
}
WORDS["german"] = {
	["First Person"] = "Egoperspektive",
	["Menu"] = "Menü",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: gehen, Umschalt: rennen, Maus: umsehen",
	["Exit"] = "Verlassen",
	["No Interruptions"] = "Keine Unterbrechungen",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Schaltet das HUD komplett aus. Meldungen warten, bis Sie zurück sind. Verlassen mit Esc oder Zurück.",
	["Autosaves your game."] = "Das Spiel wird automatisch gespeichert.",
	["Save your game first."] = "Speichern Sie vorher Ihr Spiel.",
	["Do you want to leave first person?"] = "Egoperspektive verlassen?",
	["Not while they are indoors."] = "Nicht, solange die Person in einem Gebäude ist.",
}
WORDS["italian"] = {
	["First Person"] = "Prima persona",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: cammina, Maiusc: corri, mouse: guarda intorno",
	["Exit"] = "Esci",
	["No Interruptions"] = "Senza interruzioni",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Disattiva del tutto l'interfaccia. I messaggi aspettano finché non esci. Premi Esc o Indietro per uscire.",
	["Autosaves your game."] = "La partita viene salvata automaticamente.",
	["Save your game first."] = "Prima salva la partita.",
	["Do you want to leave first person?"] = "Vuoi uscire dalla prima persona?",
	["Not while they are indoors."] = "Non finché si trova in un edificio.",
}
WORDS["japanese"] = {
	["First Person"] = "一人称視点",
	["Menu"] = "メニュー",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D：移動　Shift：走る　マウス：視点",
	["Exit"] = "終了",
	["No Interruptions"] = "中断なし",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "HUDをすべて非表示にします。メッセージは終了後に表示されます。EscキーかBackキーで終了します。",
	["Autosaves your game."] = "自動でセーブします。",
	["Save your game first."] = "先にゲームをセーブしてください。",
	["Do you want to leave first person?"] = "一人称視点を終了しますか？",
	["Not while they are indoors."] = "建物の中にいる間は使えません。",
}
WORDS["koreana"] = {
	["First Person"] = "1인칭 시점",
	["Menu"] = "메뉴",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: 걷기, Shift: 달리기, 마우스: 둘러보기",
	["Exit"] = "나가기",
	["No Interruptions"] = "방해 없음",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "HUD를 완전히 끕니다. 메시지는 나간 뒤에 표시됩니다. Esc 또는 뒤로 키를 누르면 나갑니다.",
	["Autosaves your game."] = "게임이 자동 저장됩니다.",
	["Save your game first."] = "먼저 게임을 저장하세요.",
	["Do you want to leave first person?"] = "1인칭 시점에서 나가시겠습니까?",
	["Not while they are indoors."] = "건물 안에 있을 때는 사용할 수 없습니다.",
}
WORDS["polish"] = {
	["First Person"] = "Widok z pierwszej osoby",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: chodzenie, Shift: bieg, mysz: rozglądanie się",
	["Exit"] = "Wyjdź",
	["No Interruptions"] = "Bez przerywania",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Całkowicie wyłącza interfejs. Komunikaty czekają, aż wyjdziesz. Aby wyjść, naciśnij Esc lub Wstecz.",
	["Autosaves your game."] = "Gra zostanie zapisana automatycznie.",
	["Save your game first."] = "Najpierw zapisz grę.",
	["Do you want to leave first person?"] = "Wyjść z widoku z pierwszej osoby?",
	["Not while they are indoors."] = "Nie, gdy ta osoba jest w budynku.",
}
WORDS["russian"] = {
	["First Person"] = "Вид от первого лица",
	["Menu"] = "Меню",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: ходьба, Shift: бег, мышь: обзор",
	["Exit"] = "Выйти",
	["No Interruptions"] = "Не беспокоить",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Убирает весь интерфейс. Сообщения подождут, пока вы не выйдете. Для выхода нажмите Esc или «Назад».",
	["Autosaves your game."] = "Игра сохраняется автоматически.",
	["Save your game first."] = "Сначала сохраните игру.",
	["Do you want to leave first person?"] = "Выйти из вида от первого лица?",
	["Not while they are indoors."] = "Недоступно, пока человек в здании.",
}
WORDS["spanish"] = {
	["First Person"] = "Primera persona",
	["Menu"] = "Menú",
	["W A S D: walk, Shift: run, mouse: look around"] = "W A S D: andar, Mayús: correr, ratón: mirar",
	["Exit"] = "Salir",
	["No Interruptions"] = "Sin interrupciones",
	["Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave."] = "Desactiva por completo la interfaz. Los mensajes esperan hasta que salgas. Pulsa Esc o Atrás para salir.",
	["Autosaves your game."] = "La partida se guarda automáticamente.",
	["Save your game first."] = "Guarda antes la partida.",
	["Do you want to leave first person?"] = "¿Quieres salir de la primera persona?",
	["Not while they are indoors."] = "No mientras esté dentro de un edificio.",
}
-- [words end]
