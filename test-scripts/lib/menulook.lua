-- One picture of every group of the Mod Options window, and whether each piece of text fits its place.
return function(ui)
	local function say(s) print("[UI4K] TEST: MENU " .. s) FlushLogFile() end
	return {
		scenario = "game",
		ui_size = ui,
		steps = {
			function(h)
				local G = g_T4RULES
				say(#G.rules .. " rules, errors " .. G.errors .. " " .. tostring(G.last_error))
				OpenDialog("InGameMainMenuWizard", false, GetInGameInterface()) Sleep(1200)
				h.shot("pause_menu")
				h.click(GetDialog("InGameMainMenu").id8.box:Center()) Sleep(1200)
				local dlg = GetDialog("T4RulesList")
				say("window open " .. tostring(dlg ~= nil) .. ", errors " .. G.errors .. " " .. tostring(G.last_error))
				if not dlg then return end
				local screen = UIL.GetScreenSize()
				say("window box " .. tostring(dlg.box) .. ", screen " .. tostring(screen))
				for i, group in ipairs(G.groups) do
					if dlg.group == "graphics" then h.click(dlg.idBack.box:Center()) Sleep(600) end	-- (the narrow page has no list of groups)
					h.click(dlg.links[i].box:Center()) Sleep(600)
					local tight = {}
					for _, part in ipairs(dlg.parts) do
						if part.MeasureText and part.visible then
							local text = part:GetText()
							local wide, tall = part:MeasureText(text, 100, 100, 100, part.box:sizex())
							if tall and tall > part.box:sizey() + 2 then tight[#tight + 1] = "'" .. string.sub(tostring(text), 1, 40) .. "' needs " .. tall .. " of " .. part.box:sizey() end
						end
					end
					say(group[1] .. ": shown " .. tostring(dlg.group) .. ", pages " .. dlg.pages .. ", parts " .. #dlg.parts .. ", rules " .. #dlg.rows .. (#tight > 0 and ", TIGHT " .. table.concat(tight, "; ") or ""))
					h.shot(group[1])
				end
				say("errors " .. G.errors .. " " .. tostring(G.last_error))
				h.click(dlg.idClose.box:Center()) Sleep(900)
				say("closed " .. tostring(GetDialog("T4RulesList") == nil) .. ", running " .. tostring(ActiveGameSpeedIdx ~= 1))
			end,
		},
	}
end
