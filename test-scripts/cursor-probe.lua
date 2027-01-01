-- Probe: how the game makes its mouse cursor, and whether it takes a larger picture from a loose file.
-- Writes two small test pictures into %APPDATA%\Tropico 4 (ui4k_cursor_probe*.tga); the runner script deletes them.
return {
	width = false, scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: CUR " .. table.concat(t, " "))
			end
			P("config.UseDXCursor", rawget(config, "UseDXCursor"), "CursorClipping", rawget(config, "CursorClipping"))
			local cur = GetMouseCursor()
			P("GetMouseCursor", cur, "hidden", IsMouseCursorHidden())
			P("measure", UIL.MeasureImage(cur))
			-- 1. can io.open read a packed file, or an AppData/ path?
			local f = io.open("UI/Cursor/cursor.tga", "rb")
			P("io.open packed path", f ~= nil)
			if f then f:close() end
			-- 2. CopyFile out of the pack
			local ok, r = pcall(CopyFile, "UI/Cursor/cursor.tga", "AppData/ui4k_cursor_probe.tga")
			P("CopyFile pack -> AppData", ok, r, "exists", io.exists("AppData/ui4k_cursor_probe.tga"))
			local f2 = io.open("AppData/ui4k_cursor_probe.tga", "rb")
			P("io.open AppData/ path", f2 ~= nil)
			local data
			if f2 then data = f2:read("*a") f2:close() end
			local osl = rawget(_G, "os")
			P("os lib", type(osl), "getenv", osl and type(osl.getenv))
			local appdata = osl and osl.getenv and osl.getenv("APPDATA")
			if not data and appdata then
				local f3 = io.open(appdata .. "\\Tropico 4\\ui4k_cursor_probe.tga", "rb")
				P("io.open real AppData path", f3 ~= nil)
				if f3 then data = f3:read("*a") f3:close() end
			end
			P("bytes read", data and #data)
			if not data then return end
			-- 3. a picture three times the size (nearest neighbour), and a hotspot picture: one white dot at 6,3
			local b = string.byte
			local w, hgt = b(data, 13) + b(data, 14) * 256, b(data, 15) + b(data, 16) * 256
			P("source", w, hgt, "bpp", b(data, 17), "type", b(data, 3), "desc", b(data, 18))
			local k = 3
			local W, H = w * k, hgt * k
			local function header() return string.char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, W % 256, W / 256, H % 256, H / 256, 32, 8) end
			local rows = {}
			for y = 0, hgt - 1 do
				local px = {}
				for x = 0, w - 1 do
					local o = 18 + (y * w + x) * 4
					local p = string.sub(data, o + 1, o + 4)
					for i = 1, k do px[#px + 1] = p end
				end
				local row = table.concat(px)
				for i = 1, k do rows[#rows + 1] = row end
			end
			local big = header() .. table.concat(rows)
			local hot = {}
			for y = H - 1, 0, -1 do           -- file rows run bottom to top
				local px = {}
				for x = 0, W - 1 do px[#px + 1] = (x == 6 and y == 3) and string.char(255, 255, 255, 255) or string.char(0, 0, 0, 0) end
				hot[#hot + 1] = table.concat(px)
			end
			local hotfile = header() .. table.concat(hot)
			local function write(name, s)
				local paths = { "AppData/" .. name }
				if appdata then paths[#paths + 1] = appdata .. "\\Tropico 4\\" .. name end
				for i = 1, #paths do
					local o = io.open(paths[i], "wb")
					if o then o:write(s) o:close() P("wrote", name, "via form", i, "exists", io.exists("AppData/" .. name)) return true end
				end
				P("could not write", name)
			end
			write("ui4k_cursor_probe3.tga", big)
			write("ui4k_cursor_probe3.hotspot.tga", hotfile)
			P("measure big", UIL.MeasureImage("AppData/ui4k_cursor_probe3.tga"))
			h.shot("before")
			local ok2, r2 = pcall(SetAppMouseCursor, "AppData/ui4k_cursor_probe3.tga")
			P("SetAppMouseCursor big", ok2, r2, "now", GetMouseCursor())
			P("HOLD big")
			Sleep(9000)
			SetAppMouseCursor("UI/cursor/Cursor.tga")
			P("HOLD normal", GetMouseCursor())
			Sleep(6000)
		end,
	},
}
