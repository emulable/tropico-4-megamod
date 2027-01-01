-- The two almanac graph fixes in a big saved city with a long history (loads a save; saves nothing).
-- Run with tools/savetest.sh. Step 1 loads the city and notes what is stored for the housing graph over a few
-- months. Step 2 opens every tab of the almanac, ticks every graph the page has, one kind at a time, and counts
-- the points that are drawn off their height with the mod's graph line fix off and on. Step 3 only reads: one pass
-- over every citizen, to see what a monthly note per person would cost and what it would find.
local SAVE = "1463_2000"
local function say(s) print("[UI4K] TEST: CITY " .. s) FlushLogFile() end
local function off(a, b) if a > b then return a - b end return b - a end
return {
	scenario = "screens",
	steps = {
		function(h)
			rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
			local file = save_folder_path .. "/" .. SAVE .. ".sav"
			say("loading " .. file .. " (found: " .. tostring(io.exists(file)) .. ")")
			local t0 = RealTime()
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)	-- the load routine's last steps
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("almanac test")
					for k = 1, 5 do
						if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
					end
					SetActiveSpeedIdx(4, true)
					if IsPaused() then Resume() end
					local g0 = GameTime()
					Sleep(2000)
					up = GameTime() > g0
					say("loaded after " .. (RealTime() - t0) / 1000 .. " s; game clock moved " .. (GameTime() - g0) .. " ms in 2 s")
					break
				end
			end
			if not up then say("NOT RUNNING") return end
			local g = rawget(_G, "g_UI4K")
			local player = UIPlayer
			say("year " .. GetYear() .. ", first almanac year " .. tostring(GetFirstAlmanacYear()) .. ", citizens " .. player:CountCitizens() ..
				", open family slots " .. GetFreeHousingRooms() .. ", homeless " .. GetHomelessCount() ..
				"; switches: housing " .. tostring(g and g.fix_housing_graph) .. ", lines " .. tostring(g and g.fix_graph_lines))
			local rows = {}
			local inner = player.AddHistory
			rawset(player, "AddHistory", function(self, amount, building, kind, ...)
				if kind ~= "free_housing_rooms" then return inner(self, amount, building, kind, ...) end
				local tbl = self.balances.total.free_housing_rooms
				local before = tbl and tbl[1] or 0
				inner(self, amount, building, kind, ...)
				tbl = self.balances.total.free_housing_rooms
				rows[#rows + 1] = { handed = amount, stored = (tbl and tbl[1] or 0) - before, slots = GetFreeHousingRooms(), homeless = GetHomelessCount() }
			end)
			local keep = GetTimeFactor()
			local r0 = RealTime()
			SetTimeFactor(32000)
			while #rows < 3 and RealTime() - r0 < 50000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				Sleep(100)
			end
			SetTimeFactor(keep)
			rawset(player, "AddHistory", nil)
			for i = 1, #rows do
				local r = rows[i]
				say("month " .. i .. ": the game handed over " .. r.handed .. ", stored " .. r.stored .. "; open slots " .. r.slots .. ", homeless " .. r.homeless)
			end
			say(#rows .. " months recorded in " .. (RealTime() - r0) / 1000 .. " s at 32x")
		end,
		function(h)
			local g = rawget(_G, "g_UI4K")
			if not rawget(_G, "dlgInGameInterface") then say("no game: almanac step skipped") return end
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			if not almanac then say("the almanac did not open") return end
			local shots = 0
			for _, tab in ipairs{ "Economy", "People", "Overview", "Trade", "Politics", "Foreign", "Lists" } do
				almanac:SetTab(tab) Sleep(1200)
				local page = almanac.left_dlg
				local graph = page and rawget(page, "idGraph")
				local boxes = page and rawget(page, "graph_boxes") or {}
				local kinds, seen = {}, {}
				for i = 1, #boxes do
					local kind = tostring(boxes[i][2])
					if not seen[kind] then seen[kind] = true kinds[#kinds + 1] = kind end
				end
				say("tab " .. tab .. ": " .. #boxes .. " graph boxes, " .. #kinds .. " kinds" .. (graph and "" or ", no graph"))
				local function set(name, on)
					local box, mark = rawget(page, name), rawget(page, "idimgTick" .. string.sub(name, 9))
					if not box or not mark then return end
					if mark:GetVisible() ~= on then box:OnLButtonDown(false, "silent") end
				end
				local function report(label)
					graph:CalcValuesPos()
					graph:Invalidate()
					local rect, values, pos = graph.graph_rect, graph:GetValues(), graph.values_pos
					local points, wrong, worst, lines_bad, lo, hi = 0, 0, 0, 0, false, false
					for i = 1, #values do
						if not pos[i] or #pos[i] ~= #values[i] then lines_bad = lines_bad + 1
						else
							for j = 1, #values[i] do
								local v = values[i][j]
								if not lo or v < lo then lo = v end
								if not hi or v > hi then hi = v end
								local miss = off(rect:maxy() - pos[i][j]:y(), MulDivRound(v - graph.y_min, graph.y_element, graph.y_step))
								points = points + 1
								if miss > 0 then wrong = wrong + 1 end
								if miss > worst then worst = miss end
							end
						end
					end
					say(label .. ": " .. #values .. " lines, " .. points .. " points from " .. tostring(lo) .. " to " .. tostring(hi) .. " on a graph from " ..
						graph.y_min .. " to " .. graph.y_max .. " (bands of " .. graph.y_element .. " pixels for " .. graph.y_step .. "); off their height: " ..
						wrong .. ", worst miss " .. worst .. " pixels" .. (lines_bad > 0 and "; lines with points left out: " .. lines_bad or ""))
				end
				if graph and g then
					for _, kind in ipairs(kinds) do
						for i = 1, #boxes do set(boxes[i][1], false) end
						for i = 1, #boxes do if tostring(boxes[i][2]) == kind then set(boxes[i][1], true) end end
						Sleep(300)
						g.fix_graph_lines = false
						report(tab .. " / " .. kind .. ", game's placing")
						if tab == "Economy" and shots < 4 then Sleep(700) h.shot(kind .. "_as_shipped") shots = shots + 1 end
						g.fix_graph_lines = true
						report(tab .. " / " .. kind .. ", with the fix")
						if tab == "Economy" and shots < 4 then Sleep(700) h.shot(kind .. "_fixed") shots = shots + 1 end
					end
					for i = 1, #boxes do set(boxes[i][1], false) end
				end
				if tab ~= "Economy" then Sleep(500) h.shot("tab_" .. tab) end
			end
			CloseAlmanac() Sleep(500)
			say("almanac closed")
		end,
		function(h)
			if not rawget(_G, "dlgInGameInterface") then return end
			local list = UIPlayer:GetCitizens()
			local function sweep()
				local n = { shack = 0, nohome = 0, nowork = 0, child = 0, lowfood = 0, lowcare = 0, unsafe = 0, unsafe_shack = 0, safe = 0, between = 0 }
				for i = 1, #list do
					local c = list[i]
					local home = c.home
					local shack = home and home:IsKindOf("Shack")
					if not home then n.nohome = n.nohome + 1 elseif shack then n.shack = n.shack + 1 end
					if c.is_child then n.child = n.child + 1 elseif not c.workplace then n.nowork = n.nowork + 1 end
					local hp = c.happiness
					if type(hp) == "table" then
						if (hp.FoodQuality or 100) < 40 then n.lowfood = n.lowfood + 1 end
						if (hp.HealthCare or 100) < 40 then n.lowcare = n.lowcare + 1 end
					end
					if home then
						local s = GetAreaEffect("Safety", home:GetPos())
						if type(s) == "number" then
							if s < 40 then
								n.unsafe = n.unsafe + 1
								if shack then n.unsafe_shack = n.unsafe_shack + 1 end
							elseif s >= 60 then n.safe = n.safe + 1
							else n.between = n.between + 1 end
						end
					end
				end
				return n
			end
			local clock = rawget(_G, "GetPreciseTicks")
			local t0 = clock and clock() or RealTime()
			local n
			for k = 1, 20 do n = sweep() end
			local t1 = clock and clock() or RealTime()
			say("people: " .. #list .. " on the list, " .. n.child .. " children; living in shacks " .. n.shack .. ", with no home at all " .. n.nohome ..
				"; adults without a workplace " .. n.nowork .. " (the game's unemployed count " .. tostring(UIPlayer:CountCitizens("Unemployed")) ..
				"); food quality under 40: " .. n.lowfood .. "; health care under 40: " .. n.lowcare)
			say("people: home where safety is under 40: " .. n.unsafe .. " (" .. n.unsafe_shack .. " of them in shacks), 40 to 59: " .. n.between ..
				", 60 or more: " .. n.safe)
			say("people: 20 passes over everyone took " .. tostring(t1 - t0) .. " " .. (clock and "ticks of GetPreciseTicks" or "ms of RealTime (may not move inside one frame)"))
		end,
	},
}
