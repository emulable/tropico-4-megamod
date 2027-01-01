-- The game's Lua and "(a or b) and true or false": which value comes out. No city, saves nothing.
return {
	scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: LUA " .. table.concat(t, " ")) FlushLogFile()
			end
			local one, no, word, yes = 1, false, "word", true
			local function a() return one end
			local function b() return no end
			P("version", _VERSION)
			P("(1 or no) and true or false =", (one or no) and true or false)
			P("(no or 1) and true or false =", (no or one) and true or false)
			P("(f() or g()) and true or false =", (a() or b()) and true or false)
			P("yes and (f() or g()) and true or false =", yes and (a() or b()) and true or false)
			P("f() and true or false =", a() and true or false)
			P("(1 or no) and yes and true or false =", (one or no) and yes and true or false)
			P("(1 or no) and word and true or false =", (one or no) and word and true or false)
			P("(yes and 1) and true or false =", (yes and one) and true or false)
			P("(1 or no) and word or no =", (one or no) and word or no)
			P("(1 or no) and f() or no =", (one or no) and b() or no)
			P("not not (1 or no) =", not not (one or no))
			P("not not (f() or g()) =", not not (a() or b()))
			P("yes and not not (f() or g()) =", yes and not not (a() or b()))
			P("if:", (function() if one or no then return true end return false end)())
			P("end")
		end,
	},
}
