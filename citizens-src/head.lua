-- t4citizens.lua - part of "Tropico 4 Megamod"
--
-- More to read when a citizen is clicked, and more names for the people who arrive.
--
-- The settings are the lines that start with default( a little further down; they can be changed here.
-- The rest of this file is put together from parts (the folder citizens-src of the mod's repository: the lines
-- by subject, the rules that pick them, the name lists) by citizens-src/assemble.py, which also checks every
-- line. To change a line or a name for good, change the part and build again.
--
-- THOUGHTS. The game keeps, for every person, the last eight things that happened to them as short ids
-- ("going to work", "no food", "fired"; Classes/Units/Unit.lua, LogThought), and turns an id into words only
-- when the panel is drawn (Unit:GetThought, from its table EventToText in thoughts.lua: 196 ids, 456 texts,
-- and a person always gets the same text for the same id). This file stands in for GetThought:
--   * each id has more ways to be said (the bank below, next to the game's own texts), and a person no longer
--     says the same thing every time;
--   * the newest line is what is on the person's mind right now. Everything that is true of the person at
--     that moment goes into one list: the needs they are in, what they are unhappy and happy with, where they
--     are standing (in smoke, in a rough street, a few steps from El Presidente), what has happened to them
--     (fired, evicted, arrested, decorated), the laws in force, their pay, rent, family, age and character.
--     One of these is drawn by chance, heavier things more often, so a person with no home speaks of it
--     often and not always, and a person whose whole life is trouble speaks of little else. It is drawn again
--     with every click and every few months. When the people page (t4people.lua) is installed its count is
--     used too: how many months the person has waited, how many others are in the same need, whether they
--     were helped once and are back;
--   * two true things can be weighed in one line: a bad one against a good one ("..., but at least ...") or two
--     good ones ("... and ...");
--   * a person speaks for their age. A child under four says what a child under four says, whatever the game
--     logged; children and teenagers have lines of their own; the old have a few more topics.
-- Tourists get more ways to say what the game logs for them, and nothing else.
--   * people remember. A diary keeps, for every islander, what has happened to them since this file first saw the
--     island: how often they were robbed, fired or moved, how many times in a row there was no food, no doctor or
--     no way to enjoy an evening, how long they have been in one job, who has died and when, whether their years
--     are getting better or worse, who has worked beside them all that time. When a pattern shows, they speak of it.
-- The diary is one small table in the saved game. A save with it loads without this file, and a save without it
-- simply starts an empty one. Nothing here changes what people do.
--
-- NAMES. The game names its islanders from one list of Spanish first names and 62 family names. The lists get
-- more names from across the Spanish-speaking Caribbean and Latin America, and one new islander in five (and
-- every arrival from Jamaica, the Bahamas and Haiti) is named from the rest of the region: the English- and
-- French-speaking islands, the Indo-Caribbean families of Trinidad and Guyana, Brazil, the Dutch islands.
-- First and family name then come from the same list. People who are already on the island keep their names.
-- A name is stored on the person as the game stores a name the player types in, so it also loads without
-- this file.
--
-- QUOTES. A few more quotes for the loading screen, beside the game's own 228.
--
-- If something here fails, the game's own thought or name is used; after three failures the file switches
-- itself off until the game is started again.

g_T4CITIZENS = rawget(_G, "g_T4CITIZENS") or {}
local G = g_T4CITIZENS
local function default(k, v) if G[k] == nil then G[k] = v end end
default("thoughts", true)		-- false: the game's own thoughts
default("on_my_mind", true)		-- false: no line about how the person is doing right now
default("mind_months", 3)		-- what is on a person's mind is drawn again after this many months (and at every click)
default("diary", true)			-- false: people do not remember (nothing is kept in the saved game)
default("tourists", true)		-- false: the game's own thoughts for tourists
default("names", true)			-- false: the game's own name lists (new arrivals only; nobody is renamed)
default("quotes", true)			-- false: only the game's own quotes on the loading screen
default("wider_caribbean", 5)	-- one new islander in this many is named from the wider Caribbean lists (0: none)
default("any_language", false)	-- true: use the English lines in a game set to a language that has none of its own here
default("errors", 0)			-- times something here failed (the game's own thought or name was used); last_error says how
default("stopped", false)		-- true after three failures: the game's own thoughts and names until the next start

G.inner = G.inner or setmetatable({}, { __mode = "k" })	-- our stand-in function -> the game's function it wraps

local function fail(err)
	G.errors, G.last_error = (G.errors or 0) + 1, tostring(err)
	if G.errors <= 3 then print("[T4CITIZENS] failed, the game's own is used: " .. tostring(err)) end
	if G.errors >= 3 and not G.stopped then
		G.stopped = true
		print("[T4CITIZENS] three failures: the game's own thoughts and names until the game is started again")
	end
end

-- What is written here is in English. t4citizens_lang.lua, beside this file, holds the same lines in German, French,
-- Spanish, Italian, Polish and Korean (g_T4CITIZENS.PACKS); in a game set to one of these, its lines take the place
-- of the ones here. In any other language this file stays quiet (the game's own thoughts and names are used), so that
-- nothing on the screen changes language half way; any_language = true switches the English lines on all the same. The
-- engine tells the language (GetLanguage: "English", "German", ...); when it does not answer, the file goes on as in
-- an English game.
local take_words	-- set below, where the lines are: puts a language's lines in place, and says whether it could
local spoken, spoken_with	-- the answer for this game, and the packs it was given with; nil until asked
local function speaks()
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		if spoken ~= nil and spoken_with == G.PACKS then return spoken end
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	local yes = take_words(type(lang) == "string" and lang or "English")
	if G.test_language == nil then
		spoken, spoken_with = yes, G.PACKS
		for other in pairs(type(G.PACKS) == "table" and G.PACKS or {}) do	-- the rest is not needed and only takes up memory
			if other ~= lang then G.PACKS[other] = nil end
		end
	end
	return yes
end
