-- The settings and the profile (mod/_t4keep.lua): a save that is cut off at any point, a full disk, a damaged file, a
-- profile the player deleted, the copies, and the graphics reset. The disk is a table of texts here; a text that begins
-- "return " is a whole file.
dofile("offline/lib.lua")
const.ErrorNoError, const.ErrorDiskFull, const.ErrorWrite = 0, 1, 2
local files, no_rename = {}, false
io = { exists = function(n) return files[n] ~= nil end, listfiles = function() return {} end, createpath = function() end,
	open = function(n) if files[n] then return { read = function() return files[n] end, close = function() end } end end }
function loadfile(n)
	local text = files[n]
	if not text or string.sub(text, 1, 7) ~= "return " then return nil, "not Lua" end
	return function() return { id = string.sub(text, 8) } end
end
os = {
	remove = function(n) files[n] = nil end,
	rename = function(a, b)
		if no_rename or files[a] == nil or files[b] ~= nil then return nil end
		files[b], files[a] = files[a], nil
		return true
	end,
}
function CopyFile(a, b)	-- (the game's unpacks as it copies: what it cannot unpack comes out as zeros)
	if files[a] == nil then return false end
	files[b] = string.sub(files[a], 1, 7) == "return " and files[a] or "zeros"
	return true
end

-- the game's part: its writer empties the file and writes, its two content calls hand over the name
local data, disk = "first", "ok"
local function writer(name)
	if disk == "full" then files[name] = "ret" return const.ErrorDiskFull end
	if disk == "shut" then return const.ErrorWrite end	-- (nothing can be opened there)
	if disk == "silent" then files[name] = "ret" return const.ErrorNoError end	-- (cut short, and nobody is told)
	files[name] = "return " .. data
	return const.ErrorNoError
end
function WaitSaveContent(player, filename, title, write) return write(filename) end
function WaitLoadContent(player, filename, read) return read(filename) end
profile_path = "AppData/users/user1/save.lua"
local P = profile_path
local N, B, D = P .. ".new", P .. ".bak", P .. ".damaged"
local U = "AppData/users.lua"
local list = "one user"
function SaveUsersFilePC() files[U] = "return " .. list end
function GetUsersPC() local chunk = loadfile(U) return chunk and chunk() or nil end
dofile("mod/_t4keep.lua")

local function save(what, how) data, disk = what, how or "ok" return WaitSaveContent(0, profile_path, "Game progress", writer) end
local function load()	-- what the game ends up with
	return WaitLoadContent(0, profile_path, function(n) local chunk = loadfile(n) return chunk and chunk().id or "blank" end)
end
local function disk_is(state) files = {} for k, v in pairs(state) do files[k] = v end end
local function holds() return tostring(files[P]) .. " | " .. tostring(files[B]) .. " | " .. tostring(files[N]) end

same("first save: said done", save("first"), 0)
same("first save: the file, no spare yet", holds(), "return first | nil | nil")
save("second")
same("second save: the one before is kept", holds(), "return second | return first | nil")
same("full disk: said so", save("third", "full"), 1)
same("full disk: nothing lost", holds(), "return second | return first | nil")
same("cut short without a word: said so", save("third", "silent"), 2)
same("cut short without a word: nothing lost", holds(), "return second | return first | nil")
same("healthy: read as it is", load(), "second")
same("healthy: untouched", holds(), "return second | return first | nil")

disk_is{ [P] = "return old", [N] = "ret" }
same("cut while writing beside: the old one", load(), "old")
disk_is{ [P] = "return old", [N] = "return new" }
same("cut before the swap: the old one", load(), "old")
disk_is{ [B] = "return old", [N] = "return new" }
same("cut in the middle of the swap: the new one", load(), "new")
same("cut in the middle of the swap: in place", holds(), "return new | return old | nil")
disk_is{ [B] = "return old", [N] = "\0\0\0" }
same("power cut in the swap: the spare", load(), "old")
disk_is{ [P] = "\0\0\0", [B] = "return old" }
same("damaged: the spare", load(), "old")
same("damaged: the damaged one is kept", files[D], "\0\0\0")
files[P] = "zz"
load()
same("damaged again: the first one kept is not written over", tostring(files[D]) .. " | " .. tostring(files[D .. "-2"]), "\0\0\0 | zz")
disk_is{ [P] = "ret" }
same("damaged, no spare: blank, as before", load(), "blank")
same("damaged, no spare: it is kept", files[D], "ret")
disk_is{ [B] = "return old" }
same("deleted by the player: stays deleted", load(), "blank")

disk_is{ [P] = "return old" }
no_rename = true
same("no renaming: said done", save("new"), 0)
same("no renaming: still works", holds(), "return new | return old | nil")
no_rename = false

disk_is{ [P] = "return old" }
same("no file can be made: the game's own result", save("new", "shut"), 2)
same("no file can be made: the old one stands", files[P], "return old")

disk_is{}
data, disk = "elsewhere", "ok"
WaitSaveContent(0, "AppData/other.lua", "other", writer)
same("another file: written straight", tostring(files["AppData/other.lua"]) .. " " .. tostring(files["AppData/other.lua.new"]), "return elsewhere nil")

-- the list of profiles
disk_is{}
list = "one user" SaveUsersFilePC()
list = "two users" SaveUsersFilePC()
same("users: the list and the one before", files[U] .. " | " .. files[U .. ".bak"], "return two users | return one user")
files[U] = ""
g_UsersPC = {}
dofile("mod/_t4keep.lua")	-- (the next start)
same("users: damaged, put back", files[U], "return one user")
same("users: read again", g_UsersPC.id, "one user")
files[U] = nil
dofile("mod/_t4keep.lua")
same("users: gone, put back", files[U], "return one user")

-- the copies: five different versions, 1 the newest
disk_is{}
local C = "AppData/megamod/backups/user1-profile-"
for _, v in ipairs{ "a", "b", "b", "c", "d", "e", "f" } do files[P] = "return " .. v load() end
local copies = {}
for i = 1, 6 do copies[i] = files[C .. i .. ".lua"] and string.sub(files[C .. i .. ".lua"], 8) or "-" end
same("copies: the last five different ones", table.concat(copies, " "), "f e d c b -")
files[P] = "ret" load()
same("copies: a damaged file is not copied over them", files[C .. "1.lua"], "return f")
files[P], files[B] = "ret", nil
same("damaged, no spare: the newest copy", load(), "f")
files[P], files[B], files[C .. "1.lua"] = "ret", "ret", "ret"
same("a damaged copy is passed over", load(), "e")

-- the settings
local S = "AppData/DeveloperStorage.lua"
local SC = "AppData/megamod/backups/settings-"
local R = "AppData/megamod/reset-graphics.txt"
g_DeveloperStorageFile = S
DefaultDeveloperStorage = {}
function LoadStorageTable(n) local chunk = loadfile(n) return chunk and chunk() or {} end
local saves = 0
function SaveDeveloperStorage() saves = saves + 1 files[S] = "return saved" .. saves end
local function start() FirstLoad = true dofile("mod/_t4keep.lua") FirstLoad = false end

disk_is{ [S] = "return mine" }
DeveloperStorage = LoadStorageTable(S)
start()
same("settings: a copy at the start", files[SC .. "1.lua"], "return mine")
files[S] = "\0\0"
DeveloperStorage = LoadStorageTable(S)
start()
same("settings: damaged, put back", files[S], "return mine")
same("settings: and read again", DeveloperStorage.id, "mine")
same("settings: the damaged one is kept", files[S .. ".damaged"], "\0\0")
files[S] = nil
DeveloperStorage = {}
start()
same("settings: deleted by the player, stays deleted", tostring(files[S]), "nil")

-- the reset
local graphics = g_T4KEEP.graphics
local function chosen()
	local t = { speed = "x4", couples = "p50" }
	for _, id in ipairs(graphics) do t[id] = "set" end
	return t
end
local function left(t)
	local out = {}
	for id in pairs(t) do out[#out + 1] = id end
	table.sort(out)
	return table.concat(out, " ")
end
disk_is{ [S] = "return mine" }
DeveloperStorage = { EngineOptions = { Width = 1 }, T4FirstStart = 2, T4Rules = chosen(), T4Players = { { rules = chosen() } }, T4Presets = { 1 } }
saves = 0
start()
same("no request: nothing touched", saves .. " " .. tostring(DeveloperStorage.EngineOptions.Width), "0 1")
files[R] = "reset"
start()
same("reset: video options as never chosen", left(DeveloperStorage.EngineOptions), "")
same("reset: no half-done first start", tostring(DeveloperStorage.T4FirstStart), "nil")
same("reset: every Graphics choice gone, the rest stays", left(DeveloperStorage.T4Rules), "couples speed")
same("reset: for each player too", left(DeveloperStorage.T4Players[1].rules), "couples speed")
same("reset: presets stay", #DeveloperStorage.T4Presets, 1)
same("reset: saved, asked once only", saves .. " " .. tostring(files[R]), "1 nil")
same("reset: the settings before it are in the copies", files[SC .. "1.lua"], "return mine")
report("offline/profile")
