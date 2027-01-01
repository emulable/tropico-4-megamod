-- The almanac's People in Need page (mod\t4people.lua), in a new sandbox city. Saves nothing.
-- Step 1, the count: 26 months at 32x. Every month the mod's count is set against a count made here in the same
--   instant, against the game's own homeless and unemployed numbers, and against the bookkeeping rule that
--   people in need now = last month + newly in need + back in need - helped - died - left.
--   So that people get housed, the first real home is given room for 8 more families each year.
-- Step 2, the page: the People tab, the new row, the page on the right, every note's text (and whether it fits
--   its box), the graph, the almanac's back arrow, the switch that gives the game's own first page back.
-- Step 3, failing: the count and the page are made to fail on purpose; the game's own page has to appear, the
--   failures have to be counted, and after three the file has to stop until it is switched on again.
local function say(s) print("[UI4K] TEST: PEOPLE " .. s) FlushLogFile() end
local NEEDS = { "home", "work", "food", "care", "safety" }
local MONTHS = 26

-- the same reading of one person as the mod's, written a second time
local function count_here()
	local list = UIPlayer:GetCitizens()
	local now = { any = 0, people = #list, home = 0, work = 0, food = 0, care = 0, safety = 0 }
	for i = 1, #list do
		local c = list[i]
		local home, hp = c.home, c.happiness
		local s = {
			home = (not home) or home:IsKindOf("Shack") or false,
			work = c:IsKindOf("Unemployed") or false,
			food = type(hp) == "table" and type(hp.FoodQuality) == "number" and hp.FoodQuality < 40 or false,
			care = type(hp) == "table" and type(hp.HealthCare) == "number" and hp.HealthCare < 40 or false,
			safety = type(hp) == "table" and type(hp.CrimeSafety) == "number" and hp.CrimeSafety < 40 or false,
		}
		local any = false
		for _, k in ipairs(NEEDS) do
			if s[k] then now[k] = now[k] + 1 any = true end
		end
		if any then now.any = now.any + 1 end
	end
	return now
end
local function totals(d)	-- over all years: what came and went, for each need
	local t = {}
	for _, k in ipairs(NEEDS) do t[k] = 0 end
	for _, Y in pairs(d.years) do
		for _, k in ipairs(NEEDS) do
			t[k] = t[k] + (Y["new_" .. k] or 0) + (Y["back_" .. k] or 0) - (Y["helped_" .. k] or 0) - (Y["died_" .. k] or 0) - (Y["left_" .. k] or 0)
		end
		t.work = t.work - (Y.ended_work or 0)
	end
	return t
end
local function year_text(y, Y)
	local parts = {}
	for _, k in ipairs(NEEDS) do
		parts[#parts + 1] = k .. ": average " .. tostring(T4PeopleYear(y, k)) .. ", helped " .. tostring(Y["helped_" .. k]) .. ", new " .. tostring(Y["new_" .. k]) ..
			", back " .. tostring(Y["back_" .. k]) .. ", died " .. tostring(Y["died_" .. k]) .. ", left " .. tostring(Y["left_" .. k])
	end
	local into = {}
	for cls, n in pairs(Y.into or {}) do into[#into + 1] = n .. " " .. cls end
	table.sort(into)
	return y .. " (" .. tostring(Y.months) .. " months): in any need on average " .. tostring(T4PeopleYear(y, "any")) .. " of " .. tostring(T4PeopleYear(y, "people")) ..
		"; people helped " .. tostring(Y.helped) .. ", newly in need " .. tostring(Y.new) .. ", back " .. tostring(Y.back) .. ", died in need " .. tostring(Y.died) ..
		", left in need " .. tostring(Y.left) .. "; arrived " .. tostring(Y.arrived) .. ", gone " .. tostring(Y.gone) .. " (" .. tostring(Y.dead) .. " died) || " ..
		table.concat(parts, " | ") .. (#into > 0 and " || housed into: " .. table.concat(into, ", ") or "")
end
local function run_months(G, months, seconds)
	local keep, r0, n0 = GetTimeFactor(), RealTime(), G.notes
	SetTimeFactor(32000)
	while G.notes - n0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return G.notes - n0, (RealTime() - r0) / 1000
end

return {
	scenario = "game",
	steps = {
		function(h)	-- the count
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then say("the mod file is not loaded") return end
			local persist = rawget(_G, "PersistableGlobals")
			say("loaded; kept in saves " .. tostring(persist and persist.g_T4PeopleData) .. "; the table at the start: " .. type(rawget(_G, "g_T4PeopleData")) ..
				"; citizens " .. UIPlayer:CountCitizens() .. ", the game's homeless " .. GetHomelessCount() .. ", unemployed " .. tostring(UIPlayer:CountCitizens("Unemployed")))
			local house
			local homes = rawget(_G, "HomesList") or {}
			for i = 1, #homes do
				if not homes[i]:IsKindOf("Shack") then house = homes[i] break end
			end
			if house then house.num_families = house.num_families + 8 end
			-- The mod counts when the game says "new month"; the game's own monthly notes follow in the same instant.
			local player, year = UIPlayer, GetYear()
			local months, same, flow_ok, flow_bad, prev_now, prev_tot, worst = 0, 0, 0, 0, false, false, ""
			local inner = player.AddHistory
			rawset(player, "AddHistory", function(self, amount, building, kind, ...)
				local r = inner(self, amount, building, kind, ...)
				if kind == "homeless_count" then
					local ok, err = pcall(function()
						months = months + 1
						local d = rawget(_G, "g_T4PeopleData")
						if type(d) ~= "table" or type(d.now) ~= "table" then worst = "no count in month " .. months return end
						local here, match = count_here(), true
						for _, k in ipairs{ "any", "people", "home", "work", "food", "care", "safety" } do
							if here[k] ~= d.now[k] then match = false worst = "month " .. months .. ": " .. k .. " mod " .. tostring(d.now[k]) .. ", here " .. tostring(here[k]) end
						end
						if match then same = same + 1 end
						local tot = totals(d)
						if prev_now then
							local good = true
							for _, k in ipairs(NEEDS) do
								if d.now[k] - prev_now[k] ~= tot[k] - prev_tot[k] then
									good = false
									worst = "month " .. months .. ": " .. k .. " went " .. prev_now[k] .. " to " .. d.now[k] .. ", the books say " .. (tot[k] - prev_tot[k])
								end
							end
							if good then flow_ok = flow_ok + 1 else flow_bad = flow_bad + 1 end
						end
						prev_now, prev_tot = d.now, tot
						if months == 1 or months % 6 == 0 then
							say("month " .. months .. " (" .. GetYear() .. "): mod people without a home " .. d.now.home .. ", game's homeless (households) " .. GetHomelessCount() ..
								"; mod without work " .. d.now.work .. ", game " .. tostring(self:CountCitizens("Unemployed")) .. "; in any need " .. d.now.any .. " of " .. d.now.people)
						end
						if GetYear() ~= year then
							year = GetYear()
							if house then house.num_families = house.num_families + 8 end
						end
					end)
					if not ok then worst = "the check failed: " .. tostring(err) end
				end
				return r
			end)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local got, secs = run_months(G, MONTHS, 110)
			rawset(player, "AddHistory", nil)
			say(got .. " months counted by the mod in " .. secs .. " s (" .. months .. " seen here); the mod's count = the count made here in " .. same .. " of " .. months ..
				" months; the books balanced in " .. flow_ok .. " months and not in " .. flow_bad .. (worst ~= "" and "; last difference: " .. worst or ""))
			local d = rawget(_G, "g_T4PeopleData")
			if type(d) == "table" then
				local ys, records = {}, 0
				for y in pairs(d.years) do ys[#ys + 1] = y end
				table.sort(ys)
				for _, y in ipairs(ys) do say("YEAR " .. year_text(y, d.years[y])) end
				for _ in pairs(d.P) do records = records + 1 end
				say("people on record " .. records .. ", citizens " .. UIPlayer:CountCitizens() .. "; longest waits: home " .. tostring(d.longest.home) .. ", work " ..
					tostring(d.longest.work) .. ", food " .. tostring(d.longest.food) .. ", care " .. tostring(d.longest.care) .. ", safety " .. tostring(d.longest.safety))
			end
			say("errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error) .. ", stopped " .. tostring(G.stopped))
		end,
		function(h)	-- the page
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then return end
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			if not almanac then say("the almanac did not open") return end
			almanac:SetTab("People") Sleep(1200)
			local left, right = almanac.left_dlg, almanac.right_dlg
			local function text_of(page, id)
				local w = page and rawget(page, id)
				return w and tostring(w:GetText()) or "(none)"
			end
			say("People tab: right page '" .. tostring(almanac.right) .. "' (dialog " .. tostring(right and rawget(right, "id")) .. "); new row '" ..
				text_of(left, "idTextPart91") .. "' = " .. text_of(left, "idRow1Part91") .. "; last row of the game's own '" .. text_of(left, "idTextPart17") .. "'")
			local graph = right and rawget(right, "idGraph")
			say("right page title '" .. text_of(right, "idTitle") .. "'; graph box " .. tostring(graph and graph.box) .. "; page box " .. tostring(right and right.box))
			for _, id in ipairs{ "Part11", "Part12", "Part13", "Part14", "Part15", "Part16", "Part21", "Part22", "Part23", "Part31", "Part32" } do
				local w = right and rawget(right, "idText" .. id)
				say("  row " .. id .. ": '" .. text_of(right, "idText" .. id) .. "' = " .. text_of(right, "idRow1" .. id) .. "  box " .. tostring(w and w.box) ..
					"  graph box " .. tostring(right and rawget(right, "idimgBox" .. id) and true or false))
			end
			Sleep(800)
			h.shot("people_tab")
			-- every note: its words, and whether they fit the box the game gives a text page
			local shots = { home = true, care = true, good = true, bad = true, any = true }
			for _, pair in ipairs{ { "Part11", "any" }, { "Part12", "home" }, { "Part13", "work" }, { "Part14", "food" }, { "Part15", "care" }, { "Part16", "safety" },
				{ "Part21", "helped" }, { "Part22", "back" }, { "Part23", "lost" }, { "Part31", "good" }, { "Part32", "bad" } } do
				local id, key = pair[1], pair[2]
				local page = almanac.right_dlg
				local link = page and rawget(page, "idText" .. id)
				if not link or not link:HasMember("OnClick") then
					say("NOTE " .. key .. ": no link on row " .. id)
				else
					link:OnClick() Sleep(500)
					local note = almanac.right_dlg
					local body = note and rawget(note, "idTextPlain_text")
					local words = body and tostring(body:GetText()) or "(no text)"
					local fits = "?"
					if body then
						local ok, w, hh = pcall(body.MeasureText, body, words, 100, 100, 100, body.box:sizex())
						fits = ok and ("needs " .. tostring(hh) .. " of " .. body.box:sizey() .. " high") or ("not measured: " .. tostring(w))
					end
					say("NOTE " .. key .. ": right page '" .. tostring(almanac.right) .. "', title '" .. text_of(note, "idTitle") .. "', " .. #words .. " letters, " .. fits)
					say("NOTE " .. key .. " TEXT: " .. string.gsub(words, "<newline>", " / "))
					if shots[key] then Sleep(500) h.shot("note_" .. key) end
					almanac:SetRightPage("PeopleInNeed") Sleep(400)
				end
			end
			-- a page with room for less: the note has to come out shorter and fit
			G.note_room = 200
			local bad = almanac.right_dlg and rawget(almanac.right_dlg, "idTextPart32")
			if bad then
				bad:OnClick() Sleep(500)
				local body = almanac.right_dlg and rawget(almanac.right_dlg, "idTextPlain_text")
				if body then
					local words = tostring(body:GetText())
					local ok, w2, hh = pcall(body.MeasureText, body, words, 100, 100, 100, body.box:sizex())
					say("NOTE bad with room for 200: " .. #words .. " letters, needs " .. tostring(hh) .. " high; ends '" .. string.sub(words, -60) .. "'")
				end
			end
			G.note_room = nil
			almanac:SetRightPage("PeopleInNeed") Sleep(400)
			-- the arrows of the page: which picture, turned how far
			local arrows = {}
			local kids = almanac.right_dlg and rawget(almanac.right_dlg, "children") or {}
			for i = 1, #kids do
				local image = rawget(kids[i], "image")
				if type(image) == "string" and string.find(string.lower(image), "notebookarrows", 1, true) then
					arrows[#arrows + 1] = string.match(image, "arrows%.(%w+)") .. " turned " .. tostring(kids[i]:GetAngle())
				end
			end
			say("arrows on the page: " .. (#arrows > 0 and table.concat(arrows, "; ") or "none"))
			-- the graph: two more lines
			local page = almanac.right_dlg
			for _, id in ipairs{ "Part12", "Part21" } do
				local box, mark = page and rawget(page, "idimgBox" .. id), page and rawget(page, "idimgTick" .. id)
				if box and mark and not mark:GetVisible() then box:OnLButtonDown(false, "silent") end
			end
			local g = page and rawget(page, "idGraph")
			if g then
				local lines = {}
				for i, vals in ipairs(g:GetValues()) do
					local v = {}
					for j = 1, #vals do v[#v + 1] = tostring(vals[j]) end
					lines[#lines + 1] = "line " .. i .. ": " .. table.concat(v, " ")
				end
				say("graph: " .. table.concat(lines, "; "))
			end
			Sleep(1000)
			h.shot("people_graph")
			-- a note, then the almanac's back arrow, then forward again
			local link = page and rawget(page, "idTextPart32")
			if link then link:OnClick() Sleep(400) end
			local at = tostring(almanac.right)
			if almanac.idPrev:GetEnabled() then almanac.idPrev:OnButtonPressed() Sleep(400) end
			local back = tostring(almanac.right)
			if almanac.idNext:GetEnabled() then almanac.idNext:OnButtonPressed() Sleep(400) end
			say("arrows: on '" .. at .. "', back gives '" .. back .. "', forward gives '" .. tostring(almanac.right) .. "' titled '" .. text_of(almanac.right_dlg, "idTitle") .. "'")
			-- another tab and back; what the game would remember in a save
			almanac:SetTab("Economy") Sleep(600)
			local other = tostring(almanac.right)
			almanac:SetTab("People") Sleep(600)
			say("tabs: Economy shows '" .. other .. "', People again '" .. tostring(almanac.right) .. "'; remembered for the People tab: " ..
				tostring(UIPlayer.ui_cache.last_almanac_pages.People))
			-- the switch: the game's own first page
			G.first_on_people_tab = false
			almanac:SetTab("Overview") Sleep(400)
			almanac:SetTab("People") Sleep(600)
			say("first_on_people_tab off: People shows '" .. tostring(almanac.right) .. "' titled '" .. text_of(almanac.right_dlg, "idTitle") .. "'; the row is still there: " ..
				tostring(rawget(almanac.left_dlg, "idTextPart91") ~= nil))
			G.first_on_people_tab = true
			CloseAlmanac() Sleep(600)
			say("closed; remembered for the People tab: " .. tostring(UIPlayer.ui_cache.last_almanac_pages.People) .. "; errors " .. tostring(G.errors) ..
				", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error))
		end,
		function(h)	-- failing on purpose
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then return end
			local function open_on_overview()
				UIPlayer.ui_cache.last_almanac_pages.LastTab = "Overview"	-- so that opening does not visit the People tab
				ShowAlmanac() Sleep(2000)
				local almanac = rawget(_G, "dlgAlmanac")
				if not almanac then say("THE ALMANAC DID NOT OPEN") end
				return almanac
			end
			local function people_tab(almanac, label)
				almanac:SetTab("People") Sleep(800)
				local rd = almanac.right_dlg
				local title = rd and rawget(rd, "idTitle") and tostring(rd.idTitle:GetText()) or "(none)"
				say(label .. ": People tab right page '" .. tostring(almanac.right) .. "' (dialog " .. tostring(rd and rawget(rd, "id")) .. ", title '" .. title ..
					"'); our row there: " .. tostring(rawget(almanac.left_dlg, "idTextPart91") ~= nil) .. "; the game's rows there: " ..
					tostring(rawget(almanac.left_dlg, "idTextPart11") ~= nil) .. "; errors " .. tostring(G.errors) .. ", stopped " .. tostring(G.stopped))
			end
			local e0 = G.errors
			-- 1. a table that is not ours (another version, a damaged save): a new one is begun
			rawset(_G, "g_T4PeopleData", { v = 99, what = "not ours" })
			local got = run_months(G, 2, 20)
			local d = rawget(_G, "g_T4PeopleData")
			say("table that is not ours: " .. got .. " months counted afterwards; the table is ours again: " .. tostring(type(d) == "table" and d.v == 1) ..
				"; errors since " .. (G.errors - e0))
			-- 2. the count fails for one month, then works again
			local keep, n0 = G.poor_below, G.notes
			local keep_time, r0 = GetTimeFactor(), RealTime()
			G.poor_below = {}	-- comparing a number with this fails, in the mod file's own code only
			SetTimeFactor(32000)
			while G.errors == e0 and RealTime() - r0 < 15000 do Sleep(50) end
			G.poor_below = keep
			SetTimeFactor(keep_time)
			say("count made to fail: months counted meanwhile " .. (G.notes - n0) .. ", errors since " .. (G.errors - e0) .. ", last '" .. tostring(G.last_error) ..
				"', stopped " .. tostring(G.stopped))
			got = run_months(G, 3, 25)
			d = rawget(_G, "g_T4PeopleData")
			say("count put right: " .. got .. " months counted; errors since " .. (G.errors - e0) .. "; this year's months on record " ..
				tostring(type(d) == "table" and d.years[GetYear()] and d.years[GetYear()].months))
			-- 3. the page fails: the game's own pages have to be there; the third failure stops the file
			G.errors = 0
			G.poor_below = {}
			local almanac = open_on_overview()
			if almanac then
				people_tab(almanac, "page made to fail")
				h.shot("failed_page")
				almanac:SetTab("Overview") Sleep(400)
				people_tab(almanac, "failed a third time")
				CloseAlmanac() Sleep(500)
			end
			-- 4. put right: still stopped until it is switched on again
			G.poor_below = keep
			almanac = open_on_overview()
			if almanac then
				people_tab(almanac, "put right, still stopped")
				CloseAlmanac() Sleep(500)
			end
			G.stopped, G.errors = false, 0
			almanac = open_on_overview()
			if almanac then
				people_tab(almanac, "switched on again")
				h.shot("back_again")
				CloseAlmanac() Sleep(500)
			end
			-- 5. a game set to another language: the game's own almanac, nothing counted; any_language brings it back
			G.test_language = "German"
			local n1 = G.notes
			local quiet = run_months(G, 1, 6)
			almanac = open_on_overview()
			if almanac then
				people_tab(almanac, "as a German game (months counted " .. (G.notes - n1) .. ")")
				CloseAlmanac() Sleep(500)
			end
			G.any_language = true
			almanac = open_on_overview()
			if almanac then
				people_tab(almanac, "German with any_language")
				CloseAlmanac() Sleep(500)
			end
			G.any_language, G.test_language = false, nil
			say("game language " .. tostring(GetLanguage()))
			got = run_months(G, 2, 20)
			say("after all that: " .. got .. " months counted, errors " .. tostring(G.errors) .. ", stopped " .. tostring(G.stopped))
		end,
	},
}
