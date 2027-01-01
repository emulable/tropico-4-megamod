-- The UI Size option: shown in the Visuals tab, chosen with real clicks, applied with OK, saved.
-- NOTE: pressing OK saves the video options, so the settings file must be put back after this script.
local function open_visuals(h)
	local wiz = GetDialog("MainMenuWizard")
	if not wiz then print("[UI4K] TEST: no MainMenuWizard") return end
	wiz:ActivateState("idOptions") Sleep(2500)
	h.click_id("idVisualsTab") Sleep(1500)
	local dlg = h.by_id("idOptions")
	local ctl = h.by_id("UISize")
	print("[UI4K] TEST: options dialog " .. tostring(dlg and dlg.class) .. ", UISize control " .. tostring(ctl and ctl.class) ..
		" box " .. tostring(ctl and ctl.box) .. " shows '" .. tostring(ctl and ctl.combo and ctl.combo:GetText()) .. "'")
	return dlg, ctl
end
local function state(label)
	local g = rawget(_G, "g_UI4K")
	print("[UI4K] TEST: " .. label .. ": scale " .. g.num .. "/" .. g.den .. ", layout " .. tostring(UIL.GetScreenSize():size()) ..
		", desktop " .. tostring(terminal.desktop.box) .. ", saved UISize " .. tostring(DeveloperStorage.EngineOptions.UISize) ..
		", saved resolution " .. tostring(DeveloperStorage.EngineOptions.Width) .. "x" .. tostring(DeveloperStorage.EngineOptions.Height))
end
local function choose(h, text, name)
	local dlg, ctl = open_visuals(h)
	if not ctl then return end
	h.shot(name .. "_before")
	-- the test run forces the video mode at start-up, so make the options agree with it (a player's options already do)
	local g = rawget(_G, "g_UI4K")
	dlg.options_obj.Resolution = point(g.real_w, g.real_h)
	h.click(point(ctl.combo.box:Center():x(), ctl.combo.box:miny() + 13)) Sleep(1200) -- the header; the box also covers the closed list
	h.shot(name .. "_list")
	-- the open list is a top-level window of its own, with one row per item
	local list
	for i = 1, #terminal.desktop.children do
		local c = terminal.desktop.children[i]
		if c.class == "Window" and c.visible then list = c end
	end
	if not list then print("[UI4K] TEST: the list did not open") return end
	local rows = { ["100%"] = 1, ["120%"] = 2, ["140%"] = 3, ["150%"] = 4, ["160%"] = 5 }
	local row_h = list.box:sizey() / 5
	print("[UI4K] TEST: list " .. tostring(list.box) .. ", control " .. tostring(ctl.combo.box) .. ", screen " .. tostring(UIL.GetScreenSize()))
	local at = point(list.box:Center():x() - 30, list.box:miny() + row_h * rows[text] - row_h / 2)
	terminal.SetMousePos(at) Sleep(500) -- the list highlights the row under the real pointer (it polls its position)
	h.click(at)
	Sleep(1000)
	print("[UI4K] TEST: chosen, control shows '" .. tostring(ctl.combo:GetText()) .. "', option value " .. tostring(dlg.options_obj.UISize))
	h.click_id("idOK") Sleep(6000)
	state("after OK with " .. text)
	h.texts("after OK", 12)
	h.shot(name .. "_applied")
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens",
	steps = {
		function(h) state("start") choose(h, "120%", "s120") end,
		function(h) choose(h, "140%", "s140") end,
		function(h) choose(h, "150%", "s150") end,
		function(h)
			local dlg, ctl = open_visuals(h)
			h.shot("s150_options")
			h.click_id("idCancel") Sleep(2500)
			choose(h, "160%", "s160")
		end,
		function(h)
			local dlg, ctl = open_visuals(h)
			h.shot("s160_options")
			h.click_id("idCancel") Sleep(2500)
			choose(h, "140%", "back_to_140")
		end,
		function(h) choose(h, "100%", "back_to_100") end,
	},
}
