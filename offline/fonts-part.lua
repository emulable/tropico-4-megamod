-- Run by offline/fonts.py, which makes the files in FOLDER and the list CASES: file, the trouble expected, its detail.
local WARNS = { ["wide.ttf"] = "broad", ["tall.ttf"] = "tall" }	-- used, with a warning
dofile("offline/lib.lua")
local files = {}	-- the player's folder and what is written, in memory
local PLACE = "AppData/4K UI Scaling/Fonts/"
for _, c in ipairs(CASES) do
	files[PLACE .. c[1]] = ReadWholeFile(FOLDER .. c[1])
end
io = {
	open = function(name, mode)
		if string.find(mode, "w") then
			files[name] = ""
			return { write = function(_, d) files[name] = files[name] .. d end, close = function() end }
		end
		local d = files[name] or files["write/" .. name]
		return d and { read = function() return d end, close = function() end } or nil
	end,
	listfiles = function(dir, mask)
		local list, tail = {}, string.sub(mask, 2)
		for name in pairs(files) do
			if string.sub(name, 1, #dir) == dir and string.sub(name, -#tail) == tail then list[#list + 1] = name end
		end
		return list
	end,
	getsize = function(name) return files[name] and #files[name] or 0 end,
	exists = function(name) return files["write/" .. name] ~= nil end,
	createpath = function() end,
}
os = { remove = function(name) files[name] = nil end }
local spoken = "English"
function GetLanguage() return spoken end
UIL = { GetFontID = function(d) return d end, AreGlyphsValid = function() return true end }
local function start()
	g_T4FONTS = nil
	dofile("mod/t4fonts.lua")
	return PrintedLines(function() Msg("Autorun") end)
end
start()
local G = g_T4FONTS
local by = {}
for _, e in ipairs(G.own) do by[e.file] = e end
for _, c in ipairs(CASES) do
	local e, note = by[c[1]], files[PLACE .. c[1] .. " - not used.txt"]
	same(c[1], e and (e.trouble or ""), c[2])
	if c[3] then same(c[1] .. ": the detail", e and (e.detail or ""), c[3]) end
	same(c[1] .. ": a note beside it", note ~= nil, c[2] ~= "")
	if note then same(c[1] .. ": the note begins with the name", string.sub(note, 4, 3 + #c[1]), c[1]) end
	if c[2] == "letters" then same(c[1] .. ": the note names the letters", string.find(note, c[3], 1, true) ~= nil, true) end
	same(c[1] .. ": the warning", e and (e.warn or ""), WARNS[c[1]] or "")
end
same("no errors", G.errors, 0)
same("the font is there, one word for the engine", files["write/Fonts/own-good.ttf"] ~= nil and G.words["Atkinson Hyperlegible"], "T4AtkinsonHyperlegible_")

-- the same again out of the book: nothing is worked on twice
local made = files["write/Fonts/own-good.ttf"]
files["write/Fonts/own-good.ttf"] = "untouched"
start()
for _, e in ipairs(g_T4FONTS.own) do
	if WARNS[e.file] then same(e.file .. ": the warning is kept in the book", e.warn, WARNS[e.file]) end
end
same("the second start leaves the copies alone", files["write/Fonts/own-good.ttf"], "untouched")
same("and still knows what is wrong", g_T4FONTS.own[1] ~= nil and #g_T4FONTS.own, #CASES)
files["write/Fonts/own-good.ttf"] = made

-- a font is mended or taken away: its note goes too
files[PLACE .. "cut short.ttf"] = files[PLACE .. "good.ttf"]
files[PLACE .. "empty.ttf"] = nil
files[PLACE .. "letter.txt"] = "the player's own"
start()
same("the note of a font that works now is gone", files[PLACE .. "cut short.ttf - not used.txt"], nil)
same("and that of a font that is gone", files[PLACE .. "empty.ttf - not used.txt"], nil)
same("other files stay", files[PLACE .. "letter.txt"], "the player's own")

-- a game in Russian: this font has no Russian letters
spoken = "Russian"
start()
local note = files[PLACE .. "good.ttf - not used.txt"]
same("Russian: a note", note ~= nil and string.find(note, "А Б В Г", 1, true) ~= nil, true)
same("Russian: the reason is in Russian", T4FontReason("letters"), "нет некоторых букв")
local listed = 0
for _, f in ipairs(T4FontList()) do if f.trouble == "letters" and f.name == "Atkinson Hyperlegible" then listed = listed + 1 end end
same("Russian: listed once, with the reason", listed, 1)
spoken = "English"
start()
same("back in English the note goes", files[PLACE .. "good.ttf - not used.txt"], nil)
-- the mod's own that serve one language only
local good = files[PLACE .. "good.ttf"]
files["4K UI Scaling/fonts/Andika-Regular.ttf"], files["4K UI Scaling/fonts/Arimo-Variable.ttf"] = good, good
start()
same("English: the Russian font stays out", files["write/Fonts/own-Andika-Regular.ttf"], nil)
same("English: the common one goes in", files["write/Fonts/own-Arimo-Variable.ttf"] ~= nil, true)
spoken = "Russian"
start()
same("Russian: it goes in", files["write/Fonts/own-Andika-Regular.ttf"] ~= nil, true)
spoken = "English"
start()
same("English again: it is taken out", files["write/Fonts/own-Andika-Regular.ttf"], nil)
files["4K UI Scaling/fonts/Andika-Regular.ttf"], files["4K UI Scaling/fonts/Arimo-Variable.ttf"] = nil, nil
-- the catch: the last start ended while a font was new
same("the catch is empty once the game is up", files[g_T4FONTS.busy], "")
files[g_T4FONTS.busy] = "another.ttf\r\ngood.ttf"
start()
note = files[PLACE .. "good.ttf - not used.txt"]
same("caught: a note", note ~= nil and string.find(note, "The game stopped", 1, true) ~= nil, true)
same("caught: its copy is gone", files["write/Fonts/own-good.ttf"], nil)
start()
same("caught: it stays out at the next start", files["write/Fonts/own-good.ttf"], nil)
files[PLACE .. "good again.ttf"], files[PLACE .. "good.ttf"] = files[PLACE .. "good.ttf"], nil
start()
same("under another name it has another try", files["write/Fonts/own-good again.ttf"] ~= nil, true)
-- a pile too large for one start
local clock = 0
RealTime = function() return 0 end	-- (as in the game: it stands still within one frame)
GetClock = function() clock = clock + 4000 return clock end
for i = 1, 6 do files[PLACE .. "pile " .. i .. ".ttf"] = files[PLACE .. "good again.ttf"] end
start()
local first = g_T4FONTS.later
start()
same("a pile: some wait for the next start, then all are in", (first or 0) > 0 and files["write/Fonts/own-pile 6.ttf"] ~= nil, true)
-- a game in Arabic: the mod's two Arabic fonts go in, with the tighter line, and Noto Sans stands in as "Default"
spoken = "Arabic"
for _, n in ipairs{ "NotoSansArabic-SemiCondensed", "NotoSansArabic-SemiCondensedBold", "NotoNaskhArabic-Regular", "NotoNaskhArabic-Bold" } do
	files["4K UI Scaling/fonts/" .. n .. ".ttf"] = ReadWholeFile("fonts-src/" .. n .. ".ttf")
end
UIL.AreGlyphsValid = function(font) return string.find(font, "^T4") ~= nil end	-- (the game's own fonts have no Arabic)
UIL.MeasureText = function(text, font)
	local w = string.find(font, "^T4NotoSans") and 100 or string.find(font, "^T4NotoNaskh") and 125 or 90
	return { sizex = function() return w end }
end
g_UI4K = { refont = function() end }
g_T4RULES = nil
GetClock = function() return 0 end	-- (no pile: all go in at one start)
start()
G = g_T4FONTS
local taken = {}
for _, e in ipairs(G.own) do if string.find(e.file, "^Noto") then taken[#taken + 1] = e.file .. "=" .. (e.trouble or "") .. (e.warn or "") end end
same("Arabic: all four go in", #taken, 4)
for _, t in ipairs(taken) do same("Arabic: nothing wrong or to warn of", string.match(t, "=(.*)$"), "") end
local sans = files["write/Fonts/own-NotoSansArabic-SemiCondensed.ttf"]
local function u16(d, at) local a, b = string.byte(d, at, at + 1) return a * 256 + b end
local hhea
for i = 0, u16(sans, 5) - 1 do
	local rec = 13 + 16 * i
	if string.sub(sans, rec, rec + 3) == "hhea" then hhea = u16(sans, rec + 8) * 65536 + u16(sans, rec + 10) + 1 end
end
same("Arabic: the line is tighter", u16(sans, hhea + 4) .. " " .. 65536 - u16(sans, hhea + 6), "1000 470")
same("Arabic: Noto Sans stands in without a choice", G.current and G.current.family, "Noto Sans Arabic SemCond")
same("Arabic: at the fitted size", G.current and G.current.num, 800)
FontStyles = {}
local default_row, sans_row = FontStyles[T4FontStyle(false, 20)], FontStyles[T4FontStyle("Noto Sans Arabic SemCond", 20)]
same("Arabic: the Default row is written in the stand-in", default_row, sans_row)
FontStyles = nil
T4FontUse("Noto Naskh Arabic", "fit")
same("Arabic: Naskh at its own", G.current and G.current.num, 840)
T4FontUse(false)
same("Arabic: back to Default is the stand-in again", G.current and G.current.family, "Noto Sans Arabic SemCond")
local offered = 0
for _, f in ipairs(T4FontList()) do if f.own and string.find(f.family, "Arabic") then offered = offered + 1 end end
same("Arabic: both are on the list", offered, 2)
-- a game in Chinese: the default goes first, so that a short time budget cannot leave it for the next start
spoken = "Chinese"
for _, n in ipairs{ "UIHei-Regular", "ZhuqueFangsong-Regular" } do
	files["4K UI Scaling/fonts/" .. n .. ".ttf"] = files[PLACE .. "good again.ttf"]
end
local ticks = 0
GetClock = function() ticks = ticks + 6000 return ticks end
start()
same("Chinese: UI Hei is taken in at the first start", files["write/Fonts/own-UIHei-Regular.ttf"] ~= nil, true)
GetClock = function() return 0 end
spoken = "English"
UIL.AreGlyphsValid = function() return true end
start()
same("English: the Chinese fonts are taken out", files["write/Fonts/own-UIHei-Regular.ttf"], nil)
same("English: the Arabic fonts are taken out", files["write/Fonts/own-NotoSansArabic-SemiCondensed.ttf"], nil)
same("English: Default is the game's own", g_T4FONTS.current or false, false)
same("no errors", g_T4FONTS.errors, 0)
report("offline/fonts")
