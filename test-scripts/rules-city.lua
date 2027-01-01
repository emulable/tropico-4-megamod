-- The newer rules of the Mod Options menu in a grown city ("Heaven Island 2", loaded; nothing is saved): pollution,
-- contentment, disasters, the metro's price and who takes it, housing looks with the game's own building tool.
-- Run through tools/savetest.sh.
local function say(s) print("[UI4K] TEST: CITY " .. s) FlushLogFile() end
local ok, load_city = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
local function mean(f) local c, n = UIPlayer:GetCitizens(), 0 for i = 1, #c do n = n + f(c[i]) end return n / Max(1, #c) end
return {
	scenario = "game",
	steps = {
		function(h)
			say("loaded " .. tostring(load_city("Heaven Island 2", say, 2)))
			PopupNotificationsSuspend("city test")
			say("citizens " .. #UIPlayer:GetCitizens() .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
			local t = {}
			for _, v in ipairs{ 100, 75, 50, 25, 0, 100 } do
				T4RulesSet("pollution", v)
				PredictPollution()
				local lo, hi = Grids.PredictedPollution.grid:minmax()
				t[#t + 1] = v .. "%: worst " .. tostring(hi)
			end
			say("POLLUTION the month tends to: " .. table.concat(t, ", "))
			t = {}
			for _, v in ipairs{ 0, 10, 20, 0 } do
				T4RulesSet("happiness", v)
				t[#t + 1] = "+" .. v .. ": " .. mean(function(c) return c:GetOverallHappiness() end) .. " (housing " .. mean(function(c) return c:GetHappiness("Housing") end) .. ")"
			end
			say("CONTENTMENT on average: " .. table.concat(t, ", ") .. "; counted as a cheat " .. tostring(AreAnyCheatsUsed()))
			-- disasters: the routine that starts them is watched, so that none really comes
			local real, n = Disasters.Drought, 0
			Disasters.Drought = function() n = n + 1 end
			local function try(mission) local e = CEDisaster:new() e.Type = "Drought" e.Duration = 1 e:Exec(mission, false, "RandomEvents") return n end
			T4RulesSet("disasters", "game") local a = try(false)
			T4RulesSet("disasters", "off") local b = try(false)
			local was = GameType
			GameType = "Campaign" local c = try({ seq_list = {}, Error = function() end })
			GameType = was
			T4RulesSet("disasters", "game") local d = try(false)
			Disasters.Drought = real
			say("DISASTERS begun: as set up " .. a .. ", off " .. b .. ", off but a mission's own " .. c .. ", as set up again " .. d .. " (1 1 2 3 is right)")
			t = {}
			for _, v in ipairs{ "game", "less", "game" } do
				T4RulesSet("travel", v)
				t[#t + 1] = v .. ": station " .. GetMoneyCost("MetroStation", UIPlayer) .. ", a car must save " .. UseCarThreshold / 100 .. " m"
			end
			say("GETTING AROUND: " .. table.concat(t, "; ") .. "; stations now " .. #(ClassBuildingsLists.MetroStation or {}))
		end,
		function(h) -- looks, with the tool the build menu opens and its own "place" routine
			UIPlayer:Payment(9000000, false, "other_income")
			T4RulesSet("ground", "all")
			local W, H = terrain.GetMapSize()
			for _, base in ipairs{ "Tenement", "Apartment", "Condominium" } do
				local list = ClassLeafDescendantsList(base)
				for _, v in ipairs{ "game", "vary", "color" } do
					T4RulesSet("looks", v)
					local got = {}
					construction.last_classes[list] = nil
					StartConstruction(list)
					for tries = 1, 900 do
						if not construction.class_list or #got >= 7 then break end
						construction:UpdatePos(true, point(AsyncRand(W), AsyncRand(H)))
						if construction.can_place then
							got[#got + 1] = string.match(construction.class.class, "%d+$")
							construction:PlaceAction()
						end
					end
					construction:Inactivate()
					say("LOOKS " .. base .. ", " .. v .. ": " .. table.concat(got, " "))
					Sleep(1)
				end
			end
			-- the player's own choice of a look still works, a gray one too
			T4RulesSet("looks", "color")
			local list = ClassLeafDescendantsList("Tenement")
			StartConstruction(list)
			local t = {}
			for i = 1, 5 do construction:ClassListNextIdx() t[i] = string.match(construction.class.class, "%d+$") end
			construction:Inactivate()
			say("LOOKS, five times the ] key: " .. table.concat(t, " "))
			T4RulesSet("looks", "game")
			T4RulesSet("ground", "game")
			say("nothing left in the tool: " .. tostring(rawget(construction, "Place") == nil and rawget(construction, "Activate") == nil))
			say("END errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
