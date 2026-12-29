-- t4touch.lua - part of "Tropico 4 Megamod"
--
-- Touchscreen mode, an option in Mod Options ("touch" in t4rules.lua), off unless somebody turns it on:
--   * dragging the ground moves the map, and the screen's edge no longer does
--   * five large buttons beside the small map: zoom in, zoom out, turn left, turn right, and the last one: back while
--     something is open, or the build menu while nothing is (the game itself opens that one with the right button only)
--   * buildings and roads are placed in two steps: a tap moves the preview there, a tap on the preview builds it.
--     The preview can be dragged, and the two buttons that turn the map turn the building instead.
-- It works with a mouse as well: drag with the left button.
--
-- What the game gets to see of a finger is a mouse: Windows moves the pointer to where the finger is and presses the left
-- button. Two fingers at once never arrive here. So a click into the city is held back (events) until it is clear what
-- it is: a finger that moves is a drag, and one that is lifted where it came down is a click, which is then sent on.
-- Clicks on windows and buttons go straight through. Points on the screen are in the interface's own units, as
-- everywhere in the game's Lua (ui4k.lua sees to that); lengths on the ground are in centimeters.

if rawget(_G, "const") and const.XBOX then return end

local G = rawget(_G, "g_T4TOUCH")
if not G then
	G = { on = false, press = false, held = false, spot = false, window = false, thread = false, errors = 0, saving = false }
	rawset(_G, "g_T4TOUCH", G)
end
local function default(k, v) if G[k] == nil then G[k] = v end end
default("slop", 14)			-- a finger that moves less than this has not moved
default("near", 48)			-- a tap this close to the preview is a tap on it
default("size", 72)			-- the large buttons
default("gap", 8)
default("turn", 90)			-- degrees in a second while a turning button is held
default("double", 600)		-- thousandths of a second until the zoom has doubled
default("tap", 250)			-- a short tap on a button counts for this long

local function failed(what, err)
	G.errors, G.last_error = G.errors + 1, what .. ": " .. tostring(err)
	print("[T4TOUCH] " .. G.last_error)
end

local function interface()
	local get = rawget(_G, "GetInGameInterface")
	local ui = get and get()
	return ui and not ui.destroying and ui or false
end
local function following() return rawget(_G, "IsFollowing") and IsFollowing() or false end

-- Is the city on the screen, with its interface, and the usual camera at work?
local function ready()
	local ui = interface()
	if not ui or not ui:IsVisible() or ui.hidden or G.saving then return false end
	if editor.Active == 1 or AreScreensXboxStyle() then return false end
	local walk = rawget(_G, "g_T4WALK")
	if walk and walk.state then return false end	-- (first person has its own ways)
	return not not (cameraRTS.IsActive() or following())
end

-- The building or the road that is being placed, if any.
local function tool()
	local road, building = rawget(_G, "road_construction"), rawget(_G, "construction")
	if road and road.active then return road, "road" end
	if building and building.active then return building, "building" end
	return false
end

---------------------------------------------------------------------------------------------------
-- the ground under a finger, and the camera

local function apart(a, b) return Max(abs(a:x() - b:x()), abs(a:y() - b:y())) end
local function middle() return UIL.GetScreenSize():size() / 2 end

local function on_map(x, y) return point(Clamp(x, 0, terrain.GetMapWidth() - 1), Clamp(y, 0, terrain.GetMapHeight() - 1)) end
local function ground_at(pt)
	local p = GetTerrainCursorXY(pt)
	return p and p ~= InvalidPos() and on_map(p:x(), p:y()) or false
end

local function move_camera(eye, look, dx, dy)
	cameraRTS.SetCamera(point(eye:x() + dx, eye:y() + dy, eye:z()), point(look:x() + dx, look:y() + dy, look:z()), 0)
end

-- how much of the ground there is to see: the distance of the eye
local function view_of(eye, look)
	return Max(1000, Max(point(eye:x() - look:x(), eye:y() - look:y()):Len(), abs(eye:z() - (look:z() or 0))))
end

-- The ground that was taken hold of stays under the finger. Near the horizon a hair's breadth is a kilometer: there the
-- map moves by as much as it would in the middle of the screen.
local function drag_map(P, pt)
	if camera.IsLocked() then return end
	if following() then StopFollowing() end
	local eye, look = cameraRTS.GetPosLookAt()
	local view = view_of(eye, look)
	if P.far == nil then P.far = not P.ground or apart(P.ground, look) > 3 * view end
	if P.far then
		local mid = middle()
		local a, b, c = ground_at(mid), ground_at(mid + point(100, 0)), ground_at(mid + point(0, 100))
		local mx, my = pt:x() - P.last:x(), pt:y() - P.last:y()
		if a and b and c and (mx ~= 0 or my ~= 0) then
			move_camera(eye, look, -((b:x() - a:x()) * mx + (c:x() - a:x()) * my) / 100, -((b:y() - a:y()) * mx + (c:y() - a:y()) * my) / 100)
		end
		return
	end
	local now = ground_at(pt)
	if not now then return end
	local most = view / 3
	local dx = Clamp((P.ground:x() - now:x()) * 6 / 10, -most, most)	-- (most of the way in each frame: softer than all of it)
	local dy = Clamp((P.ground:y() - now:y()) * 6 / 10, -most, most)
	if dx ~= 0 or dy ~= 0 then move_camera(eye, look, dx, dy) end
end

-- Which way does the picture turn when the camera goes round by a positive angle? 1: clockwise on the screen.
local function clockwise()
	local eye, look = cameraRTS.GetPosLookAt()
	local mid = middle()
	local a, b = ground_at(mid), ground_at(mid + point(100, 0))
	if not a or not b then return 1 end
	local fx, fy, rx, ry = look:x() - eye:x(), look:y() - eye:y(), b:x() - a:x(), b:y() - a:y()
	while Max(abs(fx), abs(fy)) > 10000 do fx, fy = fx / 2, fy / 2 end	-- (products must fit into 32 bits)
	while Max(abs(rx), abs(ry)) > 10000 do rx, ry = rx / 2, ry / 2 end
	local s = fx * ry - fy * rx < 0 and 1 or -1
	if Rotate(point(1000, 0), 90 * 60):y() < 0 then s = -s end
	local mirrored = rawget(_G, "T4Mirrored")	-- (an Arabic game: the screen's places are mirrored, the island is not)
	if mirrored and mirrored() then s = -s end
	return s
end

---------------------------------------------------------------------------------------------------
-- placing in two steps

-- where the preview stands
local function spot()
	if not G.spot then G.spot = ground_at(middle()) end
	return G.spot
end

-- The game asks each frame where the pointer is and puts the preview there. In this mode it is told where the preview is.
local function wrap(of)
	local inner = of.UpdatePos
	if type(inner) ~= "function" or rawget(of, "T4Touch") then return end
	of.T4Touch = true
	of.UpdatePos = function(self, force, newpos, ...)
		if newpos or not G.on or self.xinput_cursor or self.xbox or (self ~= rawget(_G, "road_construction") and self ~= rawget(_G, "construction")) or not ready() then
			return inner(self, force, newpos, ...)
		end
		local at = spot()
		if not at then return inner(self, force, newpos, ...) end
		if self == rawget(_G, "road_construction") then	-- (as the game does for the pointer: a road ends 20 m before the edge of the map)
			at = point(Clamp(at:x(), 2000, terrain.GetMapWidth() - 2000), Clamp(at:y(), 2000, terrain.GetMapHeight() - 2000))
		elseif not force and self.last_update_pos and at == self.last_update_pos then
			return
		end
		return inner(self, force, at, ...)
	end
end

local function preview_at(self, kind)
	local at = kind == "road" and self.snap_pos or kind == "building" and self.pos or G.spot
	return at and at ~= InvalidPos() and at or G.spot
end

-- Is there a finger on the preview?
local function on_preview(self, kind, pt)
	local at = preview_at(self, kind)
	if not at then return false end
	local there = GameToScreen(point(at:x(), at:y(), terrain.GetHeight(at)))
	if there and apart(there, pt) <= G.near then return true end
	if kind ~= "building" then return false end
	local here = ground_at(pt)
	return here and point(here:x() - at:x(), here:y() - at:y()):Len() <= (self.radius or 0) * 8 / 10 or false
end

---------------------------------------------------------------------------------------------------
-- the five buttons

local IN, OUT, LEFT, RIGHT, BACK = 1, 2, 3, 4, 5

local function open_dialog(name) return GetDialog(name) and true or false end
local function something_open()
	return not not (tool() or following() or IsBuildMenuOpened() or IsEdictsDlgOpened() or IsAlmanacOpened() or IsInfoPanelOpened() or
		DemolishTool.enabled or SecretPoliceTool.enabled or open_dialog("TimelineUI") or open_dialog("OverlaysBaseDlg") or open_dialog("OverlaysDlg"))
end
G.something_open = something_open

local function back_or_build(pt)
	if tool() then
		constructionTerminalTarget.OnRButtonDown(constructionTerminalTarget, pt)
	elseif following() then
		StopFollowing()
	elseif something_open() then
		CloseInGameUITools()
	elseif not open_dialog("InGameMainMenuWizard") then
		-- beside the buttons, not over them: this one closes it again (the menu is 370 wide and stands around the point)
		local at = middle()
		if G.window then at = point(Min(Max(at:x(), G.window.box:maxx() + G.gap + 185), at:x() * 2 - 185), at:y()) end
		OpenBuildMenu(at)
	end
end

local function button_down(i, pt)
	if not i then return end
	local now = RealTime()
	local H = { button = i, since = now, last = now, released = false }
	G.held = H
	if i == BACK then
		local ok, err = pcall(back_or_build, pt)
		if not ok then failed("the last button", err) end
	elseif i == LEFT or i == RIGHT then
		local way = clockwise() * (i == RIGHT and 1 or -1)
		local building = rawget(_G, "construction")
		if building and building.active then
			H.building, H.way, H.next = building, -way, now + 450	-- (the building itself goes round, not the eye: the other way)
			building:StepRotate(H.way)
		else
			local eye, look = cameraRTS.GetPosLookAt()
			H.eye, H.look, H.way = eye, look, way
		end
	end
end

-- while a button is held, once a frame
local function hold(H)
	local now = RealTime()
	local dt = Clamp(now - H.last, 0, 100)
	H.last = now
	local left, right = terminal.IsLRMMouseButtonPressed()
	if left or right then
		H.seen, H.gone = true, false
	elseif H.seen then	-- (a finger that was lifted outside the game's window is not reported)
		H.gone = H.gone or now
		if now - H.gone > 300 then H.released = true end
	end
	if H.released and now - H.since >= (H.building and 0 or G.tap) or H.button == BACK then
		if H.released then G.held = false end
		return
	end
	if H.building then
		if H.building.active and now >= H.next then
			H.building:StepRotate(H.way)
			H.next = now + 200
		end
		return
	end
	if camera.IsLocked() or not cameraRTS.IsActive() then return end
	if H.button == IN or H.button == OUT then
		local least, most = cameraRTS.GetZoomLimits()
		local zoom = cameraRTS.GetZoom()
		local step = Max(1, zoom * dt * 7 / 10 / G.double)	-- (0.7 = ln 2)
		cameraRTS.SetZoom(Clamp(zoom + (H.button == IN and -step or step), least, most), 0)
	elseif H.eye then
		local angle = (now - H.since) * G.turn * 60 / 1000
		local off = Rotate(point(H.eye:x() - H.look:x(), H.eye:y() - H.look:y()), H.way * (angle % (360 * 60)))
		cameraRTS.SetCamera(point(H.look:x() + off:x(), H.look:y() + off:y(), H.eye:z()), H.look, 0)
	end
end

-- The pictures: triangles and bars around the middle of a button of 72.
local arrow	-- the curved one, clockwise
local function curved_arrow()
	local t = {}
	local function at(r, degrees)
		local p = Rotate(point(r * 64, 0), degrees * 60)
		return p:x() / 64, p:y() / 64
	end
	for d = 170, 370, 20 do
		local ax, ay = at(13, d)
		local bx, by = at(20, d)
		local cx, cy = at(13, d + 20)
		local ex, ey = at(20, d + 20)
		t[#t + 1] = { ax, ay, bx, by, cx, cy }
		t[#t + 1] = { bx, by, cx, cy, ex, ey }
	end
	-- the head, where the bow ends (30 degrees below the right side), pointing down and to the left
	local mx, my = at(16, 390)
	local ox, oy = at(27, 390)
	local ix, iy = at(5, 390)
	t[#t + 1] = { ox, oy, ix, iy, mx - 8, my + 14 }
	return t
end

if rawget(_G, "DefineClass") then
	DefineClass.T4TouchButtons =
	{
		__parents = { "Window" },
	}
	function T4TouchButtons:Init()
		self:SetSize(point(5 * G.size + 4 * G.gap, G.size))
	end
	function T4TouchButtons:Draw()
		arrow = arrow or curved_arrow()
		local b = self.box
		local H = G.held
		for i = 1, 5 do
			local x, y = b:minx() + (i - 1) * (G.size + G.gap), b:miny()
			local down = H and H.button == i and not H.released
			UIL.DrawSolidRect(box(x, y, x + G.size, y + G.size), RGBA(214, 186, 128, 255))
			UIL.DrawSolidRect(box(x + 2, y + 2, x + G.size - 2, y + G.size - 2), down and RGBA(150, 104, 50, 255) or RGBA(72, 46, 24, 255))
			local cx, cy, color = x + G.size / 2, y + G.size / 2, RGB(250, 240, 215)
			local function bar(x1, y1, x2, y2) UIL.DrawSolidRect(box(cx + x1, cy + y1, cx + x2, cy + y2), color) end
			local function tri(x1, y1, x2, y2, x3, y3)	-- (both ways round: whichever side the engine leaves out)
				local p, q, r = point(cx + x1, cy + y1), point(cx + x2, cy + y2), point(cx + x3, cy + y3)
				UIL.DrawSolidTriangle(p, q, r, color)
				UIL.DrawSolidTriangle(p, r, q, color)
			end
			if i == IN or i == OUT then
				bar(-18, -4, 18, 4)
				if i == IN then bar(-4, -18, 4, 18) end
			elseif i == LEFT or i == RIGHT then
				local m = i == LEFT and -1 or 1
				for k = 1, #arrow do
					local t = arrow[k]
					tri(m * t[1], t[2], m * t[3], t[4], m * t[5], t[6])
				end
			elseif G.shows_back then
				tri(-20, 0, 0, -18, 0, 18)
				bar(0, -6, 20, 6)
			else	-- a house
				tri(0, -22, -22, -2, 22, -2)
				bar(-15, -2, 15, 18)
			end
		end
	end
end

-- which button is there, or none
local function button_at(pt)
	local b = G.window.box
	local i = (pt:x() - b:minx()) / (G.size + G.gap) + 1
	if pt:x() < b:minx() or i > 5 or pt:x() - b:minx() - (i - 1) * (G.size + G.gap) >= G.size then return false end
	return i
end

local function take_down()
	local w = G.window
	G.window = false
	if w and not w.destroying then w:destroy() end
end

local function put_up()
	local ui = interface()
	local w = G.window
	if w and (w.destroying or w.parent ~= ui) then G.window, w = false, false end
	if not w then
		w = T4TouchButtons:new(ui)
		w:SendToBack()
		G.window = w
	end
	local screen, map = UIL.GetScreenSize():size(), ui.dlgMiniMap
	local x = map and not map.destroying and map:GetPos():x() + map:GetSize():x() + G.gap or G.gap
	local at = point(x, screen:y() - G.size - G.gap)
	if w:GetPos() ~= at then w:SetPos(at) end
	local shows = something_open()
	if shows ~= G.shows_back then
		G.shows_back = shows
		w:Invalidate()
	end
end

---------------------------------------------------------------------------------------------------
-- what the finger does

-- a click, handed to the game as if it came just now (in the interface's units: past the wrapper in ui4k.lua)
local function send(name, pt)
	local ui4k = rawget(_G, "g_UI4K")
	local pass_on = ui4k and ui4k.mouse_inner or terminal.MouseEvent
	G.sending = true
	local ok, err = pcall(pass_on, name, pt)
	G.sending = false
	if not ok then failed("a click", err) end
end
local function click(pt)
	CreateRealTimeThread(function()
		for i = 1, 3 do WaitNextFrame() end	-- (the game finds out what is under the pointer once a frame)
		if not G.on then return end
		send("LButtonDown", pt)
		send("LButtonUp", pt)
	end)
end

local function tapped(pt)
	local self, kind = tool()
	if not self then return click(pt) end
	if on_preview(self, kind, pt) then return click(pt) end
	local at = ground_at(pt)
	if not at then return end
	G.spot = at
	if kind == "road" and #self.cursor_objects == 0 then click(pt) end	-- a road's first point needs no second tap
end

local function press(pt)
	local desk = terminal.desktop
	if not ready() or desk.mouse_capture then return "continue" end
	local target = (desk.modal_window or desk):GetMouseTarget(pt)
	if G.window and target == G.window then
		button_down(button_at(pt), pt)
		return "break"
	end
	if target ~= interface() then return "continue" end
	local self, kind = tool()
	local P = { at = pt, last = pt, ground = ground_at(pt), moved = false, seen = false, gone = false }
	if self and on_preview(self, kind, pt) and P.ground then
		local at = preview_at(self, kind)
		P.preview, P.off_x, P.off_y = self, at:x() - P.ground:x(), at:y() - P.ground:y()
	end
	G.press = P
	return "break"
end

local function lift()
	local P = G.press
	if not P then return "continue" end
	G.press = false
	if not P.moved and ready() then
		local ok, err = pcall(tapped, P.at)
		if not ok then failed("a tap", err) end
	end
	return "break"
end

local function events(name, a)
	if not G.on or G.sending then return "continue" end
	if name == "LButtonDown" or name == "LButtonDoubleClick" then
		if a and IsPoint(a) then
			local ok, answer = pcall(press, a)
			if ok then return answer end
			failed("a touch", answer)
		end
	elseif name == "RButtonDown" or name == "RButtonDoubleClick" then	-- (Windows makes a right click of a long touch)
		if G.window and a and IsPoint(a) and ready() then
			local desk = terminal.desktop
			if (desk.modal_window or desk):GetMouseTarget(a) == G.window then
				button_down(button_at(a), a)
				return "break"
			end
		end
	elseif name == "LButtonUp" or name == "RButtonUp" then
		if G.held then
			G.held.released = true
			return "break"
		end
		if name == "LButtonUp" then return lift() end
	elseif name == "MousePos" or name == "MouseMove" then
		if G.press or G.held then return "break" end
	elseif name == "SystemInactivate" then
		G.press = false
		if G.held then G.held.released = true end
	end
	return "continue"
end
G.events = events

local function drag(P)
	local pt = terminal.GetMousePos()
	if not ready() then G.press = false return end
	if not P.moved and apart(pt, P.at) >= G.slop then P.moved = true end
	if P.moved then
		if P.preview then
			local now = ground_at(pt)
			if now and P.preview.active then G.spot = on_map(now:x() + P.off_x, now:y() + P.off_y) end
		else
			drag_map(P, pt)
		end
	end
	P.last = pt
	-- a finger that was lifted outside the game's window is not reported
	local down = terminal.IsLRMMouseButtonPressed()
	if down then
		P.seen, P.gone = true, false
	elseif P.seen then
		P.gone = P.gone or RealTime()
		if RealTime() - P.gone > 300 and G.press == P then G.press = false end
	end
end

---------------------------------------------------------------------------------------------------
-- on and off

local next_look = 0
local function step()
	if G.press then drag(G.press) end
	if G.held then hold(G.held) end
	if RealTime() - next_look < 0 then return end
	next_look = RealTime() + 100
	if not tool() then G.spot = false end
	if terminal.named_targets and terminal.named_targets.T4Touch ~= events then terminal.AddTarget(events, 900, "T4Touch") end
	if hr.CameraRTSDisableMouseScroll ~= 1 then hr.CameraRTSDisableMouseScroll = 1 end
	if ready() then
		put_up()
	elseif G.window then
		G.held = false
		take_down()
	end
end
G.step = step

local function off()
	G.on, G.press, G.held, G.spot = false, false, false, false
	pcall(terminal.RemoveTarget, "T4Touch")
	pcall(take_down)
	hr.CameraRTSDisableMouseScroll = 0
end

local function run()
	if G.thread and IsValidThread(G.thread) then return end
	G.thread = CreateRealTimeThread(function()
		while G.on do
			local ok, err = pcall(step)
			if not ok then
				failed("Touchscreen mode", err)
				if G.errors >= 5 then
					off()
					break
				end
			end
			if G.press or G.held then WaitNextFrame() else Sleep(30) end
		end
		G.thread = false
	end)
end

function G.switch(on)
	if not on then
		if G.on then off() end
		return
	end
	if G.on then return run() end
	G.on, G.errors = true, 0
	next_look = RealTime()
	terminal.AddTarget(events, 900, "T4Touch")
	run()
end

function OnMsg.Autorun()
	local ok, err = pcall(function()
		wrap(road_construction)
		wrap(building_construction)
	end)
	if not ok then failed("placing", err) end
	print("[T4TOUCH] Touchscreen mode loaded")
end
function OnMsg.LoadGame() if G.on then run() end end
function OnMsg.EnteringGameplay() if G.on then run() end end

-- The interface is part of a saved game; the buttons must not be.
function OnMsg.Presave()
	G.saving = true
	pcall(take_down)
end
function OnMsg.Postsave() G.saving = false end
