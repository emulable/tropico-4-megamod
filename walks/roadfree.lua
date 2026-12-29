-- Roads through the painted no-go areas (mod\t4roads.lua + the exe switch): what the road tool's own full check
-- says about straight 42 m pieces all over the island with the switch off and on, then two pieces the stock rule
-- refuses are really built with the tool and photographed. Nothing is saved.
local function say(s) print("[UI4K] WALK: " .. s) end
local ERR = { ["11289"] = "junction too near", ["11290"] = "blocked by road", ["11291"] = "too short", ["11292"] = "too sharp",
	["11288"] = "objects in the way", ["11293"] = "outside map", ["11294"] = "underwater", ["11286"] = "terrain", ["15097"] = "no money" }
local function errname(e)
	if not e then return "ok" end
	return ERR[string.match(tostring(e), "%[%[(%d+)%]") or ""] or tostring(e)
end
local shift = false
local flat, hill, steep = {}, {}, {}
local function permanent_roads()
	local n = 0
	for _, r in ipairs(GetObjects{ classes = "RoadSpline", flags = const.efRoad }) do
		if r:GetFlags(const.gofPermanent) ~= 0 then n = n + 1 end
	end
	return n
end
local function build(h, tag, list, slope, tilt)
	local rc = road_construction
	local slope0, tilt0 = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
	if slope then const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope, tilt end
	-- the tool follows the real mouse pointer on its own; while the test shows a preview only its own calls count
	if not rawget(rc, "TestFrozen") then
		local update = rc.UpdatePos
		rc.TestFrozen = true
		rc.UpdatePos = function(self, force, newpos)
			if newpos then return update(self, force, newpos) end
		end
	end
	for i = 1, Min(#list, 60) do
		local c = list[i]
		const.RoadWidth = 401
		rc:UpdatePos(true, c.p1)
		if not rc.road_error and rc.snap_pos == c.p1 then
			rc:PlaceAction()
			if #rc.cursor_objects > 0 then
				rc:UpdatePos(true, c.p2)
				if not rc.road_error and rc.snap_pos == c.p2 then
					local mid = point((c.p1:x() + c.p2:x()) / 2, (c.p1:y() + c.p2:y()) / 2)
					mid = mid:SetZ(terrain.GetHeight(mid))
					say(tag .. ": piece " .. i .. " of the list, (" .. c.p1:x() .. "," .. c.p1:y() .. ") to (" .. c.p2:x() .. "," .. c.p2:y() ..
						"), climbs " .. c.dh .. " over 4200, no-go mask at its ends: " .. tostring(terrain.IsForcedImpassable(c.p1)) .. " / " ..
						tostring(terrain.IsForcedImpassable(c.p2)))
					cameraRTS.SetCamera(mid + point(5200, 5200, 5200), mid)
					-- the stock rule on the same piece, for the record
					const.RoadWidth = 400
					rc:UpdatePos(true, c.p2 + point(300, 0))
					rc:UpdatePos(true, c.p2)
					say(tag .. ": with the switch off the tool says: " .. errname(rc.road_error))
					Sleep(1500)
					h.shot(tag .. "_stock")
					const.RoadWidth = 401
					rc:UpdatePos(true, c.p2 + point(300, 0))
					rc:UpdatePos(true, c.p2)
					say(tag .. ": with the switch on the tool says: " .. errname(rc.road_error))
					Sleep(800)
					h.shot(tag .. "_preview")
					local before = permanent_roads()
					local money = UIPlayer.money
					rc:UpdatePos(true, c.p2)
					if not rc.road_error then rc:PlaceAction() end
					if #rc.cursor_objects > 0 then rc:Cancel() end
					say(tag .. ": placed; finished road pieces " .. before .. " -> " .. permanent_roads() .. ", money " .. money .. " -> " .. UIPlayer.money)
					rc:Inactivate()
					Sleep(3000)
					h.shot(tag .. "_built")
					cameraRTS.SetCamera(mid + point(-3200, 6200, 2400), mid)
					Sleep(2000)
					h.shot(tag .. "_built_low")
					cameraRTS.SetCamera(mid + point(6200, -3200, 1500), mid)
					Sleep(2000)
					h.shot(tag .. "_built_side")
					rc:Activate()
					const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
					return true
				end
				if #rc.cursor_objects > 0 then rc:Cancel() end
			end
		end
	end
	const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
	say(tag .. ": none of " .. Min(#list, 60) .. " candidates could be built through the tool")
end
return {
	scenario = "game",
	steps = {
		function(h)
			local T = rawget(_G, "g_T4ROADS")
			say("mod: " .. (T and ("exe switch " .. tostring(T.patched) .. ", ignore mask " .. tostring(T.ignore_mask)) or "not loaded") ..
				"; const.RoadWidth " .. tostring(const.RoadWidth))
			local rc = road_construction
			local real = terminal.IsKeyPressed
			terminal.IsKeyPressed = function(...)
				if (...) == const.vkShift then return shift end
				return real(...)
			end
			shift = true
			rc:Activate()
			say("after picking up the road tool: const.RoadWidth " .. tostring(const.RoadWidth))
			local obj = PlaceObject("RoadSpline")
			obj:ClearEnumFlags(const.efSurfaces + const.efVisible + const.efRoad)
			local W, H = terrain.GetMapWidth(), terrain.GetMapHeight()
			local dirs = { point(4200, 0), point(0, 4200), point(3000, 3000), point(3000, -3000) }
			local palace = GetObjects{ class = "Palace" }[1]
			local home = palace and palace:GetPos():SetInvalidZ() or point(W / 2, H / 2)
			local tab, n, t0 = {}, 0, RealTime()
			local function add(k) tab[k] = (tab[k] or 0) + 1 end
			for y = 6000, H - 6000, 4500 do
				for x = 6000, W - 6000, 4500 do
					for di = 1, 4 do
						local d = dirs[di]
						local p1 = point(x - d:x() / 2, y - d:y() / 2)
						local p2 = point(x + d:x() / 2, y + d:y() / 2)
						obj:CreateSmoothSpline(p1, d, p2, -d)
						const.RoadWidth = 400
						local e0 = errname((rc:GetPlaceError(obj, {})))
						const.RoadWidth = 401
						local e1 = errname((rc:GetPlaceError(obj, {})))
						n = n + 1
						if e1 == "terrain" then	-- too steep for the stock limits even without the mask: would 40 / 30 degrees do?
							const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = 2400, 1800
							local e2 = errname((rc:GetPlaceError(obj, {})))
							const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = 1800, 1200
							add("mask ignored and limits 40 / 30 degrees: terrain -> " .. e2)
							if e2 == "ok" then
								local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
								steep[#steep + 1] = { p1 = p1, p2 = p2, dh = dh, dist = point(x, y):Dist2D(home) }
							end
						end
						if e0 ~= "underwater" then
							add("switch off: " .. e0)
							add("switch on: " .. e1)
							if e0 ~= e1 then add("changed: " .. e0 .. " -> " .. e1) end
							if e0 == "terrain" and e1 == "ok" then
								local dh = abs(terrain.GetHeight(p1) - terrain.GetHeight(p2))
								local item = { p1 = p1, p2 = p2, dh = dh, dist = point(x, y):Dist2D(home) }
								if dh < 400 then flat[#flat + 1] = item elseif dh >= 1000 and dh < 2200 then hill[#hill + 1] = item end
							end
						end
					end
				end
				Sleep(1)
			end
			-- with the mask out of the way: how much do the real slope limits decide? (engine test only)
			local slope0, tilt0 = const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle
			local LIM = { { 1800, 1200 }, { 2100, 1500 }, { 2400, 1800 }, { 2700, 2100 }, { 2700, 2700 }, { 3600, 3000 }, { 5400, 5400 }, { 5400, 1200 }, { 1800, 5400 } }
			local lim = {}
			for i = 1, #LIM do lim[i] = { ok = 0, SteepTerrain = 0 } end
			for y = 6000, H - 6000, 4500 do
				for x = 6000, W - 6000, 4500 do
					for di = 1, 4 do
						local d = dirs[di]
						obj:CreateSmoothSpline(point(x - d:x() / 2, y - d:y() / 2), d, point(x + d:x() / 2, y + d:y() / 2), -d)
						for i = 1, #LIM do
							const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = LIM[i][1], LIM[i][2]
							local e = RoadSmoothTerrain(obj, "test") or "ok"
							if lim[i][e] then lim[i][e] = lim[i][e] + 1 end
						end
					end
				end
				Sleep(1)
			end
			const.RoadMaxSlopeAngle, const.RoadMaxTiltAngle = slope0, tilt0
			for i = 1, #LIM do
				say("RESULT mask ignored, climb limit " .. LIM[i][1] / 60 .. " deg, tilt limit " .. LIM[i][2] / 60 .. " deg: allowed " .. lim[i].ok ..
					", too steep " .. lim[i].SteepTerrain)
			end
			DoneObject(obj)
			say(n .. " pieces checked in " .. (RealTime() - t0) .. " ms")
			local keys = {}
			for k in pairs(tab) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do say("RESULT " .. k .. ": " .. tab[k]) end
			table.sort(flat, function(a, b) return a.dist < b.dist end)
			table.sort(hill, function(a, b) return a.dist < b.dist end)
			table.sort(steep, function(a, b) return a.dh > b.dh end)
			say("candidates to build: " .. #flat .. " nearly level, " .. #hill .. " climbing 13 to 28 degrees, " .. #steep .. " only with looser slope limits" ..
				(steep[1] and (" (steepest climbs " .. steep[1].dh .. " over 4200)") or ""))
		end,
		function(h) build(h, "level", flat) end,
		function(h) build(h, "climb", hill) end,
		function(h) build(h, "steep", steep, 2400, 1800) end,
		function(h)
			local rc = road_construction
			rc:Inactivate()
			T4RoadsApply()
			say("road tool closed; const.RoadWidth back to " .. tostring(const.RoadWidth) .. "; game paused: " .. tostring(IsPaused and IsPaused()))
		end,
	},
}
