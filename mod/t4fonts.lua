-- T4FONTS: another typeface for all of the game's texts, one of the game's own or one the player brings along.
--
-- How it works
--   * The player puts a .ttf file into AppData/4K UI Scaling/Fonts (that is %APPDATA%\Tropico 4\4K UI Scaling\Fonts).
--     When the game starts, this file reads it, puts right what the engine would stumble over, and writes the
--     result into the folder Fonts beside Tropico4.exe, the only place where the engine looks. The player's file is
--     never changed.
--   * ui4k.lua asks T4FONTS for every font it is about to use ("face"), so nothing else in the game has to know.
--   * Every font is measured against the one it replaces and set smaller or larger until the same words take about the
--     same room ("Fit to menus"), because the menus were drawn around a very narrow font.
--
-- What the engine stumbles over (all measured, see docs/TROPICO-4-MODDING-GUIDE.md, "Fonts for other scripts")
--   1. It finds a font only by the Macintosh entries of its name table, which newer fonts leave out.
--   2. It adds a letter's number and an offset without wrapping round at 65,536, so letters far up can come out blank.
--   3. It sizes the letters by the line height the font declares, so a font with roomy lines comes out small.
--   4. It draws TrueType outlines only (.ttf); most .otf files have another kind.
--   5. It draws each letter into a buffer of a fixed size and never checks the letter against it, so one that is much larger
--      than its line can end the game.
--
-- What cannot be put right is not used: a damaged file, letters or numbers that are missing, letters too wide or too tall for
-- the menus. The Fonts page says so in a word, and a text file beside the font, "<file> - not used.txt", in a sentence.
--
-- The engine reads the folder Fonts once, when it starts. A new file is therefore there from the next start on; this file
-- runs early enough for the same start (see "taken in" in the log).

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4FONTS")
if not G then
	G = {
		own_dir = "AppData/4K UI Scaling/Fonts/",	-- what the player puts in
		shipped_dir = "4K UI Scaling/fonts/",	-- free fonts that come with the mod (each with its licence), beside Tropico4.exe
		book = "AppData/4K UI Scaling/fonts.txt",	-- what was made of it: one line for each file
		out_dir = "write/Fonts/",	-- the folder beside the exe, under the only name the engine lets a script write to
		in_dir = "Fonts/",			-- the same folder for reading
		prefix = "own-",			-- our files in it
		own = {},					-- { { file, family, style, trouble }, ... }
		words = {},					-- [family] = the one word by which the engine knows a font of ours
		keep = {},					-- [description] = true: fonts that show themselves (the list on the Fonts page)
		current = false,			-- { family, num, den }: what is in force
		fit = "fit",				-- "fit", "larger", "full"
		errors = 0,
	}
	rawset(_G, "g_T4FONTS", G)
end
G.note_end = " - not used.txt"	-- what the name of a note ends in; it begins with the font's file name
G.too_big = 40	-- megabytes; the game has room for two or three thousand in all
G.longest = 15000	-- milliseconds in one start; what is left then has its turn at the next one
G.busy = "AppData/4K UI Scaling/fonts-now.txt"	-- the font being worked on, and those that are new to the engine in this start

-- fonts that are in the game already: family name for the engine, name for the player
G.built_in = {
	{ family = "Droid Sans", name = "Droid Sans" },
	{ family = "DejaVu Sans Mono", name = "DejaVu Sans Mono" },
}

local function say(...)
	local t = { ... }
	for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
	print("[T4FONTS] " .. table.concat(t, " "))
end

---------------------------------------------------------------------------------------------------
-- reading a font file. Positions count from 1, as in every Lua string; the numbers in the file count from 0.

local byte, sub, char = string.byte, string.sub, string.char
local function u16(s, i) local a, b = byte(s, i, i + 1) return a * 256 + b end
local function s16(s, i) local v = u16(s, i) return v < 32768 and v or v - 65536 end
local function u32(s, i) local a, b, c, d = byte(s, i, i + 3) return ((a * 256 + b) * 256 + c) * 256 + d end
-- (whole numbers of 32 bits here, and what is left over from a negative number is negative)
local function w16(v) v = v % 65536 if v < 0 then v = v + 65536 end return char(v / 256, v % 256) end
local function w32(v) return char(v / 16777216 % 256, v / 65536 % 256, v / 256 % 256, v % 256) end

-- the tables of the file: tag -> { at (first byte), len, rec (its line in the directory) }
local function tables_of(d)
	local n, t = u16(d, 5), {}
	for i = 0, n - 1 do
		local r = 13 + 16 * i
		local at, len = u32(d, r + 8) + 1, u32(d, r + 12)
		if at < 1 or len < 0 or at + len - 1 > #d then return nil end
		t[sub(d, r, r + 3)] = { at = at, len = len, rec = r }
	end
	return t
end

-- names: family (1), style (2) and full name (4), and whether the Macintosh entries are there
local function names_of(d, tab)
	local base = tab.name.at
	local count, store = u16(d, base + 2), base + u16(d, base + 4)
	local best, rank, mac, records = {}, {}, {}, {}
	for i = 0, count - 1 do
		local r = base + 6 + 12 * i
		local p, e, l, k, len, off = u16(d, r), u16(d, r + 2), u16(d, r + 4), u16(d, r + 6), u16(d, r + 8), u16(d, r + 10)
		local raw = sub(d, store + off, store + off + len - 1)
		records[#records + 1] = { p, e, l, k, raw }
		if k == 1 or k == 2 or k == 4 then
			if p == 1 and e == 0 and l == 0 then mac[k] = raw end
			local text = raw
			if p ~= 1 then	-- two bytes for a letter; anything but plain letters is left out
				text = string.gsub(raw, "(.)(.)", function(a, b) return byte(a) == 0 and byte(b) >= 32 and byte(b) < 127 and b or "" end)
			else
				text = string.gsub(raw, "[^ -~]", "")
			end
			local points = p == 3 and l == 1033 and 3 or p == 1 and 2 or 1
			if string.find(text, "%w") and points > (rank[k] or 0) then best[k], rank[k] = text, points end
		end
	end
	return best, mac, records
end

-- the letter index: code -> glyph, for the first 65,535 codes
local function letters_of(d, tab)
	local base = tab.cmap.at
	local pick, points, long = nil, 0, false
	for i = 0, u16(d, base + 2) - 1 do
		local r = base + 4 + 8 * i
		local p, e, at = u16(d, r), u16(d, r + 2), base + u32(d, r + 4)
		local f = u16(d, at)
		local v = (f == 4 or f == 12) and ((p == 3 and e == 1) and 4 or (p == 3 and e == 10) and 3 or p == 0 and 2 or p == 3 and 1) or 0
		if v and v > points then pick, points = at, v end
		if f == 12 then long = true end	-- (the long index: the engine takes it when it is there and finds only the first third or so of its letters)
	end
	if not pick then return nil end
	local map, top, wraps = {}, 0, false
	if u16(d, pick) == 12 then
		for i = 0, u32(d, pick + 12) - 1 do
			local r = pick + 16 + 12 * i
			local a, b, g = u32(d, r), u32(d, r + 4), u32(d, r + 8)
			for u = a, Min(b, 65534) do map[u] = g + u - a end
		end
		return map, true	-- (this form is unknown to the engine)
	end
	local c = u16(d, pick + 6) / 2
	local ends, starts, deltas, offs = pick + 14, pick + 16 + 2 * c, pick + 16 + 4 * c, pick + 16 + 6 * c
	for i = 0, c - 1 do
		local a, b, delta, off = u16(d, starts + 2 * i), u16(d, ends + 2 * i), u16(d, deltas + 2 * i), u16(d, offs + 2 * i)
		for u = a, Min(b, 65534) do
			local g
			if off == 0 then
				g = (u + delta) % 65536
				if u + (delta < 32768 and delta or delta - 65536) ~= g then wraps = true end
			else
				local at = offs + 2 * i + off + 2 * (u - a)
				g = at + 1 <= #d and u16(d, at) or 0
				if g ~= 0 then g = (g + delta) % 65536 end
			end
			if g ~= 0 then map[u] = g end
		end
	end
	return map, wraps or long
end

-- a new letter index in which nothing has to wrap round
local function new_index(map)
	local codes = {}
	for u in pairs(map) do codes[#codes + 1] = u end
	table.sort(codes)
	-- One stretch for every row of letters whose glyphs stand in a row too: such a stretch needs a single number. Lists of
	-- glyphs are for what does not fit in the number, or for a font with too many stretches.
	local runs
	local function cut(short)
		runs = {}
		for i = 1, #codes do
			local u, r = codes[i], runs[#runs]
			local off = map[u] - u
			if off < -32768 or off > 32767 then off = false end
			if r and u == r.b + 1 and (off == r.off or not short) then
				r.b = u
				if off ~= r.off then r.off = false end
			else
				runs[#runs + 1] = { a = u, b = u, off = off }
			end
		end
		return #runs < 8000
	end
	if not cut(true) then cut(false) end
	local c, count = #runs + 1, 0
	local ends, starts, deltas, offs, list = {}, {}, {}, {}, {}
	for i, r in ipairs(runs) do
		ends[i], starts[i] = w16(r.b), w16(r.a)
		if r.off then
			deltas[i], offs[i] = w16(r.off), w16(0)
		else
			local off = 2 * (c - i + 1) + 2 * count
			if off > 65535 then return nil end	-- (more letters than this form can point at)
			deltas[i], offs[i] = w16(0), w16(off)
			for u = r.a, r.b do count = count + 1 list[count] = w16(map[u]) end
		end
	end
	ends[c], starts[c], deltas[c], offs[c] = w16(65535), w16(65535), w16(1), w16(0)
	local r, e = 1, 0
	while r * 2 <= c do r, e = r * 2, e + 1 end
	local body = table.concat(ends) .. w16(0) .. table.concat(starts) .. table.concat(deltas) .. table.concat(offs) .. table.concat(list)
	local form = w16(4) .. w16(Min(65535, 14 + #body)) .. w16(0) .. w16(2 * c) .. w16(2 * r) .. w16(e) .. w16(2 * c - 2 * r) .. body
	return w16(0) .. w16(2) .. w16(0) .. w16(3) .. w32(20) .. w16(3) .. w16(1) .. w32(20) .. form
end

-- how far the letters really reach up and down, by the boxes of those that reach farthest
local TALL = { 65, 72, 103, 106, 112, 113, 121, 197, 201, 211, 220, 199, 231, 268, 280, 350, 377, 379, 1049, 1025, 1062, 1065, 1088, 1091,
	1570, 1571, 1573, 1580, 1593, 1610, 65163, 65175, 12354, 19968, 22269, 40845, 44032, 54620 }
local function reach(d, tab, map)
	if not (tab.head and tab.loca and tab.glyf) then return nil end
	local long = u16(d, tab.head.at + 50) ~= 0
	local top, low
	for i = 1, #TALL + 94 do
		local g = map[TALL[i] or 32 + i - #TALL]
		if g and g > 0 and (g + 1) * (long and 4 or 2) < tab.loca.len then
			local a = long and u32(d, tab.loca.at + 4 * g) or 2 * u16(d, tab.loca.at + 2 * g)
			local b = long and u32(d, tab.loca.at + 4 * g + 4) or 2 * u16(d, tab.loca.at + 2 * g + 2)
			if b > a and a + 10 <= tab.glyf.len then
				local y1, y2 = s16(d, tab.glyf.at + a + 4), s16(d, tab.glyf.at + a + 8)
				top, low = Max(top or y2, y2), Min(low or y1, y1)
			end
		end
	end
	return top, low
end

-- Is every drawing in the file where the file says it is? The engine does not look: a wrong number in here makes it read
-- somewhere else, or go round in a circle (letters are put together from other letters).
local function sound(d, tab)
	local maxp, loca, glyf, hmtx = tab.maxp, tab.loca, tab.glyf, tab.hmtx
	if not (maxp and loca and glyf and hmtx) or maxp.len < 6 or tab.head.len < 54 or tab.hhea.len < 36 then return false end
	local count, long, wide = u16(d, maxp.at + 4), u16(d, tab.head.at + 50) ~= 0, u16(d, tab.hhea.at + 34)
	if count < 1 or wide < 1 or wide > count then return false end
	if loca.len < (count + 1) * (long and 4 or 2) or hmtx.len < 4 * wide + 2 * (count - wide) then return false end
	local parts = {}	-- [glyph] = the glyphs it is made of
	local a = long and u32(d, loca.at) or 2 * u16(d, loca.at)
	for g = 0, count - 1 do
		local b = long and u32(d, loca.at + 4 * g + 4) or 2 * u16(d, loca.at + 2 * g + 2)
		if a < 0 or b < a or b > glyf.len then return false end
		if b > a then
			if b - a < 10 then return false end
			local at, stop = glyf.at + a, glyf.at + b
			local lines = s16(d, at)
			if lines > 0 then
				local last = at + 10 + 2 * lines
				if last + 2 > stop or u16(d, last - 2) > 20000 or last + 2 + u16(d, last) > stop then return false end
			elseif lines < 0 then
				local list, p = {}, at + 10
				while true do
					if p + 4 > stop then return false end
					local flags, part = u16(d, p), u16(d, p + 2)
					if part >= count then return false end
					list[#list + 1] = part
					local function has(bit) return flags / bit % 2 == 1 end
					p = p + 4 + (has(1) and 4 or 2) + (has(8) and 2 or has(64) and 4 or has(128) and 8 or 0)
					if not has(32) then break end
				end
				parts[g] = list
			end
		end
		a = b
	end
	local deep = {}
	local function depth(g, level)
		if level > 8 then return 99 end
		if deep[g] then return deep[g] end
		local most = 0
		for _, part in ipairs(parts[g] or {}) do most = Max(most, 1 + depth(part, level + 1)) end
		deep[g] = most
		return most
	end
	for g in pairs(parts) do
		if depth(g, 0) > 8 then return false end
	end
	return true
end

-- a letter's box: left, low, right, top; nothing for one without a drawing
local function box_of(d, tab, g)
	local long, at = u16(d, tab.head.at + 50) ~= 0, tab.loca.at
	local a = long and u32(d, at + 4 * g) or 2 * u16(d, at + 2 * g)
	local b = long and u32(d, at + 4 * g + 4) or 2 * u16(d, at + 2 * g + 2)
	if b <= a then return nil end
	at = tab.glyf.at + a
	return s16(d, at + 2), s16(d, at + 4), s16(d, at + 6), s16(d, at + 8)
end

-- What each language cannot do without. (For Japanese and Korean a few dozen signs: a font has all the usual ones or none.)
local ALPHABET = {
	english = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:!?'-()$%/",
	german = "ÄÖÜäöüß",
	french = "ÀÂÇÈÉÊËÎÏÔÙÛàâçèéêëîïôùûœ",
	italian = "ÀÈÉÌÒÙàèéìòù",
	spanish = "¡¿ÁÉÍÑÓÚÜáéíñóúü",
	polish = "ĄĆĘŁŃÓŚŹŻąćęłńóśźż",
	russian = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя",
	japanese = "あいうえおかきくけこさしすせそアイウエオカキクケコサシスセソー、。日本人大小中年月国",
	koreana = "가나다라마바사아자차카타파하는은이을를의에서한국민",
}
G.languages = { "english", "french", "german", "italian", "japanese", "koreana", "polish", "russian", "spanish" }
local function each_letter(text, f)	-- f(code, the letter's bytes)
	local i = 1
	while i <= #text do
		local a = byte(text, i)
		local n = a < 128 and 1 or a < 224 and 2 or 3
		local u = a
		if n == 2 then u = (a - 192) * 64 + byte(text, i + 1) - 128
		elseif n == 3 then u = ((a - 224) * 64 + byte(text, i + 1) - 128) * 64 + byte(text, i + 2) - 128 end
		f(u, sub(text, i, i + n - 1))
		i = i + n
	end
end
-- the letters a language needs and the font does not have (or has only as an empty place), up to twelve; nothing if all are there
local function missing(d, tab, map, language)
	local list, n = {}, 0
	each_letter(ALPHABET[language], function(u, letter)
		if not map[u] or not box_of(d, tab, map[u]) then
			n = n + 1
			if n <= 12 then list[n] = letter end
		end
	end)
	return n > 0 and table.concat(list, " ") .. (n > 12 and " ..." or "") or nil
end

-- Does the font go with the menus? line: how high one of its lines is. A single letter wider than a whole line is more than
-- the engine's drawing space holds: "wide", and by how many percent, and the font stays out. A font that is only broad on
-- the whole, or whose letters come out small, is used all the same, and the Fonts page warns: a third value, "broad" or
-- "tall".
local MENU_WIDTH, MENU_X = 293, 453	-- the game's own font: an average letter's width and the height of its x, in thousandths of a line
local WORDS_TO_MEASURE = "Relative pay compared to the Caribbean average salary 0123456789 $"
local function fits(d, tab, map, line)
	local wide, sum = u16(d, tab.hhea.at + 34), 0
	for i = 1, #WORDS_TO_MEASURE do
		local g = map[byte(WORDS_TO_MEASURE, i)] or 0
		sum = sum + u16(d, tab.hmtx.at + 4 * Min(g, wide - 1))
	end
	local width = sum * 100 / line * 10 / #WORDS_TO_MEASURE
	local size = Max(Min(MENU_WIDTH * 1000 / Max(width, 1), 1150) * 21 / 20, 600)	-- (as T4FontUse will set it for "Fit to menus")
	local over = width * size / MENU_WIDTH / 10 - 100
	for u = 33, 126 do
		if map[u] then
			local x1, _, x2 = box_of(d, tab, map[u])
			if x1 and x2 - x1 > line then return "wide", (x2 - x1) * 100 / line - 100 end
		end
	end
	local _, _, _, x = box_of(d, tab, map[120])
	local tall = (x or 0) * 1000 / line * size / 1000	-- how high its x will stand, in thousandths of a line
	if over > 35 then return nil, nil, "broad" end
	if tall < 200 then return nil, nil, "tall" end
end

local function put(d, at, bytes) return sub(d, 1, at - 1) .. bytes .. sub(d, at + #bytes) end

-- The engine takes the first word it is asked for and then the first font whose name begins with it: asked for "Noto Sans
-- Arabic" it is happy with "Noto Naskh Arabic", and "PT Sans" may turn out to be "PT Sans Narrow". So a font gets a name in
-- one word in our copy, with a beginning that no font of the game's has and an end: "T4NotoSansArabic_".
local function one_word(family)
	local word = string.gsub(family, "[^%w]", "")
	return "T4" .. word .. "_"
end

-- The whole repair: the bytes of a font -> the bytes the engine can use, family, style, what was done; or nil and why not.
local function repair(d, fallback)
	local kind = sub(d, 1, 4)
	if kind == "OTTO" then return nil, "outlines" end
	if kind == "ttcf" then return nil, "collection" end
	if kind == "wOFF" or kind == "wOF2" then return nil, "web" end
	if sub(kind, 1, 2) == "PK" then return nil, "zip" end
	if kind ~= "\0\1\0\0" and kind ~= "true" then return nil, "kind" end
	local tab = tables_of(d)
	if tab and tab.name and not tab.glyf then return nil, "outlines" end	-- (pictures for letters, for one)
	if not tab or not tab.name or not tab.cmap or not tab.hhea or not tab.head or not sound(d, tab) then return nil, "kind" end
	local best, mac, records = names_of(d, tab)
	local map, wraps = letters_of(d, tab)
	if not map then return nil, "letters", ALPHABET.english end
	local count = u16(d, tab.maxp.at + 4)
	for u, g in pairs(map) do
		if g >= count then map[u] = nil wraps = true end	-- (a letter whose drawing is not in the file)
	end
	local lost = missing(d, tab, map, "english")
	if lost then return nil, "letters", lost end
	local family = best[1] or fallback
	family = string.gsub(family, ",", " ")	-- (a comma would end the name in "name, size, flags")
	family = string.gsub(family, " %(technical preview%)$", "")	-- (Zhuque's own note, too long for a line of the Fonts page)
	local style = best[2] or "Regular"
	local done = {}
	local function add(tag, bytes)	-- a table anew, at the end of the file
		d = d .. string.rep("\0", (4 - #d % 4) % 4)
		local rec = tab[tag].rec
		d = put(d, rec + 8, w32(#d) .. w32(#bytes)) .. bytes
		done[#done + 1] = tag
	end
	local word = one_word(family)
	if mac[1] ~= word or not mac[2] or not mac[4] then
		local full = style == "Regular" and word or word .. " " .. style
		local list = {}
		for _, r in ipairs(records) do
			if not (r[1] == 1 and r[2] == 0 and r[3] == 0 and (r[4] == 1 or r[4] == 2 or r[4] == 4)) then list[#list + 1] = r end
		end
		list[#list + 1] = { 1, 0, 0, 1, word }
		list[#list + 1] = { 1, 0, 0, 2, style }
		list[#list + 1] = { 1, 0, 0, 4, full }
		table.sort(list, function(a, b)
			for i = 1, 4 do if a[i] ~= b[i] then return a[i] < b[i] end end
			return false
		end)
		local head, body, at = {}, {}, 0
		for i, r in ipairs(list) do
			head[i] = w16(r[1]) .. w16(r[2]) .. w16(r[3]) .. w16(r[4]) .. w16(#r[5]) .. w16(at)
			body[i] = r[5]
			at = at + #r[5]
		end
		if at > 65535 then return nil, "names" end
		add("name", w16(0) .. w16(#list) .. w16(6 + 12 * #list) .. table.concat(head) .. table.concat(body))
	end
	local top, low = reach(d, tab, map)
	if top and top > low then
		local at = tab.hhea.at
		local up, down = s16(d, at + 4), s16(d, at + 6)
		local room = (top - low) / 33
		if up - down > (top - low) * 21 / 20 or top > up or low < down then	-- (roomy lines, or letters that stand out of them)
			local a, b = top + room, low - room
			d = put(d, at + 4, w16(a) .. w16(b) .. w16(0))
			local os2 = tab["OS/2"]
			if os2 and os2.len >= 78 then d = put(d, os2.at + 68, w16(a) .. w16(b) .. w16(0) .. w16(Max(a, 0)) .. w16(Max(-b, 0))) end
			done[#done + 1] = "height"
		end
	end
	-- The mod's two Arabic fonts declare a line far taller than their letters (2.1 and 1.7 times their size), and lists then
	-- run into what stands below them. 1.47 holds every letter the game's Arabic words use.
	local arabic = string.match((string.gsub(family, "[^%w]", "")), "^Noto%a-Arabic")
	if arabic == "NotoSansArabic" or arabic == "NotoNaskhArabic" then
		local at, em = tab.hhea.at, u16(d, tab.head.at + 18)
		local up, down = em, -(em * 47 / 100)
		d = put(d, at + 4, w16(up) .. w16(down) .. w16(0))
		local os2 = tab["OS/2"]
		if os2 and os2.len >= 78 then d = put(d, os2.at + 68, w16(up) .. w16(down) .. w16(0) .. w16(up) .. w16(-down)) end
		done[#done + 1] = "arabic line"
	end
	local line = s16(d, tab.hhea.at + 4) - s16(d, tab.hhea.at + 6)
	if line < 1 then return nil, "kind" end
	local bad, percent, warn = fits(d, tab, map, line)
	if bad then return nil, bad, tostring(percent) end
	local large = 0
	for u, g in pairs(map) do	-- rare signs far larger than a line (a dash three letters long, a whole prayer in one sign) stay out
		local x1, y1, x2, y2 = box_of(d, tab, g)
		if x1 and (x2 - x1 > line or y2 - y1 > line) then map[u] = nil large = large + 1 end
	end
	if large > 0 then wraps = true done[#done + 1] = large .. " large signs" end
	if wraps then
		local index = new_index(map)
		if not index then	-- without the rare characters it fits
			for u = 0x3400, 0x4DBF do map[u] = nil end
			index = new_index(map)
		end
		if not index then return nil, "letters" end
		add("cmap", index)
	end
	local lacks = {}	-- which languages it has not all the letters for: "polish=ą ć"
	for _, language in ipairs(G.languages) do
		local list = missing(d, tab, map, language)
		if list then lacks[#lacks + 1] = language .. "=" .. list end
	end
	return d, family, style, table.concat(done, " "), table.concat(lacks, ";"), warn
end
G.repair, G.one_word = repair, one_word	-- (for the tests)
G.book_form = "fonts, form 5"

---------------------------------------------------------------------------------------------------
-- the player's folder

local function read(name, only)	-- `only`: that many bytes from the beginning
	local f = io.open(name, "rb")
	if not f then return nil end
	local d = f:read(only or "*a")
	f:close()
	return d
end

local function write(name, d)
	local f = io.open(name, "wb")
	if not f then return false end
	f:write(d)
	f:close()
	return io.getsize(name) == #d	-- (a full disk says nothing)
end

local function plain_name(path) return string.match(path, "([^/\\]+)$") or path end

-- The four letters most kinds of font begin with. What the game cannot use is told by them, without reading all of it.
local KINDS = { OTTO = "outlines", ttcf = "collection", wOFF = "web", wOF2 = "web" }

-- Fonts can stop a program, so there is a catch: a file says which font is being worked on, and afterwards which copies are
-- new to the engine. It is emptied when the game is up (Autorun). If a start finds something in it, the last one never got
-- that far; then those fonts are left out, and the game starts.
local function was_busy()
	local caught = {}
	for file in string.gmatch(read(G.busy) or "", "[^\r\n]+") do
		caught[file] = true
		pcall(os.remove, G.out_dir .. G.prefix .. file)
	end
	return caught
end

-- Fonts of the mod's own that serve one language only. The engine reads every font in its folder at the start and keeps it,
-- so in another language these stay out of the folder.
G.only_for = { PTSansNarrow = "russian", Andika = "russian", NotoNaskhArabic = "arabic", NotoSansArabic = "arabic",
	UIHei = "chinese", ZhuqueFangsong = "chinese" }
-- the files of the fonts that stand in (G.stand_in below), by the beginning of their names
G.first_file = { arabic = "NotoSansArabic", russian = "PTSansNarrow", chinese = "UIHei" }
local function language_now()
	local rules = rawget(_G, "g_T4RULES")
	if rules and rules.test_language then return string.lower(rules.test_language) end	-- (only a test sets this)
	if rawget(_G, "g_T4Tongue") then return string.lower(rawget(_G, "g_T4Tongue")) end	-- (t4_lang.lua)
	local ok, name = pcall(rawget(_G, "GetLanguage"))
	return ok and type(name) == "string" and string.lower(name) or false	-- false: not known, so everything is taken in
end
local function other_language(file)
	local only, now = G.only_for[string.match(file, "^%a+") or ""], language_now()
	return only and now and only ~= now
end

-- Takes in what is new. The book remembers each file with its size, so a font is worked on once and never again.
local function take_in()
	local book, lines, fresh = {}, { G.book_form }, 0
	local text = read(G.book) or ""
	if sub(text, 1, #G.book_form) ~= G.book_form then text = "" end	-- (made by an older version: every font is worked on again)
	for line in string.gmatch(text, "[^\r\n]+") do
		local file, size, family, style, trouble, detail, lacks, warn = string.match(line, "^(.-)|(%d+)|(.-)|(.-)|(.-)|(.-)|(.-)|(.*)$")
		if file then
			book[file] = { file = file, size = tonumber(size), family = family, style = style, trouble = trouble ~= "" and trouble or nil,
				detail = detail ~= "" and detail or nil, lacks = lacks, warn = warn ~= "" and warn or nil }
		end
	end
	local clock = rawget(_G, "GetClock") or RealTime	-- (RealTime stands still within one frame: it times nothing here)
	local caught, new, began = was_busy(), {}, clock()
	G.own = {}
	local all = {}
	for _, dir in ipairs{ G.shipped_dir, G.own_dir } do	-- (the mod's own first, then the player's, each in the order of the alphabet)
		local found, twice = {}, {}
		for _, mask in ipairs{ "*.ttf", "*.otf", "*.ttc", "*.otc", "*.woff", "*.woff2", "*.zip" } do
			-- (the player's folders inside the folder too: that is how a font often comes out of its .zip)
			local ok, list = pcall(io.listfiles, dir, mask, dir == G.own_dir and "recursive" or "")
			for _, path in ipairs(ok and type(list) == "table" and list or {}) do
				if not twice[path] then twice[path] = true found[#found + 1] = path end
			end
		end
		table.sort(found)
		for _, path in ipairs(found) do
			local name = plain_name(path)
			if dir == G.shipped_dir and other_language(name) then
				if io.exists(G.in_dir .. G.prefix .. name) then pcall(os.remove, G.out_dir .. G.prefix .. name) end
			elseif all[name] then all[all[name]] = path	-- (the player has a file of the same name: theirs)
			else all[#all + 1] = path all[name] = #all end
		end
	end
	-- The one that stands in for the game's own font goes first: a player of that language must not wait a start for it.
	local first = G.first_file[language_now() or ""]
	if first then
		local ordered, rest = {}, {}
		for _, path in ipairs(all) do
			local into = string.sub(plain_name(path), 1, #first) == first and ordered or rest
			into[#into + 1] = path
		end
		for _, path in ipairs(rest) do ordered[#ordered + 1] = path end
		all = ordered
	end
	for _, path in ipairs(all) do
		local file = plain_name(path)
		local size = io.getsize(path) or 0
		local e = book[file]
		if caught[file] then
			e = { file = file, size = size, family = "", style = "", trouble = "stopped" }
			fresh = fresh + 1
			say(file, "not taken: the game stopped while it was new")
		elseif not (e and e.size == size) and clock() - began > G.longest then
			fresh = fresh + 1	-- (the next start goes on from here)
			G.later = (G.later or 0) + 1
			e = false
		elseif not e or e.size ~= size or not e.trouble and not io.exists(G.in_dir .. G.prefix .. file) then
			e = { file = file, size = size, family = "", style = "" }
			local ok, made, family, style, done, lacks, warn = pcall(function()
				if string.find(string.lower(file), "%.zip$") then return nil, "zip" end
				local kind = KINDS[sub(read(path, 4) or "", 1, 4)]
				if kind then return nil, kind end
				if size > G.too_big * 1048576 then return nil, "big" end
				write(G.busy, table.concat(new, "\r\n") .. "\r\n" .. file)
				local d = read(path)
				if not d or #d < 100 then return nil, "kind" end
				return repair(d, (string.gsub(file, "%.%w+$", "")))
			end)
			if not ok then	-- (numbers in the file that lead nowhere)
				say(file, "cannot be read:", made)
				e.trouble = "kind"
			elseif not made then
				e.trouble, e.detail = family, style
			else
				e.family, e.style, e.lacks, e.warn = family, style, lacks, warn
				pcall(io.createpath, G.out_dir)
				if not write(G.out_dir .. G.prefix .. file, made) then	-- (half a font could stop the game at every start)
					pcall(os.remove, G.out_dir .. G.prefix .. file)
					e.trouble = "folder"
				else
					new[#new + 1] = file
				end
			end
			made = nil
			collectgarbage("collect")	-- (a font is a few megabytes, several times over while it is worked on)
			fresh = fresh + 1
			say(file, e.trouble and "not taken: " .. e.trouble .. " " .. (e.detail or "") or "taken in as " .. e.family .. ", " .. e.style .. (done ~= "" and " (put right: " .. tostring(done) .. ")" or ""))
		end
		if e then
			e.path = path
			G.own[#G.own + 1] = e
			if not e.trouble then G.words[e.family] = one_word(e.family) end
		end
		if e and e.trouble ~= "folder" then	-- (tried again at the next start)
			lines[#lines + 1] = table.concat({ e.file, e.size, e.family, e.style, e.trouble or "", e.detail or "", e.lacks or "", e.warn or "" }, "|")
		end
	end
	if fresh > 0 then
		pcall(io.createpath, "AppData/4K UI Scaling/")
		write(G.book, table.concat(lines, "\r\n") .. "\r\n")
		write(G.busy, table.concat(new, "\r\n"))
	end
	if G.later then say(G.later, "fonts have to wait for the next start") end
end

if not G.looked then
	G.looked = true
	local ok, err = pcall(take_in)
	if not ok then
		G.errors = G.errors + 1
		say("the folder could not be read:", err)
	end
end

---------------------------------------------------------------------------------------------------
-- why a font is not used

-- The words stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
G.WORDS = WORDS
local function language()
	local rules = rawget(_G, "g_T4RULES")
	local lang = rules and rules.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if not lang then
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	return type(lang) == "string" and string.lower(lang) or "english"
end
local function T(text)
	local words = WORDS[language()]
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(language(), shown, text) or shown
end

-- trouble -> the word on the Fonts page, and the sentence in the note
local REASONS = {
	folder = { "couldn't be copied into the game's folder" },	-- (nothing is wrong with the font, so no note)
	outlines = { "not a TrueType font", "This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one." },
	web = { "not a TrueType font", "This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one." },
	collection = { "several fonts in one file", "There are several fonts in this file, and the game can only read files with one." },
	zip = { "still zipped", "This file is still zipped. Unzip it here, and the game will find the fonts that were in it." },
	kind = { "can't be read", "This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place." },
	stopped = { "can't be read", "The game stopped while it was taking in this font. To let it try once more, give the file another name." },
	big = { "too big", "This file is too big for the game's memory." },
	letters = { "some letters are missing", "These letters, numbers or signs are missing, or they are empty:" },
	wide = { "too wide", "The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends." },
	tall = { "too tall", "Some strokes reach so far up or down that the letters themselves would be too small to read." },
}

-- What is wrong with a font in the language that is played, and the letters it lacks; nothing if it can be used.
local function trouble_of(e)
	if e.trouble then return e.trouble, e.detail end
	local lost = string.match(";" .. (e.lacks or ""), ";" .. language() .. "=([^;]*)")
	if lost then return "letters", lost end
end

function T4FontReason(trouble) return T((REASONS[trouble] or REASONS.kind)[1]) end

-- A text file beside every font of the player's that is not used. It goes away when the font works, or is gone itself.
local function notes()
	local wanted, fonts = {}, {}
	for _, e in ipairs(G.own) do
		local trouble, detail = trouble_of(e)
		local why = REASONS[trouble or ""]
		if trouble and not why then why = REASONS.kind end
		if e.path and sub(e.path, 1, #G.own_dir) == G.own_dir and why and why[2] then
			wanted[e.path .. G.note_end] = "\239\187\191" .. e.file .. "\r\n\r\n" .. T(why[2]) .. (trouble == "letters" and detail and "\r\n" .. detail or "")
				.. "\r\n\r\n" .. T("So the font is not used, but the file itself was not changed.") .. "\r\n\r\nTropico 4 Megamod\r\n"
		end
	end
	local ok, there = pcall(io.listfiles, G.own_dir, "*" .. G.note_end, "recursive")
	for _, path in ipairs(ok and type(there) == "table" and there or {}) do
		if not wanted[path] then pcall(os.remove, path) end
	end
	for path, text in pairs(wanted) do
		if read(path) ~= text and not write(path, text) then say("no note could be written:", path) end
	end
end
G.notes = notes	-- (for the tests)

function OnMsg.Autorun()
	if (io.getsize(G.busy) or 0) > 0 then write(G.busy, "") end	-- the game is up, with all its fonts
	if G.stand_in[language_now() or ""] and not G.current then T4FontUse(false) end	-- (no choice made, and no letters)
	local ok, err = pcall(notes)
	if not ok then
		G.errors = G.errors + 1
		say("the notes could not be written:", err)
	end
end

---------------------------------------------------------------------------------------------------
-- the typeface in force

-- Words of the language that is being played, to measure with and to see whether a font has all the letters.
local SAMPLE = { "20177", "18701", "10266", "20175", "15882", "13792", "14319", "23586" }
local function sample()
	local t = {}
	local words = rawget(_G, "TranslationTable")
	for i = 1, #SAMPLE do
		local w = type(words) == "table" and words[SAMPLE[i]]
		if type(w) == "string" then t[#t + 1] = w end
	end
	if #t == 0 then t[1] = "Relative pay compared to the Caribbean average salary" end
	return table.concat(t, " ") .. " 0123456789 $"
end

-- the font of the running language's normal texts, as the game knows it
local function usual()
	local styles = rawget(_G, "FontStyles")
	local d = type(styles) == "table" and (rawget(styles, "Pregame18") or rawget(styles, false))
	return type(d) == "string" and string.match(d, "^%s*([^,]+)") or "GnuolaneRg"
end

local function engine(family) return G.words[family] or family end

local function width(family, text)
	local ui = rawget(_G, "g_UI4K")
	local get, measure = ui and ui.raw_font or UIL.GetFontID, ui and ui.raw_measure or UIL.MeasureText
	return measure(text, get(engine(family) .. ", 40, aa")):sizex()
end

function T4FontHasLetters(family)
	local ui = rawget(_G, "g_UI4K")
	local ok, there = pcall(function()
		return (ui and ui.raw_valid or UIL.AreGlyphsValid)((ui and ui.raw_font or UIL.GetFontID)(engine(family) .. ", 40, aa"), sample())
	end)
	return not ok or there and true or false
end

-- Is this font really there? A name the engine does not know gives Droid Sans, letter for letter.
function T4FontThere(family)
	local ok, there = pcall(function()
		local text = "Tropico Wij 0123456789"
		return family == "Droid Sans" or width(family, text) ~= width("T4 No Such Font", text)
	end)
	return ok and there and true or false
end

-- The tightest places in the menus: { the text's number, its style, how wide it may be }, widths as in the game's layouts.
-- The lines of the main menu end where the card with the player's name begins. A wider font shows there first: its last
-- letters go missing.
G.tight_places = {
	{ "23563", "Pregame20", 150 }, { "23554", "Pregame20", 150 }, { "23555", "Pregame20", 150 }, { "23556", "Pregame20", 150 },
	{ "23557", "Pregame20", 150 }, { "23559", "Pregame20", 150 }, { "23561", "Pregame20", 150 }, { "23562", "Pregame20", 150 },
	{ "20075", "Pregame35", 266 },	-- "El Presidente" on the card
	{ "23645", "PregameCaption", 130 }, { "23646", "PregameCaption", 146 }, { "23647", "PregameCaption", 130 },
	{ "23648", "PregameCaption", 130 }, { "23649", "PregameCaption", 130 }, { "23650", "PregameCaption", 130 },
	{ "23651", "PregameCaption", 109 },	-- the tabs of the almanac
}

-- The size (in thousandths, n or less) at which the player's words still go into those places. Where the game's own font
-- needs more room than a place has, its room is the measure: no font has to do better than the game.
local function into_places(family, n)
	local words, styles = rawget(_G, "TranslationTable"), rawget(_G, "FontStyles")
	if type(words) ~= "table" or type(styles) ~= "table" then return n end
	local ui = rawget(_G, "g_UI4K")
	local get, measure = ui and ui.raw_font or UIL.GetFontID, ui and ui.raw_measure or UIL.MeasureText
	local valid = ui and ui.raw_valid or UIL.AreGlyphsValid
	local out = n
	for _, place in ipairs(G.tight_places) do
		local text, desc = words[place[1]], rawget(styles, place[2])
		local rest = type(desc) == "string" and string.match(desc, "^[^,]+(,.*)$")
		if type(text) == "string" and rest then
			local room, game = place[3], get(desc)
			if valid(game, text) then room = Max(room, measure(text, game):sizex()) end
			local wide = measure(text, get(engine(family) .. rest)):sizex()
			if wide * out > room * 1000 then out = room * 1000 / wide end
		end
	end
	return out
end

-- For a language the game's own font has no letters for: the font that stands in for it, and the sizes (in thousandths of
-- the sizes asked for) that were fitted on screen. The other fonts of the language are measured against the stand-in.
G.stand_in = { arabic = "Noto Sans Arabic SemCond", russian = "PT Sans Narrow", chinese = "UI Hei" }
G.fitted = { ["Noto Sans Arabic SemCond"] = 800, ["Noto Naskh Arabic"] = 840, ["PT Sans Narrow"] = 1020,
	["UI Hei"] = 840, ["Zhuque Fangsong"] = 880 }

-- How large a font is set: n and d (n / d of the size asked for), and whether the tightest words then keep all their
-- letters. It is set smaller until they do, but not under half size, nor under three quarters of what the other words
-- ask for: below that it gets hard to read, and a word may rather lose its end.
local function size_for(family, fit)
	local text = sample()
	local b = width(family, text)
	local n, d = 0, 1000
	local stand = not T4FontHasLetters(usual()) and G.stand_in[language_now() or ""]
	if stand then	-- (nothing of the game's to measure against)
		local base = G.fitted[stand]
		n = G.fitted[family] or b > 0 and width(stand, text) * base / b or base
	else
		local a = width(usual(), text)
		if a < 1 or b < 1 then return end
		n = a * 1000 / b	-- the size at which the words take the same room
	end
	if n > 1150 then n = 1150 end
	if fit == "fit" then n = Max(stand and n or n * 21 / 20, 600)	-- (a little over: most lines have some room to spare)
	elseif fit == "larger" and n < 1000 then n = (n + 1000) / 2
	elseif fit == "full" and n < 1000 then n = 1000 end
	local inside, least = into_places(family, n), Max(500, n * 3 / 4)
	local fits = inside >= least
	if fit == "fit" then n = Max(inside, least) end	-- ("larger" and "full" are the player's own wish for more than fits)
	return n, d, fits
end
G.size_for = size_for	-- (for the tests)

-- false: at its best size this font still cuts words off in the menus of the language being played
function T4FontFits(family)
	local ok, _, _, fits = pcall(size_for, family, "fit")
	return not ok or fits ~= false
end

-- family: a family name, or false for the game's own. fit: how large, see above.
function T4FontUse(family, fit)
	G.fit = fit or G.fit
	G.current = false
	local ui = rawget(_G, "g_UI4K")
	if not ui or not ui.refont then return false end
	if not family then	-- ("Default", where the game's own font cannot show the language)
		local stand = G.stand_in[language_now() or ""]
		if stand and not T4FontHasLetters(usual()) then family = stand end
	end
	if family and T4FontThere(family) and T4FontHasLetters(family) then	-- (a page full of empty boxes cannot be read, nor put right)
		local ok, err = pcall(function()
			local n, d = size_for(family, G.fit)
			if n then G.current = { family = family, num = n, den = d } end
		end)
		if not ok then
			G.errors = G.errors + 1
			say(family, "cannot be used:", err)
		end
	end
	ui.face = G.current and G.face or nil
	ui.refont()
	return G.current and true or false
end

-- "name, size, flags" -> the same in the typeface in force, and by how much its size changes
G.face = function(desc)
	local c = G.current
	if not c or G.keep[desc] then return desc, 1, 1 end
	local rest = string.match(desc, "^[^,]+(,.*)$")
	if not rest then return desc, 1, 1 end
	return engine(c.family) .. rest, c.num, c.den
end

-- The mod's own fonts for a language: beside the game's own one plain and businesslike, and one for people who don't see or
-- read well. Russian has none of the game's own, so it gets one more.
local OFFERED = {
	russian = { ["PT Sans Narrow"] = true, Andika = true },
	arabic = { ["Noto Sans Arabic SemCond"] = true, ["Noto Naskh Arabic"] = true },
	chinese = { ["UI Hei"] = true, ["Zhuque Fangsong"] = true },
	others = { Arimo = true, ["Atkinson Hyperlegible"] = true },
}
-- what the Fonts page lists: { family, name, trouble }
function T4FontList()
	local list = { { family = false, name = "Default" } }
	for _, f in ipairs(G.built_in) do list[#list + 1] = { family = f.family, name = f.name, trouble = not T4FontHasLetters(f.family) and "letters" or nil } end
	local seen = {}
	local offered = OFFERED[language()] or OFFERED.others
	for _, f in ipairs(G.own) do
		local trouble = trouble_of(f)
		local mine = not f.path or sub(f.path, 1, #G.own_dir) ~= G.own_dir	-- (came with the mod)
		if mine and (trouble == "letters" or not trouble and not offered[f.family]) then	-- (not for this language)
		elseif trouble == "letters" and f.family ~= "" then	-- (once for all its files)
			if not seen[f.family] then list[#list + 1] = { name = f.family, trouble = trouble } end
			seen[f.family] = true
		elseif trouble then
			list[#list + 1] = { name = f.file, trouble = trouble }
		elseif not seen[f.family] then	-- (regular and bold are one entry)
			seen[f.family] = true
			list[#list + 1] = { family = f.family, name = f.family, own = true, warn = f.warn }
		end
	end
	-- used all the same, and marked: "cut" (words lose letters), "broad" or "tall" (from the file itself)
	for _, one in ipairs(list) do
		if one.family and not one.trouble and T4FontThere(one.family) and not T4FontFits(one.family) then one.warn = "cut" end
	end
	return list
end

-- a style name for the game's text controls that shows this font itself, whatever is in force
function T4FontStyle(family, size)
	if not family then	-- ("Default", written in what stands in for it where the game's own font cannot)
		local stand = G.stand_in[language_now() or ""]
		if stand and T4FontThere(stand) and not T4FontHasLetters(usual()) then family = stand end
	end
	local styles = rawget(_G, "FontStyles")
	local id = "T4Font " .. (family or "") .. " " .. size
	if type(styles) == "table" and not rawget(styles, id) then
		local desc = (family and engine(family) or usual()) .. ",  " .. size .. ", aa"	-- (two spaces, so that it is not the description of a style of the game's, which would keep its old font too)
		styles[id] = desc
		G.keep[desc] = true
	end
	return id
end

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["couldn't be copied into the game's folder"] = "ﺗﻌﺬر ﻧﺴﺨﻪ إﻟﻰ ﻣﺠﻠﺪ اﻟﻠﻌﺒﺔ",
	["not a TrueType font"] = "ﻟﻴﺲ ﺧﻂ TrueType",
	["several fonts in one file"] = "ﻋﺪة ﺧﻄﻮط ﻓﻲ ﻣﻠﻒ واﺣﺪ",
	["can't be read"] = "ﺗﺘﻌﺬر ﻗﺮاءﺗﻪ",
	["some letters are missing"] = "ﺑﻌﺾ اﻟﺤﺮوف ﻣﻔﻘﻮدة",
	["still zipped"] = "ﻣﺎ زال ﻣﻀﻐﻮﻃﺎ",
	["too big"] = "أﻛﺒﺮ ﻣﻦ اﻟﻼزم",
	["too wide"] = "أﻋﺮض ﻣﻦ اﻟﻼزم",
	["too tall"] = "أﻃﻮل ﻣﻦ اﻟﻼزم",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "ﻫﺬا ﻟﻴﺲ ﺧﻂ TrueType، واﻟﻠﻌﺒﺔ ﻻ ﺗﺴﺘﻄﻴﻊ رﺳﻢ أي ﻧﻮع آﺧﺮ. ﻛﺜﻴﺮ ﻣﻦ اﻟﺨﻄﻮط ﻳﺘﻮﻓﺮ ﺑﺎﻟﻨﻮﻋﻴﻦ، ﻓﺎﺑﺤﺚ ﻋﻦ ﻣﻠﻒ .ttf ﻟﻬﺬا اﻟﺨﻂ.",
	["There are several fonts in this file, and the game can only read files with one."] = "ﻓﻲ ﻫﺬا اﻟﻤﻠﻒ ﻋﺪة ﺧﻄﻮط، واﻟﻠﻌﺒﺔ ﻻ ﺗﻘﺮأ إﻻ اﻟﻤﻠﻔﺎت اﻟﺘﻲ ﺗﺤﻮي ﺧﻄﺎ واﺣﺪا.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "ﻣﺎ زال ﻫﺬا اﻟﻤﻠﻒ ﻣﻀﻐﻮﻃﺎ. ﻓﻚ ﺿﻐﻄﻪ ﻫﻨﺎ، وﺳﺘﻌﺜﺮ اﻟﻠﻌﺒﺔ ﻋﻠﻰ اﻟﺨﻄﻮط اﻟﺘﻲ ﻛﺎﻧﺖ ﻓﻴﻪ.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "ﻫﺬا اﻟﻤﻠﻒ ﺗﺎﻟﻒ أو ﻧﺎﻗﺺ، وﻗﺪ ﻳﺴﺒﺐ اﻧﻬﻴﺎر اﻟﻠﻌﺒﺔ. ﻧﺰّﻟﻪ ﻣﻦ ﺟﺪﻳﺪ، أو اﺣﺼﻞ ﻋﻠﻰ اﻟﺨﻂ ﻣﻦ ﻣﻜﺎن آﺧﺮ.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "ﺗﻮﻗﻔﺖ اﻟﻠﻌﺒﺔ وﻫﻲ ﺗﺴﺘﻮﻋﺐ ﻫﺬا اﻟﺨﻂ. ﻟﺘﺠﺮب ﻣﺮة أﺧﺮى، أﻋﻂِ اﻟﻤﻠﻒ اﺳﻤﺎ آﺧﺮ.",
	["This file is too big for the game's memory."] = "ﻫﺬا اﻟﻤﻠﻒ أﻛﺒﺮ ﻣﻤﺎ ﺗﺘﺴﻊ ﻟﻪ ذاﻛﺮة اﻟﻠﻌﺒﺔ.",
	["These letters, numbers or signs are missing, or they are empty:"] = "ﻫﺬه اﻟﺤﺮوف أو اﻷرﻗﺎم أو اﻟﺮﻣﻮز ﻣﻔﻘﻮدة، أو ﻓﺎرﻏﺔ:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "اﻟﺤﺮوف أﻋﺮض ﻣﻤﺎ ﺗﺘﺴﻊ ﻟﻪ اﻟﻘﻮاﺋﻢ. ﺣﺘﻰ ﺑﺄﺻﻐﺮ ﺣﺠﻢ، ﺳﺘﻀﻴﻊ أواﺧﺮ اﻷﺳﻄﺮ اﻟﻄﻮﻳﻠﺔ.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "ﺗﻤﺘﺪ ﺑﻌﺾ أﺟﺰاء اﻟﺤﺮوف إﻟﻰ أﻋﻠﻰ أو أﺳﻔﻞ ﻟﺪرﺟﺔ ﺗﺠﻌﻞ اﻟﺤﺮوف ﻧﻔﺴﻬﺎ أﺻﻐﺮ ﻣﻦ أن ﺗُﻘﺮأ.",
	["So the font is not used, but the file itself was not changed."] = "ﻟﺬا ﻻ ﻳُﺴﺘﺨﺪم اﻟﺨﻂ، ﻟﻜﻦ اﻟﻤﻠﻒ ﻧﻔﺴﻪ ﻟﻢ ﻳﺘﻐﻴﺮ.",
}
WORDS["chinese"] = {
	["couldn't be copied into the game's folder"] = "无法复制到游戏文件夹",
	["not a TrueType font"] = "不是 TrueType 字体",
	["several fonts in one file"] = "一个文件里有多个字体",
	["can't be read"] = "无法读取",
	["some letters are missing"] = "缺少部分字母",
	["still zipped"] = "仍是压缩包",
	["too big"] = "太大",
	["too wide"] = "太宽",
	["too tall"] = "太高",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "这不是 TrueType 字体，而游戏无法绘制其他种类的字体。很多字体两种都有，所以请找这款字体的 .ttf 文件。",
	["There are several fonts in this file, and the game can only read files with one."] = "这个文件里有多个字体，而游戏只能读取含单个字体的文件。",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "这个文件仍是压缩的。请在这里解压，游戏就会找到里面的字体。",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "这个文件已损坏或不完整，可能导致游戏崩溃。请重新下载，或从别处获取这款字体。",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "游戏在读入这款字体时停止了运行。要让游戏再试一次，请给文件换个名字。",
	["This file is too big for the game's memory."] = "对游戏的内存来说，这个文件太大了。",
	["These letters, numbers or signs are missing, or they are empty:"] = "以下字母、数字或符号缺失，或者是空白的：",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "字母对菜单来说太宽了。即使用最小的字号，长行的末尾也会丢失。",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "有些笔画向上或向下伸得太远，导致字母本身小到无法阅读。",
	["So the font is not used, but the file itself was not changed."] = "因此不使用这款字体，但文件本身没有改动。",
}
WORDS["french"] = {
	["couldn't be copied into the game's folder"] = "copie impossible dans le dossier du jeu",
	["not a TrueType font"] = "pas une police TrueType",
	["several fonts in one file"] = "plusieurs polices dans un fichier",
	["can't be read"] = "illisible",
	["some letters are missing"] = "certaines lettres manquent",
	["still zipped"] = "encore compressé",
	["too big"] = "trop lourd",
	["too wide"] = "trop large",
	["too tall"] = "trop haut",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "Ce n'est pas une police TrueType, et le jeu ne peut pas en afficher d'autres. Beaucoup de polices existent dans les deux formats : cherchez le fichier .ttf de celle-ci.",
	["There are several fonts in this file, and the game can only read files with one."] = "Ce fichier contient plusieurs polices, et le jeu ne lit que les fichiers qui n'en contiennent qu'une.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Ce fichier est encore compressé. Décompressez-le ici et le jeu trouvera les polices qu'il contient.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Ce fichier est endommagé ou incomplet et pourrait faire planter le jeu. Téléchargez-le à nouveau ou trouvez la police ailleurs.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "Le jeu s'est arrêté en lisant cette police. Pour qu'il essaie encore une fois, donnez un autre nom au fichier.",
	["This file is too big for the game's memory."] = "Ce fichier est trop lourd pour la mémoire du jeu.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Ces lettres, chiffres ou signes manquent ou sont vides :",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Les lettres sont trop larges pour les menus. Même à la plus petite taille, la fin des longues lignes serait coupée.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Certains traits montent ou descendent si loin que les lettres elles-mêmes seraient trop petites pour être lues.",
	["So the font is not used, but the file itself was not changed."] = "La police n'est donc pas utilisée, mais le fichier lui-même n'a pas été modifié.",
}
WORDS["german"] = {
	["couldn't be copied into the game's folder"] = "ließ sich nicht in den Spielordner kopieren",
	["not a TrueType font"] = "keine TrueType-Schrift",
	["several fonts in one file"] = "mehrere Schriften in einer Datei",
	["can't be read"] = "nicht lesbar",
	["some letters are missing"] = "einige Buchstaben fehlen",
	["still zipped"] = "noch gezippt",
	["too big"] = "zu groß",
	["too wide"] = "zu breit",
	["too tall"] = "zu hoch",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "Das ist keine TrueType-Schrift, und das Spiel kann keine anderen anzeigen. Viele Schriften gibt es in beiden Formaten, suchen Sie also nach der .ttf-Datei dieser Schrift.",
	["There are several fonts in this file, and the game can only read files with one."] = "In dieser Datei sind mehrere Schriften, und das Spiel kann nur Dateien mit einer einzigen lesen.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Diese Datei ist noch gezippt. Entpacken Sie sie hier, dann findet das Spiel die Schriften darin.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Diese Datei ist beschädigt oder unvollständig und könnte das Spiel abstürzen lassen. Laden Sie sie noch einmal herunter oder besorgen Sie die Schrift woanders.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "Das Spiel ist abgebrochen, als es diese Schrift einlesen wollte. Für einen neuen Versuch gib der Datei einen anderen Namen.",
	["This file is too big for the game's memory."] = "Diese Datei ist zu groß für den Speicher des Spiels.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Diese Buchstaben, Ziffern oder Zeichen fehlen oder sind leer:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Die Buchstaben sind zu breit für die Menüs. Selbst in der kleinsten Größe würde bei langen Zeilen das Ende fehlen.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Einige Striche reichen so weit nach oben oder unten, dass die Buchstaben selbst zu klein zum Lesen wären.",
	["So the font is not used, but the file itself was not changed."] = "Deshalb wird die Schrift nicht verwendet, die Datei selbst wurde aber nicht verändert.",
}
WORDS["italian"] = {
	["couldn't be copied into the game's folder"] = "impossibile copiarlo nella cartella del gioco",
	["not a TrueType font"] = "non è un carattere TrueType",
	["several fonts in one file"] = "più caratteri in un solo file",
	["can't be read"] = "illeggibile",
	["some letters are missing"] = "mancano alcune lettere",
	["still zipped"] = "ancora compresso",
	["too big"] = "troppo grande",
	["too wide"] = "troppo largo",
	["too tall"] = "troppo alto",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "Questo non è un carattere TrueType, e il gioco non può mostrarne di altri tipi. Molti caratteri esistono in entrambi i formati, quindi cerca il file .ttf di questo.",
	["There are several fonts in this file, and the game can only read files with one."] = "In questo file ci sono più caratteri, e il gioco legge solo i file che ne contengono uno.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Questo file è ancora compresso. Estrailo qui e il gioco troverà i caratteri che contiene.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Questo file è danneggiato o incompleto e potrebbe bloccare il gioco. Scaricalo di nuovo o procurati il carattere altrove.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "Il gioco si è interrotto mentre leggeva questo carattere. Per farlo riprovare, dai un altro nome al file.",
	["This file is too big for the game's memory."] = "Questo file è troppo grande per la memoria del gioco.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Queste lettere, cifre o segni mancano o sono vuoti:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Le lettere sono troppo larghe per i menu. Anche alla dimensione più piccola, le righe lunghe perderebbero la fine.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Alcuni tratti salgono o scendono così tanto che le lettere stesse sarebbero troppo piccole da leggere.",
	["So the font is not used, but the file itself was not changed."] = "Il carattere quindi non viene usato, ma il file non è stato modificato.",
}
WORDS["japanese"] = {
	["couldn't be copied into the game's folder"] = "ゲームのフォルダーにコピーできません",
	["not a TrueType font"] = "TrueTypeフォントではありません",
	["several fonts in one file"] = "1つのファイルに複数のフォント",
	["can't be read"] = "読み込めません",
	["some letters are missing"] = "一部の文字がありません",
	["still zipped"] = "圧縮されたままです",
	["too big"] = "大きすぎます",
	["too wide"] = "幅が広すぎます",
	["too tall"] = "高さがありすぎます",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "これはTrueTypeフォントではなく、ゲームはほかの形式を表示できません。両方の形式があるフォントも多いので、このフォントの.ttfファイルを探してください。",
	["There are several fonts in this file, and the game can only read files with one."] = "このファイルには複数のフォントが入っていますが、ゲームが読み込めるのは1つだけのファイルです。",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "このファイルは圧縮されたままです。ここに展開すると、中のフォントをゲームが見つけます。",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "このファイルは壊れているか不完全で、ゲームが強制終了するおそれがあります。もう一度ダウンロードするか、別の場所から入手してください。",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "このフォントの読み込み中にゲームが停止しました。もう一度試すには、ファイル名を変えてください。",
	["This file is too big for the game's memory."] = "このファイルはゲームのメモリには大きすぎます。",
	["These letters, numbers or signs are missing, or they are empty:"] = "次の文字、数字、記号がないか、空になっています：",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "文字の幅がメニューには広すぎます。いちばん小さくしても、長い行の終わりが切れてしまいます。",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "上下に大きくはみ出す線があるため、文字そのものが小さくなりすぎて読めません。",
	["So the font is not used, but the file itself was not changed."] = "そのためこのフォントは使われませんが、ファイル自体は変更していません。",
}
WORDS["koreana"] = {
	["couldn't be copied into the game's folder"] = "게임 폴더에 복사할 수 없음",
	["not a TrueType font"] = "트루타입 글꼴이 아님",
	["several fonts in one file"] = "한 파일에 여러 글꼴",
	["can't be read"] = "읽을 수 없음",
	["some letters are missing"] = "일부 글자가 없음",
	["still zipped"] = "압축이 풀리지 않음",
	["too big"] = "너무 큼",
	["too wide"] = "너무 넓음",
	["too tall"] = "너무 높음",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "트루타입 글꼴이 아니며, 게임은 다른 형식을 표시할 수 없습니다. 두 형식으로 모두 나오는 글꼴이 많으니 이 글꼴의 .ttf 파일을 찾아보세요.",
	["There are several fonts in this file, and the game can only read files with one."] = "이 파일에는 글꼴이 여러 개 들어 있는데, 게임은 글꼴이 하나인 파일만 읽을 수 있습니다.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "이 파일은 아직 압축되어 있습니다. 여기에 압축을 풀면 게임이 안에 든 글꼴을 찾습니다.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "이 파일은 손상되었거나 불완전해서 게임이 종료될 수 있습니다. 다시 다운로드하거나 다른 곳에서 글꼴을 구하세요.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "이 글꼴을 읽는 동안 게임이 멈췄습니다. 다시 시도하려면 파일 이름을 바꾸세요.",
	["This file is too big for the game's memory."] = "이 파일은 게임 메모리에 비해 너무 큽니다.",
	["These letters, numbers or signs are missing, or they are empty:"] = "다음 글자, 숫자 또는 기호가 없거나 비어 있습니다:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "글자가 메뉴에 비해 너무 넓습니다. 가장 작은 크기에서도 긴 줄의 끝이 잘립니다.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "일부 획이 위아래로 너무 길어서 글자 자체가 읽기 어려울 만큼 작아집니다.",
	["So the font is not used, but the file itself was not changed."] = "그래서 이 글꼴은 사용되지 않지만, 파일 자체는 바뀌지 않았습니다.",
}
WORDS["polish"] = {
	["couldn't be copied into the game's folder"] = "nie udało się skopiować do folderu gry",
	["not a TrueType font"] = "to nie jest czcionka TrueType",
	["several fonts in one file"] = "kilka czcionek w jednym pliku",
	["can't be read"] = "nie można odczytać",
	["some letters are missing"] = "brakuje niektórych liter",
	["still zipped"] = "jeszcze spakowany",
	["too big"] = "za duży",
	["too wide"] = "za szeroka",
	["too tall"] = "za wysoka",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "To nie jest czcionka TrueType, a gra nie potrafi wyświetlać innych. Wiele czcionek występuje w obu formatach, więc poszukaj pliku .ttf tej czcionki.",
	["There are several fonts in this file, and the game can only read files with one."] = "W tym pliku jest kilka czcionek, a gra czyta tylko pliki z jedną.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Ten plik jest jeszcze spakowany. Rozpakuj go tutaj, a gra znajdzie czcionki, które w nim są.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Ten plik jest uszkodzony lub niekompletny i mógłby zawiesić grę. Pobierz go ponownie albo zdobądź czcionkę z innego miejsca.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "Gra przerwała działanie podczas wczytywania tej czcionki. Aby spróbowała jeszcze raz, zmień nazwę pliku.",
	["This file is too big for the game's memory."] = "Ten plik jest za duży dla pamięci gry.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Brakuje tych liter, cyfr lub znaków albo są puste:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Litery są za szerokie na menu. Nawet przy najmniejszym rozmiarze długie wiersze traciłyby końcówki.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Niektóre kreski sięgają tak wysoko lub nisko, że same litery byłyby za małe, żeby je przeczytać.",
	["So the font is not used, but the file itself was not changed."] = "Dlatego czcionka nie jest używana, ale sam plik nie został zmieniony.",
}
WORDS["russian"] = {
	["couldn't be copied into the game's folder"] = "не удалось скопировать в папку игры",
	["not a TrueType font"] = "не шрифт TrueType",
	["several fonts in one file"] = "несколько шрифтов в одном файле",
	["can't be read"] = "не читается",
	["some letters are missing"] = "нет некоторых букв",
	["still zipped"] = "ещё в архиве",
	["too big"] = "слишком большой",
	["too wide"] = "слишком широкий",
	["too tall"] = "слишком высокий",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "Это не шрифт TrueType, а другие игра показывать не умеет. Многие шрифты есть в обоих форматах, поэтому поищите файл .ttf этого шрифта.",
	["There are several fonts in this file, and the game can only read files with one."] = "В этом файле несколько шрифтов, а игра читает только файлы с одним.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Этот файл ещё в архиве. Распакуйте его здесь, и игра найдёт шрифты, которые в нём лежат.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Файл повреждён или неполон, и игра может из-за него вылететь. Скачайте его ещё раз или найдите шрифт в другом месте.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "Игра остановилась, когда читала этот шрифт. Чтобы она попробовала ещё раз, переименуйте файл.",
	["This file is too big for the game's memory."] = "Этот файл слишком большой для памяти игры.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Нет этих букв, цифр или знаков, или они пустые:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Буквы слишком широкие для меню. Даже при самом маленьком размере у длинных строк пропадёт конец.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Некоторые штрихи уходят так далеко вверх или вниз, что сами буквы будут слишком мелкими для чтения.",
	["So the font is not used, but the file itself was not changed."] = "Поэтому шрифт не используется, но сам файл не изменён.",
}
WORDS["spanish"] = {
	["couldn't be copied into the game's folder"] = "no se pudo copiar en la carpeta del juego",
	["not a TrueType font"] = "no es una fuente TrueType",
	["several fonts in one file"] = "varias fuentes en un archivo",
	["can't be read"] = "no se puede leer",
	["some letters are missing"] = "faltan algunas letras",
	["still zipped"] = "aún comprimido",
	["too big"] = "demasiado grande",
	["too wide"] = "demasiado ancha",
	["too tall"] = "demasiado alta",
	["This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one."] = "Esta no es una fuente TrueType, y el juego no puede mostrar de otro tipo. Muchas fuentes existen en los dos formatos, así que busca el archivo .ttf de esta.",
	["There are several fonts in this file, and the game can only read files with one."] = "Este archivo contiene varias fuentes, y el juego solo lee archivos con una.",
	["This file is still zipped. Unzip it here, and the game will find the fonts that were in it."] = "Este archivo aún está comprimido. Descomprímelo aquí y el juego encontrará las fuentes que contiene.",
	["This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place."] = "Este archivo está dañado o incompleto y podría cerrar el juego. Descárgalo de nuevo o consigue la fuente en otro sitio.",
	["The game stopped while it was taking in this font. To let it try once more, give the file another name."] = "El juego se cerró mientras leía esta fuente. Para que lo intente otra vez, cambia el nombre del archivo.",
	["This file is too big for the game's memory."] = "Este archivo es demasiado grande para la memoria del juego.",
	["These letters, numbers or signs are missing, or they are empty:"] = "Faltan estas letras, números o signos, o están vacíos:",
	["The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends."] = "Las letras son demasiado anchas para los menús. Incluso en el tamaño más pequeño, las líneas largas perderían el final.",
	["Some strokes reach so far up or down that the letters themselves would be too small to read."] = "Algunos trazos suben o bajan tanto que las propias letras serían demasiado pequeñas para leerlas.",
	["So the font is not used, but the file itself was not changed."] = "Por eso la fuente no se usa, pero el archivo no se ha modificado.",
}
-- [words end]
