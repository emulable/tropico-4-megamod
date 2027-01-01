-- Trucks as the game has them, in the saved city "Max". See lib/truckwatch.lua.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/truckwatch.lua")
return lib{ save = "Max", game_seconds = 480, label = "max" }
