-- Does the finest grid ("Placing and turning" at Free) wear the game out? A garage is dragged about with the player's
-- tool for 50 seconds, one step of 10 cm in every single frame: each step draws the parking arrows afresh, and the
-- game dies when some 20,000 used ones wait to be cleared ("Too many GameObjectEx objects created!"). That is what
-- happened to a test that moved the tool thousands of times inside one frame. Saves nothing.
local function say(s) print("[UI4K] WALK: DRAG " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("drag test")
			local palace = GetObjects{ classes = "Palace" }[1]:GetPos()
			for _, grid in ipairs{ "free", "game" } do
				T4RulesSet("placing", grid)
				StartConstruction{ "Garage" }
				local step = grid == "free" and 10 or 300	-- one step of the grid in use
				local t0, frames, moves, last = RealTime(), 0, 0, nil
				local at = palace + point(4000, 4000)
				while RealTime() - t0 < 25000 and construction.class_list do
					local x = frames % 400
					if x > 200 then x = 400 - x end
					construction:UpdatePos(false, at + point(x * step / (grid == "free" and 1 or 20), (frames % 7) * step))
					if construction.pos ~= last then moves, last = moves + 1, construction.pos end
					frames = frames + 1
					if frames % 1000 == 0 then say(grid .. ": frame " .. frames .. ", moves " .. moves .. ", Lua memory " .. collectgarbage("count") .. " KB") end
					WaitNextFrame()
				end
				construction:Inactivate()
				say("grid " .. grid .. ": " .. frames .. " frames, " .. moves .. " moves, the tool still in hand to the end")
				Sleep(1000)
			end
			T4RulesSet("placing", "game")
			say("END errors " .. g_T4RULES.errors)
		end,
	},
}
