-- Chinese test: the main screens in Chinese. Needs chinese/t4zh.lua in the script folders (chinese/put.sh) and a Chinese font in Fonts.
return {
	scenario = "screens", ui_size = 1080, zh = true,
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			tour(h, say, "zh", "menu")
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			tour(h, say, "zh", "city")
			say("errors", g_T4RULES and g_T4RULES.errors, "texts laid out", (rawget(_G, "g_T4ZH") or {}).parsed)
		end,
	},
}
