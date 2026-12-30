-- A worked example of the method, not effects to copy: design your own.
-- Seer effect showcase. 1 explosion, 2 arcane, 3 slash, 4 supernova, 5 slow motion, 6 camera.
-- A LocalScript for StarterPlayerScripts. Set its "Textures" attribute to the folder that
-- `vfxtex.py preview` prints (works on this computer only), or change tex() to uploaded ids.
-- Textures: FireA/B, SmokeA/B (firepuff, smokepuff) and Slash from render_fx.py, the rest from
-- layer_textures.py. Supernova: NebA/B and Remnant (nebula; Remnant with --grid 2
-- --cutout), RemnantB the same in gold and teal, Sun (star --grid 2), Void* and Galaxy
-- (render_sky.py), BlackHole (render_blackhole.py). Big shapes are real meshes; only fire, smoke and sparks are sprites.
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
	for _, name in { "FireA", "FireB", "SmokeA", "SmokeB", "Slash", "Glow", "Flash", "Spark", "Ring", "Dust", "Scorch", "Sigil",
		"NebA", "NebB", "Remnant", "RemnantB", "Sun", "BlackHole", "Galaxy", "VoidRt", "VoidLf", "VoidUp", "VoidDn", "VoidFt", "VoidBk" } do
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
local voices: { [any]: number } = {} -- sounds playing now, and the pitch each was given
local held -- the speed to go back to when SeerHold is cleared

local function setSpeed(s)
	speed = s
	for e, own in live do e.TimeScale = math.clamp(s * own, 0, 1) end
	for v, rate in voices do v.PlaybackSpeed = rate * s end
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

-- Sound ----------------------------------------------------------------------
-- Every voice goes through one mixer and a limiter, so stacked layers never clip.
-- All are licensed library recordings, free on the Creator Store (Pro Sound Effects and APM).
local SOUNDS = {
	Glitter = 9125635650, GlitterLow = 9125635430, Suction = 9120736827, StoneSlide = 9113807062, Engine = 9118774884, Thud = 9114362615,
	Arc = 9114237736, Squeeze = 9043343896, DeepPass = 9114340009, Comet = 9125445726, Tunnel = 9043337370, Forest = 9114244667, Swing = 9126228629,
	Build = 1837834257, Drone = 9114343926, Boom = 9125484743, HardEnd = 9043343295, Strike = 9117330384, Quake = 9114224675, Avalanche = 9113220485,
	Cracking = 9114219688, Lava = 9112823552, Rumble = 9114344093, RockA = 9118588165, RockB = 9118587494,
	-- explosion
	Inhale = 9039693350, FireTear = 9118775340, FireRoll = 9118775063, Searing = 9120023325, Punch = 9043337726, Rubble = 9113220677, Embers = 9114237508,
	-- arcane
	Wind = 1842481856, Static = 9114237487, Crystal = 9118763694, Snap = 9120985861, Depth = 9043337546, Shift = 9039690968, Crumble = 9113216438,
	-- slash
	Swish = 9126048726, Current = 9125521136, Rip = 9116197251, Blade = 9125900898, Sweep = 9126233950, Split = 9114219864, Stomp = 9116477306, Scatter = 9125870768, Grit = 9113893138,
}
local mixer = Instance.new("Folder")
mixer.Name, mixer.Parent = "SeerMixer", game:GetService("SoundService")
local bus, limiter, output = Instance.new("AudioFader"), Instance.new("AudioLimiter"), Instance.new("AudioDeviceOutput")
limiter.MaxLevel, limiter.Release = -4, 0.12
bus.Parent, limiter.Parent, output.Parent = mixer, mixer, mixer
local function wire(from, to, parent, side, into)
	local w = Instance.new("Wire")
	if side then w[if into then "TargetName" else "SourceName"] = side end
	w.SourceInstance, w.TargetInstance, w.Parent = from, to, parent
end
wire(bus, limiter, mixer) wire(limiter, output, mixer)
local stage = Instance.new("Folder")
stage.Name, stage.Parent = "Voices", mixer
for name, id in SOUNDS do -- loaded early, so nothing is late the first time
	local warm = Instance.new("AudioPlayer")
	warm.Name, warm.Asset, warm.Parent = name, `rbxassetid://{id}`, mixer
end

-- One layer. from-to is the slice of the recording to use; start it so its measured hit lands on
-- the visible one. Low and High cut away what another layer already owns. At places it in the world.
-- Bend slides the pitch from Rate to another by the end. Fx reshapes it: { { "AudioEcho", { ... } }, ... }.
-- Ring keeps an echo or reverb alive for that long after the recording has finished.
local function sound(delay, name, from, to, volume, props)
	props = props or {}
	at(delay, function()
		local rate = props.Rate or 1
		local v = Instance.new("AudioPlayer")
		v.Name, v.Asset, v.PlaybackRegion = name, `rbxassetid://{SOUNDS[name]}`, NumberRange.new(from, to)
		v.PlaybackSpeed, v.Volume = rate * speed, if props.Rise then 0 else volume
		local last, box = v :: any, Instance.new("Folder")
		box.Name, box.Parent, v.Parent = name, stage, box
		for _, cut in { { props.Low, Enum.AudioFilterType.Highpass24dB }, { props.High, Enum.AudioFilterType.Lowpass24dB } } do
			if cut[1] then
				local filter = Instance.new("AudioFilter")
				filter.FilterType, filter.Frequency, filter.Parent = cut[2], cut[1], box
				wire(last, filter, box)
				last = filter
			end
		end
		for _, fx in props.Fx or {} do
			local effect = Instance.new(fx[1]) :: any
			for k, x in fx[2] do effect[k] = x end
			effect.Parent = box
			wire(last, effect, box)
			last = effect
		end
		local target, sides = bus :: any, {}
		if props.At then
			-- Gentle balance instead of an AudioEmitter, which puts anything 30 degrees off-centre
			-- into one ear only: too harsh for effects this wide. The far side drops 6 dB at most.
			local splitter, joiner = Instance.new("AudioChannelSplitter"), Instance.new("AudioChannelMixer")
			splitter.Parent, joiner.Parent = box, box
			for _, side in { "Left", "Right" } do
				local fader = Instance.new("AudioFader")
				fader.Parent, sides[side] = box, fader
				wire(splitter, fader, box, side)
				wire(fader, joiner, box, side, true)
			end
			wire(joiner, bus, box)
			target = splitter
		end
		wire(last, target, box)
		voices[v] = rate
		v:Play()
		local bend = props.Bend or rate
		local dur = (to - from) / ((rate + bend) / 2)
		anim(0, dur, function(t)
			if props.Bend and t < 1 then
				voices[v] = rate + (bend - rate) * t
				v.PlaybackSpeed = voices[v] * speed
			end
			local age = t * dur
			if props.At then
				local away = workspace.CurrentCamera.CFrame:PointToObjectSpace(props.At)
				local near = math.clamp(1 - away.Magnitude / 1100, 0, 1) ^ 1.5
				local turn = away.X / math.max(away.Magnitude, 1) -- -1 left, 1 right
				sides.Left.Volume = near * (1 - 0.5 * math.max(turn, 0))
				sides.Right.Volume = near * (1 + 0.5 * math.min(turn, 0))
			end
			v.Volume = volume * math.min(1, if props.Rise then age / props.Rise else 1, (dur - age) / (props.Fall or 0.03))
			if t >= 1 then
				voices[v] = nil
				at(props.Ring or 0, function() box:Destroy() end)
			end
		end)
	end)
end
local function hush() -- everything stops dead
	stage:ClearAllChildren()
	table.clear(voices)
	bus.Volume = 1
end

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

	-- Heard: air dragged in, a gap, then tear + body + weight at once, fire rolling up, rubble, embers.
	sound(0, "Inhale", 2.73, 3.23, 0.36, { Rise = 0.3, At = SPOT })
	sound(hit, "FireTear", 0.24, 1, 0.97, { Low = 700, Rate = 1.3, Fall = 0.4, Fx = { { "AudioDistortion", { Level = 0.75 } } }, At = SPOT })
	sound(hit + 0.005, "Searing", 0.3, 2.3, 0.78, { Low = 120, Rate = 1.1, Fall = 1, Fx = { { "AudioDistortion", { Level = 0.5 } } }, At = SPOT })
	sound(hit + 0.01, "Punch", 0.03, 2.4, 0.36, { High = 180, Bend = 0.7, Fall = 1.2, At = SPOT })
	sound(hit + 0.12, "FireRoll", 0.3, 1.7, 0.2, { Rate = 0.8, Bend = 0.45, Low = 150, Rise = 0.1, Fall = 1.3, At = SPOT })
	sound(hit + 0.55, "Rubble", 0.2, 2.5, 0.21, { Rate = 1.35, Low = 350, Fall = 1, At = SPOT })
	sound(hit + 0.4, "Embers", 1, 3, 0.42, { Rate = 0.7, Low = 1500, High = 7000, Rise = 0.4, Fall = 1.8, At = SPOT })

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

	-- Heard: a crystal note for each circle drawn, wind and static climbing as the ribbons tighten,
	-- a breath of nothing, then snap + body + a deep drop, and the crystal ringing away.
	local room = { "AudioReverb", { DecayTime = 3.5, WetLevel = -3, DryLevel = -5 } }
	sound(0.02, "Crystal", 0.62, 0.95, 0.39, { Rate = 1.2, Low = 1800, Fall = 0.2, Ring = 2, Fx = { room }, At = SPOT })
	sound(0.22, "Crystal", 0.62, 0.95, 0.47, { Rate = 1.7, Low = 1800, Fall = 0.2, Ring = 2, Fx = { room }, At = SPOT })
	sound(0, "Wind", 0.5, 2.45, 0.78, { Rate = 0.75, Bend = 1.25, Rise = 0.8, Fall = 0.04, Fx = { { "AudioFlanger", { Depth = 0.8, Rate = 0.8, Mix = 0.5 } } }, At = SPOT })
	sound(0.3, "Static", 0.45, 2.35, 1, { Rate = 0.7, Bend = 1.6, Low = 1200, Rise = 1.2, Fall = 0.04, At = SPOT })
	sound(hit, "Snap", 0.5, 1.1, 0.83, { Low = 1500, Fall = 0.4, Ring = 2, Fx = { room }, At = SPOT })
	sound(hit + 0.005, "Shift", 1.14, 3.2, 0.56, { Low = 130, Rate = 1.2, Fall = 1.2, Fx = { { "AudioFlanger", { Depth = 0.6, Rate = 0.4, Mix = 0.4 } } }, At = SPOT })
	sound(hit + 0.01, "Depth", 0, 3, 0.36, { High = 170, Rate = 1.2, Bend = 0.6, Fall = 1.8, At = SPOT })
	sound(hit + 0.5, "Crumble", 0.3, 2.6, 0.18, { Rate = 1.3, Low = 400, Rise = 0.1, Fall = 1.2, At = SPOT })
	sound(hit + 0.12, "Crystal", 1.2, 3, 0.17, { Rate = 0.8, Low = 1800, Fall = 1.6, Ring = 2.5, Fx = { { "AudioEcho", { DelayTime = 0.23, Feedback = 0.45, WetLevel = -5 } }, room }, At = SPOT })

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
		for i = 1, math.min(math.floor(length * 1.6), 26) do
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
	-- Heard: three cuts, three voices. A thin swish, a rip with current in it, then a blade ringing up
	-- into the big one, which splits the stone. Each cut also bites the pillars a moment later.
	sound(0, "Swish", 1.33, 1.62, 1.2, { Rate = 1.15, Low = 300, Fall = 0.05, At = SPOT })
	sound(0.14, "Grit", 2.6, 2.8, 0.59, { Rate = 1.2, Low = 1500, Fall = 0.12, At = SPOT })
	sound(0.17, "Current", 0.5, 1.25, 0.58, { Rate = 1.4, Low = 200, Fall = 0.3, At = SPOT })
	sound(0.36, "Rip", 0.69, 1.1, 0.99, { Rate = 0.85, Fall = 0.25, At = SPOT })
	sound(0.38, "Grit", 1.3, 1.5, 0.59, { Rate = 0.95, Low = 1200, Fall = 0.12, At = SPOT })
	sound(0.5, "Blade", 2.05, 2.6, 1.4, { Low = 2000, Rise = 0.15, Fall = 0.1, Ring = 1.5, Fx = { { "AudioReverb", { DecayTime = 2, WetLevel = -6, DryLevel = 0 } } }, At = SPOT })
	sound(0.62, "Sweep", 0.45, 1.6, 0.44, { Rate = 1.25, Low = 200, Rise = 0.1, Fall = 0.5, At = SPOT })
	sound(0.9, "Rip", 0.69, 1.3, 1.5, { Rate = 0.6, Fall = 0.4, Fx = { { "AudioDistortion", { Level = 0.5 } } }, At = SPOT })
	sound(0.905, "Stomp", 0.17, 1.4, 0.71, { High = 200, Rate = 1.1, Bend = 0.7, Fall = 0.8, At = SPOT })
	sound(0.93, "Split", 1.88, 4, 0.6, { Low = 250, Rate = 1.2, Fall = 1.1, At = SPOT })
	sound(1.6, "Scatter", 8.9, 11, 0.29, { Low = 400, Rate = 1.2, Fall = 0.8, At = SPOT })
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

-- 4. Supernova --------------------------------------------------------------
-- About 13 seconds. Stars gather, one ignites, a void swallows the map, a galaxy turns
-- overhead, all of it falls into a black hole, a beat of nothing, then the supernova.
-- Everything it changes (sky, light, floor, camera) is saved first and always put back.
local overlay = Instance.new("ScreenGui")
overlay.Name, overlay.IgnoreGuiInset, overlay.DisplayOrder, overlay.ResetOnSpawn = "SeerOverlay", true, -5, false
local cover = Instance.new("Frame")
cover.Size, cover.BorderSizePixel, cover.BackgroundTransparency = UDim2.fromScale(1, 1), 0, 1
cover.Parent = overlay
local dot = Instance.new("Frame") -- the one point of light left in the silence
dot.AnchorPoint, dot.BackgroundColor3, dot.Visible = Vector2.one / 2, Color3.new(1, 1, 1), false
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
dot.Parent = overlay

local voidSky = Instance.new("Sky")
voidSky.Name, voidSky.CelestialBodiesShown, voidSky.StarCount = "SeerVoid", false, 0
for _, face in { "Rt", "Lf", "Up", "Dn", "Ft", "Bk" } do (voidSky :: any)["Skybox" .. face] = tex("Void" .. face) end

local saved -- what the world looked like, while it is changed
local LIGHTING = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogEnd", "ColorShift_Top" }
local function keep()
	if saved then return end
	saved = { props = {}, moved = {}, floor = {} }
	for _, k in LIGHTING do saved.props[k] = (Lighting :: any)[k] end
	for _, c in Lighting:GetChildren() do
		if c:IsA("Sky") then
			saved.moon = saved.moon or {}
			saved.moon[c] = c.CelestialBodiesShown
			c.CelestialBodiesShown = false
		end
		if c:IsA("Sky") or c:IsA("Atmosphere") then table.insert(saved.moved, c) end
	end
	-- Ground and other wide flat parts vanish in the void. They stay solid, so nobody falls.
	for _, p in workspace:GetChildren() do
		if p:IsA("BasePart") and not p:IsA("Terrain") and p.Transparency < 1 and p.Size.X > p.Size.Y * 3 and p.Size.Z > p.Size.Y * 3 then
			table.insert(saved.floor, p)
		end
	end
end
local function normalWorld()
	if not saved then return end
	voidSky.Parent = nil
	for _, c in saved.moved do c.Parent = Lighting end
	for k, v in saved.props do (Lighting :: any)[k] = v end
	for _, p in saved.floor do show(p, 0) end
end
local function voidWorld()
	keep()
	for _, c in saved.moved do c.Parent = nil end
	voidSky.Parent = Lighting
	Lighting.ClockTime, Lighting.FogEnd = 12, 1e6 -- a sky only shows at full strength at midday
	Lighting.Brightness, Lighting.ExposureCompensation = 1.3, 0.25
	Lighting.Ambient, Lighting.OutdoorAmbient = hex("#5a3c98"), hex("#6a48a8")
	Lighting.ColorShift_Top = hex("#7060ff")
	for _, p in saved.floor do show(p, 1) end
end

local function deepWorld()
	voidWorld()
	Lighting.ClockTime, Lighting.Brightness, Lighting.ExposureCompensation = 20.5, saved.props.Brightness, saved.props.ExposureCompensation
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = saved.props.Ambient, saved.props.OutdoorAmbient, saved.props.ColorShift_Top
end

-- Camera shots: only the newest one runs. Off when the player picks the free camera.
local cinematic, shot, shotStart, shotDur, home = true, nil, 0, 1, nil
local function freeCamera()
	if shot then
		shot = nil
		if home then workspace.CurrentCamera.CFrame = home end -- back to where the player left it
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		workspace.CurrentCamera.FieldOfView = 70
	end
end
RunService:BindToRenderStep("SeerShot", Enum.RenderPriority.Camera.Value, function()
	if not shot then return end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local cf, view = shot(math.clamp((now - shotStart) / shotDur, 0, 1))
	cam.CFrame, cam.FieldOfView = cf, view
end)
local function film(delay, dur, fn)
	at(delay, function()
		if not cinematic then return end
		if not shot then home = workspace.CurrentCamera.CFrame end
		shot, shotStart, shotDur = fn, now, dur
	end)
end
local function ease(t) return t * t * (3 - 2 * t) end

local function clearNova()
	freeCamera()
	normalWorld()
	for sky, shown in saved and saved.moon or {} do sky.CelestialBodiesShown = shown end
	saved = nil
	cover.BackgroundTransparency, dot.Visible = 1, false
end

-- A glowing picture in the world. flat = true lies on the part's top and bottom, else it faces the camera.
local function board(cf, name, brightness, flat, frame)
	local p = anchor(cf, Vector3.new(1, 0.05, 1))
	local images = {}
	for _, face in if flat then { Enum.NormalId.Top, Enum.NormalId.Bottom } else { false } do
		local g = Instance.new(if flat then "SurfaceGui" else "BillboardGui") :: any
		g.LightInfluence, g.Brightness, g.MaxDistance, g.ClipsDescendants = 0, brightness, 1e5, false
		if flat then
			g.Face, g.CanvasSize = face, Vector2.new(1024, 1024)
		else
			g.Size = UDim2.fromScale(1, 1)
		end
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), tex(name), 1
		if frame then
			i.ImageRectSize, i.ImageRectOffset = Vector2.new(512, 512), Vector2.new(frame % 2, frame // 2) * 512
		end
		i.Parent = g
		g.Adornee = p
		g.Parent = p
		table.insert(images, i)
	end
	return {
		part = p,
		tint = function(colour)
			for _, i in images do i.ImageColor3 = hex(colour) end
		end,
		bright = function(b)
			for _, i in images do (i.Parent :: any).Brightness = b end
		end,
		set = function(size, clear, turn, where, wide)
			size = math.max(size, 0.05)
			if where then p.CFrame = where end
			if flat then p.Size = Vector3.new(size, 0.05, size) else (images[1].Parent :: any).Size = UDim2.fromScale(size * (wide or 1), size) end
			for _, i in images do
				i.ImageTransparency = clear
				if not flat then i.Rotation = turn or 0 end
			end
		end,
	}
end

-- A mesh whose size, place and clearness follow fn(t), which returns scale, CFrame, transparency, colour.
local function actor(name, colour, delay, dur, fn)
	if not shapes[name] then return end
	local p = shapes[name]:Clone()
	local base, center = p.Size, p:GetAttribute("Center")
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, hex(colour), 1
	p.Parent = holder
	anim(delay, dur, function(t)
		local scale, cf, clear, tint = fn(t)
		scale = math.max(scale, 0.02)
		p.Size = base * scale
		p.CFrame = cf * CFrame.new(center * scale)
		p.Transparency = clear
		if tint then p.Color = tint end
		if t >= 1 then p:Destroy() end
	end)
end

task.spawn(function()
	local function star(faces, at0, r)
		local x, y, z = Vector3.xAxis * r, Vector3.yAxis * r, Vector3.zAxis * r
		for _, s in { 1, -1 } do
			for _, q in { { x, z }, { z, -x }, { -x, -z }, { -z, x } } do
				local a, b = if s > 0 then q[2] else q[1], if s > 0 then q[1] else q[2]
				table.insert(faces, { at0 + y * s, at0 + a, at0 + b })
			end
		end
	end
	local g = Random.new(7)
	-- Shells of loose stars, all sizes, most of them tiny.
	for i = 1, 3 do
		local faces = {}
		for _ = 1, 900 do
			star(faces, g:NextUnitVector() * g:NextNumber(0.12, 1) ^ 0.4, 0.0005 + 0.0005 * g:NextNumber() ^ 4)
		end
		shapes["Stars" .. i] = meshFrom(faces)
		task.wait()
	end
	-- The galaxy's stars: two winding arms with a fat middle, one mesh per colour. The arms
	-- follow the same curve as the picture from render_sky.py --galaxy.
	for name, set in { ArmBlue = { 1500, 0.2, 1, 0.16 }, ArmPink = { 420, 0.25, 0.95, 0.1 }, ArmGold = { 1100, 0, 0.3, 2 } } do
		local faces = {}
		for i = 1, set[1] do
			local r = set[2] + (set[3] - set[2]) * g:NextNumber() ^ 1.35
			local a = -2.7 * math.log(r + 0.05) + math.pi * (i % 2) + (g:NextNumber() + g:NextNumber() - 1) * math.pi * set[4]
			local thick = 0.012 + 0.09 * math.exp(-(r / 0.16) ^ 2)
			local where = Vector3.new(math.cos(a) * r, (g:NextNumber() + g:NextNumber() - 1) * thick, -math.sin(a) * r)
			star(faces, where, 0.0009 + 0.0016 * g:NextNumber() ^ 4)
		end
		shapes[name] = meshFrom(faces)
		task.wait()
	end
	-- An inside-out ball: only its far side draws, so around a solid ball it is a glowing rim.
	local function ball(u, v)
		local a, b = u * 2 * math.pi, v * math.pi
		return Vector3.new(math.cos(a) * math.sin(b), math.cos(b), math.sin(a) * math.sin(b))
	end
	shapes.Rim = meshFrom(surface(120, 60, function(u, v) return ball(-u, v) end), true)
	shapes.Halo = meshFrom(surface(120, 6, function(u, v)
		local a, b = u * 2 * math.pi, v * 2 * math.pi
		local r = 1 + 0.007 * math.cos(b)
		return Vector3.new(math.cos(a) * r, 0.007 * math.sin(b), math.sin(a) * r)
	end), true)
	-- Spikes of light, thick near the middle and needle-thin at the tip.
	local faces = {}
	for _ = 1, 46 do
		local d = g:NextUnitVector()
		local side = d:Cross(Vector3.new(0.3, 1, 0.2)).Unit
		local up, long, w = d:Cross(side), g:NextNumber(0.3, 1) , g:NextNumber(0.003, 0.009)
		local ring = {}
		for k = 0, 3 do ring[k] = d * 0.12 + (side * math.cos(k * math.pi / 2) + up * math.sin(k * math.pi / 2)) * w end
		for k = 0, 3 do
			table.insert(faces, { ring[k], ring[(k + 1) % 4], d * long })
			table.insert(faces, { ring[(k + 1) % 4], ring[k], d * 0.02 })
		end
	end
	shapes.Rays = meshFrom(faces)

	-- The supernova's own destruction, built at the size of the blast (studs, middle at SPOT).
	-- Crater: flat inside, a torn wall of thrown-up ground 290 studs out, running down outside.
	local function ground(rad, a)
		local x, z = math.cos(a), math.sin(a)
		local up = math.clamp((rad - 150) / 140, 0, 1)
		local down = math.clamp((560 - rad) / 270, 0, 1)
		local crest = 58 + 34 * math.noise(x * 2.1, z * 2.1, 3.3) + 26 * math.noise(x * 7, z * 7, 8.1) + 15 * math.noise(x * 19, z * 19, 1.7)
		local h = crest * (if rad < 290 then up ^ 2 * (3 - 2 * up) else down ^ 2.2)
		h += 3.2 * math.sin(h * 0.42) * up * down -- slumped steps in the wall
		h += (14 * math.abs(math.noise(x * 13, z * 13, rad * 0.006)) + 9 * math.noise(x * rad * 0.045, z * rad * 0.045, 5)) * math.min(h / 34, 1) -- gullies torn outward
		return Vector3.new(x * rad, math.max(h, 0) + 0.14, z * rad)
	end
	shapes.Crater = meshFrom(surface(170, 40, function(u, v)
		return ground(if v < 0.05 then 0 else 140 + 420 * (v - 0.05) / 0.95, (u % 1) * 2 * math.pi)
	end), true)
	task.wait()
	-- The arena floor fused to black glass, with a splashed edge.
	shapes.Glass = meshFrom(surface(150, 2, function(u, v)
		local a = (u % 1) * 2 * math.pi
		local x, z = math.cos(a), math.sin(a)
		local edge = 118 + 34 * math.noise(x * 3, z * 3, 2.2) + 30 * math.abs(math.noise(x * 14, z * 14, 6.4))
		return Vector3.new(x * edge * v, 0.34 - 0.18 * v, z * edge * v)
	end), true)
	-- Molten seams between the cooling plates: a broken net that follows the ground up the wall.
	for name, radii in { SeamIn = { 9, 20, 34, 51, 71, 94 }, SeamOut = { 94, 122, 153, 186, 220, 254, 284 } } do
		local net, count = {}, 26
		for i, rad in radii do
			net[i] = {}
			for j = 0, count - 1 do
				net[i][j] = { rad * g:NextNumber(0.88, 1.12), -(j + g:NextNumber(-0.42, 0.42)) / count * 2 * math.pi }
			end
		end
		local list = {}
		local function seam(from, to)
			local turn = (to[2] - from[2] + math.pi) % (2 * math.pi) - math.pi
			local wide, last, lastSide = 0.22 + from[1] * 0.0062, nil, nil
			for k = 0, 5 do
				local t = k / 5
				local bend = if k == 0 or k == 5 then 0 else 1
				local at0 = ground(from[1] + (to[1] - from[1]) * t + bend * g:NextNumber(-1, 1) * from[1] * 0.02, from[2] + turn * t + bend * g:NextNumber(-0.02, 0.02)) + Vector3.new(0, 0.55, 0)
				if last then
					local along = (at0 - last) * Vector3.new(1, 0, 1)
					local side = Vector3.new(along.Z, 0, -along.X).Unit * wide * g:NextNumber(0.35, 1.3)
					lastSide = lastSide or side * 0.4
					table.insert(list, { last + lastSide, at0 - side, at0 + side })
					table.insert(list, { last + lastSide, last - lastSide, at0 - side })
					lastSide = side
				end
				last = at0
			end
		end
		for i in radii do
			for j = 0, count - 1 do
				if g:NextNumber() < 0.62 then seam(net[i][j], net[i][(j + 1) % count]) end
				if net[i + 1] and g:NextNumber() < 0.72 then seam(net[i][j], net[i + 1][j]) end
			end
		end
		shapes[name] = meshFrom(list)
		task.wait()
	end
	-- Plates of ground, snapped off: flat irregular tops, ragged undersides.
	for i = 1, 4 do
		local sides, rim = g:NextInteger(6, 8), {}
		for k = 0, sides - 1 do
			local a = (k + g:NextNumber(-0.3, 0.3)) / sides * 2 * math.pi
			rim[k] = Vector3.new(math.cos(a), 0, math.sin(a) * g:NextNumber(0.6, 0.95)) * g:NextNumber(0.38, 0.52)
		end
		local list, root = {}, Vector3.new(g:NextNumber(-0.1, 0.1), -0.27, g:NextNumber(-0.1, 0.1))
		for k = 0, sides - 1 do
			local a, b = rim[k], rim[(k + 1) % sides]
			local lowA = a * 0.9 - Vector3.yAxis * (0.09 + 0.09 * math.abs(math.noise(k * 1.7, i * 3.1)))
			local n2 = (k + 1) % sides
			local lowB = b * 0.9 - Vector3.yAxis * (0.09 + 0.09 * math.abs(math.noise(n2 * 1.7, i * 3.1)))
			for _, f in { { Vector3.new(0, 0.03, 0), b, a }, { a, b, lowB }, { a, lowB, lowA }, { lowA, lowB, root } } do table.insert(list, f) end
		end
		shapes["Plate" .. i] = meshFrom(list)
	end
	-- A run of melted stone: heavy at the bottom, a thread at the top.
	shapes.Drip = meshFrom(surface(10, 12, function(u, v)
		local a = -(u % 1) * 2 * math.pi
		local w = 0.5 * math.sin(math.pi * v ^ 2.2) ^ 0.8 + 0.05 * math.sin(math.pi * v)
		return Vector3.new(math.cos(a) * w, 0.5 - v, math.sin(a) * w)
	end), true)
	print("Seer space shapes ready")
end)

-- Big standing things near the middle that the blast can break.
local function targets()
	local params = OverlapParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { holder }
	local list = {}
	for _, p in workspace:GetPartBoundsInRadius(SPOT, 70, params) do
		if p:IsA("Part") and p.Anchored and p.Size.Y > 7 and p.Size.Y < 80 and #list < 12 then table.insert(list, p) end
	end
	return list
end

-- Molten rock losing its heat: white, gold, red, then black.
local function magma(t)
	local stops = { "#fff6d8", "#ffc048", "#ff5a1c", "#a01428", "#1c1018" }
	local k = math.clamp(t, 0, 0.999) * 4
	return hex(stops[math.floor(k) + 1]):Lerp(hex(stops[math.floor(k) + 2]), k % 1)
end

-- What a star does to a stone pillar: the cap is gone, the top is melted to a slope, and the
-- side that faced it is eaten away. The back still stands. Shaped early, shown at the blast.
local melted = {}
local function melt(part)
	local key = `{part.CFrame} {part.Size}`
	if melted[part] and melted[part].key == key then return end
	melted[part] = { key = key }
	local size, up = part.Size, part.CFrame.YVector
	local wide = math.max(size.X, size.Z)
	local toward = (SPOT - part.Position) * Vector3.new(1, 0, 1)
	local face = if toward.Magnitude > 1 then toward.Unit else Vector3.zAxis
	local side = face:Cross(up)
	local tip = part.Position + up * size.Y / 2
	local char = part.Color:Lerp(Color3.new(0.05, 0.03, 0.04), 0.82)
	local tools = {}
	local function tool(shape, dims, cf)
		local b = Instance.new("Part")
		b.Shape, b.Anchored, b.Size, b.CFrame, b.Color, b.Material = shape, true, dims, cf, char, part.Material
		table.insert(tools, b)
	end
	tool(Enum.PartType.Block, Vector3.new(3, 3, 3) * wide, CFrame.lookAt(tip - up * size.Y * rng:NextNumber(0.1, 0.2), tip - up * size.Y * 0.15 + face)
		* CFrame.Angles(-rng:NextNumber(0.45, 0.8), 0, rng:NextNumber(-0.25, 0.25)) * CFrame.new(0, 1.5 * wide, 0))
	for i = 1, 15 do -- one long hollow, deeper toward the top where it was hottest; bites overlap so no pattern shows
		local h = (i + rng:NextNumber(-0.4, 0.4)) / 15
		local across = wide * (0.62 + 0.5 * h) * rng:NextNumber(0.85, 1.2)
		tool(Enum.PartType.Ball, Vector3.one * across, CFrame.new(part.Position + up * size.Y * (h * 0.84 - 0.34) + face * wide * (0.66 - 0.16 * h) + side * wide * (0.24 * math.sin(i * 1.9) + rng:NextNumber(-0.1, 0.1))))
	end
	local ok, pieces = pcall(GeometryService.SubtractAsync, GeometryService, part, tools, {
		CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false,
	})
	if not ok or not pieces[1] then return end
	local piece = pieces[1]
	piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = true, false, false, false, true
	local caps, params = {}, OverlapParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { holder, part }
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(tip), Vector3.new(wide * 1.5, 2.5, wide * 1.5), params) do
		if p:IsA("Part") and p.Anchored and p.Size.Magnitude < wide * 3 then table.insert(caps, p) end
	end
	melted[part] = { key = key, piece = piece, caps = caps, face = face, side = side, wide = wide }
end
local function showMelted(part, life)
	local m = melted[part]
	if not m or not m.piece or m.key ~= `{part.CFrame} {part.Size}` then return end
	local piece = m.piece:Clone()
	piece.Parent = holder
	local gone = { part, table.unpack(m.caps) }
	for _, p in gone do show(p, 1) end
	anim(life - 1.6, 1.6, function(t)
		for _, p in gone do show(p, 1 - t) end
		if t >= 1 then piece:Destroy() end
	end)
	for i = 1, if shapes.Drip then 7 else 0 do
		local d = shapes.Drip:Clone()
		local long, x, from = rng:NextNumber(1.6, 4.4), rng:NextNumber(-0.38, 0.38), rng:NextNumber(-0.05, 0.3)
		local slide, cools = part.Size.Y * rng:NextNumber(0.12, 0.34), rng:NextNumber(2.6, 4.6)
		d.Material, d.Size = Enum.Material.Neon, Vector3.new(0.7, long, 0.5) * rng:NextNumber(0.7, 1.3)
		d.Parent = holder
		anim(0, life - 0.8, function(t)
			local age = t * (life - 0.8)
			d.Color = magma(age / cools)
			d.CFrame = CFrame.lookAlong(part.Position + part.CFrame.YVector * (part.Size.Y * from - slide * (1 - math.exp(-age * 0.9))) + m.face * m.wide * 0.27 + m.side * m.wide * x, m.face)
			d.Transparency = math.clamp((t - 0.85) / 0.15, 0, 1)
			if t >= 1 then d:Destroy() end
		end)
	end
end

-- The ground itself. Everything rises when the shock reaches it and sinks back when it heals.
local function devastate(stay, D)
	local HEAL = 2.8
	local function piece(name, colour, material, reflect)
		if not shapes[name] then return end
		local p = shapes[name]:Clone()
		p.Color, p.Material, p.Reflectance = hex(colour), material, reflect or 0
		p.Parent = holder
		return p, p.Size
	end
	local base = SPOT * Vector3.new(1, 0, 1)
	local function height(age) -- throws itself up a little too far, then settles
		local rise = 1 - math.exp(-age * 5) * math.cos(age * 6)
		local sink = math.clamp((age - stay) / HEAL, 0, 1)
		return math.max(rise * (1 - sink * sink * (3 - 2 * sink)), 0.002)
	end
	for _, w in { { "Crater", "#352c3a", Enum.Material.Slate, 0 }, { "Glass", "#0c0812", Enum.Material.SmoothPlastic, 0.22 }, { "SeamIn", "#ffffff", Enum.Material.Neon, 0, 10 }, { "SeamOut", "#ffffff", Enum.Material.Neon, 0, 8.5 } } do
		local p, size = piece(w[1], w[2], w[3], w[4])
		if p then
			anim(0, stay + HEAL, function(t)
				local age = t * (stay + HEAL)
				local y = height(age)
				p.Size = size * Vector3.new(1, y, 1)
				p.CFrame = CFrame.new(base) -- a baked mesh keeps its own origin, so the ground stays on the ground
				p.Transparency = math.clamp((age - stay) / HEAL * 1.4 - 0.4, 0, 1)
				if w[5] then p.Color = magma(age / w[5]) end
				if t >= 1 then p:Destroy() end
			end)
		end
	end
	-- Plates of ground heaved up and out along the wall, biggest near the crest.
	for i = 1, 64 do
		local a, out = (i + rng:NextNumber(-0.45, 0.45)) / 64 * 2 * math.pi, 168 + 150 * rng:NextNumber() ^ 0.8
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p, size = piece("Plate" .. rng:NextInteger(1, 4), "#3e3444", Enum.Material.Slate)
		if not p then break end
		p.Color = p.Color:Lerp(hex("#1a141e"), rng:NextNumber(0, 0.7))
		p.CastShadow = true
		local big = 14 + 46 * rng:NextNumber() ^ 1.6 * math.clamp((out - 140) / 130, 0.3, 1)
		p.Size = size * big
		local up = math.clamp((out - 150) / 140, 0, 1)
		local y = 52 * up ^ 2 * (3 - 2 * up) * (if out > 290 then 0.82 else 1)
		local lean = CFrame.lookAlong(base + dir * out, dir) * CFrame.Angles(rng:NextNumber(0.5, 1.15), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.35, 0.35))
		local wait = (out - 60) / 620
		anim(wait, stay + HEAL - wait, function(t)
			local age = t * (stay + HEAL - wait)
			local k = height(age)
			p.CFrame = lean.Rotation + lean.Position + Vector3.yAxis * ((y + big * 0.16) * k - big * 0.6 * (1 - k))
			if t >= 1 then p:Destroy() end
		end)
	end
	-- And the pieces that never came straight back down: slow, huge, tumbling, on fire underneath.
	for i = 1, 30 do
		local p, size = piece("Plate" .. rng:NextInteger(1, 4), "#2a2230", Enum.Material.Slate)
		if not p then break end
		local a = rng:NextNumber(0, 2 * math.pi)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		if dir:Dot(D) < -0.35 then dir = -dir end -- none into the lens
		local big, start = 7 + 26 * rng:NextNumber() ^ 2, base + dir * rng:NextNumber(70, 190)
		local speedUp, speedOut, drop, axis = rng:NextNumber(70, 150), rng:NextNumber(20, 95), 42, rng:NextUnitVector()
		p.Size = size * big
		if i <= 12 then
			local tail = emitter(p, with(sheet("SmokeB"), { Rate = 16, Lifetime = range(0.9, 1.5), Speed = range(1, 4), LightEmission = 0.3, LightInfluence = 0.2, Brightness = 1.6, Rotation = range(-30, 30),
				Color = cs({ 0, "#ffd080" }, { 0.2, "#ff5a40" }, { 0.5, "#4a3050" }, { 1, "#1a1420" }), Size = ns({ 0, big * 0.35 }, { 1, big * 0.9 }), Transparency = ns({ 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 }) }))
			tail.Enabled = true
		end
		local dur = 2 * speedUp / drop
		-- Find where it comes down on the crater, so its boom and dust happen there and then.
		for age = speedUp / drop, dur, 0.03 do
			local here = start + dir * speedOut * age + Vector3.yAxis * (speedUp * age - drop / 2 * age * age - 4)
			local out = ((here - base) * Vector3.new(1, 0, 1)).Magnitude
			local up, down = math.clamp((out - 150) / 140, 0, 1), math.clamp((560 - out) / 270, 0, 1)
			if here.Y <= 58 * (if out < 290 then up ^ 2 * (3 - 2 * up) else down ^ 2.2) or age + 0.03 > dur then
				dur = age
				local size01 = math.clamp((big - 7) / 26, 0, 1)
				local land = 0.04 + age
				sound(land, if i % 2 == 0 then "RockA" else "RockB", if i % 2 == 0 then 0.08 else 0.2, 1.1, 0.22 + 0.3 * size01, { Rate = (0.95 - 0.5 * size01) * rng:NextNumber(0.9, 1.1), Fall = 0.3, At = here })
				if size01 > 0.25 then sound(land + 0.02, "Thud", 0, 1.6, 0.5 + 0.55 * size01, { Rate = rng:NextNumber(0.6, 0.85), High = 400, Fall = 0.5, At = here }) end
				at(land, function()
					puffs({ "SmokeA", "SmokeB" }, here, big * 0.5, 4, { LightEmission = 0.05, LightInfluence = 0.6, Brightness = 1, Lifetime = range(1.2, 2.2), Speed = range(6, 16), Drag = 2, RotSpeed = range(-20, 20),
						Color = cs({ 0, "#8a7088" }, { 1, "#2c2430" }), Size = ns({ 0, big * 0.5 }, { 0.3, big * 1.4, big * 0.3 }, { 1, big * 2.2, big * 0.4 }), Transparency = ns({ 0, 0.35 }, { 0.4, 0.6 }, { 1, 1 }) })
				end)
				break
			end
		end
		anim(0.04, dur, function(t)
			local age = t * dur
			p.CFrame = CFrame.new(start + dir * speedOut * age + Vector3.yAxis * (speedUp * age - drop / 2 * age * age - 4)) * CFrame.fromAxisAngle(axis, age * 26 / big)
			if t >= 1 then p:Destroy() end
		end)
	end
end

function effects.supernova()
	local C = SPOT + Vector3.new(0, 46, -20) -- where it all happens
	local G = CFrame.new(SPOT + Vector3.new(0, 128, -170)) * CFrame.Angles(math.rad(38), 0, math.rad(-12)) -- the galaxy
	local IGNITE, BURST, SPIN, FALL, SILENCE, BANG, DONE = 1.3, 2.8, 5.3, 7.3, 8.75, 9.2, 15.2
	local middle = CFrame.new(C)
	local core = anchor(middle)
	local c = Instance.new("Attachment")
	c.Parent = core
	keep()

	-- Where the player stands, and which way the show is from there.
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local P = if root then root.Position else SPOT + Vector3.new(0, 3, 45)
	local flat = (SPOT - P) * Vector3.new(1, 0, 1)
	local D = if flat.Magnitude > 2 then flat.Unit else -Vector3.zAxis
	local R, Y = D:Cross(Vector3.yAxis), Vector3.yAxis

	-- Shots
	film(0, IGNITE, function(t)
		return CFrame.lookAt(P - D * (13 - 3 * ease(t)) + R * 4 - Y * 1.6, P + D * 20 + Y * (13 + 9 * ease(t))), 74 - 6 * t
	end)
	film(IGNITE, BURST - IGNITE, function(t)
		local a = math.rad(-38 + 30 * t)
		return CFrame.lookAt(C - (D * math.cos(a) + R * math.sin(a)) * (66 - 20 * t) + Y * (13 - 8 * t), C - Y * 5), 58 - 10 * t ^ 3
	end)
	film(BURST, 0.95, function(t)
		return CFrame.lookAt(P - D * 24 + R * 9 + Y * 2, C - Y * 10), 78 + 14 * ease(t)
	end)
	film(BURST + 0.95, SPIN - BURST - 0.95, function(t)
		local k = ease(t)
		local from = P - D * (9 + 62 * k) - R * (3 + 16 * k) + Y * (-1.4 + 17 * k)
		return CFrame.lookAt(from, (P + D * 30 + Y * 22):Lerp(P + D * 90 + Y * 50, k)), 88 - 14 * k
	end)
	-- No cut from here to the black hole: one move that starts where the last shot ended.
	film(SPIN, FALL - SPIN, function(t)
		local k = ease(t)
		local from = (P - D * 71 - R * 19 + Y * 15.6):Lerp(C - D * 128 + R * 26 + Y * 4, k)
		return CFrame.lookAt(from, (P + D * 90 + Y * 50):Lerp(C, k)), 74 - 8 * k
	end)
	film(FALL, SILENCE - FALL, function(t)
		return CFrame.lookAt(C - D * (128 - 74 * t ^ 2.2) + R * (26 - 20 * t) + Y * (4 - 10 * t), C), 66 + 16 * t ^ 3
	end)
	film(SILENCE, BANG + 2.5 - SILENCE, function(t)
		local k = 1 - (1 - t) ^ 2.2
		return CFrame.lookAt(P - D * (48 + 40 * k) + R * (22 + 12 * k) - Y * (1.9 - 0.9 * k), C + Y * (6 + 20 * k)), 84 - 6 * k -- low, so the floor line is thin
	end)
	anim(DONE - 0.4, 0.4, function(t) cover.BackgroundColor3, cover.BackgroundTransparency = Color3.new(0, 0, 0), 1 - t end)
	film(BANG + 2.5, DONE - BANG - 2.5, function(t) -- what it did to the place
		-- Starts among the ruins, then climbs out over the wall until the whole wound is in view.
		local k = ease(t)
		return CFrame.lookAt((P - D * 22 - R * 11 + Y * 13):Lerp(SPOT - D * 285 - R * 45 + Y * 150, k ^ 1.15), (SPOT + Y * 9):Lerp(SPOT + D * 70 + Y * 20, k)), 76 - 6 * k
	end)
	at(DONE, function() freeCamera() normalWorld() end)
	anim(DONE + 0.03, 0.6, function(t) cover.BackgroundTransparency = ease(t) end)

	local HALL = { "AudioReverb", { DecayTime = 5, WetLevel = 0, DryLevel = -8 } }
	-- What is heard. One line per thing seen; levels and hit times come from measure_sounds.luau.
	-- 1. Stars come loose, stones scrape free, and the pull inhales until the star lights.
	sound(0, "Glitter", 0.2, 3, 0.14, { Rate = 0.8, Fall = 1 })
	sound(0.35, "StoneSlide", 0.3, 2, 0.2, { Rate = 0.6, Rise = 0.5, Fall = 1.2 })
	sound(0, "Suction", 1.75, 2.94, 0.5, { Rise = 0.5, Fall = 0.08 }) -- stops a breath early, so the light lands in a gap
	-- 2. It ignites (snap, thud, roar), then is squeezed to a point: a rising scrape that stops dead.
	sound(IGNITE, "Arc", 0.42, 1, 1.5, { Low = 3000, Fall = 0.4 })
	sound(IGNITE, "Thud", 0, 1.6, 1.4, { Rate = 0.8, High = 300, Fall = 0.5 })
	sound(IGNITE + 0.01, "Engine", 0.22, 1.6, 0.45, { Rate = 0.75, Bend = 1.1, Low = 90, Fall = 0.35 })
	sound(BURST - 0.87, "Squeeze", 1.2, 2.07, 0.5, { Low = 300, Rise = 0.2 })
	-- 3. The void rushes out; the burning rim is loudest as it passes the camera.
	sound(BURST, "DeepPass", 2.3, 4.6, 0.38, { High = 500, Fall = 1.4 })
	sound(BURST, "Comet", 0.4, 2.6, 0.55, { Low = 200, Fall = 1.4 })
	-- 4. Inside: almost nothing. A dull hollow, faint high air, and one soft bell for each ring of light.
	sound(BURST + 0.5, "Tunnel", 5, 10.45, 0.11, { High = 1200, Rise = 0.9 })
	sound(BURST + 0.5, "Forest", 2, 7.45, 1.1, { Low = 800, Rise = 0.9, Fx = { { "AudioFlanger", { Depth = 0.7, Rate = 0.2, Mix = 0.6 } } } })
	sound(BURST + 0.65, "GlitterLow", 0.45, 2.4, 0.13, { Rate = 0.5, High = 6000, Fall = 1, Ring = 3, Fx = { HALL } })
	sound(BURST + 1.7, "GlitterLow", 0.45, 2.4, 0.13, { Rate = 0.62, High = 6000, Fall = 1, Ring = 3, Fx = { HALL } })
	-- The galaxy spins up: a pass each time an arm sweeps round, so they crowd together with the picture.
	for i = 1, 4 do
		local rate = 0.55 + 0.17 * i
		sound(SPIN + (FALL - SPIN) * (i * math.pi / 13) ^ (1 / 3) - 0.42 / rate, "Swing", 0.3, 1.5, 0.18 + 0.08 * i, { Rate = rate, Fall = 0.3, Fx = { { "AudioFlanger", { Depth = 0.8, Rate = 0.6, Mix = 0.5 } } } })
	end
	sound(FALL - 2.52, "Build", 0.6, 3.35, 0.26, { Low = 60, Rise = 0.4 })
	-- 5. The black hole opens low, and swallows everything up to one instant.
	sound(FALL - 0.1, "Boom", 0, 0.95, 0.2, { Rate = 0.55, High = 200, Fall = 0.5 })
	sound(FALL - 0.15, "Drone", 2.2, 3.55, 0.8, { Rate = 1.1, Bend = 0.55, Rise = 0.3, Fx = { { "AudioDistortion", { Level = 0.45 } } } }) -- everything falling in slides down in pitch
	sound(SILENCE - 1.55, "Suction", 1.2, 3.06, 0.6, { Rate = 1.2, Rise = 0.3 })
	sound(SILENCE - 1.4, "HardEnd", 2.59, 3.99, 0.55, { Low = 500, Rise = 0.3 })
	-- 6. Real silence, cut in a thirtieth of a second so it does not click.
	anim(SILENCE - 0.03, 0.03, function(t) bus.Volume = 1 - t end)
	at(SILENCE + 0.02, hush)
	-- 7. The blast: a bright crack, the body, the weight. Three jobs, three different ranges.
	sound(BANG, "Strike", 0.09, 0.85, 1.1, { Rate = 0.75, Low = 900, Fall = 0.3, Ring = 4, Fx = { { "AudioDistortion", { Level = 0.4 } }, { "AudioReverb", { DecayTime = 4.5, WetLevel = -9, DryLevel = 0 } } } })
	sound(BANG + 0.005, "Arc", 0.42, 1.3, 1.4, { Low = 2500, Fall = 0.6 })
	sound(BANG + 0.015, "Quake", 0, 7, 1.3, { Low = 110, Fall = 3.5 })
	sound(BANG + 0.03, "Boom", 0, 4, 0.7, { Rate = 0.95, Bend = 0.5, High = 220, Fall = 1.5 })
	sound(BANG + 0.15, "Glitter", 0.45, 3, 0.16, { Rate = 0.7, Low = 3000, Fall = 1.5, Ring = 2, Fx = { { "AudioEcho", { DelayTime = 0.19, Feedback = 0.5, WetLevel = -4 } } } }) -- the stars it throws out
	-- 8. The ground is thrown up, splits, melts and glows. Each falling slab brings its own boom (devastate).
	sound(BANG + 0.2, "Avalanche", 0.16, 6, 0.42, { Low = 250, Rise = 0.1, Fall = 3 })
	sound(BANG + 0.55, "Cracking", 1.2, 5, 0.32, { Low = 400, Fall = 1.8 })
	sound(BANG + 2.3, "Comet", 1.5, 3.6, 0.16, { Rate = 0.6, Low = 2500, Rise = 0.8, Fall = 1.4 }) -- pillars dripping
	sound(BANG + 2.2, "Lava", 2, 9.3, 0.11, { High = 900, Rise = 1.4, Fall = 2.8 })
	-- 9. It heals: stone drags back down, and settles as the pillars and the floor become whole.
	local HEALS = DONE + 0.7
	sound(HEALS, "StoneSlide", 0.4, 2.45, 0.28, { Rate = 0.72, Rise = 0.4, Fall = 0.5 })
	sound(HEALS, "Rumble", 0.5, 3.3, 0.24, { Rise = 0.4, Fall = 0.8 })
	sound(HEALS + 2.4, "RockB", 0.2, 0.7, 0.2, { Rate = 0.7, Fall = 0.2 })
	sound(HEALS + 2.75, "RockA", 0.08, 0.22, 0.3, { Rate = 0.45, High = 1500, Fall = 0.1 })

	-- 1. The sky goes dark and little stars come loose, winding inward faster and faster.
	anim(0, 1.5, function(t)
		grade.Brightness, grade.Saturation = -0.04 * t, 0.12 * t
	end)
	for i, colour in { "#ffffff", "#8ab8ff", "#ff9ae0" } do
		for k = 0, 1 do
			local tilt = middle * CFrame.Angles(i * 1.3 + k, k * 2, i * 0.7)
			actor("Stars" .. i, colour, 0.12 * i + 0.75 * k, 2.35 - 0.2 * i, function(t)
				return 105 * (1 - t ^ 2.6) + 3, tilt * CFrame.Angles(0, 6.5 * t ^ 2.6 + 0.4 * t, 0), math.clamp(1 - t * 6, 0, 1)
			end)
		end
	end
	burst(anchor(middle, Vector3.new(230, 90, 200)), { Texture = tex("Flash"), Count = 130, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Lifetime = range(0.7, 2.2), Speed = range(0.5, 2), Brightness = 3, LightEmission = 1, Rotation = range(0, 0), Color = cs({ 0, "#a8c8ff" }, { 0.5, "#ffffff" }, { 1, "#ffb0e8" }),
		Size = ns({ 0, 0 }, { 0.25, 1.9, 1.2 }, { 0.45, 0.9, 0.5 }, { 0.7, 2.1, 1.3 }, { 1, 0 }) })
	light(SPOT + Y * 16, "#8a78ff", 2.6, 60, 0, IGNITE, function(t) return t end)
	local shell = anchor(middle, Vector3.one * 110)
	local pull = emitter(shell, { Texture = tex("Spark"), Rate = 230, Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(52, 66), Lifetime = range(0.7, 0.8),
		Size = ns({ 0, 0 }, { 0.5, 2.4, 1 }, { 1, 0.4 }), Brightness = 6, LightEmission = 1, Color = cs({ 0, "#7a58ff" }, { 0.6, "#8ad0ff" }, { 1, "#ffffff" }) })
	pull.Enabled = true
	at(1.9, function() pull.Enabled = false end)

	-- Stones lift off the ground, hang in the void, and are the first things to fall in.
	for i = 1, if #rockShapes > 0 then 46 else 0 do
		local rock = rockShapes[rng:NextInteger(1, #rockShapes)]:Clone()
		rock.Size *= 0.35 + 2.6 * rng:NextNumber() ^ 3
		rock.Material, rock.CastShadow = Enum.Material.Slate, true
		rock.Color = Color3.fromHSV(0.7, 0.12, rng:NextNumber(0.28, 0.5))
		rock.Parent = holder
		local a, out = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(8, 62)
		local start = Vector3.new(SPOT.X + math.cos(a) * out, -1.5, SPOT.Z + math.sin(a) * out)
		local lift, axis, spin, wait = rng:NextNumber(5, 34), rng:NextUnitVector(), rng:NextNumber(0.4, 1.6), rng:NextNumber(0.3, 1.3)
		local gone = FALL + 0.1 + out / 62 * 0.75
		anim(wait, gone + 0.55 - wait, function(t)
			local age = t * (gone + 0.55 - wait)
			local up = lift * (1 - math.exp(-age * 0.75)) + 0.6 * math.sin(age * 1.2 + i)
			local here = start + Y * up
			local k = math.clamp((age + wait - gone) / 0.55, 0, 1) ^ 2
			if k > 0 then
				local arm = CFrame.Angles(0, k * 2.6, 0):VectorToWorldSpace(here - C) * (1 - k)
				here = C + arm
			end
			rock.CFrame = CFrame.new(here) * CFrame.fromAxisAngle(axis, age * spin * (1 + k * 12))
			if t >= 1 then rock:Destroy() end
		end)
	end

	-- 2. One of them ignites. It breathes, swells, then is squeezed to a point.
	local function sun(t) -- its radius
		local grow = 1 - (1 - math.min(t / 0.3, 1)) ^ 3
		return 9 * grow * (1 + 0.045 * math.sin(t * 34)) * (1 + 0.25 * t) * math.clamp((1 - t) / 0.17, 0, 1) ^ 0.6 + 0.5
	end
	local LIFE = BURST - IGNITE + 0.06
	local faceA, faceB = board(middle, "Sun", 1.5, false, 0), board(middle, "Sun", 1.5, false, 1)
	local orb = anchor(middle) -- solid middle, so nothing shows through
	orb.Shape, orb.Material, orb.Color = Enum.PartType.Ball, Enum.Material.Neon, hex("#ff9a38")
	anim(IGNITE, LIFE, function(t)
		orb.Transparency = 0
		orb.Size = Vector3.one * 1.8 * sun(t)
		-- The picture sits just in front of the ball. Two moments of the same surface blend, so it boils.
		local front = CFrame.new(C + (workspace.CurrentCamera.CFrame.Position - C).Unit * sun(t))
		faceA.set(sun(t) * 2.15, 0, 0, front)
		faceB.set(sun(t) * 2.16, 0.5 + 0.5 * math.cos(t * 11), 0, front)
		if t >= 1 then orb:Destroy() faceA.part:Destroy() faceB.part:Destroy() end
	end)
	local corona = board(middle, "Glow", 1.8, false)
	corona.tint("#ff9a40")
	anim(IGNITE, LIFE, function(t)
		corona.set(sun(t) * 8, 0.05, t * 40)
		if t >= 1 then corona.part:Destroy() end
	end)
	at(IGNITE, function()
		burst(c, { Texture = tex("Flash"), Lifetime = range(0.2), Brightness = 4, LightEmission = 1, ZOffset = 12, Rotation = range(0, 360),
			Color = cs({ 0, "#ffd890" }, { 1, "#ff7a20" }), Size = ns({ 0, 20 }, { 0.3, 62 }, { 1, 30 }), Transparency = ns({ 0, 0 }, { 0.4, 0.3 }, { 1, 1 }) })
		sparks(c, 80, cs({ 0, "#fffbe0" }, { 0.4, "#ffb040" }, { 1, "#ff3a60" }), 150, { SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.zero })
		puffs({ "NebB" }, C, 12, 4, { LightEmission = 1, Brightness = 0.22, Lifetime = range(1.1, 1.4), Speed = range(1, 5), RotSpeed = range(-40, 40),
			Color = cs({ 0, "#ffd8a0" }, { 1, "#ff8048" }), Size = ns({ 0, 18 }, { 0.4, 34, 5 }, { 1, 8 }), Transparency = ns({ 0, 0.3 }, { 0.8, 0.4 }, { 1, 1 }) })
		punch(0, 2.6, 0.5)
		anim(0, 0.3, function(t) cover.BackgroundColor3, cover.BackgroundTransparency = hex("#ff8a30"), 0.6 + 0.4 * t end)
	end)
	-- The star lights the arena from above.
	for i = 1, 3 do
		light(SPOT + Vector3.new(math.cos(i * 2.1) * 20, 18, math.sin(i * 2.1) * 20), "#ffb868", 7, 58, IGNITE, LIFE, function(t) return sun(t) / 11 end)
	end
	anim(IGNITE + 0.5, LIFE - 0.5, function(t) shake = 0.9 * t * t end)

	-- 3. The void rushes out: a ball of night with a burning rim, past the camera and gone.
	local swallowed = false
	local night = anchor(middle)
	night.Shape, night.Material, night.Color, night.Size = Enum.PartType.Ball, Enum.Material.Neon, hex("#07021a"), Vector3.one * 0.05
	local function edge(t) return 10 + 330 * t ^ 1.7 end
	anim(BURST, 0.75, function(t)
		local r = edge(t)
		night.Transparency = if swallowed then 1 else 0
		night.Size = Vector3.one * math.min(r * 2, 2000)
		if not swallowed and r > (workspace.CurrentCamera.CFrame.Position - C).Magnitude * 0.86 - 4 then
			swallowed = true
			voidWorld()
			grade.Brightness, grade.Saturation, grade.TintColor = 0, 0.1, Color3.new(1, 1, 1)
			anim(0, 0.45, function(k)
				cover.BackgroundColor3, cover.BackgroundTransparency = hex("#fff0e0"):Lerp(hex("#5a18b0"), math.min(k * 3, 1)), math.clamp((k - 0.25) / 0.75, 0, 1) -- solid at first: a new sky takes a few frames to appear
				blur.Size = 16 * die(k)
			end)
			punch(0, 5, 0.8)
		end
		if t >= 1 then night:Destroy() end
	end)
	for i, rim in { { "#ffffff", 1.012 }, { "#ff60d0", 1.024 }, { "#7a40ff", 1.045 } } do
		actor("Rim", rim[1], BURST, 0.75, function(t) return edge(t) * rim[2], middle, if swallowed then 1 else ({ 0, 0.25, 0.5 })[i] end)
	end
	local inside = board(middle, "Galaxy", 4, false)
	for i, torn in { { "Remnant", 3.1, "#ff9a50", 3 }, { "RemnantB", 3.5, "#ff50c8", 2.4 } } do -- the edge burns and tears as it runs
		local fire = board(middle, torn[1], torn[4], false, i)
		fire.tint(torn[3])
		anim(BURST, 0.75, function(t)
			fire.set(edge(t) * torn[2], if swallowed then 1 else 0, i * 90 + t * 60)
			if t >= 1 then fire.part:Destroy() end
		end)
	end
	at(BURST, function()
		sparks(c, 150, cs({ 0, "#ffffff" }, { 0.5, "#a0d0ff" }, { 1, "#ff70d8" }), 420, { SpreadAngle = Vector2.new(180, 180), Lifetime = range(0.5, 1.1), Acceleration = Vector3.zero,
			Size = ns({ 0, 3 }, { 0.4, 8, 3 }, { 1, 0 }) })
	end)
	anim(BURST, 0.75, function(t)
		local r, eye = edge(t), workspace.CurrentCamera.CFrame.Position
		inside.set(r * 1.95, if swallowed then 1 else 0, 30 + t * 50, CFrame.new(C + (eye - C).Unit * r * 1.15))
		if t >= 1 then inside.part:Destroy() end
	end)
	for i = 1, 3 do -- stars carried on its skin
		actor("Stars" .. i, "#ffffff", BURST, 0.75, function(t) return edge(t) * 1.04, middle * CFrame.Angles(i, i, 0), if swallowed then 1 else 0 end)
	end

	-- 4. The void: a galaxy turning over the player's head, everything drifting.
	local OPEN = BURST + 0.45
	local HANG = SILENCE - 0.15 - OPEN
	local fallAt = (FALL - OPEN) / HANG
	local spinAt = (SPIN - OPEN) / HANG
	-- Size, place, turn, and how far each stage is. It hangs, spins faster and faster while it
	-- squeezes into a white-hot disk (s), and that disk is what the black hole is born from (k).
	local function galaxy(t)
		local s = math.clamp((t - spinAt) / (fallAt - spinAt), 0, 1)
		local k = math.clamp((t - fallAt) / (1 - fallAt), 0, 1)
		local bloomIn = 1 - (1 - math.min(t / 0.3, 1)) ^ 4
		return (0.35 + 0.65 * bloomIn) * (1 - 0.74 * s ^ 2.2) * (1 - k ^ 1.4), G:Lerp(middle * G.Rotation, ease(s)), t * 1.7 + 13 * s ^ 3 + 24 * k, s, k
	end
	local ember = board(middle, "Glow", 3, false) -- the core heating up, then swallowed by the hole
	ember.tint("#ffd8b0")
	anim(SPIN, FALL + 0.35 - SPIN, function(t)
		local heat2 = math.min(t / 0.85, 1) ^ 3
		local _, where = galaxy((SPIN + t * (FALL + 0.35 - SPIN) - OPEN) / HANG)
		ember.set((20 + 150 * heat2) * (1 - math.clamp((t - 0.85) / 0.15, 0, 1) ^ 2), 1 - 0.85 * heat2, 0, where)
		shake = 1.1 * heat2
		if t >= 1 then ember.part:Destroy() end
	end)
	at(SPIN + 0.5, function() -- light dragged off the rim, tighter and faster toward the end
		local wheel = anchor(middle * G.Rotation, Vector3.new(230, 4, 230))
		local drag = emitter(wheel, { Texture = tex("Spark"), Rate = 150, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(95, 170), Lifetime = range(0.45, 0.65),
			Size = ns({ 0, 0 }, { 0.5, 5, 3 }, { 1, 0.5 }), Brightness = 5, LightEmission = 1, Color = cs({ 0, "#5a70ff" }, { 0.6, "#ff90dc" }, { 1, "#fff0d0" }) })
		drag.Enabled = true
		at(FALL - SPIN - 0.7, function() drag.Enabled = false end)
		at(FALL - SPIN + 0.6, function() wheel:Destroy() end)
	end)
	for i, layer in { { "Galaxy", 470, 0, 0.05, 2.1 }, { "Galaxy", 440, 7, 0.6, 1.6 }, { "Galaxy", 440, -7, 0.6, 1.6 } } do
		local disk = board(G, layer[1], layer[5], true)
		anim(OPEN, HANG, function(t)
			local scale, where, turn, s = galaxy(t)
			disk.bright(layer[5] * (1 + 1.6 * s ^ 3))
			disk.set(layer[2] * scale, 1 - (1 - layer[4]) * math.min(t * 7, 1), 0, where * CFrame.Angles(0, turn, 0) * CFrame.new(0, layer[3] * scale, 0))
			if t >= 1 then disk.part:Destroy() end
		end)
	end
	for name, colour in { ArmBlue = "#b8d4ff", ArmPink = "#ff6ab8", ArmGold = "#ffe0a0" } do
		actor(name, colour, OPEN, HANG, function(t)
			local scale, where, turn = galaxy(t)
			return 235 * scale, where * CFrame.Angles(0, turn, 0), 1 - math.min(t * 7, 1)
		end)
	end
	-- Stars at every depth around the player, so moving the camera moves them past each other.
	for i, colour in { "#ffffff", "#a8c8ff", "#ffc0e8" } do
		actor("Stars" .. i, colour, OPEN, HANG, function(t)
			local _, _, _, s, k = galaxy(t)
			return 190 * (1 - k ^ 2.2), CFrame.new((P + Y * 20):Lerp(C, k)) * CFrame.Angles(0.3 * i, 0.12 * t + 1.6 * s ^ 3 + 5 * k, 0), 0 -- the whole sky starts turning with it
		end)
	end
	for i, colour in { "#6a9cff", "#ff80d8", "#8a70ff" } do
		light(if i == 1 then P + Y * 12 - D * 8 else SPOT + R * (if i == 2 then -30 else 30) + Y * 22 + D * -14, colour, 3.2, 60, OPEN, SILENCE - OPEN, function(t) return math.min(t * 6, 1) end)
	end
	at(OPEN, function()
		local wide = anchor(CFrame.new(P + D * 60 + Y * 50), Vector3.new(320, 90, 160))
		local streaks = emitter(wide, { Texture = tex("Spark"), Rate = 5, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Bottom, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(130, 210), Lifetime = range(0.5, 0.9),
			Acceleration = Vector3.new(160, 0, 0), Squash = ns({ 0, 1.2 }, { 1, 1.2 }), Size = ns({ 0, 0 }, { 0.3, 11 }, { 1, 0 }), Brightness = 7, LightEmission = 1,
			Color = cs({ 0, "#ffffff" }, { 0.5, "#a8d8ff" }, { 1, "#ff80e0" }) })
		streaks.Enabled = true
		at(FALL - OPEN - 0.3, function() streaks.Enabled = false end)
		at(FALL - OPEN + 1.5, function() wide:Destroy() end)
		-- Gas hanging far out on both sides.
		for i, side in { -1, 1, -1, 1 } do
			puffs({ if i % 2 == 0 then "NebA" else "NebB" }, P + D * (80 + 40 * i) + R * side * (110 + 22 * i) + Y * (i * 16 - 34), Vector3.new(190, 60, 150), 6, {
				Rotation = range(-20, 20), Squash = ns({ 0, -0.9, 0.5 }, { 1, -1.1, 0.5 }),
				LightEmission = 1, Brightness = 0.15, Lifetime = range(FALL - OPEN + 1), Own = 0.85, RotSpeed = range(-4, 4), Speed = range(0.5, 2),
				Color = cs({ 0, "#a088ff" }, { 1, "#ff80c8" }), Size = ns({ 0, 50, 10 }, { 1, 74, 10 }), Transparency = ns({ 0, 1 }, { 0.12, 0.6 }, { 0.85, 0.65 }, { 1, 1 }) })
		end
	end)
	-- Rings of light spread over the nothing they are standing on.
	for i = 0, 1 do
		actor("Halo", "#9a78ff", OPEN + 0.2 + i * 1.05, 1.9, function(t)
			return 2 + 44 * (1 - (1 - t) ^ 2), CFrame.new(P - Y * 2.9), 0.25 + 0.75 * t
		end)
	end

	-- 5. A black hole opens in the middle and everything winds into it.
	local hole = board(middle, "BlackHole", 1.7, false)
	anim(FALL - 0.25, SILENCE - FALL + 0.25, function(t)
		local grow = 1 - (1 - math.min(t / 0.45, 1)) ^ 3
		local shut = 1 - math.clamp((t - 0.86) / 0.14, 0, 1) ^ 2
		hole.set(165 * grow * (1 + 0.35 * t) * shut, 0, -14 + 5 * t)
		if t >= 1 then hole.part:Destroy() end
	end)
	at(FALL, function()
		local far2 = anchor(middle, Vector3.one * 170)
		local rush = emitter(far2, { Texture = tex("Spark"), Rate = 170, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Speed = range(150, 210),
			Lifetime = range(0.38, 0.45), Size = ns({ 0, 0 }, { 0.5, 7, 2 }, { 1, 1 }), Brightness = 6, LightEmission = 1, Color = cs({ 0, "#8a58ff" }, { 0.6, "#ff88d0" }, { 1, "#ffffff" }) })
		rush.Enabled = true
		at(SILENCE - FALL - 0.35, function() rush.Enabled = false end)
		at(2, function() far2:Destroy() end)
	end)
	anim(FALL, SILENCE - FALL, function(t)
		shake = 1.8 * t ^ 2
		Lighting.ExposureCompensation = 0.25 - 1.5 * t ^ 3
	end)

	-- 6. Nothing. One point of light, for just under half a second.
	at(SILENCE, function()
		shake = 0
		cover.BackgroundColor3, cover.BackgroundTransparency = Color3.new(0, 0, 0), 0
		dot.Visible = true
		deepWorld()
	end)
	anim(SILENCE, BANG - SILENCE, function(t)
		local where = workspace.CurrentCamera:WorldToViewportPoint(C)
		dot.Position = UDim2.fromOffset(where.X, where.Y)
		dot.Size = UDim2.fromOffset(3 + 3 * t + 26 * t ^ 14, 3 + 3 * t + 26 * t ^ 14)
	end)

	-- Shape the melted pillars in the quiet part, so the pieces are ready when the light comes.
	at(OPEN + 0.3, function()
		for _, part in targets() do
			task.spawn(melt, part)
		end
	end)

	-- 7. The supernova.
	at(BANG, function()
		dot.Visible = false
		grade.Brightness, grade.Saturation, grade.TintColor = 0, 0.22, Color3.new(1, 1, 1)
		anim(0, 0.24, function(t) cover.BackgroundColor3, cover.BackgroundTransparency = if t < 0.4 then hex("#ffffff") else hex("#0a0218"), if t < 0.4 then 0 else 0.45 + 0.55 * (t - 0.4) / 0.6 end)
		anim(0.1, 4.6, function(t) grade.Contrast, grade.Saturation = 0.2 * (1 - t), 0.4 * (1 - t) end)
		anim(0, 0.5, function(t) blur.Size = 14 * die(t) end)
		punch(0, 8, 2.4)
		-- White-hot heart that cools through gold and rose.
		local heart = anchor(middle)
		heart.Shape, heart.Material = Enum.PartType.Ball, Enum.Material.Neon
		anim(0, 0.32, function(t)
			heart.Transparency, heart.Color = t ^ 1.5, hex("#ffffff"):Lerp(hex("#ffb870"), t)
			heart.Size = Vector3.one * (10 + 34 * (1 - (1 - t) ^ 4)) * (1 - 0.6 * t ^ 2)
			if t >= 1 then heart:Destroy() end
		end)
		local glow = board(middle, "Glow", 1.6, false)
		glow.tint("#ffb050")
		anim(0, 1.1, function(t)
			glow.set(110 + 110 * (1 - (1 - t) ^ 3), 0.1 + 0.9 * math.min(t * 7, 1) ^ 0.5 * (0.85 + 0.15 * t), 0)
			if t >= 1 then glow.part:Destroy() end
		end)
		-- Spikes of light, two sets turning against each other.
		for i, colour in { "#fff4e0", "#ff7ad0", "#70c8ff" } do
			actor("Rays", colour, 0.02 * i, 0.2 + 0.07 * i, function(t)
				return 50 + 120 * (1 - (1 - t) ^ 4), middle * CFrame.Angles(i, i * 2 + 0.3 * t, i), 0.05 + 0.95 * t ^ 1.6
			end)
		end
		-- Shock fronts: soft and torn, tilted different ways, gone almost at once.
		for i, ring in { { 520, 0.42, 0.14, 0, 2.2, "#8fe0ff" }, { 420, 0.4, -0.6, 0.9, 1.8, "#ff70d8" } } do
			local front = board(middle, "Ring", ring[5], true)
			front.tint(ring[6])
			anim(0.05 * i, ring[2], function(t)
				front.set(20 + ring[1] * (1 - (1 - t) ^ 2.4), 0.6 + 0.4 * t, 0, middle * CFrame.Angles(ring[3], t, ring[4]))
				if t >= 1 then front.part:Destroy() end
			end)
		end
		-- The remnant: nested shells of glowing threads.
		for i, s in { { 1, 240, 1, 0, "RemnantB", 1.2 }, { 1, 430, 1.2, 70, "Remnant", 1.35 }, { 2, 340, 1, 200, "RemnantB", 1.5 }, { 2, 560, 1.2, 160, "Remnant", 1.5 }, { 1, 620, 0.9, 20, "RemnantB", 1.6 } } do
			local shellPic = board(middle, s[5], s[3], false, s[1])
			shellPic.tint(({ "#ffe89a", "#ffc8a0", "#ffa8f0", "#c8f0ff", "#ffc0e0" })[i]) -- a light wash: a strong one kills every other colour
			anim(0.03 * i, 6.2 + 0.15 * i, function(t)
				local size = s[2] * (0.12 + 0.88 * (1 - (1 - t) ^ 8)) * (1 + 0.16 * t)
				-- Drift back behind the arena (growing to match), so the ruins stand in front of the gas.
				local back = ease(math.clamp((t - 0.06) / 0.4, 0, 1))
				size *= 1 + 2.6 * back
				shellPic.bright(s[3] + 0.35 + 1.6 * (1 - t) ^ 50) -- white-hot first, then its own colours
				-- It climbs as it grows, so the floor never slices through its middle.
				shellPic.set(size, 0.08 + 0.92 * t ^ 2.1, s[4] + 9 * t, middle * CFrame.new((i - 2) * 5, size * 0.12 + (i % 2) * 8 - 4, 0) + D * (400 * back + 9 * i), s[6]) -- always small in front of large, or a layer pops through
				if t >= 1 then shellPic.part:Destroy() end
			end)
		end
		for _, cloud in {
			{ "NebA", "#ff9ae0", "#7a50ff", 20, 150 }, { "NebB", "#ffe0a8", "#ff5a50", 10, 130 },
			{ "NebA", "#80d8ff", "#3060ff", 18, 190 }, { "NebB", "#a8ffe8", "#20a8c8", 10, 215 },
		} do
			puffs({ cloud[1] }, C, 16, cloud[4] // 4, { ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, -- a hollow shell: piled up in the middle they only make white
				 ShapePartial = 0.62, LightEmission = 1, Brightness = 0.2, Lifetime = range(2, 3.4), Speed = range(cloud[5] * 0.75, cloud[5] * 1.15), Drag = 1.9,
				Rotation = range(0, 360), Squash = ns({ 0, 0, 1 }, { 1, 0.2, 1.2 }), RotSpeed = range(-14, 14), Color = cs({ 0, "#ffffff" }, { 0.05, cloud[2] }, { 1, cloud[3] }),
				Size = ns({ 0, 14 }, { 0.18, 50, 14 }, { 1, 84, 20 }), Acceleration = Vector3.new(0, 12, 0), Transparency = ns({ 0, 0.1 }, { 0.3, 0.45 }, { 0.7, 0.65 }, { 1, 1 }) })
		end
		-- Stars thrown out in every direction, in every colour.
		for i, colour in { "#ffffff", "#ff8ad8", "#80d0ff" } do
			for k = 0, 1 do
				actor("Stars" .. i, if k == 0 then colour else ({ "#ffd080", "#b080ff", "#ffffff" })[i], 0.04 * i, 3 + k * 1.6, function(t)
					return 8 + (150 + 75 * k) * (1 - (1 - t) ^ 3.5), middle * CFrame.Angles(i + k, 0.35 * t + i, k), t ^ 2.5
				end)
			end
		end
		sparks(c, 230, cs({ 0, "#ffffff" }, { 0.25, "#ffd890" }, { 0.55, "#ff5ac0" }, { 1, "#5030ff" }), 330, { SpreadAngle = Vector2.new(180, 180), Lifetime = range(0.7, 2.4), Drag = 2.6,
			Acceleration = Vector3.new(0, -16, 0), Size = ns({ 0, 9, 4 }, { 0.5, 4.5, 2 }, { 1, 0 }) })
		-- Its light washes over the whole map and changes colour as it cools.
		local before = { Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ExposureCompensation }
		Lighting.ClockTime = 17.1 -- low light raking across the crater, so its walls have a bright and a dark side
		anim(0, 6, function(t)
			local hue = if t < 0.12 then hex("#ffffff"):Lerp(hex("#ff9ad8"), t / 0.12) elseif t < 0.45 then hex("#ff9ad8"):Lerp(hex("#8a60ff"), (t - 0.12) / 0.33) else hex("#8a60ff")
			local left = (1 - t) ^ 1.2
			Lighting.Ambient = before[1]:Lerp(hue, left)
			Lighting.OutdoorAmbient = before[2]:Lerp(hue, left)
			Lighting.Brightness, Lighting.ColorShift_Top = 2.6 + 4 * left, hue:Lerp(hex("#ff9a70"), 0.4)
			Lighting.ExposureCompensation = before[3] + 0.6 + 0.1 * left
		end)
		for i, colour in { "#ffb0e8", "#80c0ff", "#ffc080", "#b070ff" } do
			local a = i * math.pi / 2 + 0.6
			light(SPOT + Vector3.new(math.cos(a) * 24, 15, math.sin(a) * 24), colour, 5, 60, 0.03, 3.4, die)
		end
		for i, colour in { "#ff90d0", "#ffb070", "#90a0ff" } do -- the glowing sky still lights the ruins in the last shot
			light(SPOT + Vector3.new(math.cos(i * 2.1) * 26, 20, math.sin(i * 2.1) * 26), colour, 4, 60, 2.2, 2.4, function(t) return math.min(t * 8, 1) * (1 - t) ^ 0.7 end)
		end
		-- And its force reaches the ground.
		local STAY = DONE + 0.7 - BANG -- it is all still there when the player gets control back, then heals
		devastate(STAY, D)
		for part in melted do
			if part.Parent then showMelted(part, STAY + 2.4) end
		end
		for _, p in saved.floor do show(p, 0) end -- under the white frame, so nobody sees it return
		for i, wash in { { "RemnantB", 460, "#ff90e0", 1.3 } } do -- the sky's colours lying on the ground
			local pool = board(CFrame.new(SPOT.X, 0.5 + 0.06 * i, SPOT.Z) * CFrame.Angles(0, wash[4], 0), wash[1], 0.9, true, i)
			pool.tint(wash[3])
			anim(0, 2.6, function(t)
				pool.set(wash[2] * (0.1 + 0.9 * (1 - (1 - t) ^ 6)), 0.5 + 0.5 * t ^ 1.6)
				if t >= 1 then pool.part:Destroy() end
			end)
		end
		-- A wall of dust races out along the ground, lit by the blast behind it.
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			burst(anchor(CFrame.lookAlong(SPOT + dir * 16 + Y * 5, dir), Vector3.new(16, 5, 4)), with(sheet(if i % 2 == 0 then "SmokeA" else "SmokeB"), {
				Count = 9, Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(5, 16), Speed = range(38, 92), Drag = 1.1,
				Lifetime = range(2.6, 4), Acceleration = Vector3.new(0, 1.5, 0), Rotation = range(-24, 24), RotSpeed = range(-9, 9), ZOffset = 10, LightInfluence = 0.25, LightEmission = 0.12, Brightness = 1.3,
				Color = cs({ 0, "#ffe0d0" }, { 0.12, "#ff90c0" }, { 0.45, "#a058c8" }, { 1, "#3a2470" }), Size = ns({ 0, 6 }, { 0.2, 20, 5 }, { 1, 40, 8 }),
				Transparency = ns({ 0, 0.2 }, { 0.35, 0.4 }, { 0.7, 0.65 }, { 1, 1 }) }))
		end
		-- Glowing haze over the horizon, pulled toward the camera so the floor cannot slice it.
		for i, colour in { "#ff70c8", "#7a60ff" } do
			burst(anchor(CFrame.lookAlong(P + D * (250 + 30 * i) + Y * 24, D), Vector3.new(760, 6, 20)), { Texture = tex("Glow"), Count = 26, Shape = Enum.ParticleEmitterShape.Box,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Lifetime = range(3.6, 4.2), Speed = range(0, 3), ZOffset = 120, Brightness = 0.6, LightEmission = 0.8, Rotation = range(0),
				Color = cs({ 0, colour }, { 1, colour }), Squash = ns({ 0, -1 }, { 1, -1 }), Size = ns({ 0, 40 }, { 0.2, 80, 15 }, { 1, 95, 15 }),
				Transparency = ns({ 0, 1 }, { 0.12, 0.72 }, { 0.7, 0.78 }, { 1, 1 }) })
		end
		at(0.4, function()
			local floor = anchor(CFrame.new(SPOT + Vector3.new(0, 0.15, 0)))
			local f = Instance.new("Attachment")
			f.Parent = floor
			punch(0, 3, 0.7)
			ground(f, "Glow", ns({ 0, 60 }, { 0.3, 330 }, { 1, 400 }), 3.2, cs({ 0, "#ffd0f0" }, { 0.3, "#ff70d0" }, { 1, "#5048ff" }),
				{ Brightness = 0.7, LightEmission = 1, Transparency = ns({ 0, 1 }, { 0.15, 0.3 }, { 0.5, 0.6 }, { 1, 1 }) })
		end)
		-- What is left: warm dust sinking slowly through the air.
		at(0.9, function()
			burst(anchor(CFrame.new(SPOT + Vector3.new(0, 42, 0)), Vector3.new(170, 60, 150)), { Texture = tex("Glow"), Count = 220, Shape = Enum.ParticleEmitterShape.Box,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Lifetime = range(2.5, 4.4), Speed = range(1, 4), Acceleration = Vector3.new(0.6, -4, 0), Brightness = 4, LightEmission = 1,
				Color = cs({ 0, "#ffe0b0" }, { 0.5, "#ff90dc" }, { 1, "#7088ff" }), Size = ns({ 0, 0 }, { 0.15, 0.55, 0.35 }, { 0.8, 0.4, 0.25 }, { 1, 0 }) })
		end)
	end)
	at(DONE + 0.7, clearNova)
	at(DONE + 5, function() holder:ClearAllChildren() end)
end

-- Playing and controls ------------------------------------------------------
local wanted = 1
local function stop()
	table.clear(jobs)
	table.clear(sims)
	clearNova()
	hush()
	for part in table.clone(hidden) do show(part, 0) end
	holder:ClearAllChildren()
	shake, blur.Size = 0, 0
	grade.Brightness, grade.Contrast, grade.Saturation, grade.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	workspace.CurrentCamera.FieldOfView = 70
	setSpeed(wanted)
	run = 0
end
local function play(name)
	stop()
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
control(4, Enum.KeyCode.Four, "Supernova", "#ff8ad8", function() play("supernova") end)
control(5, Enum.KeyCode.Five, "Slow-mo: off", "#d8dce8", function(b)
	wanted = if wanted == 1 then SLOW else 1
	b.Text = if wanted == 1 then "5  Slow-mo: off" else "5  Slow-mo: on"
	setSpeed(wanted)
end)
control(6, Enum.KeyCode.Six, "Camera: film", "#d8dce8", function(b)
	cinematic = not cinematic
	b.Text = if cinematic then "6  Camera: film" else "6  Camera: free"
	if not cinematic then freeCamera() end
end)
-- While a film plays the buttons make way for one: Skip.
local skip = Instance.new("TextButton")
skip.AnchorPoint, skip.Position, skip.Size = Vector2.new(1, 1), UDim2.new(1, -24, 1, -24), UDim2.fromOffset(110, 44)
skip.BackgroundColor3, skip.BackgroundTransparency = Color3.fromRGB(18, 20, 30), 0.45
skip.Font, skip.TextSize, skip.TextColor3, skip.Text, skip.Visible = Enum.Font.GothamBold, 17, hex("#ffffff"), "Skip", false
Instance.new("UICorner", skip).CornerRadius = UDim.new(0, 10)
skip.Parent = gui
skip.Activated:Connect(stop)
RunService.RenderStepped:Connect(function() bar.Visible, skip.Visible = shot == nil, shot ~= nil end)
context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
overlay.Parent = gui.Parent
print("Seer showcase ready")
