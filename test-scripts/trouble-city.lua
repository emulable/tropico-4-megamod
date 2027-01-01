-- The troubled test city, the long run: thirteen years of it, saved to %APPDATA%\Tropico 4\t4trouble.sav (outside
-- the player's save folder). About a quarter of an hour. tools\savetest.sh, BATCH_TIMEOUT=1500
return { scenario = "game", steps = { function(h)
	local ok, trouble = pdofile("ui4k-dev/test-scripts/lib/trouble.lua")
	local up, year0, say = trouble({ save = "Heaven Island 2", years = 13, seconds = 900, file = "AppData/t4trouble.sav" }, h)
	if up then local ok, log = pdofile("ui4k-dev/test-scripts/lib/chartlog.lua") log(year0 - 4, say) end
	if up then say("END") end
end } }
