-- Shared by the truck-loads walks: a saved city runs for some minutes of game time with trucks that hold `times` as much as
-- the game's (Teamster.ProductionCarryAmount, 1000 = 10 units); with `least` nobody sets out for less than that much (100 = 1 unit).
-- Counts loads, goods, what still waits, and who is on the road. Saves nothing.
return function(opts)
	return { scenario = "screens", steps = { function(h)
		local function P(...)
			local t = { ... }
			for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
			print("[UI4K] TEST: TRUCKS " .. table.concat(t, " ")) FlushLogFile()
		end
		local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
		if not load(opts.save, P, 2) then return end
		local trucker = g_Classes.Teamster
		trucker.ProductionCarryAmount = 1000 * (opts.times or 1)
		if opts.least then
			local find = trucker.FindBuildingToLoad
			trucker.FindBuildingToLoad = function(self, ...)
				local bld = find(self, ...)	-- (the one that fills the truck best: if that is not enough, none is)
				if bld and bld:GetCarryOutput() < opts.least then return nil end
				return bld
			end
		end
		local loads, goods, full, skilled = 0, 0, 0, 0
		local wrapped, from, sizes = {}, {}, {}
		for _, cls in pairs(g_Classes) do
			local own = type(cls) == "table" and rawget(cls, "LoadGoods")
			if own then
				wrapped[own] = wrapped[own] or function(self, unit, res, amount, ...)
					local mine = IsKindOf(unit, "Teamster")
					local r = own(self, unit, res, amount, ...)
					if mine and r then
						loads, goods = loads + 1, goods + unit.goods_amount
						local f = from[self.class] or { 0, 0 }
						f[1], f[2] = f[1] + 1, f[2] + unit.goods_amount
						from[self.class] = f
						local s = unit.goods_amount < 100 and "under 1" or unit.goods_amount < 300 and "1 to 3" or unit.goods_amount < 500 and "3 to 5" or unit.goods_amount < 1000 and "5 to 10" or "10"
						sizes[s] = (sizes[s] or 0) + 1
						if unit.goods_amount >= (amount or unit.ProductionCarryAmount) then full = full + 1 end
						skilled = skilled + (unit.skills[unit.profession_skill] or 0) * 100 / unit.MaxSkill
					end
					return r
				end
				cls.LoadGoods = wrapped[own]
			end
		end
		local function waiting()
			local n = 0
			for _, b in ipairs(OutputResourceBuildings) do if IsValid(b) then n = n + b:GetProductionOutputAmount() end end
			return n / 100
		end
		local before = waiting()
		local n = 0
		for _, t in ipairs(GetObjects{ classes = "Teamster", area = "realm" }) do n = n + 1 end
		SetTimeFactor(8000)
		Sleep(500)
		local g0, t0, seen, trucks, others, empty = GameTime(), GetClock(), 0, 0, 0, 0
		loads, goods, full, skilled, from, sizes = 0, 0, 0, 0, {}, {}
		while GameTime() - g0 < opts.game_seconds * 1000 and GetClock() - t0 < 85000 do
			Sleep(700)
			seen = seen + 1
			for _, c in ipairs(GetObjects{ classes = "RoadVehicle", area = "realm" }) do
				if c:GetPos() ~= InvalidPos() then
					if not IsValid(c.driver) then empty = empty + 1 elseif IsKindOf(c.driver, "Teamster") then trucks = trucks + 1 else others = others + 1 end
				end
			end
		end
		local s = (GameTime() - g0) / 1000
		P(opts.label, "game seconds", s, "in real ms", GetClock() - t0, "truckers", n, "skill", skilled / Max(loads, 1), "%")
		P(opts.label, "loads", loads, "units", goods / 100, "per load (tenths)", goods / 10 / Max(loads, 1), "full", full * 100 / Max(loads, 1), "%  per 400 s: loads", loads * 400 / s, "units", goods / 100 * 400 / s)
		local list = {}
		for class, f in pairs(from) do list[#list + 1] = { class, f[1], f[2] } end
		table.sort(list, function(a, b) return a[2] > b[2] end)
		for k = 1, #list do list[k] = list[k][1] .. " " .. list[k][2] .. "x" .. list[k][3] / 10 / list[k][2] end
		P(opts.label, "from (loads x tenths of a unit each):", table.concat(list, ", "))
		local how = {}
		for k, v in pairs(sizes) do how[#how + 1] = k .. ": " .. v end
		P(opts.label, "loads by units:", table.concat(how, ", "))
		P(opts.label, "on the road on average (tenths): trucks", trucks * 10 / seen, "other drivers", others * 10 / seen, "empty cars", empty * 10 / seen, " waiting goods", before, "->", waiting())
	end } }
end
