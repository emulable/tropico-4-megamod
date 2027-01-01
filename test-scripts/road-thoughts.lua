-- Time on the road (mod\\t4citizens.lua) in a grown, jammed city: the mod's own count against a count from outside,
-- what people in cars say, and a driver clicked. Loads "Heaven Island 2", saves nothing; run with tools/savetest.sh.
local function say(s) print("[UI4K] TEST: ROAD " .. s) FlushLogFile() end
local road, grown = 0, 0
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			local ok, load_city = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load_city("Heaven Island 2", say, 4) then return end
			-- to the start of a month, then the first one of the diary, then five whole months
			while GameTime() % MonthLength > 3000 do Sleep(20) end
			local from
			for i = 1, 60 do
				local g = GameTime()
				while GameTime() - g < MonthLength / 10 do Sleep(20) end
				if i == 10 then from = GameTime() road, grown = 0, 0 end
				local list = UIPlayer:GetCitizens()
				for k = 1, #list do
					local c = list[k]
					if not c.is_child and not c.is_toddler then grown = grown + 1 if IsValid(c.car) then road = road + 1 end end
				end
			end
			local D = select(2, T4CitizenPage(UIPlayer:GetCitizens()[1]))
			local t = {}
			for i, v in ipairs(D.road or {}) do t[i] = tostring(v / 10) end
			say("the mod's count, month by month, in a thousand: " .. table.concat(t, " ") .. "; counted from outside " .. road * 1000 / Max(grown, 1) .. "; errors " .. g_T4CITIZENS.errors)
		end,
		function(h)
			local n, long, metro, shown = { road_now = 0, road_driving = 0, h_road = 0, h_road_more = 0, h_road_less = 0, c_road = 0, metro = 0, n_road = 0, h_road_job = 0 }, 0, 0, 0
			local ways = {}
			local list = UIPlayer:GetCitizens()
			local kinds, said = {}, {}
			for k = 1, #list do
				local topics, st = T4CitizenTopics(list[k])
				for _, t in ipairs(topics) do if n[t.key] then n[t.key] = n[t.key] + 1 end end
				for _, b in ipairs(st.bad) do if b == "n_road" then n.n_road = n.n_road + 1 end end
				local text, topic = T4CitizenMind(list[k])
				if n[topic or false] then ways[text] = (ways[text] or 0) + 1 said[topic] = (said[topic] or 0) + 1 kinds[topic] = kinds[topic] or {} if #kinds[topic] < 6 then table.insert(kinds[topic], text) end end
			end
			local t = {}
			for k, v in pairs(n) do t[#t + 1] = k .. " " .. v .. " (said " .. (said[k] or 0) .. ")" end
			table.sort(t)
			say("of " .. #list .. " people it is true of: " .. table.concat(t, ", "))
			local most, which, different = 0, "", 0
			for text, k in pairs(ways) do different = different + 1 if k > most then most, which = k, text end end
			say(different .. " different lines; the one said most often, " .. most .. " times: " .. which)
			for k, v in pairs(kinds) do for i = 1, #v do say(k .. ": " .. tostring(v[i])) end end
			-- a click on a car that stands in traffic
			for k = 1, #list do
				local c = list[k]
				if IsValid(c.car) and c.car.speed == 0 and c.car:GetPos() ~= InvalidPos() and not c.is_child then
					ViewObject(c.car, 0)
					Sleep(600)
					Select(c.car, true) Sleep(900)
					for i = 1, 6 do T4CitizenClick() local a, b = T4CitizenMind(c) say("driver, click " .. i .. " [" .. tostring(b) .. "]: " .. tostring(a)) end
					h.shot("driver")
					break
				end
			end
			say("END errors " .. g_T4CITIZENS.errors .. " " .. tostring(g_T4CITIZENS.last_error))
		end,
	},
}
