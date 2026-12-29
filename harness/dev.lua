-- Dev only (installed first in <LiveDlc>/game/core): make the log survive a hard crash,
-- and optionally trace every engine UI call so the last line written names the call that died.
if not os.getenv("T4_TEST") then return end	-- left behind by a test that was cut off: do nothing (run-test.ps1 sets it)
local params = rawget(_G, "g_UI4KParams") or {}

-- Quiet runs make no sound (T4_QUIET=1, or T4_MUTE=1 alone): every volume the game sets becomes 0 for this run. Nothing is saved, so
-- the player's own volume settings stay as they are. (The Windows volume mixer is not used: it would remember
-- the mute for the next real start of the game.)
if params.mute then
	local m = rawget(_G, "g_UI4KMute")
	if not m then
		m = { set_type = rawget(_G, "SetTypeVolume"), set_bink = UIL.SetBinkVolume }
		rawset(_G, "g_UI4KMute", m)
		if m.set_type then SetTypeVolume = function(id, volume) return m.set_type(id, 0) end end
		if m.set_bink then UIL.SetBinkVolume = function(volume) return m.set_bink(0) end end
		print("[UI4K] quiet run: sound muted (types " .. tostring(m.set_type ~= nil) .. ", movies " .. tostring(m.set_bink ~= nil) .. ")")
	end
	function OnMsg.Autorun()
		-- sound types that got their volume before this file ran, and the movie player's own volume call
		local s = rawget(_G, "sound")
		if m.set_type and s and s.types then
			for i = 1, #s.types do m.set_type(s.types[i].id, 0) end
		end
		local bp = rawget(_G, "BinkPlayer")
		if bp and bp.SetVolume and m.bink_class ~= bp.SetVolume then
			local orig = bp.SetVolume
			bp.SetVolume = function(self, volume) return orig(self, 0) end
			m.bink_class = bp.SetVolume
		end
	end
end
local flush = rawget(_G, "FlushLogFile")
if flush then
	local oprint = print
	print = function(...)
		oprint(...)
		flush()
	end
	CreateRealTimeThread(function()
		while true do
			flush()
			Sleep(50)
		end
	end)
end
print("[UI4K] dev: log flushing " .. (flush and "on" or "unavailable"))

-- Font heights, written to a side file (AppData/ui4k_fonts.txt) and never through print: print reaches the
-- on-screen console log, which itself measures text, so reporting from inside a measurement would loop.
-- Callers divide by these heights, and integer division by zero kills the game without a trace.
-- Called by test.lua once ui4k.lua has wrapped UIL, so it sees what the game's Lua sees.
function UI4KDevFontLog()
	if not (params.fontlog and rawget(_G, "io") and io.open) then return end
	local fh = io.open("AppData/ui4k_fonts.txt", "w")
	local f = UIL.MeasureText
	local seen = {}
	if fh and f then
		local function note(text, font, ...)
			local r = (...)
			local h = r
			if r and IsBox(r) then h = r:sizey() elseif r and IsPoint(r) then h = r:y() end
			local key = tostring(font) .. "=" .. tostring(h)
			if not seen[key] then -- each distinct (font, height) once, so the file stays small
				seen[key] = true
				fh:write("MeasureText('', " .. tostring(font) .. ") -> " ..
					tostring(r) .. " | height " .. tostring(h) .. "\n")
				fh:flush()
			end
			return ...
		end
		UIL.MeasureText = function(text, ...)
			if text == "" then return note(text, (...), f(text, ...)) end
			return f(text, ...)
		end
		print("[UI4K] dev: logging font heights to AppData/ui4k_fonts.txt")
	end
end

-- called by test.lua after ui4k.lua has wrapped everything
function UI4KDevTrace()
	local budget = params.trace
	if not budget then return end
	if budget == true then budget = 4000 end
	local traceback = rawget(_G, "debug") and debug.traceback
	local function show(v)
		local t = tostring(v)
		if type(v) == "string" and #t > 40 then t = string.sub(t, 1, 40) .. "~" end
		return t
	end
	local busy = false
	local function wrap(tbl, tname, name)
		local f = rawget(tbl, name)
		if type(f) ~= "function" then return end
		rawset(tbl, name, function(...)
			-- printing reaches the on-screen console log, which measures text: never trace from inside a trace
			if budget <= 0 or busy then return f(...) end
			budget = budget - 1
			busy = true
			local s = "[T] " .. tname .. name .. "("
			for i = 1, select("#", ...) do
				s = s .. (i > 1 and ", " or "") .. show((select(i, ...)))
			end
			print(s .. ")")
			if name == "MeasureText" and (...) == "" and traceback then
				print("[T]    from: " .. string.gsub(traceback("", 2), "%s+", " "))
			end
			busy = false
			return f(...)
		end)
	end
	-- frame markers: is the game still inside the UI draw when it dies?
	local oRenderUIL = rawget(_G, "RenderUIL")
	if oRenderUIL then
		local frame = 0
		RenderUIL = function(...)
			frame = frame + 1
			if frame <= 4 then print("[T] ---- RenderUIL " .. frame .. " begin") end
			oRenderUIL(...)
			if frame <= 4 then print("[T] ---- RenderUIL " .. frame .. " end") end
		end
	else
		print("[UI4K] dev: RenderUIL not defined yet")
	end
	local skip = { GetScreenSize = true, Invalidate = true, HasWaitingItems = true }
	local names = {}
	for name in pairs(UIL) do names[#names + 1] = name end
	for i = 1, #names do
		if not skip[names[i]] then wrap(UIL, "UIL.", names[i]) end
	end
	for _, name in ipairs{ "GetMousePos", "SetMousePos", "MouseEvent" } do wrap(terminal, "terminal.", name) end
	for _, name in ipairs{ "GetTerrainCursorXY", "GetTerrainCursorObjXY", "GetTerrainCursorObjSelXY", "ScreenToGame", "GameToScreen" } do wrap(_G, "", name) end
	print("[UI4K] dev: tracing the first " .. budget .. " engine UI calls")
end
