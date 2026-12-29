-- Which music files does the game play from an ordinary folder, one at a time? (music-probe.lua started them all
-- at once, but music has two channels only.) Test files "t4test ..." in %APPDATA%\Tropico 4\4K UI Scaling\Music.
local function say(s) print("[UI4K] WALK: MUSIC " .. s) FlushLogFile() end
local DIR = "AppData/4K UI Scaling/Music/"
return {
	scenario = "game",
	steps = {
		function(h)
			PopupNotificationsSuspend("music test")
			DeleteThread(Music.MusicThread)
			StopChannel(Music.PlayingChannel)
			Sleep(300)
			local ok, list = pcall(io.listfiles, DIR, "*.*", "")
			for _, f in ipairs(list) do
				local c, t0, first, last = PlaySampleAsync(f, "Music"), RealTime(), false, false
				while RealTime() - t0 < (c == -1 and 100 or 7000) do
					if c ~= -1 and IsChannelPlaying(c) then first = first or RealTime() - t0 last = RealTime() - t0 elseif last then break end
					Sleep(50)
				end
				say(string.sub(f, #DIR + 1) .. ": channel " .. tostring(c) .. ", heard from " .. tostring(first) .. " to " .. tostring(last) .. " ms, length told " .. tostring(GetSoundLength(f)) .. ", letters " .. tostring(#f - #DIR))
				if c ~= -1 then StopChannel(c) end
				Sleep(100)
			end
			say("END")
		end,
	},
}
