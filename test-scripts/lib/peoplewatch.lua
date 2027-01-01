-- A read-only trial of following people month to month (nothing in the game or the mod is changed; nothing is saved).
-- Once a month every citizen is looked at: without a home (none, or a shack), without work, poor food, poor health
-- care, unsafe. Comparing a person with the month before gives: helped (was in need, is not), newly in need, back in
-- need (helped earlier, in need again), and gone while in need (died, or left the island). One line per year.
--   opts.save          a saved city (file name without .sav; run through tools/savetest.sh); none = a new sandbox city
--   opts.real_seconds  how long to run at 32x;  opts.months  or: how many months
--   opts.enlarge       sandbox only: at the start of each year the first real home gets room for this many more families
return function(opts)
	local function say(s) print("[UI4K] TEST: TRACK " .. s) FlushLogFile() end
	local NEEDS = { "home", "work", "food", "care", "safety" }
	local function in_need(c)
		local home, hp = c.home, c.happiness
		local t = type(hp) == "table"
		return {
			home = (not home) or home:IsKindOf("Shack") or false,
			work = c:IsKindOf("Unemployed") or false,
			food = t and type(hp.FoodQuality) == "number" and hp.FoodQuality < 40 or false,
			care = t and type(hp.HealthCare) == "number" and hp.HealthCare < 40 or false,
			safety = t and type(hp.CrimeSafety) == "number" and hp.CrimeSafety < 40 or false,
		}
	end
	local function tally()
		local t = { into = {}, any_months = 0, gone = 0, died = 0, arrived = 0, moved = 0 }
		for _, k in ipairs(NEEDS) do t[k] = { helped = 0, new = 0, back = 0, died = 0, left = 0, months = 0 } end
		return t
	end
	local P, Y, T, month = {}, tally(), tally(), 0
	local last = { now = {}, longest = {}, people = 0 }
	local function add(k, field, n) Y[k][field] = Y[k][field] + (n or 1) T[k][field] = T[k][field] + (n or 1) end
	local function note()
		month = month + 1
		-- A person who changes job becomes a NEW object: the game copies the citizen into the new class, leaves
		-- old.cloned_in = new and deletes the old one (Classes/Needs.lua, Msg "CitizenCloned"). The record moves
		-- along, or a job change would count as one person leaving and another arriving. (Added after the first
		-- run, 2026-12-25, which counted exactly that; not run since.)
		local moved = {}
		for c in pairs(P) do
			local to, hops = rawget(c, "cloned_in"), 0
			while to and rawget(to, "cloned_in") and hops < 20 do to, hops = rawget(to, "cloned_in"), hops + 1 end
			if to then moved[c] = to end
		end
		for c, to in pairs(moved) do
			if not P[to] then P[to] = P[c] end
			P[c] = nil
			Y.moved = Y.moved + 1 T.moved = T.moved + 1
		end
		local list = UIPlayer:GetCitizens()
		local seen, now, longest = {}, { any = 0 }, {}
		for _, k in ipairs(NEEDS) do now[k], longest[k] = 0, 0 end
		for i = 1, #list do
			local c = list[i]
			seen[c] = true
			local s = in_need(c)
			local p = P[c]
			if not p then
				p = { need = {}, since = {}, helped = {} }
				P[c] = p
				if month > 1 then Y.arrived = Y.arrived + 1 T.arrived = T.arrived + 1 end
			end
			local any = false
			for _, k in ipairs(NEEDS) do
				local was, is = p.need[k], s[k]
				if is then
					any = true
					add(k, "months")
					now[k] = now[k] + 1
					if not was then
						p.since[k] = month
						if month > 1 then add(k, p.helped[k] and "back" or "new") end
					end
					local wait = month - p.since[k] + 1
					if wait > longest[k] then longest[k] = wait end
				elseif was then
					add(k, "helped")
					p.helped[k] = true
					if k == "home" and c.home then
						Y.into[c.home.class] = (Y.into[c.home.class] or 0) + 1
						T.into[c.home.class] = (T.into[c.home.class] or 0) + 1
					end
				end
				p.need[k] = is
			end
			if any then now.any = now.any + 1 Y.any_months = Y.any_months + 1 T.any_months = T.any_months + 1 end
		end
		for c, p in pairs(P) do
			if not seen[c] then
				local died = rawget(c, "death_reason") and true or false
				Y.gone = Y.gone + 1 T.gone = T.gone + 1
				if died then Y.died = Y.died + 1 T.died = T.died + 1 end
				for _, k in ipairs(NEEDS) do
					if p.need[k] then add(k, died and "died" or "left") end
				end
				P[c] = nil
			end
		end
		last.now, last.longest, last.people = now, longest, #list
	end
	local function line(t, with_now)
		local parts = {}
		for _, k in ipairs(NEEDS) do
			local r = t[k]
			parts[#parts + 1] = k .. ": " .. (with_now and ("now " .. (last.now[k] or 0) .. ", ") or "") .. "helped " .. r.helped .. ", new " .. r.new ..
				", back " .. r.back .. ", died " .. r.died .. ", left " .. r.left .. ", months " .. r.months ..
				(with_now and (", longest " .. (last.longest[k] or 0)) or "")
		end
		local into = {}
		for cls, n in pairs(t.into) do into[#into + 1] = n .. " " .. cls end
		table.sort(into)
		return table.concat(parts, " | ") .. " || arrived " .. t.arrived .. ", gone " .. t.gone .. " (" .. t.died .. " died), job changes carried over " .. t.moved ..
			(#into > 0 and "; housed into: " .. table.concat(into, ", ") or "")
	end

	local function main(h)
		local player = UIPlayer
		say((opts.label or "run") .. ": year " .. GetYear() .. ", citizens " .. player:CountCitizens() .. ", the game's counts: homeless " .. GetHomelessCount() ..
			", unemployed " .. tostring(player:CountCitizens("Unemployed")) .. ", open family slots " .. GetFreeHousingRooms())
		local house
		if opts.enlarge then
			local homes = rawget(_G, "HomesList") or {}
			for i = 1, #homes do if not homes[i]:IsKindOf("Shack") then house = homes[i] break end end
		end
		local year, failed, months = GetYear(), false, 0
		local inner = player.AddHistory
		rawset(player, "AddHistory", function(self, amount, building, kind, ...)
			local r = inner(self, amount, building, kind, ...)
			if kind == "homeless_count" and not failed then
				months = months + 1
				local ok, err = pcall(function()
					if GetYear() ~= year then
						say(year .. ": people " .. last.people .. ", in any need " .. (last.now.any or 0) .. " (game: homeless " .. GetHomelessCount() ..
							", unemployed " .. tostring(self:CountCitizens("Unemployed")) .. ") || " .. line(Y, true))
						year, Y = GetYear(), tally()
						if house then house.num_families = house.num_families + opts.enlarge end
					end
					note()
				end)
				if not ok then failed = true say("the tracking failed: " .. tostring(err)) end
			end
			return r
		end)
		if house then house.num_families = house.num_families + opts.enlarge end
		if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
		local keep, r0 = GetTimeFactor(), RealTime()
		local limit = (opts.real_seconds or 120) * 1000
		SetTimeFactor(32000)
		while RealTime() - r0 < limit and not (opts.months and months >= opts.months) and not failed do
			if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
			Sleep(100)
		end
		SetTimeFactor(keep)
		rawset(player, "AddHistory", nil)
		say(months .. " months followed in " .. (RealTime() - r0) / 1000 .. " s; year now " .. GetYear() .. ", citizens " .. player:CountCitizens())
		say("whole run: person-months in any need " .. T.any_months .. " || " .. line(T, false))
		-- what the almanac now holds for the last years (the housing graph fix at work over a long run)
		local a, b = {}, {}
		for y = GetYear() - 6, GetYear() - 1 do
			a[#a + 1] = y .. ": " .. tostring(player:GetAverageBalanceValue(y, "free_housing_rooms"))
			b[#b + 1] = tostring(player:GetAverageBalanceValue(y, "homeless_count"))
		end
		say("almanac history, open slots by year: " .. table.concat(a, ", ") .. "; homeless the same years: " .. table.concat(b, ", "))
		ShowAlmanac() Sleep(2500)
		local almanac = rawget(_G, "dlgAlmanac")
		if not almanac then say("the almanac did not open") return end
		for _, tab in ipairs{ "People", "Overview", "Economy" } do almanac:SetTab(tab) Sleep(1000) end
		local page = almanac.left_dlg
		for _, id in ipairs{ "Part11", "Part12", "Part13", "Part14", "Part36", "Part37" } do
			local box, mark = page and rawget(page, "idimgBox" .. id), page and rawget(page, "idimgTick" .. id)
			local want = id == "Part36" or id == "Part37"
			if box and mark and mark:GetVisible() ~= want then box:OnLButtonDown(false, "silent") end
		end
		Sleep(1200)
		h.shot("housing_graphs_after_the_run")
		CloseAlmanac() Sleep(500)
		say("almanac opened and closed")
	end

	if not opts.save then return { scenario = "game", steps = { main } } end
	return {
		scenario = "screens",
		steps = {
			function(h)
				rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] TEST: a save was asked for and not made (" .. tostring(name) .. ")") end)
				local file = save_folder_path .. "/" .. opts.save .. ".sav"
				say("loading " .. file .. " (found: " .. tostring(io.exists(file)) .. ")")
				ExecuteLoadGame(file)
				local up = false
				for i = 1, 200 do
					Sleep(1000)
					if rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
						Sleep(3000)	-- the load routine's last steps
						hr.CameraRTSDisableMouseScroll = 1
						PopupNotificationsSuspend("people test")
						for k = 1, 5 do
							if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
						end
						SetActiveSpeedIdx(4, true)
						if IsPaused() then Resume() end
						up = true
						break
					end
				end
				if not up then say("NOT LOADED") return end
				main(h)
			end,
		},
	}
end
