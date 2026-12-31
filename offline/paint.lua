-- Building colors (mod/t4rules.lua, paint): who is painted, what is left alone, saves, switching off.
-- Here the game's recolor step is not caught (no OnMsg.ClassesGenerate), so everything is looked at every second, the way
-- of a game whose classes are others. With the catch: offline/paint-caught.lua.
dofile("offline/lib.lua")
io = { exists = function() return false end, createpath = function() end, listfiles = function() return {} end }
-- (as in the engine: RGB() is opaque, a tint read from an object is not)
RGBA = function(r, g, b, a) return a * 1000000000 + r * 65536 + g * 256 + b end
RGB = function(r, g, b) return RGBA(r, g, b, 1) end
local PLAIN = RGBA(100, 100, 100, 0)
local world, thread = {}, false
g_Classes = {}
local function class(name, parent)
	g_Classes[name] = { class = name, IsKindOf = function(self, k)
		local c = name
		while c do if c == k then return true end c = g_Classes[c] and g_Classes[c].up end
		return false
	end, up = parent or false }
end
class("Building") class("House", "Building") class("Apartment", "Building") class("Apartment_01", "Apartment") class("Apartment_04", "Apartment") class("Palace", "Building")
class("Tenement", "Building") class("Tenement_04", "Tenement")
class("PowerPlant", "Building") class("Decor") class("Unit") class("Car", "Unit") class("ParSystem")
local changes = 0
local function thing(name, x, y, color)
	local o = { class = name, color = color or PLAIN, parts = {}, colorizations = false, default_color = false }
	function o:GetEntity() return name end
	function o:IsKindOf(k) return g_Classes[name]:IsKindOf(k) end
	function o:GetPos() return point(x, y) end
	function o:GetColorModifier() return self.color end
	function o:SetColorModifier(c) self.color = c changes = changes + 1 end
	function o:GetNumAttaches() return #self.parts end
	function o:GetAttach(i) return self.parts[i] end
	return o
end
InvalidPos = function() return point(-1, -1) end
IsValid = function(o) return o and not o.gone end
IsGameSaving = function() return false end
GetObjects = function(what) return world end
GetInGameInterface = function() return true end
GameType = "Sandbox"
local mask = "textures/74340000000000000000000000000001.dds"
GetMaterialProperties = function(name, sub) return { Colorization = mask } end
local seed = 0
GetSelectionColor = function() return RGB(130, 130, 130) end
GetRGB = function(c) local v = c % 1000000000 return v / 65536 % 256, v / 256 % 256, v % 256 end
AsyncRand = function(n) seed = (seed * 75 + 74) % 65537 return seed % n end
IsValidThread = function(t) return t == thread end
CreateRealTimeThread = function(f) thread = f return f end
dofile("mod/t4rules.lua")
local G = g_T4RULES
DayNightCycle = {}
for i = 1, 60 do world[i] = thing(i % 2 == 0 and "House" or "Apartment_01", i * 1100, i % 7 * 1300) end
local plant, sinking, roof, car, smoke = thing("PowerPlant", 500, 500), thing("Palace", 700, 900, RGBA(0, 0, 0, 0)), thing("Decor"), thing("Car", 0, 0), thing("ParSystem")
local red_flag, tenement, palace = thing("Decor", 0, 0, RGBA(200, 10, 10, 0)), thing("Tenement_04", 100, 100), thing("Palace", 300, 300)
world[61], world[62], world[63], world[64] = plant, sinking, tenement, palace
world[2].parts = { roof, car, smoke, red_flag }
local block = world[1]	-- an apartment
local terrace = thing("Decor")	-- (not of an apartment: a striped block gives its color to its own parts only)
block.parts = { terrace }
local function all(...) local t = { ... } for i = 1, #t do t[i] = tostring(t[i]) end return table.concat(t, " ") end
local function colors(from) local n, seen = 0, {} for i = from or 1, 60, 2 do if not seen[world[i].color] then seen[world[i].color] = true n = n + 1 end end return n end
local function plain_street() for i = 1, 60 do if world[i].color ~= PLAIN then return false end end return tenement.color == PLAIN and palace.color == PLAIN end

same("on by default", T4RulesGet("paint"), "all")
T4RulesSet("paint", "blocks")
same("nothing is caught here", G.paint_caught, nil)
G.paint(true)
same("apartments have many colors", colors(1) >= 5, true)
same("a tenement has one", tenement.color ~= PLAIN or tenement.T4Color ~= nil, true)
same("gray blocks only: houses and the palace stay", all(world[2].color, palace.color), all(PLAIN, PLAIN))
same("a part that is not of the block stays", terrace.color, PLAIN)
T4RulesSet("paint", "all") G.paint(true)
same("everything: houses have colors", colors(2) >= 5, true)
same("a power plant stays as it is", plant.color, PLAIN)
same("what sinks into the ground stays dark", sinking.color, RGBA(0, 0, 0, 0))
local house for i = 2, 60, 2 do if world[i].color ~= PLAIN then house = world[i] break end end
local its = house.color
house.parts = { roof, car, smoke, red_flag }
roof.color = PLAIN G.paint(true)
same("its roof goes with it", roof.color, its)
same("a car, smoke and a flag with its own color do not", all(car.color, smoke.color, red_flag.color), all(PLAIN, PLAIN, RGBA(200, 10, 10, 0)))
changes = 0 G.paint(true)
same("a second time nothing changes", changes, 0)
-- the number stays with the building, wherever it came from
local number, was = block.T4Color, block.color
block.color = PLAIN G.paint(true)
same("the same building, the same color", all(block.T4Color, block.color), all(number, was))
local twin = thing("Apartment_01", 1100, 1300) world[65] = twin G.paint(true)
same("a new one on the same spot draws its own number", type(twin.T4Color), "number")
for i = 1, 40 do
	local before = block.color
	G.repaint(block)
	if block.color == before or block.color == PLAIN then same("repaint " .. i .. " gives another color", false, true) break end
end
for i = 1, 20 do
	local before = house.color
	G.repaint(house)
	if house.color == before then same("repaint of a house " .. i, false, true) break end
end
-- The look of every second (G.paint(true, true)) leaves a building alone that is as it was left, and still puts right
-- whatever has happened to one.
do
	local asked, names = {}, 0	-- parts asked for, by building; how often the power plant was asked what it is
	for i = 1, 60 do
		local b, get = world[i], world[i].GetAttach
		function b:GetAttach(n) asked[self] = (asked[self] or 0) + 1 return get(self, n) end
	end
	local entity = plant.GetEntity
	function plant:GetEntity() names = names + 1 return entity(self) end
	local function look() asked, names, changes = {}, 0, 0 G.paint(true, true) end
	G.paint(true)
	look()
	same("every second: a house as it was left is not gone through", all(asked[house], changes), all(nil, 0))
	same("every second: a striped block always is", asked[block], 1)
	same("every second: what is never painted is not asked again", names, 0)
	terrace.color = block.color look()	-- (the game gives all parts one color after a block was lit up)
	same("a block's part the game recolored is plain again", terrace.color, PLAIN)
	local was = house.color
	house.color, roof.color = PLAIN, PLAIN look()
	same("a house the game made plain has its color again, roof too", all(house.color, roof.color), all(was, was))
	local porch = thing("Decor")
	house.parts[#house.parts + 1] = porch look()
	same("a part it got later (an upgrade) is painted", porch.color, was)
	house.colorizations, house.default_color, house.color = { mouse = 1 }, was, RGBA(200, 0, 0, 0) look()
	house.colorizations, house.default_color, house.color, roof.color = false, false, was, PLAIN look()
	same("after a mark it is gone through once more", all(roof.color, asked[house] ~= nil), all(was, true))
	look()
	same("and then left alone again", asked[house], nil)
	G.repaint(house)
	same("repaint: the roof follows", all(house.color ~= was, roof.color), all(true, house.color))
	look()
	same("and it stays", all(roof.color, asked[house]), all(house.color, nil))
	local new = thing("House", 900, 900) world[#world + 1] = new look()
	same("a new house is painted at the next look", new.color ~= PLAIN or new.T4Color ~= nil, true)
	roof.color = PLAIN look()
	same("a part alone changed: not seen by the quick look", roof.color, PLAIN)
	G.paint(true)
	same("but by the full one, which every tenth look is", roof.color, house.color)
	roof.color = PLAIN
	for i = 1, 9 do same("the thread's look " .. i .. " is the quick one", G.paint_look(true) ~= false and roof.color, PLAIN) end
	G.paint_look(false)
	same("and its tenth the full one", roof.color, house.color)
	world[#world] = nil
	table.remove(house.parts)
end
same("errors so far " .. tostring(G.last_error), G.errors, 0)
its = house.color
-- red under the mouse
house.colorizations, house.default_color, house.color = { mouse = 1 }, its, RGBA(200, 0, 0, 0)
G.paint(false)
same("off: everything plain", plain_street() and red_flag.color == RGBA(200, 10, 10, 0), false)	-- (the marked one still shows its mark)
same("marked: the mark stays, and what comes after it is plain", all(house.color, house.default_color), all(RGBA(200, 0, 0, 0), PLAIN))
G.paint(true)
same("marked and on again: painted when the mark goes", house.default_color, its)
house.colorizations, house.default_color, house.color = false, false, its
-- clicked: the game lights it up in gray, a painted one in its color
do
	T4RulesSet("paint", "all") G.paint(true)
	local gray = GetSelectionColor(house)
	same("lit in its color, not in gray", gray ~= RGB(130, 130, 130), true)
	house.colorizations, house.default_color = { selection = gray }, house.color
	function house:AddColorization(c, source) self.colorizations[source] = c self.color = c end
	local before = house.color
	G.repaint(house)
	same("repaint shows while it is selected", all(house.color ~= before, house.colorizations.selection ~= gray), all(true, true))
	Msg("Presave") same("plain gray in a save", house.colorizations.selection, RGB(130, 130, 130)) Msg("Postsave")
	T4RulesSet("paint", "off") same("off: gray again", house.colorizations.selection, RGB(130, 130, 130))
	same("off: lit in gray", GetSelectionColor(house), RGB(130, 130, 130))
	house.color, house.colorizations, house.default_color = house.default_color, false, false
	T4RulesSet("paint", "all") G.paint(true)
	its = house.color
end
-- a save
T4RulesSet("paint", "all")
same("on", house.color, its)
Msg("Presave") same("none in a save", all(plain_street(), house.color), all(true, PLAIN))
Msg("Postsave") same("and back", house.color, its)
-- the choice made narrower: public buildings and houses go back
T4RulesSet("paint", "blocks") same("back to the blocks", all(house.color, palace.color, block.color ~= PLAIN), all(PLAIN, PLAIN, true))
T4RulesSet("paint", "off") same("switched off", plain_street(), true)
-- without the masks an apartment block is left alone
mask = "" g_T4RULES = nil dofile("mod/t4rules.lua") G = g_T4RULES
block.color = PLAIN T4RulesSet("paint", "blocks")
same("no masks: apartments stay as they are", all(block.color, tenement.color ~= PLAIN or tenement.T4Color ~= nil), all(PLAIN, true))
T4RulesSet("paint", "off") GameType = "Tutorial" T4RulesSet("paint", "all") same("not in a tutorial", plain_street(), true)
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/paint")
