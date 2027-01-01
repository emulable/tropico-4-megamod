-- "Getting around" (Mod Options, City): traffic with the rule at "game". Run through tools/savetest.sh, in pairs.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "1463_2000", game_seconds = 400, speed = 4, max_real = 200, label = "travel game", as_installed = true, rules = { travel = "game" } }
