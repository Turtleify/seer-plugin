-- Water you can feel: walk in and it slows and pushes you, go deeper and you float on the real waves, swim, dive, leap out. Things float too.
--   local water = require(Water).start({ sea = sea, puff = "rbxassetid://..", ring = "rbxassetid://.." })     client, for this player's own character
--   Lakes, ponds and rivers too: start({ sea = sea, bodies = inland.bodies, .. }) with what Inland.luau returned. Each keeps its own size of wave,
--   its own pull and its own colour under water; a river carries you down and over its falls.
--   water.float(part)     an unanchored part rides the waves (crates, barrels, buoys); returns a function that lets it go
--   Space leaps out, hold C or LeftControl (ButtonB) to dive.      water.look()   water.stop()
-- The sea is only a picture made of moving points, so the engine does not know it is water: this script is what makes it behave like water.
-- Take the engine's own water out of the sea first ("sea_water": false in the plan): it would hold you at its own level, not on the waves.
-- Swimming uses the engine's own Swimming state, so the character's own swim animations and swim sounds play, whatever avatar it wears.
local Run, Players, Input, Lighting = game:GetService("RunService"), game:GetService("Players"), game:GetService("UserInputService"), game:GetService("Lighting")
local State = Enum.HumanoidStateType
local OFF = { State.Freefall, State.FallingDown, State.GettingUp, State.Running, State.Landed, State.Jumping, State.Climbing, State.RunningNoPhysics }

return { start = function(o)
	local sea, me = o.sea, Players.LocalPlayer
	local swimming, wet, speed, leapt, was, joined = false, 0, nil, 0, nil, {}
	local floats, seen = {}, { swims = 0, splashes = 0 }
	local none = { depth = function() return -1e3 end }
	local function which(p) -- the water at this place: a lake or river if it holds the point, else the sea
		for _, b in o.bodies or {} do if b.inside(p) then return b end end
		return sea or none
	end

	local spot = Instance.new("Attachment")
	spot.Name = "SeerWater"
	spot.Parent = workspace.Terrain
	local function emitter(texture, set)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Enabled, e.Rate, e.LightInfluence = texture, false, 0, 1
		for k, v in set do e[k] = v end
		e.Parent = spot
		return e
	end
	local N, K = NumberSequence.new, NumberSequenceKeypoint.new
	local burst = emitter(o.puff, { Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(9, 24), SpreadAngle = Vector2.new(48, 48), Acceleration = Vector3.new(0, -46, 0), Drag = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-80, 80), Size = N({ K(0, 0.7, 0.4), K(1, 3.6, 1) }), Transparency = N({ K(0, 0.15), K(0.5, 0.45), K(1, 1) }) })
	local drops = emitter(o.puff, { Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(16, 34), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -70, 0), Size = N({ K(0, 0.5, 0.25), K(1, 0.15) }), Transparency = N({ K(0, 0.05), K(1, 0.5) }) })
	-- these two lie flat on the water: rings spreading from you, and the foam you leave behind
	local flat = Enum.ParticleOrientation.VelocityPerpendicular
	local rings = emitter(o.ring, { Orientation = flat, Lifetime = NumberRange.new(1.3, 1.9), Speed = NumberRange.new(0.05), Rotation = NumberRange.new(0, 360), Size = N({ K(0, 1.4), K(1, 12, 2) }), Transparency = N({ K(0, 0.35), K(0.6, 0.7), K(1, 1) }) })
	local trail = emitter(o.puff, { Orientation = flat, Lifetime = NumberRange.new(2.2, 3.6), Speed = NumberRange.new(0.05), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Size = N({ K(0, 1.4, 0.4), K(1, 6.5, 1.5) }), Transparency = N({ K(0, 0.3), K(0.5, 0.62), K(1, 1) }) })
	local under = Instance.new("ColorCorrectionEffect")
	under.Name, under.TintColor, under.Contrast, under.Saturation, under.Enabled = "SeerUnderwater", Color3.fromRGB(168, 226, 228), -0.06, 0, false
	under.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Name, blur.Size, blur.Enabled = "SeerUnderwaterBlur", 7, false
	blur.Parent = Lighting

	local motes
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local clear = air and { Density = air.Density, Color = air.Color, Decay = air.Decay, Haze = air.Haze }
	local function dive(on, murk) -- under water you see its colour, and not far
		if on == under.Enabled then return end
		if on then under.TintColor = if murk then murk:Lerp(Color3.new(1, 1, 1), 0.62) else Color3.fromRGB(168, 226, 228) end
		under.Enabled, blur.Enabled, motes.Enabled = on, on, on
		if not on then motes:Clear() end
		if air then for k, v in if on then { Density = 0.5, Color = murk or Color3.fromRGB(70, 160, 168), Decay = if murk then murk:Lerp(Color3.new(), 0.35) else Color3.fromRGB(36, 112, 130), Haze = 2.4 } else clear do air[k] = v end end
	end
	-- holds you at the height of the wave; a real constraint, so rocks and the sea bed still stop you
	local lift = Instance.new("LinearVelocity")
	lift.Name, lift.RelativeTo, lift.VelocityConstraintMode, lift.LineDirection, lift.Enabled = "SeerLift", Enum.ActuatorRelativeTo.World, Enum.VelocityConstraintMode.Line, Vector3.yAxis, false
	lift.Parent = workspace.Terrain

	-- drifting specks and slow bubbles around the camera, so the water has a body
	local box = Instance.new("Part")
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.Size = true, false, false, false, 1, Vector3.new(70, 34, 70)
	box.Name, box.Parent = "SeerMotes", workspace.CurrentCamera
	motes = Instance.new("ParticleEmitter")
	motes.Texture, motes.Shape, motes.ShapeStyle, motes.Rate, motes.Enabled, motes.LightInfluence = o.puff, Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, 70, false, 0.4
	motes.Lifetime, motes.Speed, motes.SpreadAngle, motes.Acceleration = NumberRange.new(4, 7), NumberRange.new(0.2, 0.9), Vector2.new(180, 180), Vector3.new(0, 0.12, 0)
	motes.Size, motes.Transparency, motes.Color = N({ K(0, 0.1, 0.06), K(1, 0.16, 0.08) }), N({ K(0, 1), K(0.2, 0.35), K(0.8, 0.45), K(1, 1) }), ColorSequence.new(Color3.fromRGB(206, 244, 236))
	motes.Parent = box

	local here = sea or none
	local function splash(at, power)
		seen.splashes += 1
		if here.poke then here.poke(at.X, at.Z, math.clamp(power / 45, 0.15, 0.7)) end -- in still water it runs to the shore
		spot.WorldPosition = at
		burst:Emit(math.clamp(power * 0.7, 4, 26) // 1)
		drops:Emit(math.clamp(power * 1.2, 6, 40) // 1)
		rings:Emit(2)
	end

	local function swim(human, on)
		if on == swimming then return end
		swimming = on
		lift.Enabled = on
		for _, s in OFF do human:SetStateEnabled(s, not on and s ~= State.FallingDown) end -- surf may shove you, it never knocks you flat
		if on then
			seen.swims += 1
			human:ChangeState(State.Swimming)
		else
			local body, left = human.RootPart, os.clock() - leapt < 0.3
			human:ChangeState(if left then State.Freefall else State.Running)
			if body and not left then -- set down gently on the sand, upright, instead of being shot out of the sea
				local v, look = body.AssemblyLinearVelocity, body.CFrame.LookVector * Vector3.new(1, 0, 1)
				body.AssemblyLinearVelocity = Vector3.new(v.X, math.min(v.Y, 2), v.Z)
				body.AssemblyAngularVelocity = Vector3.zero
				if look.Magnitude > 0.1 then body.CFrame = CFrame.lookAlong(body.Position, look) end
			end
		end
	end
	local function normal(speedTo, human)
		if speedTo then
			if not speed then speed = human.WalkSpeed end
			human.WalkSpeed = speed * speedTo
		elseif speed then
			human.WalkSpeed = speed
			speed = nil
		end
	end

	table.insert(joined, Input.JumpRequest:Connect(function()
		local body = me.Character and me.Character.PrimaryPart
		local human = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if swimming and body and human and os.clock() - leapt > 0.9 and wet < 1.6 then
			leapt = os.clock()
			swim(human, false)
			body.AssemblyLinearVelocity = Vector3.new(body.AssemblyLinearVelocity.X * 1.3, 44, body.AssemblyLinearVelocity.Z * 1.3)
			splash(body.Position, 26)
		end
	end))

	local rays = RaycastParams.new()
	rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	local stroke, ringAt, stepAt, last = 0, 0, 0, nil
	table.insert(joined, Run.PreSimulation:Connect(function(dt)
		local eye = workspace.CurrentCamera.CFrame.Position
		if motes.Enabled then box.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30) end
		local around = which(eye)
		dive(around.depth(eye.X, eye.Z) > 0 and eye.Y < around.height(eye.X, eye.Z) - 0.2, around.murk)

		for part, info in floats do
			if not part.Parent then floats[part] = nil continue end
			local p = part.Position
			local w = which(p)
			if w.depth(p.X, p.Z) <= 0 then continue end
			local top, up = w.height(p.X, p.Z), w.normal(p.X, p.Z)
			local deep = top + info.ride - p.Y
			if deep > -1.5 then
				local v, flow = part.AssemblyLinearVelocity, w.flow(p.X, p.Z)
				local k = math.min(1, dt * 3)
				part.AssemblyLinearVelocity = Vector3.new(v.X + (flow.X - v.X) * k, v.Y + (math.clamp(deep * 5, -14, 14) - v.Y) * math.min(1, dt * 7) + workspace.Gravity * dt, v.Z + (flow.Z - v.Z) * k)
				part.AssemblyAngularVelocity = part.AssemblyAngularVelocity * (1 - math.min(1, dt * 2)) + part.CFrame.UpVector:Cross(up) * dt * 16
			end
		end

		local character = me.Character
		local body, human = character and character.PrimaryPart, character and character:FindFirstChildOfClass("Humanoid")
		if not body or not human or human.Health <= 0 or body.Anchored or human.Sit then return end
		if character ~= last then last, swimming, speed, was = character, false, nil, nil rays.FilterDescendantsInstances = { character } lift.Attachment0 = body:FindFirstChildOfClass("Attachment") lift.MaxForce = body.AssemblyMass * 900 end
		local p, v = body.Position, body.AssemblyLinearVelocity
		here = which(p)
		local out = here.depth(p.X, p.Z)
		if out <= -5 then swim(human, false) normal(nil, human) wet = 0 was = nil return end -- on land
		local top = here.height(p.X, p.Z)
		local foot = p.Y - human.HipHeight - body.Size.Y / 2
		local inside = top - foot -- how much of the body is in the water
		wet = top - p.Y
		if was and was <= 0.2 and inside > 0.2 and v.Y < -10 then splash(Vector3.new(p.X, top, p.Z), -v.Y) end
		was = inside
		local ground = workspace:Raycast(p, Vector3.new(0, -14, 0), rays)
		local column = if ground then top - ground.Position.Y else 1e3
		local flow, stream = here.flow(p.X, p.Z), here.kind == "river"
		if p.Y > top + 3.4 then flow = Vector3.zero end

		if swimming then
			if column < 3.4 or wet < -3.4 then swim(human, false) end
		elseif column > 4.4 and wet > 0.2 and os.clock() - leapt > 0.55 then
			swim(human, true)
		end

		if swimming then
			if human:GetState() ~= State.Swimming then human:ChangeState(State.Swimming) end
			normal(0.95, human)
			local down = Input:IsKeyDown(Enum.KeyCode.C) or Input:IsKeyDown(Enum.KeyCode.LeftControl) or Input:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonB)
			local rise = if down then -13 else math.clamp((top - 0.75 - p.Y) * 5.5, -12, 13)
			lift.LineVelocity += (rise - lift.LineVelocity) * math.min(1, dt * 9)
			local want, k = human.MoveDirection * human.WalkSpeed + (if stream then flow * math.clamp(1 - (wet - 1) / 12, 0.4, 1) else Vector3.zero), math.min(1, dt * 2.6) -- water slows you: a short glide after each stroke, never an endless one
			body.AssemblyLinearVelocity = Vector3.new(v.X + (want.X - v.X) * k, v.Y, v.Z + (want.Z - v.Z) * k)
			-- the swell carries you: less when you dive under it
			if not stream then body.CFrame += flow * dt * math.clamp(1 - (wet - 1) / 9, 0.1, 1) end
		elseif inside > 0.5 then -- wading: heavier with every step deeper, and the surf shoves your legs
			local share = math.clamp(inside / 4.4, 0, 1)
			normal(1 - 0.5 * share, human)
			body.CFrame += flow * dt * share * 0.7
		else
			normal(nil, human)
		end

		if inside > 0.4 and wet < 2.5 then
			local pace = Vector3.new(v.X, 0, v.Z).Magnitude
			local now = os.clock()
			spot.WorldPosition = Vector3.new(p.X, top + 0.15, p.Z)
			if now > ringAt then ringAt = now + (if pace > 3 then 0.34 else 1.1) rings:Emit(1) if here.poke then here.poke(p.X, p.Z, if pace > 3 then 0.16 else 0.05) end end
			if pace > 3 then
				stroke += dt * pace
				if stroke > 2.2 then
					stroke = 0
					trail:Emit(1)
				end
				if not swimming and now > stepAt then stepAt = now + 5 / pace burst:Emit(3) end -- a kick of water for each step
			end
		end
	end))

	return {
		float = function(part, ride)
			floats[part] = { ride = ride or part.Size.Y * 0.12 }
			return function() floats[part] = nil end
		end,
		top = function(p) -- how high water stands over this point, or nil on dry land
			local w = which(p)
			local d = w.depth(p.X, p.Z)
			return if d > -5 and w ~= none then w.height(p.X, p.Z) else nil
		end,
		look = function() return { swimming = swimming, wet = wet, seen = seen, water = here.kind or (if here == none then "none" else "sea") } end,
		stop = function()
			for _, c in joined do c:Disconnect() end
			local human = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if human then swim(human, false) normal(nil, human) human:SetStateEnabled(State.FallingDown, true) end
			dive(false)
			lift:Destroy() box:Destroy() spot:Destroy() under:Destroy() blur:Destroy()
		end,
	}
end }
