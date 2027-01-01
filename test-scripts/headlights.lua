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
			SetActiveSpeedIdx(1) Sleep(300)	-- (in a pause all lights come on at once; else the pictures show the first few of them)
			P("on", T4RulesSet("headlights", "on"), "sky", T4RulesSet("sky", "Night"), "lamps", T4RulesSet("lamps", "all"), "limit", hr.MaxLights)
			Sleep(2000) SetActiveSpeedIdx(2)
			for i = 1, 60 do if string.find(tostring(DayNightCycle.current), "Night", 1, true) then break end Sleep(150) end
			Sleep(3500)
			-- who is on the road
			local who, all = {}, 0
			local cars = GetObjects{ classes = "RoadVehicle", area = "realm" }
			for _, c in ipairs(cars) do
				if IsValid(c.driver) and c:GetPos() ~= InvalidPos() then
					local d = c.driver
					local k = d.class .. (d.command_name and " " .. tostring(d.command_name) or "")
					who[k] = (who[k] or 0) + 1 all = all + 1
				end
			end
			local list = {}
			for k, n in pairs(who) do list[#list + 1] = { k, n } end
			table.sort(list, function(a, b) return a[2] > b[2] end)
			for i = 1, #list do list[i] = list[i][1] .. " " .. list[i][2] end
			P("on the road", all, "of", #cars, ":", table.concat(list, ", "))
			-- the busiest spot
			local best, most = false, 0
			for _, e in ipairs(cars) do
				if e:GetPos() ~= InvalidPos() and IsValid(e.driver) then
					local n = 0
					for _, d in ipairs(cars) do if d:GetPos() ~= InvalidPos() and d:GetPos():Dist2D(e:GetPos()) < 4000 then n = n + 1 end end
					if n > most then best, most = e, n end
				end
			end
			local at = best:GetVisualPos() at = at:SetZ(terrain.GetHeight(at))
			local function state(name)
				local n, three, off, worst = 0, 0, 0, 0
				for car, e in pairs(H.lit) do
					n = n + 1 if e.two then three = three + 1 end
					local d = e.one:GetVisualPos():Dist2D(car:GetVisualPos())
					worst = Max(worst, d)
				end
				P(name, "cars lit", n, "with two beams", three, "lights", H.count, "at buildings", G.lamps.count, "farthest from its car", worst, "cm, errors", H.errors, G.lamps.errors)
			end
			local function frames(name)
				local t0, n = GetClock(), 0
				while GetClock() - t0 < 1500 do WaitNextFrame() n = n + 1 end
				P(name, "frame", (GetClock() - t0) * 10 / n, "tenths of a ms")
			end
			cameraRTS.SetCamera(at + point(0, 1500, 2200), at, 0) Sleep(1800)
			state("close") h.shot("close") frames("close, on")
			local t0 = GetClock()
			for i = 1, 200 do G.beams_tick(0) end
			P("200 x following the cars", GetClock() - t0, "ms")
			t0 = GetClock()
			for i = 1, 50 do H.next = false G.beams_tick(0) end
			P("50 x choosing the cars", GetClock() - t0, "ms")
			cameraRTS.SetCamera(at + point(0, 6000, 7000), at, 0) Sleep(2200)
			state("city") h.shot("city") frames("city, on")
			-- on the street, before a car's nose
			local f = Rotate(point(-1000, 0), best:GetVisualAngle())
			SetActiveSpeedIdx(1) Sleep(300)
			at = IsValid(best) and best:GetPos() ~= InvalidPos() and best:GetVisualPos() or at
			f = IsValid(best) and Rotate(point(-1000, 0), best:GetVisualAngle()) or f
			at = at:SetZ(terrain.GetHeight(at))
			LockCamera("test") cameraMax.Activate()
			cameraMax.SetCamera(at + point(f:x() * 11 / 10 - f:y() * 3 / 10, f:y() * 11 / 10 + f:x() * 3 / 10, 260), at + point(f:x() * 3 / 10, f:y() * 3 / 10, 60)) Sleep(1500)
			state("street") h.shot("nose")
			cameraMax.SetCamera(at + point(-f:x(), -f:y(), 330), at + point(f:x() * 9 / 10, f:y() * 9 / 10, 60)) Sleep(1200)
			h.shot("behind")
			cameraRTS.Activate() UnlockCamera("test")
			SetActiveSpeedIdx(2)
			T4RulesSet("headlights", "off") Sleep(600)
			P("off: lights", H.count, "spotlights in the world", #GetObjects{ classes = "SpotLight", area = "realm" }, "lit", next(H.lit) and "some" or "none")
			P("end errors", H.errors, G.lamps.errors)
		end,
	},
}
