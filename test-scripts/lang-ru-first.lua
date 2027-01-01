-- First person with russian texts: the mouse moved to the right must turn the view right (Arabic's screen is mirrored).
return {
	scenario = "screens", ui_size = 1080, lang = "russian",
	steps = {
		function(h)
			local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			local G = g_T4WALK
			-- (a hidden test game has no pointer of its own: the engine's, under the mirroring, is stood in for)
			local orig = rawget(_G, "g_T4RTL") and g_T4RTL.orig or g_UI4K.orig
			P("engine pointer", orig["terminal.GetMousePos"](), "as the game's scripts read it", terminal.GetMousePos())
			local px = 960
			orig["terminal.GetMousePos"] = function() return point(px, 540) end
			orig["terminal.SetMousePos"] = function() end
			terminal.desktop.inactive = false
			local road = GetObjects{ classes = "Road_X", area = "realm" }[1] or GetObjects{ classes = "RoadSpline", area = "realm" }[1]
			local pos = road:GetPos()
			local z = terrain.GetHeight(pos)
			cameraRTS.SetCamera(point(pos:x() + 3000, pos:y() + 3000, z + 4000), point(pos:x(), pos:y(), z), 0)
			G.click = pos Sleep(300)
			P("started", G.begin())
			for i = 1, 60 do if G.state and G.state.phase == "on" then break end Sleep(100) end
			if not G.state then return end
			Sleep(1500)
			local before = G.state.cam_yaw
			h.shot("ru_look_1")
			for i = 1, 10 do px = px + 30 Sleep(100) end
			Sleep(1200)
			P("pointer moved right to", px, "yaw", before, G.state.cam_yaw, "right", G.state.right, "errors", G.errors)
			h.shot("ru_look_2")
			G.leave()
			Sleep(2500)
			P("shown", "ru-first", "mode", UserActions.GetMode())
		end,
	},
}
