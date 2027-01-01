-- "Keep old buildings" in a saved city where Modern Times has brought in new ones: the link in the build menu, the old
-- ones in their old slots, the building tool, the rebuild plan an old one leaves, and the two options pages.
return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	Sleep(2000)
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	load("AppData/dr_1.sav", P, 2)
	if not rawget(_G, "dlgInGameInterface") then return end
	Sleep(3000)
	for i = 1, 8 do if IsPopUpNotificationDlgOpen() then ClosePopUpNotificationDlg() Sleep(800) end end
	PopupNotificationsSuspend("test script")

	P("timeline", g_Timeline and true or false, "year", GetYear(), "unlocked", table.concat(table.keys(UnlockedBuildings), " "), "locked", table.concat(table.keys(LockedBuildings), " "))
	-- a city with nothing replaced gets the game's own unlock step, as its timeline would
	if not next(LockedBuildings) then
		for _, class in ipairs{ "ApartmentModern", "BankModern", "SkyscraperHotelModern", "AirportModern", "CondominiumModern" } do
			SA_UnlockBuildings:new{ classes = class }:Exec(UIPlayer)	-- one at a time, as the timeline does
		end
		P("unlocked by hand", "locked now", table.concat(table.keys(LockedBuildings), " "))
	end

	local best, most, total = false, {}, 0
	for _, c in ipairs(const.CategoryOrder) do
		local all, pairs_here = GetCategoryBuildings(c) or {}, {}
		for pos = 1, 12 do
			if all[pos] and all[pos + 12] and UnlockedBuildings[all[pos + 12][1]] then pairs_here[#pairs_here + 1] = { all[pos][1], all[pos + 12][1], pos } end
		end
		for _, x in ipairs(pairs_here) do P("REPLACED", c, x[1], "->", x[2], "lock", LockedBuildings[x[1]]) end
		total = total + #pairs_here
		if #pairs_here > #most then best, most = c, pairs_here end
	end
	P("replaced in all", total, "shown category", best)
	if not best then return end
	local old = most[1][1]

	local mid = UIL.GetScreenSize():size() / 2
	local function menu() return GetInGameInterface().idBuildMenu end
	local function open() OpenBuildMenu(mid, best) Sleep(1800) end
	local function classes()
		local t = {}
		for _, list in ipairs(menu():GetCategoryItems(best)) do t[#t + 1] = list[1] end
		return table.concat(t, " ")
	end

	T4RulesSet("oldbuildings", "game")
	P("Default: disabled", old, IsDisabledBuilding(old))
	open() P("Default menu", classes(), "link", rawget(menu(), "T4OldLink") and true or false) h.shot("1_default")
	CloseBuildMenu() Sleep(500)

	T4RulesSet("oldbuildings", "keep")
	P("On: disabled", old, IsDisabledBuilding(old), "the city's own lock", LockedBuildings[old])
	open() P("On menu", classes(), "link", rawget(menu(), "T4OldLink") and true or false) h.shot("2_new")
	P("click", h.click_text("Show old buildings")) Sleep(1800)
	P("after the click", classes()) h.shot("3_old")
	P("click back", h.click_text("Show new buildings")) Sleep(1800)
	P("after the second", classes())
	P("click", h.click_text("Show old buildings")) Sleep(1800)

	-- build the first old one through the menu itself
	local slot
	for i, list in ipairs(menu():GetCategoryItems(best)) do if list[1] == old then slot = i end end
	SetBlueprints(best, g_Classes[old], true)
	P("old slot", slot, "enabled", IsBuildMenuItemEnabled(old))
	menu():TryToPlace(slot) Sleep(1500)
	P("building tool", construction.active, construction.class_list and construction.class_list[1], construction.current_class)
	h.shot("4_tool")
	construction:Inactivate() Sleep(800)

	-- the list of categories has no link
	OpenBuildMenu(mid) Sleep(1500)
	P("categories: link", rawget(menu(), "T4OldLink") and true or false)
	h.shot("5_categories")
	CloseBuildMenu() Sleep(500)

	-- a standing old building leaves its rebuild plan
	local function standing_old()
		for _, class in ipairs(table.keys(LockedBuildings)) do
			if g_Classes[class] then
				for _, x in ipairs(GetObjects{ classes = class } or {}) do
					if x.creation_time and not x.demolishing then return x, class end
				end
			end
		end
	end
	local b, class = standing_old()
	if b then
		b.decay_pos = b:GetPos()	-- (what Building:Decay sets before it asks for the ruins)
		local before = #BuildingRuins
		local ran, err = pcall(b.PlaceRuins, b)
		local last = BuildingRuins[#BuildingRuins]
		P("ruins of", class, ran, err, #BuildingRuins - before, "rebuild plan", last and last.ghost and true or false, "lock afterwards", LockedBuildings[class])
	else
		P("no old building with a plan stands in this city")
	end

	local w = OpenDialog("T4RulesList", false, GetInGameInterface())
	for _, page in ipairs{ "building", "economy" } do
		w:Show(page) Sleep(1500) P("page", page, w.pages) h.shot("6_" .. page)
	end
	w:Close()
	P("done", "errors", g_T4RULES.errors, g_T4RULES.last_error)
end } }
