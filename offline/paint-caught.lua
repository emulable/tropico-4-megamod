-- Building colors with the game's own recolor step caught (mod/t4rules.lua, G.paint_hooks): a building is painted once,
-- and again when the game does something to it. Against the game's own Colorizable.lua; offline/paint.lua has the same
-- buildings without the catch, looked at every second.
dofile("offline/lib.lua")
io = { exists = function() return false end, createpath = function() end, listfiles = function() return {} end }
RGBA = function(r, g, b, a) return a * 1000000000 + r * 65536 + g * 256 + b end
RGB = function(r, g, b) return RGBA(r, g, b, 1) end
local PLAIN, GRAY, RED = RGBA(100, 100, 100, 0), RGB(130, 130, 130), RGB(255, 0, 0)
editor = { Active = 0 }
local maps = 0
InvalidateMinimap = function() maps = maps + 1 end
dofile(GAME .. "Classes/Colorizable.lua")
RegisterColorizationSource("employment", 99)
local world, thread, changes, asked, lists = {}, false, 0, {}, 0
g_Classes = {}
local function class(name, parent)
	g_Classes[name] = { class = name, IsKindOf = function(self, k)
		local c = name
		while c do if c == k then return true end c = g_Classes[c] and g_Classes[c].up end
		return false
	end, up = parent or false }
end
class("Building") class("House", "Building") class("Apartment", "Building") class("Apartment_01", "Apartment") class("Palace", "Building")
class("PowerPlant", "Building") class("Decor") class("Apartment_01_Upgrade_01", "Decor") class("Road") class("ParSystem") class("Unit") class("Light")
-- the two other classes of the game that are caught, as far as they matter here
local inits, thing = 0, nil
classdefs.Building = { GameInit = function(self, how) inits = inits + 1 self.made = how or true return "made" end }
classdefs.AutoAttachObject = { SetState = function(self, state)	-- (HGE/Classes/AutoAttach.lua: the parts of the old state go, new ones come)
	if self.state == state then return end
	self.state = state
	for i = #self.parts, 1, -1 do if self.parts[i].of_state then table.remove(self.parts, i) end end
	local part = thing("Decor")
	part.of_state = true
	self.parts[#self.parts + 1] = part
	return "set"
end }
local flat = {}	-- a building's class, as the game builds it after OnMsg.ClassesGenerate: a copy of all it inherits
function thing(name, x, y, color)
	local o = { class = name, color = color or PLAIN, parts = {}, state = "idle", minimap_size = 0 }
	function o:GetEntity() return name end
	function o:IsKindOf(k) return g_Classes[name]:IsKindOf(k) end
	function o:GetPos() return point(x or 0, y or 0) end
	function o:GetColorModifier() return self.color end
	function o:SetColorModifier(c) if self.color ~= c then changes = changes + 1 end self.color = c end
	function o:GetNumAttaches() return #self.parts end
	function o:GetAttach(i) asked[self] = (asked[self] or 0) + 1 return self.parts[i] end
	function o:GetAttachSpot() return 1 end
	function o:GetSpotName() return "Origin" end
	function o:GetStateText() return self.state end
	return setmetatable(o, { __index = flat })
end
InvalidPos = function() return point(-1, -1) end
IsValid = function(o) return o and not o.gone end
IsGameSaving = function() return false end
GetObjects = function() lists = lists + 1 local t = {} for i = 1, #world do t[i] = world[i] end return t end
GetInGameInterface = function() return true end
GameType = "Sandbox"
GetMaterialProperties = function() return { Colorization = "textures/74340000000000000000000000000001.dds" } end
GetSelectionColor = function() return GRAY end
GetRGB = function(c) local v = c % 1000000000 return v / 65536 % 256, v / 256 % 256, v % 256 end
local seed = 0
AsyncRand = function(n) seed = (seed * 75 + 74) % 65537 return seed % n end
IsValidThread = function(t) return t == thread end
CreateRealTimeThread = function(f) thread = f return f end
dofile("mod/t4rules.lua")
local G = g_T4RULES
DayNightCycle = {}
local game_set = classdefs.Colorizable.SetColorInternal
Msg("ClassesGenerate", classdefs)
local ours = classdefs.Colorizable.SetColorInternal
Msg("ClassesGenerate", classdefs)	-- (the same classes a second time)
same("the game's recolor is caught", G.paint_caught, true)
same("and is ours, once", tostring(ours ~= game_set) .. " " .. tostring(classdefs.Colorizable.SetColorInternal == ours), "true true")
for _, parent in ipairs{ "AutoAttachObject", "Colorizable", "Building" } do for k, v in pairs(classdefs[parent]) do flat[k] = v end end
g_Classes.Colorizable = classdefs.Colorizable

local function all(...) local t = { ... } for i = 1, #t do t[i] = tostring(t[i]) end return table.concat(t, " ") end
for i = 1, 60 do world[i] = thing(i % 2 == 0 and "House" or "Apartment_01", i * 1100, i % 7 * 1300) end
local block, house, plant, palace = world[1], world[2], thing("PowerPlant"), thing("Palace")
world[61], world[62] = plant, palace
local terrace, roof, smoke = thing("Decor"), thing("Decor"), thing("ParSystem")
block.parts, house.parts = { terrace }, { roof, smoke }
local function look(n) asked, changes = {}, 0 for i = 1, n or 1 do same("a look goes on", G.paint_look(true) ~= false, true) end end
local function walked() local n = 0 for _ in pairs(asked) do n = n + 1 end return n end
local function select(o) o:AddColorization(GetSelectionColor(o), "selection") end
local function deselect(o) o:RemoveColorization("selection") end

T4RulesSet("paint", "all")
same("painted when it is chosen", all(block.color ~= PLAIN, house.color ~= PLAIN, roof.color == house.color, terrace.color, smoke.color, plant.color), all(true, true, true, PLAIN, PLAIN, PLAIN))
same("errors so far " .. tostring(G.last_error), G.errors, 0)

-- nothing happens: next to nothing is done
lists = 0
look()
same("a look: two of the 62 buildings are gone through", all(walked(), changes), all(2, 0))
look(119)
same("two minutes: the list of buildings was asked for four times (62 buildings, two a second)", lists, 4)
same("two minutes: nothing changed", changes, 0)

-- a striped block is clicked and let go: the game gives all its parts the block's color
local its = block.color
select(block)
same("clicked: lit in its color, parts too (the game's doing)", all(block.color ~= its, block.color ~= GRAY, terrace.color == block.color), all(true, true, true))
asked, changes = {}, 0
deselect(block)
same("let go: its color, and its other parts plain again, at once", all(block.color, terrace.color), all(its, PLAIN))
same("let go: nothing of the mark is left", all(block.colorizations, block.default_color), all(false, false))
look()
same("and the next look finds nothing to do", changes, 0)
-- an upgrade: the game puts the part up and lights the building (Building:SetEnabledUpgrade)
local upgrade = thing("Apartment_01_Upgrade_01")
block.parts[2] = upgrade
select(block) deselect(block)
same("an upgrade has the block's color, the other part has not", all(upgrade.color, terrace.color), all(its, PLAIN))
-- a house
local was = house.color
select(house)
local porch = thing("Decor")
house.parts[3] = porch
deselect(house)
same("a house let go: itself, the roof and a part it got meanwhile", all(house.color, roof.color, porch.color, smoke.color), all(was, was, was, PLAIN))
-- red under the bulldozer, then a click on top, then both gone
house:AddColorization(RED, "DemolishTool") select(house)
same("two marks: the stronger shows", house.color, RED)
house:RemoveColorization("DemolishTool")
same("one gone: the other shows, the paint waits", all(house.color ~= was, house.default_color), all(true, was))
deselect(house)
same("both gone: painted", all(house.color, roof.color), all(was, was))
-- an overlay marks every building and takes the marks off again
for i = 1, #world do world[i]:AddColorization(RED, "employment") end
same("overlay: red", all(block.color, house.color, plant.color), all(RED, RED, RED))
for i = 1, #world do world[i]:RemoveColorization("employment") end
same("overlay gone: as before", all(block.color, terrace.color, upgrade.color, house.color, roof.color, plant.color), all(its, PLAIN, its, was, was, PLAIN))
-- the game's routine runs once each time, with what it was given
house.minimap_size, maps = 1, 0
select(house) deselect(house)
same("the game's own routine ran once for each", maps, 2)
house.minimap_size = 0
-- what is not a building, or not one to paint
local road = setmetatable(thing("Road"), { __index = flat })
road:AddColorization(RED, "DemolishTool") road:RemoveColorization("DemolishTool")
same("a road goes back to what it was", road.color, PLAIN)
select(plant) deselect(plant)
same("a power plant too", all(plant.color, plant.T4Color), all(PLAIN, nil))
same("errors so far " .. tostring(G.last_error), G.errors, 0)

-- new buildings
local new = thing("House", 900, 900)
world[#world + 1] = new
same("a new house: the game's own start runs, and says what it said", all(new:GameInit("by hand"), new.made, inits), all("made", "by hand", 1))
same("a new house is painted as it is put up", new.color ~= PLAIN or new.T4Color ~= nil, true)
local fence = thing("Decor")
new.parts[1] = fence	-- (what it gets in its first second)
look()
same("and what it got right after, at the next look", fence.color, new.color)
local built = thing("House", 950, 950)
world[#world + 1] = built
Msg("PlaceObject", built)
same("a building site that is finished", built.color ~= PLAIN or built.T4Color ~= nil, true)
Msg("PlaceObject", road)
local odd = thing("Apartment_01", 990, 990)
world[#world + 1] = odd	-- (put up some way nothing told of)
look(60)
same("a building nothing told of: painted within the minute", odd.color ~= PLAIN, true)
same("errors so far " .. tostring(G.last_error), G.errors, 0)

-- another state: the game takes parts off and puts up new ones
was = house.color
same("another state: the game's routine says what it said", house:SetState("working"), "set")
local lamp = house.parts[#house.parts]
same("its new part is plain at first", all(lamp.of_state, lamp.color), all(true, PLAIN))
look()
same("and painted at the next look", lamp.color, was)
house:SetState("working") look()
same("the same state again: nothing to look at", asked[house], nil)
plant:SetState("working") look()
same("a building without paint: nothing to look at", asked[plant], nil)
-- a part that came with no word from the game: the safety pass
local trash = thing("Decor")
house.parts[#house.parts + 1] = trash
look()
same("a part nothing told of: not at once", trash.color, PLAIN)
look(60)
same("but within the minute", trash.color, was)
-- a building being torn down (Building:Decay): the game keeps its own recolor away from it and darkens it
palace.SetColorInternal = function() end
palace.color = RGBA(0, 0, 0, 0)
look(61)
same("torn down: stays dark", palace.color, RGBA(0, 0, 0, 0))
palace.gone = true

-- Repaint, the choice, a save
local before = block.color
G.repaint(block)
same("repaint: another color, parts as they should be", all(block.color ~= before, upgrade.color == block.color, terrace.color), all(true, true, PLAIN))
select(block) deselect(block)
same("repaint: kept when clicked and let go", all(upgrade.color == block.color, block.color ~= before), all(true, true))
T4RulesSet("paint", "blocks")
same("the choice made narrower: houses plain, blocks stay", all(house.color, roof.color, block.color ~= PLAIN), all(PLAIN, PLAIN, true))
select(house) deselect(house)
same("a house let go then: plain", all(house.color, roof.color), all(PLAIN, PLAIN))
T4RulesSet("paint", "all")
same("wider again: its old color", house.color, was)
its = block.color
select(block)
Msg("Presave")
same("a save: plain, and the mark is the game's gray", all(house.color, block.default_color, block.colorizations.selection), all(PLAIN, PLAIN, GRAY))
deselect(block)
same("let go while the save is written: stays plain", all(block.color, upgrade.color), all(PLAIN, PLAIN))
Msg("Postsave")
same("after the save: back", all(block.color, upgrade.color, terrace.color, house.color), all(its, its, PLAIN, was))
T4RulesSet("paint", "off")
select(block) deselect(block) select(house) deselect(house)
same("off: plain, whatever is clicked", all(block.color, upgrade.color, house.color, roof.color), all(PLAIN, PLAIN, PLAIN, PLAIN))
local last = thing("House", 20, 20)
world[#world + 1] = last
last:GameInit()
same("off: a new house is plain", last.color, PLAIN)
T4RulesSet("paint", "all")
same("on: all of them again", all(block.color, upgrade.color, house.color, last.color ~= PLAIN or last.T4Color ~= nil), all(its, its, was, true))
same("errors so far " .. tostring(G.last_error), G.errors, 0)

-- something of ours fails: the game's own routine is done all the same, and the buildings are looked at every second again
do
	local right = G.paint_recolored
	G.paint_recolored = function() error("broken") end
	local out = PrintedLines(function() select(block) deselect(block) end)
	same("ours fails: the game's part is done", all(block.color, block.colorizations), all(its, false))
	same("ours fails: said once", all(#out, G.errors, G.paint_caught), all(1, 1, false))
	same("the game's color is on every part for now", terrace.color, its)
	G.paint_recolored = right
	select(house) deselect(house)
	same("no more is caught", G.errors, 1)
	look()
	same("the look of every second puts it right, as it did before", terrace.color, PLAIN)
	look()
	same("and goes through a striped block every time", asked[block] ~= nil, true)
	G.errors = 0
end
-- a game whose classes are others
same("no such class: no error", pcall(G.paint_hooks, {}), true)
same("... and nothing is caught", G.paint_caught, false)
same("the recolor step is missing: the same", all(pcall(G.paint_hooks, { Colorizable = {}, Building = classdefs.Building }), G.paint_caught), all(true, false))
local only = { Colorizable = { SetColorInternal = function() end } }
same("only the recolor step: caught, no error", all(pcall(G.paint_hooks, only), G.paint_caught), all(true, true))
-- not a city the rules may touch
GameType = "Tutorial"
block.color, upgrade.color = PLAIN, PLAIN
G.paint_hooks(classdefs)
select(block) deselect(block)
same("not in a tutorial", all(block.color, upgrade.color), all(PLAIN, PLAIN))
same("errors " .. tostring(G.last_error), G.errors, 0)
report("offline/paint-caught")
