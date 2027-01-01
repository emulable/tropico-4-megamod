-- The strip of set-strip.lua in the last sunlight of the day instead of at night: the same set and the same views.
local _, set = pdofile("ui4k-dev/test-scripts/views/set-strip.lua")
set.rules = { sky = "h18" }
return set
