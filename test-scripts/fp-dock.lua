-- What the game knows about the ground at a dock: land, water, the height people walk at, and where people really are. Saves nothing.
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
			for _, class in ipairs{ "Dock", "FishermansWharf", "Marina" } do
				local n = 0
				for _, b in ipairs(GetObjects{ classes = class, area = "realm" }) do
					n = n + 1
					local at = b:GetVisualPos()
					P(class, n, "at", at, "radius", b:GetRadius(), "angle", b:GetAngle() / 60, "entity", b:GetEntity())
					if n == 1 then
						for y = -5000, 5000, 1000 do
							local t = {}
							for x = -6000, 6000, 1000 do
								local p = b:GetRelativePoint(point(x, y, 0))
								p = point(p:x(), p:y())
								local g, w, k = terrain.GetHeight(p), terrain.GetWaterHeight(p), GetWalkableZ(p)
								t[#t + 1] = (g - at:z()) .. (g < w and "~" or "") .. "/" .. (k and k - at:z() or "?") .. (terrain.IsPassable(p) and "" or "x")
							end
							P("y", y, table.concat(t, "  "))
						end
						local seen = 0
						for _, c in ipairs(GetObjects{ classes = "Citizen", area = "realm" }) do
							if c:GetPos() ~= InvalidPos() and not IsValid(c.car) and not IsValid(c.holder) then
								local p = c:GetVisualPos()
								if point(p:x() - at:x(), p:y() - at:y()):Len() < 6000 and seen < 14 then
									seen = seen + 1
									P("person", c.class, "off", p:x() - at:x(), p:y() - at:y(), "height", p:z() - at:z(), "land", terrain.GetHeight(p) - at:z(), "walkable", GetWalkableZ(p) - at:z(), terrain.IsPassable(p))
								end
							end
						end
					end
				end
				P(class, "in all", n)
			end
			P("end")
		end,
	},
}
