-- The larger mouse cursor without the interface scaling (run as "cursor-alone:noshim"): the size then goes by
-- the screen height against 1080 lines. Also shows whether pictures made in an earlier run are used again.
return {
	width = 3840, height = 2160, windowed = false, scenario = "screens",
	steps = {
		function(h)
			local function P(...)
				local t = { ... }
				for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
				print("[UI4K] TEST: CUR " .. table.concat(t, " "))
			end
			local C = rawget(_G, "g_T4CURSOR")
			if not C then P("the cursor script is not loaded") return end
			local cur = GetMouseCursor()
			P("interface scaling loaded", rawget(_G, "g_UI4K") ~= nil, "| screen", UIL.GetScreenSize(), "| engine has", cur, "| measures", UIL.MeasureImage(cur))
			Sleep(2500)
			SetAppMouseCursor("UI/cursor/DemolishCursor.tga")
			P("demolish:", GetMouseCursor(), UIL.MeasureImage(GetMouseCursor()))
			Sleep(2500)
			SetAppMouseCursor("UI/cursor/Cursor.tga")
		end,
	},
}
