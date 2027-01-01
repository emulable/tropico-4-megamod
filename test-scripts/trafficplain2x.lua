-- Diagnostic: the "1463_2000" city at double speed with no measuring hooks.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "1463_2000", game_seconds = 240, speed = 3, plain = true, max_real = 200, shots = false }
