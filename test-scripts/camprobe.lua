-- Which camera call moves the picture in a silent run of a loaded city? Tries several, prints the eye after each.
local function say(s) print("[UI4K] TEST: CAM " .. s) FlushLogFile() end
local _, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
local function eye(label)
	local e = camera.GetEye()
	local pos, at = cameraRTS.GetPosLookAt()
	say(label .. ": eye " .. tostring(e) .. ", RTS pos " .. tostring(pos) .. " look " .. tostring(at) .. ", zoom " .. tostring(cameraRTS.GetZoom()) ..
		", RTS active " .. tostring(cameraRTS.IsActive()) .. ", desktop inactive " .. tostring(terminal.desktop.inactive))
end
return {
	scenario = "screens",
	steps = {
		function(h)
			if not load("Heaven Island 2", say, 2) then return end
			eye("as loaded")
			local names = {}
			for k, v in pairs(_G) do
				if type(k) == "string" and string.find(k, "^camera") and type(v) == "table" then names[#names + 1] = k end
			end
			table.sort(names)
			say("camera tables: " .. table.concat(names, " "))
			local t = {}
			for k in pairs(camera) do t[#t + 1] = tostring(k) end
			table.sort(t)
			say("camera.*: " .. table.concat(t, " "))
			t = {}
			for k in pairs(cameraRTS) do t[#t + 1] = tostring(k) end
			table.sort(t)
			say("cameraRTS.*: " .. table.concat(t, " "))
			local pos, at = cameraRTS.GetPosLookAt()
			local off = point(8000, 8000, 0)
			cameraRTS.SetCamera(pos + off, at + off) Sleep(1500)
			eye("after SetCamera moved 80 m sideways (two arguments)")
			local b = GetObjects{ classes = "Building" }[40]
			ViewObject(b) Sleep(1500)
			eye("after ViewObject(" .. tostring(b.class) .. ")")
			cameraRTS.Activate(1) Sleep(500)
			pos, at = cameraRTS.GetPosLookAt()
			cameraRTS.SetCamera(pos + point(0, 0, 30000), at) Sleep(1500)
			eye("after Activate and SetCamera 300 m higher")
			cameraRTS.SetZoom(7500) Sleep(1500)
			eye("after SetZoom(7500) with one argument")
			pos, at = cameraRTS.GetPosLookAt()
			cameraRTS.SetCamera(pos + off, at + off) Sleep(1500)
			eye("after SetCamera moved sideways again")
			h.shot("probe")
		end,
	},
}
