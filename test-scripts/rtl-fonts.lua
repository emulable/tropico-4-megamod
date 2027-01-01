-- Fonts for Arabic side by side: the files must lie in Fonts\ beside the game's exe, arabic/t4rtl.lua in its script folders.
local LINES = { "Overall Happiness 81%  اﻟﺴﻌﺎدة اﻟﻌﺎﻣﺔ", "ﺳﻴﺎدة اﻟﺮﺋﻴﺲ، ﻟﻘﺪ اﻧﻬﺎرت اﻷﺳﻮاق اﻟﻌﺎﻟﻤﻴﺔ! ﻟﺪﻳﻨﺎ 1,250 ﻣﻮاﻃﻨﺎ و$25,000 (+15%).", "أزﻣﺔ اﻗﺘﺼﺎدﻳﺔ ﻋﺎﻟﻤﻴﺔ!", "ﺑﻨﺎء ﺳﺠﻦ، دار ﺳﻴﻨﻤﺎ، ﻣﺘﺤﻒ اﻟﻄﻔﻮﻟﺔ، ﻣﻜﺘﺐ اﻟﻬﺠﺮة، ﺟﻮدة اﻟﺮﻋﺎﻳﺔ اﻟﺼﺤﻴﺔ" }
local FONTS = { "GnuolaneRg, 22, aa", "Arial, 21, aa", "Cairo, 19, aa", "Cairo, 19, aa, bold", "Lalezar, 19, aa", "GnuolaneRg, 30, aa, bold", "Arial, 29, aa, bold", "Lalezar, 25, aa" }
return {
	scenario = "screens", ui_size = 1080, rtl = { mirror = false, texts = false },
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			tour(h, say, "f", "fonts", LINES, FONTS)
		end,
	},
}
