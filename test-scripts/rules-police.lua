-- The police rule of the game rules menu (mod\t4rules.lua) in the downloaded city "1463_2000": robbers of the city
-- are put next to officers and run into them, two under each rule, and what becomes of each is written down.
-- Then: which camera calls move the picture in a silent run of a loaded city (for the zoom pictures).
-- Loads the save and saves nothing (run with tools/savetest.sh).
local function say(s) print("[UI4K] TEST: POLICE " .. s) FlushLogFile() end
local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
return {
	scenario = "screens",
	steps = {
		function(h)
			if not load("1463_2000", say, 2) then return end
			local cops = {}
			local all = GetObjects{ class = "Policeman" }
			for i = 1, #all do if not all[i].holder and not all[i].car and all[i]:GetLogicPos() then cops[#cops + 1] = all[i] end end
			local robbers = GetObjects{ class = "Criminal" }
			say("officers in the street " .. #cops .. " of " .. #all .. ", criminals " .. #robbers)
			local cases = {}
			for i, rule in ipairs{ "shoot", "shoot", "arrest", "arrest", "game" } do
				local r, c = robbers[i], cops[i]
				if r and c then
					T4RulesSet("police", rule)
					cases[#cases + 1] = { rule = rule, r = r, c = c, seen = {} }
					r:SetCommand(function(me)
						if me.holder then me.holder:LeadOut(me) end
						me:SetPos(c:GetPos() + point(500, 0, 0))
						me:RunFromPolice({ c })
						Sleep(30000)
					end)
					Sleep(400)
				end
			end
			T4RulesSet("police", "game")
			SetActiveSpeedIdx(3, true)
			for t = 1, 24 do
				for _, k in ipairs(cases) do
					local cmd = IsValid(k.r) and tostring(type(k.r.command) == "function" and "(test)" or k.r.command) or "gone from the map"
					if IsValid(k.r) and k.r.arrested then cmd = cmd .. ", arrested" end
					if IsValid(k.r) and k.r.death_reason then cmd = cmd .. ", died of: " .. tostring(k.r.death_reason) end
					local cop = IsValid(k.c) and tostring(k.c.command) or "gone"
					local line = "robber " .. cmd .. " / officer " .. cop
					if k.seen[#k.seen] ~= line then k.seen[#k.seen + 1] = line end
				end
				Sleep(1000)
			end
			for i, k in ipairs(cases) do say(k.rule .. " " .. i .. ": " .. table.concat(k.seen, " > ")) end
			say("END orders " .. g_T4RULES.orders .. ", errors " .. g_T4RULES.errors .. " (" .. tostring(g_T4RULES.last_error) .. ")")
		end,
		function(h)
			local function eye(label)
				local e, pos, at = camera.GetEye(), cameraRTS.GetPosLookAt()
				say("CAMERA " .. label .. ": eye " .. tostring(e) .. ", asked " .. tostring(pos) .. " looking at " .. tostring(at) .. ", zoom " .. cameraRTS.GetZoom())
			end
			local pos, at = cameraRTS.GetPosLookAt()
			local far = at + point(20000, 20000, 0)
			eye("as loaded")
			ViewPos(far) Sleep(400) eye("ViewPos 280 m away")
			ViewPos(at) Sleep(400) eye("ViewPos back")
			ViewPos(far) Sleep(1500) eye("ViewPos away again")
			cameraRTS.SetZoom(7500, 0) Sleep(300) eye("SetZoom 7500, 0")
			ViewPos(at) Sleep(1500) eye("ViewPos back, zoomed out")
			LockCamera("t4test") Sleep(200) UnlockCamera("t4test") Sleep(600) eye("lock, unlock")
			cameraRTS.Activate(1) Sleep(600) eye("Activate(1)")
			cameraMax.Activate(1) Sleep(300)
			cameraMax.SetCamera(at + point(30000, 30000, 30000), at, 0) Sleep(800) eye("cameraMax, 300 m up")
			h.shot("camera_max")
		end,
	},
}
