-- Trucks with 1x the load of the game. See lib/truckwatch.lua.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/truckwatch.lua")
return lib{ save = "Heaven Island 2", times = 1, game_seconds = 480, label = "1x" }
