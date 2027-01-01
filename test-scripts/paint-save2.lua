-- Second half of paint-save.lua, in a freshly started game: does the save made with the mask emptied come back with
-- an empty mask? And can the map's own mask still be had? Saves nothing. Run through tools/savetest.sh.
local function say(s) print("[UI4K] TEST: PAINT2 " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local function count(label)
				local W, H = terrain.GetMapSize()
				local n, forced, walk = 0, 0, 0
				for y = 1000, H - 1000, 1500 do for x = 1000, W - 1000, 1500 do
					local p = point(x, y)
					if not terrain.IsPointUnderWater(p) then
						n = n + 1
						if terrain.IsForcedImpassable(p) then forced = forced + 1 end
						if terrain.IsPassable(p) then walk = walk + 1 end
					end
				end end
				say(label .. ": land points " .. n .. ", painted no-go " .. forced .. ", walkable " .. walk .. ", houses " .. #GetObjects{ classes = "House" })
			end
			count("new city, before the load")
			OnMsg.LoadGame = function() count("inside the message") end
			local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4paint_test.sav", say, 2) then return end
			count("after the load")
			local folder = GetMap()
			say("map folder " .. tostring(folder) .. "; the map's own file there: " .. tostring(io.exists(tostring(folder) .. "impassable.grid")) ..
				"; Maps/DoroDoro/ " .. tostring(io.exists("Maps/DoroDoro/impassable.grid")))
			for _, f in ipairs{ tostring(folder) .. "impassable.grid", "Maps/DoroDoro/impassable.grid", "Maps/" .. tostring(GetMapName()) .. "/impassable.grid" } do
				if io.exists(f) then terrain.LoadForcedImpassableMap(f) terrain.RebuildPassability() count("loaded " .. f) break end
			end
		end,
	},
}
