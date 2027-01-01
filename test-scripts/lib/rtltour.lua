-- Goes through the main screens of the game; used by the right-to-left test scripts.  tour(h, say, tag, "menu" or "city")
local LINES = { "ﺍﻟﺮﺋﻴﺲ ﻳﺤﺐ ﺷﻌﺒﻪ، ﻭﺍﻟﺸﻌﺐ ﻳﺤﺐ ﺍﻟﺮﺋﻴﺲ.", "ﻣﺮﺣﺒﺎ ﺑﻜﻢ ﻓﻲ ﺗﺮﻭﺑﻴﻜﻮ! ﻟﺪﻳﻜﻢ 1,250 ﻣﻮﺍﻃﻨﺎ ﻭ$25,000 ﻓﻲ ﺍﻟﺨﺰﻳﻨﺔ (+15%).", "ﺧﻴﺎﺭﺍﺕ ﺍﻟﻠﻌﺒﺔ", "ﺑﻨﺎﺀ ﺳﺠﻦ (Prison) ﺑﺘﻜﻠﻔﺔ $4,000" }
local FONTS = { "GnuolaneRg, 24, aa", "Tahoma, 24, aa", "Tahoma, 24, aa, bold", "Segoe UI, 24, aa", "Arial, 24, aa", "Microsoft Sans Serif, 24, aa", "DejaVu Sans Mono, 22, aa", "DejaVu Sans Mono, 22, aa, bold" }
local function fontpage(h, say, LINES, FONTS)
	local win = Window:new(terminal.desktop)
	win:SetPos(point(0, 0)) win:SetSize(UIL.GetScreenSize():size())
	local R = rawget(_G, "g_T4RTL")
	win.Draw = function(self)
		UIL.DrawSolidRect(self.box, RGBA(240, 230, 205, 255))
		local y = 10
		for _, f in ipairs(FONTS) do
			local id = UIL.GetFontID(f)
			UIL.DrawText(f .. "  id " .. tostring(id) .. "  " .. tostring(UIL.GetFontDescription(id)), point(20, y), UIL.GetFontID("GnuolaneRg, 16, aa"), RGBA(120, 0, 0, 255)) y = y + 20
			for k, l in ipairs(LINES) do
				local size, at = UIL.MeasureText(l, id), point(k % 2 == 1 and 20 or 700, y)
				UIL.DrawSolidRect(box(at, at + size:size()), RGBA(225, 205, 160, 255))	-- the room the game keeps for this line
				UIL.DrawText(l, at, id, RGBA(0, 0, 0, 255))
				if k % 2 == 0 then y = y + Max(32, size:sizey() + 4) end
			end
			y = y + 12
		end
	end
	win:BringToFront() win:Invalidate() Sleep(800)
	h.shot("fonts")
	for _, f in ipairs(FONTS) do
		local id = UIL.GetFontID(f)
		say("font", f, "id", id, "width", UIL.MeasureText(LINES[1], id):sizex(), "height", UIL.MeasureText("", id):sizey(), "has the letters", UIL.AreGlyphsValid(id, LINES[1]), "plain letters", UIL.AreGlyphsValid(id, "\216\167\217\132"), "Russian", UIL.AreGlyphsValid(id, "\208\150"))
	end
	win:destroy()
end
return function(h, say, tag, part, lines, fonts)
	local function shot(n) h.shot(tag .. "_" .. n) end
	if part == "fonts" then return fontpage(h, say, lines or LINES, fonts or FONTS) end
	if part == "menu" then
		terminal.desktop:Invalidate() Sleep(500) shot("menu")
		local menu = GetDialog("MainMenuWizard")
		h.click_id("idPlayBtn") Sleep(1800) shot("play")
		say("menu state", h.wizard_state("MainMenuWizard"))
		h.click_id("idBack") Sleep(1200)
		return
	end
	-- (no pcall round these: a click waits inside, and Lua 5.1 cannot wait inside a pcall)
	local function step(name, open, close, wait)
		open()
		Sleep(wait or 1300) shot(name)
		if close then close() Sleep(500) end
	end
	terminal.desktop:Invalidate() Sleep(600) shot("hud")
	step("palace", function() Select(GetObjects{ class = "Palace" }[1]) end, CloseInfoPanel)
	step("farm", function() Select(GetObjects{ classes = "Farm" }[1] or GetObjects{ classes = "Building" }[5]) end, CloseInfoPanel)
	local people = GetObjects{ classes = "Citizen" }
	if part == "short" then
		PopupNotificationsResume("test script")
		step("popup", function() ShowPopUpNotifications("WorldEconomicCrisisStart", {}, false, true) end, function() ClosePopUpNotificationDlg() end, 1800)
		step("almanac", function() ShowAlmanac() dlgAlmanac:SetTab("Overview") end, CloseAlmanac, 2000)
		return
	end
	step("person", function() Select(people[7]) end, CloseInfoPanel, 1800)
	step("edicts", function() OpenEdictsDlg() end)
	step("edicts_interior", function() GetEdictsMenu():ShowCategory(3) end)
	step("edicts_foreign", function() GetEdictsMenu():ShowCategory(2) end, function() CloseEdictsDlg() end)
	step("build", function() OpenBuildMenu(point(700, 300)) end)
	step("build_government", function() GetBuildMenu():ShowCategory(3) end)
	step("build_industry", function() GetBuildMenu():ShowCategory(8) end, function() CloseBuildMenu() end)
	PopupNotificationsResume("test script")
	step("popup", function() ShowPopUpNotifications("WorldEconomicCrisisStart", {}, false, true) end, function() if IsPopUpNotificationDlgOpen() then ClosePopUpNotificationDlg() end end, 1800)
	PopupNotificationsSuspend("test script")
	step("almanac", function() ShowAlmanac() dlgAlmanac:SetTab("Overview") end, nil, 2000)
	step("almanac_people", function() dlgAlmanac:SetTab("People") end)
	step("almanac_politics", function() dlgAlmanac:SetTab("Politics") end, CloseAlmanac)
	step("gamemenu", function() OpenDialog("InGameMainMenuWizard") end, nil, 1500)
	local wiz = GetDialog("InGameMainMenuWizard")
	if not wiz then say("the game's menu did not open") return end
	step("save", function() wiz:ActivateState("idSave") end, nil, 1800)
	step("options", function() wiz:ActivateState("idOptions") end, nil, 1800)
	step("visuals", function() h.click_id("idVisualsTab") end, nil, 900)
	wiz:ActivateState("idMenu") Sleep(900)
	h.click_id("idResume") Sleep(900)
	if GetDialog("InGameMainMenuWizard") then say("the menu is still open:", h.wizard_state("InGameMainMenuWizard")) end
end
