-- The tutorial: from the main menu through its journal into the game, then the first hints.
return {
	width = false, scenario = "screens",
	steps = {
		function(h)
			local wiz = GetDialog("MainMenuWizard")
			if not wiz then print("[UI4K] TEST: no MainMenuWizard") return end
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
			h.shot("tutorial_start") h.texts("tutorial start", 140)
		end,
		function(h)
			h.click_id("idOK") Sleep(3500)
			h.shot("tutorial_next") h.texts("tutorial next", 140)
		end,
	},
}
