-- The Fonts page and the page Report a Problem, with real clicks. OpenAddress only prints: nothing may open on the screen.
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			OpenAddress = function(a) say("address", #a, string.sub(a, 1, 700)) end
			CopyToClipboard = function(a) say("clipboard", #a) end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			local G = g_T4RULES
			local dlg = OpenDialog("T4RulesList")
			Sleep(700)
			dlg = G.rules_window
			dlg:Show("fonts") Sleep(700) h.shot("fonts")
			say("fonts listed", #dlg.fonts, "step list", #dlg.rows[1].rule.steps)
			for i = 2, #dlg.fonts do
				h.click(dlg.fonts[i].row.box:Center()) Sleep(700)
				say("clicked", i, T4RulesGet("font"), g_T4FONTS.current and g_T4FONTS.current.num)
				if i == 3 or i == 5 then h.shot("used_" .. i) end
			end
			T4RulesSet("font", "PT Sans Narrow") T4RulesSet("fontsize", "full") Sleep(500)
			dlg:Show("rules") Sleep(600) h.shot("segoe_full")
			T4RulesSet("fontsize", "fit") Sleep(300)
			dlg:Show("presets") Sleep(500) h.shot("segoe_presets")
			say("preset leaves the font alone", T4RulesPreset("standard"), T4RulesGet("font"))
			T4RulesSet("font", "game") Sleep(300)
			dlg:Show("report") Sleep(600) h.shot("report")
			for _, lang in ipairs{ "Russian", "German", "French" } do
				G.test_language = lang G.ask_language()
				if lang == "Russian" then T4RulesSet("font", "Andika") end
				dlg:Show("fonts") Sleep(500) h.shot("fonts_" .. lang)
				dlg:Show("report") Sleep(500) h.shot("report_" .. lang)
				T4RulesSet("font", "game")
			end
			G.test_language = nil G.ask_language()
			dlg:Show("report") Sleep(300)
			for _, p in ipairs(dlg.parts) do if p.OnButtonPressed and p.GetText then say("button", p:GetText()) p:OnButtonPressed() end end
			say("korean in Verdana", UIL.AreGlyphsValid(g_UI4K.raw_font("Verdana, 40, aa"), "\237\149\156\234\181\173"), "russian", UIL.AreGlyphsValid(g_UI4K.raw_font("Verdana, 40, aa"), "\208\159\209\128"), "russian in GnuolaneRg", UIL.AreGlyphsValid(g_UI4K.raw_font("GnuolaneRg, 40, aa"), "\208\159\209\128"))
			dlg:Close() Sleep(300)
			say("errors", G.errors, g_T4FONTS.errors)
		end,
	},
}
