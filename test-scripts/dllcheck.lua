-- The patch made in memory by faultrep.dll (patch-dll): do the scripts know it, and does a city load and draw.
-- Needs AppData/t4stadium.sav (a copy of a city).
return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	P("window frame value", hr.ShowCollisionsRange, "large letters", g_UI4K and g_UI4K.patched, "window fix", g_UI4K and g_UI4K.window_fix)
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("AppData/t4stadium.sav", P, 2) then return end
	P("after loading: large letters", g_UI4K and g_UI4K.patched)
	Sleep(3000)
	h.shot("city")
	P("done")
end } }
