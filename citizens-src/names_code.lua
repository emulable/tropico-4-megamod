
local function loc(text)	-- the way the game stores a name the player types in (HGE/core/lib.lua, AddLocID)
	return "[[][" .. text .. "][]]"
end

local names_added = 0
local function add_names()
	local all = rawget(_G, "Names")
	if type(all) ~= "table" or not G.names or G.stopped or not speaks() or not SAY.names then return end
	local lists = all.Spanish
	if type(lists) ~= "table" or rawget(lists, "t4citizens") then return end
	for group, more in pairs(MORE_NAMES) do
		local list = lists[group]
		if type(list) == "table" then
			local have = {}
			for i = 1, #list do
				local name = list[i]
				if type(name) == "string" then have[string.match(name, "%]%[(.-)%]%[") or name] = true end
			end
			for i = 1, #more do
				if not have[more[i]] then
					list[#list + 1] = loc(more[i])
					have[more[i]] = true
					names_added = names_added + 1
				end
			end
		end
	end
	lists.t4citizens = true
end

-- which of the wider lists a new person is named from; nothing: the game's own choice stands
local function wider_list(unit)
	local from = HOME_LIST[unit.origin or false]
	if from then return WIDER[from] end
	if unit.origin ~= "Tropico" then return end
	local one_in = G.wider_caribbean or 0
	if one_in < 1 or AsyncRand(one_in) ~= 0 then return end
	local n = AsyncRand(100)
	for i = 1, #WIDER_SHARE do
		if n < WIDER_SHARE[i][2] then return WIDER[WIDER_SHARE[i][1]] end
		n = n - WIDER_SHARE[i][2]
	end
end

local function wider_name(unit)
	local list = wider_list(unit)
	local first = list and list[unit.gender]
	if not first or #first == 0 or #list.Family == 0 then return end
	local name = first[1 + AsyncRand(#first)]
	local family = list.Family[1 + AsyncRand(#list.Family)]
	for try = 1, 4 do	-- Pierre is a first name and a family name in Haiti; not both for one person
		if family ~= name then break end
		family = list.Family[1 + AsyncRand(#list.Family)]
	end
	unit.name = loc(name)
	unit.family_names = loc(family)
	return true
end

local function wrap_names()
	local fn = rawget(_G, "NameUnit")
	if type(fn) ~= "function" or G.inner[fn] then return end
	local ours = function(unit, ...)
		fn(unit, ...)
		if G.names and not G.stopped and speaks() and SAY.names then
			local ok, err = pcall(wider_name, unit)
			if not ok then fail(err) end
		end
	end
	G.inner[ours] = fn
	rawset(_G, "NameUnit", ours)
end

-- for a test: how many names were added to the game's Spanish lists, and how many there are in the wider lists
function T4CitizenNames()
	local wider = 0
	for _, list in pairs(WIDER) do
		wider = wider + #list.Male + #list.Female + #list.Family
	end
	return names_added, wider
end
-- for a test: name a person again as a new arrival from `origin` would be named (the person is changed)
function T4CitizenRename(unit, origin)
	local was = unit.origin
	unit.origin = origin or was
	NameUnit(unit)
	unit.origin = was
	return unit.name, unit.family_names
end

---------------------------------------------------------------------------------------------------

local function hook()
	local ok, err = pcall(wrap_thoughts)
	if not ok then fail(err) end
	ok, err = pcall(wrap_diary, games_own)
	if not ok then fail(err) end
	ok, err = pcall(add_names)
	if not ok then fail(err) end
	ok, err = pcall(wrap_names)
	if not ok then fail(err) end
	ok, err = pcall(add_quotes)
	if not ok then fail(err) end
end

function OnMsg.ClassesGenerate()
	hook()
end

function OnMsg.Autorun()
	hook()
	local unit = rawget(_G, "Unit")
	print("[T4CITIZENS] thoughts " .. tostring(G.thoughts and unit_hooked == unit and unit ~= nil) .. ", names added " ..
		tostring(names_added) .. ", quotes " .. tostring(rawget(_G, "tips") and tips.data and tips.data.T4Quotes) .. ", wider names " .. tostring(G.inner[rawget(_G, "NameUnit")] ~= nil) ..
		", game language " .. tostring(select(2, pcall(rawget(_G, "GetLanguage")))) .. ", in use " .. tostring(speaks()))
end
