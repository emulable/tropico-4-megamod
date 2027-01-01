-- The later rows of the People in Need file (mod\t4people.lua): jobs created and lost, help that lasted a year,
-- where people live. A new sandbox city, 30 months at 32x, saves nothing. Every month:
--   jobs: created minus lost has to equal the change in the game's own number of jobs (GetJobsCount);
--   help: this script writes down who was in need in every month and works out from that list, at the end, how many
--         helps lasted twelve months and how many did not; the mod's two totals have to be the same;
--   areas: the three areas and "nowhere" have to add up to everyone.
-- One workplace gets two more places in the third month and loses them in the fifth; one is taken away in the ninth.
local function say(s) print("[UI4K] TEST: MARKERS " .. s) FlushLogFile() end
local NEEDS = { "home", "work", "food", "care", "safety" }
local function need(c, k)
	local hp = c.happiness
	if k == "home" then return (not c.home) or c.home:IsKindOf("Shack") or false end
	if k == "work" then return c:IsKindOf("Unemployed") or false end
	local v = hp and hp[k == "food" and "FoodQuality" or k == "care" and "HealthCare" or "CrimeSafety"]
	return type(v) == "number" and v < 40 or false
end
local function total(key)
	local n = 0
	for _, Y in pairs(g_T4PeopleData.years) do n = n + (Y[key] or 0) end
	return n
end
local function words(key)
	local title, text = T4PeopleText(key)
	return tostring(title) .. ": " .. tostring(text and string.gsub(text, "<newline>", " / "))
end
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then say("the mod file is not loaded") return end
			PopupNotificationsSuspend("t4test")
			local homes = rawget(_G, "HomesList") or {}
			for i = 1, #homes do
				if not homes[i]:IsKindOf("Shack") then homes[i].num_families = homes[i].num_families + 12 break end
			end
			local hist, month, jobs, jobs_ok, jobs_bad, areas_ok, areas_bad, worst = {}, 0, false, 0, 0, 0, 0, ""
			local net = 0
			local player = UIPlayer
			local inner = player.AddHistory
			rawset(player, "AddHistory", function(self, amount, building, kind, ...)
				local r = inner(self, amount, building, kind, ...)
				if kind == "homeless_count" then
					local ok, err = pcall(function()
						month = month + 1
						-- who is in need this month (a person who changed job is a new object: the list moves along)
						local moved = {}
						for c in pairs(hist) do
							local to = rawget(c, "cloned_in")
							while to and rawget(to, "cloned_in") do to = rawget(to, "cloned_in") end
							if to then moved[c] = to end
						end
						for c, to in pairs(moved) do hist[to] = hist[c] hist[c] = nil end
						local list = self:GetCitizens()
						for i = 1, #list do
							local c = list[i]
							local p = hist[c]
							if not p then p = { first = month } for _, k in ipairs(NEEDS) do p[k] = {} end hist[c] = p end
							p.last = month
							for _, k in ipairs(NEEDS) do p[k][month] = need(c, k) end
						end
						local now, made = GetJobsCount(), total("jobs_made") - total("jobs_cut")
						if jobs then
							if now - jobs == made - net then jobs_ok = jobs_ok + 1
							else jobs_bad = jobs_bad + 1 worst = "month " .. month .. ": the game's jobs went " .. jobs .. " to " .. now .. ", the mod says " .. (made - net) end
						end
						jobs, net = now, made
						local Y = g_T4PeopleData.years[GetYear()]
						local sum = Y.live_crime + Y.live_middle + Y.live_safe + Y.live_nowhere
						if sum == Y.sum_people and Y.months_live == Y.months then areas_ok = areas_ok + 1 else areas_bad = areas_bad + 1 end
					end)
					if not ok then worst = "the check failed: " .. tostring(err) end
				end
				return r
			end)
			local w, gone
			for i = 1, #WorkplaceList do
				local o = WorkplaceList[i]
				if not o:IsKindOf("Palace") and not o:IsKindOf("MinistryImpl") and o.max_workers > 0 then
					if not w then w = o elseif not gone then gone = o end
				end
			end
			local places, did = w.max_workers, 0
			local keep, r0, n0 = GetTimeFactor(), RealTime(), G.notes
			SetTimeFactor(32000)
			while G.notes - n0 < 30 and RealTime() - r0 < 70000 do
				if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
				local m = G.notes - n0
				if m >= 2 and did == 0 then w:SetMaxWorkers(places + 2) did = 1
				elseif m >= 4 and did == 1 then w:SetMaxWorkers(places) did = 2
				elseif m >= 8 and did == 2 then say("taken away: " .. gone.class .. " with " .. gone.max_workers .. " places") DoneObject(gone) did = 3
				elseif m >= 26 and did == 3 then w:SetMaxWorkers(places + 3) did = 4
				elseif m >= 28 and did == 4 then w:SetMaxWorkers(places + 1) did = 5 end
				Sleep(100)
			end
			SetTimeFactor(keep)
			rawset(player, "AddHistory", nil)
			say(month .. " months in " .. (RealTime() - r0) / 1000 .. " s. JOBS (" .. w.class .. " +2, then -2; " .. gone.class .. " taken away): agree with the game's own number in " ..
				jobs_ok .. " months, not in " .. jobs_bad .. "; created " .. total("jobs_made") .. ", lost " .. total("jobs_cut") .. (worst ~= "" and "; last difference: " .. worst or ""))
			say("AREAS add up in " .. areas_ok .. " months, not in " .. areas_bad)
			-- the helps, worked out from the list
			local held, broke, open = 0, 0, 0
			for c, p in pairs(hist) do
				for _, k in ipairs(NEEDS) do
					for m = p.first + 1, p.last do
						if p[k][m - 1] == true and p[k][m] == false then
							local back
							for j = m + 1, Min(m + 11, p.last) do if p[k][j] then back = j break end end
							if back then broke = broke + 1 elseif p.last - m >= 12 then
								-- twelve months later still not in need: it lasted; in need again in just that month: neither
								if p[k][m + 12] == false then held = held + 1 end
							else open = open + 1 end
						end
					end
				end
			end
			say("HELP worked out here from people still on the island: lasted " .. held .. ", did not " .. broke .. ", not known yet " .. open ..
				"; the mod: lasted " .. total("held") .. ", did not " .. total("broke") .. " (the mod's include people who died or left since)")
			for _, key in ipairs{ "jobs", "lasted", "back", "where", "crime", "middle", "safe", "polluted", "work", "home", "good", "bad" } do say("NOTE " .. words(key)) end
			say("errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error))
		end,
		function(h)	-- the pages
			local G = rawget(_G, "g_T4PEOPLE")
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			local function rows(page, ids)
				local t = {}
				for _, id in ipairs(ids) do
					local a, b = page and rawget(page, "idText" .. id), page and rawget(page, "idRow1" .. id)
					t[#t + 1] = (a and tostring(a:GetText()) or "(none)") .. " = " .. (b and tostring(b:GetText()) or "-") .. " [bottom " .. (a and a.box:maxy() or "?") .. "]"
				end
				local g = page and rawget(page, "idGraph")
				return table.concat(t, " | ") .. "; graph top " .. tostring(g and g.box:miny())
			end
			almanac:SetTab("People") Sleep(1000)
			say("PAGE need: " .. rows(almanac.right_dlg, { "Part23", "Part31", "Part32", "Part33", "Part34" }))
			h.shot("page_need")
			almanac.right_dlg.idTextPart33:OnClick() Sleep(600)
			say("PAGE where ('" .. tostring(almanac.right) .. "'): " .. rows(almanac.right_dlg, { "Part11", "Part12", "Part13", "Part14", "Part21", "Part31", "Part32" }))
			h.shot("page_where")
			almanac.right_dlg.idTextPart31:OnClick() Sleep(600)
			h.shot("note_where")
			almanac:SetRightPage("PeopleWhere") Sleep(400)
			almanac.right_dlg.idTextPart13:OnClick() Sleep(600)
			h.shot("note_safe")
			almanac:SetTab("Economy") Sleep(800)
			almanac:SetRightPage("EconomyUnemployment") Sleep(600)
			say("PAGE unemployment: " .. rows(almanac.right_dlg, { "Part11", "Part12", "Part91", "Part92", "Part93" }))
			for _, id in ipairs{ "Part91", "Part92" } do almanac.right_dlg["idimgBox" .. id]:OnLButtonDown(false, "silent") end
			Sleep(400)
			h.shot("page_jobs")
			almanac.right_dlg.idTextPart91:OnClick() Sleep(600)
			say("a click on the first jobs row shows '" .. tostring(almanac.right) .. "' titled '" .. tostring(almanac.right_dlg.idTitle:GetText()) .. "'")
			h.shot("note_jobs")
			almanac:SetTab("People") Sleep(500)
			say("remembered pages: Economy " .. tostring(UIPlayer.ui_cache.last_almanac_pages.Economy) .. ", People " .. tostring(UIPlayer.ui_cache.last_almanac_pages.People))
			CloseAlmanac() Sleep(400)
			say("END errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error) .. ", stopped " .. tostring(G.stopped))
		end,
	},
}
