-- The graph line colors, with and without the game's Colorblind Mode, against the game's own GetColor.
dofile("offline/lib.lua")
GraphCtrl = {}
dofile(GAME .. "UI/ControlSets/uiGraph.lua")
local game = {}
for i = 1, 12 do game[i] = GetColor(i) end
AccountStorage = { GeneralOptions = { Colorblind = false } }
local text = {}
-- only the one block of ui4k.lua: the file as a whole takes the engine's drawing functions apart
dofile("offline/charts-part.lua")
for i = 1, 12 do same("mode off, row " .. i, GetColor(i), game[i]) end
AccountStorage.GeneralOptions.Colorblind = true
local seen = {}
for i = 1, 11 do
	local c = GetColor(i)
	same("mode on, row " .. i .. " differs from the game's", c ~= game[i], true)
	same("mode on, row " .. i .. " is its own color", seen[c], nil)
	seen[c] = true
end
same("row 1", GetColor(1), RGB(0, 102, 0))
same("row 12 stays the game's", GetColor(12), game[12])
g_UI4K.colorblind_charts = false
same("switched off in the file", GetColor(1), game[1])
AccountStorage = nil
g_UI4K.colorblind_charts = true
same("no account loaded yet", GetColor(1), game[1])
report("offline/charts")
