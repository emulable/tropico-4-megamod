-- Takes the reference pictures: the same camera spots every time, so that two versions of the mod can be laid side by
-- side. The spots are data, one file for each group, in test-scripts/views/. Saves nothing in the game.
--   bash tools/beside.sh <test copy> 8 ref-city        (or ref-aerial, ref-closeups, ref-street)
-- with T4_QUIET_SIZE=2560x1440 and the file no-limit.txt in the copy; the pictures land in shots/scripts/<name>/.
-- A view is { name, eye = { x, y, z }, at = { x, y, z } } for the free camera, or { name, street = { x, y, yaw, pitch } }
-- for first person (degrees; yaw 0 looks along x, a pitch above 0 looks up).
-- A views file with `origin` is a built set (ref-set-entertainment, ref-set-strip): its buildings and people are put up
-- first, and its views are in the set's own measure. test-scripts/lib/stage.lua says how.
-- The pictures are taken at night unless the file has `rules`: rules = { sky = "h18" } is the last sunlight of the day
-- (ref-framed, ref-set-strip-golden), "h12" is noon.
return function(group) return { scenario = "screens", steps = { function(h)
	local function P(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
	local _, set = pdofile("ui4k-dev/test-scripts/views/" .. group .. ".lua")
	local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load(set.save, P, 2) then return end
	local rules = { weather = "clear", sky = "h0", lamps = "all", lampstrength = "high" }
	for k, v in pairs(set.rules or {}) do rules[k] = v end
	for k, v in pairs(rules) do T4RulesSet(k, v) end
	ShowInGameInterface(false)
	local stage
	if set.origin then
		local _, make_stage = pdofile("ui4k-dev/test-scripts/lib/stage.lua")
		stage = make_stage(set, P)
		if set.survey then stage.survey("AppData/stage-survey.txt") end
		stage.build()	-- (while the game runs: a new building settles in with the game's next step)
		Sleep(3000)
	end
	SetActiveSpeedIdx(4) for i = 1, 200 do if g_T4GFX.night_level() >= 1000 then break end Sleep(50) end SetActiveSpeedIdx(1)
	-- another hour than the night comes with the game's own slow change of light, which stands still in a paused game
	local hour = rules.sky ~= "h0" and g_T4RULES.hours[rules.sky]
	if hour then
		SetActiveSpeedIdx(4)
		for i = 1, 600 do
			local base = LightmodelManager.base_lm
			if type(base) == "table" and string.find(tostring(rawget(base, "name")), hour.on, 1, true) == 1 then break end
			Sleep(50)
		end
		Sleep(8000)
		SetActiveSpeedIdx(1)
	end
	Sleep(5000)
	-- the game's markers (flat yellow suns, icons) have no place in a photograph
	for _, o in ipairs(GetObjects{ area = "realm" } or {}) do
		local e = IsValid(o) and tostring(o.GetEntity and o:GetEntity()) or ""
		if e == "Sun" or string.find(e, "Icon", 1, true) then o:ClearEnumFlags(const.efVisible) end
	end
	local function xyz(t) return point(t[1], t[2], t[3]) end
	-- balloons and the airship go where the view has them: each takes the place of one of its kind
	local function place_flyers(list)
		local used = {}
		for _, f in ipairs(list or {}) do
			for _, o in ipairs(GetObjects{ classes = f[1], area = "realm" } or {}) do
				if not used[o] then used[o] = true o:SetPos(point(f[2], f[3], f[4])) break end
			end
		end
	end
	Pause("refshots")
	if stage then stage.tidy() stage.people() end
	cameraMax.Activate(1)
	for _, v in ipairs(set.views) do
		if stage then v = stage.view(v) end
		if v.eye then
			local eye, at = xyz(v.eye), xyz(v.at)
			cameraMax.SetCamera(eye, at, 0) ViewPos(at) cameraMax.SetCamera(eye, at, 0)
			Sleep(3000)
			place_flyers(set.flyers)
			Sleep(700)
			h.shot(v.name)
		end
	end
	cameraRTS.Activate(1)
	Resume("refshots")
	ShowInGameInterface(true)	-- (first person does not start with the interface away; it hides it itself)
	local walk = rawget(_G, "g_T4WALK")
	for _, v in ipairs(set.views) do
		if stage then v = stage.view(v) end
		if v.street and walk then
			local s = v.street
			local pos = point(s[1], s[2])
			cameraRTS.SetCamera(point(s[1] + 3000, s[2] + 3000, terrain.GetHeight(pos) + 4000), pos:SetZ(terrain.GetHeight(pos)), 0)
			Sleep(500)
			-- (first person counts in 64ths: of a centimeter, and of an angle's minute)
			local started = walk.begin(false, { x = s[1] * 64, y = s[2] * 64, yaw = s[3] * 60 * 64, pitch = s[4] * 60 * 64 })
			if stage and walk.state then walk.state.quiet = true end	-- (a set is for photographs: without first person's help lines)
			for i = 1, 60 do if walk.state and walk.state.phase == "on" then break end Sleep(100) end
			if started and walk.state then
				Sleep(3500)
				h.shot(v.name)
				walk.leave()
				for i = 1, 60 do if not walk.state then break end Sleep(100) end
				Sleep(500)
			else
				P("first person did not start for", v.name, walk.errors, walk.last_error)
			end
		end
	end
	P("errors", g_T4GFX.lamps.errors, stage and "set errors " .. stage.errors or "")
	P("done")
end } } end
