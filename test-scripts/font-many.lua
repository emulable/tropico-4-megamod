-- Every font in the player's folder: taken in or not and why, drawn once in all letters, and the Fonts page with its notes.
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			OpenAddress = function() end
			local G, used, refused = g_T4FONTS, 0, 0
			for _, e in ipairs(G.own) do
				if e.trouble then refused = refused + 1 say("refused", e.file, e.trouble, e.detail or "") else used = used + 1 end
			end
			say("files", #G.own, "used", used, "refused", refused)
			local notes = io.listfiles(G.own_dir, "*" .. G.note_end, "recursive") or {}
			say("notes", #notes, notes[1])
			for _, f in ipairs(T4FontList()) do
				if f.family and not f.trouble then say("list", f.name, T4FontThere(f.family), T4FontHasLetters(f.family)) end
			end
			local dlg = OpenDialog("T4RulesList") Sleep(700)
			dlg = g_T4RULES.rules_window
			dlg:Show("fonts") Sleep(900) h.shot("fonts_1")
			local n = 0
			for _, f in ipairs(T4FontList()) do	-- each of them in use for a moment, on a page full of text
				if f.own and f.family and not f.trouble then
					T4RulesSet("font", f.family) n = n + 1
					if not (G.current and G.current.family == f.family) then say("not in force", f.family) end
					dlg:Show("rules") Sleep(120)
					if n % 12 == 0 then h.shot("use_" .. n) end
				end
			end
			say("drawn", n)
			T4RulesSet("font", "game") Sleep(200)
			dlg:Close() Sleep(200)
			say("errors", g_T4RULES.errors, G.errors)
		end,
	},
}
