-- What the lamps at buildings cost, at night with the game paused: over the city, turned away from it, and at a wall that hides
-- them; with the "always draw" mark the mod sets and without it. The engine's own counter says how many lights it takes. Saves nothing.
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
			local L = g_T4GFX.lamps
			T4RulesSet("sky", "Night") T4RulesSet("lamps", "all")
			local eye0, look0 = cameraRTS.GetPosLookAt()
			for i = 1, 60 do if L.count > 150 then break end Sleep(200) end
			Sleep(2500)
			SetActiveSpeedIdx(1) Sleep(300)
			L.hold = RealTime() + 10000000 Sleep(700)	-- (the same lamps all the time, wherever the camera goes)
			P("frame limit", hr.MaxFps) hr.MaxFps = 1000
			local all = {}
			for _, l in ipairs(GetObjects{ classes = "PointLight", area = "realm" }) do all[#all + 1] = l end
			P("lamps", L.count, "point lights in the world", #all, "screen", terminal.desktop.box)
			local function mark(on) for _, l in ipairs(all) do if IsValid(l) then if on then l:SetFlags(const.gofAlwaysRenderable) else l:ClearFlags(const.gofAlwaysRenderable) end end end end
			local function burn(on) for _, l in ipairs(all) do if IsValid(l) then if on then l:SetEnumFlags(const.efVisible) else l:ClearEnumFlags(const.efVisible) end end end end
			local function time(name)
				Sleep(500)
				local t0, n = GetClock(), 0
				while GetClock() - t0 < 1500 do WaitNextFrame() n = n + 1 end
				local took = GetClock() - t0
				P(name, "frame", took * 100 / n / 100 .. "." .. took * 100 / n % 100, "ms, frames", n)
			end
			local function place(name, eye, look)
				cameraMax.SetCamera(eye, look)
				mark(true) time(name .. ": marked")
				mark(false) time(name .. ": not marked")
				burn(false) time(name .. ": lamps out")
				burn(true) mark(true) time(name .. ": marked again")
			end
			LockCamera("test") cameraMax.Activate()
			place("city", eye0, look0)
			place("turned away", eye0, eye0 + (eye0 - look0):SetZ(0))
			local home = L.count > 0 and next(L.lit)
			local at = home:GetPos() at = at:SetZ(terrain.GetHeight(at) + 165)
			place("street, toward the city", at + point(2500, 2500, 0), at)
			h.shot("street")
			place("street, away", at + point(2500, 2500, 0), at + point(5000, 5000, 0))
			cameraRTS.Activate() UnlockCamera("test")
			L.hold = false
			P("end errors", L.errors)
		end,
	},
}
