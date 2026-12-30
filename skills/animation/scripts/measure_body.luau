-- Run on the Client in a playtest (Studio MCP execute_luau). Prints body.json for rig.py from the player's own R15 body, standing still.
local c = game.Players.LocalPlayer.Character
local root = c.HumanoidRootPart
local function v(p) return { math.round(p.X * 1e4) / 1e4, math.round(p.Y * 1e4) / 1e4, math.round(p.Z * 1e4) / 1e4 } end
local out = { parts = {}, joints = {} }
for _, p in c:GetChildren() do if p:IsA("BasePart") then out.parts[p.Name] = v(p.Size) end end
for _, d in c:GetDescendants() do
	if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
		out.joints[d.Name] = { d.Attachment0.Parent.Name, d.Attachment1.Parent.Name, v(d.Attachment0.Position), v(d.Attachment1.Position) }
	elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then
		out.joints[d.Name] = { d.Part0.Name, d.Part1.Name, v(d.C0.Position), v(d.C1.Position) }
	end
end
local ray = RaycastParams.new()
ray.FilterDescendantsInstances = { c }
local hit = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), ray)
out.height = math.round((root.Position.Y - hit.Position.Y) * 1e4) / 1e4
return game:GetService("HttpService"):JSONEncode(out)
