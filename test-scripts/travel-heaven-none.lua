-- "Getting around" (Mod Options, City): traffic with the rule at "none". Run through tools/savetest.sh, in pairs.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "Heaven Island 2", game_seconds = 400, speed = 4, max_real = 100, label = "travel none", metro = 6, as_installed = true, rules = { travel = "none" } }
