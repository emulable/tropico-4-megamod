-- The city the player saved at 1:18 on 2026-12-26 with the GAME'S OWN traffic rules (run as your-junction-game:notraffic),
-- camera where the save left it: how many cars does the game remove inside the picture? Loads the save, saves nothing.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
local w = lib{ save = "New Savegame 1", game_seconds = 360, speed = 3, max_real = 420, label = "YOUR 1:18 SAVE, THE GAME'S OWN RULES", removals = true }
w.ui_size = 675
return w
