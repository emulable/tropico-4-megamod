-- The main menu's other screens, then the tutorial from its journal into the game.
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens", ui_size = 675,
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
		function(h) -- tutorial
			local wiz = GetDialog("MainMenuWizard")
			if not wiz then return end
			wiz:ActivateState("idTutorial")
			h.wait_dialog("PresidenteJournal", 40000) Sleep(2500)
			print("[UI4K] TEST: " .. h.wizard_state("StartTutorialWizard"))
			h.shot("tutorial_journal") h.texts("tutorial journal", 40)
			h.click_id("idPlayBtn")
			for i = 1, 80 do
				Sleep(1000)
				if GetDialog("InGameInterface") and not GetDialog("StartTutorialWizard") and not GetDialog("PresidenteJournal") then
					print("[UI4K] TEST: tutorial in game after " .. i .. " s")
					break
				end
			end
			Sleep(8000)
			h.shot("tutorial_start") h.texts("tutorial start", 120)
		end,
		function(h)
			h.click_id("idOK") Sleep(3000)
			h.shot("tutorial_next") h.texts("tutorial next", 120)
		end,
	},
}
