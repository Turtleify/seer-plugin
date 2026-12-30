-- Seer effect showcase. 1 explosion, 2 arcane charge, 3 slash combo, 4 slow motion.
-- A LocalScript for StarterPlayerScripts. Set its "Textures" attribute to the folder that
-- `vfxtex.py preview` prints (works on this computer only), or change tex() to uploaded ids.
-- Textures: FireA/B, SmokeA/B (firepuff, smokepuff) and Slash from render_fx.py, the rest from
-- layer_textures.py. Big shapes are real meshes; only fire, smoke and sparks are sprites.
-- Set workspace attribute "SeerHold" to a time in seconds to freeze an effect there for a capture.
local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local GeometryService = game:GetService("GeometryService")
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
	for _, name in { "FireA", "FireB", "SmokeA", "SmokeB", "Slash", "Glow", "Flash", "Spark", "Ring", "Dust", "Scorch", "Sigil" } do
		local d = Instance.new("Decal")
		d.Texture = tex(name)
		table.insert(images, d)
	end
	task.spawn(function() ContentProvider:PreloadAsync(images) end)
end

-- One clock drives everything, so slow motion slows particles, lights and camera together.
local speed, now = 1, 0
local jobs, live, sims = {}, {}, {}
local run = 0
local held -- the speed to go back to when SeerHold is cleared

local function setSpeed(s)
	speed = s
	for e, own in live do e.TimeScale = math.clamp(s * own, 0, 1) end
end

local function at(delay, fn) table.insert(jobs, { start = now + delay, fn = fn }) end
local function anim(delay, dur, fn) table.insert(jobs, { start = now + delay, dur = dur, fn = fn }) end

RunService.RenderStepped:Connect(function(dt)
	now += dt * speed
	local hold = workspace:GetAttribute("SeerHold")
	if hold and run > 0 and now - run >= hold and speed > 0 then
		held = speed
		setSpeed(0)
	elseif held and not hold then
		setSpeed(held)
	end
	if speed > 0 then held = nil end
	for i = #sims, 1, -1 do
		if sims[i](dt * speed) then table.remove(sims, i) end
	end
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

-- Real 3D shapes, built once at load ----------------------------------------
-- faces is a list of { a, b, c } points; every face owns its corners, so rocks stay faceted.
local function meshFrom(faces, smooth)
	local em = AssetService:CreateEditableMesh()
	local seen = {}
	local function vertex(v)
		local key = smooth and `{math.round(v.X * 1e4)},{math.round(v.Y * 1e4)},{math.round(v.Z * 1e4)}`
		if key and seen[key] then return seen[key] end
		local id = em:AddVertex(v)
		if key then seen[key] = id end
		return id
	end
	for _, f in faces do
		if (f[2] - f[1]):Cross(f[3] - f[1]).Magnitude > 1e-7 then
			em:AddTriangle(vertex(f[1]), vertex(f[2]), vertex(f[3]))
		end
	end
	-- Bake to fixed content and free the editable copy: only a few fit in memory at once.
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	em:Destroy()
	assert(result == Enum.CreateContentResult.Success, `mesh content failed: {result}`)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	-- Roblox centres a mesh on its bounding box; remember where the shape's own origin was.
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, f in faces do
		for _, v in f do lo, hi = lo:Min(v), hi:Max(v) end
	end
	part:SetAttribute("Center", (lo + hi) / 2)
	return part
end

local function surface(columns, rows, point)
	local faces = {}
	for i = 0, columns - 1 do
		for j = 0, rows - 1 do
			local a, b = point(i / columns, j / rows), point((i + 1) / columns, j / rows)
			local c, d = point((i + 1) / columns, (j + 1) / rows), point(i / columns, (j + 1) / rows)
			table.insert(faces, { a, b, c })
			table.insert(faces, { a, c, d })
		end
	end
	return faces
end

-- A rock: a ball pushed out of shape, then sliced flat by random planes, as if it had split.
local function rockFaces(seed)
	local g = Random.new(seed)
	local planes = {}
	for i = 1, g:NextInteger(7, 11) do planes[i] = { g:NextUnitVector(), g:NextNumber(0.42, 0.8) } end
	local stretch = Vector3.new(1, g:NextNumber(0.45, 0.95), g:NextNumber(0.6, 1.25))
	return surface(11, 7, function(u, v)
		u = u % 1
		local a, b = u * 2 * math.pi, v * math.pi
		local d = Vector3.new(math.cos(a) * math.sin(b), math.cos(b), math.sin(a) * math.sin(b))
		if v == 0 or v == 1 then d = Vector3.yAxis * (1 - 2 * v) end
		local q = d * (0.9 + 0.55 * math.noise(d.X * 1.7 + seed * 7.3, d.Y * 1.7, d.Z * 1.7))
		for _, pl in planes do
			local over = q:Dot(pl[1]) - pl[2]
			if over > 0 then q -= pl[1] * over end
		end
		return q * stretch
	end)
end

local shapes, rockShapes = {}, {}
task.spawn(function()
	-- A crescent with a real cross-section: thick spine, thin cutting edge.
	-- Edge is the same thing drawn thin, for a wave that grows large.
	for name, wide in { Blade = 0.13, Edge = 0.035 } do
		shapes[name] = meshFrom(surface(56, 10, function(u, v)
			local a = math.rad(190) * (u - 0.5)
			local fat = math.sin(math.pi * u) ^ 0.8
			local b = v * 2 * math.pi
			local r = 1 - wide * fat + wide * fat * math.cos(b)
			return Vector3.new(math.sin(a) * r, wide * 0.23 * fat * math.sin(b), -math.cos(a) * r)
		end), true)
	end
	-- Ribbons of energy: lens-shaped strips that spiral inward, twist, and taper to points.
	for i = 1, 3 do
		for _, layer in { { "Ribbon", 1 }, { "Core", 0.34 } } do
			shapes[layer[1] .. i] = meshFrom(surface(80, 8, function(u, v)
				local a = u * math.rad(200 + 50 * i)
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local radius = 1 - (0.12 + 0.13 * i) * u
				local fat = math.sin(math.pi * u ^ 0.7) ^ 1.2 * (0.055 + 0.018 * math.sin(a * 2 + i)) * layer[2]
				local twist, b = a * 0.8 + i, v * 2 * math.pi
				local wide = out * math.sin(twist) + Vector3.yAxis * math.cos(twist)
				local thin = out * math.cos(twist) - Vector3.yAxis * math.sin(twist)
				return out * radius + Vector3.yAxis * 0.16 * math.sin(a * 1.5 + i) + wide * fat * math.cos(b) + thin * fat * 0.3 * math.sin(b)
			end), true)
		end
	end
	-- Gashes, 1 long and 1 wide, for cuts left in the world: ragged edges, pointed ends.
	for i = 1, 3 do
		shapes["Gash" .. i] = meshFrom(surface(80, 4, function(u, v)
			local side = 1 - v * 2
			local edge = if side > 0 then 2.3 else 8.7
			local jag = 0.55 + 0.7 * math.abs(math.noise(u * 9, i * 3.7, edge)) + 0.45 * math.abs(math.noise(u * 31, i * 5.1, edge))
			local body = math.min(1, math.sin(math.pi * u) * 2.6)
			return Vector3.new(u - 0.5, 0.5 * (1 - side * side), 0.5 * side * body * jag + 0.16 * body * math.noise(u * 6, i * 9.3))
		end), true)
	end
	for i = 1, 12 do rockShapes[i] = meshFrom(rockFaces(i)) end
	print("Seer shapes ready")
end)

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

-- A glowing solid that grows, turns and fades.
local function solid(name, cf, colour, delay, dur, from, to, props)
	if not shapes[name] then return end
	local p = shapes[name]:Clone()
	local base = p.Size
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, hex(colour), 1
	p.Parent = holder
	props = props or {}
	anim(delay, dur, function(t)
		local k = 1 - (1 - t) ^ 3
		p.Size = base * from:Lerp(to, k)
		p.CFrame = cf * CFrame.Angles(0, math.rad((props.Spin or 0) * k), 0) * CFrame.new(p:GetAttribute("Center") * from:Lerp(to, k))
		p.Transparency = (props.Clear or 0) + (1 - (props.Clear or 0)) * t ^ (props.Fade or 5) -- half-clear neon reads as plastic, so stay solid, then go
		if t >= 1 then p:Destroy() end
	end)
end

-- One twisting ribbon mesh: coloured body, white-hot core. radius(t) and spin(t) drive it,
-- so it holds up from any side and in slow motion (trails vanish when time slows).
local function ribbon(delay, dur, cf, colour, radius, spin, fade)
	local kind = rng:NextInteger(1, 3)
	for _, layer in { { "Ribbon", colour, 0.3 }, { "Core", "#f4faff", 0 } } do
		local shape = shapes[layer[1] .. kind]
		if not shape then return end
		local p = shape:Clone()
		local base, center = p.Size, p:GetAttribute("Center")
		p.Material, p.Color, p.Transparency = Enum.Material.Neon, hex(layer[2]), 1
		p.Parent = holder
		anim(delay, dur, function(t)
			local size = math.max(radius(t), 0.05)
			p.Size = base * size
			p.CFrame = cf * CFrame.Angles(0, spin(t), 0) * CFrame.new(center * size)
			p.Transparency = 1 - (1 - layer[3]) * fade(t)
			if t >= 1 then p:Destroy() end
		end)
	end
end

-- Fire and smoke are many small sharp puffs spread through a volume, so they have depth.
local function puffs(names, pos, spread, count, props)
	local ball = anchor(CFrame.new(pos), if typeof(spread) == "Vector3" then spread else Vector3.one * spread)
	for _, name in names do
		burst(ball, with(with(sheet(name), {
			Count = count, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Rotation = range(-24, 24), RotSpeed = range(-7, 7), LightEmission = 0,
		}), props))
	end
end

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
		grade.Brightness = -amount * 0.3 * t -- more than this turns white glows grey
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

-- Rocks run on the effect clock, so slow motion slows them too. Many crumbs, few boulders.
local function rocks(pos, count, power, hot, smoking, small)
	if #rockShapes == 0 then return end
	for i = 1, count do
		local size = 0.22 + 2.9 * rng:NextNumber() ^ 3.4
		if small then size *= small elseif i <= 3 then size = rng:NextNumber(2, 3.1) end
		local r = rockShapes[rng:NextInteger(1, #rockShapes)]:Clone()
		r.Size *= Vector3.new(size * rng:NextNumber(0.8, 1.25), size * rng:NextNumber(0.75, 1.15), size) * 0.5
		r.Material = if i % 3 == 0 then Enum.Material.Basalt else Enum.Material.Slate
		local cold = Color3.fromHSV(0.68, 0.06, rng:NextNumber(0.2, 0.42))
		local glow = rng:NextNumber() < 0.4 and size < 1.4
		r.Color, r.CastShadow = cold, true
		if glow then r.Material = Enum.Material.Neon end
		r.Parent = holder
		local a = rng:NextNumber(0, 2 * math.pi)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local at0 = pos + (out * rng:NextNumber(1, 6) + Vector3.yAxis) * (small or 1)
		local push = power * rng:NextNumber(0.35, 1) / (0.75 + size * 0.22)
		local vel = out * push * rng:NextNumber(0.4, 1) + Vector3.yAxis * push * rng:NextNumber(0.7, 1.4)
		local turn, axis, spin = CFrame.Angles(a, a * 2, a * 3), rng:NextUnitVector(), rng:NextNumber(4, 15)
		local floorY, age, life = math.min(r.Size.X, r.Size.Y, r.Size.Z) * 0.36, 0, rng:NextNumber(4.5, 7)
		if smoking and i <= smoking then
			local e = emitter(r, with(sheet("SmokeA"), { Rate = 30, Lifetime = range(0.5, 1.2), LightInfluence = 0.5, Brightness = 1,
				Color = cs({ 0, "#c08058" }, { 0.08, "#5a4a48" }, { 0.4, "#45424c" }, { 1, "#383846" }), Rotation = range(-25, 25),
				Size = ns({ 0, 1.4, 0.6 }, { 1, 6, 2.5 }), Transparency = ns({ 0, 0.35 }, { 0.4, 0.7 }, { 1, 1 }) }))
			e.Enabled = true
			at(rng:NextNumber(0.5, 0.9), function() e.Enabled = false end)
		end
		table.insert(sims, function(dt)
			age += dt
			vel += Vector3.yAxis * -75 * dt
			at0 += vel * dt
			turn = CFrame.fromAxisAngle(axis, spin * dt) * turn
			if at0.Y < floorY then
				at0 = Vector3.new(at0.X, floorY, at0.Z)
				vel = if math.abs(vel.Y) < 6 then Vector3.zero else Vector3.new(vel.X * 0.55, -vel.Y * 0.32, vel.Z * 0.55)
				spin *= 0.45
				if vel == Vector3.zero then spin = 0 end
			end
			if glow then
				-- Cools from white-hot to stone.
				local k = math.clamp(age / 1.6, 0, 1)
				r.Color = hot:Lerp(cold, k)
				if k >= 1 then r.Material = Enum.Material.Slate glow = false end
			end
			r.CFrame = CFrame.new(at0 - Vector3.yAxis * math.max(0, age - life + 0.8) * floorY * 4) * turn
			if age > life then r:Destroy() return true end
			return false
		end)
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
		rocks(SPOT, 64, 58, hex("#ff8a30"), 5)
		sparks(c, 70, cs({ 0, "#fff0c0" }, { 0.3, "#ffa030" }, { 1, "#d02000" }), 130)
		ground(f, "Ring", ns({ 0, 8 }, { 0.4, 60 }, { 1, 92 }), 0.42, cs({ 0, "#ffe0a8" }, { 1, "#ff5a18" }),
			{ Brightness = 2, LightEmission = 1, Transparency = ns({ 0, 0.2 }, { 0.4, 0.55 }, { 1, 1 }) })
		ground(f, "Scorch", ns({ 0, 30 }, { 1, 34 }), 6, cs({ 0, "#000000" }, { 1, "#000000" }),
			{ Transparency = ns({ 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 }) })
		ground(f, "Scorch", ns({ 0, 20 }, { 1, 20 }), 2.2, cs({ 0, "#ffb050" }, { 0.4, "#ff3a08" }, { 1, "#500800" }),
			{ Brightness = 4, LightEmission = 1, ZOffset = 0.2, Transparency = ns({ 0, 0.1 }, { 0.5, 0.5 }, { 1, 1 }) })
	end)
	at(hit + 0.03, function()
		-- The body: rolling fire through a real volume, smoke growing out of it.
		local rise = SPOT + Vector3.new(0, 11.5, 0)
		puffs({ "FireA", "FireB" }, rise, 15, 11, { Lifetime = range(0.9, 1.5), Speed = range(6, 20), Drag = 3,
			Acceleration = Vector3.new(0, 7, 0), Brightness = 1.25, ZOffset = 1,
			Color = cs({ 0, "#ffffff" }, { 0.45, "#ffffff" }, { 1, "#575058" }), Transparency = ns({ 0, 0 }, { 0.55, 0.05 }, { 1, 1 }),
			Size = ns({ 0, 8, 2 }, { 0.15, 15, 4 }, { 1, 18, 4 }) })
		puffs({ "FireA" }, SPOT + Vector3.new(0, 7, 0), Vector3.new(26, 3, 26), 12, { Lifetime = range(0.7, 1.2), Speed = range(8, 18), Drag = 4,
			Brightness = 1.25, Color = cs({ 0, "#ffffff" }, { 0.45, "#ffffff" }, { 1, "#575058" }), Transparency = ns({ 0, 0 }, { 0.55, 0.05 }, { 1, 1 }),
			Size = ns({ 0, 5 }, { 0.2, 9, 3 }, { 1, 11, 3 }) })
		-- Dust pushed along the ground.
		local disc = anchor(floor.CFrame * CFrame.new(0, 1.5, 0), Vector3.new(10, 1, 10))
		burst(disc, with(sheet("SmokeB"), { Count = 40, Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Lifetime = range(1.2, 2.4), Speed = range(35, 66), Drag = 4,
			SpreadAngle = Vector2.new(4, 4), LightInfluence = 0.5, ZOffset = 3, Color = cs({ 0, "#b08468" }, { 0.25, "#6c6468" }, { 1, "#4c4a54" }),
			Rotation = range(-25, 25), RotSpeed = range(-12, 12), Own = 0.85,
			Size = ns({ 0, 3 }, { 0.3, 8, 2 }, { 1, 14, 3 }), Transparency = ns({ 0, 0.25 }, { 0.3, 0.45 }, { 1, 1 }) }))
		-- Flicker inside the cloud, so the smoke is lit by its own fire.
		light(SPOT + Vector3.new(0, 4, 0), "#ff5a20", 1.6, 34, 1, 2.6, die)
		light(rise, "#ff7a30", 5, 40, 0.05, 1.5, function(t) return (1 - t) * (0.65 + 0.5 * math.noise(t * 26, 3)) end)
	end)
	at(hit + 0.28, function()
		puffs({ "SmokeA", "SmokeB" }, SPOT + Vector3.new(0, 14, 0), Vector3.new(24, 16, 24), 19, { Lifetime = range(2.4, 4.4), Speed = range(3, 11), Drag = 1.6,
			Acceleration = Vector3.new(1.2, 3.4, 0), LightInfluence = 0.55, Brightness = 1, Own = 0.9, ZOffset = -1,
			Color = cs({ 0, "#c08058" }, { 0.18, "#8a7a74" }, { 0.5, "#7c7a86" }, { 1, "#6c7088" }),
			Size = ns({ 0, 7, 2 }, { 0.3, 13, 4 }, { 1, 19, 6 }), Transparency = ns({ 0, 1 }, { 0.12, 0.25 }, { 0.5, 0.5 }, { 1, 1 }) })
	end)
	at(hit + 0.15, function()
		burst(c, { Texture = tex("Spark"), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Count = 90, Lifetime = range(1.2, 3.2), Speed = range(8, 46), Drag = 2.2,
			SpreadAngle = Vector2.new(110, 110), Acceleration = Vector3.new(1.5, 4, 0), Brightness = 9, LightEmission = 1, ZOffset = 4,
			Color = cs({ 0, "#ffd080" }, { 0.5, "#ff5a10" }, { 1, "#a01000" }),
			Size = ns({ 0, 1.1, 0.6 }, { 0.7, 0.7, 0.4 }, { 1, 0 }) })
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
	burst(c, { Texture = tex("Dust"), Count = 2, Lifetime = range(hit), ZOffset = -12, Color = cs({ 0, "#02030c" }, { 1, "#02030c" }),
		Rotation = range(0, 360), RotSpeed = range(30), Size = ns({ 0, 10 }, { 0.6, 32 }, { 0.92, 26 }, { 1, 2 }),
		Transparency = ns({ 0, 1 }, { 0.4, 0.3 }, { 1, 0.1 }) })
	-- Ribbons wind inward around the core at every tilt, passing in front of it and behind it.
	local hues = { "#1f58ff", "#7030ff", "#1f8cff" }
	for i = 1, 12 do
		local tilt = core.CFrame * CFrame.Angles(rng:NextNumber(-1.1, 1.1), i / 12 * 2 * math.pi, rng:NextNumber(-1.1, 1.1))
		local wide, start, turns = rng:NextNumber(11, 19), i * 0.07, rng:NextNumber(7, 13)
		ribbon(start, hit - 0.04 - start, tilt, hues[i % 3 + 1],
			function(t) return wide * (1 - t ^ 2.6) + 1.2 * (1 - t) end,
			function(t) return -turns * t ^ 1.6 end,
			function(t) return math.min(t * 5, 1) end)
	end
	-- The core is a small white-hot ball inside a fast-turning knot of ribbons.
	local orb = anchor(core.CFrame)
	orb.Shape, orb.Material, orb.Color, orb.Transparency = Enum.PartType.Ball, Enum.Material.Neon, hex("#e4f2ff"), 0
	anim(0.15, hit - 0.2, function(t)
		orb.Size = Vector3.one * math.max(0.05, 3 * math.min(t * 1.3, 1) * math.min((1 - t) * 9, 1) * (1 + 0.06 * math.sin(now * 40)))
		if t >= 1 then orb:Destroy() end
	end)
	for i = 1, 6 do
		ribbon(0.2 + i * 0.05, hit - 0.3 - i * 0.05, core.CFrame * CFrame.Angles(i * 1.05, i * 2.1, i * 0.7), hues[i % 3 + 1],
			function(t) return (2.6 + i * 0.35) * math.min(t * 2, 1) * math.min((1 - t) * 7, 1) end,
			function(t) return -(16 + i * 2) * t end,
			function() return 1 end)
	end
	local shell = anchor(core.CFrame, Vector3.one * 34)
	local pull = emitter(shell, { Texture = tex("Spark"), Rate = 75, Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(24, 34), Lifetime = range(0.4, 0.5),
		Size = ns({ 0, 0 }, { 0.5, 2 }, { 1, 0.3 }), Brightness = 7, LightEmission = 1, Color = cs({ 0, "#3a60ff" }, { 1, "#d8f0ff" }) })
	pull.Enabled = true
	at(1.5, function() pull.Enabled = false end)
	-- The orb, squeezed to nothing just before the hit.
	burst(c, { Texture = tex("Glow"), Lifetime = range(hit - 0.08), Brightness = 0.9, LightEmission = 1, ZOffset = -2,
		Color = cs({ 0, "#2a50ff" }, { 1, "#6aa0ff" }), Size = ns({ 0, 0 }, { 0.8, 17 }, { 0.92, 19 }, { 1, 0 }) })

	at(hit, function()
		burst(c, { Texture = tex("Flash"), Lifetime = range(0.16), Brightness = 4, LightEmission = 1, ZOffset = 10,
			Color = cs({ 0, "#eaf6ff" }, { 1, "#3a6cff" }), Rotation = range(0, 360),
			Size = ns({ 0, 20 }, { 0.35, 58 }, { 1, 30 }), Transparency = ns({ 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 }) })
		-- A column of light, so it reads from any distance.
		burst(f, { Texture = tex("Spark"), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = range(0.55),
			Brightness = 3, LightEmission = 1, ZOffset = 3, Color = cs({ 0, "#e0f2ff" }, { 0.3, "#4a86ff" }, { 1, "#3018c0" }),
			Squash = ns({ 0, 0.2 }, { 1, 2 }), Size = ns({ 0, 60 }, { 0.2, 120 }, { 1, 130 }), Transparency = ns({ 0, 0 }, { 0.5, 0.2 }, { 1, 1 }) })
		-- The ribbons let go: they whip outward at every tilt.
		for i = 1, 18 do
			local reach = rng:NextNumber(12, 30)
			ribbon(rng:NextNumber(0, 0.08), rng:NextNumber(0.5, 0.95), core.CFrame * CFrame.Angles(rng:NextNumber(-0.9, 0.9), i / 18 * 2 * math.pi, rng:NextNumber(-0.9, 0.9)),
				hues[i % 3 + 1],
				function(t) return 2 + reach * (1 - (1 - t) ^ 3) end,
				function(t) return 3.4 * (1 - (1 - t) ^ 2) end,
				function(t) return 1 - t ^ 2 end)
		end
		light(core.Position + Vector3.new(0, 0, 4), "#8ab8ff", 12, 60, 0, 0.4, die)
		light(core.Position, "#5040ff", 5, 48, 0.1, 1.4, die)
		impact(0)
		punch(0, 5, 1.1)
		fov(0, 0.09, 60, 84)
		fov(0.09, 0.8, 84, 70)
		sparks(c, 90, cs({ 0, "#f0faff" }, { 0.35, "#5a9cff" }, { 1, "#3a18d0" }), 140, { SpreadAngle = Vector2.new(180, 180) })
		rocks(SPOT, 46, 48, hex("#6aa0ff"))
		for i, s in { { 100, 0.45 }, { 58, 0.7 } } do
			ground(f, "Ring", ns({ 0, 6 }, { 0.4, s[1] * 0.65 }, { 1, s[1] }), s[2], cs({ 0, "#e0f4ff" }, { 1, "#3a50ff" }),
				{ Brightness = 1, LightEmission = 1, ZOffset = i * 0.1, Transparency = ns({ 0, 0.3 }, { 0.4, 0.75 }, { 1, 1 }) })
		end
		ground(f, "Sigil", ns({ 0, 30 }, { 1, 38 }), 2.4, cs({ 0, "#a8d0ff" }, { 0.3, "#3a5cff" }, { 1, "#180870" }),
			{ Brightness = 5, LightEmission = 1, ZOffset = 0.3, Transparency = ns({ 0, 0 }, { 0.5, 0.45 }, { 1, 1 }) })
		burst(c, { Texture = tex("Spark"), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Count = 80, Lifetime = range(1.2, 2.8), Speed = range(8, 50), Drag = 2.4,
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 3, 0), Brightness = 4, LightEmission = 1, ZOffset = 3,
			Color = cs({ 0, "#d8f0ff" }, { 0.5, "#4a78ff" }, { 1, "#4010b0" }), Size = ns({ 0, 1, 0.5 }, { 0.7, 0.6, 0.3 }, { 1, 0 }) })
	end)
	at(8, function() core:Destroy() floor:Destroy() shell:Destroy() end)
end

-- Marks left on the world ---------------------------------------------------
local HEAT = { { 0, hex("#ffffff") }, { 0.16, hex("#ffe0fa") }, { 0.34, hex("#ff4fc0") }, { 0.62, hex("#7a22ff") }, { 1, hex("#160426") } }
local function heat(t)
	for i = 2, #HEAT do
		local a, b = HEAT[i - 1], HEAT[i]
		if t <= b[1] then return a[2]:Lerp(b[2], (t - a[1]) / (b[1] - a[1])) end
	end
	return HEAT[#HEAT][2]
end

-- One cut in a surface: a charred gash that rips open, burns white, cools through pink and
-- violet to black, then fades.
local function gash(from, to, normal, width, delay, life, bare) -- bare: only what flies off, no mark
	local length, kind = (to - from).Magnitude, rng:NextInteger(1, 3)
	if length < 0.8 or not shapes["Gash" .. kind] then return end
	local along, floor = (to - from).Unit, normal.Y > 0.7
	local cf = CFrame.fromMatrix((from + to) / 2, along, normal)
	for i, layer in if bare then {} else { { 1.3, 0.1 }, { 0.6, 0.16 }, { 0.26, 0.22 } } do
		local p = shapes["Gash" .. kind]:Clone()
		local base, center = p.Size, p:GetAttribute("Center")
		p.Material = if i == 1 then Enum.Material.Basalt else Enum.Material.Neon
		p.Color, p.Transparency = hex("#0c0910"), 1
		p.Parent = holder
		local cools = if i == 2 then 1.7 else 3 -- the edges char first, the middle stays hot
		anim(delay, life, function(t)
			local age = t * life
			local open = math.min(age / 0.09, 1)
			local size = Vector3.new(length * open, layer[2], width * layer[1] * (0.4 + 0.6 * math.min(age / 0.2, 1)))
			p.Size = base * size
			p.CFrame = cf * CFrame.new(center * size)
			if i == 1 then
				p.Transparency = math.clamp((age - life + 1.2) / 1.2, 0, 1)
			else
				local k = math.min(age / cools, 1)
				p.Color = heat(k)
				p.Transparency = math.clamp((k - 0.75) / 0.25, 0, 1)
			end
			if t >= 1 then p:Destroy() end
		end)
	end
	if floor and #rockShapes > 0 then
		-- Broken ground pushed up along both lips.
		for i = 1, math.floor(length * 1.6) do
			local rock = rockShapes[rng:NextInteger(1, #rockShapes)]:Clone()
			rock.Size *= rng:NextNumber(0.25, 0.95) * Vector3.new(1, rng:NextNumber(0.6, 1.3), 1) * 0.6
			rock.Material, rock.CastShadow = Enum.Material.Slate, true
			rock.Color = Color3.fromHSV(0.68, 0.08, rng:NextNumber(0.3, 0.5))
			rock.Transparency = 1
			rock.Parent = holder
			local x = rng:NextNumber(-0.46, 0.46)
			local side = (if i % 2 == 0 then 1 else -1) * width * rng:NextNumber(0.4, 0.75) * (1 - 1.6 * x * x)
			local turn = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
			local tall = rock.Size.Y
			anim(delay + 0.03, life, function(t)
				local age = t * life
				local up = math.min(age / 0.08, 1) - math.clamp((age - life + 1) / 1, 0, 1) * 1.6
				rock.Transparency = 0
				rock.CFrame = cf * CFrame.new(x * length, (up - 0.75) * tall, side) * turn
				if t >= 1 then rock:Destroy() end
			end)
		end
	end
	if not bare then light(cf.Position + normal * 2, "#d050ff", if floor then 5 else 3, if floor then 22 else 13, delay, 1.7, die) end
	at(delay, function()
		local strip = anchor(cf, Vector3.new(length, 0.2, 0.2))
		sparks(strip, math.floor(6 + length * 1.4), cs({ 0, "#ffffff" }, { 0.3, "#ffb0e8" }, { 1, "#7a18ff" }), if floor then 52 else 40,
			{ SpreadAngle = Vector2.new(38, 38), Size = ns({ 0, 1.5, 0.8 }, { 0.5, 0.9, 0.4 }, { 1, 0 }), Brightness = 5 })
		burst(strip, with(sheet("SmokeB"), { Count = math.floor(3 + length * 0.7), Lifetime = range(0.9, 1.9), Speed = range(3, 9), Drag = 2.5,
			SpreadAngle = Vector2.new(30, 30), Rotation = range(-25, 25), LightInfluence = 0.5, ZOffset = 1,
			Color = cs({ 0, "#c88ad8" }, { 0.25, "#6c6274" }, { 1, "#4a4856" }),
			Size = ns({ 0, 1.2 }, { 0.3, 3.4, 1 }, { 1, 6, 2 }), Transparency = ns({ 0, 0.45 }, { 0.4, 0.65 }, { 1, 1 }) }))
		if not floor then rocks(cf.Position + normal * 0.6, 6, 20, hex("#ff8ae0"), nil, 0.4) end
		at(3, function() strip:Destroy() end)
	end)
end

-- Deep cuts: the object is swapped, on this client only, for a copy with a real slit carved
-- right through it. A burning core stays in the middle and holds it up. The real part keeps
-- its collisions and fades back in at the end, so the map itself is never changed.
local carved, hidden = {}, {}
local function show(part, amount) -- 1 hides the real part, 0 brings it back
	part.LocalTransparencyModifier = amount
	for _, d in part:GetDescendants() do
		if d:IsA("Decal") then d.LocalTransparencyModifier = amount end
	end
	hidden[part] = if amount > 0 then true else nil
end

local function carve(cf, part)
	local size = part.Size
	if #rockShapes == 0 or not part:IsA("Part") or not part.Anchored or part.Transparency > 0.5 or math.max(size.X, size.Y, size.Z) > 80 then return end
	local key = `{cf} {part.CFrame} {size}`
	if carved[part] and carved[part].key == key then return end
	carved[part] = { key = key }
	-- The part's own axis that the cut goes across, and the point where the cut meets it.
	local n, pick, best = cf.UpVector, nil, 0
	for name, axis in { X = part.CFrame.XVector, Y = part.CFrame.YVector, Z = part.CFrame.ZVector } do
		if math.abs(axis:Dot(n)) > best then pick, best = name, math.abs(axis:Dot(n)) end
	end
	local axis = part.CFrame[pick .. "Vector"]
	local along = (cf.Position - part.Position):Dot(n) / axis:Dot(n)
	if math.abs(along) > size[pick] / 2 - 0.7 then return end
	local middle = part.Position + axis * along
	local plane, reach = cf.Rotation + middle, size.Magnitude
	local wide = 0
	for _, name in { "X", "Y", "Z" } do
		if name ~= pick then wide = math.max(wide, size[name]) end
	end
	local function block(dims, where, colour)
		local b = Instance.new("Part")
		b.Anchored, b.Size, b.CFrame, b.Color, b.Material = true, dims, where, colour, part.Material
		return b
	end
	-- The slit, plus random bites along its rim so the edges break instead of looking sawn.
	local char = part.Color:Lerp(Color3.new(0.04, 0.03, 0.06), 0.88)
	local tools = { block(Vector3.new(wide * 2, math.clamp(wide * 0.15, 0.3, 1.2), wide * 2), plane, char) }
	local only = RaycastParams.new()
	only.FilterType, only.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { part }
	for i = 1, 26 do
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 26 * 2 * math.pi
		local dir = plane:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a))) * reach
		local hit = workspace:Raycast(middle + dir, -dir, only)
		if hit then
			local bite = wide * 0.19 * Vector3.new(rng:NextNumber(0.7, 1.7), rng:NextNumber(0.8, 1.9), rng:NextNumber(0.6, 1.3))
			table.insert(tools, block(bite, CFrame.new(hit.Position) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), char))
		end
	end
	local ok, pieces = pcall(GeometryService.SubtractAsync, GeometryService, part, tools, {
		CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false,
	})
	if not ok or not pieces[1] then return end
	local piece = pieces[1]
	piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = true, false, false, false, true
	-- The core that holds it up: molten rocks jammed between charred ones, never a clean block.
	local core = Instance.new("Folder")
	for i = 1, 9 do
		local rock = rockShapes[rng:NextInteger(1, #rockShapes)]:Clone()
		local hot = i % 3 ~= 0
		local a, out = i / 9 * 2 * math.pi, wide * (if i <= 2 then 0.03 elseif hot then 0.13 else 0.2)
		rock.Size = wide * (if i <= 2 then 0.44 elseif hot then 0.3 else 0.32) * Vector3.new(rng:NextNumber(0.8, 1.2), rng:NextNumber(0.9, 1.3), rng:NextNumber(0.8, 1.2))
		rock.CFrame = plane * CFrame.new(math.cos(a) * out, 0, math.sin(a) * out) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
		rock.Material, rock.Color = if hot then Enum.Material.Neon else part.Material, char
		rock.Name = if hot then "Hot" else "Cold"
		rock:SetAttribute("Cools", rng:NextNumber(2, 3.6))
		rock.Parent = core
	end
	if carved[part].key == key then carved[part] = { key = key, piece = piece, core = core, middle = middle } end
end

local function split(part, ready, life)
	local piece, core = ready.piece:Clone(), ready.core:Clone()
	piece.Parent, core.Parent = holder, holder
	show(part, 1)
	light(ready.middle, "#ff58c8", 2.2, 11, 0, 2.6, function(t) return 1 - t end) -- spills out through the slit
	anim(0, life, function(t)
		local age = t * life
		for _, rock in core:GetChildren() do
			if rock.Name == "Hot" then rock.Color = heat(math.min(age / rock:GetAttribute("Cools"), 1)) end
		end
		-- Heals over the last second and a half.
		local back = math.clamp((age - life + 1.5) / 1.5, 0, 1)
		if back > 0 then show(part, 1 - back) end
		if t >= 1 then piece:Destroy() core:Destroy() end
	end)
end

-- Follow the blade's own plane outward and find every surface it really passes through.
local function trace(cf, far, half)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { holder }
	for _, plr in Players:GetPlayers() do table.insert(skip, plr.Character) end
	params.FilterDescendantsInstances = skip
	local found = {}
	for _, back in { false, true } do -- out from the middle, then back in, so far faces count too
		local open
		for i = -120, 120 do
			local a = math.rad(half) * i / 120
			local dir = cf:VectorToWorldSpace(Vector3.new(math.sin(a), 0, -math.cos(a))) * far
			local hit = if back then workspace:Raycast(cf.Position + dir, -dir, params) else workspace:Raycast(cf.Position, dir, params)
			if hit and back and hit.Normal.Y > 0.7 then hit = nil end
			if hit and open and hit.Instance == open.what and hit.Normal:Dot(open.normal) > 0.98 then
				open.b = hit.Position
			else
				open = hit and { what = hit.Instance, normal = hit.Normal, a = hit.Position, b = hit.Position }
				if open then table.insert(found, open) end
			end
		end
	end
	return found
end

-- Carving takes a moment, so do it while the move winds up.
local function prepare(cf, far, half)
	local seen, count = {}, 0
	for _, face in trace(cf, far, half) do
		if not seen[face.what] and count < 12 then
			seen[face.what] = true
			count += 1
			task.spawn(carve, cf, face.what)
		end
	end
end

-- Open every cut at the moment the blade's edge gets there.
local function scars(cf, near, far, dur, half, width, life)
	local done = {}
	for _, face in trace(cf, far, half) do
		local k = math.clamp((((face.a + face.b) / 2 - cf.Position).Magnitude - near) / (far - near), 0, 1)
		at(dur * (1 - (1 - k) ^ (1 / 3)), function()
			local part = face.what
			local ready = carved[part]
			local deep = ready and ready.piece and ready.key == `{cf} {part.CFrame} {part.Size}`
			if deep and not done[part] then
				done[part] = true
				split(part, ready, life)
			end
			gash(face.a, face.b, face.normal, width, 0, life, deep) -- a burnt mark where nothing could be carved
		end)
	end
end

-- 3. Slash combo ------------------------------------------------------------
local FINISH, REACH = CFrame.new(SPOT + Vector3.new(0, 6.5, 0)) * CFrame.Angles(math.rad(4), math.rad(180), math.rad(3)), 0.75
local function cut(tilt, size, big, glow)
	-- The two quick cuts hang low on purpose: they bite into the ground and leave an X.
	local cf = if big then FINISH else CFrame.new(SPOT + Vector3.new(0, 7.5, 0)) * CFrame.Angles(math.rad(14), math.rad(180), math.rad(tilt))
	if not big then
		-- Slide the swing sideways so the line where it meets the ground runs through the target.
		local down = (cf.UpVector * cf.UpVector.Y - Vector3.yAxis).Unit
		local touch = cf.Position + down * (cf.Position.Y / -down.Y)
		cf += Vector3.new(SPOT.X - touch.X, 0, SPOT.Z - touch.Z)
	end
	local p = anchor(cf)
	local c = Instance.new("Attachment")
	c.Parent = p
	local life = if big then 0.62 else 0.42
	local turn = if tilt < 0 then -60 else 60
	local near, far = size * 0.36, size * (if big then REACH else 0.54)
	-- A solid blade with a white-hot edge. The finisher is two, back to back, so it cuts all round.
	for i = 1, if big then 2 else 1 do
		local flip = cf * CFrame.Angles(0, math.rad(-turn / 2.4 + (i - 1) * 180), 0)
		local s0, s1 = Vector3.new(near, size * 0.5, near), Vector3.new(far, size * 0.3, far)
		solid(if big then "Edge" else "Blade", flip, glow, 0, life * 0.8, s0 * 1.03, s1 * 1.03, { Spin = turn, Clear = 0.2, Fade = 3 })
		solid(if big then "Edge" else "Blade", flip, "#ffffff", 0, life * (if big then 0.66 else 0.8), s0 * Vector3.new(1, 0.6, 1), s1 * Vector3.new(1, 0.5, 1), { Spin = turn, Fade = 3 })
	end
	scars(cf, near, far, life * 0.66, if big then 180 else 125, if big then 1 else 1.9, if big then 6 else 5.5)
	burst(c, with(sheet("Slash"), { Orientation = FLAT, Speed = range(0.001), Lifetime = range(life), Rotation = range(0),
		LightEmission = 1, Brightness = 1.1, ZOffset = 0.4, Color = cs({ 0, "#ffffff" }, { 0.12, glow }, { 1, "#6a20ff" }),
		Size = ns({ 0, size * 0.92 }, { 0.3, size }, { 1, size * (if big then 1.5 else 1.12) }), Transparency = ns({ 0, 0.1 }, { 1, 0.1 }) }))
	sparks(c, if big then 60 else 22, cs({ 0, "#ffffff" }, { 0.35, glow }, { 1, "#5a10d0" }), if big then 130 else 85, { SpreadAngle = Vector2.new(180, 180) })
	burst(c, { Texture = tex("Flash"), Lifetime = range(if big then 0.14 else 0.09), Brightness = 4, LightEmission = 1, ZOffset = 5, Rotation = range(0, 360),
		Color = cs({ 0, "#ffffff" }, { 0.5, "#ffffff" }, { 1, glow }), Size = ns({ 0, size * 0.3 }, { 0.4, size * (if big then 0.95 else 0.6) }, { 1, 0 }) })
	light(p.Position, "#ffffff", if big then 10 else 5, 50, 0, 0.09, die)
	light(p.Position, glow, if big then 9 else 5, 48, 0, if big then 0.6 else 0.26, die)
	at(3, function() p:Destroy() end)
end

function effects.slash()
	prepare(FINISH, 48 * REACH, 180)
	fov(0, 0.25, 70, 66)
	dim(0, 0.6, 0.08, "#e0c8ff")
	at(0.12, function() cut(38, 32, false, "#8a48ff") punch(0, 1.6, 0.2) end)
	at(0.36, function() cut(-40, 34, false, "#ff48c8") punch(0, 1.9, 0.2) end)
	at(0.9, function()
		cut(0, 48, true, "#b050ff")
		impact(0)
		punch(0, 4.5, 0.8)
		fov(0, 0.08, 66, 82)
		fov(0.08, 0.6, 82, 70)
		rocks(SPOT, 28, 36, hex("#ff8ae0"))
		local floor = anchor(CFrame.new(SPOT + Vector3.new(0, 0.15, 0)))
		local f = Instance.new("Attachment")
		f.Parent = floor
		ground(f, "Ring", ns({ 0, 8 }, { 0.4, 44 }, { 1, 66 }), 0.4, cs({ 0, "#f4dcff" }, { 1, "#8030ff" }),
			{ Brightness = 1, LightEmission = 1, Transparency = ns({ 0, 0.4 }, { 0.4, 0.75 }, { 1, 1 }) })
		at(3, function() floor:Destroy() end)
	end)
end

-- Playing and controls ------------------------------------------------------
local wanted = 1
local function play(name)
	table.clear(jobs)
	table.clear(sims)
	for part in table.clone(hidden) do show(part, 0) end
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
