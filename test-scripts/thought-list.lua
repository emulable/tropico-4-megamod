-- The list of thirty thoughts: loads a saved city, lets a year and a half pass so that people have thought enough,
-- opens a few people's panels and takes pictures, then turns the mouse wheel over one list and takes another.
-- Saves nothing; test copy, tools/beside.sh. Says for each person how many lines their list holds.
local function say(s) print("[UI4K] TEST: LIST " .. s) FlushLogFile() end
local ok, lib = pdofile("ui4k-dev/test-scripts/lib/citizenlook.lua")
if not ok then error("citizenlook.lua: " .. tostring(lib)) end
local function run_months(months, seconds)
	local keep, m0, r0 = GetTimeFactor(), GameTime() / MonthLength, RealTime()
	SetTimeFactor(32000)
	while GameTime() / MonthLength - m0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return GameTime() / MonthLength - m0
end

return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4CITIZENS")
			if not G then say("the mod file is not loaded") return end
			local L = lib(say)
			rawset(_G, "ExecuteSaveGame", function(name) say("a save was asked for and not made (" .. tostring(name) .. ")") end)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local file = save_folder_path .. "/New Savegame 4.sav"
			say("loading (found: " .. tostring(io.exists(file)) .. "); thoughts kept per person: " .. tostring(Unit.MaxThoughtsLog))
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					Sleep(3000)
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("thought list")
					for k = 1, 5 do
						if (rawget(_G, "PauseGameCounter") or 0) > 0 then ResumeGame(true) end
					end
					SetActiveSpeedIdx(4, true)
					if IsPaused() then Resume() end
					up = true
					break
				end
			end
			if not up then say("NOT LOADED") return end
			say("months played " .. run_months(20, 240) .. "; errors " .. tostring(G.errors))
			local grown, child, most = nil, nil, {}
			for _, c in ipairs(UIPlayer:GetCitizens()) do
				local _, _, _, band = T4CitizenMind(c)
				local n = #T4CitizenThoughts(c)
				if band == "adult" and (not grown or n > most.grown) then grown, most.grown = c, n end
				if band == "child" and (not child or n > most.child) then child, most.child = c, n end
			end
			for name, c in pairs{ grown = grown, child = child } do
				local ours = T4CitizenThoughts(c)
				say(name .. ": " .. #ours .. " lines, the ring holds " .. tostring(#c.thoughts) .. ", at " .. tostring(c.thoughts_index))
				for i = 1, #ours do say("   " .. i .. " " .. (string.gsub(ours[i], "<[^>]*>", ""))) end
			end
			SetTimeFactor(0)
			if child then L.panel(h, child, "list_child") end
			if grown then
				L.panel(h, grown, "list_grown")
				-- the wheel over the list: up, towards the older thoughts
				local panel = rawget(_G, "dlgInfoPanel")
				local text = panel and h.find(panel, function(w) return rawget(w, "id") == "idtxtThoughts" end)
				if not text then say("no thought list found on the panel") return end
				local bar = text.scroll
				local function where() return "scroll " .. tostring(text.ptScroll:y()) .. ", bar " .. tostring(bar and bar.visible) .. " " .. tostring(bar and bar.box) end
				say("list box " .. tostring(text.box) .. ", text height " .. tostring(text:GetTextHeight()) .. ", " .. where())
				-- the wheel, sent in the way the mouse's own events come in; then long enough for the panel to redraw twice
				local g = rawget(_G, "g_UI4K")
				local p = point((text.box:minx() + text.box:maxx()) / 2, (text.box:miny() + text.box:maxy()) / 2)
				if g then p = point(p:x() * g.num / g.den, p:y() * g.num / g.den) end
				terminal.MouseEvent("MousePos", p)
				Sleep(300)
				for i = 1, 8 do terminal.MouseEvent("MouseWheelForward", p) Sleep(60) end
				say("after the wheel: " .. where())
				Sleep(2600)
				say("two redraws later: " .. where())
				h.shot("list_scrolled_up")
			end
			say("errors " .. tostring(G.errors) .. ", stopped " .. tostring(G.stopped) .. ", last " .. tostring(G.last_error))
		end,
	},
}
