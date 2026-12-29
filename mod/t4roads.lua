-- Tropico 4: roads through the maps' painted "no building here" areas.
--
-- Every map carries a mask painted by its designers. The road tool refuses any road that touches a masked cell
-- and says "The terrain is unsuitable for construction", whatever the ground looks like: on DoroDoro over half
-- the land is masked, and 94 of every 100 such refusals are the mask and not a slope. That is why a road often
-- cannot go where it plainly looks as if it could.
--
-- The check sits inside the game program, so it needs the exe change made by patch-exe.ps1: with it, the road
-- test skips the mask whenever the engine variable const.RoadWidth is not 400. The game creates that variable
-- and never reads it; this file sets it. Without the exe change the painted areas still stop roads.
--
-- Still refused, as before: roads under water, outside the map, through buildings and rocks, and ground that
-- really is too steep.
--
-- Second change, which needs no exe change: the sideways slope limit. The game has two slope limits for a road,
-- 30 degrees of climb along it and 20 degrees of tilt across it (both measured on its own smoothed version of
-- the ground). The tilt limit is the one that refuses ordinary-looking ground: a road along the side of a
-- gentle rise. side_slope = 1 raises it from 20 to 25 degrees, which on DoroDoro allows 11% more of the test
-- pieces and none that climbs more than the game already allows. The climb limit is deliberately left alone:
-- raising it by only 2.5 degrees let a road run straight up a rock face.
--
-- Installed like the other mod files (three copies, see install.ps1). It runs once per Lua load.

g_T4ROADS = rawget(_G, "g_T4ROADS") or {
	ignore_mask = true,	-- false: roads obey the painted areas again (the stock rule)
	side_slope = 1,		-- sideways slope a road may lie on: 0 = the game's own 20 degrees, 1 = 25, 2 = 30
	patched = false,	-- set below: does the exe have the switch?
}
local G = g_T4ROADS

local STOCK, FREE = 400, 401	-- const.RoadWidth: 400 is the value the game gives it
local TILT = { [0] = 1200, [1] = 1500, [2] = 1800 }	-- const.RoadMaxTiltAngle, in sixtieths of a degree

-- The switch is in the exe if both byte patterns of the patched road test occur in it, each exactly once (the
-- bytes patch-exe.ps1 writes). No exe, or a pattern missing or doubled, means the exe is the original.
local SWITCH_BYTES = { "84 C0 75 1F 81 3D", "90 01 00 00 75 1F" }

-- "55 8B EC" -> the bytes they stand for
local function hex_bytes(hex)
	local s = string.gsub(hex, " ", "")
	local out = {}
	for i = 1, #s, 2 do
		out[#out + 1] = string.char(tonumber(string.sub(s, i, i + 1), 16))
	end
	return table.concat(out)
end

-- true if the bytes occur exactly once in data
local function found_once(data, bytes)
	local at = string.find(data, bytes, 1, true)
	return at ~= nil and string.find(data, bytes, at + 1, true) == nil
end

local function exe_has_switch()
	local ok, found = pcall(function()
		-- faultrep.dll (patch-dll) patches in memory, all or nothing; the window frame it puts into
		-- hr.ShowCollisionsRange (with or without border) says that it has.
		local dll = io.open("faultrep.dll", "rb")
		if dll then
			dll:close()
			local first = hr.ShowCollisionsRange
			if first == 281935872 or first == -1879048192 then return true end
		end
		local f = io.open("Tropico4.exe", "rb")
		if not f then return false end
		local data = f:read("*a")
		f:close()
		-- (Steam's exe is wrapped: nothing can be found in the file)
		if string.find(string.sub(data, 1, 4096), ".bind\0", 1, true) then return false end
		for i = 1, #SWITCH_BYTES do
			if not found_once(data, hex_bytes(SWITCH_BYTES[i])) then return false end
		end
		return true
	end)
	return ok and found or false
end

-- Puts the switch where the option says. Safe to call at any time, any number of times.
function T4RoadsApply()
	local want = (G.patched and G.ignore_mask) and FREE or STOCK
	local c = rawget(_G, "const")
	if not c then return end
	pcall(function() if c.RoadWidth ~= want then c.RoadWidth = want end end)
	local tilt = G.tilt or TILT[G.side_slope] or TILT[0]	-- G.tilt: set by the Road slopes rule of t4rules.lua
	pcall(function() if c.RoadMaxTiltAngle ~= tilt then c.RoadMaxTiltAngle = tilt end end)
end

G.patched = exe_has_switch()
T4RoadsApply()

function OnMsg.Autorun()
	T4RoadsApply()
	-- and again each time the road tool is picked up, so a changed option takes effect at once
	local rc = rawget(_G, "road_construction")
	if rc and rc.Activate and not rawget(rc, "T4RoadsWrapped") then
		local activate = rc.Activate
		rc.T4RoadsWrapped = true
		rc.Activate = function(self, ...)
			T4RoadsApply()
			return activate(self, ...)
		end
	end
end

print("[T4ROADS] " .. (G.patched and ("exe switch found; roads " .. (G.ignore_mask and "ignore" or "obey") .. " the maps' painted no-go areas")
	or "the exe has no road switch (run patch-exe.ps1): painted no-go areas still stop roads") ..
	"; sideways slope limit " .. (TILT[G.side_slope] or TILT[0]) / 60 .. " degrees")
