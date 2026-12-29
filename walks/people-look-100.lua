-- The People in Need page at UI size 100% (set T4_QUIET_SIZE for the picture size). See walks\lib\peoplelook.lua.
local ok, look = pdofile("ui4k-dev/walks/lib/peoplelook.lua")
if not ok then error("peoplelook.lua: " .. tostring(look)) end
return look(1080)
