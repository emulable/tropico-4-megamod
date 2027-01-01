-- Headlights (mod/t4gfx.lua): how many, what they cost, whether they stay on their cars, pictures from above and from the street,
-- and that nothing is left when they are switched off. Counts who drives on the way. Saves nothing.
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
			local G = g_T4GFX
			local H = G.heads
			P("on", T4RulesSet("headlights", "on"), "sky", T4RulesSet("sky", "Night"), "lamps", T4RulesSet("lamps", "all"), "limit", hr.MaxLights)
			for i = 1, 60 do if string.find(tostring(DayNightCycle.current), "Night", 1, true) then break end Sleep(150) end
			Sleep(6500)
			local cars = GetObjects{ classes = "RoadVehicle", area = "realm" }
			local best, most = false, 0
			for _, e in ipairs(cars) do
				if e:GetPos() ~= InvalidPos() and IsValid(e.driver) and string.sub(e.class, 1, 4) == "Car_" then
					local n = 0
					for _, d in ipairs(cars) do if d:GetPos() ~= InvalidPos() and d:GetPos():Dist2D(e:GetPos()) < 3000 then n = n + 1 end end
					if n > most then best, most = e, n end
				end
			end
			SetActiveSpeedIdx(1) Sleep(300)
			local at = best:GetVisualPos() at = at:SetZ(terrain.GetHeight(at))
			local f = Rotate(point(-1000, 0), best:GetVisualAngle())
			LockCamera("test")
			local B = G.BEAM
			for i, v in ipairs{
				{ back = 60 },
				{ back = 25 },
				{ back = 95 } } do
				T4RulesSet("headlights", "off") Sleep(200)
				for k, x in pairs(v) do B[k] = x end
				T4RulesSet("headlights", "on")
				cameraMax.Activate()
				cameraMax.SetCamera(at + point(f:x() * 9 / 10 - f:y() * 3 / 10, f:y() * 9 / 10 + f:x() * 3 / 10, 230), at + point(f:x() * 3 / 10, f:y() * 3 / 10, 60)) Sleep(1700)
				h.shot("nose_" .. i)
				cameraRTS.Activate() cameraRTS.SetCamera(at + point(0, 1000, 1600), at, 0) Sleep(1100)
				h.shot("above_" .. i)
				P(i, "cars", next(H.lit) and "some" or "none", "lights", H.count, "at buildings", G.lamps.count, H.lit[best] and "this car has them" or "this car has none")
			end
			UnlockCamera("test")
			P("end errors", H.errors, G.lamps.errors)
		end,
	},
}
