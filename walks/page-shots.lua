-- Pictures for the mod's page, taken in REAL full screen at 3840x2160: the same three views with the mod (run as
-- page-shots) and as the game ships (run as page-shots:noshim:nocursor). Takes over the screen for under a minute
-- and moves the pointer inside the game; run it only when the screen is free, with T4_MUTE=1.
-- tools\screencur.ps1 -Width 3840 -Height 2160 beside it saves the whole screen, with the pointer drawn in, each
-- time the cursor changes; so each view ends with the wait cursor switched on and off again.
local function mark(label)
	print("[UI4K] WALK: PAGE " .. os.date("%H:%M:%S") .. " " .. label)
	SetWaitMouseCursor(true) Sleep(400)
	SetWaitMouseCursor(false) Sleep(3300)
end
local function at(px, py) -- a place in hundredths of the screen: the same spot with and without the mod
	local b = terminal.desktop.box
	return point(b:maxx() * px / 100, b:maxy() * py / 100)
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "game", ui_size = 1080,
	steps = {
		function(h) -- the island with the HUD and a building's panel
			h.click_world(GetObjects{ class = "Palace" }[1]) Sleep(2000)
			terminal.SetMousePos(at(30, 62)) Sleep(500)
			mark("1 island, HUD and info panel")
			CloseInfoPanel() Sleep(400)
		end,
		function(h) -- the almanac: a page full of text
			h.click_id("idAlmanac") Sleep(2500)
			terminal.SetMousePos(at(50, 50)) Sleep(500)
			mark("2 almanac")
			CloseAlmanac() Sleep(600)
		end,
		function(h) -- the build menu
			h.rclick(at(30, 32)) Sleep(1800)
			mark("3 build menu")
			CloseBuildMenu() Sleep(600)
		end,
	},
}
