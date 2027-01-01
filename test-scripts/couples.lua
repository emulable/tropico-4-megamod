-- Same-sex couples in Mod Options (test copy only): new people follow the choice, and the two pages it touched.
return { scenario = "game", lang = "english", steps = { function(h)
	local function say(s) print("[UI4K] TEST: " .. s) FlushLogFile() end
	Sleep(3000)
	for i = 1, 8 do if IsPopUpNotificationDlgOpen() then ClosePopUpNotificationDlg() Sleep(800) end end
	PopupNotificationsSuspend("test script")

	local function share(n)	-- percent gay among n people made now
		local units = SpawnUnits(n, 20, 40, "Female")
		local gay = 0
		for i = 1, #units do if units[i].is_gay then gay = gay + 1 end end
		for i = 1, #units do DoneObject(units[i]) end
		return gay * 100 / n
	end
	say("start " .. tostring(T4RulesGet("couples")) .. " share " .. share(400))
	for _, v in ipairs{ 50, 0, 100, 20 } do
		say("set " .. v .. " " .. tostring(T4RulesSet("couples", v)) .. " share " .. share(400))
	end

	OpenDialog("T4RulesList", false, GetInGameInterface())
	Sleep(1500)
	local dlg = GetDialog("T4RulesList")
	T4RulesSet("couples", 50)
	for _, id in ipairs{ "rules", "fixes" } do
		dlg:Show(id)
		Sleep(900)
		say("PAGE " .. id .. " pages=" .. dlg.pages)
		h.shot(id)
	end
	T4RulesSet("couples", 20)
	dlg:Close()
	say("END errors=" .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
end } }
