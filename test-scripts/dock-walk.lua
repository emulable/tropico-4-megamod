-- First person at a dock (mod/t4walk.lua): run at its middle from every side and say where the walk ends: in the dock's own
-- coordinates, how high the ground is there, and whether the game's own people could stand there. Saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: DOCK " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", P, 2) then return end
			local G, held = g_T4WALK, {}
			terminal.IsKeyPressed = function(code) return held[code] or false end
			terminal.desktop.inactive = false
			SetActiveSpeedIdx(2)
			local bld = ClassBuildingsLists.Dock[1]
			local at, turn = bld:GetPos(), bld:GetAngle()
			local function own(x, y) local p = Rotate(point(x - at:x(), y - at:y()), -turn) return p:x() / 100, p:y() / 100 end
			P("the game's height of it", at:z() or terrain.GetHeight(at), "boxes", #(GetSurfacesAsBoxes(bld:GetEntity(), bld:GetState(), EntitySurfaces.ScafHeight) or {}) / 3)
			for a = 0, 330, 30 do
				local p = at + Rotate(point(5500, 0), a * 60 + turn)
				p = point(p:x(), p:y())
				if terrain.IsPointInBounds(p) and not terrain.IsPointUnderWater(p) then
					cameraRTS.SetCamera(point(p:x() + 3000, p:y() + 3000, 12000), point(p:x(), p:y(), terrain.GetHeight(p)), 0)
					G.click = p Sleep(200)
					G.begin()
					for i = 1, 50 do if G.state and G.state.phase == "on" then break end Sleep(100) end
					local S = G.state
					if S and S.phase == "on" then
						S.yaw = CalcOrientation(point(0, 0), point(at:x() - S.x / 64, at:y() - S.y / 64)) * 64
						local x0, y0 = own(S.x / 64, S.y / 64)
						held[38], held[16] = true, true
						local barred = 0
						for i = 1, 22 do
							Sleep(100)
							if not terrain.IsPassable(point(S.x / 64, S.y / 64)) then barred = barred + 1 end
						end
						held[38], held[16] = nil, nil
						local q = point(S.x / 64, S.y / 64)
						local x1, y1 = own(q:x(), q:y())
						P("from", a, "degrees", x0, y0, "to", x1, y1, "ground", terrain.GetHeight(q) - terrain.GetHeight(at), "people can stand there", terrain.IsPassable(q), "times where they cannot", barred, "of 22")
						Sleep(300) h.shot("from_" .. a)
						G.leave()
						for i = 1, 40 do if not G.state then break end Sleep(100) end
					else P("from", a, "did not start") end
				end
			end
			P("end errors", G.errors, G.last_error)
		end,
	},
}
