-- Touchscreen mode with a made-up finger: dragging the map, the five buttons, a building placed in two taps, a road. Saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			local G, u = g_T4TOUCH, g_UI4K
			local function real(pt) return point(pt:x() * u.num / u.den, pt:y() * u.num / u.den) end
			local down = false
			terminal.IsLRMMouseButtonPressed = function() return down, false, false end
			terminal.desktop.inactive = false
			local function move(pt) terminal.SetMousePos(pt) end
			local function press(pt) move(pt) Sleep(80) down = true terminal.MouseEvent("LButtonDown", real(pt)) end
			local function lift(pt) down = false terminal.MouseEvent("LButtonUp", real(pt)) Sleep(150) end
			local function tap(pt) press(pt) Sleep(60) lift(pt) Sleep(350) end
			local function drag(a, b) press(a) for i = 1, 15 do move(a + (b - a) * i / 15) Sleep(33) end Sleep(400) lift(b) end
			local function cam() local e, l = cameraRTS.GetPosLookAt() return e, l end
			local function far(a, b) return point(a:x() - b:x(), a:y() - b:y()):Len() / 100 end
			P("on", T4RulesSet("touch", "on"), G.on)
			Sleep(500)
			local w = G.window
			P("buttons", w and tostring(w.box), "screen", tostring(UIL.GetScreenSize()), "errors", G.errors, G.last_error)
			h.shot("city")
			local mid = UIL.GetScreenSize():size() / 2
			local e0, l0 = cam()
			local spot = GetTerrainCursorXY(mid)
			drag(mid, mid + point(250, 120))
			local e1, l1 = cam()
			local at = GameToScreen(point(spot:x(), spot:y(), terrain.GetHeight(spot)))
			P("drag: map moved", far(l0, l1), "m; the ground taken hold of is at", tostring(at), "finger at", tostring(mid + point(250, 120)))
			local function button(i) local b = w.box return point(b:minx() + (i - 1) * (G.size + G.gap) + G.size / 2, b:miny() + G.size / 2) end
			for i, name in ipairs{ "zoom in", "zoom out", "turn left", "turn right" } do
				local ea, la = cam()
				local za = cameraRTS.GetZoom()
				press(button(i)) Sleep(600) lift(button(i)) Sleep(300)
				local eb, lb = cam()
				P(name, "zoom", za, "to", cameraRTS.GetZoom(), "eye moved", far(ea, eb), "m, view moved", far(la, lb), "m")
			end
			tap(button(5))
			P("last button: build menu", IsBuildMenuOpened(), "shows back", G.shows_back)
			h.shot("build_menu")
			tap(button(5)) Sleep(500)
			P("again: build menu", IsBuildMenuOpened())
			-- a tap on a building opens its window
			local bld = (ClassBuildingsLists.Apartment_01 or ClassBuildingsLists.Farm)[1]
			ViewPos(bld:GetPos()) Sleep(800)
			tap(GameToScreen(bld:GetPos():SetZ(terrain.GetHeight(bld:GetPos()) + 300)))
			P("tap on a building: window", IsInfoPanelOpened(), "selected", sel and sel[1] and sel[1].class)
			tap(button(5)) Sleep(300)
			P("last button: window", IsInfoPanelOpened())
			-- a building in two taps
			local before = #GetObjects{ classes = "ConstructionSite" }
			local road = GetObjects{ classes = "RoadSpline", area = "realm" }[1]
			ViewPos(road:GetPos()) Sleep(600)
			construction:Activate{ class_list = { "House" }, player = UIPlayer }
			Sleep(400)
			P("placing", construction.active, construction.class and construction.class.class, "spot", tostring(G.spot))
			h.shot("placing")
			tap(mid + point(-200, 60))
			P("first tap: preview at", tostring(construction.pos), "sites", #GetObjects{ classes = "ConstructionSite" } - before)
			local a0 = construction.angle
			tap(button(4)) P("turned", a0, "to", construction.angle)
			tap(button(5)) Sleep(300)
			P("last button: placing", construction.active)
			P("off", T4RulesSet("touch", "off"), G.on, "window", G.window, "errors", G.errors, G.last_error)
		end,
	},
}
