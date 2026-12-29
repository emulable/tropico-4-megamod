-- Ways to write into the folder Fonts, and what a file handle can do (looks only; writes Fonts/t4probe_*.ttf in the test copy)
return {
	scenario = "walk", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] WALK: " .. table.concat(t, " ")) FlushLogFile() end
			local src = "AppData/4K UI Scaling/Fonts/verdana.ttf"
			local a = io.open(src, "rb")
			local m = {} for k in pairs(getmetatable(a) and (getmetatable(a).__index or getmetatable(a)) or {}) do m[#m + 1] = tostring(k) end table.sort(m) say("handle", table.concat(m, " "))
			say("seek", pcall(function() return a:seek("set", 12) end)) say("4 bytes", pcall(function() return a:read(4) end)) a:close()
			say("size", pcall(io.getsize, src)) say("meta", pcall(io.getmetadata, src))
			local ok, md = pcall(io.getmetadata, src) if type(md) == "table" then for k, v in pairs(md) do say("  meta", k, v) end end
			say("CopyFile", pcall(CopyFile, src, "Fonts/t4probe_a.ttf"), "there", io.exists("Fonts/t4probe_a.ttf"))
			for _, p in ipairs{ "Fonts/t4probe_b.ttf", "./Fonts/t4probe_c.ttf", "t4probe_d.ttf", "write/t4probe_e.ttf", "Fonts\\t4probe_f.ttf", "../t4copy/Fonts/t4probe_g.ttf" } do
				local ok, f, err = pcall(io.open, p, "wb") say("open", p, ok, f, err) if ok and f then f:write("x") f:close() end
			end
			say("createpath", pcall(io.createpath, "Fonts/")) local f, e = io.open("Fonts/t4probe_h.ttf", "wb") say("after createpath", f, e) if f then f:close() end
			for _, n in ipairs{ "GetExecutablePath", "ExePath", "GetCWD", "GetAppPath", "ConvertToOSPath", "GetOSPath", "GetModuleFileName" } do say(n, rawget(_G, n)) end
			local t = {} for k, v in pairs(_G) do if type(k) == "string" and type(v) == "function" and (k:find("Path") or k:find("File") or k:find("Folder") or k:find("Dir")) then t[#t + 1] = k end end table.sort(t) for i = 1, #t, 12 do say("fn", table.concat(t, " ", i, Min(i + 11, #t))) end
			local ok, l = pcall(io.listfiles, "Fonts/", "*.ttf", "") for i = 1, #(l or "") do say(l[i]) end
		end,
	},
}
