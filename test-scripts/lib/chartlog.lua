-- Says every chart line in the log and which of them are flat. pdofile it, then call with the first year.
return function(from, say)
	local ok, charts = pdofile("ui4k-dev/test-scripts/lib/charts.lua")
	local list, notes = charts(from)
	local flat = {}
	for i = 1, #list do
		local c = list[i]
		say("CHART " .. c.page .. " | " .. c.row .. " | " .. c.kind .. " | " .. table.concat(c.vals, " "))
		local seen, n = {}, 0
		for _, v in ipairs(c.vals) do if not seen[v] then seen[v] = true n = n + 1 end end
		if n <= 2 then flat[#flat + 1] = c.page .. "/" .. c.row .. " (" .. tostring(c.vals[#c.vals]) .. ")" end
	end
	say(#list .. " chart lines, " .. #flat .. " flat: " .. table.concat(flat, ", "))
	say("not read: " .. table.concat(notes, "; "))
end
