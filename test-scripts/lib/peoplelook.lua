-- How the People in Need page looks at one UI size (test-scripts\people-look-<size>.lua; the picture size comes from
-- T4_QUIET_SIZE). A new sandbox city runs four months, then: the People tab with the new row, the page on the
-- right, and three notes, each with a picture, each row's place on the page, and whether a note's words fit its box.
-- Saves nothing.
return function(ui_size)
	local function say(s) print("[UI4K] TEST: LOOK " .. s) FlushLogFile() end
	local function inside(inner, outer)
		return inner:minx() >= outer:minx() and inner:maxx() <= outer:maxx() and inner:miny() >= outer:miny() and inner:maxy() <= outer:maxy()
	end
	return {
		scenario = "game", ui_size = ui_size,
		steps = {
			function(h)
				local G = rawget(_G, "g_T4PEOPLE")
				if not G then say("the mod file is not loaded") return end
				local w, hh = UIL.GetScreenSize():size():xy()
				say("picture " .. w .. " x " .. hh .. ", UI size setting " .. tostring(ui_size))
				if rawget(_G, "PopupNotificationsSuspend") then PopupNotificationsSuspend("t4test") end
				local keep, r0, n0 = GetTimeFactor(), RealTime(), G.notes
				SetTimeFactor(32000)
				while G.notes - n0 < 4 and RealTime() - r0 < 40000 do
					if GetTimeFactor() ~= 32000 then SetTimeFactor(32000) end
					Sleep(100)
				end
				SetTimeFactor(keep)
				ShowAlmanac() Sleep(2500)
				local almanac = rawget(_G, "dlgAlmanac")
				if not almanac then say("the almanac did not open") return end
				almanac:SetTab("People") Sleep(1200)
				local left, right = almanac.left_dlg, almanac.right_dlg
				local row = left and rawget(left, "idTextPart91")
				say("People tab: right page '" .. tostring(almanac.right) .. "'; new row there " .. tostring(row ~= nil) ..
					(row and ", inside the left page " .. tostring(inside(row.box, left.box)) or ""))
				local out, wrapped, line = 0, 0, false
				for _, id in ipairs{ "Part11", "Part12", "Part13", "Part14", "Part15", "Part16", "Part21", "Part22", "Part23", "Part31", "Part32" } do
					local t = right and rawget(right, "idText" .. id)
					if t then
						if not inside(t.box, right.box) then out = out + 1 end
						line = line or t.box:sizey()
						if t.box:sizey() > line then wrapped = wrapped + 1 end
					else
						out = out + 1
					end
				end
				local graph = right and rawget(right, "idGraph")
				say("rows outside the page or missing: " .. out .. "; rows that take more than one line: " .. wrapped .. "; graph inside the page: " ..
					tostring(graph and inside(graph.box, right.box)))
				Sleep(600)
				h.shot("people_tab")
				for _, pair in ipairs{ { "Part32", "bad" }, { "Part31", "good" }, { "Part12", "home" } } do
					local page = almanac.right_dlg
					local link = page and rawget(page, "idText" .. pair[1])
					if link and link:HasMember("OnClick") then
						link:OnClick() Sleep(600)
						local note = almanac.right_dlg
						local body = note and rawget(note, "idTextPlain_text")
						local fits = "not measured"
						if body then
							local ok, tw, th = pcall(body.MeasureText, body, body:GetText(), 100, 100, 100, body.box:sizex())
							if ok then fits = "needs " .. tostring(th) .. " of " .. body.box:sizey() .. " high, " .. (th <= body.box:sizey() and "fits" or "DOES NOT FIT") end
						end
						local title = note and rawget(note, "idTitle")
						local tw = "?"
						if title and body then	-- the title's own control cannot measure: a text control of the page does, in the title's letters
							local ok, w = pcall(function()
								local keep = body:GetFontStyle()
								body:SetFontStyle(title:GetFontStyle())
								local w2 = body:MeasureText(title:GetText(), 100, 100, 100, 10000)
								body:SetFontStyle(keep)
								return w2
							end)
							tw = ok and w or ("not measured: " .. tostring(w))
						end
						say("note " .. pair[2] .. ": " .. fits .. "; inside the page: " .. tostring(body and inside(body.box, note.box)) .. "; title '" ..
							tostring(title and title:GetText()) .. "' is " .. tostring(tw) .. " wide in a box of " .. tostring(title and title.box:sizex()))
						h.shot("note_" .. pair[2])
						almanac:SetRightPage("PeopleInNeed") Sleep(400)
					else
						say("note " .. pair[2] .. ": no link")
					end
				end
				CloseAlmanac() Sleep(500)
				do	-- the headlines as they stand, then with every situation that applies
					local ok, bad, good, situations, ways = pcall(T4PeopleHeadlines)
					say("headlines: " .. tostring(ok) .. "; bank of " .. tostring(situations) .. " situations, " .. tostring(ways) .. " ways to say them")
					say("headline unmet: " .. tostring(bad))
					say("headline met: " .. tostring(good))
					local keep = G.headline_parts
					G.headline_parts = 40
					ok, bad, good = pcall(T4PeopleHeadlines)
					G.headline_parts = keep
					say("all that applies, unmet: " .. tostring(bad))
					say("all that applies, met: " .. tostring(good))
					local _, text = T4PeopleText("bad")
					say("report unmet: " .. tostring(text))
					_, text = T4PeopleText("good")
					say("report met: " .. tostring(text))
				end
				say("errors " .. tostring(G.errors) .. ", small ones " .. tostring(G.soft_errors) .. ", last " .. tostring(G.last_error))
			end,
		},
	}
end
