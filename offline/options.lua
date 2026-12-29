-- The options screen (mod/t4gfx.lua): the detail preset "Max", ambient occlusion and the note about textures, against
-- the game's own EngineOptions.lua and GameOptionsData.lua.
dofile("offline/lib.lua")
HGE = "../Packs/boot/persist/Game/HGE/"
local set, moved = {}, 0
hr = setmetatable({ GetHardwareInfo = function() return { videomem = 4096, gpu = "some card", desktop_x = 3840, desktop_y = 2160 } end,
	GetVideoModes = function() return {} end, GetHardwareDeviceID = function() return "id" end, GetMode = function() return 1, 1, 60 end },
	{ __index = set, __newindex = function(_, k, v) if k == "EnablePostProcSSAO" then moved = moved + 1 end set[k] = v end })
set.EnablePostProcSSAO, set.SSAO = 0, nil
DTM, config, sound = {}, {}, { group_volumes = {}, types = {} }
DefaultAccountStorage = { GeneralOptions = { Sound = 1, Voice = 1, Music = 1, CameraMoveSpeed = 1 } }
function GetProcessorDescription() return "cpu", 8 end
AccountStorage, cameraRTS = { GeneralOptions = {} }, { SetProperties = function() end }
set.RTSCamera = {}
function SetTypeVolume() end
local predicates = {}
function SetPostProcPredicate(k, v) predicates[k] = v end
function IsDemo() return false end
function Entangle(t) return t end
function Translatef(t) return t end
UIL = { GetScreenSize = function() return point(3840, 2160) end }
local real_dofile = dofile
dofile = function(name) return real_dofile((string.gsub(name, "^hge/", HGE))) end
real_dofile(HGE .. "core/EngineOptions.lua")
real_dofile(HGE .. "core/GameOptions.lua")
real_dofile("mod/t4gfx.lua")
local G = g_T4GFX
Msg("ClassesGenerate", classdefs)
-- the lighting sets, as the game's data have them
local own = { Morning = 100, Day = false, Clouds = 39, Rainy = false, Sunset = 100, Night = 97, Lightning = false, ["Rainy (desi)"] = false }
local gray = { Clouds = 130, Rainy = 160, Lightning = 160, ["Rainy (desi)"] = 160 }	-- percent of the clear-weather strength
DataInstances = { Lightmodel = {} }
for name, v in pairs(own) do DataInstances.Lightmodel[name] = { name = name, pp_ssao_strength = v or nil } end
local asked = 0
LightmodelManager = { ForceUpdate = function() asked = asked + 1 end }
local function strengths(want)
	for name, v in pairs(own) do
		local got = rawget(DataInstances.Lightmodel[name], "pp_ssao_strength") or false
		if want == "own" and got ~= v or want ~= "own" and got ~= Min(want * (gray[name] or 100) / 100, ({ [280] = 350, [450] = 500 })[want] or 220) then return name .. " " .. tostring(got) end
	end
	return "right"
end

local list = {}
for i, p in ipairs(EngineOptionsData.Presets) do list[i] = p.value end
same("the presets in order", table.concat(list, " "), "Auto Low Medium High Ultra Max Custom")
-- nothing in Max may be below the top of its list
for option, value in pairs(EngineOptionsData.PresetValues.Max) do
	local levels = EngineOptionsData[option]
	same("Max, " .. option .. ": the top level", value, levels[#levels].value)
end
for option in pairs(EngineOptionsData.PresetValues.High) do same("Max sets " .. option, EngineOptionsData.PresetValues.Max[option] ~= nil, true) end
for _, name in ipairs{ "ViewDistance", "Shadows", "Presets" } do
	for _, level in ipairs(EngineOptionsData[name]) do same(name .. " " .. level.value .. ": a text the game's Translate takes", string.find(level.text, "^%[%[.*%]%[.+%]%[.*%]%]$") ~= nil, true) end
end

-- picked on the options screen: one click sets everything, and OK hands it to the engine
local class = classdefs.EngineOptionsClass
local screen = setmetatable({ Resolution = point(3840, 2160), WindowedResolution = point(1024, 720), Preset = "High" }, { __index = class })
for option, value in pairs(EngineOptionsData.PresetValues.High) do screen[option] = value end
screen:SetPreset("Max")
for option, value in pairs(EngineOptionsData.PresetValues.Max) do same("one click: " .. option, screen[option], value) end
same("and the list says Max", screen.Preset, "Max")
local saved = {}
screen:Save(saved, {})
same("nothing done before OK", hr.EnablePostProcSSAO, 0)
EngineOptions.ApplyRenderConfig(saved)
same("Max: ambient occlusion", hr.EnablePostProcSSAO, 1)
same("Max: a strength for every time of day", strengths(100), "right")
same("Max: the light is asked for again", asked, 1)
same("Max: shadows", hr.ShadowmapSize, 8192)
same("Max: trees", hr.LODDistanceModifier, 3000)
same("Max: ground", hr.BakedBlendStart, 1200)
same("Max: textures", DTM.VideoMemory, 500)
same("Max: edges", predicates.fxaasharp, true)
local before = moved
EngineOptions.ApplyRenderConfig(saved)
same("applied again: the switch is not touched", moved, before)
-- a change by hand
screen:SetShadows("High")
same("one thing changed: Custom", screen.Preset, "Custom")
saved = {}
screen:Save(saved, {})
EngineOptions.ApplyRenderConfig(saved)
same("Custom: ambient occlusion off", hr.EnablePostProcSSAO, 0)
same("Custom: the game's strengths", strengths("own"), "right")
-- from Mod Options
for _, case in ipairs{ { 100, 1, 100 }, { 170, 1, 170 }, { 280, 1, 280 }, { 450, 1, 450 }, { 100, 1, 100 }, { 0, 0, "own" } } do
	G.shade = case[1]
	G.apply_shade()
	same("shade " .. case[1] .. ": switch", hr.EnablePostProcSSAO, case[2])
	same("shade " .. case[1] .. ": strengths", strengths(case[3]), "right")
end
-- never asked for: nothing is touched at all
before, asked = moved, 0
G.apply_shade()
same("off and off: nothing touched", (moved - before) .. " " .. asked, "0 0")
-- the light sets made anew while it is on (the scripts are loaded again)
G.shade = 100
G.apply_shade()
for name, v in pairs(own) do DataInstances.Lightmodel[name] = { name = name, pp_ssao_strength = v or nil } end
G.apply_shade()
same("new light sets get it, too", strengths(100), "right")
G.shade = 0
G.apply_shade()
same("and give it back", strengths("own"), "right")
-- a loaded city is lit by the copy of a light set that came with its save: the set itself goes back in its place
local copy = { name = "Rainy", pp_ssao_strength = 220 }
LightmodelManager.base_lm = copy
G.shade = 450
G.apply_shade()
same("a loaded city: the level reaches it", LightmodelManager.base_lm == DataInstances.Lightmodel.Rainy, true)
G.shade = 0
G.apply_shade()
LightmodelManager.base_lm = copy
Msg("LoadGame")
same("a loaded city with it off: the set, not the copy", LightmodelManager.base_lm == DataInstances.Lightmodel.Rainy, true)
-- without light sets
DataInstances, LightmodelManager = nil, nil
G.shade = 100
same("no light sets: no error", pcall(G.apply_shade), true)
G.shade = 0
G.apply_shade()

-- the mod's own picture effects, in the list the game's own script builds
do
	local files, writable = {}, true
	local real = io
	io = { exists = function(n) return files[n] ~= nil end, createpath = function() end, open = function(n, mode)
		if string.sub(mode or "r", 1, 1) == "w" then
			if not writable then return nil end
			return { write = function(_, t) files[n] = t end, close = function() end }
		end
		return files[n] and { read = function() return files[n] end, close = function() end }
	end }
	table.append = table.append or function(t, more) for _, v in ipairs(more) do t[#t + 1] = v end end
	function DepthTextureType() return 2 end
	const = rawget(_G, "const") or {}
	set.EnablePostProcSSAO, set.EnablePostProcBloom, set.EnablePostProcSunBeams, set.EnablePostProcDOF, set.EnableDownsample = 0, 1, 1, 0, 0
	set.EnablePostProcLUT, set.SSAORadius = 0, 700
	real_dofile(HGE .. "../Game/Postprocessing.lua")
	local games = PP_Rebuild
	local function list()
		local t = {}
		for _, s in ipairs(pp_effect.stages) do t[#t + 1] = (s.shader or "") .. ":" .. (s.pass or "") .. ":" .. table.concat(s.inputs or {}, ",") .. ":" .. (s.output or "") end
		for _, r in ipairs(pp_effect.registers) do t[#t + 1] = r.name .. ":" .. (r.size or r.size_div or "") .. ":" .. (r.format or "") .. ":" .. (r.id or "") end
		return table.concat(t, "\n")
	end
	local function stage(pass) for i, s in ipairs(pp_effect.stages) do if s.pass == pass then return s, i end end end
	local function made(ssao) set.EnablePostProcSSAO = ssao games() local l = list() return l end
	local plain, shaded = made(0), made(1)
	DataInstances = { Lightmodel = { Day = { name = "Day" } } }
	LightmodelManager = { ForceUpdate = function() end }
	G.shade, G.sharpen, G.picture_file, G.game_radius = 0, 0, nil, nil
	set.EnablePostProcSSAO = 0
	Msg("ClassesGenerate", classdefs)
	same("the list is wrapped", PP_Rebuild ~= games and PP_Rebuild == G.picture_wrapper, true)
	local wrapper = PP_Rebuild
	Msg("ClassesGenerate", classdefs)
	same("once", PP_Rebuild, wrapper)
	PP_Rebuild()
	same("both off: the game's list", list(), plain)
	same("both off: no file", next(files), nil)
	-- levels of ambient occlusion
	for _, case in ipairs{ { 100, 1300 }, { 170, 1940 }, { 280, 2945 }, { 450, 4500 } } do
		G.shade = case[1]
		G.apply_shade()
		same("radius at " .. case[1], hr.SSAORadius, case[2])
	end
	PP_Rebuild()
	local name, text = next(files)
	same("one file", name == G.picture_file and next(files, name) == nil and string.find(name, "^AppData/4K UI Scaling/picture_%x+%.fx$") ~= nil, true)
	for _, w in ipairs{ { "shade", "#depth", "ssao" }, { "spread_x", "ssao", "hsao0" }, { "spread_y", "hsao0", "hsao1" } } do
		local s = stage(w[1])
		same("step " .. w[1], s and s.shader .. " " .. table.concat(s.inputs, ",") .. " " .. s.output, name .. " " .. w[2] .. " " .. w[3])
		same("the file has " .. w[1], string.find(text, "pass " .. w[1] .. " {", 1, true) ~= nil, true)
	end
	same("in the game's place, before the light", select(2, stage("shade")) < select(2, stage("spread_x")) and select(2, stage("spread_y")) < #pp_effect.stages - 4, true)
	for i, s in ipairs(pp_effect.stages) do if s.phase_marker then same("the marker comes after them", i > select(2, stage("spread_y")), true) end end
	same("the game's three steps are gone", tostring(stage("ssao_generate2")) .. tostring(stage("mix_ao")), "nilnil")
	for _, r in ipairs(pp_effect.registers) do if r.name == "hsao1" then same("the engine's name for the result", r.id .. r.size .. r.format, "hsao_register0.5a8r8g8b8") end end
	-- every step after them still has its own shader named before it or in it, never ours
	local shader
	for _, s in ipairs(pp_effect.stages) do
		shader = s.shader or shader
		if s.pass and not string.find(s.name, "^T4 ") then same(s.name .. ": the game's shader", shader ~= name, true) end
	end
	-- sharpening
	local poked = 0
	local old = getmetatable(hr).__newindex
	getmetatable(hr).__newindex = function(t, k, v) if k == "EnablePostProcLUT" then poked = poked + 1 end old(t, k, v) end
	for level = 1, 3 do
		G.sharpen = level
		G.apply_sharp()
		same("level " .. level .. ": the engine is asked to read the list again", poked .. " " .. hr.EnablePostProcLUT, "2 0")
		poked = 0
		PP_Rebuild()
		local last = pp_effect.stages[#pp_effect.stages]
		same("level " .. level .. ": the last step", last.pass .. " " .. last.shader .. " " .. last.inputs[1] .. " " .. last.output, "sharpen" .. level .. " " .. name .. " #scene #screen")
		local ours = 0
		for _, s in ipairs(pp_effect.stages) do if s.name == "T4 Sharpen" then ours = ours + 1 end end
		same("level " .. level .. ": only one", ours, 1)
		same("the file has sharpen" .. level, string.find(text, "pass sharpen" .. level .. " {", 1, true) ~= nil, true)
		G.apply_sharp()
		same("level " .. level .. ": picked again, nothing to do", poked, 0)
	end
	G.sharpen, G.shade = 0, 0
	G.apply_sharp()
	G.apply_shade()
	same("off: the game's radius", hr.SSAORadius, 700)
	PP_Rebuild()
	same("off: the game's list again", list(), plain)
	-- the switch at the top of the file: the game's own shading
	G.own_shade, G.shade = false, 280
	G.apply_shade()
	PP_Rebuild()
	same("own_shade = false: the game's list and radius", list() == shaded and hr.SSAORadius, 700)
	G.own_shade = true
	-- a folder that cannot be written to
	files, writable, G.picture_file = {}, false, nil
	G.shade, G.sharpen = 450, 3
	G.apply_shade()
	G.apply_sharp()
	PP_Rebuild()
	same("no file: the game's list and radius", list() == shaded and hr.SSAORadius, 700)
	-- a file somebody changed is written anew
	files, writable, G.picture_file = { [name] = "nonsense" }, true, nil
	PP_Rebuild()
	same("a damaged file is written again", files[name] == text and stage("shade") ~= nil and stage("sharpen3") ~= nil, true)
	-- the scripts loaded a second time bring the game's own function back
	PP_Rebuild = games
	G.apply_sharp()
	same("wrapped again after a reload", PP_Rebuild ~= games, true)
	-- a list we do not know: left alone, no error
	PP_Rebuild = function() pp_effect = { stages = 5, registers = {} } end
	G.apply_sharp()
	same("a strange list: no error", pcall(PP_Rebuild), true)
	PP_Rebuild, G.shade, G.sharpen, G.picture_file = games, 0, 0, nil
	getmetatable(hr).__newindex = old
	io, DataInstances, LightmodelManager = real, nil, nil
end

-- the note below the Textures list
local text, places = nil, {}
classdefs.TropicoStaticText, TropicoStaticText = nil, { new = function(self, dlg) return setmetatable({ SetText = function(_, t) text = t end, SetPos = function(_, p) places[#places + 1] = p end }, { __index = function() return function() end end }) end }
local related, bound = 0, 0
local dlg = setmetatable({ children = {} }, { __index = { RefreshRelatedProperties = function() related = related + 1 end, BindControls = function() bound = bound + 1 end } })
DefineClass.OptionsTropico4Designer = { Init = function() end }
Msg("ClassesGenerate", classdefs)
local lines = PrintedLines(function() OptionsTropico4Designer.Init(dlg) end)
same("the screen opens without a word", #lines, 0)
DeveloperStorage = { EngineOptions = { Textures = "High" } }
local city = false
function GetInGameInterface() return city end
dlg:BindControls({ Textures = "Ultra" })
same("no city yet: no note", text, "")
city = {}
Msg("NewMapLoaded")
dlg:BindControls({ Textures = "High" })
same("as loaded: no note", text, "")
dlg:RefreshRelatedProperties({ Textures = "Ultra" }, {})
same("another choice: the note", text, "<center>Reload to apply")
dlg:RefreshRelatedProperties({ Textures = "High" }, {})
same("back again: no note", text, "")
DeveloperStorage.EngineOptions.Textures = "Ultra"
dlg:BindControls({ Textures = "Ultra" })
same("saved, but the city is still the old one: the note", text, "<center>Reload to apply")
Msg("LoadGame")
dlg:BindControls({ Textures = "Ultra" })
same("loaded again: no note", text, "")
same("the game's own part still runs", related .. " " .. bound, "2 4")
report("offline/options")
