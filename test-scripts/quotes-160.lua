-- The mod's quotes on the loading screen (3840 x 2160, UI Size 160%): test-scripts/lib/quotes.lua.
return {
	scenario = "screens", width = 3840, height = 2160, ui_size = 675,
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, go = pdofile("ui4k-dev/test-scripts/lib/quotes.lua")
			if not ok then say("quotes:", go) return end
			go(h, say)
		end,
	},
}
