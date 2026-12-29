-- The citizens' lines in the game's other languages (mod/t4citizens_lang.lua): is each language found, does everything a
-- person says come out whole, and does the file stay quiet where it has no lines?
TEST_PACK, TEST_PEOPLE, TEST_MONTHS = "mod/t4citizens_lang.lua", 24, 16
local PLAIN = { German = "Ohne Arbeit", French = "Sans travail", Spanish = "Sin trabajo", Italian = "Senza lavoro", Polish = "Bez pracy", Koreana = "일자리 없음" }
-- string.upper and string.lower as on a Windows set to Western Europe, where they also change single bytes above 127: that
-- must never happen to one byte of a longer letter
local up, down = string.upper, string.lower
function string.upper(s) return (string.gsub(up(s), "[\224-\254]", function(c) return string.char(string.byte(c, 1) - 32) end)) end
function string.lower(s) return (string.gsub(down(s), "[\192-\222]", function(c) return string.char(string.byte(c, 1) + 32) end)) end
local function letter_broken(line)	-- what is left when every whole letter is taken out
	line = string.gsub(line, "[\194-\223][\128-\191]", "")
	line = string.gsub(line, "[\224-\239][\128-\191][\128-\191]", "")
	return string.find(line, "[\128-\255]") and true or false
end
local function capital_missing(line)	-- a sentence that begins with a small letter
	local first = string.byte(line, 1)
	return first and first >= 97 and first <= 122
end
function TEST_RUN(people)
	local G = g_T4CITIZENS
	G.test_language = "English"
	dofile(TEST_PACK)	-- (once more: the months above were an English game, and that lets go of the other languages)
	local english = {}
	local function hear(each)
		for _, c in ipairs(people) do
			T4CitizenClick()
			for n = 1, 8 do each(c, tostring((c:GetThought(n)))) end
			for _, t in ipairs(T4CitizenTopics(c)) do
				local said, label = T4CitizenSay(c, t.key)
				for _, line in ipairs(said or {}) do each(c, line) end
				if label then each(c, label, true) end
			end
		end
	end
	hear(function(c, line) english[line] = true end)
	same("English: has the lines", T4CitizenLanguage("thoughts"), true)
	-- the player's own lines (ui4k.lua reads the files) take the place of a pack's, and keep the pack's hidden mark
	local first
	G.PACKS.German = G.PACKS.German()	-- (made here, to have a line of it to replace)
	local function find(t, seen)
		seen[t] = true
		for k, v in pairs(t) do
			if type(v) == "string" and string.find(v, "^<%l+>") then first = first or { list = t, i = k, mark = string.match(v, "^<%l+>") }
			elseif type(v) == "table" and not seen[v] then find(v, seen) end
		end
	end
	find(G.PACKS.German, {})
	same("own lines: found a line with a mark", first ~= nil, true)
	if first then
		local bare = string.sub(first.list[first.i], #first.mark + 1)
		rawset(_G, "T4OwnWords", function(lang, shown, english)
			if lang == "German" and english == bare then return "Meine eigene Zeile." end
		end)
		G.test_language = "German"
		T4CitizenLanguage("thoughts")
		same("own lines: in place, with the mark", first.list[first.i], first.mark .. "Meine eigene Zeile.")
		rawset(_G, "T4OwnWords", nil)
	end
	for _, lang in ipairs(TEST_LANGUAGES or { "German", "French", "Spanish" }) do	-- (tongues-rest.lua runs the others, side by side with this)
		G.test_language = lang
		same(lang .. ": has the lines", T4CitizenLanguage("thoughts"), true)
		same(lang .. ": has names", T4CitizenLanguage("names"), lang ~= "Koreana")
		local lines, broken, small, still, letter = 0, nil, nil, nil, nil
		hear(function(c, line, label)
			-- (what the game says itself, and a line T4CitizenSay lists as not fitting this person)
			if string.find(line, "the game's own", 1, true) or string.find(line, "[[", 1, true) or string.find(line, "[not said", 1, true) then return end
			lines = lines + 1
			if string.find(line, "[{}|<>]") or string.find(line, "[", 1, true) or string.find(" " .. line .. " ", "%Anil%A") then broken = broken or line end
			if letter_broken(line) then letter = letter or line end
			if not label and capital_missing(line) then small = small or line end
			if english[line] and string.find(line, " ", 1, true) then still = still or line end
		end)
		same(lang .. ": people speak", lines > 1000, true)
		same(lang .. ": nothing is left unfilled", broken, nil)
		same(lang .. ": every letter is whole", letter, nil)
		same(lang .. ": no sentence begins with a small letter", small, nil)
		same(lang .. ": nothing in English", still, nil)
		local jobless
		for _, c in ipairs(people) do
			local said, label = T4CitizenSay(c, "work")
			jobless = jobless or label
		end
		same(lang .. ": the label", jobless, PLAIN[lang])
	end
	for _, lang in ipairs{ "Russian", "Japanese" } do
		G.test_language = lang
		same(lang .. ": has no lines", T4CitizenLanguage("thoughts"), false)
		same(lang .. ": the game's own thought", (people[1]:GetThought(1)), "the game's own 1")
	end
	G.test_language = "English"
	local back
	hear(function(c, line) if string.find(line, "[\128-\255]") then back = back or line end end)
	same("English again: nothing left of the others", back, nil)
	same("no errors", tostring(G.errors) .. " " .. tostring(G.last_error), "0 nil")
	-- in a real game only its own language is kept
	G.test_language = nil
	function GetLanguage() return "German" end
	local packs = G.PACKS
	G.PACKS = {}	-- (as if the file had only just been read)
	for k, v in pairs(packs) do G.PACKS[k] = v end
	same("a German game", T4CitizenLanguage("thoughts"), true)
	local kept = 0
	for k in pairs(G.PACKS) do kept = kept + 1 end
	same("keeps one language", kept .. type(G.PACKS.German), "1table")
	report("offline/tongues")
end
dofile("offline/crowd.lua")
