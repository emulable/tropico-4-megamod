-- Which music files does the game play from an ordinary folder? Lists the folder and plays each test file (made
-- by hand: "t4test ..." in %APPDATA%\Tropico 4\4K UI Scaling\Music), and says how long each one really played.
local function say(s) print("[UI4K] WALK: MUSIC " .. s) FlushLogFile() end
local DIR = "AppData/4K UI Scaling/Music/"
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("music test")
			say("playlists: AllTracks " .. #Playlists.AllTracks .. ", Default is AllTracks " .. tostring(Playlists.Default == Playlists.AllTracks) ..
				", playing list " .. tostring(Music.Playlist) .. ", channel " .. tostring(Music.PlayingChannel) .. " playing " .. tostring(IsChannelPlaying(Music.PlayingChannel)) ..
				", last track " .. tostring(Music.LastTrack) .. ", map " .. tostring(GetMap()))
			for _, mask in ipairs{ "*.*", "*.ogg", "*.mp3" } do
				local ok, list = pcall(io.listfiles, DIR, mask, "")
				say("listfiles " .. mask .. ": " .. tostring(ok) .. " " .. (type(list) == "table" and #list .. ": " .. table.concat(list, " | ") or tostring(list)))
			end
			local ok, list = pcall(io.listfiles, DIR, "*.*", "")
			local all = { "Music/Track11.ogg", DIR .. "not there.ogg" }
			for _, f in ipairs(ok and type(list) == "table" and list or {}) do all[#all + 1] = string.find(f, "/") and f or DIR .. f end
			local ch, t0 = {}, RealTime()
			for i, f in ipairs(all) do
				local ok, c = pcall(PlaySampleAsync, f, "Music")
				ch[i] = { f = f, c = c, ok = ok, len = select(2, pcall(GetSoundLength, f)), exists = io.exists(f) }
			end
			while RealTime() - t0 < 9000 do
				for _, e in ipairs(ch) do
					if type(e.c) == "number" and e.c ~= -1 and IsChannelPlaying(e.c) then e.first = e.first or RealTime() - t0 e.last = RealTime() - t0 end
				end
				Sleep(50)
			end
			for _, e in ipairs(ch) do
				say("'" .. e.f .. "': exists " .. tostring(e.exists) .. ", call ok " .. tostring(e.ok) .. ", channel " .. tostring(e.c) .. ", heard from " .. tostring(e.first) .. " to " .. tostring(e.last) .. " ms, GetSoundLength " .. tostring(e.len))
				if type(e.c) == "number" and e.c ~= -1 then pcall(StopChannel, e.c) end
			end
			local c = PlaySampleAsync("Music/Track3.ogg", "Music")
			Sleep(500)
			local names = {}
			for k, v in pairs(_G) do if type(k) == "string" and (string.find(k, "Channel") or string.find(k, "Sample") or string.find(k, "SoundLen")) then names[#names + 1] = k end end
			table.sort(names)
			say("sound functions: " .. table.concat(names, " "))
			StopChannel(c)
		end,
	},
}
