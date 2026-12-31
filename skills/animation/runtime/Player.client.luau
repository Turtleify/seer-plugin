--!nocheck
-- Seer's player: plays clips baked by rig.py on any R15 body, with blending, combos, hitstop, travel, targets, and hooks for effects. No moves in here:
-- pack.py puts yours inside. Moves.luau says what there is, Effects.luau draws it (return function(K, F) return { events = {}, .. } end).
-- Runs on this player's own screen. Other players see it through uploaded animations: ToAnimation.luau.
local AssetService = game:GetService("AssetService")
local Players, RunService, Input = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local Decode, Http = game:GetService("EncodingService"), game:GetService("HttpService")
local player = Players.LocalPlayer
local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local K = require(script.Toolkit)()
K.textures = if script:FindFirstChild("Textures") then require(script.Textures) else {}
K.dimIn = 0.12
local MOVES = require(script.Moves)
local PRE = MOVES.prefix or "S" -- clips are called S_Stance, S_Run, S_A1, S_A2 ..

-- Clips ----------------------------------------------------------------------
local ORDER = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local N, BIG = 63, 800 -- numbers in one frame; steps in one stud
local function turn(x, y, z) local v = V3(x, y, z) return if v.Magnitude > 1e-6 then CFrame.fromAxisAngle(v.Unit, v.Magnitude) else CFrame.identity end
local clips, BODY = {}, Http:JSONDecode(require(script.Body))
for _, m in script.Clips:GetChildren() do
	local raw = require(m)
	local clip = Http:JSONDecode(raw.info)
	local b = Decode:Base64Decode(buffer.fromstring(raw.data))
	clip.name, clip.frames = m.Name, {}
	for f = 0, buffer.len(b) // (N * 2) - 1 do
		local function n(i, s) return buffer.readi16(b, (f * N + i) * 2) / s end
		local function rot(i) return turn(n(i, 1e4), n(i + 1, 1e4), n(i + 2, 1e4)) end
		local frame = { j = {}, pel = V3(n(45, BIG), n(46, BIG), n(47, BIG)), mv = n(48, BIG), main = rot(52) + V3(n(49, BIG), n(50, BIG), n(51, BIG)),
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
local function legs(j) return (j.RightHip.c1 - j.RightKnee.c0).Magnitude + (j.RightKnee.c1 - j.RightAnkle.c0).Magnitude end
local home = {}
for name, x in BODY.joints do home[name] = { p = x[1], c = x[2], c0 = V3(table.unpack(x[3])), c1 = V3(table.unpack(x[4])) } end
local homeFoot = BODY.parts.RightFoot[2] / 2
local function solve(joints, pose, scale) -- every part's place, seen from the HumanoidRootPart
	local at = { HumanoidRootPart = CFrame.identity }
	for i, name in ORDER do
		local x, t = joints[name], pose.j[i]
		if i == 1 then t = t + pose.pel * scale end
		at[x.c] = at[x.p] * CF(x.c0) * t * CF(-x.c1)
	end
	return at
end

-- What is held: pieces with a place seen from the grip (up along the shaft, edge to the front). Either a kit from studio_preview.py (child WeaponKit; its pivot is
-- the grip), or the plain boxes the clips were posed with. A piece whose name has "edge" or "glow" in it takes MOVES.glow
local GLOW = MOVES.glow or { off = Color3.fromRGB(150, 160, 190), on = Color3.new(1, 1, 1) }
local held3d = { main = {}, r = {}, l = {} }
if script:FindFirstChild("WeaponKit") then
	local model = require(script.WeaponKit.Build)()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then table.insert(held3d[(MOVES.weaponHand or "main")], { part = d, cf = model:GetPivot():ToObjectSpace(d.CFrame), name = d.Name:lower() }) end
	end
elseif script:FindFirstChild("Boxes") then
	for hand, list in Http:JSONDecode(require(script.Boxes)) do
		for _, b in list do
			local part = Instance.new("Part")
			part.Size, part.Color, part.Material = V3(b[4], b[5], b[6]), Color3.fromRGB(b[8], b[9], b[10]), Enum.Material.SmoothPlastic
			part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if held3d[hand] then table.insert(held3d[hand], { part = part, cf = CF(b[1], b[2], b[3]) * CFrame.Angles(rad(b[7]), 0, 0), name = "" }) end
		end
	end
end
local HAND = { main = "RightHand", r = "RightHand", l = "LeftHand" }
local HITS = 0
while clips[`{PRE}_A{HITS + 1}`] do HITS += 1 end
HITS = math.max(HITS, 1)
local effects, ready, loading = { events = {} }, false, false
local cleanup

local function start(character)
	if cleanup then cleanup() end
	local human, root = character:WaitForChild("Humanoid"), character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Head")
	if human.RigType ~= Enum.HumanoidRigType.R15 then warn("this fighter needs an R15 body") return end
	local joints = {}
	local function readJoints()
		for _, d in character:GetDescendants() do
			if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
				local a, b = d.Attachment0, d.Attachment1
				joints[d.Name] = { p = a.Parent.Name, c = b.Parent.Name, c0 = a.Position, c1 = b.Position, j = d }
			elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then joints[d.Name] = { p = d.Part0.Name, c = d.Part1.Name, c0 = d.C0.Position, c1 = d.C1.Position, j = d } end
		end
		for _, name in ORDER do if not joints[name] then return false end end
		return true
	end
	while not readJoints() do task.wait(0.1) end
	local animate = character:FindFirstChild("Animate")
	if animate then animate.Enabled = false end
	for _, t in human:WaitForChild("Animator"):GetPlayingAnimationTracks() do t:Stop(0) end
	K.ray.FilterDescendantsInstances = { character, K.holder }
	local scale = legs(joints) / legs(home)
	local footHalf = character:WaitForChild("RightFoot").Size.Y / 2
	local connections = {}
	local mode = PRE

	-- weapons, welded to the hands
	local weapons = {}
	for name, pieces in held3d do
		if #pieces == 0 then continue end
		local core = Instance.new("Part")
		core.Size, core.Transparency, core.Massless, core.CanCollide, core.CanQuery, core.CanTouch, core.Name, core.Parent = V3(0.1, 0.1, 0.1), 1, true, false, false, false, "SeerWeapon_" .. name, K.holder
		local bits = {}
		for _, x in pieces do
			local p, w = x.part:Clone(), Instance.new("Weld")
			local lit = x.name:find("edge") or x.name:find("glow")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, not lit
			w.Part0, w.Part1, w.C0, w.Parent, p.Parent = core, p, x.cf, p, core
			table.insert(bits, { p = p, w = w, lit = lit, cf = x.cf, size = p.Size, clear = p.Transparency })
		end
		local grip = Instance.new("Weld")
		grip.Part0, grip.Part1, grip.Parent = character:WaitForChild(HAND[name]), core, core
		weapons[name] = { core = core, bits = bits, grip = grip }
	end
	local grown, growing = 1, nil
	local charge = 0 -- 0 plain .. 1 powered up
	local hidden = {}
	local function show()
		for name, w in weapons do
			local on = not hidden[name]
			for _, b in w.bits do
				b.p.Transparency = if on then b.clear else 1
				if b.lit then b.p.Color = GLOW.off:Lerp(GLOW.on, 0.3 + 0.7 * charge) end
			end
		end
	end
	show()

	local clip, time, fired = clips[mode .. "_Stance"], 0, {}
	local from, blendT, blendDur = nil, 1, 0.2
	local shown = sample(clip, 0)
	local action, ability = false, nil
	local combo, comboUntil, lastAct = 0, 0, K.clock()
	local queued, queuedAt
	local blocking, wasAir, lastMv = false, false, 0
	local target, lean, lastYaw = nil, 0, 0
	local holding, wantRelease, held = nil, false, 0 -- held: how full the charge is
	local stretch, recent = 1, {} -- this hit's travel is stretched or shortened so that he comes out behind his target
	local imbuedUntil = 0

	-- what the element modules see ------------------------------------------------------------------
	local F = { root = root, character = character, human = human, scale = scale, weapons = weapons, raise = 0, fly = {}, power = 1 }
	-- F.raise: extra studs off the ground (only the picture of the body). F.fly.main/r/l = function() return world CFrame end: that weapon leaves the hand
	function F.mode() return mode end
	function F.clip() return clip.name, time, clip end
	function F.look() return root.CFrame.LookVector end
	function F.flat() return CFrame.lookAlong(root.Position, V3(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit) end
	function F.target() return target end
	function F.feet() local g = K.ground(root.Position) return g or root.Position - V3(0, 3, 0) end
	function F.imbued() return charge > 0.5 end
	function F.hide(name, on) hidden[name] = on or nil show() end
	local gone -- parts of the body made invisible on this screen, until F.vanish(false)
	function F.vanish(on)
		if gone then for p, m in gone do if p.Parent then p.LocalTransparencyModifier = m end end gone = nil end
		if on then gone = {} for _, d in character:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then gone[d] = 0 d.LocalTransparencyModifier = 1 end end end
	end
	function F.keepGone() if gone then for p in gone do p.LocalTransparencyModifier = 1 end end end
	function F.grow(to) -- the whole weapon swells about its middle, over a tenth of a second
		local was, mine = grown, {}
		growing = mine
		if not weapons.main then return end
		local lit = weapons.main.core:FindFirstChild("Lit") -- while it is swollen it burns with a rim of light, or a dark blade is lost against a dark world
		if not lit then lit = Instance.new("Highlight") lit.Name, lit.DepthMode, lit.FillColor, lit.OutlineColor, lit.FillTransparency, lit.Adornee, lit.Parent = "Lit", Enum.HighlightDepthMode.Occluded, GLOW.on, Color3.new(1, 1, 1), 0.45, weapons.main.core, weapons.main.core end
		lit.Enabled = to > 1
		K.anim(0, 0.1, function(t)
			if growing ~= mine then return end
			grown = was + (to - was) * t
			for _, w in weapons do for _, b in w.bits do b.p.Size = b.size * grown b.w.C0 = b.cf.Rotation + b.cf.Position * grown end end
		end)
	end
	function F.weapon(name) return weapons[name].core.CFrame end -- up along the blade, edge to the front (-Z)
	function F.body() return character.UpperTorso.CFrame end -- where the body is drawn (root stays on the ground)
	local function finish(pose) end
	local places
	-- the ends of the blade seen from the grip: MOVES.blades = { m = { weapon = "main", tip = Vector3, inner = Vector3 }, .. }; events name them
	local function ends(which)
		local b = MOVES.blades and MOVES.blades[which] or { weapon = "main", tip = V3(0, 2.6, 0), inner = V3(0, 0.6, 0) }
		return b.weapon or "main", b.tip, b.inner
	end
	function F.tip(which) local name, tip = ends(which) return weapons[name].core.CFrame * tip end
	--[[ F.sweep(which, t0, t1, steps): the blade's real path in the clip that is playing, from second t0 to t1 of the clip, seen from the root as it stands NOW
	 (the clip's own travel is included). Returns a list of { t, tip = Vector3, inner = Vector3 }: put them through root.CFrame, or build a mesh and place it at root.CFrame. ]]
	function F.sweep(which, t0, t1, steps)
		local name, tip, inner = ends(which)
		local out, mv0 = {}, sample(clip, time).mv
		for i = 0, steps do
			local t = t0 + (t1 - t0) * i / steps
			local p = sample(clip, t)
			local at = finish(p)
			local cf = CF(0, 0, -(p.mv - mv0) * scale * stretch) * at[HAND[name]] * (if name == "main" then p.main else p[name])
			table.insert(out, { t = t, tip = cf * tip, inner = cf * inner, hub = cf.Position })
		end
		return out
	end
	--[[ F.hit(power, o): strikes every dummy in reach. o: reach (studs, default 7.5/6), arc (dot with the look, default .1), at (Vector3 centre instead of the fighter, then reach is a radius),
	 push (Vector3), lift (studs/s up), turn, stop (hitstop seconds), quiet (no camera or stop). Calls the element's `struck(dummy, point, power, dir)` for each and returns the list. ]]
	function F.hit(power, o)
		o = o or {}
		local struck, look = {}, root.CFrame.LookVector
		for _, d in K.dummies do
			local to = d.pos - (o.at or root.Position)
			to = V3(to.X, 0, to.Z)
			local reach = o.reach or 10
			if to.Magnitude < reach and (o.at or to.Magnitude < 2.5 or to.Unit:Dot(look) > (o.arc or -1)) then
				local away = if o.at and to.Magnitude > 0.5 then to.Unit else look
				local point = d.pos + V3(0, K.rng:NextNumber(2.3, 3.4), 0) - away * 0.7
				K.push(d, o.push or (away * 13 * power + V3(0, o.lift or 0, 0)), (o.turn or K.rng:NextNumber(-2, 2)) * power)
				d.glow = GLOW.on
				table.insert(struck, d)
				if effects.struck then effects.struck(d, point, power, away) end
			end
		end
		if #struck > 0 and not o.quiet then
			K.freeze = math.max(K.freeze, o.stop or (0.03 + 0.03 * power))
			K.shake(0.9 * power)
			K.kick(look * 0.3 * power)
			K.cue("hit", struck[1].pos, power)
		end
		return struck
	end

	local tracks, shownToOthers = {}, nil
	local function play(name, blend, act)
		if not clips[name] then warn("no clip " .. name) return end
		local was = clip.name
		from, blendT, blendDur = shown, 0, blend
		clip, time, fired, action, lastMv = clips[name], 0, {}, act or false, 0
		if act then -- a new action starts clean, whatever the last one was cut off from
			lastAct, ability = K.clock(), if act == true then nil else act
			K.slow, F.raise, F.fly = 1, 0, {}
			if next(hidden) then table.clear(hidden) show() end
			if was:find("_Block") and effects.state then effects.state("Act") end
			stretch = 1
		end
		character:SetAttribute("SeerClip", name)
		local id = MOVES.uploaded and MOVES.uploaded[name] -- what other players see; on this screen the clip itself is drawn over it
		if shownToOthers then shownToOthers:Stop(blend) shownToOthers = nil end
		if id then
			if not tracks[id] then local a = Instance.new("Animation") a.AnimationId = id tracks[id] = human.Animator:LoadAnimation(a) end
			shownToOthers = tracks[id]
			shownToOthers:Play(blend)
		end
		local act = act and game:GetService("ReplicatedStorage"):FindFirstChild("SeerAct") -- the server's half: start/templates/Act.server.luau
		if act then act:FireServer(name) end
	end
	local function face(dir) dir = V3(dir.X, 0, dir.Z) if dir.Magnitude > 0.05 then root.CFrame = CFrame.lookAlong(root.Position, dir.Unit) end end
	local function nearest(range) -- the way he is steered counts most; then whoever was not cut a moment ago
		local best, bestS = nil, 1e9
		for _, d in K.dummies do
			local to = d.pos - root.Position
			local flat = V3(to.X, 0, to.Z)
			local m = flat.Magnitude
			if m < range then
				local steer = if human.MoveDirection.Magnitude > 0.1 and m > 1 then 1 - flat.Unit:Dot(human.MoveDirection) else 0
				local score = m + steer * 30 + (if recent[d] and K.clock() - recent[d] < 1.1 then 26 else 0) + (if m < 5 then 9 else 0)
				if score < bestS then best, bestS = d, score end
			end
		end
		return best
	end
	local function aim(range, name) -- turns to the target and stretches the travel of the clip that comes, so that he ends well past it
		target = nearest(range)
		stretch = 1
		if target then
			face(target.pos - root.Position)
			recent[target] = K.clock()
			local c = clips[name]
			local goes = if c then sample(c, c.info.next or c.info.free or c.dur).mv * scale else 0
			local far = ((target.pos - root.Position) * V3(1, 0, 1)).Magnitude
			if goes > 6 then return math.clamp((far + 10) / goes, 1, 1.8) end
		elseif human.MoveDirection.Magnitude > 0.1 then face(human.MoveDirection) end
		return 1
	end
	local acts = {}
	function acts.attack()
		combo = if K.clock() < comboUntil or (action and clip.name:find("_A%d")) then combo % HITS + 1 else 1
		local name = `{PRE}_A{combo}`
		if not clips[name] then return end
		local far = aim(48, name)
		play(name, 0.05, true)
		stretch = far
	end
	function acts.dash() if not clips[PRE .. "_Dash"] then return end if human.MoveDirection.Magnitude > 0.1 then face(human.MoveDirection) end target = nil play((PRE .. "_Dash"), 0.05, true) end
	function acts.charge()
		combo, held, wantRelease = 0, 0, false
		aim(70)
		play((PRE .. "_Charge"), 0.12, 1)
	end
	local function release()
		F.power = 0.45 + 0.55 * held
		local far = aim(70, (PRE .. "_Release"))
		play((PRE .. "_Release"), 0.05, 2)
		stretch = far
		held, wantRelease = 0, false
	end
	local function allowed(what)
		if not action then return true end
		if ability then return time >= (clip.info.free or clip.dur * 0.92) end
		if what == "attack" then return time >= (clip.info.next or clip.dur * 0.75) end
		if what == "charge" then return time >= (clip.info.next or clip.dur * 0.7) * 0.9 end
		if what == "dash" then return clip.name:find("_A%d") ~= nil and time >= (clip.info.next or 0) * 0.62 or time >= clip.dur * 0.8 end
		return time >= (clip.info.next or clip.info.free or clip.dur * 0.8) * 0.9
	end
	local function ask(what)
		if what == "charge" and (not clips[PRE .. "_Charge"] or not clips[PRE .. "_Release"] or not ready or human.FloorMaterial == Enum.Material.Air) then return end
		if allowed(what) then queued = nil acts[what]() else queued, queuedAt = what, os.clock() end
	end

	-- events: the engine does what every event needs, the element module draws it ---------------------------
	local function fire(e)
		local name = e[2]
		local fn = effects.events[name]
		if fn then
			local ok, err = pcall(fn, table.unpack(e, 3))
			if not ok then warn(`{clip.name} {name}: {err}`) end
		elseif name == "hit" then F.hit(e[4] or 1) end
	end
	effects = require(script.Effects)(K, F)
	effects.events = effects.events or {}
	F.effects = effects

	-- the left hand is pulled onto the shaft on the body that really plays -----------------------------------
	local function reach(at, pose, goal, amount)
		local s, e, w = joints.LeftShoulder, joints.LeftElbow, joints.LeftWrist
		local shoulder, elbow, hand = (at[s.p] * CF(s.c0)).Position, (at[s.c] * CF(e.c0)).Position, at[w.c].Position
		goal = hand:Lerp(goal, amount)
		local a, b = (elbow - shoulder).Magnitude, (hand - elbow).Magnitude
		local d = math.clamp((goal - shoulder).Magnitude, math.abs(a - b) + 0.05, a + b - 0.01)
		local u, v = shoulder - elbow, hand - elbow
		local axis = u:Cross(v)
		if axis.Magnitude < 1e-4 then return end
		local open = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp((a * a + b * b - d * d) / (2 * a * b), -1, 1)) - math.acos(math.clamp(u.Unit:Dot(v.Unit), -1, 1)))
		local now, to = elbow + open:VectorToWorldSpace(v) - shoulder, goal - shoulder
		local swing, ax = CFrame.identity, now:Cross(to)
		if ax.Magnitude > 1e-5 then swing = CFrame.fromAxisAngle(ax.Unit, math.atan2(ax.Magnitude, now:Dot(to))) end
		local upper, lower = swing * at[s.c].Rotation, swing * open * at[e.c].Rotation
		pose.j[7] = at[s.p].Rotation:Inverse() * upper
		pose.j[8] = upper:Inverse() * lower
	end
	function finish(pose) -- fits the pose to this body: feet on the ground, second hand on the weapon
		local mine, made = solve(joints, pose, scale), solve(home, pose, 1)
		local function lowest(p, half) return math.min((p.RightFoot * V3(0, -half, 0)).Y, (p.LeftFoot * V3(0, -half, 0)).Y) end
		local want = (lowest(made, homeFoot) + BODY.height) * scale - (human.HipHeight + root.Size.Y / 2)
		pose.pel += V3(0, (want - lowest(mine, footHalf)) / scale, 0)
		mine = solve(joints, pose, scale)
		if pose.lw > 0.02 then
			reach(mine, pose, (mine.RightHand * pose.main * CF(0, pose.lg, 0)).Position, pose.lw)
			mine = solve(joints, pose, scale)
		end
		return mine
	end

	-- input and buttons ------------------------------------------------------------------------------------
	local KEYS = { [Enum.KeyCode.Q] = "dash", [Enum.KeyCode.ButtonX] = "attack", [Enum.KeyCode.ButtonB] = "dash" }
	local function down(what) if what == "attack" then holding = os.clock() end ask(what) end
	local function up() holding = nil if clip.name == (PRE .. "_Charge") then wantRelease = true elseif queued == "charge" then queued = nil end end
	table.insert(connections, Input.WindowFocusReleased:Connect(function() blocking = false up() end))
	table.insert(connections, Input.InputBegan:Connect(function(input, taken)
		if taken then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then down("attack") end
		local what = KEYS[input.KeyCode]
		if what then down(what) elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonR2 then holding = 0 ask("charge") elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL1 then blocking = true end
	end))
	table.insert(connections, Input.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL1 then blocking = false end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonX then up() end
	end))
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.Parent = "SeerMovesGui", false, player:WaitForChild("PlayerGui")
	local function label(class, parent, size, pos, text, textSize, color)
		local b = Instance.new(class)
		b.Size, b.Position, b.AnchorPoint, b.Text, b.TextSize, b.TextColor3, b.BackgroundTransparency, b.BorderSizePixel, b.Parent = size, pos, Vector2.new(0.5, 0.5), text, textSize, color, 1, 0, parent
		b.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
		return b
	end
	local help = label("TextLabel", gui, UDim2.fromOffset(460, 18), UDim2.new(0, 240, 1, -22), MOVES.help or "Click: attack   Hold click or E: charge, let go   Q: dash   F: block", 13, Color3.new(1, 1, 1))
	help.TextTransparency, help.TextStrokeTransparency = 0.1, 0.6
	local meter = Instance.new("Frame") -- how full the charge is
	meter.AnchorPoint, meter.Position, meter.Size, meter.BackgroundColor3, meter.BackgroundTransparency, meter.BorderSizePixel, meter.Visible, meter.Parent = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -70), UDim2.fromOffset(240, 5), Color3.fromRGB(8, 8, 24), 0.35, 0, false, gui
	local fill = Instance.new("Frame")
	fill.BorderSizePixel, fill.BackgroundColor3, fill.Parent = 0, Color3.fromRGB(170, 180, 255), meter
	if Input.TouchEnabled then
		for i, x in { { "Hit", "attack", 76, -74, -150 }, { "Charge", "charge", 60, -160, -120 }, { "Dash", "dash", 54, -74, -228 }, { "Block", "block", 54, -160, -200 } } do
			local b = label("TextButton", gui, UDim2.fromOffset(x[3], x[3]), UDim2.new(1, x[4], 1, x[5] - (if math.min(workspace.CurrentCamera.ViewportSize.X, workspace.CurrentCamera.ViewportSize.Y) > 500 then 110 else 0)), x[1], 15, Color3.new(1, 1, 1))
			b.BackgroundTransparency, b.BackgroundColor3 = 0.35, Color3.fromRGB(10, 12, 20)
			local r = Instance.new("UICorner") r.CornerRadius, r.Parent = UDim.new(0.5, 0), b
			if x[2] == "block" then
				b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then blocking = true end end)
				b.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then blocking = false end end)
			else
				b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then if x[2] == "charge" then holding = 0 ask("charge") else down(x[2]) end end end)
				if x[2] ~= "dash" then b.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then up() end end) end
			end
		end
		help.Visible = false
	end
	local function drawBar()
		meter.Visible = clip.name == (PRE .. "_Charge")
		fill.Size = UDim2.fromScale(held, 1)
		fill.BackgroundColor3 = if held >= 1 then Color3.new(1, 1, 1) else Color3.fromRGB(120, 124, 255)
		help.Visible = not K.filming() and not Input.TouchEnabled and workspace.CurrentCamera.ViewportSize.X > 900
	end

	table.insert(connections, human.Died:Connect(function() -- a cinematic must not hang on the dead body until the respawn
		if effects.clean then pcall(effects.clean) end
		K.film(nil, 0.1) K.mood(nil, 0.3) K.bars(false, 0.2)
		K.slow = 1
	end))
	local stepAt, measured, loops = 0, os.clock(), nil
	local paced = false
	local lag, high = nil, 0
	table.insert(connections, RunService.PreSimulation:Connect(function(real)
		if human.Health <= 0 then K.step(real) return end -- the effects and the light still finish
		if not character:FindFirstChild("LeftHand") then return end
		if os.clock() - measured > 0.5 then -- bodies change size and parts while playing
			measured = os.clock()
			if not readJoints() then return end
			scale = legs(joints) / legs(home)
			F.scale, footHalf = scale, character.RightFoot.Size.Y / 2
			for name, w in weapons do w.grip.Part0 = character[HAND[name]] end
		end
		local pace = workspace:GetAttribute("SeerSlow") -- tests: 0 stops time
		if pace then K.slow, paced = pace, true elseif paced then K.slow, paced = 1, false end
		local dt = K.step(real)
		local flatSpeed = root.AssemblyLinearVelocity * V3(1, 0, 1)
		local speed, air, moving = flatSpeed.Magnitude, human.FloorMaterial == Enum.Material.Air, human.MoveDirection.Magnitude > 0.1
		if clip.name == (PRE .. "_Charge") then
			held = math.clamp((time - 0.3) / 1.2, 0, 1)
			charge = held
			show()
			if time >= clip.dur then local a = clip.info.loop0 or 0 time = a + (time - a) % (clip.dur - a) loops = (loops or 0) + 1 end
			if loops and loops > 0 then held, charge = 1, 1 end
			if (wantRelease and (time > 0.42 or held >= 1)) or (loops or 0) > 3 then loops = nil release() end
		else
			loops = nil
			if charge > 0 and clip.name ~= (PRE .. "_Release") then charge = math.max(0, charge - real * 2) show() end
			if holding and holding > 0 and os.clock() - holding > 0.3 and queued ~= "charge" and (clip.name:find("_A%d") or not action) then queued, queuedAt = "charge", os.clock() end
		end
		if action and clip.name ~= (PRE .. "_Charge") and (time >= clip.dur or (time >= (clip.info.free or math.huge) and (moving or blocking))) then
			action, ability, comboUntil, lastAct = false, nil, K.clock() + 0.5, K.clock()
			K.slow, F.raise, F.fly = 1, 0, {}
			if next(hidden) then table.clear(hidden) show() end
		end
		if queued then
			if os.clock() - queuedAt > (if queued == "attack" then 1.3 elseif queued == "charge" then 1.6 else 0.5) then queued = nil elseif allowed(queued) then
				local q = queued
				queued = nil
				acts[q]()
			end
		end
		if not action then
			local want, blend = "Stance", 0.2
			if air then want, blend = "Air", 0.12 elseif blocking then want, blend = "Block", 0.08 elseif moving and speed > 2 then want, blend = "Run", 0.13 elseif K.clock() - lastAct > 4.5 then want, blend = "Idle", 0.45 end
			if want == "Run" or want == "Air" or want == "Block" then lastAct = K.clock() end
			if not clips[`{mode}_{want}`] then want = "Stance" end
			if clip ~= clips[`{mode}_{want}`] then
				if effects.state then effects.state(want) end
				play(`{mode}_{want}`, blend)
			end
		end
		if wasAir and not air and effects.events.land then effects.events.land() end
		wasAir = air
		-- advance
		time += dt * (if clip.stride > 0 then math.clamp(speed / (clip.stride / clip.dur * scale), 0.4, 1.8) else 1)
		blendT = math.min(blendT + dt / blendDur, 1)
		local k = K.ease(blendT)
		local playing = clip
		for i, e in clip.events do
			if clip ~= playing then break end
			local lap = if clip.name:find("Idle") then time // clip.dur else 0 -- the idle loop plays its events every round; steps go through footfall, the block runs its own
			if (fired[i] or 0) <= lap and time >= lap * clip.dur + e[1] then fired[i] = lap + 1 fire(e) end
		end
		if clip.stride > 0 and not air then
			local half = clip.dur / 2
			if math.floor(time / half) ~= stepAt then stepAt = math.floor(time / half) if effects.footfall then effects.footfall(stepAt % 2) end end
		end
		-- travel comes from the clip, so feet never skate
		human.WalkSpeed = if action or (blocking and not air) then 0 else (MOVES.speed or 21) * scale
		human:SetStateEnabled(Enum.HumanoidStateType.Jumping, not action)
		human.AutoRotate = not action
		local p = sample(clip, if clip.loop then time else math.min(time, clip.dur))
		if action then
			local go = if dt > 0 then (p.mv - lastMv) / math.max(real, 1e-3) * scale else 0
			lastMv = p.mv
			go = math.min(go * stretch, 260)
			local ahead = root.Position + root.CFrame.LookVector * math.clamp(go * 0.1, 3, 16) -- he never cuts himself off the edge of the world
			if go > 1 and not K.ground(ahead, 6, 30) then go = 0 end
			local v = root.CFrame.LookVector * go
			root.AssemblyLinearVelocity = V3(v.X, root.AssemblyLinearVelocity.Y, v.Z)
		end
		if from and k < 1 then p = mix(from, p, k) end
		local yaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
		local turnRate = ((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi) / math.max(real, 1e-3)
		lastYaw = yaw
		lean += ((if clip.stride > 0 then math.clamp(turnRate * 0.05, -0.3, 0.3) else 0) - lean) * math.min(1, real * 9)
		p.j[1] = CFrame.Angles(0, 0, lean) * p.j[1]
		if K.freeze > 0 then p.j[2] *= CFrame.Angles(math.sin(os.clock() * 160) * 0.02, 0, 0) end
		shown = table.clone(p) -- before the body fit and the raise, so blends start clean
		shown.j = table.clone(p.j)
		places = finish(p)
		p.pel += V3(0, F.raise / scale, 0)
		places = solve(joints, p, scale)
		for i, name in ORDER do joints[name].j.Transform = if i == 1 then p.j[1] + p.pel * scale else p.j[i] end
		for name, x in { main = p.main, r = p.r, l = p.l } do
			if not weapons[name] then continue end
			local hand = places[HAND[name]]
			local fly = F.fly[name]
			weapons[name].grip.C0 = if fly then (root.CFrame * hand):Inverse() * fly() else x
		end
		-- the camera trails a little behind his rushes and looks up with his leaps
		lag = if lag then lag:Lerp(root.Position, 1 - math.exp(-9 * real)) else root.Position
		high += (math.max(0, (places.UpperTorso.Position.Y - 1)) * 0.5 - high) * (1 - math.exp(-7 * real))
		local off = (lag - root.Position) * V3(1, 0, 1)
		if off.Magnitude > 11 then off = off.Unit * 11 end
		human.CameraOffset = root.CFrame:VectorToObjectSpace(off) + V3(0, high, 0)
		F.keepGone()
		if effects.step then local ok, e = pcall(effects.step, dt, real) if not ok then warn("step: " .. tostring(e)) effects.step = nil end end
		K.stepDummies(dt)
		drawBar()
	end))
	-- for tests: workspace:SetAttribute("SeerDo", "attack" | "ability3" | "switch" | "dash" | "block" | "unblock"), or "play:W_A4"
	table.insert(connections, workspace:GetAttributeChangedSignal("SeerDo"):Connect(function()
		local what = workspace:GetAttribute("SeerDo")
		if not what then return end
		workspace:SetAttribute("SeerDo", nil)
		if what == "block" then blocking = true elseif what == "unblock" then blocking = false elseif what == "release" then up() elseif what == "charge" then holding = 0 ask("charge") elseif what:sub(1, 5) == "play:" then play(what:sub(6), 0.05, true)
		elseif acts[what] then ask(what) end
	end))
	-- tests: workspace attribute SeerCam = Vector3, a camera that stays at this offset from the body; nil gives it back
	table.insert(connections, workspace:GetAttributeChangedSignal("SeerCam"):Connect(function()
		if workspace:GetAttribute("SeerCam") then K.film(function() local at, o = F.body().Position, workspace:GetAttribute("SeerCam") or V3(10, 3, 0) return CFrame.lookAt(at + o, at + V3(0, 0.5, 0)), 60 end) else K.film(nil, 0.1) end
	end))
	cleanup = function()
		for _, c in connections do c:Disconnect() end
		for _, w in weapons do w.core:Destroy() end
		if effects.clean then pcall(effects.clean) end
		K.film(nil, 0.1) K.mood(nil, 0.1) K.bars(false, 0.1)
		K.slow = 1
		gui:Destroy()
		human.CameraOffset = Vector3.zero
		F.vanish(false)
		cleanup = nil
	end
	task.spawn(function() -- the heavy shapes are drawn while the player looks around
		if ready or loading then return end
		loading = true
		local began = os.clock()
		-- one-off shapes need 10 MB for a moment, so they come while there is room; the everyday fire, which copies its meshes, last
		if effects.preload then local ok, e = pcall(effects.preload) if not ok then warn("preload: " .. tostring(e)) end end
		if K.preloadSound then K.preloadSound() end
		game:GetService("ContentProvider"):PreloadAsync((function() local t = {} for _, id in K.textures do local d = Instance.new("Decal") d.Texture = id table.insert(t, d) end return t end)())
		ready = true
		workspace:SetAttribute("SeerReady", true)
		print(string.format("Seer: ready in %.1f s", os.clock() - began))
		if workspace:GetAttribute("SeerRoom") then print(string.format("Seer: %.1f of 80 MB editable memory free", K.room())) end
	end)
end

local sounds = script:FindFirstChild("Sound")
if sounds then local ok, e = pcall(function() require(sounds)(K) end) if not ok then warn("sound: " .. tostring(e)) end end
local first = player.Character or player.CharacterAdded:Wait()
first:WaitForChild("HumanoidRootPart")
task.wait(0.5)
K.ray.FilterDescendantsInstances = { first, K.holder }
if MOVES.targets ~= false then for _, x in { V3(0, 0, -13), V3(-8, 0, -19), V3(8, 0, -19), V3(0, 0, -27) } do K.addDummy((first.HumanoidRootPart.CFrame * CF(x)).Position) end end
start(first)
player.CharacterAdded:Connect(start)
