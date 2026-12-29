-- T4CURSOR: a mouse cursor that grows with the screen, with an optional shadow, for Tropico 4.
--
-- The game's cursors are small pictures (32 x 32 dots, .tga files inside a pack) and Windows shows them dot for
-- dot. On a 4K screen the pointer is therefore half as tall as at 1080p, and smaller still when the game renders
-- above the screen's own resolution (NVIDIA DSR, AMD VSR).
--
-- The engine takes a cursor picture of any size, from any path, and a companion picture "<name>.hotspot.tga"
-- that marks the dot which does the clicking. So this file makes larger pictures itself, in script, from the
-- game's own, the first time each one is needed:
--   * reads the game's picture and its hotspot picture
--   * enlarges it smoothly and, if wanted, puts a soft shadow under it
--   * writes the result to AppData/4K UI Scaling/ (that is %APPDATA%\Tropico 4\4K UI Scaling) and hands the
--     engine that file in place of the original
-- No file of the game is replaced, and the pictures are made on the player's own PC from their own game files.
-- A picture is made once and used again in later sessions; its file name carries a check sum of the game's
-- picture, so a changed original (another mod's cursor, say) gets new pictures by itself.
--
-- Size. By default the cursor follows the interface: the scale of ui4k.lua, or without that file the screen
-- height against 1080 lines. Options > General > Cursor Size picks a share of that (50% to 200%), or "Original"
-- for the game's own size. Cursor Shadow is On or Off; Original with the shadow Off is the game's own cursor,
-- untouched. Both settings are saved with the video options. The cursor is never made smaller than the game's
-- own, and no picture is made larger than 256 dots, the largest cursor a graphics card draws by itself.
--
-- Lua numbers are 32-bit integers in this engine, so everything below is whole-number arithmetic.
-- The file runs once per Lua load (base scripts at start-up, then again when the DLC scripts replace them).

if rawget(_G, "const") and const.XBOX then return end

local C = rawget(_G, "g_T4CURSOR")
if not C then
	C = {
		orig = {},       -- engine functions as they were before wrapping
		made = {},       -- [source path in lower case .. "|" .. variant] = path of the picture made, false = cannot be made
		source = {},     -- [path of a picture made, lower case] = the game's path it was made from
		dims = {},       -- [path of a picture made, lower case] = { width, height } of the cursor in it, shadow not counted
		k16 = false,     -- the size and shadow the engine's cursors were last made for (see variant below)
		sh = false,
		app = false,     -- the cursor the game last asked for (its own path); the engine has the enlarged one
		waitfile = false,
		size = false,    -- Cursor Size chosen in the options screen this session; false = read the saved options
		shadow = false,  -- Cursor Shadow, valid when size is not false
		folder = false,  -- the folder for the pictures has been made
		listening = false,
	}
	rawset(_G, "g_T4CURSOR", C)
end

-- The player's language: T(text) is the text in the language the game is set to, or in English if there is none for it. The
-- words stand at the end of the file, put there by lang-src/build.py: change them in lang-src, not here.
local WORDS = {}	-- language, in small letters -> { English text = that text }
local function T(text)
	local lang = C.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	local words = type(lang) == "string" and WORDS[string.lower(lang)]
	local shown = words and words[text] or text
	local own = rawget(_G, "T4OwnWords")
	return own and own(lang, shown, text) or shown
end

local dev = rawget(_G, "g_UI4KParams") -- test runs only: cursor_size, cursor_shadow

local DIR = "AppData/4K UI Scaling/"
local MAX = 256      -- no picture is made larger than this
local VERSION = 1    -- of the way the pictures are made; part of their file names, so a change here makes new ones
local SIZES = {
	{ value = 0, text = "Original" },
	{ value = 50, text = "50%" },
	{ value = 75, text = "75%" },
	{ value = 100, text = "100%" },
	{ value = 125, text = "125%" },
	{ value = 150, text = "150%" },
	{ value = 200, text = "200%" },
}
local function valid_size(v)
	for i = 1, #SIZES do
		if SIZES[i].value == v then return v end
	end
end

local byte, char, sub, rep, lower, concat = string.byte, string.char, string.sub, string.rep, string.lower, table.concat

---------------------------------------------------------------------------------------------------
-- settings

-- what the saved video options say: size (0, or per cent of the interface scale), shadow (true / false)
local function stored(options)
	local size, shadow = 100, true
	if type(options) == "table" then
		size = valid_size(options.CursorSize) or 100
		shadow = options.CursorShadow ~= "Off"
	end
	return size, shadow
end

local function settings()
	local size, shadow
	if C.size ~= false then
		size, shadow = C.size, C.shadow
	else
		local storage = rawget(_G, "DeveloperStorage")
		size, shadow = stored(type(storage) == "table" and storage.EngineOptions)
	end
	if dev and dev.cursor_size ~= nil then size = dev.cursor_size end
	if dev and dev.cursor_shadow ~= nil then shadow = dev.cursor_shadow end
	return size, shadow
end

-- the scale of the interface as a fraction
local function interface_scale()
	local U = rawget(_G, "g_UI4K")
	if U and U.num and U.den then
		if U.real_h and U.real_h > 0 then return U.num, U.den end
		return 1, 1
	end
	local ok, b = pcall(UIL.GetScreenSize)
	local h = ok and b and b:maxy() or 0
	if h * 9 > 1080 * 10 then return h, 1080 end -- the same threshold as ui4k.lua: above 1200 lines
	return 1, 1
end

-- how large to make the pictures: sixteenths of the game's own size, and shadow or not; nil = leave the cursor alone
local function variant()
	local size, shadow = settings()
	local k16 = 16 -- "Original": the game's own size
	if size ~= 0 then
		local n, d = interface_scale()
		k16 = (n * size * 16 + d * 50) / (d * 100)
		if k16 < 16 then k16 = 16 end
	end
	if k16 == 16 and not shadow then return nil end -- nothing to add: the game's own picture, untouched
	return k16, shadow
end

---------------------------------------------------------------------------------------------------
-- pictures

local function read_file(path)
	local f = io.open(path, "rb")
	if not f and rawget(_G, "CopyFile") then -- should the engine not open a file inside a pack: have it copied out first
		local tmp = DIR .. "source.tmp"
		if pcall(CopyFile, path, tmp) then f = io.open(tmp, "rb") end
	end
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

-- A .tga file as four lists of numbers (red, green, blue, alpha), rows from the top, index y * w + x + 1.
-- Handles what the game's cursor pictures are: true colour, 24 or 32 bits, plain or run-length packed.
local function decode(data)
	if not data or #data < 18 then return nil end
	local idlen, cmap, typ = byte(data, 1, 3)
	local w = byte(data, 13) + byte(data, 14) * 256
	local h = byte(data, 15) + byte(data, 16) * 256
	local bpp, desc = byte(data, 17, 18)
	if cmap ~= 0 or (typ ~= 2 and typ ~= 10) or (bpp ~= 32 and bpp ~= 24) then return nil end
	if w < 1 or h < 1 or w > 128 or h > 128 then return nil end
	local n = bpp / 8
	local count = w * h
	local fr, fg, fb, fa = {}, {}, {}, {} -- in file order
	local p = 18 + idlen + 1
	if typ == 2 then
		if #data < p - 1 + count * n then return nil end
		for i = 1, count do
			local b, g, r, a = byte(data, p, p + n - 1)
			fr[i], fg[i], fb[i], fa[i] = r, g, b, a or 255
			p = p + n
		end
	else
		local i = 0
		while i < count do
			local c = byte(data, p)
			if not c then return nil end
			p = p + 1
			local run = c % 128 + 1
			if i + run > count then return nil end
			if c >= 128 then
				local b, g, r, a = byte(data, p, p + n - 1)
				if not r then return nil end
				p = p + n
				for _ = 1, run do
					i = i + 1
					fr[i], fg[i], fb[i], fa[i] = r, g, b, a or 255
				end
			else
				for _ = 1, run do
					local b, g, r, a = byte(data, p, p + n - 1)
					if not r then return nil end
					p = p + n
					i = i + 1
					fr[i], fg[i], fb[i], fa[i] = r, g, b, a or 255
				end
			end
		end
	end
	if desc % 64 >= 32 then -- rows already run from the top
		return w, h, fr, fg, fb, fa
	end
	local R, G, B, A = {}, {}, {}, {}
	for y = 0, h - 1 do
		local from, to = (h - 1 - y) * w, y * w
		for x = 1, w do
			R[to + x], G[to + x], B[to + x], A[to + x] = fr[from + x], fg[from + x], fb[from + x], fa[from + x]
		end
	end
	return w, h, R, G, B, A
end

local function header(w, h)
	return char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w % 256, w / 256, h % 256, h / 256, 32, 8)
end

-- two numbers that change when the bytes do (the Adler sum), so a picture made earlier is used again only
-- while the game's picture it was made from is still the same
local function sums(data, a, b)
	for i = 1, #data do
		a = (a + byte(data, i)) % 65521
		b = (b + a) % 65521
	end
	return a, b
end

-- For each of `count` new dots along one side: the four source dots around it and how much each one counts, in
-- 256ths adding up to 256. The weights are those of the Catmull-Rom curve through the four, which keeps an edge
-- crisper than a straight mix of the nearest two dots does.
local function taps(count, src, k16)
	local idx, wt = {}, {}
	local last = src - 1
	for X = 0, count - 1 do
		-- the middle of new dot X in the source, (X + 1/2) * 16 / k16 - 1/2, in 256ths of a dot;
		-- one whole dot is added so the number is never negative, and taken off again in i
		local s = ((2 * X + 1) * 2048) / k16 + 128
		local i, t = s / 256 - 1, s % 256
		local t2 = t * t / 256
		local t3 = t2 * t / 256
		local w0 = (2 * t2 - t3 - t) / 2
		local w2 = (4 * t2 + t - 3 * t3) / 2
		local w3 = (t3 - t2) / 2
		local w1 = 256 - w0 - w2 - w3
		local o = X * 4
		for j = 1, 4 do
			local at = i + j - 2
			idx[o + j] = at < 0 and 0 or at > last and last or at
		end
		wt[o + 1], wt[o + 2], wt[o + 3], wt[o + 4] = w0, w1, w2, w3
	end
	return idx, wt
end

-- one list of w * h numbers enlarged to W * H: across first, then down; results kept between 0 and `top`
local function enlarge(src, w, h, W, H, xi, xw, yi, yw, top)
	local mid = {}
	for y = 0, h - 1 do
		local row, to = y * w + 1, y * W + 1
		for X = 0, W - 1 do
			local o = X * 4
			mid[to + X] = (src[row + xi[o + 1]] * xw[o + 1] + src[row + xi[o + 2]] * xw[o + 2]
				+ src[row + xi[o + 3]] * xw[o + 3] + src[row + xi[o + 4]] * xw[o + 4]) / 256
		end
	end
	local out = {}
	for Y = 0, H - 1 do
		local o = Y * 4
		local a, b, c, d = yi[o + 1] * W + 1, yi[o + 2] * W + 1, yi[o + 3] * W + 1, yi[o + 4] * W + 1
		local wa, wb, wc, wd = yw[o + 1], yw[o + 2], yw[o + 3], yw[o + 4]
		local to = Y * W + 1
		for X = 0, W - 1 do
			local v = (mid[a + X] * wa + mid[b + X] * wb + mid[c + X] * wc + mid[d + X] * wd + 128) / 256
			out[to + X] = v < 0 and 0 or v > top and top or v
		end
	end
	return out
end

-- a list of w * h numbers blurred: every dot becomes the mean of the 2r+1 dots around it, across and then down
local function blur(src, w, h, r)
	local n = 2 * r + 1
	local mid = {}
	for y = 0, h - 1 do
		local row = y * w + 1
		local sum = 0
		for x = 0, r - 1 do
			if x < w then sum = sum + src[row + x] end
		end
		for x = 0, w - 1 do
			if x + r < w then sum = sum + src[row + x + r] end
			if x - r - 1 >= 0 then sum = sum - src[row + x - r - 1] end
			mid[row + x] = sum / n
		end
	end
	local out = {}
	for x = 0, w - 1 do
		local sum = 0
		for y = 0, r - 1 do
			if y < h then sum = sum + mid[y * w + 1 + x] end
		end
		for y = 0, h - 1 do
			if y + r < h then sum = sum + mid[(y + r) * w + 1 + x] end
			if y - r - 1 >= 0 then sum = sum - mid[(y - r - 1) * w + 1 + x] end
			out[y * w + 1 + x] = sum / n
		end
	end
	return out
end

-- The dot that clicks. The game keeps it in a second picture, "<name>.hotspot.tga": black, with a soft white
-- blob on the spot, and the engine takes the middle of the blob (measured on its own cursors: the arrow clicks
-- at 2,1 and the dynamite at 6,5, which is where the brightness-weighted middle of each blob falls).
-- Returns that dot, or nothing for a picture that is not a hotspot picture.
local function hotspot_of(data)
	local w, h, R, G, B = decode(data)
	if not w then return nil end
	local sw, sx, sy = 0, 0, 0
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local i = y * w + x + 1
			local v = (R[i] + G[i] + B[i]) / 3
			if v > 0 then
				sw, sx, sy = sw + v, sx + v * x, sy + v * y
			end
		end
	end
	if sw == 0 then return nil end
	-- sum / weight, rounded to the nearest dot
	return (sx / sw) + ((sx % sw) * 2 + sw) / (2 * sw), (sy / sw) + ((sy % sw) * 2 + sw) / (2 * sw)
end

local function hot_name(path)
	local hot = string.gsub(path, "%.([^%./\\]*)$", ".hotspot.%1")
	return hot ~= path and hot or nil
end

-- Makes the enlarged picture of one cursor and returns its path. Errors are caught by the caller.
local function make(path, k16, shadow)
	local data = read_file(path)
	local w, h, R, G, B, A = decode(data)
	if not w then error("cannot read the picture " .. tostring(path), 0) end
	local hot = hot_name(path)
	local hot_data = hot and read_file(hot)
	local ix, iy
	if hot_data then ix, iy = hotspot_of(hot_data) end
	-- The shadow lies a dot and a half to the right of the picture and two dots below it, in the game's own
	-- dots, and is two dots soft. The whole picture, shadow included, has to fit in MAX dots.
	local function margins(k)
		if not shadow then return 0, 0, 0 end
		return k * 3 / 32, k / 8, k / 8
	end
	local ox, oy, soft = margins(k16)
	local side = w > h and w or h
	local limit = (MAX - (ox > oy and ox or oy) - soft) * 16 / side
	if k16 > limit then
		k16 = limit
		ox, oy, soft = margins(k16)
	end
	if k16 < 16 then
		k16 = 16
		ox, oy, soft = margins(k16)
	end
	local W, H = (w * k16 + 15) / 16, (h * k16 + 15) / 16
	local W2, H2 = W + ox + soft, H + oy + soft
	-- the file's name says what it was made from and how, so a picture made earlier can be used again
	local a, b = sums(data, 1, 0)
	if hot_data then a, b = sums(hot_data, a, b) end
	local name = string.gsub(lower(path), "%.[^%./\\]*$", "")
	name = DIR .. string.gsub(name, "[^%w]", "_") .. "_" .. k16 .. (shadow and "s" or "") .. "_v" .. VERSION .. "_" .. a .. "_" .. b
	local file, hot_file = name .. ".tga", name .. ".hotspot.tga"
	C.source[lower(file)] = path
	C.dims[lower(file)] = { W, H }
	local size = 18 + W2 * H2 * 4
	local old = io.exists(file) and read_file(file)
	if old and #old == size and (not ix or io.exists(hot_file)) then return file, false end
	old = nil

	local xi, xw = taps(W, w, k16)
	local yi, yw = taps(H, h, k16)
	-- colours are enlarged multiplied by their alpha, or the invisible dots around the picture would bleed in
	local pr, pg, pb = {}, {}, {}
	for i = 1, w * h do
		local al = A[i]
		pr[i], pg[i], pb[i] = R[i] * al, G[i] * al, B[i] * al
	end
	local ea = enlarge(A, w, h, W, H, xi, xw, yi, yw, 255)
	local er = enlarge(pr, w, h, W, H, xi, xw, yi, yw, 65025)
	local eg = enlarge(pg, w, h, W, H, xi, xw, yi, yw, 65025)
	local eb = enlarge(pb, w, h, W, H, xi, xw, yi, yw, 65025)
	-- the shadow: the picture's own outline, moved, blurred, and at a little over half strength
	local sh
	if shadow then
		sh = {}
		for i = 1, W2 * H2 do sh[i] = 0 end
		for y = 0, H - 1 do
			local from, to = y * W + 1, (y + oy) * W2 + ox + 1
			for x = 0, W - 1 do sh[to + x] = ea[from + x] end
		end
		local r = soft >= 2 and soft / 2 or 1
		sh = blur(blur(sh, W2, H2, r), W2, H2, r)
	end
	local rows = {}
	local clear = char(0, 0, 0, 0)
	for y = H2 - 1, 0, -1 do -- the file's rows run from the bottom
		local px = {}
		for x = 0, W2 - 1 do
			local al, r, g, bl = 0, 0, 0, 0
			if x < W and y < H then
				local i = y * W + x + 1
				al, r, g, bl = ea[i], er[i], eg[i], eb[i]
			end
			local s = sh and sh[y * W2 + x + 1] * 150 / 255 or 0
			local alpha = al + s * (255 - al) / 255 -- the picture lying over the shadow
			if alpha <= 0 then
				px[x + 1] = clear
			else
				if alpha > 255 then alpha = 255 end
				r, g, bl = (r + alpha / 2) / alpha, (g + alpha / 2) / alpha, (bl + alpha / 2) / alpha
				px[x + 1] = char(bl > 255 and 255 or bl, g > 255 and 255 or g, r > 255 and 255 or r, alpha)
			end
		end
		rows[#rows + 1] = concat(px)
	end
	-- the hotspot picture first: black, with one white dot (the engine finds the middle of that without rounding)
	if ix then
		local hx, hy = (2 * ix + 1) * k16 / 32, (2 * iy + 1) * k16 / 32
		if hx > W - 1 then hx = W - 1 end
		if hy > H - 1 then hy = H - 1 end
		local hrows = {}
		local blank = rep(clear, W2)
		local marked = rep(clear, hx) .. char(255, 255, 255, 255) .. rep(clear, W2 - hx - 1)
		for y = H2 - 1, 0, -1 do
			hrows[#hrows + 1] = y == hy and marked or blank
		end
		local o = io.open(hot_file, "wb")
		if not o then error("cannot write to " .. DIR, 0) end
		o:write(header(W2, H2), concat(hrows))
		o:close()
	end
	local o = io.open(file, "wb")
	if not o then error("cannot write to " .. DIR, 0) end
	o:write(header(W2, H2), concat(rows))
	o:close()
	return file, true
end

-- the picture to give the engine for one of the game's cursor paths
local function map(path)
	local k16, shadow = variant()
	if not k16 then return path end
	local key = lower(path) .. "|" .. k16 .. (shadow and "s" or "")
	local made = C.made[key]
	if made == nil then
		if not C.folder then
			C.folder = true
			pcall(io.createpath, DIR)
		end
		local ok, result, new = pcall(make, path, k16, shadow)
		made = ok and result or false
		C.made[key] = made
		if ok then
			print("[UI4K] cursor: " .. path .. " -> " .. result .. (new and "" or " (made earlier)"))
		else
			print("[UI4K] cursor: " .. tostring(result) .. "; the game's own picture is used")
		end
	end
	return made or path
end

---------------------------------------------------------------------------------------------------
-- the engine's cursor functions

local function wrap(name, field)
	local o = C.orig[name]
	if o == nil then
		o = rawget(_G, name) or false
		C.orig[name] = o
	end
	if not o then return end
	rawset(_G, name, function(...)
		local path = ...
		if type(path) == "string" and path ~= "" then
			path = C.source[lower(path)] or path -- a picture of ours handed back: go by the game's own path
			C[field] = path
			if field == "app" then C.app_k16, C.app_sh = variant() end
			return o(map(path), select(2, ...))
		end
		C[field] = false
		return o(...)
	end)
end
wrap("SetAppMouseCursor", "app")
wrap("SetWaitMouseCursorFile", "waitfile")

-- size, shadow or interface scale changed: give the engine the fitting pictures of the cursors in use
-- anew: the engine may have lost the picture and still take the same path for done (the after-switching hand-over below
-- did not help a player, 2026-12-28), so the game's own picture goes first and ours after it.
local function refresh(anew)
	local o = C.orig
	C.k16, C.sh = variant()
	if C.waitfile and o.SetWaitMouseCursorFile then
		if anew == true then o.SetWaitMouseCursorFile(C.waitfile) end
		o.SetWaitMouseCursorFile(map(C.waitfile))
	end
	if C.app and o.SetAppMouseCursor then
		C.app_k16, C.app_sh = C.k16, C.sh
		if anew == true then o.SetAppMouseCursor(C.app) end
		o.SetAppMouseCursor(map(C.app))
	end
end
C.refresh = refresh
-- the cursor in use was handed over in another size than the one that is right now
local function outdated(k16, shadow)
	return k16 ~= C.k16 or shadow ~= C.sh or (C.app and (k16 ~= C.app_k16 or shadow ~= C.app_sh)) or false
end

-- A player saw a small arrow like Windows' own, after coming back to the game (2026-12-27) and in the Steam version
-- (2026-12-28: Windows held the game's own 32 dots though the large picture had been handed over at the start). It could not
-- be brought about in tests, and choosing another UI Size, which hands the cursor over anew, cured it. So it is handed over
-- anew at every moment that may have lost it, and twice more, for a full screen takes a moment to come back. The log says
-- when, so that a report can be followed up.
local function hand_again(why)
	C.back = (C.back or 0) + 1
	local this = C.back
	CreateRealTimeThread(function()
		for _, wait in ipairs{ 0, 400, 1600 } do
			Sleep(wait)
			if C.back ~= this then return end
			local ok, err = pcall(refresh, true)
			if not ok then print("[UI4K] cursor: " .. tostring(err)) return end
		end
		print("[UI4K] cursor: " .. why .. "; handed over again (" .. tostring(C.app) .. ", size " .. tostring(C.k16) .. " sixteenths)")
	end)
end
function OnMsg.SystemActivate() hand_again("back in the game") end
function OnMsg.PostNewMapLoaded() hand_again("a map has loaded") end
function OnMsg.LoadGame() hand_again("a saved game has loaded") end

-- The interface calls SetUIMouseCursor on every mouse event (nil unless the control under the pointer has a
-- cursor of its own). That makes it the place to notice that the size to use has changed, whatever changed it:
-- a new resolution, a new UI Size, the options.
do
	local o = C.orig.SetUIMouseCursor
	if o == nil then
		o = rawget(_G, "SetUIMouseCursor") or false
		C.orig.SetUIMouseCursor = o
	end
	if o then
		rawset(_G, "SetUIMouseCursor", function(...)
			local k16, shadow = variant()
			if outdated(k16, shadow) then refresh(true) end
			local path = ...
			if type(path) == "string" and path ~= "" then
				return o(map(C.source[lower(path)] or path), select(2, ...))
			end
			return o(...)
		end)
	end
end

-- Tooltips keep clear of the cursor: the game measures the cursor's picture and takes the result as interface
-- units. For a picture made here the answer is the size of the cursor in it (shadow not counted), in those units.
do
	local o = C.orig["UIL.MeasureImage"]
	if o == nil then
		o = rawget(UIL, "MeasureImage") or false
		C.orig["UIL.MeasureImage"] = o
	end
	if o then
		UIL.MeasureImage = function(...)
			local path = ...
			local dim = type(path) == "string" and C.dims[lower(path)]
			if dim then
				local n, d = 1, 1
				local U = rawget(_G, "g_UI4K")
				if U and U.num and U.den and U.num > 0 then n, d = U.num, U.den end
				return box(0, 0, dim[1] * d / n, dim[2] * d / n)
			end
			return o(...)
		end
	end
end

local function use(size, shadow)
	if C.size == size and C.shadow == shadow then return end
	C.size, C.shadow = size, shadow
	local k16, sh = variant()
	if k16 ~= C.k16 or sh ~= C.sh then refresh() end
end

-- ui4k.lua tells every listener when its scale changes (resolution or UI Size)
local function listen()
	local U = rawget(_G, "g_UI4K")
	if U and U.setters and not C.listening then
		C.listening = true
		U.setters[#U.setters + 1] = function()
			local g = rawget(_G, "g_T4CURSOR")
			if g and g.refresh then g.refresh() end
		end
	end
end
listen()

---------------------------------------------------------------------------------------------------
-- the options: Cursor Size and Cursor Shadow on the General tab
--
-- Added the way ui4k.lua adds UI Size: two properties of the options class (so the options screen fills and
-- reads any control with the same id), Load and Save wrapped to carry them to and from the saved table, and two
-- drop-down lists in the free space to the right of the General tab's check boxes.

local function add_list(dlg, id, label, x, y, count)
	local combo_class = rawget(_G, "TropicoLabeledComboBox")
	if not combo_class then return end
	local win = combo_class:new(dlg) -- set up exactly like the lists in uiOptionsTropico4.designer.lua
	win:SetId(id)
	win:SetPos(point(x, y))
	win:SetSize(point(160, 175))
	win:SetRolloverStyle("Tropico")
	win:SetTab(1)
	win:SetLabelSize(point(150, 26))
	win:SetAutosizeLimit(count)
	win:SetButtonImage("UI/combobutton.tga")
	win:SetEditFrameImage("")
	win:SetEditImgCenterRectangle(box(60, 0, 116, 35))
	win:SetListFrameImage("UI/dropmenu.tga")
	win:SetListImgCenterRectangle(box(60, 36, 116, 73))
	win:SetButtonPadding(3)
	win:SetItemsPadding(point(5, 5))
	win:SetFontStyle("Pregame18")
	win:SetScrollBar(true)
	win:SetScrollButtonImage("")
	win:SetScrollThumbImage("ui/scrollthumbvertical.tga")
	win:SetScrollBackImage("ui/scroll back vertical.tga")
	win:SetScrollAutohide(true)
	win:SetScrollPadding(3)
	win:SetLabelText("<center>" .. T(label))
	win:SetLabelFontStyle("Pregame20Bold")
	win:SetLabelColor(RGBA(1, 52, 78, 255))
end

function OnMsg.ClassesGenerate()
	local options = rawget(_G, "EngineOptionsClass")
	if options and options.properties and options.Load and options.Save then
		local have = false
		for i = 1, #options.properties do
			if options.properties[i].id == "CursorSize" then have = true end
		end
		if not have then
			options.properties[#options.properties + 1] = { id = "CursorSize", editor = "combo", default = 100,
				items = function()
					local items = {}
					for i = 1, #SIZES do items[i] = { value = SIZES[i].value, text = T(SIZES[i].text) } end
					return items
				end,
			}
			options.properties[#options.properties + 1] = { id = "CursorShadow", editor = "combo", default = "On",
				items = function()
					return { { value = "On", text = T("On") }, { value = "Off", text = T("Off") } }
				end,
			}
			local oLoad, oSave, oPreset = options.Load, options.Save, options.SetPreset
			local trying = false	-- a preset is being picked on the screen: it "saves" into a table that is thrown away
			if oPreset then
				options.SetPreset = function(self, ...)
					trying = true
					oPreset(self, ...)
					trying = false
				end
			end
			options.Load = function(self, system_options, ...)
				oLoad(self, system_options, ...)
				local size, shadow = stored(system_options)
				self.CursorSize, self.CursorShadow = size, shadow and "On" or "Off"
				-- the saved options being read back (the options screen opening, or a change taken back)
				local storage = rawget(_G, "DeveloperStorage")
				if type(storage) == "table" and system_options == storage.EngineOptions then
					trying = false
					if C.size ~= false then use(size, shadow) end
				end
			end
			options.Save = function(self, system_options, ...)
				oSave(self, system_options, ...)
				local size = valid_size(self.CursorSize) or 100
				local shadow = self.CursorShadow ~= "Off"
				if type(system_options) == "table" then
					system_options.CursorSize, system_options.CursorShadow = size, shadow and "On" or "Off"
				end
				if not trying then use(size, shadow) end	-- OK was pressed in the options screen
			end
		end
	end
	local designer = rawget(_G, "OptionsTropico4Designer")
	if designer and designer.Init and not rawget(designer, "T4CursorControls") then
		local oInit = designer.Init
		designer.T4CursorControls = true
		designer.Init = function(self, ...)
			oInit(self, ...)
			add_list(self, "CursorSize", "Cursor Size", 487, 180, #SIZES)
			add_list(self, "CursorShadow", "Cursor Shadow", 487, 273, 2)
		end
	end
end

function OnMsg.Autorun()
	listen()
	local k16, sh = variant()
	if outdated(k16, sh) then refresh() end
end

print("[UI4K] cursor scaling loaded")

-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines
WORDS["arabic"] = {
	["Cursor Size"] = "ﺣﺠﻢ اﻟﻤﺆﺷﺮ",
	["Cursor Shadow"] = "ﻇﻞ اﻟﻤﺆﺷﺮ",
	["Original"] = "اﻷﺻﻠﻲ",
	["On"] = "ﻣﻔﻌَّﻞ",
	["Off"] = "ﻣﻌﻄَّﻞ",
}
WORDS["chinese"] = {
	["Cursor Size"] = "光标大小",
	["Cursor Shadow"] = "光标阴影",
	["Original"] = "原版",
	["On"] = "开",
	["Off"] = "关",
}
WORDS["french"] = {
	["Cursor Size"] = "Taille curseur",
	["Cursor Shadow"] = "Ombre curseur",
	["On"] = "Activé",
	["Off"] = "Désactivé",
}
WORDS["german"] = {
	["Cursor Size"] = "Cursorgröße",
	["Cursor Shadow"] = "Cursorschatten",
	["On"] = "Ein",
	["Off"] = "Aus",
}
WORDS["italian"] = {
	["Cursor Size"] = "Scala cursore",
	["Cursor Shadow"] = "Ombra cursore",
	["Original"] = "Originale",
	["On"] = "Attivo",
	["Off"] = "Disattivo",
}
WORDS["japanese"] = {
	["Cursor Size"] = "カーソルサイズ",
	["Cursor Shadow"] = "カーソルの影",
	["Original"] = "元のサイズ",
	["On"] = "オン",
	["Off"] = "オフ",
}
WORDS["koreana"] = {
	["Cursor Size"] = "커서 크기",
	["Cursor Shadow"] = "커서 그림자",
	["Original"] = "원래 크기",
	["On"] = "켜기",
	["Off"] = "끄기",
}
WORDS["polish"] = {
	["Cursor Size"] = "Rozmiar kursora",
	["Cursor Shadow"] = "Cień kursora",
	["Original"] = "Oryginalny",
	["On"] = "Wł.",
	["Off"] = "Wył.",
}
WORDS["russian"] = {
	["Cursor Size"] = "Курсор",
	["Cursor Shadow"] = "Тень курсора",
	["Original"] = "Исходный",
	["On"] = "Вкл.",
	["Off"] = "Выкл.",
}
WORDS["spanish"] = {
	["Cursor Size"] = "Escala del cursor",
	["Cursor Shadow"] = "Sombra del cursor",
	["On"] = "Activado",
	["Off"] = "Desactivado",
}
-- [words end]
