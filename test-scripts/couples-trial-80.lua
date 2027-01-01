-- 40 years with Same-sex couples at 80%, then the control at the game's own 20%: test-scripts/lib/couplestrial.lua
-- Run with :nogfx:nopeople:nocitizens:nocursor; the graphics are the game's own Low preset.
return { scenario = "screens", lang = "english", options_override = { ViewDistance = "Low", Shadows = "Off", Anisotropy = "Off", Water = "Low", Grass = "Off", Postprocessing = "Off",
	RenderSize = "Medium", Antialiasing = "Off", Terrain = "Low", Clouds = "Off", CloudsShadow = "Off", Shading = "Low", Textures = "Low", Vsync = "Off" },
steps = { function(h)
	local ok, trial = pdofile("ui4k-dev/test-scripts/lib/couplestrial.lua")
	trial({ { "c80", 80, true }, { "control", 20, true } })
end } }
