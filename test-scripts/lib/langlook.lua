-- The game in one of the added languages, as t4_lang.lua puts it in (test copy only: test-scripts/lang-zh, -ru, -ar).
return function(h, say, tag)
	say("language", rawget(_G, "g_T4Tongue"), "texts", g_T4LANG.count, "font", g_T4FONTS.current and g_T4FONTS.current.family,
		"mirrored", rawget(_G, "T4Mirrored") and T4Mirrored() or false)
	h.click_id("idPlayBtn") Sleep(1500) h.click_id("idBack") Sleep(1200)
	terminal.desktop:Invalidate() Sleep(700) h.shot(tag .. "_1menu")
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("Heaven Island 2", say, 2) then return end
	PopupNotificationsResume("test script")
	ShowPopUpNotifications("PlatformOilSpillChoice", {}, false, true) Sleep(1800) h.shot(tag .. "_2popup")
	ClosePopUpNotificationDlg() Sleep(600)
	Select(GetObjects{ class = "Palace" }[1]) Sleep(1500) h.shot(tag .. "_3palace") CloseInfoPanel() Sleep(400)
	for _, o in ipairs(GetObjects{ class = "Citizen" } or {}) do Select(o) break end
	Sleep(1500) h.shot(tag .. "_4citizen") CloseInfoPanel() Sleep(400)
	h.click_id("idEdicts") Sleep(1800) h.shot(tag .. "_5edicts") CloseEdictsDlg() Sleep(500)	-- (a real click: the mouse, mirrored or not)
	h.click_id("idAlmanac") Sleep(2000) h.shot(tag .. "_6almanac") CloseAlmanac() Sleep(500)
	local w = OpenDialog("T4RulesList", false, GetInGameInterface())
	w:Show("comfort") Sleep(1500) h.shot(tag .. "_7comfort")
	say("chosen", T4RulesGet("language"), "offered", #T4LanguageList())
	T4RulesSet("language", "russian") say("after a pick", T4LanguageChosen())
	T4RulesSet("language", "game") say("and back", T4LanguageChosen())
	w:Show("fonts") Sleep(1500) h.shot(tag .. "_8page")
	say("errors", g_T4LANG.errors, g_T4FONTS.errors, g_T4RULES.errors)
	say("shown", tag)
end
