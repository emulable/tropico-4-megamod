-- Traffic in the "1463_2000" city with the new rule: cars keep junctions clear (5 game minutes at double speed).
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "1463_2000", game_seconds = 300, speed = 3, max_real = 280, fix = true }
