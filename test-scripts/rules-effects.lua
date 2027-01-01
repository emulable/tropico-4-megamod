-- The rules of the Mod Options menu (mod\t4rules.lua) in a new sandbox city: what each rule does to a real number
-- and that the first entry gives the standard back, the choices in the settings file, and the Cheats window
-- reached from the pause menu. Every rule is put back at the end. Saves nothing. The window itself: options-menu.lua;
-- the newer rules of the city: rules-city.lua.
local function say(s) print("[UI4K] TEST: RULES " .. s) FlushLogFile() end
local function try(name, f)
	local ok, err = pcall(f)
	if not ok then say(name .. " FAILED: " .. tostring(err)) end
end
local function building()
	local blds = GetObjects{ class = "Building" }
	for i = 1, #blds do if blds[i].upkeep and blds[i].upkeep > 0 then return blds[i] end end
end
local function pause_menu()
	OpenDialog("InGameMainMenuWizard", false, GetInGameInterface()) Sleep(1500)
	return GetDialog("InGameMainMenu")
end
local function close_all()
	for _, name in ipairs{ "T4RulesList", "T4CheatsList", "CheatsList", "InGameMainMenuWizard" } do
		local dlg = GetDialog(name)
		if dlg then
			if dlg.Close and name ~= "InGameMainMenuWizard" then dlg:Close() else dlg:destroy() end
		end
	end
	Sleep(900)
end
-- a click on entry idx of an open drop-down list. The list reads which entry the pointer is over from the real
-- pointer (HGE/UI/Controls/uiList.lua:422), which a silent run leaves alone, so that one step is done by hand.
local function pick(h, list, idx)
	local drop = list.drop_dialog
	list.list:SetRollover(idx)
	local n = #list.items
	local y = drop.box:miny() + 5 + ((drop.box:sizey() - 10) * (2 * idx - 1)) / (2 * n)
	h.click(point((drop.box:minx() + drop.box:maxx()) / 2, y)) Sleep(700)
end
local function rows(h, dlg)	-- the names on the page, and whether each line fits its place
	local t = {}
	for i = 1, 6 do
		local name = rawget(dlg, "idName" .. i)
		if name and name.visible then t[#t + 1] = "'" .. tostring(h.win_text(name)) .. "'" end
	end
	return #t .. ": " .. table.concat(t, ", ")
end
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h) -- what each rule does to a real number, and back
			close_all()
			try("upkeep", function()
				local b = building()
				if not b then say("no building with upkeep on this map") return end
				local t = {}
				for _, v in ipairs{ 100, 75, 50, 25, 0, 100 } do
					T4RulesSet("upkeep", v)
					t[#t + 1] = v .. "%: " .. b:GetUpkeep()
				end
				say("UPKEEP of the " .. b.class .. " (class number " .. tostring(b.upkeep) .. "): " .. table.concat(t, ", "))
			end)
			try("cost", function()
				local free0 = 0
				for _ in pairs(IgnoreZeroCostBuilding) do free0 = free0 + 1 end
				local t = {}
				for _, v in ipairs{ 100, 75, 50, 25, 0, 100 } do
					T4RulesSet("cost", v)
					t[#t + 1] = v .. "%: turbine " .. GetMoneyCost("WindTurbine", UIPlayer) .. " tenement " .. GetMoneyCost("Tenement", UIPlayer)
				end
				local free1 = 0
				for _ in pairs(IgnoreZeroCostBuilding) do free1 = free1 + 1 end
				say("COST: " .. table.concat(t, ", ") .. "; classes in the game's no-floor table before " .. free0 .. ", after " .. free1)
			end)
			try("blueprint", function()
				local class, base
				for name, c in pairs(g_Classes) do
					local ok, v = pcall(function() return c.blueprint_cost end)
					if ok and type(v) == "number" and v > 0 then class, base = name, v break end
				end
				if not class then say("no class with a blueprint cost") return end
				local t = {}
				for _, v in ipairs{ 100, 50, 0, 100 } do
					T4RulesSet("blueprint", v)
					t[#t + 1] = v .. "%: " .. ApplyModifiers(base, "BlueprintCost", "")
				end
				say("BLUEPRINT of " .. class .. " (" .. base .. "): " .. table.concat(t, ", "))
			end)
		end,
		function(h) -- speed (waits stay outside pcall)
			local t = {}
			for _, v in ipairs{ 8000, 16000, 4000 } do
				T4RulesSet("speed", v)
				SetActiveSpeedIdx(4, true, true) Sleep(300)
				local g0, r0 = GameTime(), RealTime()
				while RealTime() - r0 < 1500 do WaitNextFrame() end
				t[#t + 1] = (v / 1000) .. "x: last step " .. tostring(const.GameSpeeds[4]) .. ", time factor " .. tostring(GetTimeFactor()) ..
					", game time ran at " .. MulDivRound(GameTime() - g0, 100, RealTime() - r0) .. " hundredths of real time"
			end
			SetActiveSpeedIdx(2, true, true)
			say("SPEED: " .. table.concat(t, "; "))
			-- changed while running at the last step
			SetActiveSpeedIdx(4, true, true) Sleep(200)
			T4RulesSet("speed", 8000)
			local live = GetTimeFactor()
			T4RulesSet("speed", 4000)
			say("SPEED changed while running at the last step: time factor " .. tostring(live) .. " then " .. tostring(GetTimeFactor()))
			SetActiveSpeedIdx(2, true, true)
		end,
		function(h) -- road slopes and wind turbines
			local rc = road_construction
			rc:Activate()
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
			local t = {}
			for _, v in ipairs{ "normal", "steeper", "steep", "any", "normal" } do
				T4RulesSet("roads", v)
				rc:Inactivate() rc:Activate()	-- (picking the tool up again must not undo the rule)
				local n, all = 0, 0
				for y = 6000, H - 6000, 9000 do
					for x = 6000, W - 6000, 9000 do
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
				t[#t + 1] = v .. " (" .. const.RoadMaxSlopeAngle / 60 .. "/" .. const.RoadMaxTiltAngle / 60 .. " degrees): " .. n .. " of " .. all
			end
			DoneObject(obj)
			rc:Inactivate()
			say("ROADS, test pieces the tool accepts: " .. table.concat(t, ", "))
			try("turbine", function()
				local low = point(W / 2, H / 2)
				local out = {}
				for _, v in ipairs{ 100, 150, 200, 300, 100 } do
					T4RulesSet("turbine", v)
					out[#out + 1] = v .. "%: " .. g_Classes.WindTurbine:GetProducedPower(low:SetZ(SeaLevel)) .. " at the shore, " ..
						g_Classes.WindTurbine:GetProducedPower(low:SetZ(SeaLevel + MaxTerrainElevation)) .. " on the highest ground"
				end
				say("TURBINE, megawatts: " .. table.concat(out, ", "))
			end)
		end,
		function(h) -- the building tool, camera shake, lightning, messages: what each choice sets (place-probe.lua and comfort.lua use them)
			try("building", function()
				for _, v in ipairs{ "more", "much", "all", "game" } do
					T4RulesSet("ground", v)
					say("GROUND " .. v .. ": our check in the player's tool " .. tostring(rawget(construction, "GetObstructObjects") ~= nil) .. ", in the game's class " .. tostring(building_construction.GetObstructObjects == construction.GetObstructObjects))
				end
				for _, v in ipairs{ "finer", "free", "game" } do
					T4RulesSet("placing", v)
					say("PLACING " .. v .. ": grid " .. tostring(construction.snap_grid) .. ", a house turns by " .. tostring(construction:GetRotationStep(g_Classes.House)))
				end
			end)
			try("comfort", function()
				for _, v in ipairs{ "off", "full", "soft" } do T4RulesSet("flash", v) say("FLASH " .. v .. ": " .. tostring(rawget(_G, "g_T4GFX") and g_T4GFX.lightning_flash)) end
				for _, id in ipairs{ "shake", "messages" } do T4RulesSet(id, id == "shake" and "off" or 300) say(id .. " " .. tostring(T4RulesGet(id))) T4RulesSet(id, id == "shake" and "game" or 100) end
			end)
		end,
		function(h) -- god mode, score
			try("god", function()
				local was = GameSettings.GodMode
				T4RulesSet("god", "on")
				local on, forbidden = GameSettings.GodMode, rawget(_G, "ElectionsForbidden") and ElectionsForbidden()
				T4RulesSet("god", "game")
				say("GOD MODE: as set up " .. tostring(was) .. "; on " .. tostring(on) .. " (elections forbidden: " .. tostring(forbidden) .. "); back " .. tostring(GameSettings.GodMode))
			end)
			try("score", function()
				local had = ActiveCheats.pesosgrande
				T4RulesSet("score", "game")
				local a = AreAnyCheatsUsed()
				ActiveCheats.pesosgrande = true
				local b = AreAnyCheatsUsed()
				T4RulesSet("score", "keep")
				local c = AreAnyCheatsUsed()
				T4RulesSet("score", "game")
				local d = AreAnyCheatsUsed()
				ActiveCheats.pesosgrande = had
				say("SCORE, does the game count the city as cheated: no cheat used " .. tostring(a) .. "; a cheat used " .. tostring(b) ..
					"; with 'Keep score' on " .. tostring(c) .. "; back to the game's rule " .. tostring(d) .. "; the cheat list itself untouched " .. tostring(next(ActiveCheats) == nil or had ~= nil))
			end)
		end,
		function(h) -- sky and haze, with pictures from far out
			cameraRTS.SetZoom(7500, 0) Sleep(2500)
			local function scene(name)
				local ok, v = pcall(GetSceneParam, 1, name)
				return ok and tostring(v) or "?"
			end
			h.shot("far_game")
			say("HAZE 100%: scene fog density " .. scene("FogDensity") .. ", lighting " .. tostring(DayNightCycle.current))
			for _, v in ipairs{ 50, 0 } do
				T4RulesSet("haze", v) Sleep(2500)
				h.shot("far_haze_" .. v)
				say("HAZE " .. v .. "%: scene fog density " .. scene("FogDensity"))
			end
			T4RulesSet("haze", 100) Sleep(2500)
			say("HAZE back to 100%: scene fog density " .. scene("FogDensity"))
			for _, look in ipairs{ "Sunset", "Night", "Rainy" } do
				T4RulesSet("sky", look) Sleep(4000)
				h.shot("sky_" .. look)
				say("SKY held at " .. look .. ": lighting now " .. tostring(DayNightCycle.current) .. ", the game's own cycle running " .. tostring(DayNightCycle.enabled) ..
					", held looks " .. #DayNightCycle.forced)
			end
			T4RulesSet("sky", "game") Sleep(4000)
			h.shot("sky_back")
			say("SKY as it comes: lighting now " .. tostring(DayNightCycle.current) .. ", the game's own cycle running " .. tostring(DayNightCycle.enabled) ..
				", held looks " .. #DayNightCycle.forced)
		end,
		function(h) -- the settings file
			T4RulesSet("upkeep", 25) T4RulesSet("haze", 50)
			local kept = type(DeveloperStorage.T4Rules) == "table" and DeveloperStorage.T4Rules or {}
			local ok, file = pcall(dofile, g_DeveloperStorageFile)
			local onfile = ok and type(file) == "table" and type(file.T4Rules) == "table" and file.T4Rules or {}
			say("SETTINGS FILE " .. tostring(g_DeveloperStorageFile) .. ": in memory upkeep " .. tostring(kept.upkeep) .. " haze " .. tostring(kept.haze) ..
				"; read back from the file upkeep " .. tostring(onfile.upkeep) .. " haze " .. tostring(onfile.haze))
			-- a game started or loaded later: the game's message, and the choices are set again
			local b = building()
			SetModifier(0, "Upkeep", b.class, "t4rules")
			local cleared = b:GetUpkeep()
			Msg("LoadGame")
			say("after the game's 'a save was loaded' message: upkeep of the " .. b.class .. " " .. cleared .. " -> " .. b:GetUpkeep() .. " (25% of " .. tostring(b.upkeep) .. ")")
			for i = 1, #g_T4RULES.rules do
				local r = g_T4RULES.rules[i]
				T4RulesSet(r.id, r.steps[1][1])
			end
			local left = {}
			for i = 1, #g_T4RULES.rules do
				local r = g_T4RULES.rules[i]
				if T4RulesGet(r.id) ~= r.steps[1][1] then left[#left + 1] = r.id end
			end
			local mods = 0
			for _, section in pairs(modifiers) do
				for _, m in pairs(section) do if m.t4rules then mods = mods + 1 end end
			end
			say("all rules back to the game's own: still changed '" .. table.concat(left, " ") .. "', our entries left in the game's modifier table " .. mods ..
				", upkeep of the " .. b.class .. " " .. b:GetUpkeep())
		end,
		function(h) -- the Cheats window from the pause menu
			local menu = pause_menu()
			if not menu then say("no pause menu") return end
			h.click(menu.id7.box:Center()) Sleep(1500)
			local dlg = GetDialog("T4CheatsList")
			say("after a click on CHEATS: the page is open " .. tostring(dlg ~= nil) .. ", pause menu gone " .. tostring(GetDialog("InGameMainMenuWizard") == nil) ..
				", cheated mark " .. tostring(UIPlayer.has_cheated))
			h.shot("cheats_window")
			close_all()
			say("END errors " .. tostring(g_T4RULES.errors) .. " (" .. tostring(g_T4RULES.last_error) .. "), rules changed " .. tostring(g_T4RULES.changes) ..
				", choices set in a game " .. tostring(g_T4RULES.applied) .. " times")
		end,
	},
}
