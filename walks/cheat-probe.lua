-- Can the game carry a cheat and game-rules menu? A look at the pieces, nothing built: the game's own hidden
-- Cheats window (opened from script, one cheat chosen with a real click), how many road pieces the road tool
-- accepts with wider and with no slope limits, and what decides where people can walk. Saves nothing.
local function say(s) print("[UI4K] WALK: CHEAT " .. s) end
return {
	scenario = "game",
	steps = {
		function(h) -- the game's own Cheats window
			say("cheats in the game's table: " .. #CheatCodes .. "; treasury " .. tostring(UIPlayer.money) .. "; has_cheated " .. tostring(UIPlayer.has_cheated))
			OpenDialog("CheatsList", false, GetInGameInterface()) Sleep(1500)
			local dlg = GetDialog("CheatsList")
			if not dlg then say("the Cheats window did not open") return end
			say("Cheats window open: box " .. tostring(dlg.box) .. ", pages " .. tostring(dlg.pages) .. ", game paused " .. tostring(IsPaused and IsPaused()))
			h.shot("cheats_page1")
			local idx = table.find(CheatCodes, "id", "pesosgrande")
			dlg.curr_page = 1 + (idx - 1) / dlg.max_cheats_per_page
			dlg:SetPage() Sleep(500)
			local row = idx - (dlg.curr_page - 1) * dlg.max_cheats_per_page
			local name = dlg["idName" .. row]
			say("'Pesos grande' is entry " .. idx .. ": page " .. dlg.curr_page .. " row " .. row .. ", shows '" .. tostring(name:GetText()) .. "'")
			h.shot("cheats_money_page")
			h.click(name.box:Center()) Sleep(1200)
			say("after a click on it: treasury " .. tostring(UIPlayer.money) .. "; has_cheated " .. tostring(UIPlayer.has_cheated) ..
				"; window still open " .. tostring(GetDialog("CheatsList") ~= nil) .. "; status text '" .. tostring(dlg["idActive" .. row]:GetText()) .. "'")
			h.shot("cheats_money_clicked")
			if GetDialog("CheatsList") then dlg:Close() end
			Sleep(800)
			say("window closed " .. tostring(GetDialog("CheatsList") == nil))
		end,
		function(h) -- the pause menu: how many of its eight button places are used
			local wiz = OpenDialog("InGameMainMenuWizard", false, GetInGameInterface()) Sleep(1500)
			local menu = GetDialog("InGameMainMenu")
			if menu then
				local t = {}
				for i = 1, 8 do
					local c = menu["id" .. i]
					t[#t + 1] = i .. ":" .. tostring(menu.buttons[i]) .. (c and (" " .. tostring(c.box)) or "")
				end
				say("pause menu places: " .. table.concat(t, " | "))
				h.shot("pause_menu")
			else
				say("no InGameMainMenu dialog")
			end
			if wiz then wiz:destroy() end
			Sleep(800)
		end,
		function(h) -- roads: what the tool accepts as the two slope limits go up
			local rc = road_construction
			rc:Activate()
			local keep_c, keep_t = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
			say("road limits as installed: climb " .. keep_c .. ", sideways " .. keep_t .. " (sixtieths of a degree), RoadWidth " .. const.RoadWidth)
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
			local function count()
				local n, all = 0, 0
				for y = 6000, H - 6000, 4500 do
					for x = 6000, W - 6000, 4500 do
						if not terrain.IsPointUnderWater(point(x, y)) then
							for di = 1, 4 do
								local d = dirs[di]
								all = all + 1
								obj:CreateSmoothSpline(point(x - d:x() / 2, y - d:y() / 2), d, point(x + d:x() / 2, y + d:y() / 2), -d)
								if not rc:GetPlaceError(obj, {}) then n = n + 1 end
							end
						end
					end
					Sleep(1)
				end
				return n, all
			end
			for _, s in ipairs{ { keep_c, keep_t, "as installed" }, { 1800, 1200, "the game's own 30 / 20" }, { 2100, 1800, "35 / 30" }, { 2700, 2700, "45 / 45" },
				{ 3600, 3600, "60 / 60" }, { 5340, 5340, "89 / 89" } } do
				const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = s[1], s[2]
				local n, all = count()
				say("ROADS " .. s[3] .. ": tool accepts " .. n .. " of " .. all .. " test pieces on land")
			end
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = keep_c, keep_t
			DoneObject(obj)
			rc:Inactivate()
		end,
		function(h) -- walking: what decides where people can go
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local function count()
				local land, pass, forced = 0, 0, 0
				for y = 3000, H - 3000, 1500 do
					for x = 3000, W - 3000, 1500 do
						local p = point(x, y)
						if not terrain.IsPointUnderWater(p) then
							land = land + 1
							if terrain.IsPassable(p) then pass = pass + 1 end
							if terrain.IsForcedImpassable(p) then forced = forced + 1 end
						end
					end
				end
				return land, pass, forced
			end
			local land, pass, forced = count()
			say("WALK land points " .. land .. ", walkable " .. pass .. ", painted no-go " .. forced .. "; MaxPassableHeightDiff " .. tostring(const.MaxPassableHeightDiff) ..
				", PassTileSize " .. tostring(terrain.PassTileSize and terrain.PassTileSize()))
			local names = {}
			for _, tname in ipairs{ "terrain", "editor", "pf" } do
				local t = rawget(_G, tname)
				if type(t) == "table" then
					for k, v in pairs(t) do
						if type(k) == "string" and (string.find(k, "Pass") or string.find(k, "Rebuild") or string.find(k, "Recalc") or string.find(k, "Calc")) then
							names[#names + 1] = tname .. "." .. k
						end
					end
				end
			end
			table.sort(names)
			say("WALK engine names: " .. table.concat(names, " "))
			local keep = const.MaxPassableHeightDiff
			const.MaxPassableHeightDiff = 100000
			Sleep(1500)
			local l2, p2 = count()
			say("WALK with MaxPassableHeightDiff 100000, nothing recalculated: walkable " .. p2 .. " of " .. l2)
			const.MaxPassableHeightDiff = keep
		end,
		function(h) -- numbers a rule tweaker would touch
			local wt, wi = g_Classes.WindTurbine, g_Classes.WindTurbineImpl
			say("RULES WindTurbine: cost " .. tostring(wt.money_cost) .. ", upkeep " .. tostring(wt.upkeep) .. ", own power function " .. tostring(rawget(wt, "GetProducedPower") ~= nil) ..
				", in Impl " .. tostring(rawget(wi, "GetProducedPower") ~= nil))
			say("RULES Criminal.RunFromPolice " .. type(g_Classes.Criminal.RunFromPolice) .. ", Policeman.Shootout " .. type(g_Classes.Policeman.Shootout) ..
				", StartShootout " .. type(rawget(_G, "StartShootout")) .. ", Cheats.Construction " .. tostring(Cheats.Construction) .. ", GodMode " .. tostring(GameSettings and GameSettings.GodMode))
			local n = 0
			for i = 1, #CheatCodes do if type(CheatCodes[i].action) == "function" then n = n + 1 end end
			say("RULES cheats with an action: " .. n)
		end,
	},
}
