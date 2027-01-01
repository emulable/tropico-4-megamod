-- The game in English with the language files there (test copy only).
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			local ok, look = pdofile("ui4k-dev/test-scripts/lib/langlook.lua")
			if not ok then say("look:", look) return end
			look(h, say, "en")
		end,
	},
}
