-- 40 years at several settings of Same-sex couples (first half): test-scripts/lib/couplestrial.lua
return { scenario = "game", lang = "english", steps = { function(h)
	local ok, trial = pdofile("ui4k-dev/test-scripts/lib/couplestrial.lua")
	trial({ { "shipped-a", 20, false }, { "c0", 0, true }, { "c20", 20, true }, { "c40", 40, true },
		{ "c60", 60, true }, { "c80", 80, true }, { "c100", 100, true } })
end } }
