-- The city the player saved at 1:18 on 2026-12-26 ("New Savegame 1", made from "Heaven Island 2"), with the rules as
-- installed and the camera where the save left it: which rule removes each car, and is it drawn inside the screen?
-- Loads the save and saves nothing (run with tools/savetest.sh).
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
local w = lib{ save = "New Savegame 1", game_seconds = 360, speed = 3, max_real = 420, label = "YOUR 1:18 SAVE, AS INSTALLED", fix = true, as_installed = true,
	screen_probe = true, removals = true }
w.ui_size = 675	-- the player's UI size, 160%
return w
