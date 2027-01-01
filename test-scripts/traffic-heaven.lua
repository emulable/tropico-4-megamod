-- Traffic in the "Heaven Island 2" city with the game's own junction rule (5 game minutes at double speed).
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "Heaven Island 2", game_seconds = 300, speed = 3, max_real = 280 }
