-- The first start (mod/t4start.lua and mod/t4gfx.lua): which resolution and which detail level a new player gets, what
-- happens when that start never draws a picture, and that saved settings are left alone.
dofile("offline/lib.lua")
dofile("offline/start.lua")
local FILES = { "t4gfx", "t4start", "ui4k" }	-- (the order the game loads them in)
local function mode(w, h) return { Width = w, Height = h, RefreshRate = 60 } end
local MODES = { mode(1024, 768), mode(1280, 720), mode(1920, 1080), mode(1920, 1200), mode(2560, 1440), mode(3840, 2160) }
local threads
local function start(saved, how, files)
	how = how or {}
	how.modes = how.modes or MODES
	threads = {}
	CreateRealTimeThread = function(f) threads[#threads + 1] = f end
	start_game(files or FILES, true, saved, how)
end
local function picture() for _, f in ipairs(threads) do f() end end
local function begun() return NATIVE.asked[1] end
local O = function() return DeveloperStorage.EngineOptions end

-- a new player with a present-day card and a 4K screen
start(nil, { gpu = "NVIDIA GeForce RTX 4080 SUPER" })
same("4K: the desktop's resolution", begun(), "start 3840x2160 full")
same("4K: it is saved", O().Width .. "x" .. O().Height, "3840x2160")
same("4K: the detail level", O().Preset, "Ultra")
for option, value in pairs(EngineOptionsData.PresetValues.Ultra) do same("4K: " .. option, O()[option], value) end
same("shadows: the game's own top", NATIVE.set.ShadowmapSize .. " " .. NATIVE.set.ShadowCSMCascades, "2048 1,4,4,4")
same("textures: full size, nothing capped", DTM.CapNormal .. " " .. DTM.CapGloss .. " " .. DTM.CapAO .. " " .. DTM.VideoMemory, "0 0 0 500")
same("the ground in detail out to three times the distance", NATIVE.set.BakedBlendStart, 1200)
same("drawn at full size", NATIVE.set.SceneWidth, 0)
same("the size is noted as being tried", DeveloperStorage.T4FirstStart, 1)
picture()
same("pictures are drawn: the note goes", DeveloperStorage.T4FirstStart, nil)
-- only the shadows and the distance may be short of the top of their list
for option, value in pairs(EngineOptionsData.PresetValues.Ultra) do
	local levels = EngineOptionsData[option]
	if option ~= "Shadows" and option ~= "ViewDistance" then same("Ultra, " .. option .. ": the top level", value, levels[#levels].value) end
end

-- which card gets what
for _, case in ipairs{ { "NVIDIA GeForce GTX 1070", 4095, "Ultra" }, { "AMD Radeon RX 7900 XT", 4095, "Ultra" }, { "AMD Radeon RX 580", 4095, "Ultra" }, { "Intel(R) Arc(TM) A770 Graphics", 4095, "Ultra" },
	{ "Apple M2", 4095, "Ultra" }, { "some card", -1, "Ultra" }, { "Intel(R) UHD Graphics 620", 4095, "High" }, { "Intel(R) Iris(R) Xe Graphics", 2048, "High" }, { "Adreno (TM) 740", 4095, "Medium" },
	{ "llvmpipe (LLVM 15.0.7, 256 bits)", 4095, "Medium" }, { "NVIDIA GeForce GTX 460", 768, "High" }, { "NVIDIA GeForce 8600 GT", 256, "Medium" }, { "something old", 128, "Low" } } do
	start(nil, { gpu = case[1], memory = case[2], desk = { 1920, 1080 } })
	same(case[1] .. ", " .. case[2] .. " MB", O().Preset .. " " .. begun(), case[3] .. " start 1920x1080 full")
	same(case[1] .. ": the options screen's Auto says the same", EngineOptions.GetGpuClass(), case[3])
end

-- a small chip on a large screen: the menus at full size, the 3D picture smaller
for _, case in ipairs{ { 3840, 2160, "50%", -50 }, { 2560, 1440, "Medium", -80 }, { 1920, 1200, "High", 0 } } do
	start(nil, { gpu = "Intel(R) UHD Graphics 770", desk = { case[1], case[2] } })
	same("Intel on " .. case[1] .. "x" .. case[2], begun() .. " " .. O().RenderSize .. " " .. NATIVE.set.SceneWidth, "start " .. case[1] .. "x" .. case[2] .. " full " .. case[3] .. " " .. case[4])
	same("Intel on " .. case[1] .. "x" .. case[2] .. ": the level's name", O().Preset, case[3] == "High" and "High" or "Custom")
end

-- The next start: the game sets the saved options before it knows the mod's levels of Scene Resolution, so they are set
-- again once it does (t4gfx.lua, OnMsg.Autorun).
start(nil, { gpu = "Intel(R) UHD Graphics 770" })
local kept = {}
for k, v in pairs(O()) do kept[k] = v end
start(kept, { gpu = "Intel(R) UHD Graphics 770" })
same("Intel on 4K, the second start: still half size", O().RenderSize .. " " .. tostring(NATIVE.set.SceneWidth) .. " " .. tostring(NATIVE.set.SceneHeight), "50% -50 -50")
start({ Width = 1920, Height = 1080, HardwareDeviceID = "id", Preset = "Custom", ViewDistance = "High", Shadows = "High", RenderSize = "33%", Vsync = "On", Refresh = 60 })
same("33% chosen by hand, with the game's own distance and shadows", tostring(NATIVE.set.SceneWidth) .. " " .. tostring(NATIVE.set.SceneHeight), "-33 -33")

-- the start that never gets as far as a picture
local storage = {}
start(nil)
for i, want in ipairs{ "1920x1080", "1280x720", "0x0", "0x0" } do
	start(O(), { storage = { T4FirstStart = DeveloperStorage.T4FirstStart } })
	same("failed " .. i .. " times", begun(), "start " .. want .. " full")
end
picture()
same("then it works: the note goes", DeveloperStorage.T4FirstStart, nil)
start(nil)
start(O(), { storage = { T4FirstStart = 1 } })
picture()
start(O(), {})
same("the size that worked stays", begun(), "start 1920x1080 full")

-- desktops the game's list does not know, or that are unknown
start(nil, { desk = { 1366, 768 }, modes = { mode(1024, 768), mode(1280, 720), mode(1366, 768) } })
same("a small laptop", begun(), "start 1366x768 full")
start(nil, { desk = { 3440, 1440 } })
same("an odd desktop that is not in the list", begun(), "start 1920x1080 full")
start(nil, { desk = { 0, 0 } })
same("desktop unknown", begun(), "start 1920x1080 full")
start(nil, { desk = { 2560, 1600 } })
same("16:10 and not in the list", begun(), "start 1920x1200 full")
start(nil, { desk = { 0, 0 }, modes = {} })
same("nothing known at all: the engine chooses", begun(), "start 0x0 full")

-- saved settings
local mine = { Width = 1920, Height = 1080, HardwareDeviceID = "id", Preset = "Custom", ViewDistance = "Low", Shadows = "Off", RenderSize = "Medium", Vsync = "On", Refresh = 60 }
start(mine)
same("saved settings stay", begun() .. " " .. O().Shadows .. " " .. O().ViewDistance .. " " .. O().Preset, "start 1920x1080 full Off Low Custom")
same("and nothing is noted", DeveloperStorage.T4FirstStart, nil)
same("the game's own Medium scene", NATIVE.set.SceneWidth, -80)
start({ Width = -1, Height = -1, WindowedWidth = 1600, WindowedHeight = 900, HardwareDeviceID = "id", Preset = "Low" })
same("a window stays a window", begun(), "start 1600x900 frame")
start({ Width = 0, Height = 0, HardwareDeviceID = "id", Preset = "Low" })
same("no size chosen yet (the game's own fallback): the desktop's", begun() .. " " .. O().Preset, "start 3840x2160 full Low")
mine.HardwareDeviceID = "another"
start(mine)
same("another graphics card: chosen anew", begun() .. " " .. O().Preset .. " " .. O().HardwareDeviceID, "start 3840x2160 full Ultra id")

-- one file without the other
start(nil, {}, { "t4gfx" })
same("without the start-up fixes", O().Preset, "Ultra")
start(nil, {}, { "t4start" })
same("without the graphics file", begun() .. " " .. O().Preset, "start 3840x2160 full Low")

-- the lists on the options screen
start(nil)
local function names(option) local t = {} for i, l in ipairs(EngineOptionsData[option]) do t[i] = string.match(l.text, "%]%[(.-)%]") .. "=" .. l.value end return table.concat(t, " ") end
same("Scene Resolution", names("RenderSize"), "33%=33% 50%=50% 64%=Low 80%=Medium 100%=High")
for _, l in ipairs(EngineOptionsData.RenderSize) do
	EngineOptions.ApplyRenderConfig({ RenderSize = l.value })
	same("Scene Resolution " .. l.value, NATIVE.set.SceneWidth .. " " .. NATIVE.set.SceneHeight, ({ ["33%"] = "-33 -33", ["50%"] = "-50 -50", Low = "-64 -64", Medium = "-80 -80", High = "0 0" })[l.value])
end
report("firststart")
