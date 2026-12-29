-- The Mod Options window (mod\t4rules.lua) worked with real clicks: the pause menu entry, groups, drop-down lists,
-- Previous / Next, the list of what is changed, the presets and "Put back what I had", the songs. Needs nothing;
-- with own music in %APPDATA%\Tropico 4\4K UI Scaling\Music it tests that too. Saves nothing.
local function say(s) print("[UI4K] WALK: OPTIONS " .. s) FlushLogFile() end
local G	-- the mod's table; this file is read before the mod is
local function group(h, dlg, id)
	for i, g in ipairs(G.groups) do if g[1] == id then h.click(dlg.links[i].box:Center()) Sleep(450) return end end
end
-- a click on entry idx of an open drop-down list. The list reads which entry the pointer is over from the real
-- pointer (HGE/UI/Controls/uiList.lua:422), which a silent run leaves alone, so that one step is done by hand.
local function pick(h, list, idx)
	h.click(point(list.box:minx() + 40, list.box:miny() + 16)) Sleep(500)
	local drop = list.drop_dialog
	list.list:SetRollover(idx)
	local n = #list.items
	local y = drop.box:miny() + 5 + ((drop.box:sizey() - 10) * (2 * idx - 1)) / (2 * n)
	h.click(point((drop.box:minx() + drop.box:maxx()) / 2, y)) Sleep(450)
end
local function row(dlg, id) for _, r in ipairs(dlg.rows) do if r.rule.id == id then return r end end end
local function choice()	-- everything that is not at the standard
	local t = {}
	for _, r in ipairs(G.rules) do local v = T4RulesGet(r.id) if v ~= r.steps[1][1] then t[#t + 1] = r.id .. "=" .. tostring(v) end end
	return #t .. " changed: " .. table.concat(t, " ")
end
local function fixes()
	local t = {}
	for _, f in ipairs{ { "g_T4TRAFFIC", "keep_junctions_clear" }, { "g_T4TRAFFIC", "quick_start" }, { "g_T4TRAFFIC", "empty_cars_vanish_unseen" }, { "g_T4TRAFFIC", "walk_past_queues" }, { "g_T4TRAFFIC", "avoid_jams" },
		{ "g_T4ROADS", "ignore_mask" }, { "g_T4ROADS", "side_slope" }, { "g_UI4K", "fix_graph_lines" }, { "g_UI4K", "fit_graphs" }, { "g_T4PEOPLE", "people_page" },
		{ "g_T4CITIZENS", "thoughts" }, { "g_T4CITIZENS", "names" }, { "g_T4GFX", "lightning_flash" }, { "g_T4GFX", "lightning_every" } } do
		t[#t + 1] = f[2] .. " " .. tostring((rawget(_G, f[1]) or {})[f[2]])
	end
	return table.concat(t, ", ") .. ", road tilt " .. const.RoadMaxTiltAngle / 60 .. ", climb " .. const.RoadMaxSlopeAngle / 60
end
local function song() local c, m = Music.PlayingChannel, Music return c ~= -1 and IsChannelPlaying(c) and (m.LastTrack and Playlists[m.LastPlaylist][m.LastTrack].path or "heard " .. tostring(G.song_heard)) or "none" end
local function use(h, dlg, id)
	for _, u in ipairs(dlg.uses) do if u.preset.id == id then
		local w0 = G.errors
		h.click(u.use.box:Center()) Sleep(1500)
		return "button says '" .. tostring(u.use:GetText()) .. "', in use " .. tostring(T4RulesPresetInUse(id)) .. ", errors " .. (G.errors - w0)
	end end
end
return {
	scenario = "game",
	ui_size = 675,
	steps = {
		function(h)
			G = g_T4RULES
			PopupNotificationsSuspend("options test")
			say("start: " .. choice() .. "; errors " .. G.errors)
			say("fixes at start: " .. fixes())
			OpenDialog("InGameMainMenuWizard", false, GetInGameInterface()) Sleep(1200)
			h.click(GetDialog("InGameMainMenu").id8.box:Center()) Sleep(1200)
			local dlg = GetDialog("T4RulesList")
			say("window open " .. tostring(dlg ~= nil) .. ", paused " .. tostring(ActiveGameSpeedIdx == 1) .. ", group " .. tostring(dlg.group))
			group(h, dlg, "building")
			local r = dlg.rows[1]
			pick(h, r.list, 2)
			say("Building, first row '" .. r.rule.name .. "': second entry picked, rule now " .. tostring(T4RulesGet(r.rule.id)) .. ", list shows '" .. tostring(r.list:GetText()) .. "', text '" .. tostring(r.text:GetText()) .. "', last link '" .. tostring(dlg.links[#dlg.links]:GetText()) .. "'")
			h.click(r.name.box:Center()) Sleep(500)
			say("a click on its name: rule now " .. tostring(T4RulesGet(r.rule.id)))
			local low = dlg.rows[#dlg.rows]
			h.click(point(low.list.box:minx() + 40, low.list.box:miny() + 16)) Sleep(500)
			local drop = low.list.drop_dialog
			say("last row '" .. low.rule.name .. "': list box " .. tostring(drop.box) .. ", inside the screen " .. tostring(drop.box:miny() >= 0 and drop.box:maxy() <= UIL.GetScreenSize():maxy()))
			h.shot("list_open")
			-- another group while a list is open
			group(h, dlg, "changed") if dlg.group ~= "changed" then group(h, dlg, "changed") end
			say("Changed: rows " .. #dlg.rows .. " (" .. tostring(dlg.rows[1] and dlg.rows[1].rule.id) .. "), a list still open " .. tostring(low.list.opened and not low.list.destroying))
			pick(h, dlg.rows[1].list, 1)
			say("put back there: " .. choice())
			group(h, dlg, "all")
			local seen = {}
			for p = 1, dlg.pages do
				for _, x in ipairs(dlg.rows) do seen[#seen + 1] = x.rule.name end
				if p < dlg.pages then h.click(dlg.idNext.box:Center()) Sleep(350) end
			end
			say("All: " .. dlg.pages .. " pages, " .. #seen .. " rules of " .. #G.rules .. ": " .. table.concat(seen, ", "))
			h.click(dlg.idPrev.box:Center()) Sleep(350)
			say("Previous: page " .. dlg.page)
		end,
		function(h) -- presets
			local dlg = GetDialog("T4RulesList")
			T4RulesSet("haze", 50)	-- a choice of the player's own; Cozy leaves the picture alone
			group(h, dlg, "presets")
			say("COZY " .. tostring(use(h, dlg, "cozy")) .. "; " .. choice())
			h.shot("cozy_in_use")
			h.click(dlg.undo.box:Center()) Sleep(1200)
			say("PUT BACK: " .. choice() .. "; errors " .. G.errors)
			say("ORIGINAL " .. tostring(use(h, dlg, "original")) .. "; " .. choice())
			say("fixes under Original: " .. fixes())
			say("STANDARD " .. tostring(use(h, dlg, "standard")) .. "; " .. choice())
			say("fixes under Standard: " .. fixes())
			say("EYES " .. tostring(use(h, dlg, "eyes")) .. "; " .. choice())
			say("FREE " .. tostring(use(h, dlg, "free")) .. "; " .. choice() .. "; tenement costs " .. tostring(GetMoneyCost("Tenement", UIPlayer)))
			T4RulesPreset("standard")
			say("standard again: " .. choice() .. "; tenement costs " .. tostring(GetMoneyCost("Tenement", UIPlayer)) .. "; errors " .. G.errors .. " " .. tostring(G.last_error))
		end,
		function(h) -- songs
			local dlg = GetDialog("T4RulesList")
			local function list() return #Playlists.AllTracks .. " songs" end
			group(h, dlg, "music")
			say("MUSIC: playing " .. song() .. ", rotation " .. list() .. ", own songs found " .. #(G.own_songs or {}) .. ", ticks " .. #dlg.ticks)
			local heavy = dlg.ticks[13]
			h.click(point(heavy.tick.box:minx() + 90, heavy.tick.box:miny() + 12)) Sleep(700)
			say("a click on '" .. tostring(heavy.tick.text:GetText()) .. "': playing " .. song() .. ", line '" .. tostring(dlg.playing:GetText()) .. "', soundtrack " .. T4RulesGet("soundtrack"))
			pick(h, dlg.rows[1].list, 2) Sleep(600)
			local off = {}
			for _, t in ipairs(dlg.ticks) do if not t.tick:GetToggled() then off[#off + 1] = t.path end end
			say("Chill: rotation " .. list() .. ", ticks off: " .. table.concat(off, ", ") .. "; Mambo Heavy was playing, now " .. song() .. ", channel " .. tostring(Music.PlayingChannel))
			h.shot("chill")
			local tick = dlg.ticks[2].tick
			h.click(tick.button.box:Center()) Sleep(500)
			say("a click on the tick of song 2: soundtrack " .. T4RulesGet("soundtrack") .. " ('" .. tostring(dlg.rows[1].list:GetText()) .. "'), rotation " .. list() .. ", kept off: " .. tostring(TableToLuaCode(DeveloperStorage.T4Rules.songs_off)))
			h.click(dlg.ticks[13].tick.button.box:Center()) Sleep(500)
			say("a click on the tick of song 13: rotation " .. list() .. ", its tick " .. tostring(dlg.ticks[13].tick:GetToggled()))
			pick(h, dlg.rows[1].list, 3) Sleep(500)
			say("Only my own: rotation " .. list() .. ", playing " .. song())
			-- the game's own routine picks and plays from the list as it stands
			local t = {}
			for i = 1, 6 do Music:ChooseNextTrack() Music:PlayNextTrack(false) Sleep(150) t[i] = song() end
			say("six picks of the game's own: " .. table.concat(t, " | "))
			pick(h, dlg.rows[1].list, 4) Sleep(400)
			say("My pick again: rotation " .. list())
			for i = 1, #dlg.ticks do if dlg.ticks[i].tick:GetToggled() then h.click(dlg.ticks[i].tick.button.box:Center()) Sleep(120) end end
			say("every tick off: rotation " .. list() .. ", next " .. tostring(Music.NextTrack) .. ", playing " .. song())
			Sleep(600)
			T4RulesPreset("standard")
			dlg:Refresh() Sleep(300)
			say("Standard: rotation " .. list() .. ", soundtrack " .. T4RulesGet("soundtrack"))
			h.click(dlg.idClose.box:Center()) Sleep(900)
			say("END closed " .. tostring(GetDialog("T4RulesList") == nil) .. ", running " .. tostring(ActiveGameSpeedIdx ~= 1) .. ", " .. choice() .. "; errors " .. G.errors .. " " .. tostring(G.last_error))
		end,
	},
}
