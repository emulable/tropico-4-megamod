-- The gentle glow and the soft flash (mod/t4gfx.lua, lightning_glow and lightning_soft_up) against a pretend clock and a pretend lighting manager: how far the
-- light moves from one picture to the next, that only the brightness moves, and how often it comes in a rain.
dofile("offline/lib.lua")
local game_ms, real_ms, frame, speed, on_frame = 100000, 100000, 16, 1, nil
function GameTime() return game_ms end
function RealTime() return real_ms end
local dice = 7
function AsyncRand(n) dice = (dice * 7919 + 13) % 100003 return dice % n end
local function step(ms) real_ms, game_ms = real_ms + ms, game_ms + ms * speed end
function WaitNextFrame() step(type(frame) == "function" and frame() or frame) if on_frame then on_frame() end end
function CreateRealTimeThread(f) f() end	-- (runs to its end at once; WaitNextFrame moves the clock)
local function part(c, n) return c / n % 256 end
function GetRGB(c) return part(c, 65536), part(c, 256), part(c, 1) end
local function look(name, t) t.name = name t.ToBuf = function(self) local b = {} for k, v in pairs(self) do if k ~= "ToBuf" then b[k] = v end end return b end return t end
DataInstances = { Lightmodel = {
	Rainy = look("Rainy", { gain = RGB(151, 151, 151), sun_color = RGB(198, 201, 200), sunback_color = RGB(94, 96, 103), sun_height = 30, sun_tilt = 316, fog_start = 45, sky_color = RGB(140, 143, 88), pp_bloom_strength = 0 }),
	Lightning = look("Lightning", { gain = RGB(255, 255, 255), sun_color = RGB(255, 255, 255), sunback_color = RGB(139, 139, 139), sun_height = 90, sun_tilt = 264, fog_start = 23, sky_color = RGB(0, 0, 0), pp_bloom_strength = 56 }) } }
local rainy, shown, base = DataInstances.Lightmodel.Rainy, {}, nil
LightmodelManager = { SetBaseLightmodel = function(self, lm) base = lm end, FadeIn_Editor = function(self, buf, time) shown[#shown + 1] = { at = real_ms, buf = buf, time = time } end }
function LerpLmBuf(a, b, p) a.sun_height = a.sun_height + (b.sun_height - a.sun_height) * p / 100 end
local fog, sounds, white = 45, 0, 0
function GetSceneParam(name) return fog end
function PlaySound() sounds = sounds + 1 return 1 end
hr = { RainIntensity = 100, ViewDistanceOverride = 0 }
EngineOptionsData = nil
DefineClass.DayNightCycleClass = { advance_notify_interval = 10000, ThunderLightning = function() white = white + 1 end }
g_Classes.DayNightCycleClass = classdefs.DayNightCycleClass
dofile("mod/t4gfx.lua")
PrintedLines(function() Msg("Autorun") end)
local G = g_T4GFX
same("not on by itself", G.lightning_glow, false)
local function new_cycle() return setmetatable({ current = "Rainy", rain = { thunder_prev_lm = "Rainy", fade_start_time = game_ms, thunder_current_cooldown = 0, thunder_cooldown = 1200, thunder_probability = 20 } }, { __index = classdefs.DayNightCycleClass }) end
DayNightCycle = new_cycle()
G.lightning_glow, G.lightning_flash = true, 0

-- one swell, picture by picture
local function gain(i) return part(shown[i].buf.gain, 1) end
local hitch = 0
for _, case in ipairs{ { "60 pictures a second", 16, 590, 640 }, { "30", 33, 590, 680 }, { "12", 83, 600, 1500 }, { "4", 250, 600, 5000 },
	{ "a stutter on the way up", function() hitch = hitch + 1 return hitch == 4 and 700 or 16 end, 590, 1400 } } do
	shown, frame, base = {}, case[2], nil
	local t0 = real_ms
	G.start_glow(DayNightCycle)
	local peak, top, jump, straight, others, last = 0, 0, 0, true, true, 151
	for i = 1, #shown do
		local g, b = gain(i), shown[i].buf
		if g > peak then peak, top = g, i end
		jump = Max(jump, abs(g - last))
		last = g
		if shown[i].time ~= 0 then others = false end
		for k, v in pairs(b) do if k ~= "gain" and k ~= "sun_color" and k ~= "sunback_color" and k ~= "ToBuf" and v ~= rainy[k] then others = false end end
	end
	for i = 2, #shown do if i <= top and gain(i) < gain(i - 1) or i > top and gain(i) > gain(i - 1) then straight = false end end
	same(case[1] .. ": up once and down once", straight, true)
	same(case[1] .. ": brightest", peak >= 172 and peak <= 177, true)
	same(case[1] .. ": no jump between two pictures (" .. jump .. ")", jump <= 11, true)
	same(case[1] .. ": sun, fog and sky stay", others, true)
	same(case[1] .. ": the rain's own light at the end", shown[#shown].buf == rainy and base == rainy, true)
	local took = shown[#shown].at - t0
	same(case[1] .. ": length (" .. took .. ")", took >= case[3] and took <= case[4], true)
end

-- whole rains as the game makes them: 10 s before the light has changed the rain begins, 32.5 s later the clouds go
local function rain(times)
	frame = 16
	DayNightCycle = new_cycle()
	local c, start, glows, begun = DayNightCycle, game_ms, 0, G.lightning_bursts
	local marks = { early = false }
	fog = 40
	while game_ms - start < 45000 do
		fog = game_ms - start < 10000 and 40 or 45
		if game_ms - start >= 32500 then c.current = "Clouds" end
		hr.RainIntensity = game_ms - start >= 5000 and 100 or 50
		local n = G.lightning_bursts
		c:ThunderLightning()
		if G.lightning_bursts > n then
			marks[#marks + 1] = real_ms
			if game_ms - start < 10000 then marks.early = true end
		end
		step(Max(100 / speed, 1))
	end
	return G.lightning_bursts - begun, marks
end
for _, case in ipairs{ { 1, 1, 4 }, { 4, 1, 1 }, { 8, 1, 1 } } do
	speed = case[1]
	local least, most, near, early = 99, 0, 99999, false
	for i = 1, 40 do
		local n, marks = rain()
		least, most, early = Min(least, n), Max(most, n), early or marks.early
		for k = 2, #marks do near = Min(near, marks[k] - marks[k - 1]) end
		step(20000)
	end
	same("speed " .. speed .. ": swells in one rain (" .. least .. " to " .. most .. ")", least >= case[2] and most <= case[3], true)
	same("speed " .. speed .. ": at least five seconds apart", near >= 5000, true)
	same("speed " .. speed .. ": none while the clouds close", early, false)
end
same("thunder is heard", sounds > 0, true)
same("the game's white flash never came", white, 0)
speed, hr.RainIntensity = 1, 100

-- the day moves on in the middle of a swell: hands off from that picture on
DayNightCycle, shown = new_cycle(), {}
on_frame = function() if #shown == 5 then DayNightCycle.current = "Clouds" end end
G.start_glow(DayNightCycle)
same("day moved on: nothing more is drawn", #shown, 5)
DayNightCycle, shown = new_cycle(), {}
on_frame = function() if #shown == 5 then DayNightCycle = new_cycle() end end
G.start_glow(DayNightCycle)
same("another city: nothing more is drawn", #shown, 5)
on_frame = nil

-- a burst of flashes under way when the glow is chosen
DayNightCycle, shown = new_cycle(), {}
DayNightCycle.rain.thunder_on = true
DayNightCycle:ThunderLightning()
same("a burst under way is ended", DayNightCycle.rain.thunder_on == false and shown[1].buf == rainy, true)

-- the quick, soft flash (what the mod starts with): it fades in and out, brightness only, and no more than three begin in
-- a second
local SOFT = G.soft_flash_kind
G.lightning_glow, G.lightning_flash = false, 30
for _, case in ipairs{ { "60 pictures a second", 16, 14 }, { "30", 33, 24 }, { "144", 7, 7 } } do
	frame = case[2]
	local counts, near, jump, most, others, longest, shortest = {}, 99999, 0, 0, true, 0, 99999
	for i = 1, 60 do
		DayNightCycle, shown, base = new_cycle(), {}, nil
		G.start_glow(DayNightCycle, SOFT)
		local last, starts, n, lit = 151, {}, 0, 0
		for k = 1, #shown do
			local g = gain(k)
			if g > 151 and last == 151 then n = n + 1 starts[n] = shown[k].at end
			if g > 151 + 6 then lit = lit + 1 end	-- (a fifth of the way up: about where the eye begins to notice)
			jump, most, last = Max(jump, abs(g - last)), Max(most, g), g
			for key, v in pairs(shown[k].buf) do if key ~= "gain" and key ~= "sun_color" and key ~= "sunback_color" and key ~= "ToBuf" and v ~= rainy[key] then others = false end end
		end
		for k = 2, n do near = Min(near, starts[k] - starts[k - 1]) end
		longest, shortest = Max(longest, lit * frame / n), Min(shortest, lit * frame / n)
		counts[n] = (counts[n] or 0) + 1
		if shown[#shown].buf ~= rainy or base ~= rainy then others = false end
	end
	same("soft, " .. case[1] .. ": one, two or three flashes", counts[1] and counts[2] and counts[3] and not counts[4] and counts[1] + counts[2] + counts[3], 60)
	same("soft, " .. case[1] .. ": brightest (" .. most .. ")", most >= 178 and most <= 182, true)
	same("soft, " .. case[1] .. ": no step between two pictures larger than " .. case[3] .. " (" .. jump .. ")", jump <= case[3], true)
	same("soft, " .. case[1] .. ": sun, fog and sky stay, and the rain's light comes back", others, true)
	same("soft, " .. case[1] .. ": from one flash to the next (" .. near .. " ms)", near >= 334, true)
	same("soft, " .. case[1] .. ": what one sees of a flash (" .. shortest .. " to " .. longest .. " ms)", shortest >= 150 and longest <= 260, true)
end
frame, G.lightning_every = 16, 5
local before_soft, white_before = G.lightning_bursts, white
for i = 1, 20 do rain() step(20000) end
same("soft: bursts come by themselves in a rain", G.lightning_bursts > before_soft + 10, true)
same("soft: the game's white flash never came", white, white_before)
DayNightCycle, shown = new_cycle(), {}
DayNightCycle.rain.thunder_on = true
DayNightCycle:ThunderLightning()
same("soft: a burst of hard flashes under way is ended", DayNightCycle.rain.thunder_on == false and shown[1].buf == rainy, true)
G.lightning_glow, G.lightning_flash, G.lightning_every = true, 0, 40

-- failures: never the white flash for somebody who chose the glow or no flashes
local real_parts = GetRGB
GetRGB = function() local x return x.y end
for i = 1, 3 do G.start_glow(DayNightCycle) end
same("failures are counted", G.lightning_errors, 3)
same("the light is put back after one", shown[#shown].buf == rainy, true)
GetRGB = real_parts
DayNightCycle:ThunderLightning()
G.lightning_glow = false
DayNightCycle:ThunderLightning()
same("glow and off: dark after three failures", white, 0)
G.lightning_flash = 30
DayNightCycle:ThunderLightning()
same("soft: the game's own after three failures, as before", white, 1)
G.lightning_errors, G.lightning_flash, G.lightning_every = 0, 100, false
DayNightCycle:ThunderLightning()
same("as made: the game's own", white, 2)
report("offline/glow")
