---------------------------------------------------------------------------------------------------
-- HISTORY: a person's panel lists their last thirty thoughts, not eight, and scrolls through them with the mouse
-- wheel or its bar. They keep forty, and a line said twice is listed once, so the thirty are thirty different ones. It opens at the bottom, on what is on their mind now. (The game keeps them on each person in a
-- ring of MaxThoughtsLog entries and saves them with the city. A city saved with this and opened without the mod
-- still loads; the game shows eight of the entries it finds.)
do
	local KEEP, SHOW = 40, 30

	-- a ring of eight from before, part way round: in a ring of thirty the oldest would drop out of sight until the
	-- person had thought enough new things, so it is laid out oldest first
	local function straighten(c)
		local log, at = c.thoughts, c.thoughts_index
		if type(log) ~= "table" or #log ~= 8 or type(at) ~= "number" or at >= 8 then return end
		local new = {}
		for i = 1, 8 do new[i] = log[1 + (at + i - 1) % 8] end
		c.thoughts, c.thoughts_index = new, 8
	end

	local function show_all(self)
		local person, text = self.object, self.idtxtThoughts
		if person.MaxThoughtsLog == KEEP then straighten(person) end
		local list, said = {}, {}
		for i = 1, KEEP + 1 do	-- (one more: what is on their mind stands before the log)
			local line = person:GetThought(i)
			if not line or #list > SHOW then break end
			if not said[line] then
				said[line] = true
				table.insert(list, 1, i == 1 and "<color 0 0 0>" .. line .. "</color>" or line)
			end
		end
		if not text.scroll then
			text:SetScrollBar(true)
			-- the pictures of the info panel's own bar (its buttons give the bar its width: none, and it is not seen)
			text:SetScrollButtonImage("UI/scrollbuttonsvertical.tga")
			text:SetScrollThumbImage("UI/scrollthumbvertical.tga")
			text:SetScrollBackImage("ui/scroll back vertical.tga")
			text.scroll:SetButtonImageType("ababb")
			-- The engine lines the bar's line and knob up with the left edge of its arrows, which are wider: they go
			-- under the middle of the arrows, again every time the bar is laid out anew.
			local bar, lay_out = text.scroll, text.scroll.RecalcSize
			function bar:RecalcSize()
				lay_out(self)
				local line = self.ctrlSlider
				local room = self.btnPrev:GetSize():x() - line:GetSize():x()
				if room > 1 then line:SetPos(point(self:GetPos():x() + room / 2, line:GetPos():y())) end
			end
			bar:RecalcSize()
		end
		-- the panel redraws itself every second: stay where the reader has scrolled to, unless that is the bottom
		-- or this is somebody else
		local page = text:GetSize():y()
		local follow = self.t4_person ~= person or -text.ptScroll:y() >= text:GetTextHeight() - page - 4
		self.t4_person = person
		text:SetText(table.concat(list, "\n"))
		local over = Max(text:GetTextHeight() - page, 0)
		if follow then text:SetScroll(point(0, -over)) end
		-- (not the bar's own autohide: a bar the game has hidden that way never comes back)
		if text.scroll then text.scroll:SetVisible(over > 0) end
	end

	local function longer_memory()
		local unit = rawget(_G, "Unit")
		if type(unit) == "table" then unit.MaxThoughtsLog = KEEP end
		local panel = rawget(_G, "InfoPanelThoughts")
		local update = type(panel) == "table" and rawget(panel, "Update")
		if type(update) ~= "function" then return end
		while G.inner[update] do update = G.inner[update] end
		local function ours(self, ...)
			local ok, err = pcall(show_all, self)
			if ok then return end
			print("[T4CITIZENS] thought list: " .. tostring(err))
			return update(self, ...)
		end
		G.inner[ours] = update
		panel.Update = ours
	end

	function OnMsg.ClassesGenerate()
		longer_memory()
	end
	function OnMsg.Autorun()
		longer_memory()
	end
end

