-- Arabic test: the main screens in Arabic, laid out from right to left. Needs arabic/t4rtl.lua in the game's script folders.
return {
	scenario = "screens", width = 3840, height = 2160, ui_size = 768, rtl = { mirror = true, texts = true },
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			tour(h, say, "4k", "short")
			say("errors", g_T4RULES and g_T4RULES.errors, "pieces of text turned", rawget(_G, "g_T4RTL").turned)
		end,
	},
}
