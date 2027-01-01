-- A machine with little video memory, simulated: the small text cache config.lua would choose (1024 x 512) and
-- config.LowGpuMemory set. The mod must leave that cache alone and draw long lines in pieces.
-- Read afterwards by tools/outline_check.py . 4/3 (2560x1440).
return {
	width = 2560, height = 1440, windowed = true, scenario = "outline", ui_size = 1080,
	config_early = { LowGpuMemory = true }, hr_early = { uiTextureWidth = 1024, uiTextureHeight = 512 },
	outline_offs = { 2 }, outline_widths = { 400, 700, 1000, 1400, 1800 }, outline_sizes = { 16, 20, 30 },
}
