-- Finds things inside an open Roblox place without printing the whole tree. Run through execute_luau (Edit).
-- WORDS empty: a short overview. Otherwise at most MAX hits: scripts by name and by line, other things by name.
local WORDS, MAX = {}, 15
local PLACES = { "Workspace", "ReplicatedStorage", "ReplicatedFirst", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPlayer", "Lighting", "SoundService" }
local out = {}
if #WORDS == 0 then
	for _, name in PLACES do
		local kids, seen, line = game:GetService(name):GetChildren(), {}, {}
		for _, k in kids do
			local key = k.ClassName .. k.Name
			if not seen[key] and #line < 14 then
				seen[key] = true
				table.insert(line, k.Name .. (if k:IsA("LuaSourceContainer") then "*" else "") .. (if #k:GetChildren() > 0 then "(" .. #k:GetDescendants() .. ")" else ""))
			end
		end
		if #kids > 0 then table.insert(out, name .. " [" .. #kids .. "]: " .. table.concat(line, ", ")) end
	end
	table.insert(out, "* = script, (n) = things inside")
else
	local function has(text)
		text = text:lower()
		for _, w in WORDS do if not text:find(w:lower(), 1, true) then return false end end
		return true
	end
	local names, lines = {}, {}
	for _, place in PLACES do
		for i, d in game:GetService(place):GetDescendants() do
			if #names < MAX and has(d.Name) then table.insert(names, d.ClassName .. "  " .. d:GetFullName()) end
			if d:IsA("LuaSourceContainer") and #lines < MAX then
				local n = 0
				for l in (d.Source .. "\n"):gmatch("(.-)\n") do
					n += 1
					if #lines < MAX and has(l) then table.insert(lines, d:GetFullName() .. ":" .. n .. "  " .. l:gsub("^%s+", ""):sub(1, 90)) end
				end
			end
			if i % 5000 == 0 then task.wait() end
		end
	end
	for _, t in { names, lines } do for _, l in t do table.insert(out, l) end end
end
return if #out > 0 then table.concat(out, "\n") else "nothing by that name"
