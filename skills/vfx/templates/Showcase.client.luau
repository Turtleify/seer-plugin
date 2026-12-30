-- Seer effect showcase. 1 explosion, 2 arcane charge, 3 slash combo, 4 slow motion.
-- A LocalScript for StarterPlayerScripts. Set its "Textures" attribute to the folder that
-- `vfxtex.py preview` prints (works on this computer only), or change tex() to uploaded ids.
-- Textures: BlastA, BlastB, Vortex, Slash from render_fx.py, the rest from layer_textures.py.
-- Set workspace attribute "SeerHold" to a time in seconds to freeze an effect there for a capture.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BASE = script:GetAttribute("Textures")
local SPOT = Vector3.new(0, 0, -45)
local SLOW = 0.2
local rng = Random.new()

local function tex(name) return BASE .. name .. ".png" end
do
	local images = {}
	for _, name in { "BlastA", "BlastB", "Vortex", "Slash", "Glow", "Flash", "Spark", "Ring", "Dust", "Scorch", "Sigil" } do
		local d = Instance.new("Decal")
		d.Texture = tex(name)
		table.insert(images, d)
	end
	task.spawn(function() ContentProvider:PreloadAsync(images) end)
end

-- One clock drives everything, so slow motion slows particles, lights and camera together.
local speed, now = 1, 0
local jobs, live = {}, {}
local run = 0

local function setSpeed(s)
	speed = s
	for e, own in live do e.TimeScale = math.clamp(s * own, 0, 1) end
end

local function at(delay, fn) table.insert(jobs, { start = now + delay, fn = fn }) end
local function anim(delay, dur, fn) table.insert(jobs, { start = now + delay, dur = dur, fn = fn }) end

RunService.RenderStepped:Connect(function(dt)
	now += dt * speed
	local hold = workspace:GetAttribute("SeerHold")
	if hold and run > 0 and now - run >= hold and speed > 0 then setSpeed(0) end
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		if now >= j.start then
			if j.dur then
				local t = math.min((now - j.start) / j.dur, 1)
				j.fn(t)
				if t >= 1 then table.remove(jobs, i) end
			else
				table.remove(jobs, i)
				j.fn()
			end
		end
	end
end)

-- Small builders ---------------------------------------------------------
local function hex(s) return Color3.fromHex(s) end
local function ns(...)
	local k = {}
	for _, p in { ... } do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end
	return NumberSequence.new(k)
end
local function cs(...)
	local k = {}
	for _, p in { ... } do table.insert(k, ColorSequenceKeypoint.new(p[1], hex(p[2]))) end
	return ColorSequence.new(k)
end
local function range(a, b) return NumberRange.new(a, b or a) end

local holder = Instance.new("Folder")
holder.Name = "SeerEffects"
holder.Parent = workspace

local function anchor(cf, size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size or Vector3.one
	p.CFrame = cf
	p.Parent = holder
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.LightInfluence = 0
	e.Speed = range(0)
	local own = props.Own or 1
	for k, v in props do
		if k ~= "Own" and k ~= "Count" then (e :: any)[k] = v end
	end
	e.TimeScale = math.clamp(speed * own, 0, 1)
	e.Parent = parent
	live[e] = own
	e.Destroying:Once(function() live[e] = nil end)
	return e
end
local function burst(parent, props) emitter(parent, props):Emit(props.Count or 1) end

local function sheet(name)
	return {
		Texture = tex(name),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
	}
end
local function with(base, extra)
	local t = table.clone(base)
	for k, v in extra do t[k] = v end
	return t
end

local function light(pos, colour, brightness, reach, delay, dur, curve)
	local p = anchor(CFrame.new(pos))
	local l = Instance.new("PointLight")
	l.Color, l.Shadows, l.Brightness, l.Range = hex(colour), true, 0, reach
	l.Parent = p
	anim(delay, dur, function(t)
		l.Brightness = brightness * curve(t)
		if t >= 1 then p:Destroy() end
	end)
end
local function die(t) return (1 - t) ^ 2 end

-- Camera and screen ------------------------------------------------------
local function post(class, props)
	local e = Instance.new(class)
	for k, v in props do e[k] = v end
	e.Name = "Seer" .. class
	e.Parent = Lighting
	return e
end
local grade = post("ColorCorrectionEffect", {})
local blur = post("BlurEffect", { Size = 0 })

local shake, lastOffset = 0, CFrame.identity
RunService:BindToRenderStep("SeerUnshake", Enum.RenderPriority.Camera.Value - 1, function()
	workspace.CurrentCamera.CFrame *= lastOffset:Inverse()
	lastOffset = CFrame.identity
end)
RunService:BindToRenderStep("SeerShake", Enum.RenderPriority.Camera.Value + 1, function()
	if shake <= 0.01 then return end
	local n = now * 22
	lastOffset = CFrame.Angles(math.rad(math.noise(n, 1) * shake), math.rad(math.noise(n, 2) * shake), math.rad(math.noise(n, 3) * shake))
	workspace.CurrentCamera.CFrame *= lastOffset
end)
local function punch(delay, power, dur) anim(delay, dur, function(t) shake = power * die(t) end) end
local function fov(delay, dur, from, to)
	anim(delay, dur, function(t)
		workspace.CurrentCamera.FieldOfView = from + (to - from) * (1 - (1 - t) ^ 3)
	end)
end
local function dim(delay, dur, amount, tint)
	anim(delay, dur, function(t)
		grade.Brightness = -amount * t
		grade.TintColor = Color3.new(1, 1, 1):Lerp(hex(tint), t)
	end)
end
local function impact(delay)
	-- One dark high-contrast frame, one bright one, then ease home.
	at(delay, function() grade.Contrast, grade.Saturation, grade.Brightness = 1.6, -0.9, -0.1 end)
	at(delay + 0.045, function() grade.Contrast, grade.Saturation, grade.Brightness = 0.6, -0.3, 0.22 end)
	anim(delay + 0.09, 0.45, function(t)
		grade.Contrast, grade.Saturation, grade.Brightness = 0.35 * die(t), 0.15 * die(t), 0.1 * die(t)
		grade.TintColor = Color3.new(1, 1, 1)
	end)
	anim(delay, 0.35, function(t) blur.Size = 10 * die(t) end)
end

local function rocks(pos, count, power, colour)
	for i = 1, count do
		local r = Instance.new("Part")
		local s = rng:NextNumber(0.5, 1.9)
		r.Size = Vector3.new(s, s * rng:NextNumber(0.5, 0.9), s * rng:NextNumber(0.6, 1.2))
		r.Material, r.Color = Enum.Material.Slate, Color3.fromRGB(52, 50, 54)
		r.CanTouch, r.CanQuery = false, false
		local a = rng:NextNumber(0, 2 * math.pi)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		r.CFrame = CFrame.new(pos + out * 3 + Vector3.yAxis * 2) * CFrame.Angles(a, a * 2, a * 3)
		r.Parent = holder
		r.AssemblyLinearVelocity = out * rng:NextNumber(0.4, 1) * power + Vector3.yAxis * rng:NextNumber(0.6, 1.3) * power
		r.AssemblyAngularVelocity = rng:NextUnitVector() * 14
		if i % 3 == 0 then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.yAxis * s * 0.4, Vector3.yAxis * -s * 0.4
			a0.Parent, a1.Parent = r, r
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color, tr.LightEmission, tr.LightInfluence, tr.Brightness = colour, 1, 0, 4
			tr.Transparency, tr.WidthScale = ns({ 0, 0.1 }, { 1, 1 }), ns({ 0, 1 }, { 1, 0 })
			tr.Lifetime = 0.45
			tr.Parent = r
		end
		Debris:AddItem(r, rng:NextNumber(4, 6))
	end
end

-- Shared layers
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local function ground(parent, name, size, life, colour, extra)
	burst(parent, with({
		Texture = tex(name), Orientation = FLAT, Speed = range(0.001), Lifetime = range(life),
		Size = size, Color = colour, Rotation = range(0, 360),
	}, extra or {}))
end
local function sparks(parent, count, colour, fast, extra)
	burst(parent, with({
		Texture = tex("Spark"), Count = count, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = range(-90), Lifetime = range(0.25, 0.95), Speed = range(fast * 0.35, fast), Drag = 5,
		SpreadAngle = Vector2.new(75, 75), Acceleration = Vector3.new(0, -38, 0), Color = colour,
		Brightness = 9, LightEmission = 1, ZOffset = 2,
		Size = ns({ 0, 2.6, 1.4 }, { 0.5, 1.5, 0.7 }, { 1, 0 }), Transparency = ns({ 0, 0 }, { 0.7, 0.1 }, { 1, 1 }),
	}, extra or {}))
end

local effects = {}

-- 1. Explosion ------------------------------------------------------------
function effects.explosion()
	local hit = 0.55
	local core = anchor(CFrame.new(SPOT + Vector3.new(0, 7, 0)))
	local floor = anchor(CFrame.new(SPOT + Vector3.new(0, 0.15, 0)))
	local c, f = Instance.new("Attachment"), Instance.new("Attachment")
	c.Parent, f.Parent = core, floor

	-- Build-up: the world dims while light is dragged into one point.
	dim(0, hit, 0.12, "#c8d0ff")
	fov(0, hit, 70, 64)
	local shell = anchor(core.CFrame, Vector3.one * 26)
	burst(shell, {
		Texture = tex("Spark"), Count = 46, Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(22, 30),
		Lifetime = range(0.3, 0.5), Size = ns({ 0, 0 }, { 0.4, 1.8 }, { 1, 0.4 }), Brightness = 6, LightEmission = 1,
		Color = cs({ 0, "#ff5a10" }, { 1, "#ffe2a0" }),
	})
	burst(c, {
		Texture = tex("Glow"), Lifetime = range(hit), Brightness = 5, LightEmission = 1, ZOffset = 1,
		Color = cs({ 0, "#ff6a18" }, { 1, "#ffd890" }),
		Size = ns({ 0, 0 }, { 0.6, 5 }, { 0.85, 7 }, { 1, 0.5 }), Transparency = ns({ 0, 0.8 }, { 0.7, 0.2 }, { 1, 0 }),
	})
	light(core.Position, "#ff7a20", 3, 30, 0, hit, function(t) return t * t end)

	at(hit, function()
		-- The flash is the biggest thing on screen, and gone in a tenth of a second.
		burst(c, { Texture = tex("Flash"), Lifetime = range(0.13), Brightness = 5, LightEmission = 1, ZOffset = 9,
			Color = cs({ 0, "#fff4d8" }, { 1, "#ff8a28" }), Rotation = range(0, 360),
			Size = ns({ 0, 22 }, { 0.35, 54 }, { 1, 26 }), Transparency = ns({ 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 }) })
		burst(c, { Texture = tex("Glow"), Lifetime = range(0.5), Brightness = 2.2, LightEmission = 1, ZOffset = -3,
			Color = cs({ 0, "#ffb050" }, { 1, "#d02800" }), Size = ns({ 0, 40 }, { 1, 78 }),
			Transparency = ns({ 0, 0.35 }, { 1, 1 }) })
		light(core.Position + Vector3.new(0, 1, 3), "#ffb060", 11, 60, 0, 0.35, die)
		light(core.Position, "#ff5a18", 5, 46, 0.1, 1.3, die)
		impact(0)
		punch(0, 5.5, 1.1)
		fov(0, 0.09, 64, 82)
		fov(0.09, 0.8, 82, 70)
		rocks(SPOT, 18, 46, cs({ 0, "#ffd890" }, { 1, "#ff3a08" }))
		sparks(c, 70, cs({ 0, "#fff0c0" }, { 0.3, "#ffa030" }, { 1, "#d02000" }), 130)
		ground(f, "Ring", ns({ 0, 8 }, { 0.4, 60 }, { 1, 92 }), 0.42, cs({ 0, "#ffe0a8" }, { 1, "#ff5a18" }),
			{ Brightness = 2, LightEmission = 1, Transparency = ns({ 0, 0.2 }, { 0.4, 0.55 }, { 1, 1 }) })
		ground(f, "Scorch", ns({ 0, 30 }, { 1, 34 }), 6, cs({ 0, "#000000" }, { 1, "#000000" }),
			{ Transparency = ns({ 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 }) })
		ground(f, "Scorch", ns({ 0, 20 }, { 1, 20 }), 2.2, cs({ 0, "#ffb050" }, { 0.4, "#ff3a08" }, { 1, "#500800" }),
			{ Brightness = 4, LightEmission = 1, ZOffset = 0.2, Transparency = ns({ 0, 0.1 }, { 0.5, 0.5 }, { 1, 1 }) })
	end)
	at(hit + 0.03, function()
		-- The body: simulated fireballs, uneven on purpose, over a dark backing.
		burst(c, { Texture = tex("Dust"), Count = 3, Lifetime = range(0.9, 1.2), LightEmission = 0, ZOffset = -4,
			Color = cs({ 0, "#140a08" }, { 1, "#1c1a1c" }), Rotation = range(0, 360), RotSpeed = range(-20, 20),
			Size = ns({ 0, 26 }, { 0.3, 44, 6 }, { 1, 58, 6 }), Transparency = ns({ 0, 0.25 }, { 0.5, 0.45 }, { 1, 1 }) })
		for i, spec in { { "BlastA", 0, 3, 0, 46, 1.8 }, { "BlastB", -10, 1, 2, 34, 1.5 }, { "BlastB", 11, 2, 1, 36, 1.6 }, { "BlastA", -3, 12, -2, 34, 1.9 }, { "BlastB", 6, 9, 3, 28, 1.7 }, { "BlastA", 1, 0, 6, 26, 1.4 } } do
			at((i - 1) * 0.045, function()
				local a = Instance.new("Attachment")
				a.Position = Vector3.new(spec[2], spec[3], spec[4])
				a.Parent = core
				burst(a, with(sheet(spec[1]), { Lifetime = range(spec[6]), Brightness = 1.25, LightEmission = 0, ZOffset = 0.5 * i - 2,
					Color = cs({ 0, "#ffffff" }, { 0.4, "#ffffff" }, { 0.65, "#6a6470" }, { 1, "#3c3a48" }),
					Rotation = range(-25, 25), RotSpeed = range(-9, 9), Acceleration = Vector3.new(0, 5, 0),
					Size = ns({ 0, spec[5] * 0.8 }, { 0.12, spec[5] }, { 1, spec[5] * 1.3 }) }))
			end)
		end
		-- Dust pushed along the ground.
		local disc = anchor(floor.CFrame * CFrame.new(0, 1.5, 0), Vector3.new(10, 1, 10))
		burst(disc, { Texture = tex("Dust"), Count = 34, Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Lifetime = range(1, 2), Speed = range(35, 62), Drag = 4,
			SpreadAngle = Vector2.new(4, 4), LightInfluence = 0.8, Color = cs({ 0, "#b08468" }, { 0.25, "#6c6468" }, { 1, "#4c4a54" }),
			Rotation = range(0, 360), RotSpeed = range(-40, 40), Own = 0.85,
			Size = ns({ 0, 3 }, { 0.3, 9, 2 }, { 1, 15, 3 }), Transparency = ns({ 0, 0.45 }, { 0.3, 0.6 }, { 1, 1 }) })
	end)
	at(hit + 0.15, function()
		burst(c, { Texture = tex("Glow"), Count = 80, Lifetime = range(1.2, 3.2), Speed = range(8, 46), Drag = 2.2,
			SpreadAngle = Vector2.new(110, 110), Acceleration = Vector3.new(1.5, 4, 0), Brightness = 9, LightEmission = 1, ZOffset = 4,
			Color = cs({ 0, "#ffd080" }, { 0.5, "#ff5a10" }, { 1, "#a01000" }),
			Size = ns({ 0, 0.6, 0.45 }, { 0.7, 0.4, 0.25 }, { 1, 0 }) })
	end)
	at(8, function() core:Destroy() floor:Destroy() shell:Destroy() end)
end

-- 2. Arcane charge ---------------------------------------------------------
function effects.arcane()
	local hit = 2.05
	local core = anchor(CFrame.new(SPOT + Vector3.new(0, 9, 0)))
	local floor = anchor(CFrame.new(SPOT + Vector3.new(0, 0.15, 0)))
	local c, f = Instance.new("Attachment"), Instance.new("Attachment")
	c.Parent, f.Parent = core, floor
	local blue = cs({ 0, "#5a9cff" }, { 1, "#2a50ff" })

	dim(0, 1.7, 0.16, "#a8b4ff")
	fov(0, 1.85, 70, 60)
	anim(0.3, hit - 0.3, function(t) shake = 0.7 * t * t end)
	light(core.Position + Vector3.new(0, 0, 4), "#4a86ff", 9, 48, 0, hit - 0.12, function(t) return t * t end)

	for i, s in { { 34, 26, 1 }, { 22, -48, 2 } } do
		at((i - 1) * 0.2, function()
			ground(f, "Sigil", ns({ 0, 0 }, { 0.12, s[1] }, { 0.93, s[1] }, { 1, 0 }), hit - 0.05 - (i - 1) * 0.2, blue,
				{ Brightness = 5, LightEmission = 1, RotSpeed = range(s[2]), ZOffset = 0.1 * i,
					Transparency = ns({ 0, 1 }, { 0.12, 0.1 }, { 1, 0 }) })
		end)
	end
	burst(c, { Texture = tex("Dust"), Count = 2, Lifetime = range(hit), ZOffset = -4, Color = cs({ 0, "#02030c" }, { 1, "#02030c" }),
		Rotation = range(0, 360), RotSpeed = range(30), Size = ns({ 0, 10 }, { 0.6, 32 }, { 0.92, 26 }, { 1, 2 }),
		Transparency = ns({ 0, 1 }, { 0.4, 0.3 }, { 1, 0.1 }) })
	for i, s in { { 0, 24, 1.15 }, { 0.5, 30, 1.2 }, { 1.0, 22, 0.95 } } do
		at(s[1], function()
			burst(c, with(sheet("Vortex"), { Lifetime = range(s[3]), Brightness = 3.2, LightEmission = 1, ZOffset = i,
				Rotation = range(i * 70 - 120), RotSpeed = range(60), Size = ns({ 0, s[2] * 1.25 }, { 0.7, s[2] }, { 1, s[2] * 0.4 }) }))
		end)
	end
	local shell = anchor(core.CFrame, Vector3.one * 34)
	local pull = emitter(shell, { Texture = tex("Spark"), Rate = 75, Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(24, 34), Lifetime = range(0.4, 0.5),
		Size = ns({ 0, 0 }, { 0.5, 2 }, { 1, 0.3 }), Brightness = 7, LightEmission = 1, Color = cs({ 0, "#3a60ff" }, { 1, "#d8f0ff" }) })
	pull.Enabled = true
	at(1.5, function() pull.Enabled = false end)
	-- The orb, squeezed to nothing just before the hit.
	burst(c, { Texture = tex("Glow"), Lifetime = range(hit - 0.08), Brightness = 7, LightEmission = 1, ZOffset = 5,
		Color = cs({ 0, "#4a78ff" }, { 1, "#e8f6ff" }), Size = ns({ 0, 0 }, { 0.8, 9 }, { 0.92, 11 }, { 1, 0 }) })

	at(hit, function()
		burst(c, { Texture = tex("Flash"), Lifetime = range(0.16), Brightness = 4, LightEmission = 1, ZOffset = 10,
			Color = cs({ 0, "#eaf6ff" }, { 1, "#3a6cff" }), Rotation = range(0, 360),
			Size = ns({ 0, 20 }, { 0.35, 58 }, { 1, 30 }), Transparency = ns({ 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 }) })
		-- A column of light, so it reads from any distance.
		burst(f, { Texture = tex("Spark"), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = range(0.55),
			Brightness = 3, LightEmission = 1, ZOffset = 3, Color = cs({ 0, "#e0f2ff" }, { 0.3, "#4a86ff" }, { 1, "#3018c0" }),
			Squash = ns({ 0, 0.2 }, { 1, 2 }), Size = ns({ 0, 60 }, { 0.2, 120 }, { 1, 130 }), Transparency = ns({ 0, 0 }, { 0.5, 0.2 }, { 1, 1 }) })
		burst(c, with(sheet("Vortex"), { Lifetime = range(0.9), Brightness = 1.5, LightEmission = 1, ZOffset = 2, RotSpeed = range(160),
			Size = ns({ 0, 14 }, { 0.3, 56 }, { 1, 74 }) }))
		light(core.Position + Vector3.new(0, 0, 4), "#8ab8ff", 12, 60, 0, 0.4, die)
		light(core.Position, "#5040ff", 5, 48, 0.1, 1.4, die)
		impact(0)
		punch(0, 5, 1.1)
		fov(0, 0.09, 60, 84)
		fov(0.09, 0.8, 84, 70)
		sparks(c, 90, cs({ 0, "#f0faff" }, { 0.35, "#5a9cff" }, { 1, "#3a18d0" }), 140, { SpreadAngle = Vector2.new(180, 180) })
		rocks(SPOT, 12, 40, cs({ 0, "#c8e4ff" }, { 1, "#3a40ff" }))
		for i, s in { { 100, 0.45 }, { 58, 0.7 } } do
			ground(f, "Ring", ns({ 0, 6 }, { 0.4, s[1] * 0.65 }, { 1, s[1] }), s[2], cs({ 0, "#e0f4ff" }, { 1, "#3a50ff" }),
				{ Brightness = 1.8, LightEmission = 1, ZOffset = i * 0.1, Transparency = ns({ 0, 0.2 }, { 0.4, 0.55 }, { 1, 1 }) })
		end
		ground(f, "Sigil", ns({ 0, 30 }, { 1, 38 }), 2.4, cs({ 0, "#a8d0ff" }, { 0.3, "#3a5cff" }, { 1, "#180870" }),
			{ Brightness = 5, LightEmission = 1, ZOffset = 0.3, Transparency = ns({ 0, 0 }, { 0.5, 0.45 }, { 1, 1 }) })
		burst(c, { Texture = tex("Glow"), Count = 70, Lifetime = range(1.2, 2.8), Speed = range(8, 50), Drag = 2.4,
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 3, 0), Brightness = 9, LightEmission = 1, ZOffset = 3,
			Color = cs({ 0, "#d8f0ff" }, { 0.5, "#4a78ff" }, { 1, "#4010b0" }), Size = ns({ 0, 1, 0.5 }, { 0.7, 0.6, 0.3 }, { 1, 0 }) })
	end)
	at(8, function() core:Destroy() floor:Destroy() shell:Destroy() end)
end

-- 3. Slash combo ------------------------------------------------------------
local function cut(tilt, size, big)
	local cf = CFrame.new(SPOT + Vector3.new(0, if big then 6 else 11, 4)) * CFrame.Angles(math.rad(if big then 5 else 24), math.rad(180), math.rad(tilt))
	local p = anchor(cf)
	local c = Instance.new("Attachment")
	c.Parent = p
	local life = if big then 0.62 else 0.42
	-- A wide coloured body, then a smaller hot copy inside its leading edge.
	for i, s in { { 1, 1, "#c890ff", 1.7, 0 }, { 0.95, 1, "#ffe8ff", 2.4, 0.6 } } do
		burst(c, with(sheet("Slash"), { Orientation = FLAT, Speed = range(0.001), Lifetime = range(life), Rotation = range(0),
			Color = cs({ 0, s[3] }, { 1, s[3] }), LightEmission = s[2], Brightness = s[4], ZOffset = i * 0.4,
			Size = ns({ 0, size * s[1] * 0.92 }, { 0.3, size * s[1] }, { 1, size * s[1] * 1.12 }),
			Transparency = ns({ 0, s[5] }, { 1, s[5] }) }))
	end
	sparks(c, if big then 60 else 22, cs({ 0, "#ffffff" }, { 0.35, "#d080ff" }, { 1, "#5a10d0" }), if big then 130 else 85, { SpreadAngle = Vector2.new(180, 180) })
	burst(c, { Texture = tex("Flash"), Lifetime = range(0.09), Brightness = 3.5, LightEmission = 1, ZOffset = 5, Rotation = range(0, 360),
		Color = cs({ 0, "#fff4ff" }, { 1, "#a040ff" }), Size = ns({ 0, size * 0.3 }, { 0.4, size * 0.6 }, { 1, 0 }) })
	light(p.Position, "#b060ff", if big then 9 else 5, 48, 0, if big then 0.5 else 0.22, die)
	at(3, function() p:Destroy() end)
end

function effects.slash()
	fov(0, 0.25, 70, 66)
	dim(0, 0.6, 0.08, "#e0c8ff")
	at(0.12, function() cut(38, 30) punch(0, 1.4, 0.2) end)
	at(0.36, function() cut(-40, 32) punch(0, 1.6, 0.2) end)
	at(0.85, function()
		cut(0, 48, true)
		impact(0)
		punch(0, 4, 0.7)
		fov(0, 0.08, 66, 80)
		fov(0.08, 0.6, 80, 70)
		rocks(SPOT, 7, 30, cs({ 0, "#ecc8ff" }, { 1, "#7018ff" }))
		local floor = anchor(CFrame.new(SPOT + Vector3.new(0, 0.15, 0)))
		local f = Instance.new("Attachment")
		f.Parent = floor
		ground(f, "Ring", ns({ 0, 8 }, { 0.4, 44 }, { 1, 66 }), 0.4, cs({ 0, "#f4dcff" }, { 1, "#8030ff" }),
			{ Brightness = 1.6, LightEmission = 1, Transparency = ns({ 0, 0.3 }, { 0.4, 0.6 }, { 1, 1 }) })
		at(3, function() floor:Destroy() end)
	end)
end

-- Playing and controls ------------------------------------------------------
local wanted = 1
local function play(name)
	table.clear(jobs)
	holder:ClearAllChildren()
	shake, blur.Size = 0, 0
	grade.Brightness, grade.Contrast, grade.Saturation, grade.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	workspace.CurrentCamera.FieldOfView = 70
	setSpeed(wanted)
	run = now
	effects[name]()
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "SeerControls", false
local bar = Instance.new("Frame")
bar.AnchorPoint, bar.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -18)
bar.AutomaticSize, bar.BackgroundTransparency = Enum.AutomaticSize.XY, 1
bar.Parent = gui
local layout = Instance.new("UIListLayout")
layout.FillDirection, layout.Padding, layout.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 10), Enum.SortOrder.LayoutOrder
layout.Parent = bar

local context = Instance.new("InputContext")
context.Name = "SeerShowcase"
local function control(order, key, label, colour, fn)
	local b = Instance.new("TextButton")
	b.LayoutOrder, b.Size = order, UDim2.fromOffset(168, 48)
	b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(18, 20, 30), 0.15
	b.Font, b.TextSize, b.TextColor3 = Enum.Font.GothamBold, 18, hex(colour)
	b.Text = `{order}  {label}`
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode, line.Color, line.Thickness, line.Transparency = Enum.ApplyStrokeMode.Border, hex(colour), 1.5, 0.4
	line.Parent = b
	b.Parent = bar
	b.Activated:Connect(function() fn(b) end)
	local action = Instance.new("InputAction")
	action.Name = label
	local bind = Instance.new("InputBinding")
	bind.KeyCode = key
	bind.Parent = action
	action.Parent = context
	action.Pressed:Connect(function() fn(b) end)
end
control(1, Enum.KeyCode.One, "Explosion", "#ffa850", function() play("explosion") end)
control(2, Enum.KeyCode.Two, "Arcane", "#7ab4ff", function() play("arcane") end)
control(3, Enum.KeyCode.Three, "Slash", "#cc90ff", function() play("slash") end)
control(4, Enum.KeyCode.Four, "Slow-mo: off", "#d8dce8", function(b)
	wanted = if wanted == 1 then SLOW else 1
	b.Text = if wanted == 1 then "4  Slow-mo: off" else "4  Slow-mo: on"
	setSpeed(wanted)
end)
context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
print("Seer showcase ready")
