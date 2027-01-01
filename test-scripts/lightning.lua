-- Lightning (mod\t4gfx.lua): pictures of the same rainy view without a flash, with the game's own flash and with
-- softer ones, then how many bursts start in a minute and a half at the fastest game speed, with the mod's spacing
-- and with the game's own die. Run as lightning:nogfx it shows the game's own flash without the mod's graphics
-- levels. New sandbox island; saves nothing.
local function say(s) print("[UI4K] TEST: LIGHTNING " .. s) FlushLogFile() end
local function rain_on()
	local c = DayNightCycle
	if hr.RainIntensity < 100 and (not c.rain.started) then c:RainFadeIn(100) end
end
local function games_flash(on)
	local c = DayNightCycle
	local lm = DataInstances.Lightmodel[on and "Lightning" or c.rain.thunder_prev_lm]
	LightmodelManager:SetBaseLightmodel(lm)
	LightmodelManager:FadeIn_Editor(lm, 0)
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "game", ui_size = 675,
	steps = {
		function(h)
			local G = rawget(_G, "g_T4GFX")
			local c = DayNightCycle
			say("mod file loaded: " .. tostring(G ~= nil and G.flash_on ~= nil) .. "; routine in place: " .. tostring(rawget(DayNightCycleClass, "T4GFXLightning") == true) ..
				"; settings: flash " .. tostring(G and G.lightning_flash) .. ", every " .. tostring(G and G.lightning_every) ..
				"; options: Visibility Distance " .. tostring(DeveloperStorage.EngineOptions and DeveloperStorage.EngineOptions.ViewDistance) ..
				", Shadows " .. tostring(DeveloperStorage.EngineOptions and DeveloperStorage.EngineOptions.Shadows))
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("lightning test") end
			local keep_every = G and G.lightning_every
			if G then G.lightning_every = 100000 end	-- no bursts while the still pictures are taken
			c.rain.thunder_probability = G and c.rain.thunder_probability or 0
			say("lighting before the rain: " .. tostring(c.current) .. ", rain " .. tostring(hr.RainIntensity))
			rain_on()
			for i = 1, 40 do Sleep(500) if hr.RainIntensity == 100 then break end end
			Sleep(1500)
			say("rain " .. tostring(hr.RainIntensity) .. ", lighting " .. tostring(c.current) .. ", the rain's lighting " .. tostring(c.rain.thunder_prev_lm) ..
				", die: " .. tostring(c.rain.thunder_probability) .. " in 100 every " .. tostring(c.rain.thunder_cooldown) .. " ms")
			h.shot("a_rain")
			if G then
				for _, s in ipairs{ 100, 60, 40, 30, 20, 10 } do
					G.flash_on(c, s) Sleep(900) h.shot("b_flash_" .. s) G.flash_off(c) Sleep(900)
				end
			else
				games_flash(true) Sleep(900) h.shot("b_flash_100") games_flash(false) Sleep(900)
			end
			h.shot("c_rain_after")
			if not G then c.rain.thunder_probability = 20 return end
			-- bursts in real time, fastest speed
			SetActiveSpeedIdx(4, true)
			if IsPaused() then Resume() end
			local function count(label, every, seconds)
				G.lightning_every, G.lightning_bursts = every, 0
				local r0, g0, wet = RealTime(), GameTime(), 0
				local first
				while RealTime() - r0 < seconds * 1000 do
					Sleep(250)
					rain_on()
					if hr.RainIntensity == 100 then wet = wet + 1 end
					if not first and G.lightning_bursts > 0 then first = (RealTime() - r0) / 1000 end
				end
				say(label .. ": " .. G.lightning_bursts .. " bursts in " .. (RealTime() - r0) / 1000 .. " s of play (" .. (GameTime() - g0) / 1000 ..
					" s on the game's clock; heavy rain at " .. wet .. " of " .. seconds * 4 .. " looks; first burst after " .. tostring(first) .. " s)")
			end
			count("the mod's spacing, every " .. tostring(keep_every) .. " s", keep_every, 150)
			count("the game's own die", false, 40)
			G.lightning_every = keep_every
			say("routine errors " .. tostring(G.lightning_errors) .. (G.lightning_error and (" (" .. G.lightning_error .. ")") or "") ..
				"; time factor " .. tostring(GetTimeFactor()))
			Sleep(1500)
			h.shot("d_end")
		end,
	},
}
