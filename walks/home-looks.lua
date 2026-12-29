-- A picture of every look the game has for its housing blocks, each from the same side and distance.
local function say(s) print("[UI4K] WALK: HOMES " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("looks")
			T4RulesSet("ground", "all")
			local W, H = terrain.GetMapSize()
			local n, lists = 0, {}
			for _, base in ipairs{ "Tenement", "Apartment", "ApartmentModern", "Condominium", "CondominiumModern" } do
				local l = ClassLeafDescendantsList(base)
				say(base .. ": " .. table.concat(l, " "))
				for _, c in ipairs(l) do lists[#lists + 1] = c end
			end
			local x, y = W / 6, H / 6
			for _, class in ipairs(lists) do
				local at
				Cheats.Construction = true
				for try = 1, 3000 do
					x = x + 4000
					if x > W * 5 / 6 then x = W / 6 y = y + 4000 end
					if y > H * 5 / 6 then break end
					local p = point(x, y)
					local flat, z = true, terrain.GetHeight(p)
					for a = 0, 5 do local q = p + point(1800 * ((a % 3) - 1), 1800 * (a / 3 * 2 - 1)) if abs(terrain.GetHeight(q) - z) > 150 or terrain.IsPointUnderWater(q) then flat = false end end
					if flat then
						construction:Activate{ class_list = { class }, player = UIPlayer }
						construction:UpdatePos(true, p)
						if construction.can_place then at = construction.pos construction:Place() end
						construction:Inactivate()
						if at then break end
					end
				end
				Cheats.Construction = false
				if at then
					at = at:SetZ(terrain.GetHeight(at) + 500)
					cameraRTS.SetCamera(at + point(3600, 2600, 2600), at) Sleep(500)
					n = n + 1
					h.shot(class)
				end
				say(class .. " " .. tostring(at))
			end
			T4RulesSet("ground", "game")
			say("END " .. n .. " pictures, errors " .. g_T4RULES.errors)
		end,
	},
}
