-- A quick try of the troubled city: every trouble squeezed into two years, nothing saved. tools\savetest.sh
return { scenario = "game", steps = { function(h)
	local ok, trouble = pdofile("ui4k-dev/test-scripts/lib/trouble.lua")
	local up, year0, say = trouble({ save = "Heaven Island 2", years = 2, seconds = 60, squeeze = true }, h)
	if up then local ok, log = pdofile("ui4k-dev/test-scripts/lib/chartlog.lua") log(year0 - 4, say) end
	if up then say("END") end
end } }
