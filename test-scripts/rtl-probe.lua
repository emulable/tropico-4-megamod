-- Right-to-left test, first look: which fonts have Arabic, which texts the main screens ask for, and the whole
-- interface mirrored while the texts are still English. Needs arabic/t4rtl.lua in the game's script folders.
return {
	scenario = "screens", ui_size = 1080, rtl = { mirror = false, list = true, texts = false },
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local R = rawget(_G, "g_T4RTL")
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			tour(h, say, "a", "fonts")
			tour(h, say, "a", "menu")
			R.mirror = true tour(h, say, "m", "menu") R.mirror = false
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			R.mirror = true tour(h, say, "m", "city")
			say("texts asked for:", #R.order)
			for i = 1, #R.order, 9 do say("IDS", table.concat(R.order, "|", i, Min(i + 8, #R.order))) end
			say("errors", g_T4RULES and g_T4RULES.errors)
		end,
	},
}
