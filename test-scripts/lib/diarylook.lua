-- For the tests of the citizens' diary (mod\t4citizens.lua): a second record of the same events, kept by the test
-- itself in its own way, and counts of what the diary makes true of how many people.
return function(say)
	local L = {}
	local function plain(s) return tostring(s and string.gsub(s, "<[^>]*>", "")) end
	L.plain = plain
	local function sorted(t) local k = {} for x in pairs(t) do k[#k + 1] = x end table.sort(k) return k end

	-- the test's own record: the game's event log of each person (their last eight events) is read often, and what
	-- is new since the last look is counted
	local own, WATCH = {}, { ["am robbed"] = "robbed", ["fired"] = "fired", ["got married"] = "married", ["spouse death"] = "widowed", ["arrested"] = "arrested" }
	function L.watch(list)
		for i = 1, #list do
			local c = list[i]
			local o = own[c]
			if not o then
				o = { n = {}, idx = c.thoughts_index or 0, from = true }
				own[c] = o
			elseif c.thoughts and c.thoughts_index ~= o.idx then
				local max = c.MaxThoughtsLog
				local k = o.idx
				for step = 1, max do
					k = 1 + k % max
					local what = WATCH[c.thoughts[k] or false]
					if what then o.n[what] = (o.n[what] or 0) + 1 end
					if k == c.thoughts_index then break end
				end
				o.idx = c.thoughts_index
			end
		end
	end
	function L.cloned(old, new) if own[old] then own[new] = { n = own[old].n, idx = 0, from = true } own[old] = nil end end

	-- the diary against the test's record. A person who changes jobs starts a new log of eight, and two of the same
	-- event in a row are one line in the log, so the test's number can be a little lower, never higher.
	function L.compare(list)
		local same, less, more, first = {}, {}, {}, nil
		for i = 1, #list do
			local c = list[i]
			local p, o = T4CitizenPage(c), own[c]
			if p and o then
				for _, what in pairs(WATCH) do
					local a, b = p.n and p.n[what] or 0, o.n[what] or 0
					if a > 0 or b > 0 then
						local t = a == b and same or a > b and more or less
						t[what] = (t[what] or 0) + 1
						if a < b and not first then first = what .. ": diary " .. a .. ", the log " .. b .. ", " .. c.class end
					end
				end
			end
		end
		local parts = {}
		for _, what in ipairs(sorted(WATCH)) do
			local w = WATCH[what]
			parts[#parts + 1] = w .. " same " .. (same[w] or 0) .. ", diary has more " .. (more[w] or 0) .. ", DIARY HAS LESS " .. (less[w] or 0)
		end
		say("AGAINST THE GAME'S LOG: " .. table.concat(parts, "; ") .. (first and ("; first: " .. first) or ""))
	end

	-- what the diary makes true of how many, how often it is spoken of, and lines as people say them
	function L.census(list, clicks, examples)
		local true_of, said_of, lines, people, with_any, past_said, said = {}, {}, {}, 0, 0, 0, 0
		local bad = 0
		for i = 1, #list do
			local c = list[i]
			if not c.is_toddler then
				people = people + 1
				local any = false
				local topics = T4CitizenTopics(c)
				for j = 1, #topics do
					if topics[j].words then any = true true_of[topics[j].key] = (true_of[topics[j].key] or 0) + 1 end
				end
				if any then with_any = with_any + 1 end
				for k = 1, clicks do
					T4CitizenClick()
					local text, topic = T4CitizenMind(c)
					said = said + 1
					if not text or string.find(text, "{", 1, true) then bad = bad + 1 if bad <= 5 then say("BAD: " .. tostring(topic) .. ": " .. tostring(text)) end end
					if topic and (string.sub(topic, 1, 2) == "h_" or true_of[topic] and string.sub(topic, 1, 2) == "c_") then
						past_said = past_said + 1
						said_of[topic] = (said_of[topic] or 0) + 1
						local l = lines[topic] or {}
						lines[topic] = l
						if #l < (examples or 2) and text and not table.find(l, plain(text)) then l[#l + 1] = plain(text) end
					end
				end
			end
		end
		say("CENSUS: " .. people .. " people of four and over, " .. with_any .. " with something in the diary to speak of; " .. past_said .. " of " .. said ..
			" lines came from it (" .. (said > 0 and past_said * 100 / said or 0) .. "%); bad lines " .. bad)
		local parts = {}
		for _, k in ipairs(sorted(true_of)) do parts[#parts + 1] = k .. " " .. true_of[k] .. "/" .. (said_of[k] or 0) end
		say("TRUE OF / SAID: " .. table.concat(parts, ", "))
		for _, k in ipairs(sorted(lines)) do for i = 1, #lines[k] do say("LINE " .. k .. ": " .. lines[k][i]) end end
	end

	-- "again" lines in the panel, and how large the diary is
	function L.again(list)
		local n, shown, pages, entries = 0, 0, 0, 0
		for i = 1, #list do
			local c = list[i]
			local p = T4CitizenPage(c)
			if p then
				pages = pages + 1
				for _, v in pairs(p) do entries = entries + 1 if type(v) == "table" and not rawget(v, "class") then for _ in pairs(v) do entries = entries + 1 end end end
			end
			if p and p.a and next(p.a) and not c.is_child then
				local ours = T4CitizenThoughts(c)
				local text = table.concat(ours, " | ")
				if string.find(text, "gain", 1, true) or string.find(text, "in a row", 1, true) or string.find(text, "running", 1, true) then
					n = n + 1
					if shown < 6 then shown = shown + 1 say("PANEL: " .. plain(text)) end
				end
			end
		end
		say("panels with an 'again' line: about " .. n .. "; pages " .. pages .. ", entries " .. entries)
	end
	return L
end
