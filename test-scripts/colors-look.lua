-- The almanac's graph line colors with the game's Colorblind Mode off and on (mod\ui4k.lua, colorblind_charts), in
-- the troubled test city (test-scripts\trouble-city.lua made the file): two pages with many lines. Saves nothing. tools\savetest.sh
local function say(s) print("[UI4K] TEST: COLORS " .. s) FlushLogFile() end
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("AppData/t4trouble.sav", say, 2) then return end
			PauseGame()
			local options = AccountStorage.GeneralOptions
			local was = options.Colorblind
			for _, on in ipairs{ false, true } do
				options.Colorblind = on
				ShowAlmanac() Sleep(1500)
				local almanac = rawget(_G, "dlgAlmanac")
				for _, v in ipairs{ { "Politics", "PoliticsFactions" }, { "People", "PeopleInNeed" } } do
					almanac:SetTab(v[1]) Sleep(600)
					almanac:SetRightPage(v[2]) Sleep(900)
					local page, kind, n = almanac.right_dlg, nil, 0
					for i, b in ipairs(rawget(page, "graph_boxes") or {}) do
						local box, mark = rawget(page, b[1]), rawget(page, "idimgTick" .. string.sub(b[1], 9))
						if box and mark and (not kind or b[2] == kind) then
							kind, n = b[2], n + 1
							if not mark:GetVisible() then box:OnLButtonDown(false, "silent") end
						end
					end
					Sleep(900)
					say(v[2] .. ", Colorblind Mode " .. tostring(on) .. ": lines " .. n)
					h.shot(v[2] .. (on and "_colorblind" or "_normal"))
				end
				CloseAlmanac() Sleep(700)
			end
			options.Colorblind = was
			say("END errors " .. tostring(g_UI4K and g_UI4K.errors))
		end,
	},
}
