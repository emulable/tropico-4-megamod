-- The mod's quotes on the game's own loading screen, opened in the main menu: in the list, drawn by the game's own
-- drawing of lots, and a picture of each.
return function(h, say)
	local G = rawget(_G, "g_T4CITIZENS")
	Sleep(1500)
	local list = tips.data
	say("quotes of the mod", list.T4Quotes, "in a list of", #list, "errors", G.errors, G.last_error)
	tips.InitTips()
	local own, stars = {}, "<image ui/starsmall.tga>"
	for i = #list - 2 * (list.T4Quotes or 0) + 1, #list, 2 do own[#own + 1] = list[i] end
	local ready = {}
	for _, tip in ipairs(tips.loaded) do ready[tip] = Disentangle(tip.translation) end
	local whole, longest = 0, 0
	for _, tip in ipairs(own) do if ready[tip] == tip.text then whole = whole + 1 end end
	for _, tip in ipairs(tips.loaded) do longest = Max(longest, #ready[tip]) end
	say("ready to be shown", #tips.loaded, "ours among them, word for word", whole, "of", #own, "longest in letters", longest)
	local drawn, mine = 0, 0
	for i = 1, 3000 do
		local text = Disentangle(tips.GetNextTip())
		drawn = drawn + 1
		for _, tip in ipairs(own) do if tip.text == text then mine = mine + 1 break end end
	end
	say("drawn by lot", drawn, "ours", mine)
	LoadingScreenOpen("idLoadingScreen", "T4Quotes")
	local dlg = GetDialog(LoadingScreenGetClassById("idLoadingScreen"))
	say("loading screen", dlg and dlg.class, "place for the text", dlg and dlg.idTips.box)
	if dlg then
		for i, tip in ipairs(own) do
			for frame = 1, 5 do dlg.idTips:SetTextFrame(tip.text .. string.rep(" ", frame % 2), frame) end
			Sleep(700)
			h.shot("quote" .. i)
		end
	end
	LoadingScreenClose("idLoadingScreen", "T4Quotes")
	Sleep(500)
	say("closed", not GetDialog(LoadingScreenGetClassById("idLoadingScreen")), "errors", G.errors, G.last_error)
end
