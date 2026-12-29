-- Which of the options that need written lines are offered in a game set to another language: the citizens' thoughts
-- and names where mod/t4citizens_lang.lua has them, the People in Need page in English only.
dofile("offline/rules-setup.lua")
local answers = {
	German = { "thoughts names", true, true }, Koreana = { "thoughts", true, false }, Russian = { "", false, false }, English = { "needpage thoughts names", true, true },
	["an older t4citizens.lua"] = { "" }, ["any_language"] = { "needpage thoughts names", true, true, any = true },
}
for lang, a in pairs(answers) do
	g_T4RULES = nil
	g_T4PEOPLE, g_T4CITIZENS = { people_page = true, any_language = a.any }, { thoughts = true, names = true, any_language = a.any }
	function GetLanguage() return (a.any or a[2] == nil) and "Russian" or lang end
	T4CitizenLanguage = a[2] ~= nil and function(what) if what == "names" then return a[3] end return a[2] end or nil
	OnMsg = setmetatable({}, { __newindex = function(_, name, f) if name == "Autorun" then last_autorun = f end end })
	dofile("mod/t4rules.lua")
	PrintedLines(last_autorun)
	local got = {}
	for _, r in ipairs(g_T4RULES.rules) do if r.english then got[#got + 1] = r.id end end
	same(lang, table.concat(got, " "), a[1])
	same(lang .. ": no errors", g_T4RULES.errors, 0)
end
report("offline/offered")
