-- What the citizens tests (test-scripts\citizens.lua in a new city, test-scripts\citizens-city.lua in a big saved one) have
-- in common: everybody on the island is asked for everything the panel would show, and the answers are checked
-- and counted. Returns a table of functions; `say` prints a line into the log.
return function(say)
	local L = {}
	local function plain(s) return tostring(s and string.gsub(s, "<[^>]*>", "")) end
	L.plain = plain
	local function bare(s)	-- a line without the "(Label) " in front
		return (string.gsub(plain(s), "^%b() ", ""))
	end
	local function sorted(t)
		local keys = {}
		for k in pairs(t) do keys[#keys + 1] = k end
		table.sort(keys)
		return keys
	end
	L.sorted = sorted

	function L.bank()
		local n = T4CitizenBank()
		say("bank: " .. n.ids .. " ids with " .. n.lines .. " lines; for the young " .. n.child_ids .. " ids with " .. n.child_lines ..
			"; for tourists " .. n.tourist_ids .. " with " .. n.tourist_lines .. "; " .. n.topics .. " topics with " .. n.topic_lines ..
			" lines; " .. n.clauses .. " clauses; wrong " .. #n.wrong)
		for i = 1, Min(#n.wrong, 12) do say("   WRONG IN THE BANK: " .. n.wrong[i]) end
		return n
	end

	-- every toddler line there is, to check that somebody under four says nothing else
	local function baby_lines(c)
		local set = {}
		for _, topic in ipairs{ "baby", "baby_hungry", "baby_sick", "baby_home" } do
			local list = T4CitizenSay(c, topic)
			for i = 1, #list do set[list[i]] = true end
		end
		return set
	end

	-- Everybody: all the lines, twice. Counts the bad ones (failed, empty, a "{word}" left in, a toddler saying
	-- something that is not a toddler's line, a child whose topic is a grown-up's), who is treated as what age,
	-- what is true of how many people and what is on how many minds, with one line shown for each topic.
	function L.everyone(list)
		local r = { asked = 0, shown = 0, differ = 0, bad = 0, same_twice = 0, minds = 0, bands = {}, chosen = {}, truths = {},
			example = {}, child_ids = {}, t0 = RealTime() }
		local function wrong(text)
			r.bad = r.bad + 1
			if r.bad <= 6 then say("BAD: " .. text) end
		end
		local babies
		for i = 1, #list do
			local c = list[i]
			r.asked = r.asked + 1
			local ok, ours, games = pcall(T4CitizenThoughts, c)
			if not ok then
				wrong("failed for a person: " .. tostring(ours))
			else
				local mind, topic, need, band = T4CitizenMind(c)
				r.bands[band] = (r.bands[band] or 0) + 1
				local base = 0
				if mind then
					base = 1
					r.minds = r.minds + 1
					r.chosen[topic] = (r.chosen[topic] or 0) + 1
					if not r.example[topic] or (string.find(mind, "%d") and not string.find(r.example[topic], "%d")) then r.example[topic] = plain(mind) end
					if ours[1] ~= mind then wrong("the first line is not the mind line: " .. tostring(ours[1]) .. " / " .. tostring(mind)) end
					local young = string.sub(topic, 1, 2) == "c_" or string.sub(topic, 1, 2) == "t_" or string.sub(topic, 1, 4) == "baby"
					-- thirteen and over, still a child: the grown people's lines about a place are theirs too, less
					-- the ones that need a job or a marriage
					local grown_ok = band == "teen" and not young
					if grown_ok then
						local lower = string.lower(mind)
						for _, word in ipairs({ " work", " job", "boss", "foreman", " pay", "wage", "wife", "husband", "married", "my child", " rum", "drink", "cantina", " rent", "landlord" }) do
							if string.find(lower, word, 1, true) then wrong("a teen says a grown person's line: " .. plain(mind)) end
						end
					elseif (band ~= "adult") ~= young then
						wrong("a " .. band .. " with the topic " .. topic .. ": " .. plain(mind))
					end
					if band == "toddler" and string.sub(topic, 1, 4) ~= "baby" then wrong("a toddler with the topic " .. topic) end
				end
				local truths = T4CitizenTopics(c)
				for j = 1, #truths do r.truths[truths[j].key] = (r.truths[truths[j].key] or 0) + 1 end
				if band == "toddler" then babies = babies or baby_lines(c) end
				for j = 1, #ours do
					r.shown = r.shown + 1
					local t = ours[j]
					if type(t) ~= "string" or t == "" or string.find(t, "{", 1, true) or string.find(t, "}", 1, true) then
						wrong("line: " .. tostring(t))
					elseif band == "toddler" and not babies[bare(t)] then
						wrong("a toddler says: " .. plain(t))
					end
					if games[j - base] and ours[j] ~= games[j - base] then r.differ = r.differ + 1 end
				end
				if band == "child" or band == "teen" then
					-- what the game logged for the young, and how many of those ids have lines of their own
					for j = 1, c.MaxThoughtsLog do
						local id = c.thoughts and c.thoughts[j]
						if id then
							local ways = T4CitizenWays(c, id)
							local key = id .. (#ways > 0 and "" or " (the game's own only)")
							r.child_ids[key] = (r.child_ids[key] or 0) + 1
						end
					end
				end
				local again = T4CitizenThoughts(c)
				local same = #again == #ours
				for j = 1, #ours do
					if again[j] ~= ours[j] then same = false end
				end
				if same then r.same_twice = r.same_twice + 1 end
			end
		end
		r.ms = RealTime() - r.t0
		local parts = {}
		for _, k in ipairs(sorted(r.bands)) do parts[#parts + 1] = k .. " " .. r.bands[k] end
		say("everyone asked: " .. r.asked .. " people (" .. table.concat(parts, ", ") .. "), " .. r.shown .. " lines, " .. r.differ ..
			" said differently from the game, " .. r.bad .. " bad; asked twice the same: " .. r.same_twice .. "; with a line on their mind: " .. r.minds)
		parts = {}
		for _, k in ipairs(sorted(r.truths)) do parts[#parts + 1] = k .. " " .. r.truths[k] .. "/" .. (r.chosen[k] or 0) end
		say("true of how many / on how many minds: " .. table.concat(parts, ", "))
		for _, k in ipairs(sorted(r.example)) do say("MIND " .. k .. ": " .. r.example[k]) end
		parts = {}
		for _, k in ipairs(sorted(r.child_ids)) do parts[#parts + 1] = k .. " " .. r.child_ids[k] end
		say("what the game logged for the young: " .. table.concat(parts, ", "))
		return r
	end

	-- One person clicked `times` times: what was on their mind each time.
	function L.clicks(c, times, title)
		local seen, order, needs = {}, {}, 0
		local _, _, need = T4CitizenMind(c)
		for i = 1, times do
			T4CitizenClick()
			local _, topic = T4CitizenMind(c)
			topic = tostring(topic)
			if not seen[topic] then seen[topic] = 0 order[#order + 1] = topic end
			seen[topic] = seen[topic] + 1
		end
		local parts = {}
		for i = 1, #order do parts[#parts + 1] = order[i] .. " " .. seen[order[i]] end
		say(title .. ": " .. plain(GetFullName(c)) .. ", " .. tostring(c.class) .. ", first need " .. tostring(need) .. "; clicked " .. times ..
			" times: " .. table.concat(parts, ", "))
		return seen
	end

	-- Of the people in one of the five needs, how often (over `times` clicks each) a need was what they spoke of.
	function L.need_share(list, times)
		local people, said, need_said, heavy_people, heavy_said, heavy_need = 0, 0, 0, 0, 0, 0
		local NEEDY = { home = true, work = true, food = true, care = true, safety = true, back = true, overwhelmed = true,
			c_home = true, c_food = true, c_care = true, c_safety = true, t_home = true, t_food = true, t_care = true,
			baby_home = true, baby_hungry = true, baby_sick = true }
		for i = 1, #list do
			local c = list[i]
			local _, _, need = T4CitizenMind(c)
			if need then
				local truths = T4CitizenTopics(c)
				local heavy = false
				for j = 1, #truths do
					if truths[j].key == "overwhelmed" then heavy = true end
				end
				people = people + 1
				if heavy then heavy_people = heavy_people + 1 end
				for k = 1, times do
					T4CitizenClick()
					local _, topic = T4CitizenMind(c)
					said = said + 1
					if NEEDY[topic or ""] then need_said = need_said + 1 end
					if heavy then
						heavy_said = heavy_said + 1
						if NEEDY[topic or ""] then heavy_need = heavy_need + 1 end
					end
				end
			end
		end
		say("people in a need: " .. people .. "; they spoke of a need " .. need_said .. " times in " .. said .. " (" ..
			(said > 0 and MulDivRound(need_said, 100, said) or 0) .. "%); of them in three needs or more: " .. heavy_people ..
			", who spoke of a need " .. heavy_need .. " times in " .. heavy_said .. " (" .. (heavy_said > 0 and MulDivRound(heavy_need, 100, heavy_said) or 0) .. "%)")
	end

	-- A person in full: what the panel shows, and everything true of them with its weight.
	function L.person(c, title)
		local ours, games = T4CitizenThoughts(c)
		local truths = T4CitizenTopics(c)
		local _, topic, need, band = T4CitizenMind(c)
		local parts = {}
		for j = 1, #truths do parts[#parts + 1] = truths[j].key .. " " .. tostring(truths[j].said) end
		local age = "?"
		pcall(function() age = tostring(c:Age()) end)
		say(title .. ": " .. plain(GetFullName(c)) .. ", " .. tostring(c.class) .. ", " .. band .. " of " .. age .. ", pay " .. tostring(c:GetSalary()))
		say("   true of them: " .. table.concat(parts, ", "))
		for j = 1, #ours do say("   ours " .. j .. ": " .. plain(ours[j])) end
		for j = 1, Min(#games, 2) do say("   game " .. j .. ": " .. plain(games[j])) end
	end

	-- "but" and "and" lines as this person would say them
	function L.pairs_of(c, kind, count)
		local list = T4CitizenSay(c, kind)
		local seen, out = {}, {}
		for i = 1, #list do
			if not seen[list[i]] and #out < count then seen[list[i]] = true out[#out + 1] = list[i] end
		end
		for i = 1, #out do say("   " .. kind .. ": " .. out[i]) end
		return #out
	end

	-- Names: `count` units named as arrivals from `origin`, by the game's own function with ours around it.
	function L.named(origin, count)
		local out, ours = {}, 0
		for i = 1, count do
			local u = { origin = origin, gender = i % 2 == 0 and "Male" or "Female", Random = function(self, n) return AsyncRand(n) end }
			local ok, err = pcall(NameUnit, u)
			if not ok then say("naming FAILED: " .. tostring(err)) return out, ours end
			local first, family = tostring(u.name), tostring(type(u.family_names) == "table" and u.family_names[1] or u.family_names)
			if string.sub(first, 1, 4) == "[[][" or string.sub(family, 1, 4) == "[[][" then ours = ours + 1 end
			out[#out + 1] = plain(GetFullName(u))
		end
		return out, ours
	end

	-- A person's Needs tab with the thoughts, as a picture.
	function L.panel(h, c, shot)
		local view = rawget(_G, "ViewObject")
		if view then pcall(view, c) end
		local ok, err = pcall(ShowInfoPanel, c, true)
		Sleep(1500)
		local panel = rawget(_G, "dlgInfoPanel")
		if panel then pcall(panel.SetTab, panel, "Needs") end
		Sleep(1500)
		say("panel " .. shot .. ": " .. tostring(ok) .. (ok and "" or (" " .. tostring(err))) .. "; " .. plain(GetFullName(c)) .. ", " .. tostring(c.class))
		h.shot(shot)
	end

	return L
end
