-- Own music after Setup's import: every file in the Music folder is asked for its length and played for a moment, with
-- the game's own calls. Says which kinds the game can read, so that nothing is converted that need not be.
local function say(s) print("[UI4K] WALK: OWN " .. s) FlushLogFile() end
return {
	scenario = "game",
	steps = {
		function(h)
			local dir = "AppData/4K UI Scaling/Music/"
			local list = io.listfiles(dir, "*", "")
			table.sort(list)
			say("files " .. #list)
			for _, path in ipairs(list) do
				local name = string.sub(path, #dir + 1)
				local ok, ms = pcall(GetSoundLength, path)
				local line = name .. ": length " .. tostring(ms)
				if ok and ms and ms > 0 then
					local ch = PlaySampleAsync(path, "Music")
					Sleep(700)
					line = line .. ", channel " .. tostring(ch) .. ", still playing after 0.7 s: " .. tostring(ch ~= -1 and IsChannelPlaying(ch))
					if ch ~= -1 then StopChannel(ch) end
				end
				say(line)
			end
			T4RulesSet("soundtrack", "mine")
			Sleep(1500)
			local names = {}
			for i, t in ipairs(Playlists.AllTracks) do names[#names + 1] = string.sub(t.path, #dir + 1) end
			say("on the list with Only my own: " .. #names .. ": " .. table.concat(names, " | "))
			for i = 1, 4 do
				Music:ChooseNextTrack() Music:PlayNextTrack(true) Sleep(900)
				local t = Playlists.AllTracks[Music.LastTrack or 0]
				say("the game picked: " .. tostring(t and string.sub(t.path, #dir + 1)))
			end
			T4RulesSet("soundtrack", "all")
			Sleep(500)
			say("END back to all: " .. #Playlists.AllTracks .. ", errors " .. g_T4RULES.errors .. " " .. tostring(g_T4RULES.last_error))
		end,
	},
}
