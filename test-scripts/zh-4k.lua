-- Chinese test at 3840x2160 and 140%: main screens, then boxes with the longest and most mixed texts (numbers, tags, quotes). Needs chinese/put.sh on.
return {
	scenario = "screens", width = 3840, height = 2160, ui_size = 768, zh = true,
	steps = {
		function(h)
			local function say(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: " .. table.concat(t, " ")) FlushLogFile()
			end
			local ok, tour = pdofile("ui4k-dev/test-scripts/lib/rtltour.lua")
			if not ok then say("tour:", tour) return end
			local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
			if not load("Heaven Island 2", say, 2) then return end
			tour(h, say, "zh4k", "short")
			-- the text as every box draws it: long ones, one after another, in the game's own message box
			local n = 0
			for _, id in ipairs(rawget(_G, "g_ZHTEST") or { "10661", "27104", "17404", "14566", "31360" }) do
				local text = TranslationTable[id]
				if text then
					n = n + 1
					CreateRealTimeThread(function() WaitMessage("总统阁下请看", text, "好", terminal.desktop) end)
					Sleep(1200)
					h.shot("zh4k_text_" .. id)
					local d = terminal.desktop
					for i = #d, 1, -1 do if IsKindOf(d[i], "MsgBox") or d[i].class == "MsgBox" then d[i]:delete() break end end
					Sleep(400)
				end
			end
			say("errors", g_T4RULES and g_T4RULES.errors, "texts laid out", (rawget(_G, "g_T4ZH") or {}).parsed, "boxes", n)
		end,
	},
}
