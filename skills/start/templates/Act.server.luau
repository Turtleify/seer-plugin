-- "The server decides, every screen shows it." One small script for anything a player does that counts: a hit, a heal, opening a chest, harvesting.
-- Put it in ServerScriptService and change the two tables. Never trust the client's word for who was hit, how much, or how often.
local Players, Replicated = game:GetService("Players"), game:GetService("ReplicatedStorage")

local MOVES = { -- names the client may send. reach in studs from the body, arc: 1 straight ahead only .. -1 all round
	S_A1 = { wait = 0.25, damage = 8, reach = 9, arc = 0.2, after = 0.12 }, -- after: seconds from the press until it lands
}
local PLACES = { -- things in the world with a ProximityPrompt inside, found by the prompt's name
	-- wait: seconds before the same player may use the same thing again. run returns true when it really happened
	Drink = { wait = 5, run = function(player, humanoid, prompt) humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 30) return true end },
	OpenChest = { wait = 1, run = function(player, humanoid, prompt) -- one chest for everybody, opened once
		if prompt.Parent:GetAttribute("Open") then return false end
		prompt.Parent:SetAttribute("Open", true) -- an attribute also reaches players who join later: they draw it open, without the show
		prompt.Enabled = false
		return true -- give the reward here, on the server
	end },
}

local act = Instance.new("RemoteEvent") -- client -> server: "I do this".  server -> clients: (who, name, place CFrame, hit bodies or the thing used)
act.Name, act.Parent = "SeerAct", Replicated
local last = {} -- [player] = { [move name or prompt] = time }
Players.PlayerRemoving:Connect(function(player) last[player] = nil end)

local function ready(player, name, wait)
	local mine = last[player] or {}
	last[player] = mine
	if os.clock() - (mine[name] or -1e9) < wait * 0.9 then return false end -- a little slack for the network
	mine[name] = os.clock()
	return true
end
local function body(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then return character, humanoid, root end
	return nil
end

act.OnServerEvent:Connect(function(player, name)
	local move = type(name) == "string" and MOVES[name]
	if not move or not body(player) or not ready(player, name, move.wait) then return end
	task.wait(move.after or 0)
	local character, _, root = body(player)
	if not character then return end
	local look, found, near = root.CFrame.LookVector, {}, OverlapParams.new()
	near.FilterType, near.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { character }
	for _, part in workspace:GetPartBoundsInRadius(root.Position, move.reach, near) do
		local other = part:FindFirstAncestorOfClass("Model")
		local humanoid = other and other:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or table.find(found, other) then continue end
		local to = (other:GetPivot().Position - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude < 2 or to.Unit:Dot(look) >= move.arc then
			table.insert(found, other)
			humanoid:TakeDamage(move.damage)
		end
	end
	act:FireAllClients(player, name, root.CFrame, found)
end)

local function watch(prompt)
	local place = prompt:IsA("ProximityPrompt") and PLACES[prompt.Name]
	if not place then return end
	prompt.Triggered:Connect(function(player)
		local character, humanoid = body(player)
		if not character or not ready(player, prompt, place.wait) then return end
		local thing = prompt.Parent
		local at = if thing:IsA("Attachment") then thing.WorldCFrame else thing:GetPivot()
		if place.run(player, humanoid, prompt) then act:FireAllClients(player, prompt.Name, at, { thing }) end
	end)
end
for _, d in workspace:GetDescendants() do watch(d) end
workspace.DescendantAdded:Connect(watch)

--[[ The other half, in a LocalScript: draw it on this screen. Whoever did it must not wait for the server, so their own screen starts at once and skips the message.
local act, me = game.ReplicatedStorage:WaitForChild("SeerAct"), game.Players.LocalPlayer
local function show(name, at, things) end -- the effect and the sound for `name`
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who) -- on a client this fires for this player only
	local thing = prompt.Parent
	if who == me then show(prompt.Name, if thing:IsA("Attachment") then thing.WorldCFrame else thing:GetPivot(), { thing }) end -- if the server may refuse, start only the beginning here (the lid strains)
end)
act.OnClientEvent:Connect(function(who, name, at, things)
	if who ~= me then show(name, at, things) end
end)
]]
