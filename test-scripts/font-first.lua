-- The first start with the mod's own fonts: are they copied, whole, and offered? For a language in turn.
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			local G = g_T4FONTS
			for _, e in ipairs(G.own) do say("own", e.file, e.family, e.trouble or "fine", e.path) end
			for _, f in ipairs(io.listfiles("write/Fonts/", "own-*.ttf") or {}) do say("copy", f, io.getsize(f)) end
			for _, f in ipairs(T4FontList()) do say("offered", f.name, f.trouble or "fine", f.family and T4FontThere(f.family)) end
			say("errors", G.errors)
		end,
	},
}
