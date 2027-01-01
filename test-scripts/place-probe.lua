-- "Where you may build" and "Placing and turning" (mod\t4rules.lua) in a new city, through the player's own building
-- tool: how much more of the island takes a building under each choice, then a tenement put on a spot that only that
-- choice allows (picture), and a year of play: does a door stay open, do people move in, does anybody get stuck.
-- Then houses at odd angles on the fine grid, and how long the tool thinks per mouse move. Saves nothing.
local function say(s) print("[UI4K] TEST: PLACE " .. s) FlushLogFile() end
local built = {}
local function doors(b)
	local open = 0
	for i = 1, #b.entrances do if b:IsEntranceAvailable(i) then open = open + 1 end end
	return open .. " of " .. #b.entrances
end
local function place(class, pos, angle)
	Cheats.Construction = true	-- finished at once, as with the game's own cheat
	construction:Activate{ class_list = { class }, player = UIPlayer }
	if angle then construction.angle, construction.last_angle = angle, angle end
	construction:UpdatePos(true, pos)
	local at, can = construction.pos, construction.can_place
	if can then construction:Place() end
	construction:Inactivate()
	Cheats.Construction = false
	local list = can and GetObjects{ class = class } or {}
	for i = 1, #list do if list[i]:GetPos():Dist2D(at) < 50 then return list[i], at end end
	return false, at
end
return {
	scenario = "game",
	steps = {
		function(h)
			if not rawget(_G, "T4RulesSet") then say("mod\\t4rules.lua is not loaded") return end
			PopupNotificationsSuspend("place test")
			UIPlayer:Payment(5000000, false, "other_income")
			local x, y = terrain.GetMapSize()
			local spots = {}
			while #spots < 600 do
				local p = point(AsyncRand(x), AsyncRand(y))
				if not terrain.IsPointUnderWater(p) then spots[#spots + 1] = p end
			end
			for _, class in ipairs{ "Tenement", "House" } do
				local open_before = {}
				for _, choice in ipairs{ "game", "more", "much", "all" } do
					T4RulesSet("ground", choice)
					construction:Activate{ class_list = { class }, player = UIPlayer }
					local yes, new, c0 = 0, {}, GetClock()
					for i = 1, #spots do
						construction:UpdatePos(true, spots[i])
						if construction.can_place then
							yes = yes + 1
							if not open_before[i] then open_before[i] = true new[#new + 1] = i end
						end
					end
					local ms = GetClock() - c0
					construction:Inactivate()
					say(class .. ", " .. choice .. ": " .. yes .. " of " .. #spots .. " places, " .. #new .. " of them new; " .. ms .. " ms for all; the game's table after it: " .. tostring(const.PlaceMaxHeightDiversionPer[class]))
					-- up to three on the new spots of each choice
					for k = 1, Min(3, #new) do
						local b, at = place(class, spots[new[k]])
						if b then
							built[#built + 1] = { b = b, choice = choice, class = class }
							if k == 1 then
								cameraRTS.SetCamera(at + point(4500, 4500, 4500), at) Sleep(1500)
								h.shot(class .. "_" .. choice)
							end
						else
							say("  not placed at " .. tostring(at))
						end
					end
					Sleep(1)
				end
			end
			T4RulesSet("ground", "game")
			for i = 1, #built do say("built " .. built[i].class .. " under '" .. built[i].choice .. "': doors open " .. doors(built[i].b)) end
		end,
		function(h)
			for _, choice in ipairs{ "game", "finer", "free" } do
				T4RulesSet("placing", choice)
				construction:Activate{ class_list = { "House" }, player = UIPlayer }
				local seen, base = {}, point(construction.pos:x(), construction.pos:y())
				for i = 0, 29 do construction:UpdatePos(true, base + point(i * 10, 0)) seen[tostring(construction.pos)] = true end
				local n = 0
				for _ in pairs(seen) do n = n + 1 end
				local a0 = construction.angle
				construction:StepRotate(1)
				say("PLACING " .. choice .. ": 3 m of pointer travel give " .. n .. " positions, one turn is " .. (construction.angle - a0 + 360) % 360 .. " degrees")
				construction:Inactivate()
			end
			-- a row of houses at odd angles
			T4RulesSet("placing", "free")
			local x, y = terrain.GetMapSize()
			local n, first = 0
			for try = 1, 400 do
				local p = point(AsyncRand(x), AsyncRand(y))
				if n >= 6 then break end
				if not terrain.IsPointUnderWater(p) then
					local b, at = place("House", p, 5 + n * 25)
					if b then
						n = n + 1
						built[#built + 1] = { b = b, choice = "angle " .. (5 + (n - 1) * 25), class = "House" }
						if n == 1 then first = at end
					end
				end
			end
			if first then cameraRTS.SetCamera(first + point(3000, 3000, 3000), first) Sleep(1500) h.shot("angle") end
			T4RulesSet("placing", "game")
			say("houses at odd angles: " .. n)
		end,
		function(h)	-- a year of play
			local docks = GetObjects{ classes = "Dock" }
			for i = 1, 60 do SpawnImmigrant(docks[1 + i % #docks]) end
			local m0, r0 = GameTime() / MonthLength, RealTime()
			while GameTime() / MonthLength - m0 < 14 and RealTime() - r0 < 90000 do
				if GetTimeFactor() ~= 16000 then SetTimeFactor(16000) end
				if IsPaused() then for k = 1, 5 do if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end end if IsPaused() then Resume() end end
				Sleep(200)
			end
			SetTimeFactor(1000)
			say("played " .. (GameTime() / MonthLength - m0) .. " months, people " .. #UIPlayer:GetCitizens() .. ", without a home " .. tostring(GetHomelessCount and GetHomelessCount()))
			for i = 1, #built do
				local o = built[i]
				if IsValid(o.b) then
					local inside = 0
					for _, t in ipairs(o.b.tenants or {}) do if t.holder == o.b then inside = inside + 1 end end
					say(o.class .. " (" .. o.choice .. "): families " .. #(o.b.tenants or {}) .. " of " .. tostring(o.b.num_families) .. ", at home now " .. inside .. ", doors open " .. doors(o.b))
				else
					say(o.class .. " (" .. o.choice .. "): gone")
				end
			end
			say("END errors " .. tostring(g_T4RULES.errors) .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
