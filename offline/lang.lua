-- t4_lang.lua without the game: with no text files it does nothing; a saved choice puts that file's texts in; a choice
-- whose file is gone or broken leaves the game in its own language.
dofile("offline/lib.lua")
local files = {}
io = {
	open = function(name, mode)
		if string.find(mode, "w") then
			files[name] = ""
			return { write = function(_, d) files[name] = files[name] .. d end, close = function() end }
		end
		local d = files[name]
		return d and { read = function() return d end, close = function() end } or nil
	end,
	exists = function(name) return files[name] ~= nil end,
	createpath = function() end,
}
local texts = { ["4K UI Scaling/language/russian.lua"] = { ["1"] = "один" } }
function pdofile(name)
	if files[name] == "broken" then return false, "broken" end
	return true, texts[name]
end
config = {}
local function start()
	g_T4LANG, g_T4LANGFILES, g_T4Tongue, g_T4RTL, T4Mirrored = nil, nil, nil, nil, nil
	TranslationTable = { ["1"] = "one", ["2"] = "two" }
	dofile("mod/t4_lang.lua")
end

start()
same("no files: nothing offered", g_T4LANGFILES, nil)
same("no files: the list is empty", #T4LanguageList(), 0)
same("no files: the game's own", TranslationTable["1"], "one")

files["4K UI Scaling/language/russian.lua"] = "here"
start()
same("files: offered", g_T4LANGFILES, true)
same("files, no choice: the game's own", TranslationTable["1"] .. " " .. T4LanguageChosen(), "one game")
same("files, no choice: no tongue", g_T4Tongue, nil)
T4LanguagePick("russian")
same("a pick is saved", files["AppData/4K UI Scaling/language.txt"], "russian")
same("and counts from the next start", TranslationTable["1"], "one")
start()
same("the next start: the texts", TranslationTable["1"], "один")
same("what is not translated stays", TranslationTable["2"], "two")
same("the mod's files are told", g_T4Tongue, "Russian")
T4LanguagePick("game")
same("back to the game's own", files["AppData/4K UI Scaling/language.txt"], "")
start()
same("then it is", TranslationTable["1"], "one")

files["AppData/4K UI Scaling/language.txt"] = "arabic\r\n"	-- (no arabic.lua here)
start()
same("a choice without its file: the game's own", TranslationTable["1"], "one")
same("but it is still the choice", T4LanguageChosen(), "arabic")

files["AppData/4K UI Scaling/language.txt"] = "russian"
files["4K UI Scaling/language/russian.lua"] = "broken"
start()
same("a broken file: the game's own", TranslationTable["1"], "one")
same("and no tongue", g_T4Tongue, nil)

files["AppData/4K UI Scaling/language.txt"] = "klingon"
start()
same("a word that is none of them", T4LanguageChosen(), "game")
report("offline/lang")
