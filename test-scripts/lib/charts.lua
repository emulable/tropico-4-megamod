-- Reads every line of every almanac chart: opens each tab and each right-hand page, takes the rows that have a
-- graph and asks the game's own GetGraphVals for the yearly numbers the graph draws. Changes nothing.
--   local ok, charts = pdofile("ui4k-dev/test-scripts/lib/charts.lua")
--   local list, notes = charts(from_year)	-- waits, so never inside pcall
-- list: { page, row, kind, vals = { one number a year from from_year on } }; notes: pages that failed
local SKIP = { ShowAlmanacBasePage = true, ShowAlmanacPeopleNote = true }
return function(from)
	local list, notes, seen = {}, {}, {}
	ShowAlmanac() Sleep(1500)
	local almanac = rawget(_G, "dlgAlmanac")
	if not almanac then return list, { "the almanac did not open" } end
	local function clean(text)
		if type(text) == "function" then local ok, t = pcall(text) text = ok and t or "?" end
		local t = tostring(Translate(tostring(text or "?")) or "?")
		t = string.gsub(t, "<[^>]*>", "")
		return t
	end
	local function read(page, name)
		if type(page) ~= "table" then return end
		local data = rawget(page, "data")
		if type(data) ~= "table" then return end
		for i = 1, #data do
			for j = 1, #data[i] do
				local e = data[i][j]
				if type(e) == "table" and e.graph_params and e.graph_params.fn then
					local label = clean(e.text)
					if not seen[name .. label] then
						seen[name .. label] = true
						local ok, vals = pcall(GetGraphVals, e, 1)
						if ok and type(vals) == "table" then
							local cut = {}
							local first = InitialYear
							for k = 1, #vals do
								if first + k - 1 >= from then cut[#cut + 1] = type(vals[k]) == "number" and vals[k] or -999999 end
							end
							list[#list + 1] = { page = name, row = label, kind = tostring(e.graph_type), vals = cut, id = e.id }
						else notes[#notes + 1] = name .. "/" .. label .. ": " .. tostring(vals) end
					end
				end
			end
		end
	end
	for _, tab in ipairs{ "Overview", "People", "Economy", "Trade", "Politics", "Foreign", "Lists" } do
		almanac:SetTab(tab) Sleep(250)
		read(almanac.left_dlg, tab)
	end
	local names = {}
	for k, v in pairs(_G) do
		if type(k) == "string" and type(v) == "function" and string.find(k, "^ShowAlmanac.") and not SKIP[k] then names[#names + 1] = string.sub(k, 12) end
	end
	table.sort(names)
	almanac:SetTab("Overview")
	for _, name in ipairs(names) do
		local ok, err = pcall(almanac.SetRightPage, almanac, name, true)
		if not ok then notes[#notes + 1] = name .. ": " .. tostring(err)
		else Sleep(60) read(almanac.right_dlg, name) end
	end
	CloseAlmanac() Sleep(400)
	return list, notes
end
