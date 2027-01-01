-- Shows story pop-ups and one person in the language under test (test-scripts/story-zh, -ru, -ar).
return function(h, say, tag)
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("Heaven Island 2", say, 2) then return end
	PopupNotificationsResume("test script")
	for _, name in ipairs{ "PlatformOilSpillChoice", "ArabMoney", "ElectionsLost", "FreeElections", "VolcanoRestrictionsChoice", "StartFactionDisaster_religious" } do
		ShowPopUpNotifications(name, {}, false, true)
		Sleep(1800) h.shot(tag .. "_" .. name)
		ClosePopUpNotificationDlg() Sleep(600)
	end
	Select(GetObjects{ class = "Citizen" }[7]) Sleep(1800) h.shot(tag .. "_person")
	CloseInfoPanel()
	say("shown", tag)
end
