-- The rain options and the gentle glow in the running game, on whatever new sandbox city is loaded; saves nothing.
--   1. the glow: pictures at rest, half way up, at the top and after it, and how many pictures a swell got;
--   2. "Always": rains at 1x and at the fastest speed, how many of our recordings play, silence between two of them;
--   3. a drought's sky in the middle of it, for both steps; only the sound; only the picture; back to Standard.
-- offline/rain.lua and offline/glow.lua check the same rules without the game.
local function say(s) print("[UI4K] WALK: WEATHER " .. s) FlushLogFile() end
local wrong = 0
local function check(what, ok, more) if not ok then wrong = wrong + 1 end say((ok and "right  " or "WRONG  ") .. what .. (more and " (" .. tostring(more) .. ")" or "")) end
local function until_true(f, ms) local t0 = RealTime() while not f() and RealTime() - t0 < ms do Sleep(100) end return f() end
return { scenario = "game", ui_size = 675, steps = { function(h)
	local G, R, c = g_T4GFX, g_T4RULES, DayNightCycle
	local V = R.rain_voice
	if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("weather test") end
	T4RulesPreset("standard")
	SetTimeFactor(1000)
	local function falls() return c.rain.started and hr.RainIntensity == 100 end
	local function dry() return not c.rain.started and hr.RainIntensity == 0 end

	T4RulesSet("flash", "glow")
	T4RulesSet("rain", "always")
	check("always: it rains", until_true(falls, 20000), hr.RainIntensity)
	check("always: the day is left alone", #c.forced == 0 and c.enabled, c.current)
	h.shot("0_rain_by_day")
	T4RulesSet("scene", "season")
	Sleep(3000)
	check("rainy season: rain clouds", falls() and c.current == "Rainy", c.current)
	local n = G.lightning_bursts
	check("a glow comes by itself", until_true(function() return G.lightning_bursts > n end, 40000), "fog " .. tostring(GetSceneParam("FogStart")))
	Sleep(1500)
	G.lightning_glow_every = 100000	-- (now by hand, for the pictures)
	h.shot("a_rest")
	for _, part in ipairs{ { "b_half", 512 }, { "c_top", 1024 } } do
		G.glow_light(c, part[2], { light = "lightning_glow_light", brighter = 5 }) Sleep(700) h.shot(part[1])
	end
	G.flash_off(c) Sleep(700) h.shot("d_after")
	local pictures = 0
	for i = 1, 3 do
		local frames, t0 = 0, RealTime()
		G.start_glow(c)
		while RealTime() - t0 < 700 do WaitNextFrame() frames = frames + 1 end
		pictures = pictures + frames
		Sleep(400)
	end
	say("frames drawn in 0.7 s, middle of three swells: " .. pictures / 3)
	check("glow errors", G.lightning_errors == 0, G.lightning_error)

	for _, speed in ipairs{ 1000, 8000 } do
		SetTimeFactor(speed)
		local t0, silent, longest, first = RealTime(), 0, 0, V.clock
		while RealTime() - t0 < 30000 do
			if V.channel and IsChannelPlaying(V.channel) then silent = 0 else silent = silent + 100 longest = Max(longest, silent) end
			Sleep(100)
		end
		check("speed " .. speed .. ": sound without a gap", longest <= 300, longest .. " ms, its clock moved " .. V.clock - first)
		check("speed " .. speed .. ": still raining", falls(), c.current)
	end
	SetTimeFactor(1000)

	c:StartForcedLightmodel("idDisaster", "Drought", c.PriorityDisaster, 1000)
	check("a drought's sky: the rain makes way", until_true(dry, 15000), hr.RainIntensity)
	T4RulesSet("rain", "storm")
	check("in disasters too: it rains", until_true(falls, 15000), c.current)
	h.shot("e_rain_in_drought")
	c:EndForcedLightmodel("idDisaster", 1000)
	T4RulesSet("rain", "always")
	Sleep(3000)
	check("afterwards: rain clouds again", falls() and c.current == "Rainy", c.current)
	T4RulesSet("sky", "Night")
	Sleep(5000)
	check("a night of rain", falls() and c.current == "Night", c.current)
	h.shot("f_rain_at_night")
	T4RulesSet("scene", "morningrain")
	Sleep(5000)
	check("morning rain", falls() and c.current == "Morning", c.current)
	h.shot("f_morning_rain")
	T4RulesSet("sky", "game")

	T4RulesSet("rainshow", "sound")
	check("only the sound: no drops", until_true(function() return hr.RainIntensity == 0 end, 15000), hr.RainIntensity)
	check("only the sound: heard", V.channel and IsChannelPlaying(V.channel) or false)
	check("only the sound: the day goes on", #c.forced == 0 and c.enabled, c.current)
	h.shot("g_only_sound")
	T4RulesSet("rainshow", "picture")
	check("only the picture: drops", until_true(falls, 15000), hr.RainIntensity)
	Sleep(2500)
	check("only the picture: silent", not V.channel)
	T4RulesPreset("standard")
	check("standard: dry", until_true(dry, 15000), hr.RainIntensity)
	check("standard: nothing left behind", until_true(function() return not V.channel and not V.thread end, 5000) and #c.forced == 0, #c.forced)
	check("mod errors", R.errors == 0 and not V.stopped, R.last_error)
	say((wrong == 0 and "PASS" or "FAIL") .. ", " .. wrong .. " wrong")
end } }
