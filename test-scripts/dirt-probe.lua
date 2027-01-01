-- Why the homes of the troubled test city stay clean: the pollution on the ground of every home, before and after the
-- plan's "everything dirtier", month by month, with what could hold it down. Saves nothing. tools\savetest.sh
local function say(s) print("[UI4K] TEST: DIRT " .. s) FlushLogFile() end
return { scenario = "game", steps = { function(h)
	local ok, load = pdofile("ui4k-dev/test-scripts/lib/loadsave.lua")
	if not load("AppData/t4trouble.sav", say, 2) then return end
	GameOver = function() end
	local function edicts() local t = {} for k, v in pairs(ActiveEdicts) do if v then t[#t + 1] = tostring(k) end end table.sort(t) return table.concat(t, " ") end
	local function count(class) local l, n = GetObjects{ classes = class }, 0 for i = 1, #l do if l[i]:IsWorking() then n = n + 1 end end return n .. " working of " .. #l end
	local function look(when)
		local all, hist, sum, want = UIPlayer:GetCitizens(), { 0, 0, 0, 0, 0 }, 0, 0
		local n = 0
		for i = 1, #all do
			local home = all[i].home
			if home then
				local v = GetAreaEffect("Pollution", home:GetPos())
				local p = Grids.PredictedPollution and GetGridValue(Grids.PredictedPollution.grid, GridsDesc.Pollution.grid_step, home:GetPos()) or -1
				n, sum, want = n + 1, sum + v, want + p
				hist[Clamp(v / 20 + 1, 1, 5)] = hist[Clamp(v / 20 + 1, 1, 5)] + 1
			end
		end
		say(when .. ": people by the dirt at home 0-19/20-39/40-59/60-79/80+: " .. table.concat(hist, " ") .. "; average " .. sum / Max(1, n) .. ", on its way to " .. want / Max(1, n) ..
			"; modifier " .. tostring(GetModifier("Pollution", "")) .. "; dumps " .. count("GarbageDump") .. ", water " .. count("WaterTreatment"))
	end
	say("edicts " .. edicts())
	say("constants: litter " .. tostring(const.AntiLitterOrdnancePercent) .. ", air " .. tostring(const.AirPollutionStandardPercent) .. ", advance time " .. tostring(const.PollutionAdvanceTime) .. " of a month's " .. MonthLength)
	look("as saved")
	SetModifier(500, "Pollution", "", "t4trouble")
	for _, class in ipairs{ "GarbageDump", "WaterTreatment" } do for _, b in ipairs(GetObjects{ classes = class }) do b:SetMaxWorkers(0) end end
	local m = GameTime() / MonthLength
	for i = 1, 6 do
		SetTimeFactor(32000)
		while GameTime() / MonthLength < m + i do Sleep(50) end
		look("month " .. i)
	end
	say("END")
end } }
