-- First person (mod/t4walk.lua) with stand-ins for the engine: walking and walls, a person's eyes on foot and by car, the
-- thoughts box, the small menu, No Interruptions, saves, films, earthquakes, and that everything is put back afterwards.
dofile("offline/walklib.lua")

-- a click is remembered, and the walk starts there
same("the game's own answer to a click is kept", classdefs.InGameInterface.OnLButtonDown({}), "own answer")
same("walk: starts", start(), true)
same("walk: normal speed at most", ActiveGameSpeedIdx, 2)
same("walk: the interface fades", ui.fades and ui.fades.fadeOut, true)
same("walk: twice is not possible", start(), false)
go(200)
same("walk: the interface is still there while it fades", notes.visible, true)
local high = seen.eye.Z
go(300)
same("walk: then it is gone", tostring(notes.visible) .. " " .. tostring(ui.visible), "false true")
same("walk: the word in the corner", G.state.note.words, "Menu (Esc)")
same("walk: on the way down", seen.eye.Z < 9000 and seen.eye.Z > 1200, true)
go(1500)
same("walk: there", G.state.phase, "on")
near("walk: at the click, x", seen.eye.X, 51000, 5) near("walk: at the click, y", seen.eye.Y, 50500, 5) near("walk: at eye height", seen.eye.Z, 1200, 3)
same("walk: near things are drawn", hr.NearZ, "0.3")
near("walk: looks the way the view did", G.state.cam_yaw, 5400, 60)
-- forward is north here
held[87] = true go(1000) held[87] = nil
near("walk: 5 m in a second, less the start", seen.eye.Y, 50920, 60)
near("walk: straight on", seen.eye.X, 51000, 12)
go(1000)
local rest = seen.eye.Y
go(200) near("walk: stops", seen.eye.Y, rest, 2)
-- right: on this map a turn of +90 degrees is the smaller x, so what the screen says decides
local x0 = seen.eye.X
held[68] = true go(500) held[68] = nil go(500)
same("walk: D goes to the right of the screen", seen.eye.X > x0, true)
-- the wall at 52000
held[68], held[16] = true, true go(3000)
same("walk: a wall stops", seen.eye.X < 52000 and seen.eye.X > 51800, true)
local y0 = seen.eye.Y
held[87] = true go(1000) held[87] = nil
same("walk: along the wall", seen.eye.Y - y0 > 500 and seen.eye.X < 52000, true)
held[68], held[16] = nil, nil go(500)
-- mouse
local yaw0 = G.state.cam_yaw
pointer = point(pointer.X + 256, pointer.Y) go(20)
near("mouse: 256 of 3840 is 10 degrees", abs(G.state.cam_yaw - yaw0), 600, 12)
same("mouse: to the right", G.state.cam_yaw < yaw0, true)
pointer = point(pointer.X, pointer.Y - 300) go(20)
same("mouse: up", G.state.cam_pitch > 300, true)
pointer = point(pointer.X, pointer.Y + 300) go(20)
local turned = G.state.cam_yaw
pointer = point(3000, pointer.Y) go(20)
same("mouse: put back in the middle near an edge", pointer.X, 1920)
local after = G.state.cam_yaw
go(20) same("mouse: which does not turn the view", G.state.cam_yaw, after)
go(5000) same("mouse: the walker's view stays", G.state.cam_yaw, after)
-- a slow turn counts as well
for i = 1, 40 do pointer = point(pointer.X + 1, pointer.Y) go(20) end
near("mouse: 40 single steps", abs(G.state.cam_yaw - after), 94, 6)
G.state.yaw = -5000 * 64 go(20) after = G.state.cam_yaw
for i = 1, 40 do pointer = point(pointer.X + 1, pointer.Y) go(20) end
near("mouse: and on the other side", abs(G.state.cam_yaw - after), 94, 6)
-- a hill
G.state.x, G.state.y, G.state.yaw = 60000 * 64, 65000 * 64, 5400 * 64
go(2500) near("walk: up on the ramp", seen.eye.Z, 2200, 6)
G.state.x, G.state.y = 40500 * 64, 50000 * 64 G.state.floor = 1000
go(2500) near("walk: on a pavement", seen.eye.Z, 1280, 3)
G.state.x = 30500 * 64 go(2500) near("walk: under a roof, not on it", seen.eye.Z, 1200, 3)
-- the player is in another program
desk.inactive = true
held[87] = true pointer = point(100, 100) local y1 = seen.eye.Y go(500) same("away: nothing moves", seen.eye.Y .. " " .. pointer.X, y1 .. " 100")
desk.inactive = false held[87] = nil go(100)
-- a message comes up
message = true
local dialog = Window.new(Window, ui)
go(100)
same("message: seen, with a pointer", tostring(dialog.visible) .. " " .. tostring(pointer_shown) .. " " .. target("KbdKeyDown", 0, 27), "true true continue")
message = false dialog:destroy() go(100)
same("message: gone, and on", tostring(pointer_shown) .. " " .. target("KbdKeyDown", 0, 65), "false break")
same("Windows' own events pass", target("SysClose"), "continue")
local late = Window.new(Window, ui) go(40)
same("what comes up later is hidden", late.visible, false)
sign:SetVisible(true) go(40) same("so is what the game shows meanwhile", sign.visible, false)
sign:SetVisible(false) late:SetVisible(false)
-- the small menu
same("Escape", target("KbdKeyDown", 0, 27), "break")
local menu = G.state.menu
same("menu: open, in the middle", menu == modal and menu.at.X, (3840 - 440) / 2)
same("menu: Exit and No Interruptions", menu.idExit.words .. "|" .. menu.idQuiet.words, "EXIT|NO INTERRUPTIONS")
same("menu: it saves", string.find(menu.idAbout.words, "Autosaves your game.", 1, true) ~= nil, true)
local low = 0
for _, c in ipairs(menu.children) do same("menu: below the one before: " .. c.words, c.at.Y >= low, true) low = c.at.Y + c.wide.Y same("menu: inside: " .. c.words, low <= menu.at.Y + menu.wide.Y - 20, true) end
go(40) same("menu: a pointer", pointer_shown, true)
menu:OnKbdKeyDown(0, 27) go(40) same("menu: Escape closes it", tostring(menu.destroying) .. " " .. tostring(pointer_shown), "true false")
target("LButtonDown", point(1000, 1000)) same("a click elsewhere", G.state.menu, menu)
target("LButtonDown", point(40, 30)) same("a tap on the word", G.state.menu ~= menu, true)
G.state.menu.idExit.OnClick()
same("Exit: on the way up", G.state.phase, "out")
go(2000)
restored("Exit")
near("Exit: over the last place, x", look.X, 30500, 5) near("Exit: over the last place, y", look.Y, 50000, 5) near("Exit: as high as before", eye.Z, 9000, 5)
late:destroy()

-- No Interruptions
start() go(3000)
G.ask() G.state.menu.idQuiet.OnClick()
same("quiet: saves", saves[1], "firstperson.sav|First Person (Mar 1955)")
same("quiet: not before the save is written", G.state.quiet, false)
local held = seen
Msg("Presave") go(100) same("saving: nothing of ours in the game's tables", next(g_NotificationsSuspendReasons), nil)
same("saving: the usual camera is in the save, over the same place", using .. " " .. look.X .. " " .. (eye.Z > 5000 and "high" or "low"), "rts " .. held.eye.X .. " high")
Msg("Postsave", true) go(100)
same("saving: first person again afterwards", using .. " " .. seen.eye.X .. " " .. seen.eye.Z, "max " .. held.eye.X .. " " .. held.eye.Z)
same("quiet: nothing on the screen", G.state.quiet and #desk.children, 0)
same("quiet: messages wait", g_NotificationsSuspendReasons.t4walk, true)
Msg("Presave") same("a save meanwhile does not keep that", g_NotificationsSuspendReasons.t4walk, nil)
Msg("Postsave", true) same("and afterwards it holds again", g_NotificationsSuspendReasons.t4walk, true)
target("KbdKeyDown", 0, 166)
same("quiet: Back asks", question[1], "Do you want to leave first person?")
question[2]("cancel") same("quiet: no", G.state.phase, "on")
question[2]("ok") go(2000)
restored("quiet, yes")
-- a save that fails, or cannot be made
start() go(3000) G.go_quiet() Msg("Presave") Msg("Postsave", false)
same("a failed save: said so, and still not quiet", #boxes .. " " .. tostring(G.state.quiet), "1 false")
save_ok = false G.go_quiet() same("no save begun", #boxes .. " " .. tostring(G.state.then_quiet), "2 false") save_ok = true
XPlayerPlayWithoutStorage = function() return true end
G.ask() same("menu: says to save first", string.find(G.state.menu.idAbout.words, "Save your game first.", 1, true) ~= nil, true)
local n = #saves G.state.menu.idQuiet.OnClick() same("quiet without a save", tostring(G.state.quiet) .. " " .. #saves, "true " .. n)
XPlayerPlayWithoutStorage = function() return false end
G.leave() go(2000) restored("quiet without a save")

-- a save of an older version has the camera of first person in it
do
	local old_eye, old_look = eye, look
	using, seen = "max", { eye = point(50000, 50000, terrain.GetHeight(point(50000, 50000)) + 170), look = point(50000, 51000, 1100) }
	same("old save: the usual camera comes back", g_T4WALK.camera_back() and using, "rts")
	same("old save: over the same place, looking the same way", look.X .. " " .. look.Y .. " " .. eye.X .. " " .. eye.Y .. " " .. eye.Z - look.Z, "50000 50000 50000 46500 3500")
	same("old save: once is enough", g_T4WALK.camera_back(), false)
	using, seen = "max", { eye = point(50000, 50000, 20000), look = point(50000, 51000, 1100) }
	same("a free camera high up is somebody else's", tostring(g_T4WALK.camera_back()) .. " " .. using, "false max")
	using, eye, look, seen = "rts", old_eye, old_look, nil
end

-- a citizen's eyes
g_T4CITIZENS = { roll = 5 }
local hat = thing("Hat", 0, 0)
local ana = thing("Citizen", 45000, 45000, { head = 200, name = "Ana", work = "Farmer", parts = { hat }, thinks = { "I like it here.", "Bread again." } })
Select(ana)
same("eyes: starts", start(ana), true)
go(3000)
near("eyes: at the head", seen.eye.Z, 1200, 4) near("eyes: x", seen.eye.X, 45000, 5)
same("eyes: the body is not in the way", ana.opacity .. " " .. hat.opacity, "0 0")
near("eyes: ahead", G.state.cam_yaw, 0, 30)
same("eyes: the thoughts", G.state.mind.visible and G.state.mind.idThoughts.words, "Bread again.\n<color 0 0 0>I like it here.</color>")
same("eyes: name and work", G.state.mind.idName.words .. " " .. G.state.mind.idWork.words, "Ana Farmer")
same("eyes: at the right edge", G.state.mind.at.X + G.state.mind.wide.X, 3832)
ana.thinks = { "It rains.", "I like it here. Really.", "Bread again." } go(1100)
same("eyes: a new thought comes to the front", G.state.mind.idThoughts.words, "Bread again.\nI like it here.\n<color 0 0 0>It rains.</color>")
go(20000) same("eyes: other thoughts now and then", g_T4CITIZENS.roll, 6)
-- walking and snapping round
for i = 1, 50 do ana.at = point(ana.at.X + 3, ana.at.Y, 1000) go(20) end
near("eyes: goes along, a little behind", seen.eye.X, ana.at.X - 100, 15)
go(2500) near("eyes: and arrives with them", seen.eye.X, ana.at.X, 1)
ana.angle = 5400
local before, most = G.state.cam_yaw, 0
for i = 1, 200 do go(20) local d = abs(G.state.cam_yaw - before) if d > most then most = d end before = G.state.cam_yaw end
same("eyes: turns gently, " .. most .. " in a frame", most <= 100 and most > 40, true)
go(1500) near("eyes: and arrives", G.state.cam_yaw, 5400, 60)
-- the other way round, over the seam at 180 degrees
ana.angle = 10800 + 600 go(5500) near("eyes: over the seam", G.state.cam_yaw, -10200, 60)
ana.angle = 5400 go(4000)
-- the mouse, and back
pointer = point(pointer.X + 300, pointer.Y) go(20)
same("eyes: the mouse looks around", abs(G.state.cam_yaw - 5400) > 500, true)
go(1500) same("eyes: and stays for a while", abs(G.state.cam_yaw - 5400) > 500, true)
go(6000) near("eyes: then straight ahead again", G.state.cam_yaw, 5400, 60)
-- into a car
local car = thing("Car", 45400, 45000, { angle = 0 })
ana.car = car
local last, jump = seen.eye.X, 0
for i = 1, 60 do go(20) jump = Max(jump, abs(seen.eye.X - last)) last = seen.eye.X end
same("car: no jump into it, " .. jump .. " in a frame", jump < 40, true)
same("car: not drawn, the person is", car.opacity .. " " .. ana.opacity, "0 100")
for i = 1, 200 do car.at = point(car.at.X, car.at.Y + 30, 1000) go(20) end
near("car: looks where it goes", G.state.cam_yaw, 5400, 90)
near("car: along with it, on the bumper", seen.eye.Y, car.at.Y + 270, 60)
go(2500) near("car: stops with it", seen.eye.Y, car.at.Y + 270, 2)
-- saving on the way
Msg("Presave") same("saving: drawn again", car.opacity, 100) go(100) same("saving: and stays so", car.opacity, 100)
Msg("Postsave", true) go(600) same("saving: not drawn afterwards", car.opacity, 0)
-- out of the car, into a house, out again, and in for good
ana.car = nil ana.at = point(car.at.X + 200, car.at.Y, 1000) go(1500)
same("on foot again", car.opacity .. " " .. ana.opacity, "100 0")
ana.holder = thing("House", 45000, 52000) go(2000) same("indoors: waits", G.state.phase, "on")
ana.holder = nil go(1000) ana.holder = thing("House", 45000, 52000) go(2500) same("indoors again: waits again", G.state.phase, "on")
go(700) same("indoors for good: leaves", G.state.phase, "out") go(2000)
same("eyes: selected again", selected, ana)
same("eyes: drawn again", ana.opacity .. " " .. hat.opacity, "100 100")
restored("eyes")
same("indoors: not to be entered", start(ana), false)
ana.holder = nil
start(ana) go(3000) ana.done = true go(2000) restored("somebody who is gone")
ana.done = nil

-- El Presidente: no thoughts, no box
local boss = thing("Avatar", 45000, 45000, { name = "El Presidente" })
start(boss) go(5000)
same("El Presidente: no empty box", G.state.mind.visible, false)
near("El Presidente: eye height without a head to measure", seen.eye.Z, 1200, 4)
G.leave() go(2000) restored("El Presidente")

-- an earthquake
start() go(3000)
local still = seen.eye.X
go(500) same("before: still", seen.eye.X, still)
G.shake(6000, 1000, false)
local wide, moves = 0, 0
for i = 1, 250 do local was = seen.eye.X go(20) wide = Max(wide, abs(seen.eye.X - still)) if seen.eye.X ~= was then moves = moves + 1 end end
same("earthquake: felt, " .. wide, wide >= 8 and wide <= 20 and moves > 80, true)
go(1500) same("earthquake: over", seen.eye.X .. " " .. tostring(G.state.shake), still .. " false")
G.shake(6000, 1000, true) wide = 0
for i = 1, 250 do go(20) wide = Max(wide, abs(seen.eye.X - still)) end
same("gentler: felt less, " .. wide, wide >= 2 and wide <= 6, true)
go(1500)

-- a film: makes room, and goes on afterwards
G.state.quiet = false
G.go_quiet() Msg("Postsave", true) Msg("Presave") Msg("Postsave", true)
same("quiet before the film", G.state.quiet, true)
local px, py = G.state.x, G.state.y
InGameCutscene, InGameCutsceneReserved = "tsunami", true go(20) same("a film that is only announced", G.state ~= false, true)
InGameCutsceneReserved = false mode = "CutScene" ui.visible = false go(20)
same("film: made room", tostring(G.state) .. " " .. using .. " " .. mode, "false rts CutScene")
same("film: messages still wait", g_NotificationsSuspendReasons.t4walk, true)
InGameCutscene = false mode = "Game" ui.visible = true
run_threads(1) threads = {}
same("film over: goes on", G.state and G.state.x .. " " .. G.state.y .. " " .. tostring(G.state.quiet), px .. " " .. py .. " true")
go(3000) same("film over: still nothing on the screen", #desk.children, 0)
G.leave() go(2000) restored("film, and out")
-- the volcano's
classdefs.VolcanoDisaster.SetCam({}) same("volcano: its film, usually", volcano_film, 1)
start() go(3000)
InGameCutscene, InGameCutsceneReserved = "volcano", true
classdefs.VolcanoDisaster.SetCam({}) same("volcano: no film in first person", volcano_film .. " " .. tostring(InGameCutscene) .. " " .. tostring(G.state ~= false), "1 false true")

-- an error in the middle
local own = terrain.GetHeight
terrain.GetHeight = function() error("broken") end
threads = {}
PrintedLines(function() local ok = pcall(G.frame) if not ok then G.finish("error") end end)
terrain.GetHeight = own
restored("an error")
-- the map goes away
start() go(3000) Msg("DoneMap") same("map gone", tostring(G.state) .. " " .. tostring(pointer_shown) .. " " .. tostring(G.click), "false true false")
using, mode, hr.NearZ = "rts", "Game", "1.5" notes.SetVisible = nil notes.visible, sign.SetVisible, sign.visible = true, nil, false
g_NotificationsSuspendReasons.t4walk = true Msg("LoadGame") same("a save that holds messages back is put right", g_NotificationsSuspendReasons.t4walk, nil)
-- where it is not offered
GameType = "Tutorial" same("not in the tutorial", start(), false) GameType = "Sandbox"
message = true same("not with a message open", start(), false) message = false
-- a click on a building: beside it, not in it
sel = { thing("Building", 52500, 50000) } classdefs.InGameInterface.OnLButtonDown({}) eye, look = point(50000, 40000, 9000), point(50000, 50000, 1000)
start() go(3000) near("a building: outside its walls", seen.eye.X, 53100, 5) G.leave() go(2000)

-- the link in a person's window
local panel = setmetatable({ children = {}, at = point(100, 100), wide = point(300, 400), object = ana, active_tab = true, SetTabSize = classdefs.InfoPanel.SetTabSize }, Window)
panel.idTabFrame = Window.new(Window, panel) panel.idTabFrame:SetSize(point(280, 300)) panel.idTabFrame:SetPos(point(110, 150))
panel:SetTabSize()
local link = G.links[panel]
same("link: there, once", panel.sized .. " " .. link.words .. " " .. tostring(link.enabled) .. " " .. panel.wide.Y, "1 First Person true 430")
same("link: under the page", link.at.Y >= 450 and link.at.Y + link.wide.Y <= panel.at.Y + panel.wide.Y, true)
panel.wide = point(300, 400) ana.holder = thing("House", 1, 1) panel:SetTabSize()
same("link: gray while they are indoors", tostring(link.enabled) .. " " .. link.hint, "false Not while they are indoors.")
ana.holder = nil panel.wide = point(300, 400) panel.object = thing("Building", 1, 1) panel:SetTabSize()
same("link: not for a building", tostring(link.visible) .. " " .. panel.wide.Y, "false 400")
-- the key
same("the key", UserActions.Actions.T4FirstPerson.key .. " " .. UserActions.Actions.T4FirstPerson.mode, "F Game")
UserActions.Actions = { Other = { key = "F" } } Msg("Autorun") same("a key that is taken is left alone", UserActions.Actions.T4FirstPerson, nil)
UserActions.Actions = { E_SelectionFilter = { key = "F", mode = "Editor" }, Other = { key = { "G", "H" }, mode = "Game" }, Menu = { menu = "/x" } } Msg("Autorun")
same("the editor's F does not count", UserActions.Actions.T4FirstPerson ~= nil, true)
UserActions.Actions = { Other = { key = { "G", "F" }, mode = "Game" } } Msg("Autorun") same("one of two keys is taken", UserActions.Actions.T4FirstPerson, nil)
same("no errors in the end", G.errors, 0)
report("offline/walk")
