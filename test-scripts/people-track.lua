-- The people tracking trial in a new sandbox city (13 homeless of 50 at the start): the one tenement gets room for
-- 8 more families at the start of each year, so people really move out of shacks. Read-only otherwise. Saves nothing.
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/peoplewatch.lua")
return lib{ months = 40, real_seconds = 100, enlarge = 8, label = "NEW CITY" }
