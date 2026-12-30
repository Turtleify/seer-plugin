-- Run in Edit: a small grove, a broken lattice and a barred hall, for judging light. Delete workspace.LightTestScene to remove it.
-- where it stands
local AT = CFrame.new(0, 0, 78)
local old = workspace:FindFirstChild("LightTestScene") if old then old:Destroy() end
local home = Instance.new("Model") home.Name = "LightTestScene"
local rng, V3, rgb = Random.new(11), Vector3.new, Color3.fromRGB
local function part(size, cf, color, material, solid)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material, p.CanCollide = true, size, AT * cf, color, material, solid ~= false
	p.TopSurface, p.BottomSurface, p.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, home
	return p
end
part(V3(120, 0.4, 84), CFrame.new(0, 0.05, 0), rgb(104, 122, 78), Enum.Material.Grass)
for i = 0, 12 do part(V3(rng:NextNumber(7, 9), 0.3, 5.4), CFrame.new(rng:NextNumber(-0.6, 0.6), 0.2, 38 - i * 6) * CFrame.Angles(0, rng:NextNumber(-0.08, 0.08), 0), rgb(150, 142, 130), Enum.Material.Slate) end
local function tree(x, z, h) -- a bent trunk, branches, and layered leaf plates with gaps between them
	local cf, bend = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(0.04, 0.09)
	local tips = {}
	for i = 0, 5 do
		local w = 2 * (1 - i * 0.13)
		cf *= CFrame.Angles(bend, 0, rng:NextNumber(-0.05, 0.05))
		part(V3(w, h / 6 + 0.5, w * 0.9), cf * CFrame.new(0, h / 12, 0) * CFrame.Angles(0, i * 0.5, 0), rgb(94, 72, 56), Enum.Material.Wood)
		cf *= CFrame.new(0, h / 6, 0)
		if i >= 2 then for b = 1, 3 do
			local arm = cf * CFrame.Angles(0, b * 2.1 + i, 0) * CFrame.Angles(math.rad(62 - i * 5), 0, 0)
			local len = rng:NextNumber(5, 8) * (1.2 - i * 0.12)
			part(V3(0.6, len, 0.6), arm * CFrame.new(0, len / 2, 0), rgb(94, 72, 56), Enum.Material.Wood, false)
			table.insert(tips, arm * CFrame.new(0, len, 0)) table.insert(tips, arm * CFrame.new(0, len * 0.6, 0))
		end end
	end
	for _, t in tips do for _ = 1, 7 do
		local p = part(V3(rng:NextNumber(1.6, 3.2), 0.18, rng:NextNumber(1, 2)), CFrame.new(t.Position + rng:NextUnitVector() * rng:NextNumber(0.6, 3)) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 6), rng:NextNumber(-0.7, 0.7)),
			rgb(74, 104, 52):Lerp(rgb(140, 156, 74), rng:NextNumber()), Enum.Material.LeafyGrass, false)
		p.CanTouch = false
	end end
end
for _, t in { { -14, 20, 19 }, { 13, 26, 21 }, { -17, 2, 22 }, { 16, 6, 18 }, { -34, 14, 20 }, { 34, 20, 23 }, { -36, -14, 21 } } do tree(t[1], t[2], t[3]) end
-- the hall: open towards the path, bars in tall windows, a broken lattice roof
local stone, H = rgb(176, 166, 150), CFrame.new(0, 0, -24)
part(V3(34, 0.5, 26), H * CFrame.new(0, 0.3, 0), rgb(134, 126, 118), Enum.Material.Slate)
for s = -1, 1, 2 do
	for i = 0, 4 do -- side walls: pier, window, pier
		local z = -11 + i * 5.5
		part(V3(1.6, 15, 1.7), H * CFrame.new(s * 16.5, 8, z), stone, Enum.Material.Limestone)
		if i < 4 then
			part(V3(1.3, 3.2, 3.8), H * CFrame.new(s * 16.5, 1.9, z + 2.75), stone, Enum.Material.Limestone)
			part(V3(1.3, 1.8, 3.8), H * CFrame.new(s * 16.5, 14.6, z + 2.75), stone, Enum.Material.Limestone)
			for b = -1, 1 do part(V3(0.22, 10.4, 0.22), H * CFrame.new(s * 16.5, 8.6, z + 2.75 + b * 0.95), rgb(52, 48, 50), Enum.Material.Metal, false) end
			for b = 0, 2 do part(V3(0.22, 0.22, 3.8), H * CFrame.new(s * 16.5, 5.8 + b * 3, z + 2.75), rgb(52, 48, 50), Enum.Material.Metal, false) end
		end
	end
end
part(V3(34, 15, 1.4), H * CFrame.new(0, 8, -12.4), stone, Enum.Material.Limestone)
for i = 0, 8 do if i ~= 3 then part(V3(35.5, 1, 1.5), H * CFrame.new(0, 16, -11 + i * 2.8) * CFrame.Angles(0, 0, rng:NextNumber(-0.012, 0.012)), rgb(110, 82, 60), Enum.Material.Wood) end end
for i = 0, 10 do if i % 5 ~= 2 then part(V3(2, 0.4, 26), H * CFrame.new(-15 + i * 3, 16.8, 0) * CFrame.Angles(0, rng:NextNumber(-0.02, 0.02), 0), rgb(122, 92, 66), Enum.Material.WoodPlanks) end end
for _, c in { { -8, -4, 3 }, { -5.5, -6.5, 2 }, { 9, -7, 2.6 } } do part(V3(c[3], c[3], c[3]), H * CFrame.new(c[1], 0.55 + c[3] / 2, c[2]) * CFrame.Angles(0, c[1], 0), rgb(132, 96, 64), Enum.Material.WoodPlanks) end
-- a row of materials on the path, to see how the same light lands on each: some in sun, some in shade as the sun moves
local M = Enum.Material
for i, m in { { M.Marble, rgb(214, 208, 200), 0.05 }, { M.Metal, rgb(170, 168, 166), 0.12 }, { M.Wood, rgb(134, 96, 64), 0 }, { M.Fabric, rgb(150, 44, 52), 0 }, { M.Brick, rgb(150, 92, 74), 0 }, { M.Foil, rgb(196, 154, 82), 0.1 } } do
	local x = (i % 2 * 2 - 1) * -6.6
	local z = 30 - math.floor((i - 1) / 2) * 8
	part(V3(2.8, 2.2, 2.8), CFrame.new(x, 1.3, z), rgb(150, 142, 130), M.Slate)
	local top = part(V3(2.2, 2.2, 2.2), CFrame.new(x, 3.5, z) * CFrame.Angles(0, 0.5 + i, 0), m[2], m[1])
	top.Reflectance = m[3]
	local ball = part(V3(1.3, 1.3, 1.3), CFrame.new(x, 5.25, z), m[2], m[1])
	ball.Shape, ball.Reflectance = Enum.PartType.Ball, m[3]
end
local wet = part(V3(9, 0.06, 6), CFrame.new(2, 0.4, 2), rgb(70, 68, 72), M.SmoothPlastic) -- wet floor
wet.Reflectance = 0.22
for s = -1, 1, 2 do -- cloth hung at the hall's mouth
	for i = 0, 4 do part(V3(1, 7.5, 0.12), H * CFrame.new(s * (12.6 + i * 0.75), 10.8, 13.2 + math.sin(i * 1.7) * 0.22) * CFrame.Angles(0, math.cos(i * 1.7) * 0.4, 0), rgb(150, 44, 52), M.Fabric, false) end
end
home.Parent = workspace
