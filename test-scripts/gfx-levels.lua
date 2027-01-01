-- The extra graphics levels (mod\t4gfx.lua): shown in the two drop-down lists, chosen with real clicks, applied
-- with OK, saved. NOTE: pressing OK saves the video options, so the settings file must be put back afterwards.
local HR = { "DistanceModifier", "BillboardDistanceModifier", "LODDistanceModifier", "MaxTerrainLOD", "TerrainLODDistanceModifier",
	"BakedBlendStart", "BakedBlendEnd", "GrassFadeRangeMin", "GrassFadeRangeMax", "ShadowmapSize", "ShadowCSMCascades", "ShadowTaps" }
local function state(label)
	local o = DeveloperStorage.EngineOptions
	local t = {}
	for i = 1, #HR do t[i] = HR[i] .. "=" .. tostring(hr[HR[i]]) end
	print("[UI4K] TEST: " .. label .. ": saved ViewDistance " .. tostring(o.ViewDistance) .. ", Shadows " .. tostring(o.Shadows) ..
		", Preset " .. tostring(o.Preset) .. ", Terrain " .. tostring(o.Terrain) .. ", Grass " .. tostring(o.Grass))
	print("[UI4K] TEST: " .. label .. ": " .. table.concat(t, " "))
end
local function open_visuals(h)
	local wiz = GetDialog("MainMenuWizard")
	if not wiz then print("[UI4K] TEST: no MainMenuWizard") return end
	wiz:ActivateState("idOptions") Sleep(2500)
	h.click_id("idVisualsTab") Sleep(1500)
	return h.by_id("idOptions")
end
local function choose(h, id, rows, row, name)
	local dlg = open_visuals(h)
	local ctl = h.by_id(id)
	if not dlg or not ctl then print("[UI4K] TEST: no control " .. id) return end
	local g = rawget(_G, "g_UI4K")
	dlg.options_obj.Resolution = point(g.real_w, g.real_h) -- the test run forced the video mode; make the options agree
	print("[UI4K] TEST: " .. id .. " shows '" .. tostring(ctl.combo:GetText()) .. "' before")
	h.click(point(ctl.combo.box:Center():x(), ctl.combo.box:miny() + 13)) Sleep(1200)
	h.shot(name .. "_list")
	local list
	for i = 1, #terminal.desktop.children do
		local c = terminal.desktop.children[i]
		if c.class == "Window" and c.visible then list = c end
	end
	if not list then print("[UI4K] TEST: the list did not open") return end
	local row_h = list.box:sizey() / rows
	print("[UI4K] TEST: list " .. tostring(list.box) .. ", control " .. tostring(ctl.combo.box) .. ", screen " .. tostring(UIL.GetScreenSize()))
	local at = point(list.box:Center():x() - 30, list.box:miny() + row_h * row - row_h / 2)
	terminal.SetMousePos(at) Sleep(500)
	h.click(at) Sleep(1000)
	print("[UI4K] TEST: chosen, " .. id .. " shows '" .. tostring(ctl.combo:GetText()) .. "', option value " .. tostring(dlg.options_obj[id]) ..
		", preset " .. tostring(dlg.options_obj.Preset))
	h.shot(name .. "_chosen")
	h.click_id("idOK") Sleep(6000)
	state("after OK " .. name)
end
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens",
	steps = {
		function(h) state("after start") choose(h, "ViewDistance", 6, 5, "view_extreme") end,
		function(h) choose(h, "Shadows", 7, 7, "shadows_maximum") end,
		function(h)
			open_visuals(h) h.shot("both_set")
			print("[UI4K] TEST: reopened: ViewDistance shows '" .. tostring(h.by_id("ViewDistance").combo:GetText()) ..
				"', Shadows shows '" .. tostring(h.by_id("Shadows").combo:GetText()) .. "'")
			h.click_id("idCancel") Sleep(2500)
		end,
		function(h) choose(h, "ViewDistance", 6, 6, "view_maximum") end,
	},
}
