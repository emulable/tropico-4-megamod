-- Headlights: a cone, a soft pool of light ahead of the car, or both; which end of a car is its front. Saves nothing.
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
			T4RulesSet("sky", "Night") T4RulesSet("lamps", "off")
			for i = 1, 40 do if string.find(tostring(DayNightCycle.current), "Night", 1, true) then break end Sleep(200) end
			Sleep(5000)
			hr.EnableDeferredLight = 1
			local cars, best, most = {}, false, 0
			for _, c in ipairs(GetObjects{ classes = "RoadVehicle", area = "realm" }) do if c:GetPos() ~= InvalidPos() then cars[#cars + 1] = { car = c, was = c:GetVisualPos() } end end
			Sleep(300)
			local ahead, behind = 0, 0
			for _, e in ipairs(cars) do
				local now = e.car:GetVisualPos()
				local d = point(now:x() - e.was:x(), now:y() - e.was:y())
				local f = Rotate(point(1000, 0), e.car:GetVisualAngle())
				if d:Len() > 100 then if d:x() * f:x() / 1000 + d:y() * f:y() / 1000 > 0 then ahead = ahead + 1 else behind = behind + 1 end end
			end
			P("cars on the road", #cars, "moving toward +x", ahead, "toward -x", behind)
			local way = ahead > behind and 1 or -1
			for _, e in ipairs(cars) do
				local n = 0
				for _, d in ipairs(cars) do if d.car:GetVisualPos():Dist2D(e.car:GetVisualPos()) < 5000 then n = n + 1 end end
				if n > most then best, most = e.car, n end
			end
			SetActiveSpeedIdx(1) Sleep(400)
			local at = best:GetVisualPos()
			P("around the car", most, best.class)
			local lights = {}
			local function light(class, color, reach, power)
				local l = PlaceObject(class)
				l:SetFlags(const.gofAlwaysRenderable) l:SetShadow(false) l:SetSpecular(false) l:SetColor(color) l:SetIntensity(power) l:SetRadius{ from = 0, to = reach }
				lights[#lights + 1] = l
				return l
			end
			local WARM = RGB(255, 214, 150)
			-- back: how far behind the bumper the cone begins; apart: half the distance between two of them (0: one)
			local function dress(back, apart, wide, reach)
				for _, l in ipairs(lights) do DoneObject(l) end
				lights = {}
				for _, e in ipairs(cars) do
					local p = e.car:GetVisualPos() if not p:z() then p = p:SetZ(terrain.GetHeight(p)) end
					if p:Dist2D(at) < 6000 then
						local f = Rotate(point(way * 1000, 0), e.car:GetVisualAngle())
						local out = 290 - back
						for side = -1, 1, 2 do
							if apart > 0 or side == 1 then
								local l = light("SpotLight", WARM, reach + back, apart > 0 and 130 or 200)
								l:SetSpotAngle(wide)
								l:SetPos(point(p:x() + (f:x() * out - f:y() * side * apart) / 1000, p:y() + (f:y() * out + f:x() * side * apart) / 1000, p:z() + 80))
								l:SetAxis(point(f:y() * 4, -f:x() * 4, 0)) l:SetAngle(80 * 60)
							end
						end
					end
				end
			end
			local f = Rotate(point(way * 1000, 0), best:GetVisualAngle())
			LockCamera("test")
			for _, k in ipairs{ { "one", 0, 0, 60, 2200 }, { "set_back", 170, 0, 56, 2200 }, { "two", 0, 75, 50, 2200 }, { "two_set_back", 60, 70, 44, 2200 } } do
				dress(k[2], k[3], k[4], k[5])
				cameraRTS.Activate() cameraRTS.SetCamera(at + point(0, 1300, 1900), at, 0) Sleep(450)
				h.shot(k[1])
				cameraMax.Activate()
				cameraMax.SetCamera(at + point(f:x() * 18 / 10, f:y() * 18 / 10, 450), at + point(f:x() * 5 / 10, f:y() * 5 / 10, 60)) Sleep(450)
				h.shot(k[1] .. "_street")
			end
			for _, l in ipairs(lights) do DoneObject(l) end
			cameraRTS.Activate() UnlockCamera("test")
			P("end")
		end,
	},
}
