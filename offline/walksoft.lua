-- First person (mod/t4walk.lua): that the view moves softly, whatever the person or the car does, and where the player
-- can walk.
dofile("offline/walklib.lua")
g_T4CITIZENS = { roll = 5 }

-- Moves somebody for `ms`, asks `where` for the place at each moment, and looks at how the view goes: the largest change of
-- speed from one frame to the next (centimeters a second), and the lowest and highest eye.
local function ride(o, ms, where)
	local vx, vy, vz, worst, worst_z, low, high = false, false, false, 0, 0, 99999999, 0
	local n, last = 0, seen.fine
	while n < ms do
		n = n + 16
		o.at = where(n)
		go(16, 16)
		local f = seen.fine
		local x, y, z = (f.X - last.X) / 16, (f.Y - last.Y) / 16, (f.Z - last.Z) / 16
		if vx then worst = Max(worst, Max(abs(x - vx), abs(y - vy))) worst_z = Max(worst_z, abs(z - vz)) end
		vx, vy, vz, last = x, y, z, f
		low, high = Min(low, f.Z / 1000), Max(high, f.Z / 1000)
	end
	return worst, worst_z, low, high
end

local child = thing("Citizen", 45000, 45000, { head = 140, name = "Rosa" })
child.is_child = true
start(child) go(3000)
-- in even steps: 1.2 m a second
local worst = ride(child, 3000, function(n) return point(45000 + 120 * n / 1000, 45000, 1000) end)
same("a walk: the view speeds up softly, " .. worst .. " cm/s from frame to frame", worst <= 12, true)
-- in jerks, as with every step of a walking figure: 3 cm at once, then nothing for a while
local x0 = child.at.X
worst = ride(child, 4000, function(n) return point(x0 + n / 250 * 30, 45000, 1000) end)
same("a walk in jerks of 30 cm: the view does not jerk, " .. worst, worst <= 30, true)
-- curbs and holes: 20 cm up and down, twice a second
x0 = child.at.X
local _, worst_z, low, high = ride(child, 4000, function(n) return point(x0, 45000, (n / 250) % 2 == 0 and 1000 or 980) end)
same("curbs: hardly any dip, " .. low .. " to " .. high, high - low <= 14, true)
same("curbs: no jolt, " .. worst_z, worst_z <= 6, true)
-- one step down stays one step down
ride(child, 5000, function() return point(x0, 45000, 980) end)
near("a step down: arrives", seen.eye.Z, 1120, 2)
G.leave() go(2000) restored("a walk")

-- the height somebody is drawn at counts, not what lies beside them
local tall = thing("Citizen", 45000, 45000, { head = 200, name = "Luis" })
local drawn, asked = 1030, 0
tall.at = point(45000, 45000)	-- (no height of its own)
tall.GetVisualPosPrecise = function(self) asked = asked + 1 return point(self.at.X, self.at.Y, drawn) end
tall.GetSpotPos = function(self) return point(self.at.X, self.at.Y, drawn + 200) end
start(tall) go(3000)
near("drawn height: counts", seen.eye.Z, 1000 + 30 + 200, 3) same("drawn height: asked", asked > 50, true)
drawn = -21474836 go(1500)	-- (standing still, the fine position has no height: it stays as it was)
near("drawn height: kept while they stand", seen.eye.Z, 1230, 3)
G.leave() go(2000) restored("drawn height")

-- a car: from nothing to 50 km/h, round a corner, up a steep street, and it stops dead
local rider = thing("Citizen", 20000, 20000, { head = 200, name = "Juan" })
local car = thing("Car", 20000, 20000, { angle = 0 })
rider.car = car
start(rider) go(3000)
local cx, cy, turn = 20000, 20000, 0
worst = ride(car, 2000, function(n) return point(20000 + 1400 * n / 1000, 20000, 1000) end)
same("a car: off softly (a camera fixed to it: 1400), " .. worst, worst <= 420, true)
local at, most, was = car.at, 0, G.state.cam_fine
for i = 1, 150 do car.at = point(at.X, at.Y + 1400 * i * 16 / 1000, 1000) go(16, 16) most = Max(most, abs(G.state.cam_fine - was)) was = G.state.cam_fine end
same("a car: round the corner, " .. most * 1000 / 16 / 64 / 60 .. " degrees a second at most", most * 1000 / 16 / 64 / 60 <= 95 and most > 0, true)
near("a car: looks up the new street", G.state.cam_yaw, 5400, 200)
at = car.at
terrain.GetHeight = function(p) return 1000 + Max(p.Y - at.Y, 0) * 45 / 100 end
local least = 99999
for i = 1, 180 do
	local y = at.Y + 1400 * i * 16 / 1000
	car.at = point(at.X, y, terrain.GetHeight(point(at.X, y))) go(16, 16)
	least = Min(least, seen.eye.Z - terrain.GetHeight(seen.eye))
end
same("a car uphill: never in the ground, " .. least .. " above it", least >= 60, true)
at = car.at
worst = ride(car, 2500, function() return at end)
near("a car stops: the view arrives, on the bumper", seen.eye.Y, at.Y + 270, 3)
same("a car stops: softly (a camera fixed to it: 1400), " .. worst, worst <= 420, true)
-- out of it
rider.car = nil rider.at = point(at.X + 250, at.Y, at.Z)
worst = ride(rider, 2500, function() return rider.at end)
same("out of the car: the view goes over softly, " .. worst, worst <= 40, true)
near("out of the car: there", seen.eye.X, at.X + 250, 2)
G.leave() go(2000) restored("a car")
terrain.GetHeight = function() return 1000 end

-- slow frames: nothing swings past
rider.at = point(30000, 30000, 1000)
start(rider) go(3000)
rider.at = point(30300, 30000, 1000)
local past = 0
for i = 1, 40 do go(100, 100) past = Max(past, seen.eye.X) end
same("ten frames a second: no swinging past, " .. past, past <= 30300, true) near("ten frames a second: there", seen.eye.X, 30300, 2)
G.leave() go(2000) restored("slow frames")

-- the player's own walk: a hill, at a run
terrain.GetHeight = function(p) return p.Y > 50000 and p.Y < 54000 and 1000 + (p.Y - 50000) / 2 or p.Y >= 54000 and 3000 or 1000 end
GetWalkableZ = function(p) return terrain.GetHeight(p) end
start() go(3000)
G.state.x, G.state.y, G.state.yaw = 45000 * 64, 49000 * 64, 5400 * 64 go(2000)
held[87], held[16] = true, true
least, most = 99999, 0
for i = 1, 260 do go(16, 16) local up = seen.eye.Z - terrain.GetHeight(seen.eye) least, most = Min(least, up), Max(most, up) end
held[87], held[16] = nil, nil
same("a run uphill: at eye height, " .. least .. " to " .. most, least >= 120 and most <= 290, true)

-- houses hold, open places do not
G.state.x, G.state.y, G.state.yaw = 51800 * 64, 50500 * 64, 0 go(2000)
held[87] = true go(1000)
same("an apartment house stops the walk", seen.eye.X < 52000 and seen.eye.X > 51900, true)
held[87] = nil go(500)
G.state.x = 52500 * 64 go(100) held[87] = true go(2000) held[87] = nil
same("inside its walls: a way out", seen.eye.X > 53000, true)
local flats = ClassBuildingsLists
ClassBuildingsLists = { AquaPark = { house("AquaPark", "flats", 52500, 50000, 10000) } }
go(3000)	-- (the walls are looked for again every two seconds)
G.state.x = 51800 * 64 go(500) held[87] = true go(4000)
same("a water park: straight through", seen.eye.X > 53000, true)
held[87] = nil
ClassBuildingsLists = { Shack = { house("Shack", "none", 52500, 50500, 900) } }
go(3000) G.state.x = 51300 * 64 go(500) held[87] = true go(3000)
same("a shack without boxes: whatever nobody can walk on holds", seen.eye.X < 52000, true)
held[87] = nil
-- a dock: its boxes are smaller than its deck, so the player goes where the dockers go
g_Classes.Dock = { category = "Infrastructure" }
SURFACES.shed = { point(50, -50, 900), point(-50, 50, 900), point(-50, -50, 900) }
ClassBuildingsLists = { Dock = { house("Dock", "shed", 52500, 50500, 1500) } }
G.state.x, G.state.y = 50500 * 64, 50300 * 64 go(3000) held[87] = true go(9000)
same("a dock: through the yard, and not under the deck", seen.eye.X < 52000 and seen.eye.X > 51900, true)
held[87] = nil
-- a house that stands turned: its box goes with it
terrain.IsPassable = function(p) return not (p.X >= 40000 and p.X < 48000) end
SURFACES.long = { point(300, -2000, 900), point(-300, 2000, 900), point(-300, -2000, 900) }
ClassBuildingsLists = { Apartment = { house("Apartment", "long", 44000, 45000, 2100, true) } }
G.state.x, G.state.y = 41000 * 64, 45000 * 64 go(3000) held[87] = true go(3000)
same("a house turned by 90 degrees: its long side is across", seen.eye.X < 42000 and seen.eye.X > 41800, true)
G.state.y = 45500 * 64 go(100) held[87] = true go(14000)
same("beside it, through its yard", seen.eye.X > 48000, true)
held[87] = nil
-- a box that cannot be read: the game's own idea of where people can walk
local boxes = GetSurfacesAsBoxes
GetSurfacesAsBoxes = function() error("no") end
SURFACES.other = false ClassBuildingsLists = { Apartment = { house("Apartment", "other", 44000, 45000, 2100) } }
G.state.x, G.state.y = 39500 * 64, 45000 * 64 go(3000) held[87] = true go(2000)
same("no boxes to be had: nobody walks where nobody can", seen.eye.X < 40000, true)
held[87] = nil GetSurfacesAsBoxes = boxes
ClassBuildingsLists = flats
for class, open in pairs{ Apartment = false, AquaPark = true, Museum = false, Plantation = true, Field = true, Unknown = true } do same("open to all: " .. class, G.open_to_all(class), open) end
-- a cliff, 70 degrees steep, where nobody can walk
terrain.GetHeight = function(p) return p.X > 60000 and p.X < 61000 and 1000 + (p.X - 60000) * 27 / 10 or p.X >= 61000 and 3700 or 1000 end
terrain.IsPassable = function(p) return p.X < 60000 or p.X > 61000 end
GetWalkableZ = function() return nil end
G.state.x, G.state.y = 59500 * 64, 30000 * 64 go(1500)
held[87] = true least = 99999
for i = 1, 400 do go(16, 16) least = Min(least, seen.eye.Z - terrain.GetHeight(seen.eye)) end
same("a cliff: up it", seen.eye.X > 61000 and seen.eye.Z > 3700, true)
same("a cliff: never in the rock, " .. least .. " above it", least >= 55, true)
-- the sea, a pier, and the edge of the map
terrain.IsPassable = function(p) return p.X < 90000 end
terrain.IsPointUnderWater = function(p) return p.X >= 90000 end
terrain.GetWaterHeight = function() return 1000 end
terrain.GetHeight = function(p) return p.X >= 90000 and 400 or 1000 end
G.state.x = 89500 * 64 go(4000)
same("the sea ends the walk", seen.eye.X < 90000 and seen.eye.X > 89800, true)
GetWalkableZ = function(p) return p.X >= 89000 and 1100 or terrain.GetHeight(p) end
go(2000)
same("a pier does not", seen.eye.X > 90400, true) near("on the pier", seen.eye.Z, 1300, 5)
G.state.x = 99700 * 64 go(3000)
same("not off the map", seen.eye.X < 100000 and seen.eye.X > 99000, true)
held[87] = nil
G.leave() go(2000) restored("walking everywhere")
report("offline/walksoft")
