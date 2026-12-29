-- Lightning, stills only, under the lighting the game uses for rain ("Rainy"): the view without a flash, with the
-- game's own flash, and with softer ones. Run as lightning-look:nogfx it shows the game's own flash without the
-- mod's graphics file (so without its Extreme / Maximum levels). New sandbox island; saves nothing.
local function say(s) print("[UI4K] WALK: LIGHTNING " .. s) FlushLogFile() end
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
			local o = DeveloperStorage.EngineOptions
			say("mod file loaded: " .. tostring(G ~= nil and G.flash_on ~= nil) .. "; options: Visibility Distance " .. tostring(o and o.ViewDistance) ..
				", Shadows " .. tostring(o and o.Shadows) .. "; engine: DistanceModifier " .. tostring(hr.DistanceModifier) .. ", ShadowmapSize " .. tostring(hr.ShadowmapSize))
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("lightning test") end
			if G then G.lightning_every = 100000 else c.rain.thunder_probability = 0 end	-- no bursts while the pictures are taken
			c:SetLightmodel("Rainy", 0)
			c:RainFadeIn(100)
			for i = 1, 40 do Sleep(500) if hr.RainIntensity == 100 then break end end
			Sleep(2500)
			say("rain " .. tostring(hr.RainIntensity) .. ", lighting " .. tostring(c.current) .. ", the rain's lighting " .. tostring(c.rain.thunder_prev_lm))
			h.shot("a_rain")
			games_flash(true) Sleep(900) h.shot("b_games_flash") games_flash(false) Sleep(900)
			if G then
				for _, s in ipairs{ 40, 30, 25, 20, 15 } do
					G.flash_on(c, s) Sleep(900) h.shot("c_flash_" .. s) G.flash_off(c) Sleep(900)
				end
				say("routine errors " .. tostring(G.lightning_errors))
			end
			h.shot("d_rain_after")
		end,
	},
}
