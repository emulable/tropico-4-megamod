-- Arabic test: the main screens in Arabic, laid out from right to left. Needs arabic/t4rtl.lua in the game's script folders.
return {
	scenario = "screens", ui_size = 1080, rtl = { mirror = true, texts = true },
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			tour(h, say, "ar", "menu")
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			-- does the mirrored mouse hit what the picture shows? there and back for places in view, and on the minimap
			local function off(a, b) return a:Dist2D(b) / 100 end
			local W, n, worst = UIL.GetScreenSize():maxx(), 0, 0
			for _, b in ipairs(GetObjects{ classes = "Building" }) do
				local pos = b:GetPos() pos = point(pos:x(), pos:y(), terrain.GetHeight(pos))
				local s = GameToScreen(pos)
				if s and s:x() > 60 and s:x() < W - 60 and s:y() > 60 and s:y() < 1000 then
					local back = GetTerrainCursorXY(s)
					if back then n = n + 1 worst = Max(worst, off(back, pos)) end
				end
			end
			say("places in view, there and back:", n, "worst miss in metres:", worst)
			local eye, look = cameraRTS.GetPosLookAt()
			local mark = dlgGameMM:CalcObjMinimapPos(GetObjects{ class = "Palace" }[1]) + point(3, 3)
			dlgGameMM:MouseClick(mark) Sleep(400)
			local _, now = cameraRTS.GetPosLookAt()
			say("minimap: clicked the palace's mark, the view is now", off(now, GetObjects{ class = "Palace" }[1]:GetPos()), "m from it, before", off(look, GetObjects{ class = "Palace" }[1]:GetPos()))
			cameraRTS.SetCamera(eye, look, 0) Sleep(400)
			tour(h, say, "ar", "city")
			say("errors", g_T4RULES and g_T4RULES.errors, "pieces of text turned", rawget(_G, "g_T4RTL").turned)
		end,
	},
}
