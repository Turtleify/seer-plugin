-- Every footstep tells you what you walk on: its own sound, a small puff of the right stuff, and prints in sand that the sea wipes out.
--   local steps = require(Steps).start({ puff = "rbxassetid://..", water = water, sea = 0, names = { Bridge = "wood", Boulder = "stone" } })     client
-- The step happens when the foot in the picture touches down, so sound and animation cannot drift apart, at any speed and for any run animation.
-- Works for every player near you. What a part is: its attribute Step, else `names`, else its material. Surfaces: change or add rows in Steps.KINDS.
-- Sounds are short slices of longer licensed recordings, two layers each, never the same slice twice in a row. { id, starts, volume, seconds, speed }
local Run, Players = game:GetService("RunService"), game:GetService("Players")
local M = Enum.Material
local Steps = {}
local RGB = Color3.fromRGB

Steps.KINDS = {
	grass = { color = RGB(120, 146, 72), bits = 3, dust = 0, sounds = { { 9118586709, { 0.34, 1.34, 1.92 }, 0.17, 0.15, 1.3 }, { 9113822958, { 0.47 }, 0.5, 0.2, 1.15 } } },
	sand = { color = RGB(214, 196, 160), bits = 0, dust = 4, print = 0.5, sounds = { { 9118771557, { 0.47, 0.7, 1.67, 3.12 }, 1.7, 0.2, 0.95 } } },
	wetsand = { color = RGB(150, 134, 110), bits = 2, dust = 0, print = 0.36, sounds = { { 9118771557, { 0.7, 3.12 }, 1.2, 0.17, 0.8 }, { 9117942473, { 0 }, 0.28, 0.2, 1.2 } } },
	stone = { color = RGB(176, 166, 152), bits = 0, dust = 1, sounds = { { 9118586419, { 0.04, 0.9, 1.28 }, 0.42, 0.13, 1.35 }, { 9120880067, { 0 }, 0.45, 0.12, 1.6 } } },
	dirt = { color = RGB(140, 118, 92), bits = 1, dust = 2, sounds = { { 9118690649, { 0.64, 1.07, 1.54, 1.81 }, 0.32, 0.14, 1.15 }, { 9120880067, { 0 }, 0.4, 0.12, 1.1 } } },
	wood = { color = RGB(150, 124, 92), bits = 0, dust = 1, sounds = { { 9120880067, { 0, 0.34 }, 1.1, 0.24, 0.86 } } },
	water = { color = RGB(236, 246, 246), bits = 8, dust = 0, sounds = { { 9120587865, { 0.15, 0.49, 0.83, 1.2, 1.49, 1.86, 2.2, 2.56 }, 0.12, 0.3, 0.85 } } },
}
Steps.MATERIALS = { [M.Grass] = "grass", [M.LeafyGrass] = "grass", [M.Sand] = "sand", [M.Ground] = "dirt", [M.Mud] = "dirt", [M.Snow] = "sand", [M.Wood] = "wood", [M.WoodPlanks] = "wood" }

function Steps.start(o)
	local folder = Instance.new("Folder")
	folder.Name = "SeerSteps"
	folder.Parent = workspace
	local rays = RaycastParams.new()
	rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	local N, K = NumberSequence.new, NumberSequenceKeypoint.new
	local joined, people, count = {}, {}, {}

	local function emitter(parent, set)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Enabled, e.LightInfluence, e.Rotation = o.puff, false, 1, NumberRange.new(0, 360)
		for k, v in set do e[k] = v end
		e.Parent = parent
		return e
	end
	-- a print: a shallow dark oval, used again and again
	local prints, turn = {}, 0
	for i = 1, 60 do
		local p = Instance.new("Part")
		p.Shape, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.PartType.Ball, true, false, false, false, false
		p.Size, p.Material, p.Transparency = Vector3.one, M.Sand, 1
		local flat = Instance.new("SpecialMesh")
		flat.MeshType, flat.Scale, flat.Parent = Enum.MeshType.Sphere, Vector3.new(0.78, 0.07, 1.35), p
		p.Parent = folder
		prints[i] = { part = p, born = -100, clear = 1 }
	end

	local function kindOf(hit)
		if not hit then return nil end
		if hit.Instance:IsA("Terrain") then return Steps.MATERIALS[hit.Material] or "stone" end
		return hit.Instance:GetAttribute("Step") or o.names and o.names[hit.Instance.Name] or Steps.MATERIALS[hit.Material] or "stone"
	end

	local function join(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local human = character:FindFirstChildOfClass("Humanoid")
		if not root or not human then return end
		local was = root:FindFirstChild("Running") -- the engine's plastic patter would play on top
		if was and was:IsA("Sound") then was.Volume = 0 end
		local spot = Instance.new("Attachment")
		spot.Name, spot.Parent = "SeerStep", workspace.Terrain
		local me = { root = root, human = human, feet = {}, last = 0, spot = spot, voices = {}, turn = 0,
			dust = emitter(spot, { Lifetime = NumberRange.new(0.45, 0.9), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(75, 75), Drag = 3, WindAffectsDrag = true, Acceleration = Vector3.new(0, 1.2, 0), Size = N({ K(0, 0.4), K(1, 1.9, 0.5) }), Transparency = N({ K(0, 0.55), K(1, 1) }) }),
			bits = emitter(spot, { Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(42, 42), Acceleration = Vector3.new(0, -42, 0), RotSpeed = NumberRange.new(-300, 300), Size = N({ K(0, 0.22, 0.1), K(1, 0.12) }), Transparency = N({ K(0, 0), K(0.8, 0.1), K(1, 1) }) }) }
		for i = 1, 6 do
			local s = Instance.new("Sound")
			s.PlaybackRegionsEnabled, s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = true, Enum.RollOffMode.InverseTapered, 14, 110
			s.Parent = root
			me.voices[i] = s
		end
		for _, name in { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" } do
			local foot = character:FindFirstChild(name)
			if foot then table.insert(me.feet, { part = foot, high = 0, down = false, h = 0, side = if name:find("Left") then -1 else 1 }) end
		end
		people[character] = me
	end

	local function step(me, foot, power)
		rays.FilterDescendantsInstances = { me.root.Parent, folder }
		local at = foot.part.Position
		local hit = workspace:Raycast(at + Vector3.new(0, 1.5, 0), Vector3.new(0, -4.5, 0), rays)
		local kind = kindOf(hit)
		if not kind then return end
		local ground = hit.Position
		local top = if o.water and o.water.top then o.water.top(ground) else nil
		if top and top - ground.Y > 0.3 then kind, ground = "water", Vector3.new(ground.X, top, ground.Z) elseif kind == "sand" and ground.Y < (o.sea or -1e9) + 2 then kind = "wetsand" end
		local row = Steps.KINDS[kind]
		count[kind] = (count[kind] or 0) + 1
		for i, s in row.sounds do
			me.turn = me.turn % #me.voices + 1
			local v, k = me.voices[me.turn], math.random(#s[2])
			if #s[2] > 1 and k == me["last" .. i] then k = k % #s[2] + 1 end
			me["last" .. i] = k
			v:Stop()
			v.SoundId = `rbxassetid://{s[1]}`
			v.PlaybackRegion = NumberRange.new(s[2][k], s[2][k] + s[4] * (0.8 + 0.4 * power))
			v.PlaybackSpeed = s[5] * (0.93 + math.random() * 0.14)
			v.Volume = s[3] * power * (0.85 + math.random() * 0.3) * (o.volume or 1)
			v:Play()
		end
		me.spot.WorldPosition = ground + Vector3.new(0, 0.15, 0)
		me.dust.Color, me.bits.Color = ColorSequence.new(row.color), ColorSequence.new(row.color)
		if row.dust > 0 then me.dust:Emit(math.ceil(row.dust * power)) end
		if row.bits > 0 then me.bits:Emit(math.ceil(row.bits * power)) end
		if row.print then
			turn = turn % #prints + 1
			local p, ahead = prints[turn], me.root.CFrame.LookVector
			local side = ahead:Cross(hit.Normal)
			if side.Magnitude > 0.1 then
				p.part.CFrame = CFrame.fromMatrix(hit.Position + hit.Normal * 0.02, side.Unit, hit.Normal)
				p.part.Color, p.born, p.clear, p.part.Transparency = row.color:Lerp(Color3.new(0.2, 0.16, 0.12), 0.42), os.clock(), row.print, row.print
			end
		end
	end

	local function watch(player)
		if player.Character then task.spawn(join, player.Character) end
		table.insert(joined, player.CharacterAdded:Connect(join))
	end
	for _, p in Players:GetPlayers() do watch(p) end
	table.insert(joined, Players.PlayerAdded:Connect(watch))
	local frame = 0
	table.insert(joined, Run.PreRender:Connect(function()
		local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
		for character, me in people do
			if not character.Parent then me.spot:Destroy() people[character] = nil continue end
			if (me.root.Position - eye).Magnitude > 120 then continue end
			local v = me.root.AssemblyLinearVelocity
			local pace = Vector3.new(v.X, 0, v.Z).Magnitude
			local air = me.human.FloorMaterial == M.Air
			if air then me.fall = math.min(me.fall or 0, v.Y) elseif me.fall then
				if me.fall < -14 then for _, foot in me.feet do step(me, foot, math.clamp(-me.fall / 34, 0.9, 1.9)) end me.last = now end -- a landing: both feet, as hard as the drop
				me.fall = nil
			end
			for _, foot in me.feet do -- a foot that came down and stops falling has just touched the ground
				local h = me.root.CFrame:PointToObjectSpace(foot.part.Position).Y
				if h > foot.h + 0.004 then
					if foot.down and foot.high - foot.h > 0.18 and not air and pace > 2 and now - me.last > 0.12 then
						me.last = now
						step(me, foot, math.clamp(0.45 + pace / 32, 0.5, 1.25))
					end
					if foot.down then foot.high = h end
					foot.down, foot.high = false, math.max(foot.high, h)
				elseif h < foot.h - 0.004 then
					foot.down = true
				end
				foot.h = h
			end
		end
		frame += 1
		if frame % 6 == 0 then -- prints fade, and the sea takes them at once
			for _, p in prints do
				if p.part.Transparency >= 1 then continue end
				local at, age = p.part.Position, now - p.born
				local top = if o.water and o.water.top then o.water.top(at) else nil
				if top and top > at.Y + 0.1 then p.born = math.min(p.born, now - 16) end
				p.part.Transparency = p.clear + (1 - p.clear) * math.clamp((age - 9) / 9, 0, 1)
			end
		end
	end))
	return {
		look = function() return count end,
		stop = function()
			for _, c in joined do c:Disconnect() end
			for _, me in people do me.spot:Destroy() for _, v in me.voices do v:Destroy() end local was = me.root:FindFirstChild("Running") if was and was:IsA("Sound") then was.Volume = 0.65 end end
			folder:Destroy()
		end,
	}
end

return Steps
