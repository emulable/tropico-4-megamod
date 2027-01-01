-- The People and Politics page in Arabic, for looking at (test copy only).
return { scenario = "game", lang = "arabic", rtl = { mirror = true, texts = true }, steps = { function(h)
	local function say(s) print("[UI4K] TEST: " .. s) FlushLogFile() end
	Sleep(3000)
	for i = 1, 8 do if IsPopUpNotificationDlgOpen() then ClosePopUpNotificationDlg() Sleep(800) end end
	PopupNotificationsSuspend("test script")
	OpenDialog("T4RulesList", false, GetInGameInterface())
	Sleep(1500)
	local dlg = GetDialog("T4RulesList")
	dlg:Show("rules")
	Sleep(900)
	say("PAGE rules pages=" .. dlg.pages)
	h.shot("rules_ar")
	dlg:Close()
	say("END errors=" .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
end } }
