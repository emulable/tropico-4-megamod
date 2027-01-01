-- Does the almanac's "Open Housing Family Slots" graph get the right numbers?
-- Every month the game stores one number for that graph. This script runs three game years at 32x and notes, each
-- month: the number the game handed over, the number that was stored, the open family slots and the homeless at
-- that moment. Year one runs with the mod's fix switched off (the game as shipped), the next two with it on.
-- So that the open slots really move, the one tenement of the starting city is given room for more families three
-- times (the game counts open slots from that number, and homeless families may move in).
-- The second step opens the Economy page with both graphs ticked and prints where each point of the two lines is
-- drawn against where its number says it belongs, with the mod's graph line fix off and on, and the worst miss
-- for every range the almanac's graphs use.
-- Run it also as housing-graph:noshim (no mod at all). Saves nothing.
local function say(s) print("[UI4K] TEST: HOUSING " .. s) FlushLogFile() end
local MONTHS_OFF, MONTHS_ON = 12, 25	-- the 25th month closes the third year, so the graph has its number
return {
	scenario = "game",
	steps = {
		function(h)
			local g = rawget(_G, "g_UI4K")
			local player = UIPlayer
			local function least(a, b) if a < b then return a end return b end	-- this Lua has no math library
			say("mod loaded " .. tostring(g ~= nil) .. "; fix switch " .. tostring(g and g.fix_housing_graph) ..
				"; UIPlayer class " .. tostring(player.class))
			-- homes on the map
			local homes, kinds, house = rawget(_G, "HomesList") or {}, {}, false
			for i = 1, #homes do
				kinds[homes[i].class] = (kinds[homes[i].class] or 0) + 1
				if not homes[i]:IsKindOf("Shack") and not house then house = homes[i] end
			end
			local list = {}
			for k, n in pairs(kinds) do list[#list + 1] = n .. " " .. k end
			table.sort(list)
			say("homes at the start: " .. (#list > 0 and table.concat(list, ", ") or "none") ..
				"; open family slots " .. GetFreeHousingRooms() .. ", homeless " .. GetHomelessCount() .. ", citizens " .. UIPlayer:CountCitizens())
			local function more_room(n)
				if not house then say("no home to enlarge") return end
				house.num_families = house.num_families + n
				say("room for " .. n .. " more families in the " .. house.class .. " (now " .. house.num_families .. ", " .. #house.tenants ..
					" living there): open family slots " .. GetFreeHousingRooms() .. ", homeless " .. GetHomelessCount())
			end

			-- note what goes in and what is stored, month by month
			local rows = {}
			local inner = player.AddHistory	-- the game's function, with the mod's fix around it when the mod is loaded
			rawset(player, "AddHistory", function(self, amount, building, kind, ...)
				if kind ~= "free_housing_rooms" then return inner(self, amount, building, kind, ...) end
				local tbl = self.balances.total.free_housing_rooms
				local before = tbl and tbl[1] or 0
				inner(self, amount, building, kind, ...)
				tbl = self.balances.total.free_housing_rooms
				rows[#rows + 1] = { year = GetYear(), handed = amount, stored = (tbl and tbl[1] or 0) - before,
					slots = GetFreeHousingRooms(), homeless = GetHomelessCount() }
			end)

			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local keep = GetTimeFactor()
			local function run(months, label)
				local target = #rows + months
				local r0 = RealTime()
				SetTimeFactor(32000)
				while #rows < target and RealTime() - r0 < 90000 do
					if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
					Sleep(100)
				end
				SetTimeFactor(keep)
				say(label .. ": " .. (#rows - (target - months)) .. " of " .. months .. " months recorded in " .. (RealTime() - r0) / 1000 .. " s")
			end

			if g then g.fix_housing_graph = false end
			more_room(8)
			run(MONTHS_OFF, "fix off")
			if g then g.fix_housing_graph = true end
			more_room(8)
			run(12, "fix on, first year")
			more_room(8)
			run(MONTHS_ON - 12, "fix on, second year")
			rawset(player, "AddHistory", nil)

			-- month by month
			local function series(from, to, key)
				local t = {}
				for i = from, least(to, #rows) do t[#t + 1] = tostring(rows[i][key]) end
				return table.concat(t, " ")
			end
			local function verdict(from, to)
				local as_homeless, as_slots, differ = 0, 0, 0
				for i = from, least(to, #rows) do
					local r = rows[i]
					if r.stored == r.homeless then as_homeless = as_homeless + 1 end
					if r.stored == r.slots then as_slots = as_slots + 1 end
					if r.slots ~= r.homeless then differ = differ + 1 end
				end
				return "stored = homeless in " .. as_homeless .. " months, stored = open slots in " .. as_slots ..
					" months, the two differed in " .. differ .. " months"
			end
			for _, part in ipairs{ { 1, MONTHS_OFF, "FIX OFF" }, { MONTHS_OFF + 1, MONTHS_OFF + MONTHS_ON, "FIX ON" } } do
				local a, b, name = part[1], part[2], part[3]
				say(name .. " handed over by the game: " .. series(a, b, "handed"))
				say(name .. " stored for the graph:    " .. series(a, b, "stored"))
				say(name .. " open family slots:       " .. series(a, b, "slots"))
				say(name .. " homeless:                " .. series(a, b, "homeless"))
				say(name .. " verdict: " .. verdict(a, b))
			end

			-- what the graph reads: one average per finished year
			local years = {}
			for i = 1, #rows do
				local r = rows[i]
				local y = years[r.year]
				if not y then y = { n = 0, slots = 0, homeless = 0 } years[r.year] = y end
				y.n, y.slots, y.homeless = y.n + 1, y.slots + r.slots, y.homeless + r.homeless
			end
			local ys = {}
			for y in pairs(years) do ys[#ys + 1] = y end
			table.sort(ys)
			for _, y in ipairs(ys) do
				local t = years[y]
				say("year " .. y .. " (" .. t.n .. " months noted, " .. (y < GetYear() and "finished" or "not finished") .. "): the slots graph reads " ..
					tostring(UIPlayer:GetAverageBalanceValue(y, "free_housing_rooms")) ..
					"; open slots averaged " .. t.slots / t.n .. ", homeless averaged " .. t.homeless / t.n ..
					"; the Homeless graph reads " .. tostring(UIPlayer:GetAverageBalanceValue(y, "homeless_count")))
			end
			say("now: year " .. GetYear() .. ", open family slots " .. GetFreeHousingRooms() .. ", homeless " .. GetHomelessCount() ..
				", citizens " .. UIPlayer:CountCitizens())
		end,
		function(h) -- the Economy page with the two graphs ticked
			ShowAlmanac() Sleep(2000)
			local almanac = rawget(_G, "dlgAlmanac")
			if not almanac then say("the almanac did not open") return end
			almanac:SetTab("Economy") Sleep(1500)
			local page = almanac.left_dlg
			local function tick(id, on)
				local box, mark = page and rawget(page, "idimgBox" .. id), page and rawget(page, "idimgTick" .. id)
				if not box or not mark then say("no graph box for " .. id) return end
				if mark:GetVisible() ~= on then box:OnLButtonDown(false, "silent") end
			end
			tick("Part11", false) tick("Part12", false) tick("Part13", false) tick("Part14", false)	-- the money graphs off
			tick("Part36", true) tick("Part37", true) Sleep(1200)

			-- where the points of the two lines are drawn, against where their numbers say they belong
			local g = rawget(_G, "g_UI4K")
			local graph = page and rawget(page, "idGraph")
			if not graph then say("no graph on the page") CloseAlmanac() return end
			local function off(a, b) if a > b then return a - b end return b - a end
			local function report(label)
				graph:CalcValuesPos()
				graph:Invalidate()
				local rect, values, pos = graph.graph_rect, graph:GetValues(), graph.values_pos
				say(label .. ": graph " .. rect:sizex() .. " x " .. rect:sizey() .. " pixels before scaling, numbers " .. graph.y_min .. " to " ..
					graph.y_max .. " in steps of " .. graph.y_step .. ", " .. graph.y_parts .. " bands of " .. graph.y_element .. " pixels")
				for i = 1, #values do
					local v, placed, right = {}, {}, {}
					for j = 1, #values[i] do
						v[#v + 1] = tostring(values[i][j])
						placed[#placed + 1] = pos[i] and pos[i][j] and tostring(rect:maxy() - pos[i][j]:y()) or "-"
						right[#right + 1] = tostring(MulDivRound(values[i][j] - graph.y_min, graph.y_element, graph.y_step))
					end
					say(label .. ": line " .. i .. " numbers " .. table.concat(v, " ") .. "; drawn at heights " .. table.concat(placed, " ") ..
						"; right heights " .. table.concat(right, " "))
				end
			end
			-- every range the almanac's graphs use (ControlSets/uiGraph.lua): the worst miss over 400 numbers across it
			local ranges = { {0,5,1}, {0,10,2}, {0,50,10}, {0,100,20}, {0,500,100}, {0,1000,200}, {0,5000,1000}, {0,10000,2000},
				{0,20000,5000}, {0,50000,10000}, {0,100000,20000}, {-1,5,1}, {-1,10,2}, {-40,40,20}, {-120,120,40}, {-400,400,200},
				{-1000,1000,500}, {-5000,5000,2500}, {-10000,10000,5000}, {-20000,20000,10000}, {-40000,40000,20000},
				{-50000,50000,25000}, {-100000,100000,50000} }
			local function sweep(label)
				local out = {}
				for _, r in ipairs(ranges) do
					graph:SetY(r[3], r[2], r[1])
					local worst, at, none = 0, false, 0
					for k = 0, 400 do
						local val = r[1] + MulDivRound(r[2] - r[1], k, 400)
						local y = graph:FindPoint(val)
						if y then
							local miss = off(graph.graph_rect:maxy() - y, MulDivRound(val - r[1], graph.y_element, r[3]))
							if miss > worst then worst, at = miss, val end
						else none = none + 1 end
					end
					out[#out + 1] = r[1] .. ".." .. r[2] .. ": " .. worst .. (at and " (at " .. at .. ")" or "") .. (none > 0 and " [" .. none .. " not placed]" or "")
				end
				graph:UpdateYRange()
				say(label .. ": worst miss in pixels of a band of " .. graph.y_element .. ", by range: " .. table.concat(out, "; "))
			end
			if g then
				g.fix_graph_lines = false
				report("GRAPH game's placing") sweep("GRAPH game's placing")
				report("GRAPH game's placing, again") Sleep(1200)
				h.shot("graph_lines_as_shipped")
				g.fix_graph_lines = true
				report("GRAPH with the fix") sweep("GRAPH with the fix")
				report("GRAPH with the fix, again") Sleep(1200)
				h.shot("graph_lines_fixed")
			else
				report("GRAPH no mod") sweep("GRAPH no mod")
				report("GRAPH no mod, again") Sleep(1200)
				h.shot("graph_lines_no_mod")
			end
			CloseAlmanac() Sleep(500)
		end,
	},
}
