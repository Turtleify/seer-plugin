--!native
-- One wind for the whole place. Gusts travel over the land, and everything they reach leans the way they blow: grass a lot, bushes a little, trees slowly.
--   local wind = require(Wind).start({ layers = layers, speed = 11, turn = 25, puff = "rbxassetid://.." })       client. turn: degrees, the same as Ocean.STATES[..].wind
--   wind.set(45, 25, 8)   a storm within 8 seconds      wind.at(position)   how hard it blows there now, about 0.3 to 1.6 times the speed
--   Give `wind` to Ambience, so the gust you hear is the gust you see. Engine clouds, terrain grass and particles with WindAffectsDrag follow by themselves.
-- speed in studs a second: 0 still, 6 a breath, 11 fresh, 25 strong, 45 storm. Plants also step aside for players.
local Run, Players = game:GetService("RunService"), game:GetService("Players")
local Wind = {}
-- shake: how far loose leaves shiver, in degrees, each set in its own time
-- lean: degrees when it cannot bend further. stiff: the speed that bends it two thirds of the way. quick: how fast it shivers. reach: studs from the camera. aside: gives way to feet
Wind.SOFT = {
	Tuft = { lean = 34, stiff = 30, quick = 3.4, reach = 130, aside = 42 },
	Flower = { lean = 30, stiff = 30, quick = 4, reach = 110, aside = 38 },
	Reed = { lean = 22, stiff = 32, quick = 2.8, reach = 130, aside = 24 },
	Bush = { lean = 5, stiff = 34, quick = 2.6, reach = 150, shake = 11 },
	Palm = { lean = 7, stiff = 44, quick = 1.4, reach = 260, shake = 8 },
	Tree = { lean = 4, stiff = 44, quick = 1.1, reach = 260, shake = 7 },
}

function Wind.start(o)
	local soft = {}
	for k, v in Wind.SOFT do soft[k] = v end
	for k, v in o.soft or {} do soft[k] = v end
	local speed, turn = o.speed or 11, math.rad(o.turn or 25)
	local from, goal, began, long = { speed, turn }, { speed, turn }, 0, 0
	local dir, travelled = Vector3.new(math.cos(turn), 0, math.sin(turn)), 0
	local before = workspace.GlobalWind
	local noise, sin, exp, clamp = math.noise, math.sin, math.exp, math.clamp

	local function at(p)
		local along, across = p.X * dir.X + p.Z * dir.Z, p.X * -dir.Z + p.Z * dir.X
		return clamp(0.85 + 1.15 * noise((along - travelled) / 85, across / 130, travelled / 900) + 0.35 * noise((along - travelled) / 24, across / 30, 7.3), 0.25, 1.7)
	end

	local loose, box -- small leaves on the wind, more of them the harder it blows
	if o.puff then
		box = Instance.new("Part")
		box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size = "SeerWind", true, false, false, false, 1, Vector3.new(90, 26, 90)
		loose = Instance.new("ParticleEmitter")
		local N, K = NumberSequence.new, NumberSequenceKeypoint.new
		loose.Texture, loose.Shape, loose.ShapeStyle = o.puff, Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		loose.Size, loose.Squash = N(0.24), N({ K(0, 1.1), K(0.25, 0.2), K(0.5, 1.2), K(0.75, 0.3), K(1, 1.1) }) -- narrow and wide by turns: a leaf tumbling
		loose.Color = o.leaf or ColorSequence.new(Color3.fromRGB(150, 164, 84), Color3.fromRGB(186, 160, 92))
		loose.Transparency = N({ K(0, 1), K(0.12, 0.1), K(0.85, 0.1), K(1, 1) })
		loose.Lifetime, loose.Speed, loose.Drag, loose.WindAffectsDrag = NumberRange.new(3, 5), NumberRange.new(0, 3), 1.6, true
		loose.SpreadAngle, loose.Acceleration, loose.Rotation, loose.RotSpeed = Vector2.new(180, 180), Vector3.new(0, -1.6, 0), NumberRange.new(0, 360), NumberRange.new(-220, 220)
		loose.LightInfluence, loose.Rate, loose.Parent = 1, 0, box
		box.Parent = workspace
	end

	local function still(thing)
		if not thing.part then return end
		thing.part.CFrame = thing.rest
		for _, l in thing.leaves do l.part.CFrame = l.rest end
	end
	local list, nextList, nextSlow, frame, cost, moved, trees = {}, 0, 0, 0, 0, 0, nil
	local link = Run.PreRender:Connect(function(dt)
		local clock = os.clock()
		if long > 0 then
			local a = clamp((clock - began) / long, 0, 1)
			a = a * a * (3 - 2 * a)
			speed, turn = from[1] + (goal[1] - from[1]) * a, from[2] + (goal[2] - from[2]) * a
			dir = Vector3.new(math.cos(turn), 0, math.sin(turn))
			if a >= 1 then long = 0 end
		end
		travelled += dt * (8 + speed * 1.5) -- gusts run a little ahead of the leaves they carry
		local eye = workspace.CurrentCamera.CFrame.Position
		if clock > nextSlow then
			nextSlow = clock + 0.1
			workspace.GlobalWind = dir * speed * at(eye)
			if box then
				box.Position = eye - dir * math.min(speed * 1.5, 40) + Vector3.new(0, 4, 0)
				loose.Rate = clamp((speed - 4) * 0.5, 0, 26) * at(eye) * (if o.leafy and not o.leafy(eye) then 0 else 1)
			end
		end
		if o.layers and clock > nextList then
			nextList = clock + 0.35
			local new = {}
			o.layers.each(eye, function(thing, far)
				local s = soft[thing.kind]
				if s and far < s.reach then new[thing] = far end
			end)
			for thing in list do if not new[thing] then still(thing) end end
			list, trees = new, nil
			local closest = 1e9
			for thing, far in new do if (thing.kind == "Tree" or thing.kind == "Palm") and far < closest then trees, closest = thing, far end end
		end
		frame += 1
		local feet = {}
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character.PrimaryPart
			if r and (r.Position - eye).Magnitude < 90 then table.insert(feet, r.Position) end
		end
		local parts, frames, n = {}, {}, 0
		local axis = Vector3.new(dir.Z, 0, -dir.X) -- turning about this one tips the top downwind
		local view = workspace.CurrentCamera.CFrame.LookVector
		for thing, far in list do
			local every = if far < 22 then 1 elseif far < 60 then 2 elseif far < 120 then 3 else 5 -- further away, fewer frames are plenty
			if not thing.part or (frame + thing.seed) % every ~= 0 then continue end
			local s, p = soft[thing.kind], thing.at.Position
			if far > 40 and (p - eye):Dot(view) < far * 0.1 then continue end -- behind you: moving it costs time and nobody sees it
			local blow = speed * at(p)
			local bend = 1 - exp(-blow / s.stiff)
			local phase = thing.seed * 2.4
			local angle = s.lean * bend * (0.88 + 0.12 * sin(clock * s.quick + phase)) + s.lean * 0.05 * bend * sin(clock * s.quick * 2.7 + phase)
			local tip = CFrame.fromAxisAngle(axis, math.rad(angle)) * CFrame.fromAxisAngle(dir, math.rad(s.lean * 0.12 * bend * sin(clock * s.quick * 0.8 + phase * 1.7)))
			if s.aside then
				for _, f in feet do
					local dx, dz = p.X - f.X, p.Z - f.Z
					local d = math.sqrt(dx * dx + dz * dz)
					if d < 3.6 and d > 0.05 and math.abs(p.Y - f.Y) < 5 then tip = CFrame.fromAxisAngle(Vector3.new(dz / d, 0, -dx / d), math.rad(s.aside * (1 - d / 3.6))) * tip end
				end
			end
			n += 1
			local whole = CFrame.new(p) * tip * CFrame.new(-p)
			parts[n], frames[n] = thing.part, whole * thing.rest
			if s.shake and far < 120 then -- the rustle: every set turns a little about the middle of the crown, none at the same moment as its neighbours
				local size = math.rad(s.shake) * blow / (blow + 16)
				for i, l in thing.leaves do
					local t, q = clock + i * 1.9 + phase, 5.2 + i * 1.3
					local a = size * (0.62 * sin(t * q) + 0.38 * sin(t * q * 2.31))
					local b = size * (0.6 * sin(t * q * 0.83 + 1.3) + 0.4 * sin(t * q * 1.9))
					n += 1
					parts[n], frames[n] = l.part, whole * CFrame.new(l.middle) * CFrame.Angles(a, b * 0.8, a * 0.5 - b * 0.7) * CFrame.new(-l.middle) * l.rest
				end
			end
		end
		if n > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
		moved = n
		cost += ((os.clock() - clock) * 1000 - cost) * 0.05
	end)
	return {
		at = at,
		set = function(newSpeed, newTurn, seconds)
			from, goal, began, long = { speed, turn }, { newSpeed, if newTurn then math.rad(newTurn) else turn }, os.clock(), math.max(seconds or 4, 0.01)
		end,
		strength = function(p) return speed * at(p) end,
		tree = function() return trees and trees.leaves and trees.leaves[1] and trees.leaves[1].middle or trees and trees.at.Position + Vector3.new(0, 14, 0) end, -- the closest crown, for the sound of leaves
		look = function() return { speed = speed, turn = math.deg(turn), ms = cost, moved = moved } end,
		stop = function()
			link:Disconnect()
			for thing in list do still(thing) end
			if box then box:Destroy() end
			workspace.GlobalWind = before
		end,
	}
end

return Wind
