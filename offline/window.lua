-- The Mod Options window, opened with stand-ins for the game's controls: every page is shown, every list is used, and
-- everything on a page has to stand inside the window's frame and apart from the rest. Not a picture of the game.
dofile("offline/rules-setup.lua")
-- a window as in HGE/UI/Controls/uiWindow.lua: it takes its children along when it moves
local screen = { 1365, 768 }
Window = {}
Window.__index = Window
local all = {}
local function class(name, base, extra)
	local c = setmetatable(extra or {}, base)
	c.__index = c
	c.kind = name
	rawset(_G, name, c)
	return c
end
function Window:new(parent)
	local w = setmetatable({ children = {}, at = point(0, 0), size = point(0, 0), visible = true, parent = parent, image = "" }, self)
	if parent then table.insert(parent.children, w) end
	if self.kind == "TropicoComboBox" then w.text_control = Window.new(Window) end
	if self.kind == "TropicoLabeledCheckButton" then w.text, w.button = Window.new(LinkStaticText), Window.new(Window) end
	return w
end
function Window:SetPos(at)
	local by = at - self.at
	self.at = at
	for _, c in ipairs(self.children) do c:SetPos(c.at + by) end
end
function Window:GetPos() return self.at end
function Window:SetSize(size) self.size = size end
function Window:Center() self:SetPos(point((screen[1] - self.size:x()) / 2, (screen[2] - self.size:y()) / 2)) end
function Window:SetVisible(on) self.visible = on end
function Window:SetText(text) self.words = text end
function Window:SetImage(image) self.image = image end
function Window:SetContent(items) self.items = items end
function Window:SetSelectedIdx(idx) self.idx = idx end
function Window:OnMouseEnter() self.entered = true end
function Window:MeasureText(text) return 8 * #text, 20 end	-- (near enough for the widths of the narrow page's columns)
UIL = UIL or {}
UIL.GetScreenSize = function() return { maxx = function() return screen[1] end, maxy = function() return screen[2] end } end
function Window:destroy()
	for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i) break end end
	self.gone = true
end
for _, name in ipairs{ "BackgroundColor", "ImageType", "Stretch", "TextColorDisabled", "FontStyle", "TextPrefix", "AutosizeLimit", "ButtonImage", "EditFrameImage",
	"EditImgCenterRectangle", "ListFrameImage", "ListImgCenterRectangle", "ButtonPadding", "ItemsPadding", "ScrollBar", "ScrollButtonImage", "ScrollThumbImage",
	"ScrollBackImage", "ScrollAutohide", "ScrollPadding", "NormalColor", "TextColor", "Enabled", "Focus", "Toggled" } do
	Window["Set" .. name] = function(self, v) self[name] = v end
end
class("Image", Window) class("TropicoStaticText", Window) class("TropicoButton", Window) class("TropicoComboBox", Window) class("TropicoLabeledCheckButton", Window)
class("LinkStaticText", Window, { rollover_color = 1, normal_color = 2 })
function box(a, b, c, d) return { a, b, c, d } end
-- the camera's lock, the pause, and threads that run when they are told to
local locked, waiting = {}, {}
function LockCamera(who) locked[who] = true end
function UnlockCamera(who) locked[who] = nil end
function PauseGame() end function ResumeGame() end
function PopupNotificationsSuspend() end function PopupNotificationsResume() end
CreateRealTimeThread = function(f) waiting[#waiting + 1] = f return f end
local function threads() while #waiting > 0 do table.remove(waiting, 1)() end end
IsValidThread = function() return false end
utf8 = { upper = string.upper }
local city = false	-- (true: a city is there, as far as the window's own texts go)
GetInGameInterface = function() return city and { IsVisible = function() return true end } or nil end
DayNightCycle = DayNightCycle or {}
dofile("mod/t4rules.lua")
Msg("ClassesGenerate", classdefs)
PrintedLines(function() Msg("Autorun") end)
waiting = {}

local G, lit = g_T4RULES, 0
local function open()
	local w = Window.new(setmetatable({}, { __index = function(_, k) local v = T4RulesList[k] if v == nil then v = Window[k] end return v end }))
	getmetatable(w).__index = function(_, k) local v = T4RulesList[k] if v == nil then v = Window[k] end return v end
	CreateRealTimeThread(function() LockCamera(w) end)	-- (CameraLockDialog:Init)
	w:Init()
	threads()
	return w
end
-- a page of the window: inside the frame, and no two things on top of each other (three units are the room under a line's letters)
local function inside(w, what, left, right, bottom)
	local n, outside, over = 0, "", ""
	local shown = {}
	for _, c in ipairs(w.children) do
		if c.visible and c ~= w.back and c ~= w.star and c ~= w.line and not (c == w.idPageNum and c.words == "") then
			n = n + 1
			local x, y = c.at:x() - w.at:x(), c.at:y() - w.at:y()
			local wide, tall = c.size:x(), c.kind == "TropicoComboBox" and 34 or c.size:y()	-- (its size is that of the open list)
			if x < left or y < 30 or x + wide > right or y + tall > bottom then outside = outside .. " " .. tostring(c.words or c.kind) .. "@" .. x .. "," .. y end
			for _, o in ipairs(shown) do
				-- (the Visuals page has sixteen rows in a column, 29 units apart: two lists there may share five units)
				local room = w.side and c.kind == "TropicoComboBox" and o[5].kind == "TropicoComboBox" and 5 or 3
				if x < o[1] + o[3] and o[1] < x + wide and y + room < o[2] + o[4] and o[2] + room < y + tall then over = over .. " " .. tostring(c.words or c.kind) .. "/" .. tostring(o[5].words or o[5].kind) end
			end
			shown[#shown + 1] = { x, y, wide, tall, c }
		end
	end
	same(what .. ": inside the frame", outside, "")
	same(what .. ": nothing on top of something else", over, "")
	return n
end
local function page(w, id) for i, g in ipairs(G.groups) do if g[1] == id then w.links[i].OnClick() end end threads() end

local w = open()
same("opens on the presets", w.group, "presets")
same("wide, in the middle", w.at:x() .. "," .. w.at:y() .. " " .. w.size:x(), "185,59 995")
same("the camera is held", locked[w], true)
local seen, pages = {}, 0
for _, g in ipairs(G.groups) do
	page(w, g[1])
	local side = g[1] == "graphics"
	for p = 1, w.pages do
		if p > 1 then w.idNext.OnButtonPressed() end
		pages = pages + 1
		inside(w, g[1] .. " " .. p, 30, side and w.size:x() - 28 or 965, 620)
		if g[1] ~= "all" and g[1] ~= "changed" then for _, row in ipairs(w.rows) do seen[row.rule.id] = (seen[row.rule.id] or 0) + 1 end end
		if p > 1 then same(g[1] .. ": back a page is offered", w.idPrev.visible, true) end
	end
	if g[1] ~= "all" and g[1] ~= "music" then same(g[1] .. ": one page", w.pages, 1) end
	if side then
		same("graphics: the picture, time and weather, on one page in two columns", w.pages .. " " .. #w.rows, "1 24")
		same("graphics: narrow, at the left edge, under half the screen", w.at:x() .. " " .. w.size:x() .. " " .. w.back.size:x(), "0 635 635")
		same("graphics: its own frame and title", w.back.image .. " " .. w.idTitle.words, "UI/ListLarge_1page.tga Visuals")
		same("graphics: the camera is free", locked[w], nil)
		same("graphics: no groups beside it", w.links[1].visible or w.star.visible or w.line.visible, false)
		same("graphics, no city (main menu): nothing at the foot", w.foot.words, "")
		city = true
		w:Tell()
		city = false
		same("graphics: the line at the foot", w.foot.words, "Changes show right away.")
		w.rows[1].name:OnMouseEnter()
		same("graphics: the option under the pointer is explained", w.foot.words, w.rows[1].rule.text)
		same("graphics: the game's own answer to the pointer is kept", w.rows[1].name.entered, true)
		w.idBack.OnButtonPressed()
		threads()
		same("graphics: back leads to the page before it", w.group, "building")
		same("wide again, in the middle", w.at:x() .. "," .. w.at:y() .. " " .. w.size:x() .. " " .. w.back.image .. " " .. w.idTitle.words, "185,59 995 UI/listlarge.tga Mod Options")
		same("the camera is held again", locked[w], true)
		same("the groups are back", w.links[1].visible and w.star.visible and w.line.visible, true)
	end
end
same("pages looked at", pages >= 13, true)
for _, r in ipairs(G.rules) do same(r.id .. ": on one page of its own group", seen[r.id], 1) end

-- light: with the window open a choice is sent to be there at once, and with it closed at the game's own pace
page(w, "graphics")
local buf = function() return { fog_density = 100, gain = RGB(128, 128, 128), gamma = RGB(0, 0, 0) } end
sent = {}
DoSetLightmodel(1, buf(), 500)
same("light while the options are open: at once", sent[1] and sent[1].time, 0)
for _, row in ipairs(w.rows) do
	local r = row.rule
	for i = #r.steps, 1, -1 do if r.steps[i][1] ~= "own" then row.list.OnChange(row.list, i) same("graphics " .. r.id .. " " .. i .. ": taken", T4RulesGet(r.id), r.steps[i][1]) end end
	same("graphics " .. r.id .. ": explained at the foot", w.foot.words, r.note and r.note(r.steps[1][1]) or r.text)
end
w:OnDestroy()
sent = {}
DoSetLightmodel(1, buf(), 500)
same("light after closing: the game's own pace", sent[1] and sent[1].time, 500)
G.last_group = "graphics"
w = open()
same("opened again on the narrow page", w.at:x() .. " " .. w.size:x(), "0 635")
same("opened again: the camera is free, whichever thread came last", locked[w], nil)
w.idBack.OnButtonPressed()
same("back from there: the presets", w.group, "presets")

-- a screen too narrow for two columns: one, and time and weather on a second page
screen = { 1024, 768 }
page(w, "graphics")
same("narrow screen: two pages of one column", w.pages .. " " .. w.size:x() .. " " .. #w.rows, "2 532 16")
inside(w, "narrow screen, page 1", 30, 504, 620)
w.idNext.OnButtonPressed()
same("narrow screen: time and weather on the second", #w.rows .. " " .. w.rows[1].rule.group, "8 weather")
inside(w, "narrow screen, page 2", 30, 504, 620)
screen = { 1365, 768 }
w.idBack.OnButtonPressed()
threads()

-- in a city the rest of the interface is out of the way while the page is open, and rain falls in the pause
do
	local real_ui, real_get = GetInGameInterface, T4RulesGet
	local mini, tasks = Window.new(Window), Window.new(Window)
	tasks.visible = false
	local ui = { children = { mini, tasks }, IsVisible = function() return true end }
	GetInGameInterface = function() return ui end
	local now = { weather = "rain", rainshow = "both", raindrops = "darker", rainamount = 100 }
	T4RulesGet = function(id) if now[id] ~= nil then return now[id] end return real_get(id) end
	IsPaused = function() return true end
	Sleep = function() error("one pass") end	-- (no coroutines here: one pass of the loop at a time)
	hr = hr or {}
	hr.RainIntensity = 0
	local placed = {}
	PlaceParticles = function()
		local o = { SetRealtimeAnim = function(self, on) self.real = on end, SetOpacity = function(self, a) self.alpha = a end, AttachToCamera = function() end }
		placed[#placed + 1] = o
		return o
	end
	IsValid = function(o) return o and not o.done end
	DoneObject = function(o) o.done = true end
	IsFlagSet = function(v, f) return (v / f) % 2 == 1 end
	DayNightCycle.rain = { particles = { false, false, false, false, false } }
	local function falling() local n = 0 for _, o in ipairs(placed) do if not o.done and o.real then n = n + 1 end end return n end
	w = open()
	w.parent = ui
	table.insert(ui.children, w)
	waiting = {}
	w:Show("graphics")
	local view = waiting[#waiting]
	waiting = {}
	mini:SetVisible(true)	-- (the game asks for it meanwhile)
	same("in a city: the interface is out of the way, the page is not", tostring(mini.visible) .. tostring(tasks.visible) .. tostring(w.visible), "falsefalsetrue")
	pcall(view)
	same("rain in the pause: five layers, moving", falling() .. " " .. hr.RainIntensity, "5 100")
	now.rainshow = "nodrops"
	pcall(view)
	same("no raindrops: the mist and the splashes stay", falling(), 2)
	now.weather, now.rainshow = "clear", "both"
	pcall(view)
	same("a dry weather: nothing falls", falling() .. " " .. hr.RainIntensity, "0 0")
	now.weather = "heavy"
	pcall(view)
	w:Show("presets")
	same("back: the interface as the game had it", tostring(mini.visible) .. tostring(tasks.visible), "truefalse")
	same("and the rain here is taken away", falling() .. " " .. hr.RainIntensity, "0 0")
	w:OnDestroy()
	waiting = {}
	GetInGameInterface, T4RulesGet = real_ui, real_get
end

-- add-ons of other people: the page with the files in the folder, on, off and their order, and the options they bring along
do
	local DIR, disk = "AppData/megamod/Add-ons/", {}
	io.exists = function(path) return disk[path] ~= nil end
	io.open = function(path, mode)
		if mode == "wb" then disk[path] = "" end
		return disk[path] and { read = function() return disk[path] end, write = function(_, text) disk[path] = disk[path] .. text end, close = function() end } or nil
	end
	local function names() local t = {} for i, one in ipairs(G.addon_list()) do t[i] = (one.on and "" or "-") .. one.name end return table.concat(t, " ") end
	same("no add-ons: no page", table.find(G.groups, 1, "mods"), nil)
	own_files = { "Rain.lua", "bees.lua", "Cars.LUA", "notes.txt" }
	disk[DIR .. "bees.lua"] = "-- More bees on every farm.\r\nprint(1)"
	disk[DIR .. "Rain.lua"] = "\239\187\191--- Wetter weather\nx = 1"
	disk[DIR .. "Cars.LUA"] = "x = 1"
	same("files by name", names(), "bees Rain")	-- (the stand-in finds small letters only)
	same("what they say of themselves", G.addon_text(DIR .. "bees.lua") .. "|" .. G.addon_text(DIR .. "Rain.lua") .. "|" .. G.addon_text(DIR .. "Cars.LUA"), "More bees on every farm.|Wetter weather|")
	local got
	T4RulesExtra = {
		{ id = "bees", name = "Old bees", text = "", steps = { { 0, "Off" }, { 1, "On" } }, apply = function() end },
		{ id = "bees", name = "Bees", text = "How many.", steps = { { 0, "Off" }, { 1, "Some" }, { 2, "Many" } }, apply = function(v) got = v end, note = function(v) return v == 2 and "Run!" or error("no") end },
		{ id = "cost", name = "x", text = "", steps = { { 0, "Off" }, { 1, "On" } }, apply = function() end },
		{ id = "no steps", name = "x", text = "" }, "nonsense", { id = "one", name = "x", text = "", steps = { { 0, "Off" } }, apply = function() end },
		{ id = "bad", name = "x", text = "", steps = { { 0, "Off" }, { {}, "On" } }, apply = function() end },
		{ id = "broken", name = "Broken", text = "It fails.", steps = { { "a", "Off" }, { "b", "On" } }, apply = function() error("my fault") end },
	}
	local said = PrintedLines(G.take_extras)
	same("five refused, each one said", #said, 5)
	PrintedLines(G.take_extras)
	same("two taken, also after a second time", G.extras .. " " .. #G.rules .. " " .. #G.groups, "2 79 14")
	same("its first step until chosen", T4RulesGet("bees"), 0)
	OpenDialog = nil
	w = open()
	page(w, "mods")
	same("the page: two files, two options", w.group .. " " .. #w.rows .. " " .. w.pages, "mods 2 1")
	inside(w, "mods", 30, 965, 620)
	local function find_part(words) for i = 1, #w.parts do if w.parts[i].words == words then return w.parts[i], w.parts[i + 1], w.parts[i + 2], w.parts[i + 3] end end end
	same("a file's own words", select(2, find_part("bees")).words, "More bees on every farm.")
	same("nothing changed yet", G.addons_waiting(G.addon_list()), true)	-- (nothing was read when this test began)
	G.addons_read = { "bees", "Rain" }
	same("as read at the start", G.addons_waiting(G.addon_list()), false)
	G.addons_wrong = { bees = true }
	page(w, "mods")
	same("a file with an error says so", select(2, find_part("bees")).words, "This file has an error and was not read.")
	G.addons_wrong = {}
	page(w, "mods")
	local name, _, list, up = find_part("Rain")
	same("the second one can go up", up.words, "Move up")
	up.OnClick() threads()
	same("moved up, written down", names() .. " " .. disk[DIR .. "Load Order.txt"], "Rain bees Rain\r\nbees\r\n")
	same("and said that it takes a new start", find_part("Changes to this list count from the next start of the game.") ~= nil, true)
	_, _, list = find_part("Rain")
	list.OnChange(list, 2) threads()
	same("switched off", names(), "-Rain bees")
	find_part("Rain").OnClick() threads()
	same("a click on the name: on again", names(), "Rain bees")
	own_files = { "Rain.lua", "bees.lua", "apples.lua" }
	same("a new file comes last", names(), "Rain bees apples")
	own_files = { "bees.lua" }
	same("a file that is gone is gone", names(), "bees")
	T4RulesSet("bees", 2)
	same("an option of an add-on is set", got .. " " .. T4RulesGet("bees"), "2 2")
	page(w, "mods")
	same("its own note", w.rows[1].text.words, "Run!")
	T4RulesPreset("original")
	same("no preset touches it", T4RulesGet("bees"), 2)
	T4RulesSet("bees", 1)
	page(w, "mods")
	same("a note that fails: the text", w.rows[1].text.words, "How many.")
	local before = G.errors
	PrintedLines(function() same("an option that fails is refused, and nothing else suffers", T4RulesSet("broken", "b"), false) end)
	same("and stays as it was", T4RulesGet("broken"), "a")
	G.errors = before
	w:OnDestroy()
	T4RulesExtra, own_files = nil, {}
	G.take_extras()
	same("all gone: no page", #G.rules .. " " .. #G.groups, "77 13")
end

-- the main menu: Mod Options on its empty line, right below Options; the menu waits behind the window and comes back
local function main_menu(ids)
	local menu = Window.new(Window)
	menu.T4RulesEntry, menu.buttons = false, ids
	for i, id in ipairs(ids) do
		local b = Window.new(LinkStaticText, menu)
		b.btn_org_pos, b.words = point(866, 448 + 27 * i), id == "idPlaceholder" and "" or id
		b.GetText = function(self) return self.words end
		b:SetPos(b.btn_org_pos)
		b.OnClick = function() error("the game's own line, not ours") end
		menu[id] = b
	end
	menu.SetButtonsEnabledDisabled = function() end
	G.main_menu_entry(menu)
	return menu
end
local menu = main_menu{ "idNewGame", "idContinue", "idLoadGame", "idChallengesMenu", "idOptions", "idAchievements", "idCredits", "idPlaceholder", "idExit" }
same("main menu: below Options", table.concat(menu.buttons, " "), "idNewGame idContinue idLoadGame idChallengesMenu idOptions idPlaceholder idAchievements idCredits idExit")
same("main menu: its name", menu.idPlaceholder.words, "MOD OPTIONS")
local rows = ""
for i, id in ipairs(menu.buttons) do if menu[id].at:y() ~= 448 + 27 * i or menu[id].btn_org_pos:y() ~= 448 + 27 * i then rows = rows .. " " .. id end end
same("main menu: no gap, nothing on top of each other", rows, "")
local opened
OpenDialog = function(name) opened = name w = open() return w end
menu.idPlaceholder.OnClick()
same("main menu: opens the window, the menu is hidden", opened .. " " .. tostring(menu.visible), "T4RulesList false")
w:OnDestroy()
same("main menu: closed, the menu is there", menu.visible, true)
OpenDialog = function() error("no such window") end
local before = G.errors
PrintedLines(function() menu.idPlaceholder.OnClick() end)
same("main menu: a window that does not open leaves the menu there", tostring(menu.visible) .. " " .. G.errors - before, "true 1")
G.errors = before
same("main menu: another menu (no empty line): left alone", main_menu{ "idNewGame", "idOptions", "idExit" }.T4RulesEntry, false)
same("errors", G.errors, 0)
-- the player's own presets, one set to each of the game's profiles
do
	local asked
	function ShowQuestion(caption, text, callback, yes, no) asked = { text = text, answer = callback, yes = yes } end
	DeveloperStorage = { T4Rules = { haze = 50, touch = "on" } }
	g_UsersPC = { { name = "Ana" }, { name = "Ben" }, last_user = "Ana" }
	g_CurrentUserPC = false
	same("before the menu has picked: the last player", G.player(), "Ana")
	same("who was there before starts with the choices of before", T4RulesGet("haze"), 50)
	same("what goes with the computer is shared", T4RulesGet("touch"), "on")
	T4RulesSet("haze", 100)
	g_CurrentUserPC, g_UsersPC.last_user = "Ben", "Ben"
	Msg("AccountStorageChanged", 1)
	same("the other player has their own", T4RulesGet("haze"), 50)
	same("and the shared one", T4RulesGet("touch"), "on")

	w = open()
	class("SingleLineEdit", Window)
	function SingleLineEdit:GetText() return self.words or "" end
	function SingleLineEdit:SetMaxLen() end
	local function fits(what)	-- (the grey hint lies in the name box on purpose)
		for _, c in ipairs(w.children) do if c.words == "Name for a new preset" then c.visible = false end end
		inside(w, what, 30, 965, 620)
	end
	page(w, "mine")
	same("my presets: the page", w.group .. " " .. #w.mine, "mine 0")
	fits("my presets, none")
	w:SaveNew()
	threads()
	same("a name when none is typed", T4RulesMyPresets()[1].name, "My preset 1")
	w.name_box.words = "  Lazy <color 1 2 3> Sunday  "
	w:SaveNew()
	threads()
	same("a typed name, without signs the game would read", T4RulesMyPresets()[2].name, "Lazy color 1 2 3 Sunday")
	same("a row each", #w.mine, 2)
	fits("my presets, two")
	same("in use at once", w.mine[2].use.words, "IN USE")

	T4RulesSet("haze", 100)
	w:Refresh()
	same("no longer in use", w.mine[2].use.words, "USE THIS")
	w.mine[2].use.OnButtonPressed()
	same("loading brings it back", T4RulesGet("haze"), 50)
	T4RulesBefore()
	same("Undo takes it back", T4RulesGet("haze"), 100)

	w.name_box.words = "My preset 1"
	w:SaveNew()
	same("the same name asks first", asked.yes, "Save over")
	asked.answer("cancel")
	same("no: left as it was", T4RulesMyPreset("My preset 1").choices.haze, 50)
	w:SaveNew()
	w.name_box.words = "My preset 1"
	w:SaveNew()
	asked.answer("ok")
	threads()
	same("yes: saved over, in its place", T4RulesMyPresets()[1].name .. " " .. T4RulesMyPresets()[1].choices.haze, "My preset 1 100")
	same("language and touch are not in a preset", tostring(T4RulesMyPresets()[1].choices.touch) .. " " .. tostring(T4RulesMyPresets()[1].choices.language), "nil nil")

	-- the ticks of "Custom" go with a preset
	local song = Playlists.AllTracks[1].path
	DeveloperStorage.T4Players[2].rules.songs_off = { [song] = true }
	T4RulesSet("soundtrack", "pick")
	T4RulesSavePreset("Quiet")
	DeveloperStorage.T4Players[2].rules.songs_off = {}
	same("other ticks: not in use", T4RulesMyPresetInUse("Quiet"), false)
	T4RulesLoadPreset("Quiet")
	same("its ticks are back", DeveloperStorage.T4Players[2].rules.songs_off[song], true)
	same("and it is in use", T4RulesMyPresetInUse("Quiet"), true)

	g_CurrentUserPC, g_UsersPC.last_user = "Ana", "Ana"
	Msg("AccountStorageChanged", 1)
	same("each sees only their own", #T4RulesMyPresets(), 0)
	same("and has their own choices", T4RulesGet("haze"), 100)
	for i = 1, 11 do T4RulesSavePreset("Set " .. i) end
	page(w, "mine")
	same("eight to a page", w.pages .. " " .. #w.mine, "2 8")
	fits("my presets, full")
	w.idNext.OnButtonPressed()
	fits("my presets, second page")
	T4RulesDeletePreset("Set 1")
	same("deleted", #T4RulesMyPresets(), 10)

	g_UsersPC[3] = { name = "Cy" }
	g_CurrentUserPC, g_UsersPC.last_user = "Cy", "Cy"
	Msg("AccountStorageChanged", 1)
	same("a player made later starts as the mod starts", T4RulesGet("haze") .. " " .. #T4RulesMyPresets(), G.standard(G.rules[table.find(G.rules, "id", "haze")]) .. " 0")
	G.forget_player("Ben")
	same("a deleted profile takes its own with it", #DeveloperStorage.T4Players .. " " .. tostring(table.find(DeveloperStorage.T4Players, "name", "Ben")), "2 nil")
	same("errors after the presets", G.errors, 0)
	w:OnDestroy()
	g_UsersPC, g_CurrentUserPC, SingleLineEdit, ShowQuestion = nil, nil, nil, nil
end
report("offline/window")
