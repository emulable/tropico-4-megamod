-- Ultrawide check: the main menu's other screens in a 3440x1440 window at UI size 160%.
return {
	width = 3440, height = 1440, windowed = true, scenario = "screens", ui_size = 675,
	steps = {
		function(h)
			local wiz = GetDialog("MainMenuWizard")
			if not wiz then print("[UI4K] TEST: no MainMenuWizard") return end
			for _, state in ipairs{ "idLoadGame", "idAchievements", "idCredits", "idOptions", "idNewGame", "idSandbox", "idExtraMissions", "idChallengesMenu" } do
				local ok, err = pcall(wiz.ActivateState, wiz, state)
				Sleep(3500)
				print("[UI4K] TEST: " .. state .. " -> " .. (ok and h.wizard_state("MainMenuWizard") or ("error " .. tostring(err))))
				h.shot(state)
				h.texts(state, 45)
				pcall(wiz.ActivateState, wiz, "idMainMenu")
				Sleep(1500)
			end
		end,
	},
}
