-- Trucks as the game has them, but nobody sets out for less than 5 units. See lib/truckwatch.lua.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/truckwatch.lua")
return lib{ save = "Heaven Island 2", least = 500, game_seconds = 480, label = "least 5 units" }
