-- 40 years at several settings of Same-sex couples (second half): test-scripts/lib/couplestrial.lua
return { scenario = "game", lang = "english", steps = { function(h)
	local ok, trial = pdofile("ui4k-dev/test-scripts/lib/couplestrial.lua")
	trial({ { "shipped-b", 20, false }, { "c10", 10, true }, { "c30", 30, true }, { "c50", 50, true },
		{ "c70", 70, true }, { "c90", 90, true } })
end } }
