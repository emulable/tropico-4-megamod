-- Mod Options in the main menu: the entry is there, opens, every page draws, an option can be set, Close and Back lead back.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			Sleep(1500)
			local G, menu = g_T4RULES, false
			local wizard = GetDialog("MainMenuWizard")
			menu = wizard and wizard:GetActiveDialog()
			P("menu", menu and true, "entry", menu and menu.T4RulesEntry, "errors", G.errors, G.last_error)
			if not menu then return end
			for i, id in ipairs(menu.buttons) do P("button", i, id, menu[id]:GetText(), menu[id].btn_org_pos, menu[id]:GetEnabled(), menu[id].visible) end
			h.shot("menu")
			h.click(point(menu.idPlaceholder.box:minx() + 30, menu.idPlaceholder.box:Center():y())) Sleep(900)
			local dlg = GetDialog("T4RulesList")
			P("window", dlg and true, "menu shown", menu.visible, "errors", G.errors, G.last_error)
			if not dlg then return end
			h.shot("presets")
			for i, group in ipairs(G.groups) do
				dlg:Show(group[1]) Sleep(250)
				P("page", group[1], "rows", #dlg.rows, "pages", dlg.pages, "errors", G.errors, G.last_error)
				if group[1] == "graphics" or group[1] == "mods" or group[1] == "economy" then h.shot(group[1]) end
			end
			dlg:Show("economy") Sleep(200)
			local was = T4RulesGet("travel")
			P("set", T4RulesSet("travel", "none"), T4RulesGet("travel"), "back", T4RulesSet("travel", was), T4RulesGet("travel"))
			local function files() local s = {} for i, one in ipairs(G.addon_list()) do s[i] = (one.on and "" or "-") .. one.name end return table.concat(s, ", ") end
			P("add-ons", files(), "options", G.extras, "vacation", T4RulesGet("example_vacation"), "months", rawget(_G, "TouristsVacationMonths"))
			dlg:Show("mods") Sleep(300)
			local function part(words) for i, w in ipairs(dlg.parts) do if w.GetText and w:GetText() == words then return w end end end
			local up = part("Move up")
			if up then h.click(point(up.box:minx() + 20, up.box:Center():y())) Sleep(500) end
			P("after Move up", files())
			local name = part("Second One")
			if name then h.click(point(name.box:minx() + 20, name.box:Center():y())) Sleep(500) end
			P("after a click on Second One", files(), "waiting", G.addons_waiting(G.addon_list()))
			h.shot("mods_changed")
			P("vacation", T4RulesSet("example_vacation", 18), "months", rawget(_G, "TouristsVacationMonths"), T4RulesSet("example_vacation", 11))
			h.click(dlg.idBack.box:Center()) Sleep(600)
			P("after Back: window", GetDialog("T4RulesList") and true, "menu shown", menu.visible, "speed", ActiveGameSpeedIdx, "errors", G.errors, G.last_error)
			h.click(point(menu.idPlaceholder.box:minx() + 30, menu.idPlaceholder.box:Center():y())) Sleep(600)
			dlg = GetDialog("T4RulesList")
			P("again", dlg and true)
			if dlg then h.click(dlg.idClose.box:Center()) Sleep(600) end
			P("after Close: window", GetDialog("T4RulesList") and true, "menu shown", menu.visible)
			h.shot("back")
		end,
	},
}
