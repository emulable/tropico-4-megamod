-- For walk-save and walk-save2: what a save made in first person, at night and with all lights on, leaves in a city.
return function(say, when)
	local lights = {}
	for _, class in ipairs{ "PointLight", "SpotLight" } do
		local n, ours = 0, 0
		for _, l in ipairs(GetObjects{ classes = class } or {}) do
			n = n + 1
			local mark = l:GetShadowRadius()
			if mark == 7741 or mark == 7742 then ours = ours + 1 end
		end
		lights[#lights + 1] = class .. " " .. n .. " (ours " .. ours .. ")"
	end
	local reasons = {}
	for reason in pairs(rawget(_G, "s_CameraLockReasons") or {}) do reasons[#reasons + 1] = type(reason) == "string" and reason or type(reason) end
	local waits = {}
	for reason in pairs(rawget(_G, "g_NotificationsSuspendReasons") or {}) do waits[#waits + 1] = tostring(reason) end
	local ui, seen, hidden, own = GetInGameInterface(), {}, {}, 0
	for i = 1, #(ui and ui.children or {}) do
		local w = ui.children[i]
		local list = w.visible and seen or hidden
		list[#list + 1] = tostring(w.id or w.class)
		if rawget(w, "SetVisible") then own = own + 1 end
	end
	table.sort(seen) table.sort(hidden)
	say(when .. ": " .. table.concat(lights, ", ") .. "; camera locked by [" .. table.concat(reasons, " ") .. "]; messages wait for [" .. table.concat(waits, " ") ..
		"]; speed " .. tostring(rawget(_G, "ActiveGameSpeedIdx")) .. ", stopped " .. tostring(IsPaused()) .. ", player's camera " .. tostring(cameraRTS.IsActive()) .. ", mode " .. tostring(UserActions.GetMode()) ..
		", near " .. tostring(hr.NearZ) .. ", deferred " .. tostring(hr.EnableDeferredLight) .. "/" .. tostring(hr.MaxLights))
	say(when .. ": the interface " .. tostring(ui and ui.visible) .. ", windows shown [" .. table.concat(seen, " ") .. "], hidden [" .. table.concat(hidden, " ") .. "], with a SetVisible of their own " .. own)
	local eye, look = (cameraRTS.IsActive() and cameraRTS or cameraMax).GetPosLookAt()
	say(when .. ": eye " .. tostring(eye) .. " look " .. tostring(look))
	say(when .. ": the eye is " .. (eye:z() - terrain.GetHeight(eye)) .. " cm above the ground, zoom " .. tostring(cameraRTS.GetZoom()) .. "; the engine's camera is locked " .. tostring(camera.IsLocked()))
	local see = 0
	for _, c in ipairs(GetObjects{ classes = "Citizen" } or {}) do if c:GetOpacity() < 100 then see = see + 1 end end
	say(when .. ": people drawn less than fully " .. see)
end
