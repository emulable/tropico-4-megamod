-- Soak: the big saved city "1463_2000" for many game years at 32x with every mod file installed, the people
-- tracking trial running alongside (read-only). Run with tools/savetest.sh. Saves nothing.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/peoplewatch.lua")
return lib{ save = "1463_2000", months = 26, real_seconds = 200, label = "BIG CITY 1463_2000" }
