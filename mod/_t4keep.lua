-- T4KEEP: the player's settings and profile, kept safe.
--
-- 1. The profile. The game writes it over itself, and after a crash in the middle it takes a blank one without saying
--    anything. Here the new file is written beside the old one, and the last good one is kept.
--
-- 2. Copies. As the game starts, the settings (AppData/DeveloperStorage.lua: the video options and Mod Options) and the
--    list of profiles are copied to AppData/megamod/backups, and the profile when the game reads it: the last five
--    different versions of each, 1 the newest. A file the game would find damaged is put back from them.
--
-- 3. Graphics reset. If AppData/megamod/reset-graphics.txt is there ("Reset Graphics Settings.cmd" in the mod's folder
--    makes it), the video options and Mod Options' Graphics page start over as on a first start. The rest stays.
--
-- The name begins with "_" so that this file is read before every other one in game/core: the game's own init.lua writes
-- fresh settings over a damaged file, and the mod's other files read the settings at once.

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4KEEP")
if not G then
	G = {
		profile = true,		-- false: leave the saving and loading of the profile alone
		copies = true,		-- false: make no copies
		reset = true,		-- false: pay no attention to reset-graphics.txt
	}
	rawset(_G, "g_T4KEEP", G)
end

local DIR = "AppData/megamod/"
local BACKUPS, KEEP = DIR .. "backups/", 5
local RESET = DIR .. "reset-graphics.txt"
local USERS = "AppData/users.lua"
-- the ids of Mod Options' Visuals page, time and weather with them (offline/rules.lua checks them against t4rules.lua)
local GRAPHICS = { "dark", "bright", "contrast", "nightcontrast", "blacks", "color", "nights", "bloom", "uibright", "uicontrast", "haze", "sharp", "shade", "lamps",
	"lampstrength", "lampdetail", "headlights", "sky", "weather", "rainshow", "rainamount", "raindrops", "nightfall" }
G.graphics = GRAPHICS

local function copy(from, to)
	local ok, result = pcall(CopyFile, from, to)
	return ok and result and true or false
end

-- there, Lua, and it gives a table: what the game's own loading asks of it
local function whole(name)
	if not io.exists(name) then return false end
	local ok, chunk = pcall(loadfile, name)
	if not ok or not chunk then return false end
	local ran, value = pcall(chunk)
	return ran and type(value) == "table"
end

-- A rename, where it works: it keeps the file byte for byte (the game's CopyFile unpacks a packed file while it copies,
-- and writes zeros for one it cannot unpack), and what it renames is already on the disk, which a fresh copy may not be.
local function move(from, to)
	pcall(os.remove, to)
	pcall(os.rename, from, to)
	if io.exists(to) and not io.exists(from) then return true end
	if copy(from, to) then pcall(os.remove, from) return true end
	return false
end

---------------------------------------------------------------------------------------------------
-- copies

local function kept(label, i) return BACKUPS .. label .. "-" .. i .. ".lua" end

local function text_of(name)
	local f = io.open(name, "r")
	if not f then return end
	local text = f:read("*a")
	f:close()
	return text
end

-- A new copy only when the file has changed, so that five starts do not leave five copies of the same thing.
local function back_up(name, label)
	if not G.copies or not whole(name) then return false end
	local newest = kept(label, 1)
	if io.exists(newest) then
		local text = text_of(name)
		if text and text == text_of(newest) then return false end
	end
	pcall(io.createpath, BACKUPS)
	for i = KEEP - 1, 1, -1 do
		if io.exists(kept(label, i)) then move(kept(label, i), kept(label, i + 1)) end
	end
	return copy(name, newest)
end

local function newest_whole(label)
	for i = 1, KEEP do
		if whole(kept(label, i)) then return kept(label, i) end
	end
end

-- "AppData/users/user1/save.lua" -> "user1-profile"; with no user, "AppData/save.lua" -> "profile"
local function profile_label(name)
	local user = string.match(name, "users/([^/]+)/")
	return user and user .. "-profile" or "profile"
end

---------------------------------------------------------------------------------------------------
-- putting back
--
-- AppData/users/<user>/save.lua holds campaign progress, unlocks, statistics and most options; AppData/users.lua the
-- list of profiles. The game opens each with "w+", which empties it, and then writes (PlayerProfile.lua). A crash or a
-- power cut in between leaves half a file. On a PC the game then starts with a blank profile without a word, and writes
-- that over the half at the next save.
-- Here the new profile is written to <name>.new and takes the old one's place only once it reads back whole; the one
-- before it stays as <name>.bak. A file that is damaged, or gone in the middle of a save, is put back from those or from
-- the copies, and the damaged one is kept as <name>.damaged. When something here goes wrong, the game's own way runs.

-- where a damaged file is kept: never over one kept before (a file that could not be read for a moment is taken for a
-- damaged one, and may be the only good one there is)
local function damaged_name(name)
	for i = 1, 9 do
		local to = name .. ".damaged" .. (i > 1 and "-" .. i or "")
		if not io.exists(to) then return to end
	end
	return name .. ".damaged-9"
end

-- always: also when nothing else says a save was cut off (the list of profiles, which the game never deletes; a
-- profile or a settings file the player deleted by hand stays deleted).
local function put_back(name, label, always)
	if whole(name) then return false end
	local new, bak = name .. ".new", name .. ".bak"
	local there = io.exists(name)
	local wanted = always or there or io.exists(new)
	local from = whole(new) and new or wanted and (whole(bak) and bak or newest_whole(label))
	local aside = there and damaged_name(name)
	if there then move(name, aside) end
	if not from then
		if there then print("[T4KEEP] " .. name .. " is damaged and there is no spare copy; it is kept as " .. aside) end
		return false
	end
	if from == new then move(new, name) else copy(from, name) end	-- (copied: the spare stays; unpacked text reads too)
	if not whole(name) then
		print("[T4KEEP] " .. name .. " could not be put back from " .. from)
		return false
	end
	pcall(os.remove, new)
	print("[T4KEEP] " .. name .. " was " .. (there and "damaged" or "missing") .. ": put back from " .. from)
	return true
end

-- write: the game's own writer, which takes the file to write and gives const.ErrorNoError or why it could not
local function write_beside(name, write)
	local new = name .. ".new"
	pcall(os.remove, new)
	local result = write(new)
	if result ~= const.ErrorNoError or not whole(new) then
		if not io.exists(new) then return write(name) end	-- (no file can be made beside it: the game's own way)
		pcall(os.remove, new)	-- (a full disk, most likely: the profile there is stays as it is)
		print("[T4KEEP] " .. name .. " was not saved: the new file came out incomplete")
		return result ~= const.ErrorNoError and result or const.ErrorWrite
	end
	if whole(name) then move(name, name .. ".bak") end
	if not move(new, name) then return write(name) end
	return result
end

local function wrap_profile()
	if not G.profile or not rawget(_G, "CopyFile") then return end
	for name, around in pairs{
		WaitSaveContent = function(own) return function(player, filename, title, write, ...)
			if filename == rawget(_G, "profile_path") and type(write) == "function" then
				local games = write
				write = function(target)
					local ok, result = pcall(write_beside, target, games)
					if ok then return result end
					print("[T4KEEP] saving the profile the game's own way: " .. tostring(result))
					return games(target)
				end
			end
			return own(player, filename, title, write, ...)
		end end,
		WaitLoadContent = function(own) return function(player, filename, ...)
			if filename == rawget(_G, "profile_path") then
				local ok, err = pcall(function()
					put_back(filename, profile_label(filename))
					back_up(filename, profile_label(filename))
				end)
				if not ok then print("[T4KEEP] the profile was not checked: " .. tostring(err)) end
			end
			return own(player, filename, ...)
		end end,
		SaveUsersFilePC = function(own) return function(...)
			-- (this one names its file itself, so the list there is steps aside first and the game writes a new one)
			pcall(function() if whole(USERS) then move(USERS, USERS .. ".bak") end end)
			return own(...)
		end end,
	} do
		local own = rawget(_G, name)
		if own and own ~= G["our_" .. name] then
			G["our_" .. name] = around(own)
			rawset(_G, name, G["our_" .. name])
		end
	end
end

---------------------------------------------------------------------------------------------------
-- graphics reset

local function reset_graphics()
	if not G.reset or not io.exists(RESET) then return false end
	local storage = rawget(_G, "DeveloperStorage")
	if type(storage) ~= "table" or not rawget(_G, "SaveDeveloperStorage") then return false end
	storage.EngineOptions = {}	-- (the game takes this for a first start and chooses for the graphics card)
	storage.T4FirstStart = nil
	local tables = { storage.T4Rules }
	for _, player in ipairs(type(storage.T4Players) == "table" and storage.T4Players or {}) do
		tables[#tables + 1] = player.rules
	end
	for _, rules in pairs(tables) do
		if type(rules) == "table" then
			for _, id in ipairs(GRAPHICS) do rules[id] = nil end
		end
	end
	SaveDeveloperStorage()
	pcall(os.remove, RESET)
	print("[T4KEEP] graphics settings put back to those of a first start, as asked")
	return true
end

---------------------------------------------------------------------------------------------------

if rawget(_G, "CopyFile") then
	-- The settings are read before the scripts are: a damaged file has left the game with empty ones. Put back and
	-- read again, before the game chooses new ones and saves them over it (EngineOptions.Startup).
	if rawget(_G, "FirstLoad") and rawget(_G, "g_DeveloperStorageFile") then
		local ok, err = pcall(function()
			local file = g_DeveloperStorageFile
			if G.copies and put_back(file, "settings") then
				DeveloperStorage = LoadStorageTable(file, DefaultDeveloperStorage)
			end
			back_up(file, "settings")
			reset_graphics()
		end)
		if not ok then print("[T4KEEP] the settings were not checked: " .. tostring(err)) end
	end
	-- The list of profiles is read while the scripts load: put back at once, and read again if the game has read it already.
	local ok, back = pcall(put_back, USERS, "profile-list", true)
	if ok and back and rawget(_G, "g_UsersPC") and rawget(_G, "GetUsersPC") then
		pcall(function() g_UsersPC = GetUsersPC() or g_UsersPC end)
	end
	pcall(back_up, USERS, "profile-list")
end

function OnMsg.ClassesGenerate() wrap_profile() end
function OnMsg.Autorun() wrap_profile() end

wrap_profile()
print("[T4KEEP] settings and profile are looked after")
