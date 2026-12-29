-- The player's own translations (mod/ui4k.lua): reading the files, what is left out, which line wins.
-- The part under test is cut out of ui4k.lua into offline/words-part.lua by offline/run.sh.
dofile("offline/lib.lua")

local DIR = "AppData/4K UI Scaling/Translations/"
local files = {
	[DIR .. "german/a.txt"] = "\239\187\191# a note\r\nMusic\r\nMusike\r\n\r\nWeather\r\nDas Wetter\r\n\r\n\r\nWas {name} here?\r\nWar {name} da?\r\n\r\n" ..
		"Lonely line\r\n\r\nYes\r\nJa {money}\r\n",
	[DIR .. "german/b/more.txt"] = "Music\nDie Musik\n\nSommer im Жанр \208\160\nSommer im Жанр \208\160",
}
local opened = 0
rawset(_G, "io", {
	listfiles = function(dir)
		local list = {}
		for path in pairs(files) do
			if string.sub(path, 1, #dir + 1) == dir .. "/" then list[#list + 1] = path end
		end
		return list
	end,
	open = function(path)
		if not files[path] then return end
		opened = opened + 1
		return { read = function() return files[path] end, close = function() end }
	end,
})

dofile("offline/words-part.lua")
local own = T4OwnWords

same("by the English line", own("German", "Wetter", "Weather"), "Das Wetter")
same("a later file wins, BOM and CRLF are fine", own("german", "Musik", "Music"), "Die Musik")
same("a gap the old line has", own("german", "Was {name} here?", "x"), "War {name} da?")
same("a gap it does not have is left out", own("german", "Yes", "Yes"), nil)
same("a lone line is left out", own("german", "Lonely line", "Lonely line"), nil)
same("half a letter is not eaten", own("german", "Sommer im Жанр \208\160", "y"), "Sommer im Жанр \208\160")
same("nothing for this line", own("german", "Ende", "End"), nil)
same("files are read once", opened, 2)
same("another language has none", own("French", "Musique", "Music"), nil)
same("no language is English", own(false, "Music", "Music"), nil)
report("words")
