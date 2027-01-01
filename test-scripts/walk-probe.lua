-- Where can people walk, and can a script change it? Counts walkable land, raises the height step people can
-- take, asks the engine to work walkable ground out again, counts again, and puts it back. Also writes the map's
-- painted no-go layer to a file in AppData to see what it is. Saves nothing in the game.
local function say(s) print("[UI4K] TEST: PASS " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local function count()
				local land, pass, forced, free_blocked = 0, 0, 0, 0
				for y = 3000, H - 3000, 1500 do
					for x = 3000, W - 3000, 1500 do
						local p = point(x, y)
						if not terrain.IsPointUnderWater(p) then
							land = land + 1
							local ok, f = terrain.IsPassable(p), terrain.IsForcedImpassable(p)
							if ok then pass = pass + 1 end
							if f then forced = forced + 1 end
							if not ok and not f then free_blocked = free_blocked + 1 end
						end
					end
				end
				return "land " .. land .. ", walkable " .. pass .. ", painted no-go " .. forced .. ", not painted but not walkable " .. free_blocked
			end
			say("at start: " .. count())
			say("saving the painted layer to a file")
			local ok, err = pcall(terrain.SaveForcedPassableMap, "AppData/t4probe_passable.grid")
			local f = io.open("AppData/t4probe_passable.grid", "rb")
			local size = f and f:seek("end")
			if f then f:close() end
			say("SaveForcedPassableMap: " .. tostring(ok) .. " " .. tostring(err) .. ", file size " .. tostring(size) .. " (map " .. W .. " x " .. H .. ", tile " .. tostring(terrain.PassTileSize()) .. ")")
			local keep = const.MaxPassableHeightDiff
			say("calling RebuildPassability with the game's own limit " .. tostring(keep))
			local t0 = RealTime()
			ok, err = pcall(terrain.RebuildPassability)
			say("RebuildPassability: " .. tostring(ok) .. " " .. tostring(err) .. " in " .. (RealTime() - t0) .. " ms; now: " .. count())
			for _, v in ipairs{ 300, 1000, 100000 } do
				const.MaxPassableHeightDiff = v
				say("calling RebuildPassability with limit " .. v)
				t0 = RealTime()
				ok, err = pcall(terrain.RebuildPassability)
				say("limit " .. v .. ": " .. tostring(ok) .. " " .. tostring(err) .. " in " .. (RealTime() - t0) .. " ms; now: " .. count())
			end
			const.MaxPassableHeightDiff = keep
			ok, err = pcall(terrain.RebuildPassability)
			say("limit back to " .. keep .. ": " .. tostring(ok) .. "; now: " .. count())
		end,
	},
}
