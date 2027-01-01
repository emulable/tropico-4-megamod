-- How large is the ground every kind of building stands on, and how much of it is house? For the lamps on open ground
-- (mod/t4gfx.lua). One line per class: entity, its Build boxes and its scaffolding boxes, in meters. Saves nothing.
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
			local names = {}
			for name, def in pairs(g_Classes) do
				if type(def) == "table" and def.IsKindOf and def:IsKindOf("Building") and rawget(def, "category") and def.category then names[#names + 1] = name end
			end
			table.sort(names)
			local function size(entity, state, what)
				local ok, c = pcall(GetSurfacesAsBoxes, entity, state, what)
				if not ok or type(c) ~= "table" then return "?", 0 end
				local s, area = {}, 0
				for i = 1, #c - 2, 3 do
					local u, v = (c[i] - c[i + 2]):Len2D() / 100, (c[i + 1] - c[i + 2]):Len2D() / 100
					s[#s + 1] = u .. "x" .. v .. "@" .. (c[i]:x() + c[i + 1]:x()) / 200 .. "," .. (c[i]:y() + c[i + 1]:y()) / 200 .. (what == EntitySurfaces.ScafHeight and "h" .. (c[i + 2]:z() or 0) / 100 or "")
					area = area + u * v
				end
				return table.concat(s, " "), area
			end
			for _, name in ipairs(names) do
				local def = g_Classes[name]
				local entity = def:GetEntity()
				local list = ClassBuildingsLists[name]
				if list and list[1] and IsValid(list[1]) then entity = list[1]:GetEntity() end
				if IsValidEntity(entity) then
					local build, a = size(entity, "idle", EntitySurfaces.Build)
					local block, b = size(entity, "idle", EntitySurfaces.BlockPass)
					local scaf, c = size(entity, "idle", EntitySurfaces.ScafHeight)
					local lamps = g_T4GFX.lamp_places(entity, "idle")
					P("GROUND", name, "|", def.category, "|", entity, "| build", a, build, "| block", b, block, "| scaf", c, string.sub(scaf, 1, 140), "| lamps", #lamps, "| here", list and #list or 0)
				end
			end
		end,
	},
}
