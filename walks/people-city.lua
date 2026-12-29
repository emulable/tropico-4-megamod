-- The People in Need page when a big saved city is loaded that was saved WITHOUT the page (loads a save; saves
-- nothing; run with tools/savetest.sh). A new sandbox city is counted for three months first, so that a table
-- of that game stands when the saved city is loaded: the loaded city has to start with no table of its own,
-- only look at its first month, count from the second, and show its page. Also how long the notes take there.
local SAVE = "1463_2000"
local function say(s) print("[UI4K] WALK: PEOPLECITY " .. s) FlushLogFile() end
local function run_months(G, months, seconds)
	local keep, r0, n0 = GetTimeFactor(), RealTime(), G.notes
	SetTimeFactor(32000)
	while G.notes - n0 < months and RealTime() - r0 < seconds * 1000 do
		if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
		Sleep(100)
	end
	SetTimeFactor(keep)
	return G.notes - n0
end
local function table_text(d)
	if type(d) ~= "table" then return "no table (" .. tostring(d) .. ")" end
	local records = 0
	for _ in pairs(d.P) do records = records + 1 end
	local ys = {}
	for y, Y in pairs(d.years) do ys[#ys + 1] = y .. ": " .. tostring(Y.months) .. " months, helped " .. tostring(Y.helped) .. ", new " .. tostring(Y.new) .. ", gone " .. tostring(Y.gone) end
	table.sort(ys)
	return "month " .. tostring(d.month) .. ", people on record " .. records .. "; " .. table.concat(ys, "; ")
end
return {
	scenario = "game",
	steps = {
		function(h)
			local G = rawget(_G, "g_T4PEOPLE")
			if not G then say("the mod file is not loaded") return end
			rawset(_G, "ExecuteSaveGame", function(name) print("[UI4K] WALK: a save was asked for and not made (" .. tostring(name) .. ")") end)
			if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
			local got = run_months(G, 3, 30)
			say("sandbox city: " .. got .. " months counted: " .. table_text(rawget(_G, "g_T4PeopleData")))
			local file = save_folder_path .. "/" .. SAVE .. ".sav"
			say("loading " .. SAVE .. " (found: " .. tostring(io.exists(file)) .. ")")
			ExecuteLoadGame(file)
			local up = false
			for i = 1, 200 do
				Sleep(1000)
				if i > 5 and rawget(_G, "dlgInGameInterface") and not IsGameLoading() and not GetDialog("MainMenuWizard") then
					say("right after the load: " .. table_text(rawget(_G, "g_T4PeopleData")))
					Sleep(3000)	-- the load routine's last steps
					hr.CameraRTSDisableMouseScroll = 1
					PopupNotificationsSuspend("people test")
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
			say("loaded: year " .. GetYear() .. ", citizens " .. UIPlayer:CountCitizens() .. ", the game's homeless " .. GetHomelessCount())
			got = run_months(G, 1, 60)
			say("first month: " .. got .. " counted: " .. table_text(rawget(_G, "g_T4PeopleData")))
			got = run_months(G, 3, 120)
			local d = rawget(_G, "g_T4PeopleData")
			say("three more: " .. got .. " counted: " .. table_text(d))
			if type(d) == "table" and type(d.now) == "table" then
				say("now: in any need " .. tostring(d.now.any) .. " of " .. tostring(d.now.people) .. "; home " .. tostring(d.now.home) .. ", work " .. tostring(d.now.work) ..
					", food " .. tostring(d.now.food) .. ", care " .. tostring(d.now.care) .. ", safety " .. tostring(d.now.safety))
			end
			-- how long the notes take in a city of this size (read the log's stamps)
			say("twenty times the longest note: start")
			local title, text
			for i = 1, 20 do title, text = T4PeopleText("bad") end
			say("twenty times the longest note: done")
			do
				local ok, bad, good, situations, ways = pcall(T4PeopleHeadlines)
				say("headline unmet: " .. tostring(bad))
				say("headline met: " .. tostring(good))
				local keep = g_T4PEOPLE.headline_parts
				g_T4PEOPLE.headline_parts = 40
				ok, bad, good = pcall(T4PeopleHeadlines)
				g_T4PEOPLE.headline_parts = keep
				say("all that applies, unmet: " .. tostring(bad))
				say("all that applies, met: " .. tostring(good))
			end
			say("BAD: " .. tostring(text and string.gsub(text, "<newline>", " / ")))
			title, text = T4PeopleText("good")
			say("GOOD: " .. tostring(text and string.gsub(text, "<newline>", " / ")))
			title, text = T4PeopleText("home")
			say("HOME: " .. tostring(text and string.gsub(text, "<newline>", " / ")))
			title, text = T4PeopleText("work")
			say("WORK: " .. tostring(text and string.gsub(text, "<newline>", " / ")))
			for _, key in ipairs{ "where", "crime", "middle", "safe", "polluted", "jobs", "lasted" } do
				title, text = T4PeopleText(key)
				say("NOTE " .. tostring(title) .. ": " .. tostring(text and string.gsub(text, "<newline>", " / ")))
			end
			do	-- the same city read with stricter lines, so that every kind of area has people in it
				local a, b, c = G.poor_below, G.safe_from, G.polluted_from
				G.poor_below, G.safe_from, G.polluted_from = 85, 95, 5
				for _, key in ipairs{ "where", "crime", "polluted" } do
					title, text = T4PeopleText(key)
					say("STRICT " .. tostring(title) .. ": " .. tostring(text and string.gsub(text, "<newline>", " / ")))
				end
				G.poor_below, G.safe_from, G.polluted_from = a, b, c
			end
			ShowAlmanac() Sleep(2500)
			local almanac = rawget(_G, "dlgAlmanac")
			if not almanac then say("the almanac did not open") return end
			almanac:SetTab("People") Sleep(1200)
			say("almanac: People tab right page '" .. tostring(almanac.right) .. "', our row there: " .. tostring(rawget(almanac.left_dlg, "idTextPart91") ~= nil))
			-- the graph lines: the numbers behind them and where their points stand (left page: our row and the game's
			-- Number of Citizens; right page: the row ticked at the start)
			local function lines(page, label)
				local g = page and rawget(page, "idGraph")
				if not g then say(label .. ": no graph") return end
				local values, places = g:GetValues(), g.values_pos
				for i = 1, #values do
					local v, xs, last = {}, 0, false
					for j = 1, #values[i] do v[#v + 1] = tostring(values[i][j]) end
					for j = 1, #(places[i] or {}) do
						if places[i][j]:x() ~= last then xs, last = xs + 1, places[i][j]:x() end
					end
					say(label .. ": line of row " .. tostring(values[i].id) .. ": " .. #values[i] .. " numbers (" .. table.concat(v, " ", Max(1, #v - 5), #v) ..
						" at the end, " .. tostring(v[1]) .. " at the start), points at " .. xs .. " different places; range " .. tostring(g.y_min) .. " to " .. tostring(g.y_max))
				end
			end
			local left = almanac.left_dlg
			for _, id in ipairs{ "Part17", "Part91" } do
				local box, mark = left and rawget(left, "idimgBox" .. id), left and rawget(left, "idimgTick" .. id)
				if box and mark and not mark:GetVisible() then box:OnLButtonDown(false, "silent") end
			end
			Sleep(600)
			lines(left, "left page")
			lines(almanac.right_dlg, "right page")
			h.shot("city_people_tab")
			local link = almanac.right_dlg and rawget(almanac.right_dlg, "idTextPart32")
			if link then
				link:OnClick() Sleep(700)
				local body = almanac.right_dlg and rawget(almanac.right_dlg, "idTextPlain_text")
				if body then
					local ok, w, hh = pcall(body.MeasureText, body, body:GetText(), 100, 100, 100, body.box:sizex())
					say("the long note on its page: needs " .. tostring(hh) .. " of " .. body.box:sizey() .. " high")
				end
				h.shot("city_note_bad")
			end
			CloseAlmanac() Sleep(500)
			say("errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error) .. ", stopped " .. tostring(G.stopped))
		end,
	},
}
