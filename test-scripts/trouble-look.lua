-- Pictures of the almanac's charts in the troubled test city (test-scripts\trouble-city.lua made the file), several lines
-- to a chart, and the numbers of every chart line again after the load. Saves nothing. tools\savetest.sh
local function say(s) print("[UI4K] TEST: LOOK " .. s) FlushLogFile() end
-- tab, right-hand page, the rows whose lines are drawn on the left and on the right (their ids after "Part")
local VIEWS = {
	{ "People", "PeopleInNeed", {}, { 11, 12, 13, 14, 15, 16 } },
	{ "People", "PeopleInNeed", {}, { 21, 22, 23 }, "flows" },
	{ "People", "PeopleWhere", {}, { 11, 12, 13, 14, 21 } },
	{ "Overview", "OverviewHappiness", {}, "all" },
	{ "Economy", "EconomyUnemployment", {}, "all" },
	{ "Politics", "PoliticsTreatLevel", {}, "all" },
	{ "Economy", "EconomyTopImport", {}, "all" },
	{ "Overview", "OverviewTourists", { 21 }, { 11 } },
	{ "Politics", "PoliticsFactions", {}, "all" },
}
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4trouble.sav", say, 2) then return end
			PauseGame()
			local d = rawget(_G, "g_T4PeopleData")
			say("year " .. GetYear() .. ", people " .. UIPlayer:CountCitizens() .. ", the count came along " .. tostring(type(d) == "table" and d.month) .. ", helped in 12 months " .. T4PeopleLately("helped"))
			local mines = GetObjects{ classes = "MineImpl" }
			for i = 1, #mines do
				local ok, line = pcall(function() local b = mines[i] return b.class .. ": ore left " .. b:GetResourceAmount("AllResources") .. ", places " .. tostring(b.max_workers) .. ", workers " .. #(b.workers or {}) .. ", upkeep " .. tostring(b.upkeep) end)
				say("mine " .. tostring(line))
			end
			ShowAlmanac() Sleep(1500)
			local almanac = rawget(_G, "dlgAlmanac")
			local function draw(page, want)
				if not page then return 0 end
				local boxes, kind, n = rawget(page, "graph_boxes") or {}, nil, 0
				for i = 1, #boxes do
					local name = boxes[i][1]
					local id = string.sub(name, 9)
					local box, mark = rawget(page, name), rawget(page, "idimgTick" .. id)
					local on = want == "all"
					if not on then for _, w in ipairs(want) do if id == "Part" .. w then on = true end end end
					if on and kind and boxes[i][2] ~= kind then on = false end
					if on then kind, n = boxes[i][2], n + 1 end
					if box and mark and mark:GetVisible() ~= on then box:OnLButtonDown(false, "silent") end
				end
				return n
			end
			-- Every point the graph draws: the year it sits over (by the marks under the graph) and its height, against
			-- the number the row's own function gives for that year.
			local function points(page)
				local graph = page and rawget(page, "idGraph")
				if not graph or #(rawget(page, "values") or {}) == 0 then return "no graph" end
				local rows, rect = {}, graph.graph_rect
				for _, section in ipairs(page.data) do for _, e in ipairs(section) do if type(e) == "table" and e.id then rows[e.id] = e end end end
				local good, year_off, high_off, newest = 0, 0, 0, 0
				for k, line in ipairs(page.values) do
					local e = rows[line.id]
					for j, pt in ipairs(graph.values_pos[k] or {}) do
						local year = graph.x_min + (pt:x() - rect:minx()) / graph.x_element
						local want = year == GetYear() and e.value1 or year < GetYear() and (e.graph_params.fn(year, unpack(e.graph_params.type or {})) or 0) or false
						if pt:x() <= rect:maxx() then newest = Max(newest, year) end
						local starts = line.starts and InitialYear + line.starts - 1
						if not (starts and year < starts) then
							if not want then year_off = year_off + 1
							else
								local y = rect:maxy() - MulDivRound(want - graph.y_min, graph.y_element, graph.y_step)
								if abs(y - pt:y()) <= 1 then good = good + 1 else high_off = high_off + 1 end
							end
						end
					end
				end
				-- the number the game shows when the pointer rests on a point: tried on every point that no other is near
				local hints, wrong = 0, 0
				for k, line in ipairs(page.values) do
					for j, pt in ipairs(graph.values_pos[k] or {}) do
						local alone = pt:x() <= rect:maxx()
						for m, other in ipairs(graph.values_pos) do for n, o in ipairs(other) do if (m ~= k or n ~= j) and o:Dist2D(pt) <= 6 then alone = false end end end
						local year = graph.x_min + (pt:x() - rect:minx()) / graph.x_element
						if alone and not (line.starts and year < InitialYear + line.starts - 1) then
							hints = hints + 1
							local e = rows[line.id]
							local want = year == GetYear() and e.value1 or e.graph_params.fn(year, unpack(e.graph_params.type or {})) or 0
							if graph:FindValue(pt) ~= graph.y_prefix .. graph:ValuesNotation(want) .. graph.y_sufix then wrong = wrong + 1 end
						end
					end
				end
				return "years " .. graph.x_min .. " to " .. graph.x_max .. ", newest drawn " .. newest .. ", height " .. graph.y_min .. " to " .. graph.y_max .. " by " .. graph.y_step ..
					"; points right " .. good .. ", over a year that has no number " .. year_off .. ", at a wrong height for their year " .. high_off .. "; hints right " .. hints - wrong .. " of " .. hints
			end
			for i, v in ipairs(VIEWS) do
				almanac:SetTab(v[1]) Sleep(200)
				almanac:SetRightPage(v[2], true) Sleep(300)
				-- off first, or a line of another kind that is on would keep these out
				draw(almanac.left_dlg, {}) draw(almanac.right_dlg, {})
				local l, r = draw(almanac.left_dlg, v[3]), draw(almanac.right_dlg, v[4])
				Sleep(500)
				say("view " .. i .. " " .. v[2] .. ": lines drawn " .. l .. " left, " .. r .. " right; " .. points(almanac.left_dlg) .. " / " .. points(almanac.right_dlg))
				h.shot((v[5] or v[2]))
			end
			-- the same charts the way the untouched game draws them
			local G_UI = g_UI4K
			G_UI.fix_graph_years, G_UI.fit_graphs = false, false
			for i, v in ipairs(VIEWS) do
				if i == 1 or i == 3 or i == 8 then
					almanac:SetTab(v[1]) Sleep(200)
					almanac:SetRightPage(v[2], true) Sleep(300)
					draw(almanac.left_dlg, {}) draw(almanac.right_dlg, {})
					draw(almanac.left_dlg, v[3]) draw(almanac.right_dlg, v[4])
					Sleep(500)
					say("UNTOUCHED view " .. i .. " " .. v[2] .. ": " .. points(almanac.left_dlg) .. " / " .. points(almanac.right_dlg))
					h.shot("untouched_" .. v[2])
				end
			end
			G_UI.fix_graph_years, G_UI.fit_graphs = true, true
			for _, key in ipairs{ "helped", "back", "lost", "jobs", "bad", "good" } do
				local title, text = T4PeopleText(key)
				say("NOTE " .. tostring(title) .. ": " .. string.gsub(string.gsub(tostring(text), "<[^>]*>", ""), "\n", " / "))
			end
			CloseAlmanac() Sleep(400)
			say("mod errors " .. tostring(g_T4PEOPLE.errors) .. " " .. tostring(g_T4PEOPLE.last_error))
		end,
		function(h)
			local ok, log = pdofile("ui4k-dev/test-scripts/lib/chartlog.lua")
			log(1985, say)
			say("END")
		end,
	},
}
