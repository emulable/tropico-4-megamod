-- Mod Options, "Private cars" at None: who still drives, five game minutes in; then a look at the streets. Saves nothing.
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
			local function who(what)
				local n, all = {}, 0
				for _, car in ipairs(GetObjects{ classes = "RoadVehicle", area = "realm" }) do
					local d = car.driver
					local k = IsValid(d) and (d.class .. (d:IsKindOf("Tourist") and " (tourist)" or d.working_car and " (work car) " .. tostring(d.command) or "")) or "nobody"
					n[k] = (n[k] or 0) + 1 all = all + 1
				end
				local list = {}
				for k, v in pairs(n) do list[#list + 1] = k .. " " .. v end
				table.sort(list)
				P(what, "cars", all, ":", table.concat(list, ", "))
			end
			who("before")
			local started, trip = {}, Unit.DriveTo
			for _, class in pairs(g_Classes) do
				if type(class) == "table" and rawget(class, "DriveTo") == trip then
					class.DriveTo = function(self, ...)
						local k = self.class .. " " .. tostring(self.command) .. (self.working_car and " work car" or "") .. (self:IsKindOf("Tourist") and " tourist" or "")
						started[k] = (started[k] or 0) + 1
						return trip(self, ...)
					end
				end
			end
			P("none", T4RulesSet("travel", "none"), "errors", g_T4RULES.errors)
			SetActiveSpeedIdx(4)
			for i = 1, 5 do
				Sleep(8000) who("after " .. i * 32 .. " s")
				if i == 2 then for k in pairs(started) do started[k] = nil end end	-- (from here on: nobody left who was driving before)
			end
			local list = {}
			for k, v in pairs(started) do list[#list + 1] = k .. " = " .. v end
			table.sort(list)
			for _, one in ipairs(list) do P("trip", one) end
			P("errors", g_T4RULES.errors, g_T4RULES.last_error)
			h.shot("streets")
		end,
	},
}
