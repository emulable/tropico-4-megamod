-- More citizen thoughts and names (mod\t4citizens.lua). A new sandbox city runs eight months, then:
--   * the size of the bank, and anything wrong in it (an id the game does not know, a topic without lines);
--   * every person on the island asked for all the lines, twice (no line may fail, be empty or keep a "{word}";
--     a toddler says only toddler lines; a child's topic is a child's);
--   * what is true of how many people, and what is on how many minds, with a line for each;
--   * a sample of people in full, and people clicked twenty times over;
--   * names: units named as arrivals from Tropico, Jamaica, Haiti, Cuba and the US;
--   * switched off, the lines are the game's own; made to fail three times, the file stops and the game's own show;
--   * pictures of the Needs and Thoughts tab for a grown-up and for a child.
-- Saves nothing.
local function say(s) print("[UI4K] TEST: CITIZENS " .. s) FlushLogFile() end
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/citizenlook.lua")
if not ok then error("citizenlook.lua: " .. tostring(lib)) end
return {
	scenario = "game", ui_size = 675,
	steps = {
		function(h)
			local G = rawget(_G, "g_T4CITIZENS")
			if not G then say("the mod file is not loaded") return end
			local L = lib(say)
			L.bank()
			local added, wider = T4CitizenNames()
			say("names added to the game's Spanish lists " .. added .. ", names in the wider lists " .. wider)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local keep, m0, r0 = GetTimeFactor(), GameTime() / MonthLength, RealTime()
			SetTimeFactor(32000)
			while GameTime() / MonthLength - m0 < 8 and RealTime() - r0 < 60000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				Sleep(100)
			end
			SetTimeFactor(keep)
			local list = UIPlayer:GetCitizens()
			say("months played " .. (GameTime() / MonthLength - m0) .. ", citizens " .. #list)

			L.everyone(list)
			L.need_share(list, 10)

			-- a sample, in full
			local step = Max(1, #list / 6)
			local n = 0
			for i = 1, #list, step do
				n = n + 1
				L.person(list[i], "PERSON " .. n)
			end
			local young = 0
			for i = 1, #list do
				local c = list[i]
				if (c.is_child or c.is_toddler) and young < 4 then
					young = young + 1
					L.person(c, "YOUNG " .. young)
				end
			end
			for i = 1, #list, Max(1, #list / 4) do L.clicks(list[i], 20, "CLICKED") end
			local buts, ands = 0, 0
			for i = 1, #list do
				local c = list[i]
				if not c.is_child and not c.is_toddler then
					if buts < 2 and L.pairs_of(c, "but", 4) > 0 then buts = buts + 1 end
					if ands < 2 and L.pairs_of(c, "and", 4) > 0 then ands = ands + 1 end
				end
			end

			-- names
			for _, from in ipairs{ { "Tropico", 60 }, { "Jamaica", 8 }, { "Bahamas", 4 }, { "Haiti", 8 }, { "Cuba", 8 }, { "US", 4 } } do
				local names, ours = L.named(from[1], from[2])
				say("named as from " .. from[1] .. " (" .. ours .. " of " .. #names .. " with a name of ours): " .. table.concat(names, ", "))
			end

			-- the panel
			local grown, child
			for i = 1, #list do
				local c = list[i]
				local ours = T4CitizenThoughts(c)
				if not grown and not c.is_child and not c.is_toddler and #ours >= 6 then grown = c end
				if not child and c.is_child and #ours >= 3 then child = c end
			end
			if grown then L.panel(h, grown, "thoughts_panel") end
			if child then L.panel(h, child, "thoughts_panel_child") end

			-- switched off: the game's own
			G.thoughts = false
			local same = 0
			for i = 1, #list do
				local ours, games = T4CitizenThoughts(list[i])
				local eq = true
				for j = 1, #games do
					if ours[j] ~= games[j] then eq = false end
				end
				if eq then same = same + 1 end
			end
			G.thoughts = true
			say("switched off: " .. same .. " of " .. #list .. " people show the game's own lines")

			-- a game set to another language: the game's own, unless any_language is set
			local function ours_among()
				local n = 0
				for i = 1, #list do
					local ours, games = T4CitizenThoughts(list[i])
					for j = 1, #games do
						if ours[j] ~= games[j] then n = n + 1 break end
					end
				end
				return n
			end
			G.test_language = "German"
			local quiet = ours_among()
			local name1 = { T4CitizenRename(list[1], "Jamaica") }
			G.any_language = true
			local loud = ours_among()
			G.any_language, G.test_language = false, nil
			say("game language " .. tostring(GetLanguage()) .. "; as a German game: " .. quiet .. " of " .. #list ..
				" people with a line of ours, a Jamaican named " .. tostring(name1[1]) .. " " .. tostring(name1[2]) ..
				"; with any_language: " .. loud .. "; back in English: " .. ours_among())

			-- made to fail
			local e0 = G.errors
			G.test_fail = true
			local got = {}
			for i = 1, 4 do
				local c = list[i]
				local ok2, text = pcall(c.GetThought, c, 1)
				got[#got + 1] = tostring(ok2) .. (ok2 and type(text) == "string" and "+text" or "")
			end
			G.test_fail = nil
			say("made to fail: calls came back " .. table.concat(got, " ") .. "; errors " .. (G.errors - e0) .. ", stopped " .. tostring(G.stopped))
			local ours, games = T4CitizenThoughts(list[1])
			say("after three failures: " .. #ours .. " lines against the game's " .. #games .. ", first the same: " .. tostring(ours[1] == games[1]))
			G.errors, G.stopped = 0, false
			ours, games = T4CitizenThoughts(list[1])
			say("switched on again: " .. #ours .. " lines; errors " .. tostring(G.errors) .. ", last " .. tostring(G.last_error))
		end,
	},
}
