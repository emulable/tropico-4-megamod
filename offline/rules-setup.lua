-- What mod/t4rules.lua finds around it when it loads: used by rules.lua and offered.lua.
dofile("offline/lib.lua")
terminal = { AddTarget = function() end }
editor = { Active = 0 }
objlist = { new = function(self, t) return t or {} end }
empty = function() end
g_bSpawnInitCitizens = false
dofile(GAME .. "construction.lua")
dofile(GAME .. "UI/uiOnScreenNotesDlg.lua")
hr = { MipmapLodBias = 0, PostProcDecolorize = 0, DisplayGamma = 1000, RTSCamera = { MaxZoom = 7500 } }
local function part(c, n) return c / n % 256 end
function GetRGB(c) return part(c, 65536), part(c, 256), part(c, 1) end
predicates = {}
function SetPostProcPredicate(name, on) predicates[name] = on end
sent = {}	-- the lighting the engine was given
function DoSetLightmodel(view, buf, time) sent[#sent + 1] = { view = view, fog = buf.fog_density, gain = buf.gain, gamma = buf.gamma, lift = buf.lift, glow = buf.pp_bloom_strength, time = time } end
classdefs.InGameMainMenuWizard = { SetGrayGameWorld = function() error("the game's own fade") end }
DeveloperStorage = {}
saves = 0
function SaveDeveloperStorage() saves = saves + 1 end
g_T4GFX = { lightning_flash = 30, lightning_every = 40, start_glow = function() end }
-- the mod's other files, as far as the "Fixes" switches touch them
g_T4TRAFFIC = { keep_junctions_clear = true, quick_start = true, empty_cars_vanish_unseen = true, walk_past_queues = 20, avoid_jams = true }
g_T4ROADS, g_UI4K = { ignore_mask = true, side_slope = 1 }, { fix_graph_lines = true, fit_graphs = true }
touched = {}
g_T4TONE = g_T4GFX	-- (what t4gfx.lua sets when Setup's copy of the menus' shader is there)
g_T4TOUCH = { switch = function(on) touched[#touched + 1] = on end }
g_T4PEOPLE, g_T4CITIZENS = { people_page = true }, { thoughts = true, names = true }
-- the music
Playlists = { AllTracks = {} }
for i = 1, 13 do Playlists.AllTracks[i] = { path = "Music/Track" .. i .. ".ogg", frequency = 100 } end
Playlists.Default = Playlists.AllTracks
own_files = {}
function GetSoundLength(path) return string.find(path, "broken", 1, true) and -1 or 1000 end
io = { exists = function() return false end, createpath = function() end, listfiles = function(dir, mask) local t = {} for _, f in ipairs(own_files) do if "*" .. string.sub(f, -4) == mask then t[#t + 1] = dir .. f end end return t end }
shaken = {}
classdefs.DisastersClass = { ShakeCamera = function(self, time, force) shaken[#shaken + 1] = { time, force } return "shaken" end }
shuttle = 0
function CameraShake(pos, power) shuttle = shuttle + 1 return 100 end
InGameMainMenu = {}
