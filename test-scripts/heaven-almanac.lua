-- The almanac in three downloaded saves made in a Russian copy of the game: the plus and minus lines under Foreign
-- and Factions (stored in Russian by the save) have to be in this copy's language, and the People tab has to open on
-- People in Need the first time and where the player left it afterwards. Loads saves, saves nothing; run with
-- tools/savetest.sh.
local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
local function say(s) print("[UI4K] TEST: HEAVEN " .. s) FlushLogFile() end
local function pages()
	local t = {}
	for k, v in pairs(UIPlayer.ui_cache.last_almanac_pages or {}) do t[#t + 1] = tostring(k) .. "=" .. tostring(v) end
	table.sort(t)
	return table.concat(t, ", ")
end
local function rows(dlg)
	local t = {}
	for a = 0, 9 do for b = 1, 9 do
		local id = "idTextPart" .. a .. b
		local c = dlg and rawget(dlg, id)
		if c then t[#t + 1] = string.gsub(tostring(c:GetText()), "<[^>]*>", "") end
	end end
	return table.concat(t, " | ")
end
-- every stored line: how many, how many with letters outside plain English, and each different one once
local function lines()
	local n, foreign, seen, t = 0, 0, {}, {}
	for _, name in ipairs{ "g_TraitForeignRelationModifiers", "g_TraitFactionRespectModifiers", "g_PoliticEdicts" } do
		for _, list in pairs(rawget(_G, name) or {}) do
			for _, line in pairs(list) do
				n = n + 1
				local text = tostring(line.text)
				if string.find(text, "[\128-\255]") then foreign = foreign + 1 end
				if not seen[text] then seen[text] = true t[#t + 1] = tostring(line.id) .. " = " .. text end
			end
		end
	end
	table.sort(t)
	return n .. " stored lines, " .. foreign .. " with foreign letters: " .. table.concat(t, " | ")
end
local function open_people(a)
	a:SetTab("People") Sleep(600)
	return "'" .. tostring(a.right) .. "'"
end
return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4PEOPLE")
			for _, save in ipairs{ "Heaven Island 2", "Max", "1463_2000" } do
				if not load(save, say, 2) then return end
				say(save .. ": " .. lines())
				say(save .. ": tabs' last pages after the load: " .. pages())
				ShowAlmanac() Sleep(1500)
				local a = rawget(_G, "dlgAlmanac")
				if not a then say("the almanac did not open") return end
				say(save .. ": opens on tab '" .. tostring(a.left) .. "', right page '" .. tostring(a.right) .. "'")
				if save == "Heaven Island 2" then
					a:SetTab("Foreign") Sleep(500)
					a:SetRightPage("PoliticsRelations", false, "US") Sleep(700)
					h.shot("foreign_us")
					a:SetTab("Politics") Sleep(500)
					a:SetRightPage("PoliticsFactionDemands", false, "religious") Sleep(700)
					h.shot("faction_religious")
				end
				local first = open_people(a)
				if save == "Heaven Island 2" then h.shot("people_tab") end
				a:SetRightPage("OverviewHappiness") Sleep(400)
				a:SetTab("Economy") Sleep(400)
				local second = open_people(a)
				say(save .. ": People tab opens on " .. first .. "; after a look at Happiness and at another tab, on " .. second .. " (pages: " .. pages() .. ")")
				CloseAlmanac() Sleep(500)
			end
			-- a save made WITH the mod keeps the page the player left the tab on
			UIPlayer.ui_cache.last_almanac_pages.People = "OverviewHappiness"
			Msg("LoadGame") Sleep(300)
			say("a load that is not from an old save leaves the People page at '" .. tostring(UIPlayer.ui_cache.last_almanac_pages.People) .. "'")
			say("END errors " .. tostring(G and G.errors) .. ", small ones " .. tostring(G and G.soft_errors) .. ", last " .. tostring(G and G.last_error))
		end,
	},
}
