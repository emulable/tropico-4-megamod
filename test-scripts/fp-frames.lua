-- How long a frame takes: over the city, close to the ground without the mod, walking, through somebody's eyes, and in the city
-- again; and what one step of the mod's own work costs. Saves nothing.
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
			local function frames(name, time, each)
				local t0, n, last, worst, list = GetClock(), 0, GetClock(), 0, {}
				while GetClock() - t0 < time do
					WaitNextFrame()
					if each then each() end
					local now = GetClock()
					n, worst = n + 1, Max(worst, now - last)
					if n % 10 == 0 then list[#list + 1] = (now - t0) / n end
					last = now
				end
				P(name, "ms a frame", (GetClock() - t0) / Max(n, 1), "worst", worst, "so far after each ten:", table.concat(list, " "), "windows", #terminal.desktop.children, "MB", collectgarbage("count"))
			end
			local function cost(name, f)
				local t0 = GetClock()
				for i = 1, 50 do f() end
				P("50 x", name, GetClock() - t0, "ms")
			end
			local who
			for _, c in ipairs(GetObjects{ classes = "Citizen", area = "realm" }) do
				if not who and c:GetPos() ~= InvalidPos() and not IsValid(c.car) and not IsValid(c.holder) then
					local a = c:GetVisualPos() Sleep(120)
					if IsValid(c) and c:GetPos() ~= InvalidPos() and c:GetVisualPos() ~= a then who = c end
				end
			end
			local at = who:GetVisualPos()
			local z = terrain.GetHeight(at)
			cameraRTS.SetCamera(point(at:x() + 3000, at:y() + 3000, z + 4000), point(at:x(), at:y(), z), 0) Sleep(300)
			P("eyes of", who.class, G.begin(who))
			for i = 1, 60 do if not G.state or G.state.phase == "on" then break end Sleep(100) end
			frames("their eyes", 3000)
			local S = G.state
			if S and S.mind then
				S.mind:SetVisible(false) S.mind_at = RealTime() + 100000 Sleep(200) frames("the box not shown", 2000)
				S.mind:SetVisible(true) Sleep(200) frames("the box shown", 2000)
				for _, id in ipairs{ "idThoughts", "idName", "idWork" } do
					S.mind[id]:SetVisible(false) Sleep(200) frames("without " .. id, 1500) S.mind[id]:SetVisible(true)
				end
				local text = S.mind.idThoughts:GetText()
				S.mind.idThoughts:SetText("One short line.") Sleep(200) frames("one short line", 1500)
				S.mind.idThoughts:SetText(text) Sleep(200) frames("the whole text again (" .. #text .. ")", 1500)
			end
			if G.state then cost("G.frame", G.frame) cost("GetVisualPosPrecise", function() who:GetVisualPosPrecise(1) end) end
			if G.state then G.leave() for i = 1, 40 do if not G.state then break end Sleep(100) end end
			Sleep(400)
			frames("6 city at the end", 3000)
			P("end errors", G.errors, G.last_error)
		end,
	},
}
