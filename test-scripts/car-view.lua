-- How evenly the view moves through the eyes of somebody in a car and on foot: speeds frame by frame, of the car as the game
-- draws it and of the view. Saves nothing.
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
			local G = g_T4WALK
			terminal.IsKeyPressed = function() return false end
			terminal.desktop.inactive = false
			SetActiveSpeedIdx(2)
			local function pick(in_car)
				for _, c in ipairs(GetObjects{ classes = "Citizen", area = "realm" }) do
					local thing = in_car and IsValid(c.car) and c.car or not in_car and not IsValid(c.car) and not IsValid(c.holder) and c
					if thing and thing:GetPos() ~= InvalidPos() then
						local a = thing:GetVisualPos() Sleep(120)
						if IsValid(thing) and thing:GetPos() ~= InvalidPos() and point(thing:GetVisualPos():x() - a:x(), thing:GetVisualPos():y() - a:y()):Len() > (in_car and 60 or 8) then return c, thing end
					end
				end
			end
			for _, in_car in ipairs{ true, false, true } do
				local who, thing = pick(in_car)
				if who then
					local at = thing:GetPos()
					local z = terrain.GetHeight(at)
					cameraRTS.SetCamera(point(at:x() + 3000, at:y() + 3000, z + 4000), point(at:x(), at:y(), z), 0) Sleep(200)
					P(in_car and "car" or "foot", who.class, who.command, "started", G.begin(who))
					for i = 1, 60 do if not G.state or G.state.phase == "on" then break end Sleep(100) end
					local own, view, times, turns, last = {}, {}, {}, {}
					local S = G.state
					while S and G.state == S and #times < 90 do
						local t = (IsValid(who.car) and who.car or who)
						if S.place ~= (in_car and "car" or "foot") or not IsValid(t) or t:GetPos() == InvalidPos() then break end
						local p = t:GetVisualPos()
						local now = { p:x(), p:y(), S.x, S.y, S.now, S.cam_fine }
						if last and now[5] > last[5] then
							local dt = now[5] - last[5]
							own[#own + 1] = point(now[1] - last[1], now[2] - last[2]):Len() * 1000 / dt
							view[#view + 1] = point((now[3] - last[3]) / 4, (now[4] - last[4]) / 4):Len() * 1000 / 16 / dt
							times[#times + 1] = dt
							turns[#turns + 1] = (now[6] - last[6]) * 1000 / 64 / 60 / dt
						end
						last = now
						WaitNextFrame()
					end
					P("frame times", table.concat(times, " "))
					P("thing cm/s", table.concat(own, " "))
					P("view cm/s", table.concat(view, " "))
					P("turn deg/s", table.concat(turns, " "))
					h.shot(in_car and "car" or "foot")
					if G.state then G.leave() for i = 1, 40 do if not G.state then break end Sleep(100) end end
					Sleep(400)
				else P(in_car and "car" or "foot", "nobody") end
			end
			P("end errors", G.errors, G.last_error)
		end,
	},
}
