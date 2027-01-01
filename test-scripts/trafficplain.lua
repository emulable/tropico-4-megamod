-- Diagnostic: the "1463_2000" city at normal speed with no measuring hooks: does the game keep its pace?
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "1463_2000", game_seconds = 240, speed = 2, plain = true, max_real = 300, shots = false }
