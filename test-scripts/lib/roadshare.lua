-- How much of their time people spend in cars: a look at every citizen ten times a month, for some months.
--   return dofile-style: lib{ save = "Heaven Island 2", months = 6, before = function(say) end }
return function(o)
	local function say(s) print("[UI4K] TEST: ROAD " .. o.save .. (o.label and " (" .. o.label .. ")" or "") .. ": " .. s) FlushLogFile() end
	return {
		scenario = "game",
		steps = {
			function(h)
				local ok, load_city = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
				if not load_city(o.save, say, 4) then return end
				if o.before then o.before(say) end
				local looks = (o.months or 6) * 10
				local seen, road, still, grown, in_metro, r0 = {}, 0, 0, 0, 0, RealTime()
				local per_month = {}
				for i = 1, looks do
					local g = GameTime()
					while GameTime() - g < MonthLength / 10 do Sleep(50) end
					local list = UIPlayer:GetCitizens()
					local now = 0
					for k = 1, #list do
						local c = list[k]
						if not c.is_child and not c.is_toddler then
							grown = grown + 1
							local s = seen[c]
							if not s then s = { 0, 0 } seen[c] = s end
							s[2] = s[2] + 1
							if IsValid(c.car) then
								road, now, s[1] = road + 1, now + 1, s[1] + 1
								if c.car.speed == 0 then still = still + 1 end
							elseif IsValid(c.holder) and c.holder:IsKindOf("MetroStation") then in_metro = in_metro + 1 end
						end
					end
					per_month[(i - 1) / 10 + 1] = (per_month[(i - 1) / 10 + 1] or 0) + now
				end
				local t = {}
				for i = 1, #per_month do t[i] = tostring(per_month[i] / 10) end
				say(looks .. " looks in " .. (RealTime() - r0) / 1000 .. " s; grown people on average " .. grown / looks .. ", in a car " .. road / looks .. " (" .. road * 1000 / grown .. " in a thousand), of these standing still " ..
					still * 100 / Max(road, 1) .. "%, in the metro " .. in_metro * 1000 / grown .. " in a thousand; in cars month by month: " .. table.concat(t, " "))
				local bins, n = {}, 0
				for c, s in pairs(seen) do
					if s[2] >= looks / 2 then
						n = n + 1
						local p = s[1] * 100 / s[2]
						local b = p == 0 and 1 or p < 5 and 2 or p < 10 and 3 or p < 15 and 4 or p < 20 and 5 or p < 30 and 6 or p < 40 and 7 or 8
						bins[b] = (bins[b] or 0) + 1
					end
				end
				local names = { "never", "under 5%", "5-9%", "10-14%", "15-19%", "20-29%", "30-39%", "40% and more" }
				t = {}
				for i = 1, 8 do t[i] = names[i] .. " " .. (bins[i] or 0) * 100 / Max(n, 1) .. "%" end
				say("people by their own share of time in a car: " .. table.concat(t, ", ") .. " of " .. n)
				say("END rules errors " .. g_T4RULES.errors .. ", thoughts errors " .. tostring((rawget(_G, "g_T4CITIZENS") or {}).errors))
			end,
		},
	}
end
