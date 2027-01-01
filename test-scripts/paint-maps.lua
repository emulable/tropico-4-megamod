-- The painted no-go mask on several maps (see paint-probe.lua): is the map's own mask file there to go back to, how
-- much land does it close, and does emptying it let people walk into the sea or up to the edge of the map?
-- Only the land is looked at; no city is founded. Saves nothing.
local function say(s) print("[UI4K] TEST: MAPS " .. s) FlushLogFile() end
local WAS, EMPTY = "AppData/t4paint_was.grid", "AppData/t4paint_empty.grid"
local function count(label)
	local W, H = terrain.GetMapSize()
	local n, forced, walk, sea, wet, deep, edge, edge_walk = 0, 0, 0, 0, 0, 0, 0, 0
	for y = 1000, H - 1000, 1500 do for x = 1000, W - 1000, 1500 do
		local p = point(x, y)
		local pass = terrain.IsPassable(p)
		if terrain.IsPointUnderWater(p) then
			sea = sea + 1
			if pass then
				wet = wet + 1
				if terrain.GetWaterHeight(p) - terrain.GetHeight(p) > 100 then deep = deep + 1 end
			end
		else
			n = n + 1
			if terrain.IsForcedImpassable(p) then forced = forced + 1 end
			if pass then walk = walk + 1 end
		end
	end end
	for i = 0, 200 do
		for _, p in ipairs{ point(W * i / 200, 200), point(W * i / 200, H - 200), point(200, H * i / 200), point(W - 200, H * i / 200) } do
			edge = edge + 1
			if terrain.IsPassable(p) then edge_walk = edge_walk + 1 end
		end
	end
	say("  " .. label .. ": land " .. n .. ", closed " .. forced .. ", walkable " .. walk .. "; water " .. sea .. ", walkable " .. wet .. " (deeper than 1 m: " .. deep .. "); edge of the map " .. edge .. ", walkable " .. edge_walk)
end
return {
	scenario = "game",
	steps = {
		function(h)
			local c0 = RealTime()
			for _, name in ipairs{ "DoroDoro", "Alianza", "RedCanyon", "Fossil2", "HoroHoro", "ForoForo2", "dlcElDorado", "Uone", "specNirvana", "RandomMap" } do
				if RealTime() - c0 > 75000 then say("out of time before " .. name) break end
				if name ~= "DoroDoro" then
					ChangingMap = false
					ChangeMap("Maps/" .. name)	-- (it waits, so not inside pcall)
					Sleep(200)
				end
				local file = GetMap() .. "impassable.grid"
				local W, H = terrain.GetMapSize()
				say(name .. ", " .. W .. " x " .. H .. ", " .. file .. " there: " .. tostring(io.exists(file)))
				if name ~= "DoroDoro" and string.find(GetMap(), "DoroDoro/", 1, true) then say(name .. ": the map did not change") break end
				count("as drawn")
				terrain.SaveForcedImpassableMap(WAS)
				local f = io.open(WAS, "rb") local s = f:read("*a") f:close()
				local a, b, c, d = string.byte(s, 5, 8)
				local w = a + b * 256
				a, b = string.byte(s, 9, 10)
				local hh = a + b * 256
				f = io.open(EMPTY, "wb") f:write(string.sub(s, 1, 24) .. string.rep("\0", (w / 64) * (hh / 64) * 4)) f:close()
				terrain.LoadForcedImpassableMap(EMPTY) terrain.CreateImpassableGuardingArea() terrain.RebuildPassability()
				count("opened, mask " .. w .. " x " .. hh)
				if io.exists(file) then
					terrain.LoadForcedImpassableMap(file) terrain.CreateImpassableGuardingArea() terrain.RebuildPassability()
					count("map's own file again")
				end
			end
			say("END")
		end,
	},
}
