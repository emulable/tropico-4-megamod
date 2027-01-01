-- "Getting around" at "Less driving", but with the game's own limit for short trips (50 m), so only the metro is favored.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "Heaven Island 2", game_seconds = 400, speed = 4, max_real = 200, label = "travel metro only", metro = 6, as_installed = true, rules = { travel = "less" }, after_rules = { UseCarThreshold = 5000 } }
