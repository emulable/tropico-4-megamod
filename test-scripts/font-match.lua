-- Which file does the game take for a font name? Widths of one text under many names tell (the files must be in Fonts\ or come with the mod).
local TEXT = "Antonio Lopez 1234567890 Winnipeg"
local NAMES = { "T4NotoNaskhArabic_", "T4NotoSansArabicSemCond_", "T4NotoSansArabic_", "T4NotoSans", "T4Noto", "T4Noto_", "T4", "Noto Sans Arabic", "Noto", "Naskh", "T4UIHei_", "UI Hei", "T4PTSansNarrow_", "T4PTSans_", "PT Sans Narrow", "Sans",
	"T4AtkinsonHyperlegible_", "T4Andika_", "T4Arimo_", "T4CourierPrime_", "T4ZhuqueFangsongtechnicalpreview_", "Droid Sans", "Droid", "Droid Serif", "DejaVu Sans Mono", "DejaVu", "Mikadan Custom", "GnuolaneRg", "Nobody Knows This Font" }
local FAR = "\230\176\145\231\154\132\233\171\152\233\135\143\232\181\132\239\188\140\231\149\140"	-- letters far back in a Chinese font
return {
	scenario = "screens", ui_size = 1080,
	steps = {
		function(h)
			local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile() end
			local raw_font, raw_measure, raw_valid = g_UI4K.raw_font, g_UI4K.raw_measure, g_UI4K.raw_valid
			for _, n in ipairs(NAMES) do
				local a, b, c = raw_font(n .. ", 40, aa"), raw_font(n .. ", 40, aa, bold"), raw_font(n .. ", 40, aa, italic")
				say("match", n, "=", raw_measure(TEXT, a):sizex(), raw_measure(TEXT, b):sizex(), raw_measure(TEXT, c):sizex(), "ar", raw_valid(a, "\216\179"), "ru", raw_valid(a, "\208\150"), "zh", raw_valid(a, "\228\184\173"), "far", raw_valid(a, FAR), "there", T4FontThere(n))
			end
			for _, f in ipairs(T4FontList()) do if f.family then local s = T4FontStyle(f.family, 20) say("list", f.family, "=", FontStyles[s], "there", T4FontThere(f.family)) end end
			say("errors", g_T4FONTS.errors)
		end,
	},
}
