-- The check for fonts that cut words off (t4fonts.lua, size_for): what each font would be set to, then the main menu in Arimo.
local WANT = { "ZzPT", "ZzAndika", "ZzArimo", "ZzCourier", "Arimo", "Atkinson Hyperlegible", "Droid Sans", "DejaVu Sans Mono", "Verdana", "Comic Sans MS" }
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			for _, f in ipairs(WANT) do
				if T4FontThere(f) and T4FontHasLetters(f) then
					local n, d, fits = g_T4FONTS.size_for(f, "fit")
					local full = g_T4FONTS.size_for(f, "larger")
					say("fit", f, "set to", n, "of", d, "usable", fits, "(larger picked:", full, ")")
				else say("fit", f, "not here, or without the letters") end
			end
			for _, e in ipairs(T4FontList()) do say("list", e.name, e.trouble or "") end
			for _, f in ipairs{ "ZzArimo", "Arimo" } do
				if T4FontThere(f) and T4FontHasLetters(f) then
					say("use", f, T4FontUse(f, "fit")) Sleep(400)
					h.click_id("idPlayBtn") Sleep(1500) h.click_id("idBack") Sleep(1200)
					terminal.desktop:Invalidate() Sleep(700) h.shot("fit_menu")
					break
				end
			end
			T4FontUse(false) say("errors", g_T4FONTS.errors)
		end,
	},
}
