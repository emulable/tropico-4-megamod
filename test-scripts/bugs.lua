-- The four game mistakes, put right and as shipped. Needs AppData/t4stadium.sav (a city with police and trucks).
return { scenario = "screens", ui_size = 1080, steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("AppData/t4stadium.sav", P, 2) then return end
	local people = UIPlayer:GetCitizens()
	local truckers, officers, kids, adults = {}, {}, {}, {}
	for i = 1, #people do
		local c = people[i]
		if c:IsKindOf("Teamster") then truckers[#truckers + 1] = c
		elseif c:IsKindOf("Policeman") then officers[#officers + 1] = c
		elseif c.is_child then kids[#kids + 1] = c
		elseif not c:IsKindOf("Criminal") and not c.prison and c.happiness then adults[#adults + 1] = c end
	end
	P("people", #people, "truckers", #truckers, "officers", #officers, "children", #kids)

	-- what a trucker takes on
	local t = truckers[1]
	local skills = t.skills
	for _, kind in ipairs{ "ProductionBuilding", "FoodProductionBuilding" } do
		local bld
		for _, b in ipairs(GetObjects{ classes = "Building" }) do
			if b:IsKindOf(kind) and (kind ~= "ProductionBuilding" or not b:IsKindOf("FoodProductionBuilding")) and not b:IsKindOf("DockBaseImpl") then bld = b break end
		end
		if bld then
			for _, v in ipairs{ "fix", "made" } do
				T4RulesSet("bugs", v)
				for _, skill in ipairs{ 0, 50, 100 } do
					t.skills = { Teamster = skill * t.MaxSkill / 100 }
					local had = bld.production_output.Corn
					bld.production_output.Corn = 100000
					local g, a, s = t.goods, t.goods_amount, t.goods_source
					bld:LoadGoods(t, "Corn", false)
					P(kind, v, "skill " .. skill, "loaded", t.goods_amount)
					t.goods, t.goods_amount, t.goods_source = g, a, s
					bld.production_output.Corn = had
				end
			end
		end
	end
	t.skills = skills

	-- who turns to crime
	local c = adults[1]
	local safe, free = c.happiness.CrimeSafety, c.happiness.Liberty
	rawset(c, "CloneInNewClass", function() end) rawset(c, "SetWorkplace", function() end)
	for _, v in ipairs{ "fix", "made" } do
		T4RulesSet("bugs", v)
		for _, s in ipairs{ 100, 0 } do
			local n = 0
			for i = 1, 400 do
				c.happiness.CrimeSafety, c.happiness.Liberty, c.criminal = s, 0, false
				if c:BecomeCriminal(false) then n = n + 1 end
			end
			P("crime", v, "feels safe " .. s, "turned in 400 tries:", n)
		end
	end
	c.happiness.CrimeSafety, c.happiness.Liberty, c.criminal = safe, free, false
	rawset(c, "CloneInNewClass", nil) rawset(c, "SetWorkplace", nil)

	-- what the edict says
	for _, v in ipairs{ "fix", "made" } do
		T4RulesSet("bugs", v)
		P("edict", v, Translate(g_Classes.EdictArrest.rollover))
	end

	-- whose children are upset: real arrests, carried out by real officers
	local function had(x) for _, id in pairs(x.thoughts or {}) do if id == "family member arrested" then return "upset" end end return "quiet" end
	for n, v in ipairs{ "fix", "made" } do
		T4RulesSet("bugs", v)
		local officer, target = officers[n], adults[10 + n]
		local mine, theirs = kids[2 * n - 1], kids[2 * n]
		if not (officer and target and theirs) then P("arrest", v, "not enough people") break end
		local oc, tc = officer.children, target.children
		officer.children, target.children = { mine }, { theirs }
		mine.thoughts, theirs.thoughts, target.thoughts = nil, nil, nil
		officer:SetCommand("DoArrest", target)
		SetTimeFactor(16000)
		local got
		for i = 1, 180 do
			Sleep(1000)
			if had(theirs) == "upset" or had(mine) == "upset" then got = i break end
		end
		Sleep(500)
		P("arrest", v, "after", got, "s: officer's child", had(mine), "- prisoner's child", had(theirs), "- left over:", rawget(mine, "LogThought") ~= nil)
		officer.children, target.children = oc, tc
	end

	-- the page
	T4RulesSet("bugs", "fix")
	SetTimeFactor(1000)
	local dlg = OpenDialog("T4RulesList", false, GetInGameInterface())
	Sleep(1500)
	dlg:Show("fixes")
	Sleep(1500)
	h.shot("page")
	P("errors", g_T4RULES.errors, g_T4RULES.last_error)
end } }
