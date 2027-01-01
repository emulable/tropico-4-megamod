-- Trucks as the game has them, in the saved city "1463_2000". See lib/truckwatch.lua.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/truckwatch.lua")
return lib{ save = "1463_2000", game_seconds = 480, label = "1463" }
