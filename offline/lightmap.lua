-- The light map (mod/t4gfx.lua, make_painter): where light falls, that a change gives the same picture as painting it all anew, and the file.
dofile("offline/lib.lua")
dofile("mod/t4gfx.lua")
local P = g_T4GFX.map.make_painter()
local function paint(m) for i = 1, 100000 do if not m:work(2000) then return end end error("never done") end
local box = { { x = -1000, y = -500, ux = 2000, uy = 0, vx = 0, vy = 1000 } }
local function building(id, x, y, kind, c, s) return { id = id, x = x, y = y, z = 1500, c = c or 4096, s = s or 0, shape = box, shape_key = "box", high = 2000, kind = kind } end
local function new() return P.new{ w = 128, h = 128, cell = 100, z0 = 1000, zstep = 50 } end
local m = new()
m:update{ building(1, 5000, 5000, "house") }
paint(m)
local light, high, ground, wall = m:at(50, 50)
same("under the roof: no light on the ground, all of it for the walls", light .. " " .. wall, "0 140")
same("how high it is, and its ground", high .. " " .. ground, "40 10")
local foot, away, far = m:at(50, 55), m:at(50, 57), m:at(50, 62)
same("brightest at the foot of the wall, then less, then none", foot > away and away > 0 and far == 0, true)
same("the wall's light ends close to the wall", select(4, m:at(50, 58)), 0)
same("open country", table.concat({ m:at(10, 10) }, " "), "0 0 0 0")
-- turned by a quarter: long the other way
local t = new()
t:update{ building(1, 5000, 5000, "house", 0, 4096) }
paint(t)
same("turned with the building", select(4, t:at(50, 58)) .. " " .. select(4, t:at(58, 50)), "140 0")
-- a change
m:update{ building(1, 5000, 5000, "house"), building(2, 7500, 5000, "fun") }
paint(m)
local version = m.version
m:update{ building(1, 5000, 5000, "house"), building(2, 7500, 5000, "fun") }
same("nothing changed: nothing to do", tostring(m:busy()) .. " " .. (m.version - version), "false 0")
m:update{ building(2, 7500, 5000, "fun") }
paint(m)
local fresh = new()
fresh:update{ building(2, 7500, 5000, "fun") }
paint(fresh)
local function file(map)
	local out = {}
	local f = { write = function(_, text) out[#out + 1] = text end }
	f:write(P.dds_header(map.w, map.h))
	local state = map:write_begin()
	repeat until map:write_rows(state, f, 64)
	return table.concat(out)
end
fresh.head, m.head = "headheadheadhead", "headheadheadhead"
same("one torn down: the same as painted anew", file(m) == file(fresh), true)
same("the file: header and four bytes for each dot", #file(m), 128 + 128 * 128 * 4)
same("its first dots hold the map's numbers", string.sub(file(m), 129, 144), "headheadheadhead")
report("offline/lightmap")
