-- "Getting around" at "Less driving", but with 100 m in place of 150 m saved on foot.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/trafficwatch.lua")
return lib{ save = "Heaven Island 2", game_seconds = 400, speed = 4, max_real = 200, label = "travel 100 m", metro = 6, as_installed = true, rules = { travel = "less" }, after_rules = { UseCarThreshold = 10000 } }
