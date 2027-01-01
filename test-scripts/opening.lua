-- The opening screens with nothing skipped by the harness: what is on screen every half second, so that real
-- clicks sent from outside (tools\realclick.ps1) can be seen to advance them or not. Uses the saved UI size.
local function find_class(win, cls)
	for i = 1, #(win.children or {}) do
		local c = win.children[i]
		if c.class == cls then return c end
		local r = find_class(c, cls)
		if r then return r end
	end
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens", no_skip = true,
	steps = {
		function(h)
			local o = DeveloperStorage.EngineOptions
			print("[UI4K] TEST: saved options: UISize " .. tostring(o.UISize) .. ", ViewDistance " .. tostring(o.ViewDistance) ..
				", Shadows " .. tostring(o.Shadows) .. ", Preset " .. tostring(o.Preset))
			local last = ""
			for i = 1, 36 do
				local d = terminal.desktop
				local now = "logo=" .. tostring(find_class(d, "PlayLogo") ~= nil) .. " intro=" .. tostring(find_class(d, "PlayIntro") ~= nil) ..
					" menu=" .. tostring(find_class(d, "MainMenu") ~= nil)
				if now ~= last then print("[UI4K] TEST: " .. now) last = now end
				Sleep(500)
			end
		end,
	},
}
