-- The player's own fonts: taken in at the start, listed, and used on the screens that matter
local WANT = { "Verdana", "Georgia", "Comic Sans MS", "Segoe UI", "Droid Sans" }
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			for _, f in ipairs(T4FontList()) do say("list", f.name, f.family, f.trouble or "", f.family and T4FontHasLetters(f.family)) end
			say("no such font is there", T4FontThere("Nonesuch"), "Verdana", T4FontThere("Verdana"), "DejaVu Sans Mono", T4FontThere("DejaVu Sans Mono"))
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			local id
			local l = GetObjects{ classes = "Citizen" } for i = 1, #l do if l[i].work and l[i].home then id = l[i] break end end
			for _, f in ipairs(WANT) do
				local used = T4FontUse(f, "fit")
				say("use", f, used, G and "" or "", g_T4FONTS.current and g_T4FONTS.current.num)
				Select(id) Sleep(900)
				h.shot("font_" .. string.gsub(f, " ", ""))
			end
			T4FontUse(false) Sleep(500) h.shot("font_default") say("errors", g_T4FONTS.errors)
		end,
	},
}
