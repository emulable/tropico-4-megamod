-- Campaign start to finish: journal, avatar screens, intro movie with subtitles and skip hint, mission start,
-- then the in-game menu with its save and load dialogs (nothing is saved).
return {
	width = 8192, height = 4320, windowed = false, scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			h.click_id("idNewGame") Sleep(1500)
			h.shot("play_menu")
			h.click_id("idCampaign")
			h.wait_dialog("PresidenteJournal", 40000) Sleep(2500)
			h.shot("journal")
			h.click_id("idPlayBtn")
			h.wait_dialog("SelectAvatarDlg", 40000) Sleep(2500)
			h.click_id("idForward") Sleep(4000)       -- "Custom Avatar" is selected first
			h.shot("avatar_creation")
			h.click_id("idBack") Sleep(2500)
			h.click(point(560, 318)) Sleep(1500)      -- second row of the list: a predefined avatar
			h.shot("avatar_predefined")
			h.click_id("idForward")
		end,
		function(h) -- intro movie
			local movie = h.wait_dialog("FullscreenMovieDlg", 40000)
			if not movie then return end
			Sleep(3000)
			local subs = rawget(movie, "idSubtitles")
			print("[UI4K] TEST: subtitles control " .. tostring(subs and subs.box) .. " text '" .. tostring(subs and rawget(subs, "text")) .. "'")
			if subs then subs:SetText("A test subtitle, long enough to wrap onto a second line when the movie's subtitle box is as narrow as it is meant to be.") end
			Sleep(1200)
			h.shot("movie_subtitle")
			h.click(point(960, 400)) Sleep(1200)      -- first click only shows the skip hint
			h.texts("movie with skip hint", 20)
			h.shot("movie_skip_hint")
			h.click(point(960, 400))                  -- second click skips
			for i = 1, 60 do
				Sleep(500)
				if not GetDialog("FullscreenMovieDlg") then break end
			end
			print("[UI4K] TEST: movie closed: " .. tostring(not GetDialog("FullscreenMovieDlg")) .. ", map " .. tostring(GetMap()))
		end,
		function(h) -- mission start
			Sleep(7000)
			h.shot("mission_start") h.texts("mission start", 90)
		end,
		function(h) -- in-game menu, save and load dialogs
			h.click_id("idOK") Sleep(2000)            -- close the mission briefing
			h.shot("mission_task")
			for i = 1, 6 do                           -- close whatever else pops up, until the menu opens
				h.click_id("idMainMenu") Sleep(2000)
				if GetDialog("InGameMainMenuWizard") then break end
				h.click_id("idOK") Sleep(2000)
			end
			print("[UI4K] TEST: " .. h.wizard_state("InGameMainMenuWizard"))
			h.shot("ingame_menu") h.texts("in-game menu", 200)
		end,
		function(h)
			local wiz = GetDialog("InGameMainMenuWizard")
			if not wiz then print("[UI4K] TEST: in-game menu did not open") return end
			wiz:ActivateState("idSave") Sleep(2500)
			print("[UI4K] TEST: " .. h.wizard_state("InGameMainMenuWizard"))
			h.shot("save_dialog") h.texts("save dialog", 200)
			wiz:ActivateState("idLoad") Sleep(2500)
			print("[UI4K] TEST: " .. h.wizard_state("InGameMainMenuWizard"))
			h.shot("load_dialog") h.texts("load dialog", 200)
			wiz:ActivateState("idOptions") Sleep(2500)
			h.shot("ingame_options")
			wiz:ActivateState("idMenu") Sleep(1500)
		end,
	},
}
