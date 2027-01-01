-- The cheats on one page (mod\t4rules.lua, T4CheatsList) in a new sandbox city: CHEATS in the pause menu opens it
-- without a question, every cheat of the game's list is on it once, nothing overlaps or leaves the frame, a cheat
-- clicked with a real click does what the game's does and no line moves, Esc closes it and the game runs on; and
-- the game's own window opens when the one-page list is off or fails. Saves nothing.
local function say(s) print("[UI4K] TEST: CHEATS " .. s) FlushLogFile() end
local function pause_menu()
	OpenDialog("InGameMainMenuWizard", false, GetInGameInterface()) Sleep(1200)
	return GetDialog("InGameMainMenu")
end
local function places(dlg)
	local t = {}
	for i = 1, #dlg.rows do t[i] = tostring(dlg.rows[i].name.box) end
	return table.concat(t, ";")
end
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			local G = rawget(_G, "g_T4RULES")
			local menu = pause_menu()
			if not menu then say("no pause menu") return end
			h.click(menu.id7.box:Center()) Sleep(1200)
			local dlg = GetDialog("T4CheatsList")
			say("after one click on CHEATS: the page is open " .. tostring(dlg and true or false) .. ", a question is shown " .. tostring(next(g_OpenMessageBoxes) ~= nil) ..
				", pause menu gone " .. tostring(GetDialog("InGameMainMenuWizard") == nil) .. ", cheated mark " .. tostring(UIPlayer.has_cheated) .. ", errors " .. tostring(G.errors) .. " " .. tostring(G.last_error))
			if not dlg then h.shot("cheats_failed") return end
			h.shot("cheats_page")
			-- every cheat once; texts inside their boxes; boxes inside the frame and clear of each other
			local seen, missing, bad, screen = {}, {}, {}, UIL.GetScreenSize()
			for i = 1, #dlg.rows do seen[dlg.rows[i].cheat.id] = (seen[dlg.rows[i].cheat.id] or 0) + 1 end
			for i = 1, #CheatCodes do if seen[CheatCodes[i].id] ~= 1 then missing[#missing + 1] = CheatCodes[i].id end end
			for i = 1, #dlg.rows do
				local a = dlg.rows[i]
				local w, tall = a.name:MeasureText(a.name:GetText(), 100, 100, 100, 1000)
				if w > a.name.box:sizex() or tall > a.name.box:sizey() + 2 then bad[#bad + 1] = a.cheat.id .. " name " .. w .. "x" .. tall .. " in " .. a.name.box:sizex() .. "x" .. a.name.box:sizey() end
				w, tall = a.desc:MeasureText(a.desc:GetText(), 100, 100, 100, a.desc.box:sizex())
				if tall > a.desc.box:sizey() + 2 then bad[#bad + 1] = a.cheat.id .. " text " .. tall .. " in " .. a.desc.box:sizey() end
				if a.name.box:maxy() > dlg.idClose.box:miny() then bad[#bad + 1] = a.cheat.id .. " too low" end
				for j = i + 1, #dlg.rows do
					local b = dlg.rows[j]
					if a.page == b.page and a.name.box:minx() == b.name.box:minx() and a.desc.box:maxy() > b.name.box:miny() + 4 and a.desc.box:miny() < b.name.box:maxy() - 1 then bad[#bad + 1] = a.cheat.id .. " over " .. b.cheat.id end
				end
			end
			say(#dlg.rows .. " lines for " .. #CheatCodes .. " cheats on " .. dlg.pages .. " page(s); missing or double '" .. table.concat(missing, " ") .. "'; badly placed '" .. table.concat(bad, "; ") ..
				"'; window " .. tostring(dlg.box) .. " on a screen of " .. tostring(screen))
			-- real clicks
			local function row(id) for i = 1, #dlg.rows do if dlg.rows[i].cheat.id == id then return dlg.rows[i] end end end
			local before, money = places(dlg), UIPlayer.money
			h.click(row("muchopesos").name.box:Center()) Sleep(500)
			local once = row("muchopesos").desc:GetText()
			h.click(row("muchopesos").name.box:Center()) Sleep(500)
			h.click(row("speedygonzales").name.box:Center()) Sleep(500)
			h.click(row("whiskey").name.box:Center()) Sleep(500)
			say("Mucho pesos twice: money " .. money .. " -> " .. UIPlayer.money .. ", its text '" .. once .. "' then '" .. row("muchopesos").desc:GetText() .. "'; Speedy Gonzales in force " ..
				tostring(ActiveCheats.speedygonzales) .. "; Whiskey says '" .. row("whiskey").desc:GetText() .. "'; lines moved " .. tostring(places(dlg) ~= before) .. "; cheated mark " .. tostring(UIPlayer.has_cheated))
			h.shot("cheats_used")
			dlg:OnKbdKeyDown("", const.vkEsc) Sleep(800)
			say("after Esc: closed " .. tostring(GetDialog("T4CheatsList") == nil) .. ", paused " .. tostring(IsPaused()))
			-- a disaster closes the window, as in the game's own
			menu = pause_menu() h.click(menu.id7.box:Center()) Sleep(900)
			dlg = GetDialog("T4CheatsList")
			h.click(row("fuego").name.box:Center()) Sleep(900)
			say("after Fire: closed " .. tostring(GetDialog("T4CheatsList") == nil) .. ", paused " .. tostring(IsPaused()))
			-- switched off, and made to fail
			G.one_page_cheats = false
			menu = pause_menu() h.click(menu.id7.box:Center()) Sleep(900)
			say("one_page_cheats off: the game's own window " .. tostring(GetDialog("CheatsList") ~= nil))
			if GetDialog("CheatsList") then GetDialog("CheatsList"):Close() end Sleep(500)
			G.one_page_cheats = true
			local make = T4CheatsList.MakeRows
			T4CheatsList.MakeRows = function() local nothing = nil; return nothing.made_to_fail.on_purpose end
			menu = pause_menu() h.click(menu.id7.box:Center()) Sleep(900)
			say("made to fail: the game's own window " .. tostring(GetDialog("CheatsList") ~= nil) .. ", ours gone " .. tostring(GetDialog("T4CheatsList") == nil and not G.cheats_window) .. ", errors " .. tostring(G.errors) .. " (" .. tostring(G.last_error) .. ")")
			h.shot("cheats_fallback")
			T4CheatsList.MakeRows = make
			if GetDialog("CheatsList") then GetDialog("CheatsList"):Close() end Sleep(500)
			-- texts twice as long, as another language might have: two lines each and more pages, nothing lost
			local kept = {}
			for i = 1, #CheatCodes do
				kept[i] = CheatCodes[i].description
				CheatCodes[i].description = Translate(kept[i]) .. " y tambien " .. Translate(kept[i]) .. " para todos"
			end
			menu = pause_menu() h.click(menu.id7.box:Center()) Sleep(900)
			dlg = GetDialog("T4CheatsList")
			if dlg then
				local low, count = 0, {}
				for i = 1, #dlg.rows do
					local r = dlg.rows[i]
					count[r.page] = (count[r.page] or 0) + 1
					low = Max(low, r.desc.box:maxy() - dlg.idClose.box:miny())
				end
				h.shot("cheats_long_1")
				h.click(dlg.idNext.box:Center()) Sleep(600)
				local shown = 0
				for i = 1, #dlg.rows do if dlg.rows[i].name.visible then shown = shown + 1 end end
				say("long texts: pages " .. dlg.pages .. ", cheats per page " .. table.concat(count, " + ") .. ", lowest text ends " .. -low .. " above the buttons; after Next: page " .. dlg.page .. ", " .. shown ..
					" cheats shown, Previous shown " .. tostring(dlg.idPrev.visible) .. ", Next shown " .. tostring(dlg.idNext.visible))
				h.shot("cheats_long_2")
				dlg:Close() Sleep(500)
			else say("long texts: no window") end
			for i = 1, #CheatCodes do CheatCodes[i].description = kept[i] end
			say("END paused " .. tostring(IsPaused()) .. ", last error " .. tostring(G.last_error))
		end,
	},
}
