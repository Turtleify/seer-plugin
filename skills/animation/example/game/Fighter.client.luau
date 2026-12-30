-- Seer fighter: plays the Blender clips on any R15 body, with effects and sound on their marked frames.
-- Click attack | Q dash | F block (hold) | R switch weapon | Space jump
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Decode = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local rng = Random.new()
local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local BLACK, WHITE = Color3.new(0.012, 0.01, 0.02), Color3.new(1, 1, 1)
local ACCENT = { S = Color3.fromRGB(132, 44, 255), D = Color3.fromRGB(0, 214, 255) }

-- Clips ----------------------------------------------------------------------
local ORDER = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local N = 63 -- numbers in one frame
local function turn(x, y, z)
	local v = V3(x, y, z)
	return if v.Magnitude > 1e-6 then CFrame.fromAxisAngle(v.Unit, v.Magnitude) else CFrame.identity
end
local clips, BODY = {}, HttpService:JSONDecode(require(script.Body) :: any)
for _, m in script.Clips:GetChildren() do
	local raw = require(m) :: any
	local clip = HttpService:JSONDecode(raw.info)
	local b = Decode:Base64Decode(buffer.fromstring(raw.data))
	clip.name, clip.frames = m.Name, {}
	for f = 0, buffer.len(b) // (N * 2) - 1 do
		local function n(i, s) return buffer.readi16(b, (f * N + i) * 2) / s end
		local function rot(i) return turn(n(i, 1e4), n(i + 1, 1e4), n(i + 2, 1e4)) end
		local frame = { j = {}, pel = V3(n(45, 2e3), n(46, 2e3), n(47, 2e3)), mv = n(48, 2e3), main = rot(52) + V3(n(49, 2e3), n(50, 2e3), n(51, 2e3)),
			r = rot(55), l = rot(58), lg = n(61, 2e3), lw = n(62, 2e3) }
		for i = 1, 15 do frame.j[i] = rot(i * 3 - 3) end
		clip.frames[f + 1] = frame
	end
	clips[m.Name] = clip
end
local function mix(a, b, t)
	local out = { j = table.create(15), pel = a.pel:Lerp(b.pel, t), mv = a.mv + (b.mv - a.mv) * t, main = a.main:Lerp(b.main, t),
		r = a.r:Lerp(b.r, t), l = a.l:Lerp(b.l, t), lg = a.lg + (b.lg - a.lg) * t, lw = a.lw + (b.lw - a.lw) * t }
	for i = 1, 15 do out.j[i] = a.j[i]:Lerp(b.j[i], t) end
	return out
end
local function sample(clip, t)
	if clip.loop then t %= clip.dur end
	local x = math.clamp(t * clip.fps, 0, #clip.frames - 1)
	local i = math.min(math.floor(x), #clip.frames - 2)
	return mix(clip.frames[i + 1], clip.frames[i + 2], x - i)
end

-- Bodies: the joints of the one the clips were made on, and of the one that plays them -----------
type Joint = { p: string, c: string, c0: Vector3, c1: Vector3, j: any }
local function legs(j) -- hip to sole-ish, for scaling steps and drops
	return (j.RightHip.c1 - j.RightKnee.c0).Magnitude + (j.RightKnee.c1 - j.RightAnkle.c0).Magnitude
end
local home = {}
for name, x in BODY.joints do home[name] = { p = x[1], c = x[2], c0 = V3(table.unpack(x[3])), c1 = V3(table.unpack(x[4])) } end
local homeFoot = BODY.parts.RightFoot[2] / 2
local function solve(joints, pose, scale) -- every part's place, seen from the HumanoidRootPart
	local at = { HumanoidRootPart = CFrame.identity }
	for i, name in ORDER do
		local x = joints[name]
		local t = pose.j[i]
		if i == 1 then t = t + pose.pel * scale end
		at[x.c] = at[x.p] * CF(x.c0) * t * CF(-x.c1)
	end
	return at
end

-- Clock: hitstop and slow motion slow the body, the effects and the trails together -------------
local clock, freeze, slow = 0, 0, 1
local jobs = {}
local function at(delay, fn) table.insert(jobs, { t = clock + delay, fn = fn }) end
local function anim(delay, dur, fn) table.insert(jobs, { t = clock + delay, dur = dur, fn = fn }) end
local function runJobs()
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		if clock >= j.t then
			if j.dur then
				local t = math.min((clock - j.t) / j.dur, 1)
				if t >= 1 then table.remove(jobs, i) end
				j.fn(t)
			else
				table.remove(jobs, i)
				j.fn()
			end
		end
	end
end

-- Sound: licensed library recordings, cut so their measured hit lands on the frame ------------------
local IDS = { ShingA = 9113450910, ShingB = 9113450277, ShingC = 9113450203, RingA = 9116682536, RingB = 9116687128, Whip = 9114785039, Splinter = 9120965080,
	Swish = 9126048726, Sweep = 9126233950, Swing = 9126228629, Thud = 9114362615, Stomp = 9116477306, Punch = 9043337726, Rip = 9116197251, Rubble = 9113220677,
	Current = 9125521136, Grit = 9113893138, Split = 9114219864, Arc = 9114237736 }
local mixer = Instance.new("Folder")
mixer.Name, mixer.Parent = "SeerFighterMixer", SoundService
local bus, limiter, speaker = Instance.new("AudioFader"), Instance.new("AudioLimiter"), Instance.new("AudioDeviceOutput")
limiter.MaxLevel, limiter.Release = -4, 0.1
bus.Parent, limiter.Parent, speaker.Parent = mixer, mixer, mixer
local function wire(a, b, parent)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = a, b, parent
end
wire(bus, limiter, mixer) wire(limiter, speaker, mixer)
for name, id in IDS do
	local warm = Instance.new("AudioPlayer")
	warm.Name, warm.Asset, warm.Parent = name, `rbxassetid://{id}`, mixer
end
local function sound(name, from, to, volume, rate, low, high, loop)
	local v, box = Instance.new("AudioPlayer"), Instance.new("Folder")
	v.Asset, v.PlaybackRegion, v.Volume = `rbxassetid://{IDS[name]}`, NumberRange.new(from, to), volume
	v.PlaybackSpeed = (rate or 1) * (if loop then 1 else rng:NextNumber(0.96, 1.05))
	box.Name, box.Parent, v.Parent = name, mixer, box
	local last = v :: any
	for _, cut in { { low, Enum.AudioFilterType.Highpass24dB }, { high, Enum.AudioFilterType.Lowpass24dB } } do
		if cut[1] then
			local f = Instance.new("AudioFilter")
			f.FilterType, f.Frequency, f.Parent = cut[2], cut[1], box
			wire(last, f, box)
			last = f
		end
	end
	wire(last, bus, box)
	if loop then
		v.LoopRegion, v.Looping = NumberRange.new(from, to), true
		v:Play()
		return v
	end
	v:Play()
	local dur = (to - from) / v.PlaybackSpeed
	task.spawn(function() -- fade the end, so nothing clicks
		task.wait(dur * 0.55)
		for i = 9, 0, -1 do v.Volume = volume * i / 10 task.wait(dur * 0.045) end
		box:Destroy()
	end)
	return v
end
local function whoosh(power, rate) -- three layers: air, edge, and weight for the big ones
	sound("Swing", 0.52, 1.0, 0.4 * power, 1.25 * rate, 180)
	sound("Swish", 1.3, 1.62, 0.9, 1.1 * rate, 900)
	if power > 0.9 then sound("Sweep", 0.55, 1.1, 0.4 * power, 0.8 * rate, nil, 900) end
end

-- Shapes ---------------------------------------------------------------------
local holder = Instance.new("Folder")
holder.Name, holder.Parent = "SeerFighterFX", workspace
local function part(size, color, cf, shape)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Neon, color, size, cf
	if shape then
		local m = Instance.new("SpecialMesh")
		m.MeshType, m.Parent = shape, p
	end
	p.Parent = holder
	return p
end
local function out(t) return 1 - (1 - t) ^ 3 end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local X = require(script.Vfx)({ at = at, anim = anim, holder = holder, ray = ray, shapes = script.Shapes })
local ground = X.ground

-- Camera and screen
local shake, kick, lastShake, zoom = 0, Vector3.zero, CFrame.identity, 0
RunService:BindToRenderStep("SeerFighterUnshake", Enum.RenderPriority.Camera.Value - 1, function()
	workspace.CurrentCamera.CFrame *= lastShake:Inverse()
	lastShake = CFrame.identity
end)
RunService:BindToRenderStep("SeerFighterShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	X.light(dt)
	shake *= math.exp(-9 * dt)
	kick *= math.exp(-13 * dt)
	zoom *= math.exp(-7 * dt)
	cam.FieldOfView = 70 + zoom
	if shake < 0.02 and kick.Magnitude < 0.01 then return end
	local n = os.clock() * 24
	lastShake = CF(cam.CFrame:VectorToObjectSpace(kick)) * CFrame.Angles(rad(math.noise(n, 1) * shake), rad(math.noise(n, 7) * shake), rad(math.noise(n, 13) * shake * 1.4))
	cam.CFrame *= lastShake
end)

-- Blade trails: one live mesh for each blade. Black body, accent, white-hot outer rim; it closes toward
-- the rim as it ages, so the end of a cut is a needle and not a square.
local LEN = 72
local function newTrail(color, life)
	local em = AssetService:CreateEditableMesh()
	for _, s in { -1, 1 } do -- far corners keep the mesh's own scale at 1
		local a, b, c = em:AddVertex(Vector3.one * 60 * s), em:AddVertex(V3(60, 60, 59.99) * s), em:AddVertex(V3(59.99, 60, 60) * s)
		em:AddTriangle(a, b, c)
	end
	local colors = { em:AddColor(WHITE, 1), em:AddColor(color, 1), em:AddColor(BLACK, 1) }
	local rows = {} -- each band has its own vertices: hard edges between the colours
	for i = 1, LEN do
		rows[i] = {}
		for k = 1, 6 do rows[i][k] = em:AddVertex(Vector3.zero) end
	end
	for i = 1, LEN - 1 do
		for band = 1, 3 do
			local a, b, c, d = rows[i][band * 2 - 1], rows[i][band * 2], rows[i + 1][band * 2 - 1], rows[i + 1][band * 2]
			local col = colors[band]
			for _, f in { { a, b, c }, { b, d, c } } do em:SetFaceColors(em:AddTriangle(f[1], f[2], f[3]), { col, col, col }) end
		end
	end
	local mp = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	mp.Anchored, mp.CanCollide, mp.CanQuery, mp.CanTouch, mp.CastShadow, mp.DoubleSided = true, false, false, false, false, true
	mp.Material, mp.Color, mp.Name = Enum.Material.Neon, WHITE, "Trail"
	mp.Parent = holder
	local pts, drawn = {}, false
	local trail = { life = life }
	function trail.add(tip, inner, width) table.insert(pts, 1, { t = clock, tip = tip, dir = inner - tip, w = width }) end
	function trail.cut() if pts[1] and pts[1].w > 0 then trail.add(pts[1].tip, pts[1].tip + pts[1].dir, 0) end end
	function trail.draw(center)
		while #pts > 0 and (clock - pts[#pts].t > trail.life or #pts > 400) do table.remove(pts) end
		if #pts < 3 then
			if drawn then
				for i = 1, LEN do for k = 1, 6 do em:SetPosition(rows[i][k], Vector3.zero) end end
				drawn = false
			end
			return
		end
		drawn = true
		mp.CFrame = CF(center)
		local step = (#pts - 1) / (LEN - 1)
		for i = 1, LEN do
			local x = 1 + (i - 1) * step
			local a, b = pts[math.floor(x)], pts[math.min(math.floor(x) + 1, #pts)]
			local f = x - math.floor(x)
			local tip = a.tip:Lerp(b.tip, f) - center
			local dir = a.dir:Lerp(b.dir, f)
			local age = math.clamp((clock - (a.t + (b.t - a.t) * f)) / trail.life, 0, 1)
			local w = (a.w + (b.w - a.w) * f) * (1 - age) ^ 0.8 * math.min(1, 0.35 + age * 5) * math.min(1, (LEN - i) / 14)
			local rim, mid = w * 0.1, w * 0.2
			local r = rows[i]
			em:SetPosition(r[1], tip) em:SetPosition(r[2], tip + dir * rim)
			em:SetPosition(r[3], tip + dir * rim) em:SetPosition(r[4], tip + dir * mid)
			em:SetPosition(r[5], tip + dir * mid) em:SetPosition(r[6], tip + dir * w)
		end
	end
	return trail
end
local trails = { main = newTrail(ACCENT.S, 0.1), r = newTrail(ACCENT.D, 0.08), l = newTrail(ACCENT.D, 0.08) }

-- Training dummies -------------------------------------------------------------
local dummies = {}
local function makeDummy(pos)
	local g = ground(pos + V3(0, 6, 0)) or pos
	local base = CF(g)
	local d = { base = base, tilt = Vector3.zero, vel = Vector3.zero, parts = {}, flash = 0, open = 0, slice = 0, marks = {} }
	for _, x in { { V3(1.7, 0.4, 1.7), V3(0, 0.2, 0) }, { V3(0.4, 1.4, 0.4), V3(0, 1, 0) }, { V3(1.5, 2, 0.95), V3(0, 2.7, 0) }, { V3(3.4, 0.4, 0.4), V3(0, 3.3, 0) }, { V3(1.1, 1.1, 1.1), V3(0, 4.4, 0) } } do
		for s = -1, 1, 2 do -- two halves, so a cut can really open it
			local p = part(V3(x[1].X / 2, x[1].Y, x[1].Z), Color3.fromRGB(198, 196, 208), base * CF(x[2]))
			p.Material = Enum.Material.SmoothPlastic
			p.CastShadow = true
			table.insert(d.parts, { p = p, cf = CF(x[2] + V3(s * x[1].X / 4, 0, 0)), s = s, high = x[2].Y })
		end
	end
	table.insert(dummies, d)
end

-- The fighter ------------------------------------------------------------------
local BLADES = { main = { tip = V3(0, 3.2, -0.6), inner = V3(0, 1.15, -0.35), reach = 7 }, r = { tip = V3(0, 1.8, -0.05), inner = V3(0, 0.35, 0), reach = 5.5 } }
BLADES.l = BLADES.r
local PROPS = HttpService:JSONDecode(require(script.Props) :: any)
local cleanup

local function start(character)
	if cleanup then cleanup() end
	local human = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	character:WaitForChild("Head")
	if human.RigType ~= Enum.HumanoidRigType.R15 then warn("Seer fighter needs an R15 body") return end
	local joints: { [string]: Joint } = {}
	local function readJoints()
		for _, d in character:GetDescendants() do
			local a, b
			if d:IsA("AnimationConstraint") then a, b = d.Attachment0, d.Attachment1 end
			if a and b then joints[d.Name] = { p = a.Parent.Name, c = b.Parent.Name, c0 = a.Position, c1 = b.Position, j = d }
			elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then joints[d.Name] = { p = d.Part0.Name, c = d.Part1.Name, c0 = d.C0.Position, c1 = d.C1.Position, j = d } end
		end
		for _, name in ORDER do if not joints[name] then return false end end
		return true
	end
	while not readJoints() do task.wait(0.1) end
	local animate = character:FindFirstChild("Animate")
	if animate then (animate :: any).Enabled = false end
	for _, t in (human:WaitForChild("Animator") :: Animator):GetPlayingAnimationTracks() do t:Stop(0) end
	ray.FilterDescendantsInstances = { character, holder }
	local scale = legs(joints) / legs(home)
	local footHalf = (character:WaitForChild("RightFoot") :: BasePart).Size.Y / 2
	local connections = {}

	-- weapons, welded to the hands
	local weapons = {}
	for name, hand in { main = "RightHand", r = "RightHand", l = "LeftHand" } do
		local core = part(V3(0.1, 0.1, 0.1), BLACK, root.CFrame)
		core.Transparency, core.Anchored, core.Massless = 1, false, true
		local bits = {}
		for _, x in PROPS[name] do
			local p = part(V3(x[4], x[5], x[6]), Color3.fromRGB(x[8], x[9], x[10]), root.CFrame)
			p.Material = if x[8] > 200 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Anchored, p.Massless, p.CastShadow = false, true, true
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0, w.Parent = core, p, CF(x[1], x[2], x[3]) * CFrame.Angles(rad(x[7]), 0, 0), p
			table.insert(bits, { p = p, w = w, c0 = w.C0, size = p.Size })
		end
		local grip = Instance.new("Weld")
		grip.Part0, grip.Part1, grip.Parent = character:WaitForChild(hand) :: BasePart, core, core
		weapons[name] = { core = core, bits = bits, grip = grip }
		core.Name = "SeerWeapon_" .. name
	end
	local mode = "S"
	local function show()
		for name, w in weapons do
			for _, b in w.bits do b.p.Transparency = if (name == "main") == (mode == "S") then 0 else 1 end
		end
	end
	show()
	local function grow(name, k) -- draws the weapon out along its length
		for _, b in weapons[name].bits do
			b.p.Size = V3(b.size.X, math.max(b.size.Y * k, 0.05), b.size.Z)
			b.w.C0 = CF(b.c0.X, b.c0.Y * k, b.c0.Z * k) * b.c0.Rotation
		end
	end

	local clip, time, fired = clips.S_Stance, 0, {}
	local from, blendT, blendDur = nil :: any, 1, 0.2
	local shown = sample(clip, 0)
	local action = false
	local combo, comboUntil, lastAct = 0, 0, clock
	local queued, queuedAt
	local blocking, wasAir, lastMv = false, false, 0
	local target, lean, lastYaw = nil, 0, 0
	local scrape
	local lastTips = {}
	local drillFrom
	local cutFrom, CUTS = math.huge, { swing = true, spin = true, wheel = true, drill = true }
	local widths = { main = 0, r = 0, l = 0 }

	local function play(name, blend, act)
		from, blendT, blendDur = shown, 0, blend
		clip, time, fired, action, lastMv = clips[name], 0, {}, act or false, 0
		cutFrom = if name == "D_Dash" then 0.05 else math.huge -- trails belong to the cut, never to the wind-up
		for _, e in clip.events do if CUTS[e[2]] then cutFrom = math.min(cutFrom, e[1]) end end
		if act then lastAct = clock end
		character:SetAttribute("SeerClip", name)
	end
	local function face(dir)
		dir = V3(dir.X, 0, dir.Z)
		if dir.Magnitude > 0.05 then root.CFrame = CFrame.lookAlong(root.Position, dir.Unit) end
	end
	local function nearest(range)
		local best, bestD = nil, range
		for _, d in dummies do
			local to = d.base.Position - root.Position
			local flat = V3(to.X, 0, to.Z)
			local aim = if human.MoveDirection.Magnitude > 0.1 then human.MoveDirection else root.CFrame.LookVector
			if flat.Magnitude < bestD and (flat.Magnitude < 2 or flat.Unit:Dot(aim) > 0.1) then best, bestD = d, flat.Magnitude end
		end
		return best
	end

	local function attack()
		combo = if clock < comboUntil or (action and clip.name:find("_A")) then combo % (if mode == "S" then 3 else 4) + 1 else 1
		target = nearest(13)
		if target then face(target.base.Position - root.Position)
		elseif human.MoveDirection.Magnitude > 0.1 then face(human.MoveDirection) end
		play(`{mode}_A{combo}`, 0.045, true)
	end
	local function dash()
		if human.MoveDirection.Magnitude > 0.1 then face(human.MoveDirection) end
		target = nil
		play(`{mode}_Dash`, 0.04, true)
	end
	local function switch()
		target, combo = nil, 0
		play(if mode == "S" then "S2D" else "D2S", 0.07, true)
	end
	local acts = { attack = attack, dash = dash, switch = switch }
	local function allowed(what)
		if not action then return true end
		local info = clip.info
		if what == "attack" then return time >= (info.next or clip.dur * 0.75) end
		if what == "dash" then return clip.name:find("_A") ~= nil and time >= (info.next or 0) * 0.62 or time >= clip.dur * 0.8 end -- cancel as soon as the hit is out
		return time >= (info.free or clip.dur * 0.8)
	end
	local function ask(what)
		if allowed(what) then queued = nil acts[what]() else queued, queuedAt = what, clock end
	end

	-- what each marked frame does
	local function front(dist, height) return (root.CFrame * CF(0, height, -dist)).Position end
	local function hit(n, power, side)
		local struck = false
		for _, d in dummies do
			local to = d.base.Position - root.Position
			to = V3(to.X, 0, to.Z)
			local ok = to.Magnitude < BLADES[if mode == "S" then "main" else "r"].reach and (to.Magnitude < 2.5 or to.Unit:Dot(root.CFrame.LookVector) > 0.15)
			if ok then
				struck = true
				local p = d.base.Position + V3(0, rng:NextNumber(2.5, 3.4), 0) - root.CFrame.LookVector * 0.6
				local dir = if mode == "S" then root.CFrame.RightVector * (if n == 2 then -0.8 else -1) + V3(0, if n == 2 then 0.8 else 0.1, 0)
					else root.CFrame.RightVector * (if side == "l" then 1 else if side == "r" then -1 else rng:NextNumber(-0.4, 0.4)) + V3(0, 0.3, 0)
				d.vel += (root.CFrame.LookVector + dir * 0.6) * 15 * power
				d.flash = 1
				d.at = p
				local drill = clip.name == "D_A4" -- small hits inside the rush: the finale is the loud part
				X.hit(p, dir, root.CFrame.LookVector, if drill then 0.75 else power, mode, function(kind, way, dur) -- the wound stays on the dummy a moment
					X.line(kind, p - root.CFrame.LookVector * 0.35, way.Unit + V3(0, rng:NextNumber(-0.4, 0.4), 0), 2.6, 2, 0, dur, true)
				end)
				if drill then X.flecks(p, 6, mode, 0.03, dir.Unit) X.motes(p, 6, 1.4, mode, 1) else X.after(p, dir, root.CFrame.LookVector, power, mode) end
			end
		end
		if struck then
			freeze = 0.045 + 0.03 * power
			shake = math.max(shake, 1.4 * power)
			kick += root.CFrame.LookVector * 0.35 * power
			sound("Whip", 0.06, 0.45, 0.8 * power, if mode == "S" then 0.75 else 1.15, 300)
			sound("Punch", 0.07, 0.4, (if mode == "S" then 0.3 else 0.13) * power, if mode == "S" then 0.8 else 1.1, nil, 500)
			sound(if n % 2 == 0 then "ShingB" else "ShingA", 0.36, 0.62, 0.7, if mode == "S" then 0.7 else 1.2, 1800)
		end
	end
	local EVENTS = {}
	local CUTNAME = { S_A1 = { "SA1", 0.075 }, S_A2 = { "SA2", 0.085 }, S_A3 = { "SA3", 0.075 }, D2S = { "DW", 0.07 }, D_A1 = { "DA1r", 0.055, true }, D_A2 = { "DA2l", 0.05, true }, D_A3 = { "DA3r", 0.055, true } }
	function EVENTS.swing(n)
		local c = CUTNAME[clip.name]
		if c then
			X.cut(c[1], root, scale, c[2], c[3])
			if clip.name == "D_A3" then X.cut("DA3l", root, scale, c[2], true) end
			local which = if mode == "S" then "main" else if clip.name == "D_A2" then "l" else "r"
			at(c[2], function() if lastTips[which] then X.gust(root, lastTips[which], root.CFrame.LookVector, mode, mode == "S") end end)
		end
		local scythe = mode == "S"
		whoosh(if scythe then 1 + n * 0.12 else 0.55, if scythe then 1 - n * 0.08 else 1.35 + n * 0.07)
		if not scythe then sound("ShingC", 0.34, 0.6, 0.25, 1.35 + n * 0.08, 2500) end
	end
	function EVENTS.hit(n, side) hit(n, clip.info.power or 1, side or "r") end
	function EVENTS.spin()
		sound("Swing", 0.4, 1.0, 0.35, 0.95, 150)
		local g, tint = ground(root.Position)
		if g then X.puffs(g, tint, 4, 1.2) X.wind(g + V3(0, 1, 0), root.CFrame.RightVector, 7, mode, 0, 3) end
	end
	function EVENTS.leap()
		local g, tint = ground(root.Position)
		if g then
			if mode == "S" then X.ring(CF(g + V3(0, 0.12, 0)), 0.6, 5.5, 0.2, mode) end
			X.puffs(g, tint, 6, 1.5, -root.CFrame.LookVector * 0.6)
			X.flecks(g + V3(0, 0.5, 0), 4.5, mode, 0, V3(0, 1, 0))
			X.wind(root.Position, V3(0, 1, 0) + root.CFrame.LookVector * 0.6, 8, mode, 0, 3)
		end
		if mode == "S" then
			X.hush(1, 0.36, "S")
			X.moonrise(root, character, 0.35, scale)
			sound("RingA", 0.6, 1.3, 0.5, 0.32, nil, 900)
		end
		sound("Stomp", 0.2, 0.5, 0.4, 1.4)
		sound("Sweep", 0.5, 0.95, 0.3, 1.2, 300)
	end
	function EVENTS.slam()
		local g, tint = ground(front(4, 0))
		g = g or front(4, -3)
		hit(3, 1.7, "r")
		for _, d in dummies do if (d.base.Position - g).Magnitude < 6 then d.open = 1.15 end end
		X.slam(g, root.CFrame.LookVector, tint, 1)
		X.hush(0.75, 0.16, "S")
		X.flip()
		freeze, shake, zoom = 0.11, 5, -7
		kick = V3(0, -0.8, 0)
		sound("Stomp", 0.17, 1.4, 1.1, 0.85, nil, 1200)
		sound("Punch", 0.05, 1.5, 0.55, 0.62, nil, 220)
		sound("Split", 1.9, 3.1, 0.6, 1.25, 250)
		sound("RingA", 0.58, 1.05, 0.5, 0.55, 900)
		at(0.12, function() sound("Rubble", 0.2, 1.7, 0.3, 1.2, 350) end)
	end
	local function ghosts(count, gap, life) -- the body leaves torn ink prints of itself behind
		for i = 0, count - 1 do
			at(0.02 + i * gap, function()
				for _, p in character:GetChildren() do
					if p:IsA("BasePart") and p ~= root and p.Transparency < 1 then
						local ghost = p:Clone()
						ghost:ClearAllChildren()
						ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch, ghost.CastShadow = true, false, false, false, false
						if ghost:IsA("MeshPart") then ghost.TextureID = "" end
						ghost.Material, ghost.Color = Enum.Material.Neon, if i % 3 == 2 then ACCENT[mode] else BLACK
						ghost.CFrame, ghost.Parent = p.CFrame, holder
						local size, cf = ghost.Size, ghost.CFrame
						anim(0, life, function(t) ghost.Size = size * V3(1 - t, 1 - 0.3 * t, 1 - t) ghost.CFrame = cf + V3(0, 0.5 * t, 0) if t >= 1 then ghost:Destroy() end end)
					end
				end
				X.flecks(root.Position, 3.4, mode, 0, -root.CFrame.LookVector)
			end)
		end
	end
	function EVENTS.dash()
		local look, side = root.CFrame.LookVector, root.CFrame.RightVector
		local g, tint = ground(root.Position)
		if g then
			X.puffs(g, tint, 7, 1.6, -look * 1.3)
		end
		zoom = 9
		sound("Sweep", 0.62, 1.1, 0.6, if mode == "S" then 1.15 else 1.6, 200)
		sound("Rip", 0.8, 1.0, 0.45, 1.6, 1200)
		ghosts(4, 0.045, 0.2)
		if mode == "S" then -- a dragged brush: the scythe pulls the ink of the shadow along
			for i = 0, 4 do at(i * 0.04, function() X.stroke(i, root.Position - look * 2.5 + side * rng:NextNumber(-1, 1) + V3(0, rng:NextNumber(-1.6, 1.6), 0), look, rng:NextNumber(7, 11), rng:NextNumber(0.5, 0.9), "S", 0, 0.12) end) end
		else -- broken lines, like a needle skipping
			for i = 0, 5 do at(i * 0.028, function() X.zig(root.Position - look * 2 + V3(0, rng:NextNumber(-1.8, 1.8), 0) + side * rng:NextNumber(-1.3, 1.3), look + V3(0, rng:NextNumber(-0.15, 0.15), 0), rng:NextNumber(6, 10), "D", 0, 0.05) end) end
			X.splat(root.Position - look, 6, "D", 0)
		end
		for i = 0, 2 do at(i * 0.06, function() X.wind(root.Position, look, 10, mode, 0, 2) X.motes(root.Position - look, 5, 1.4, mode, 0.8, -look * 2) end) end
	end
	function EVENTS.drill()
		zoom = 14
		drillFrom = root.Position
		sound("Sweep", 0.5, 1.5, 0.75, 1.5, 250)
		sound("Current", 0.5, 1.1, 0.5, 1.6, 500)
		local start = root.CFrame
		for i = 0, 3 do
			for _, w in { "r", "l" } do X.piece(`DD{w}{i}`, start, scale, 0.01 + i * 0.06, 0.085, 0.03) end
			at(i * 0.06, function()
				local look = root.CFrame.LookVector
				X.wind(root.Position, look, 9, "D", 0, 2)
				X.flecks(root.Position, 4, "D", 0, -look)
				X.line(3, root.Position + rng:NextUnitVector() * 1.6, look, 12, 1, 0, 0.06)
				X.motes(root.Position, 5, 1.5, "D", 0.6)
				local g, tint = ground(root.Position)
				if g then X.puffs(g, tint, 3, 1.2, -look * 0.6) end
			end)
		end
		for _, w in { "r", "l" } do X.piece(`DD{w}_2`, start, scale, 0.25, 0.06, 0.12) end
		ghosts(3, 0.07, 0.16)
	end
	function EVENTS.slide()
		sound("Grit", 1.3, 1.75, 0.6, 1, 700)
		sound("Stomp", 0.2, 0.5, 0.2, 1.3)
		for i = 0, 5 do at(i * 0.045, function() local g, tint = ground(root.Position) if g then X.puffs(g, tint, 3, 1.3, -root.CFrame.LookVector * 0.7) X.flecks(g, 2.4, "D", 0, V3(0, 1, 0)) end end) end
		local from, to = ground(drillFrom or root.Position), ground(root.Position)
		if from and to then X.scratch(from, to) end
		local center, struck = ((drillFrom or root.Position) + root.Position) / 2, {}
		for _, d in dummies do if d.at and (d.base.Position - center).Magnitude < 9 then center = d.at table.insert(struck, d) end end
		X.hush(0.9, 0.2, "D") -- a held breath, one glint on the blade, then every cut opens
		at(0.09, function() X.star(character.RightHand.Position + root.CFrame.LookVector, 3.5, "D", 2) sound("ShingC", 0.36, 0.6, 0.5, 1.6, 3000) end)
		at(0.21, function()
			X.bloom(center, 1, root)
			X.flip()
			for _, d in struck do d.slice, d.at = 1, nil d.vel += V3(rng:NextNumber(-8, 8), 0, rng:NextNumber(-8, 8)) end
			freeze, shake, zoom = 0.09, 3.6, -5
			sound("Whip", 0.06, 0.5, 1, 1, 450)
			sound("Punch", 0.05, 0.6, 0.24, 0.85, nil, 320) -- blades: more edge than boom
			sound("Rip", 0.8, 1.1, 0.9, 1.1, 900)
			for i = 0, 4 do at(i * 0.022, function() sound(if i % 2 == 0 then "ShingA" else "ShingB", 0.37, 0.7, 1, 1.1 + i * 0.14, 1800) end) end
		end)
	end
	function EVENTS.wheel()
		sound("Swing", 0.35, 1.05, 0.4, 1.15, 200)
		at(0.15, function() sound("Swing", 0.45, 1.05, 0.45, 1.4, 200) end)
		X.cut("SW", root, scale, 0.07)
		at(0.13, function() X.wind(root.Position, root.CFrame.RightVector, 8, "S", 0, 3) X.flecks(root.Position + root.CFrame.LookVector, 6, "S", 0) end)
	end
	function EVENTS.swap(to)
		mode = to
		show()
		X.flip()
		X.hush(0.7, 0.12, to)
		freeze, zoom = 0.07, -5
		shake = math.max(shake, 1.6)
		local mid = (character.RightHand.Position + character.LeftHand.Position) / 2
		local look, side = root.CFrame.LookVector, root.CFrame.RightVector
		X.star(mid + look * 0.6, 6.5, to, 3)
		X.flecks(mid, 6, to, 0) X.flecks(mid, 9, to, 0.07, V3(0, 0.5, 0))
		X.motes(mid, 20, 1.6, to, 2.4)
		if to == "D" then
			X.chips(mid, V3(0, 0.7, 0) + look * 0.6, 22, 1, "S") -- the old weapon's colour breaks off
			X.splat(mid - look, 8, "S", 0)
			for s = -1, 1, 2 do X.zig(mid + side * s * 1.5, side * s + V3(0, 0.7, 0), 7, "D", 0.03, 0.06) X.stroke(s + 1, mid + side * s, side * s + V3(0, 1, 0), 7, 0.9, "D", 0.06, 0.1) end
			sound("Splinter", 0.05, 0.6, 1, 0.9)
			sound("Punch", 0.07, 0.45, 0.35, 0.9, nil, 400)
			sound("RingB", 0.18, 0.9, 0.8, 1, 700)
		else
			grow("main", 0.06)
			anim(0, 0.13, function(t) grow("main", 0.06 + 0.94 * out(t)) end)
			X.line(0, mid, side, 15, 1.5, 0, 0.1) X.line(3, mid + V3(0, 0.3, 0), side, 20, 1.5, 0.03, 0.1)
			X.chips(mid, V3(0, 0.6, 0), 10, 0.7, "D")
			X.stroke(3, mid, side, 9, 0.8, "S", 0.05, 0.12)
			sound("ShingB", 0.02, 0.9, 1.3, 0.85, 900)
			sound("RingA", 0.58, 1.1, 0.7, 0.8, 600)
		end
	end
	function EVENTS.rip()
		whoosh(0.8, 1.2)
		sound("ShingA", 0.36, 0.65, 0.8, 1.05, 1500)
		sound("ShingB", 0.36, 0.7, 0.8, 1.25, 1500)
		for i, h in { character.RightHand, character.LeftHand } do at(0.05, function() local way = (h.Position - root.Position) X.star(h.Position + V3(0, 1, 0), 3.6, "D", 3) X.stroke(i, h.Position, way + V3(0, 1.5, 0), 6, 0.8, "D", 0, 0.1) X.wind(h.Position, way, 6, "D", 0.03, 2) X.motes(h.Position, 7, 0.8, "D", 1) end) end
	end
	function EVENTS.plant()
		local g, tint = ground(root.Position + root.CFrame.LookVector * 1.5)
		if g then
			X.ring(CF(g + V3(0, 0.12, 0)), 0.6, 6.5, 0.24, "S") X.puffs(g, tint, 7, 1.6)
			X.licks(g, 6, 1.6, 2.4, "S") X.flecks(g, 5, "S", 0, V3(0, 1, 0)) X.motes(g, 14, 2, "S", 3)
			if lastTips.main then X.star(lastTips.main, 4.5, "S", 3) end
		end
		shake = math.max(shake, 1.2)
		sound("Stomp", 0.2, 0.7, 0.6, 1.05)
		sound("RingA", 0.58, 1, 0.3, 0.7, 900)
	end

	-- input
	table.insert(connections, UserInputService.InputBegan:Connect(function(input, taken)
		if taken then return end
		local k = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonX then ask("attack")
		elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then ask("dash")
		elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonY then ask("switch")
		elseif k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonL1 then blocking = true end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL1 then blocking = false end
	end))
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.Parent = "SeerFighterGui", false, player:WaitForChild("PlayerGui")
	local bar = Instance.new("Frame")
	bar.AnchorPoint, bar.Position, bar.Size, bar.BackgroundTransparency, bar.Parent = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(560, 40), 1, gui
	local list = Instance.new("UIListLayout")
	list.FillDirection, list.HorizontalAlignment, list.Padding, list.SortOrder, list.Parent = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, UDim.new(0, 8), Enum.SortOrder.LayoutOrder, bar
	for i, x in { { "Click  Attack", "attack" }, { "Q  Dash", "dash" }, { "F  Block" }, { "R  Switch", "switch" } } do
		local b = Instance.new("TextButton")
		b.Size, b.Text, b.TextSize, b.Font, b.LayoutOrder = UDim2.fromOffset(if i == 1 then 128 else 104, 36), x[1], 16, Enum.Font.GothamMedium, i
		b.TextColor3, b.BackgroundColor3, b.BackgroundTransparency, b.AutoButtonColor, b.Parent = WHITE, Color3.fromRGB(16, 14, 24), 0.2, true, bar
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0, 8), b
		if x[2] then b.Activated:Connect(function() ask(x[2]) end)
		else
			b.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then blocking = true end end)
			b.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then blocking = false end end)
		end
	end

	-- the left hand is pulled onto the shaft on the body that really plays, so it holds for any arm length and in every blend
	local function reach(places, pose, goal, amount)
		local s, e, w = joints.LeftShoulder, joints.LeftElbow, joints.LeftWrist
		local shoulder = (places[s.p] * CF(s.c0)).Position
		local elbow = (places[s.c] * CF(e.c0)).Position
		local hand = places[w.c].Position
		goal = hand:Lerp(goal, amount)
		local a, b = (elbow - shoulder).Magnitude, (hand - elbow).Magnitude
		local d = math.clamp((goal - shoulder).Magnitude, math.abs(a - b) + 0.05, a + b - 0.01)
		local function bend(x) return math.acos(math.clamp((a * a + b * b - x * x) / (2 * a * b), -1, 1)) end
		local u, v = shoulder - elbow, hand - elbow
		local axis = u:Cross(v)
		if axis.Magnitude < 1e-4 then return end
		local open = CFrame.fromAxisAngle(axis.Unit, bend(d) - math.acos(math.clamp(u.Unit:Dot(v.Unit), -1, 1)))
		local now = elbow + open:VectorToWorldSpace(v) - shoulder
		local to = goal - shoulder
		local swing = CFrame.identity
		local ax = now:Cross(to)
		if ax.Magnitude > 1e-5 then swing = CFrame.fromAxisAngle(ax.Unit, math.atan2(ax.Magnitude, now:Dot(to))) end
		local upper = swing * places[s.c].Rotation
		local lower = swing * open * places[e.c].Rotation
		pose.j[7] = places[s.p].Rotation:Inverse() * upper
		pose.j[8] = upper:Inverse() * lower
	end
	local function finish(pose) -- fits the pose to this body: feet on the ground, second hand on the weapon
		local mine, made = solve(joints, pose, scale), solve(home, pose, 1)
		local function lowest(p, half) return math.min((p.RightFoot * V3(0, -half, 0)).Y, (p.LeftFoot * V3(0, -half, 0)).Y) end
		local want = (lowest(made, homeFoot) + BODY.height) * scale - (human.HipHeight + root.Size.Y / 2)
		pose.pel += V3(0, (want - lowest(mine, footHalf)) / scale, 0)
		mine = solve(joints, pose, scale)
		if mode == "S" and pose.lw > 0.02 then
			reach(mine, pose, (mine.RightHand * pose.main * CF(0, pose.lg, 0)).Position, pose.lw)
		end
		return mine
	end
	local function blade(name, places, pose)
		if name == "main" then return places.RightHand * pose.main end
		return if name == "r" then places.RightHand * pose.r else places.LeftHand * pose.l
	end

	local lastPlace, stepAt = root.CFrame, 0
	local measured = os.clock()
	local function measure() -- bodies change size and parts while playing: read this one again
		measured = os.clock()
		if not readJoints() then return end
		scale = legs(joints) / legs(home)
		footHalf = (character :: any).RightFoot.Size.Y / 2
		for name, hand in { main = "RightHand", r = "RightHand", l = "LeftHand" } do weapons[name].grip.Part0 = character[hand] end
	end
	table.insert(connections, RunService.PreSimulation:Connect(function(real)
		local dt = real * slow
		if freeze > 0 then freeze -= real dt = 0 end
		if human.Health <= 0 or not character:FindFirstChild("LeftHand") then return end
		if os.clock() - measured > 0.5 then measure() end
		-- which clip
		local speed = V3(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		local air = human.FloorMaterial == Enum.Material.Air
		local moving = human.MoveDirection.Magnitude > 0.1
		if action then
			if time >= clip.dur or (time >= (clip.info.free or math.huge) and (moving or blocking)) then
				action, comboUntil, lastAct = false, clock + 0.45, clock
			end
		end
		if queued then
			if clock - queuedAt > 0.45 then queued = nil elseif allowed(queued) then local q = queued queued = nil acts[q]() end
		end
		if not action then
			local want, blend = "Stance", 0.2
			if air then want, blend = "Air", 0.12
			elseif blocking then want, blend = "Block", 0.07
			elseif moving and speed > 2 then want, blend = "Run", 0.13
			elseif clock - lastAct > 4.5 then want, blend = "Idle", 0.45 end
			if want == "Run" or want == "Air" or want == "Block" then lastAct = clock end
			if clip ~= clips[`{mode}_{want}`] then
				if clip.name:find("Block") == nil and want == "Block" then sound("ShingC", 0.36, 0.7, 0.6, 0.9, 1200) end
				play(`{mode}_{want}`, blend)
			end
		end
		if wasAir and not air then
			local g, tint = ground(root.Position)
			if g then X.puffs(g, tint, 5, 1.2) X.wind(g + V3(0, 0.5, 0), root.CFrame.LookVector, 5, mode, 0, 2) end
			sound("Stomp", 0.2, 0.5, 0.3, 1.5)
		end
		wasAir = air
		-- advance
		local rate = if clip.stride > 0 then math.clamp(speed / (clip.stride / clip.dur * scale), 0.4, 1.8) else 1
		local before = time
		time += dt * rate
		clock += dt
		blendT = math.min(blendT + dt / blendDur, 1)
		local k = blendT * blendT * (3 - 2 * blendT)
		local function poseAt(t) local p = sample(clip, math.min(t, if clip.loop then t else clip.dur)) return if from and k < 1 then mix(from, p, k) else p end
		for i, e in clip.events do
			if not fired[i] and time >= e[1] then
				fired[i] = true
				EVENTS[e[2]](e[3], e[4])
			end
		end
		if clip.stride > 0 and not air then -- footfalls come from the clip itself
			local half = clip.dur / 2
			if math.floor(time / half) ~= stepAt then
				stepAt = math.floor(time / half)
				sound("Thud", 0.42, 0.62, 0.28, rng:NextNumber(1.5, 1.8), 120, 2500)
				local look = root.CFrame.LookVector
				local g, tint = ground(root.Position)
				if g then
					X.puffs(g, tint, 1, 0.75, -look * 0.6)
					X.wind(root.Position - look, look, if mode == "S" then 6 else 8, mode, 0, 1)
					X.motes(root.Position - look, 2, 1.2, mode, 0.6, -look)
				end
				local tip = lastTips[if mode == "S" then "main" else "r"]
				if mode == "S" and tip then -- the dragged blade throws sparks and scratches the floor
					local f, floor = ground(tip)
					if f and tip.Y - f.Y < 2 then
						X.flecks(f + V3(0, 0.1, 0), 2.6, "S", 0, V3(0, 0.8, 0) - look)
						X.puffs(f, floor, 1, 0.8, -look)
						X.gust(root, f + V3(0, 0.1, 0), look, "S", false)
					end
				elseif tip then X.line(3, tip - look * 3, look, 7, 1.2, 0, 0.07) end
			end
		end
		local dragging = clip.name == "S_Run" and not air
		if dragging and not scrape then scrape = sound("Grit", 1.0, 2.6, 0, 1.25, 900, 6000, true) end
		if scrape then scrape.Volume += ((if dragging then 0.16 else 0) - scrape.Volume) * math.min(1, real * 12) end
		-- travel comes from the clip, so feet never skate
		human.WalkSpeed = if action or (blocking and not air) then 0 else 21 * scale
		human.AutoRotate = not action
		if action then
			local p = sample(clip, time)
			local go = if dt > 0 then (p.mv - lastMv) / dt * scale else 0
			lastMv = p.mv
			if target and clip.name ~= "D_A4" then
				local to = target.base.Position - root.Position
				local gap = V3(to.X, 0, to.Z).Magnitude - (if mode == "S" then 3.4 else 2.7)
				go = if gap < 0 then 0 else math.min(go * math.clamp(gap / 2, 0, 3), 70)
			end
			local v = root.CFrame.LookVector * go
			root.AssemblyLinearVelocity = V3(v.X, root.AssemblyLinearVelocity.Y, v.Z)
		end
		-- pose
		local p = poseAt(time)
		local yaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
		local turnRate = ((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi) / math.max(real, 1e-3)
		lastYaw = yaw
		lean += ((if clip.stride > 0 then math.clamp(turnRate * 0.05, -0.3, 0.3) else 0) - lean) * math.min(1, real * 9)
		p.j[1] = CFrame.Angles(0, 0, lean) * p.j[1] -- banks into turns
		if freeze > 0 then p.j[2] *= CFrame.Angles(math.sin(os.clock() * 160) * 0.02, 0, 0) end
		local places = finish(p)
		for i, name in ORDER do joints[name].j.Transform = if i == 1 then p.j[1] + p.pel * scale else p.j[i] end
		weapons.main.grip.C0 = p.main
		weapons.r.grip.C0, weapons.l.grip.C0 = p.r, p.l
		shown = p
		X.guard(clip.name:find("Block") ~= nil, root, mode, scale, os.clock())
		-- trails follow the clip between frames, so a fast arc is round and not a polygon
		local now = root.CFrame
		if dt > 0 then
			for name, t in trails do
				local b = BLADES[name]
				if (name == "main") == (mode == "S") then
					local steps = 4
					for s = 1, steps do
						local f = s / steps
						local q = if s == steps then p else poseAt(before + (time - before) * f)
						local cf = lastPlace:Lerp(now, f) * blade(name, if s == steps then places else solve(joints, q, scale), q)
						local tip = cf * b.tip
						local v = (tip - (lastTips[name] or tip)).Magnitude / (dt / steps)
						lastTips[name] = tip
						local width = if action and time >= cutFrom then math.clamp((v - 28) / 45, 0, 1) * 0.35 else 0
						widths[name] += (width - widths[name]) * 0.22
						width = if width > 0 or widths[name] > 0.08 then widths[name] else 0
						if width > 0 then
							local c = clock
							clock = c - dt * (1 - f)
							t.add(tip, cf * b.inner, width)
							clock = c
						else t.cut() end
					end
				else t.cut() lastTips[name] = nil end
			end
		end
		lastPlace = now
		runJobs()
		for _, t in trails do t.draw(root.Position) end
		for _, d in dummies do
			if dt > 0 then
				d.vel += (-d.tilt * 260 - d.vel * 9) * dt
				d.tilt += d.vel * dt
				d.flash = math.max(0, d.flash - dt * 9)
			end
			if dt > 0 then d.open = math.max(0, d.open - dt * (if d.open > 0.8 then 0.35 else 2.2)) d.slice = math.max(0, d.slice - dt * 2.4) end
			local m = d.tilt.Magnitude
			local lean2 = if m > 1e-3 then CFrame.fromAxisAngle(V3(d.tilt.Z, 0, -d.tilt.X).Unit, math.min(m * 0.55, 1)) else CFrame.identity
			for _, x in d.parts do
				local h = x.high / 4.4
				x.p.CFrame = d.base * lean2 * CF(x.s * d.open * h * 0.9 + math.sin(x.high * 7) * d.slice * 0.7, 0, math.cos(x.high * 5) * d.slice * 0.35) * CFrame.Angles(0, math.sin(x.high * 9) * d.slice * 0.35, -x.s * d.open * h * 0.3) * x.cf
				local cam = workspace.CurrentCamera.CFrame.Position -- a target between the camera and the fighter steps out of the way
				x.p.Transparency = if (d.base.Position - cam).Magnitude < (root.Position - cam).Magnitude * 0.85 then 0.8 else 0
				x.p.Color = Color3.fromRGB(198, 196, 208):Lerp(BLACK, if d.flash > 0 then 1 else 0)
			end
		end
	end))
	-- for looking at one moment: set workspace attribute SeerPose to "S_A1,0.21"
	table.insert(connections, workspace:GetAttributeChangedSignal("SeerDo"):Connect(function()
		local what = workspace:GetAttribute("SeerDo")
		if what and acts[what] then ask(what) end
		if what == "block" then blocking = true elseif what == "unblock" then blocking = false end
		if what then workspace:SetAttribute("SeerDo", nil) end
	end))
	cleanup = function()
		for _, c in connections do c:Disconnect() end
		for _, w in weapons do w.core:Destroy() for _, b in w.bits do b.p:Destroy() end end
		X.restore()
		if scrape then (scrape.Parent :: any):Destroy() end
		gui:Destroy()
		cleanup = nil
	end
end

local first = player.Character or player.CharacterAdded:Wait()
first:WaitForChild("HumanoidRootPart")
task.wait(0.5)
ray.FilterDescendantsInstances = { first, holder }
do
	local origin = (first :: any).HumanoidRootPart.CFrame
	for _, x in { V3(0, 0, -14), V3(-9, 0, -20), V3(9, 0, -20) } do makeDummy((origin * CF(x)).Position) end
end
start(first)
player.CharacterAdded:Connect(start)
