-- Tropico 4 Megamod: Arabic from right to left (only when t4_lang.lua has put the Arabic texts in).
--
-- Works UNDER ui4k.lua, in real pixels: it loads before it (t4... < ui4k), so the functions ui4k.lua takes for the
-- engine's own are the ones made here.
--
-- Two things are done, each in one place (the letters of the texts are joined already: arabic/shape.py):
--   1. each piece of text is turned round just before it is drawn (visual(), below), numbers and Latin words excepted.
--      The game breaks lines before that, with the text in reading order, so the breaks are right;
--   2. every place on the screen is mirrored: x becomes width - x, on the way out (drawing) and on the way in (mouse).
--      What the game puts at the left edge then stands at the right one, and the pieces of a line follow from right to
--      left without any change to the game's own layout.
-- The island itself is not mirrored. What works out left and right there asks T4Mirrored().
if rawget(_G, "const") and const.XBOX then return end
if rawget(_G, "g_T4Tongue") ~= "Arabic" then return end

local R = rawget(_G, "g_T4RTL")
if not R then
	R = { mirror = true, flip = true, orig = {}, seen = {}, turned = 0 }
	rawset(_G, "g_T4RTL", R)
end
function T4Mirrored() return R.mirror end

---------------------------------------------------------------------------------------------------
-- text in the order in which it is drawn

local function chars(s) -- UTF-8 string -> list of characters
	local t, n, i = {}, 0, 1
	while i <= #s do
		local b = string.byte(s, i)
		local l = b < 128 and 1 or b < 224 and 2 or b < 240 and 3 or 4
		n = n + 1
		t[n] = string.sub(s, i, i + l - 1)
		i = i + l
	end
	return t, n
end

local function is_arabic(c) -- U+0600..06FF, U+0750..077F, U+FB50..FDFF, U+FE70..FEFF
	if #c == 2 then
		local a, b = string.byte(c, 1, 2)
		return a >= 216 and a <= 219 or a == 221 and b >= 144
	elseif #c == 3 then
		local a, b, d = string.byte(c, 1, 3)
		return a == 239 and (b >= 173 and b <= 183 or b == 185 and d >= 176 or b == 186 or b == 187)
	end
	return false
end

local MIRROR = { ["("] = ")", [")"] = "(", ["["] = "]", ["]"] = "[", ["<"] = ">", [">"] = "<", ["«"] = "»", ["»"] = "«" }

-- A small part of the Unicode rules for mixed directions, enough for a game: the line runs from right to left; Latin
-- words, and numbers with their signs ($1,000  +25%  12/30), keep their own order.
local function turn(s)
	local t, n = chars(s)
	-- a vowel mark (U+064B to U+065F) stays with its letter: the two are turned as one
	if string.find(s, "\217[\139-\159]") then
		local u, m = {}, 0
		for i = 1, n do
			local c = t[i]
			if m > 0 and string.find(c, "^\217[\139-\159]$") then u[m] = u[m] .. c else m = m + 1 u[m] = c end
		end
		t, n = u, m
	end
	local kind = {}	-- "R" Arabic, "L" Latin and other letters, "D" digit, "N" the rest
	for i = 1, n do
		local c = t[i]
		if is_arabic(string.match(c, "^[%z\1-\127\194-\244][\128-\191]*")) then kind[i] = "R"
		elseif string.find(c, "^%d$") then kind[i] = "D"
		elseif string.find(c, "^%a$") or #c > 1 and not MIRROR[c] and c ~= "…" and c ~= "—" and c ~= "–" and c ~= "•" and c ~= "“" and c ~= "”" then kind[i] = "L"
		else kind[i] = "N" end
	end
	for i = 1, n do	-- signs that belong to a number
		local c = t[i]
		if kind[i] == "N" then
			if string.find(c, "^[%.,:/]$") and kind[i - 1] == "D" and kind[i + 1] == "D" then kind[i] = "D"
			elseif string.find(c, "^[%$%+%-#]$") and (kind[i + 1] == "D" or kind[i + 1] == "N" and string.find(t[i + 1] or "", "^[%$%+%-]$") and kind[i + 2] == "D") then kind[i] = "D"
			elseif c == "%" and kind[i - 1] == "D" then kind[i] = "D" end
		end
	end
	local strong = "R"
	for i = 1, n do	-- what lies between two Latin words goes with them, and so does a number after one
		local k = kind[i]
		if k == "R" then strong = "R"
		elseif k == "L" then strong = "L"
		elseif k == "D" then
			if strong == "L" then kind[i] = "L" end
		elseif strong == "L" then
			local j = i
			while kind[j] == "N" do j = j + 1 end
			if kind[j] == "L" or kind[j] == "D" then for m = i, j - 1 do kind[m] = "L" end end
		end
	end
	local out, m, i = {}, 0, n
	while i >= 1 do
		if kind[i] == "L" or kind[i] == "D" then
			local j, k = i, kind[i]
			while j > 1 and kind[j - 1] == k do j = j - 1 end
			for q = j, i do m = m + 1 out[m] = t[q] end
			i = j - 1
		else
			m = m + 1
			out[m] = MIRROR[t[i]] or t[i]
			i = i - 1
		end
	end
	return table.concat(out)
end

local cache, cached = {}, 0
local function visual(s)
	if not R.flip or type(s) ~= "string" then return s end
	local v = cache[s]
	if v then return v end
	v = s
	if string.find(s, "[\216-\221\239]") then
		v = turn(s)
		-- the engine squeezes a string that ends in a space; these spaces come first in reading order and lie at the far side
		v = string.gsub(v, " +$", "")
		R.turned = R.turned + 1
	elseif R.mirror and string.find(s, "^%s*[^%a%d%s]+%s*$") then
		v = turn(s)	-- a bracket or a dash alone
	elseif R.mirror then
		-- a number or an English word with a sign or a space at one end: that end is the other one now
		local a, b, c = string.match(s, "^([%s%.,:;!?%)%(]*)(.-)([%s%.,:;!?%(%)]*)$")
		if b and b ~= "" and (a ~= "" or c ~= "") then v = string.gsub(turn(c) .. b .. turn(a), " +$", "") end
	end
	cached = cached + 1
	if cached > 6000 then cache, cached = {}, 0 end
	cache[s] = v
	return v
end
R.visual, R.turn = visual, turn

---------------------------------------------------------------------------------------------------
-- places on the screen, mirrored. The engine's functions are taken once; ui4k.lua keeps what it finds here.

local orig = R.orig
local first = not R.wrapped
local function own(tbl, prefix, name)
	local key = prefix .. name
	if orig[key] == nil then orig[key] = rawget(tbl, name) or false end
	return orig[key]
end
local oScreen = own(UIL, "UIL.", "GetScreenSize")
local function W() return oScreen():maxx() end
local function MP(p) return point(W() - p:x(), p:y()) end
local function MB(b) local w = W() return box(w - b:maxx(), b:miny(), w - b:minx(), b:maxy()) end
R.MP, R.MB = MP, MB

if first then
	R.wrapped = true
	local oMeasure = own(UIL, "UIL.", "MeasureText")
	local function width(text, font)
		if font then return oMeasure(text, font):sizex() end
		return oMeasure(text):sizex()
	end
	for _, name in ipairs{ "DrawSolidRect", "DrawMinimap", "DrawHRect", "DrawSVRect", "SetClipRect" } do
		local o = own(UIL, "UIL.", name)
		if o then UIL[name] = function(b, ...)
			if R.mirror and b and IsBox(b) then b = MB(b) end
			return o(b, ...)
		end end
	end
	for _, name in ipairs{ "DrawTexture", "DrawImage", "DrawFrame" } do
		local o = own(UIL, "UIL.", name)
		if o then UIL[name] = function(a, b, ...)
			if R.mirror and b and IsBox(b) then b = MB(b) end
			return o(a, b, ...)
		end end
	end
	local oDraw = own(UIL, "UIL.", "DrawText")
	UIL.DrawText = function(text, where, ...)
		local v = visual(text)
		if R.mirror and where and IsPoint(where) then
			where = point(W() - where:x() - width(text, (...)), where:y())
		end
		return oDraw(v, where, ...)
	end
	for _, name in ipairs{ "StretchText", "StretchTextShadow", "StretchTextOutline" } do
		local o = own(UIL, "UIL.", name)
		if o then UIL[name] = function(text, b, ...)
			local v = visual(text)
			if R.mirror and b and IsBox(b) then
				if b:sizex() == 0 then
					local p = point(W() - b:minx() - width(text, (...)), b:miny())
					b = box(p, p)
				else
					b = MB(b)
				end
			end
			return o(v, b, ...)
		end end
	end
	local oLine = own(UIL, "UIL.", "DrawLine")
	UIL.DrawLine = function(a, b, ...)
		if R.mirror and IsPoint(a) and IsPoint(b) then a, b = MP(a), MP(b) end
		return oLine(a, b, ...)
	end
	local oTri = own(UIL, "UIL.", "DrawSolidTriangle")
	if oTri then UIL.DrawSolidTriangle = function(a, b, c, ...)
		if R.mirror and IsPoint(a) and IsPoint(b) and IsPoint(c) then a, b, c = MP(a), MP(c), MP(b) end
		return oTri(a, b, c, ...)
	end end
	for _, name in ipairs{ "GetClipRect", "GetSafeArea", "GetTransitionRect" } do
		local o = own(UIL, "UIL.", name)
		if o then UIL[name] = function(...)
			local b = o(...)
			if R.mirror and b and IsBox(b) then return MB(b) end
			return b
		end end
	end
	local function descr(d)
		if not R.mirror or type(d) ~= "table" then return d end
		local copy = {}
		for k, v in pairs(d) do
			if type(v) == "userdata" and IsBox(v) then v = MB(v) end
			copy[k] = v
		end
		return copy
	end
	local oCreate = own(UIL, "UIL.", "CreateTransition")
	UIL.CreateTransition = function(d, ...) return oCreate(descr(d), ...) end
	local oChange = own(UIL, "UIL.", "ChangeTransition")
	UIL.ChangeTransition = function(id, d, ...) return oChange(id, descr(d), ...) end

	local oGet, oSet = own(terminal, "terminal.", "GetMousePos"), own(terminal, "terminal.", "SetMousePos")
	terminal.GetMousePos = function(...)
		local p = oGet(...)
		if R.mirror and not R.as_is and p and IsPoint(p) then return MP(p) end
		return p
	end
	if oSet then terminal.SetMousePos = function(p, ...)
		if R.mirror and p and IsPoint(p) then p = MP(p) end
		return oSet(p, ...)
	end end
	for _, name in ipairs{ "GetTerrainCursorXY", "GetTerrainCursorObjXY", "GetTerrainCursorObjSelXY", "ScreenToGame" } do
		local o = own(_G, "_G.", name)
		if o then rawset(_G, name, function(p, ...)
			if R.mirror and p and IsPoint(p) then p = MP(p) end
			return o(p, ...)
		end) end
	end
	local oG2S = own(_G, "_G.", "GameToScreen")
	if oG2S then rawset(_G, "GameToScreen", function(...)
		local function back(p, ...)
			if R.mirror and p and IsPoint(p) then return MP(p), ... end
			return p, ...
		end
		return back(oG2S(...))
	end) end
end

-- the minimap's picture is not turned round, so a click on it and the marks on it are mirrored back inside it
function OnMsg.ClassesGenerate(classdefs)
	local M = classdefs.GameMiniMapDlg
	if not M then return end
	local function inside(self, p, size) -- mirrored within the map's own square
		local b = self.idMiniMapArea.box
		return point(b:minx() + b:maxx() - p:x() - (size or 0), p:y())
	end
	local click, place = M.MouseClick, M.CalcObjMinimapPos
	M.MouseClick = function(self, p, ...) return click(self, R.mirror and inside(self, p) or p, ...) end
	M.CalcObjMinimapPos = function(self, ...)
		local p = place(self, ...)
		return R.mirror and inside(self, p, 5) or p
	end
end

-- the engine's mouse events, on their way in (the scripts set this function anew on every load)
do
	local inner = terminal.MouseEvent
	if inner ~= R.mouse_wrapper and inner ~= (rawget(_G, "g_UI4K") or {}).mouse_wrapper then
		R.mouse_wrapper = function(name, p, ...)
			if R.mirror and p and IsPoint(p) then p = MP(p) end
			return inner(name, p, ...)
		end
		terminal.MouseEvent = R.mouse_wrapper
	end
end

---------------------------------------------------------------------------------------------------
-- after all scripts are loaded

-- At a larger UI size ui4k.lua draws a frame in nine pieces. Mirror the frame as a whole, not each piece, or the corners
-- change sides. So this wrapper goes round ui4k.lua's, once every script is loaded; its places are in the interface's units.
local function wrap_frames()
	if R.frame and UIL.DrawFrame == R.frame then return end
	local inner = UIL.DrawFrame
	R.frame = function(image, b, ...)
		if not R.mirror or not b or not IsBox(b) then return inner(image, b, ...) end
		local w = UIL.GetScreenSize():maxx()
		R.mirror = false
		inner(image, box(w - b:maxx(), b:miny(), w - b:minx(), b:maxy()), ...)
		R.mirror = true
	end
	UIL.DrawFrame = R.frame
end

-- The camera that follows a citizen turns the way the mouse is dragged: for it the mouse is as it is (the island is not
-- mirrored). Its points here are in the interface's units, so the width is too.
local function wrap_citizen_camera()
	local t = rawget(_G, "CitizenCameraTerminalTarget")
	if type(t) ~= "table" or t.T4AsItIs then return end
	t.T4AsItIs = true
	local move = t.OnMousePos
	if move then
		t.OnMousePos = function(self, pt, ...)
			if R.mirror and pt and IsPoint(pt) then pt = point(UIL.GetScreenSize():maxx() - pt:x(), pt:y()) end
			return move(self, pt, ...)
		end
	end
	for _, name in ipairs{ "OnMButtonDown", "OnKbdKeyDown" } do	-- (where it notes where the mouse is)
		local inner = t[name]
		if inner then
			t[name] = function(...)
				local function back(...) R.as_is = false return ... end
				R.as_is = true
				return back(inner(...))
			end
		end
	end
end

function OnMsg.Autorun()
	wrap_frames()
	wrap_citizen_camera()
end
