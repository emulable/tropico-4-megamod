-- The mod's quotes on the loading screen (1920 x 1080): walks/lib/quotes.lua.
return {
	scenario = "walk", width = 1920, height = 1080,
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] WALK: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, go = pdofile("ui4k-dev/walks/lib/quotes.lua")
			if not ok then say("quotes:", go) return end
			go(h, say)
		end,
	},
}
