-- How the Fonts page shows a font that may cut words off (t4fonts.lua). No font here triggers it, so two are declared to.
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			local real = T4FontFits
			T4FontFits = function(family) return family ~= "Arimo" and family ~= "DejaVu Sans Mono" end
			for _, e in ipairs(T4FontList()) do say("list", e.name, e.warn or "", e.trouble or "") end
			local w = OpenDialog("T4RulesList", false, GetInGameInterface())
			w:Show("fonts") Sleep(1500) h.shot("warn_page")
			T4FontFits = real
			say("errors", g_T4FONTS.errors, g_T4RULES.errors)
		end,
	},
}
