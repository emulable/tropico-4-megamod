-- Tropico 4 Megamod: the game's texts in Chinese, Russian or Arabic.
--
-- The texts are files in "4K UI Scaling/language/" in the game folder: chinese.lua, russian.lua, arabic.lua, each
-- returning { [text's number] = text }. With no such file this does nothing. Which one is used: Mod Options > Fonts >
-- Language, kept in AppData/4K UI Scaling/language.txt and read when the game starts. The game itself still takes itself
-- for English (its voices stay English); the mod's other files ask g_T4Tongue. t4fonts.lua brings the letters.
--
-- (The name begins with "t4_" so that it is read before the mod's other files, which ask for the language at once.)
if rawget(_G, "const") and const.XBOX then return end

local DIR = "4K UI Scaling/language/"
local PICK = "AppData/4K UI Scaling/language.txt"
local ORDER = { "chinese", "russian", "arabic" }
local NAMES = { chinese = "Chinese", russian = "Russian", arabic = "Arabic" }

local G = rawget(_G, "g_T4LANG")
if type(G) ~= "table" then
	G = {}
	rawset(_G, "g_T4LANG", G)
end
G.errors = G.errors or 0

local function say(...)
	local t = { ... }
	for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
	print("[UI4K] language: " .. table.concat(t, " "))
end

local function there(id)
	local ok, yes = pcall(io.exists, DIR .. id .. ".lua")
	return ok and yes and true or false
end

-- the languages whose texts are here
function T4LanguageList()
	local list = {}
	for _, id in ipairs(ORDER) do
		if there(id) then list[#list + 1] = { id = id, name = NAMES[id] } end
	end
	return list
end

-- the saved choice: "chinese", "russian", "arabic", or false for the game's own language
local function saved()
	local ok, word = pcall(function()
		local f = io.open(PICK, "r")
		if not f then return end
		local text = f:read("*a")
		f:close()
		return type(text) == "string" and string.match(string.lower(text), "%a+")
	end)
	return ok and word and NAMES[word] and word or false
end

function T4LanguageChosen() return saved() or "game" end
if #T4LanguageList() > 0 then rawset(_G, "g_T4LANGFILES", true) end	-- (t4rules.lua offers the option only then)

-- Saves a choice; it counts from the next start.
function T4LanguagePick(id)
	local word = NAMES[id] and id or ""
	if (saved() or "") == word then return true end
	local ok, err = pcall(function()
		pcall(io.createpath, "AppData/4K UI Scaling/")
		local f = io.open(PICK, "w")
		f:write(word)
		f:close()
	end)
	if not ok then
		G.errors = G.errors + 1
		say("the choice could not be saved:", err)
	end
	return ok
end

local dev = rawget(_G, "g_UI4KParams")	-- (test runs only: lang = "arabic")
local pick = dev and dev.lang or saved()
if not pick or not NAMES[pick] or not there(pick) then return end

local texts
local function put_texts()
	if texts == nil then
		local ok, t = pdofile(DIR .. pick .. ".lua")
		texts = ok and type(t) == "table" and t or false
		if not texts then
			G.errors = G.errors + 1
			say(DIR .. pick .. ".lua cannot be read:", t)
		end
	end
	if not texts then return false end
	local n = 0
	for id, text in pairs(texts) do TranslationTable[id] = text n = n + 1 end
	G.count = n
	return true
end
if not put_texts() then return end
rawset(_G, "g_T4Tongue", NAMES[pick])
say(NAMES[pick], G.count, "texts put in")

---------------------------------------------------------------------------------------------------
-- Chinese: the game's "wrap anywhere" (made for Japanese) on, and lines break only where Chinese may break

local wrap_parse = function() end
if pick == "chinese" then
	config.alwaysWrap = true
	-- What may not begin a line, and what may not end one. ParseText asks utf8.sub(text, 1, i) for the first i letters and
	-- measures them, one more each time, until they no longer fit. So the answer is made longer here: up to the end of a
	-- number or a Latin word, over a comma or full stop that would otherwise begin the next line, past an opening bracket.
	local NOSTART, NOEND = {}, {}
	for c in string.gmatch("，。、；：？！”’）》」』】…—·％%.,;:?!)", "[%z\1-\127\194-\244][\128-\191]*") do NOSTART[c] = true end
	for c in string.gmatch("“‘（《「『【($", "[%z\1-\127\194-\244][\128-\191]*") do NOEND[c] = true end
	G.sub = G.sub or utf8.sub
	local cache_text, cache_chars, cache_n = false, {}, 0
	local function chars(s)
		if s ~= cache_text then
			cache_text, cache_chars, cache_n = s, {}, 0
			for c in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do cache_n = cache_n + 1 cache_chars[cache_n] = c end
		end
		return cache_chars, cache_n
	end
	local function latin(c) return c and #c == 1 and string.find(c, "[%w%$%%%.,'/%-+]") end
	utf8.sub = function(s, a, b, ...)
		if not G.parsing or type(s) ~= "string" or type(b) ~= "number" then return G.sub(s, a, b, ...) end
		local t, n = chars(s)
		if a == b then return t[a] or "" end
		if a ~= 1 or b < 1 then return G.sub(s, a, b, ...) end
		local e, start = Min(b, n), Min(b, n)
		while e < n and e - start < 40 do
			local c, d = t[e], t[e + 1]
			if d == "<" or d == "\n" or d == " " then break end
			if latin(c) and latin(d) or NOSTART[d] or NOEND[c] then e = e + 1 else break end
		end
		return table.concat(t, "", 1, e)
	end
	wrap_parse = function()
		if ParseText == G.parse then return end
		local inner = ParseText
		G.parse = function(...)
			G.parsing = true
			local function back(...) G.parsing = false return ... end
			return back(inner(...))
		end
		ParseText = G.parse
	end
end

function OnMsg.Autorun()
	local ok, err = pcall(function()
		if pick == "chinese" then
			config.alwaysWrap = true
			wrap_parse()
		end
		put_texts()	-- (again: the game's own are read anew by now)
		Msg("TranslationChanged")
	end)
	if not ok then
		G.errors = G.errors + 1
		say(err)
	end
end
