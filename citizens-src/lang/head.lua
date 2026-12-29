-- Tropico 4 Megamod: the citizens' thoughts of t4citizens.lua in German, French, Spanish, Italian, Polish and
-- Korean.
--
-- This file only holds words. t4citizens.lua asks for the language the game is set to and takes that one; without this
-- file, or in a language that is not here, the game's own thoughts are used. In an English game it does nothing.
--
-- These are machine translations. No native speaker has read them yet. Corrections are very welcome: a line can be
-- changed or deleted here directly, as long as at least one stays in each pair of { }.
--   [o|a]    two endings: as a man says it, as a woman says it        {ago} and the like: filled in by the game
--   <g>      a mark for the game and never shown: g about work, money or marriage (not said by the young), m needs a
--            mother, p a father, s a school
-- (Built from citizens-src/lang in the project's repository. LANGUAGE names are the game's own, so Korean is "Koreana".)

local G = rawget(_G, "g_T4CITIZENS")
if type(G) ~= "table" then
	G = {}
	rawset(_G, "g_T4CITIZENS", G)
end
G.PACKS = {}

