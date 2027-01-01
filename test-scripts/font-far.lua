-- Which letters of a font does the game find? Goes through the Chinese signs and prints where the answer changes.
local NAMES = { "T4VAOld_", "T4VBNew_", "T4VCOld_", "T4UIHei_", "T4ZhuqueFangsongtechnicalpreview_" }
local function utf8(u) return string.char(224 + u / 4096, 128 + (u / 64) % 64, 128 + u % 64) end
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			for _, n in ipairs(NAMES) do
				local f = g_UI4K.raw_font(n .. ", 40, aa")
				for _, part in ipairs{ { 0x3000, 0x30FF }, { 0x4E00, 0x9FA5 }, { 0xFF01, 0xFF5E } } do
					local good, last, changes = 0, nil, {}
					for u = part[1], part[2] do
						local ok = g_UI4K.raw_valid(f, utf8(u)) and true or false
						if ok then good = good + 1 end
						if ok ~= last and #changes < 12 then changes[#changes + 1] = string.format("%04X", u) .. (ok and "+" or "-") end
						last = ok
					end
					say("far", n, string.format("%04X", part[1]), "found", good, "of", part[2] - part[1] + 1, table.concat(changes, " "))
				end
			end
			say("errors", g_T4FONTS.errors)
		end,
	},
}
