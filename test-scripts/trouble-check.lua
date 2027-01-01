-- The "12 Months" rows of the People in Need and Unemployment pages, checked in the troubled test city for 13 months:
-- (1) month by month against a sum the script keeps itself, (2) in December against the finished year's own table, for
-- everything that is counted, (3) looked at many times a second, the number may only change when a month is counted.
-- Saves nothing. tools\savetest.sh, about two minutes.
local function say(s) print("[UI4K] TEST: CHECK " .. s) FlushLogFile() end
local KEYS = { "helped", "back", "died", "left", "jobs_made", "jobs_cut", "helped_work" }
return { scenario = "game", steps = { function(h)
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("AppData/t4trouble.sav", say, 2) then return end
	GameOver = function() say("the end was held off") end
	local d = g_T4PeopleData
	local month, year, base, own, n = d.month, GetYear(), {}, {}, 0
	local Y0 = d.years[year]
	for _, k in ipairs(KEYS) do base[k], own[k] = Y0 and Y0[k] or 0, {} end
	-- what is recorded for the Threat Level graphs, against the rows' own numbers at that moment
	local COUNT = { rebels_count = function() return UIPlayer:CountRebels() end, criminals_count = GetCriminalCount, soldiers_count = GetSoldierCount }
	local kept = {}
	local inner = UIPlayer.AddHistory
	rawset(UIPlayer, "AddHistory", function(self, amount, building, kind, ...)
		if not COUNT[kind] then return inner(self, amount, building, kind, ...) end
		local t = self.balances.total[kind]
		local before = t and t[1] or 0
		inner(self, amount, building, kind, ...)
		t = self.balances.total[kind]
		local k = kept[kind] or { same = 0, off = 0, game = {}, row = {} }
		kept[kind] = k
		local now = COUNT[kind]()
		if (t and t[1] or 0) - before == now then k.same = k.same + 1 else k.off = k.off + 1 end
		k.game[#k.game + 1], k.row[#k.row + 1] = tostring(amount), tostring(now)
	end)
	local shown, dips, looks, bad, good, december = T4PeopleLately("helped"), 0, 0, 0, 0, "not reached"
	local r0 = RealTime()
	while n < 13 and RealTime() - r0 < 200000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		local v = T4PeopleLately("helped")
		looks = looks + 1
		if d.month == month then
			if v ~= shown then dips = dips + 1 end
		else
			month, n = d.month, n + 1
			if GetYear() ~= year then year = GetYear() for _, k in ipairs(KEYS) do base[k] = 0 end end
			local Y = d.years[year]
			local parts = {}
			for _, k in ipairs(KEYS) do
				own[k][month % 12] = (Y[k] or 0) - base[k]
				base[k] = Y[k] or 0
				if n >= 12 then
					local sum = 0
					for i = 0, 11 do sum = sum + own[k][i] end
					if sum == T4PeopleLately(k) then good = good + 1 else bad = bad + 1 end
				end
				if month % 12 == 11 then parts[#parts + 1] = k .. " " .. T4PeopleLately(k) .. "/" .. (Y[k] or 0) end
			end
			if month % 12 == 11 then december = GetYear() .. " twelve months/this year: " .. table.concat(parts, ", ") end
		end
		shown = v
		Sleep(20)
	end
	say("months " .. n .. ", looked " .. looks .. " times, changes inside a month " .. dips .. "; own sums: " .. good .. " agree, " .. bad .. " do not")
	say("December " .. december)
	rawset(UIPlayer, "AddHistory", nil)
	for kind, k in pairs(kept) do
		say("RECORD " .. kind .. ": the row's number was kept in " .. k.same .. " months, another in " .. k.off .. "; the game handed over " .. table.concat(k.game, " ") .. "; the row said " .. table.concat(k.row, " "))
	end
	say("mod errors " .. tostring(g_T4PEOPLE.errors) .. "; END")
end } }
