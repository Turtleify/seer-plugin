-- Seer's effects toolkit. No effects in here, only what every effect needs and nobody sees: one clock (hitstop and slow motion included), drawn meshes,
-- particles, pictures, marks, light, mood, camera, breakable parts, test targets.   local K = require(script.Toolkit)()   once, in a LocalScript.
-- Without Player.client.luau: call K.step(dt) every frame (it returns the slowed dt) and K.stepDummies(dt); set K.ray.FilterDescendantsInstances = { character, K.holder }
-- so that nothing lands on the player. K.textures = { ["folder/name"] = "rbxassetid://.." } names the pictures. Read one function: map.py show (budget skill).
return function()
--!nocheck
local AssetService, Lighting, Run = game:GetService("AssetService"), game:GetService("Lighting"), game:GetService("RunService")
local Players = game:GetService("Players")
local V3, CF = Vector3.new, CFrame.new
local K = { rng = Random.new(), ready = false }
local rng = K.rng
local WHITE = Color3.new(1, 1, 1)

local holder = Instance.new("Folder")
holder.Name, holder.Parent = "SeerFX", workspace
K.holder = holder
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
K.ray = ray
function K.ground(pos, up, down) -- point, colour, normal, part. Looks from `up` studs above to `down` below
	local hit = workspace:Raycast(pos + V3(0, up or 4, 0), V3(0, -((up or 4) + (down or 60)), 0), ray)
	if hit then return hit.Position, hit.Instance.Color, hit.Normal, hit.Instance end
	return nil
end
function K.hex(h) return Color3.fromHex(h) end
function K.out(t) return 1 - (1 - t) ^ 3 end
function K.inn(t) return t * t * t end
function K.ease(t) return t * t * (3 - 2 * t) end
function K.back(t) local c = 1.7 return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2 end
function K.pick(t, points) -- points { {0, a}, {.3, b}, {1, c} }: numbers, vectors or colours
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if t <= b[1] then
			local f = math.clamp((t - a[1]) / math.max(b[1] - a[1], 1e-5), 0, 1)
			return if typeof(a[2]) == "number" then a[2] + (b[2] - a[2]) * f else a[2]:Lerp(b[2], f)
		end
	end
	return points[#points][2]
end

-- Clock: hitstop and slow motion slow body, effects and particles together ---------------------------
local clock, jobs, emitters = 0, {}, {}
K.freeze, K.slow = 0, 1
function K.clock() return clock end
function K.at(delay, fn, tag) table.insert(jobs, { t = clock + delay, fn = fn, tag = tag }) end
function K.anim(delay, dur, fn, tag) table.insert(jobs, { t = clock + delay, dur = dur, fn = fn, tag = tag }) end -- fn(0..1, dt), always called with 1 at the end
function K.stop(tag) for i = #jobs, 1, -1 do if jobs[i].tag == tag then local j = table.remove(jobs, i) if j.dur and j.began then pcall(j.fn, 1, 0) end end end end
function K.step(real)
	local dt = real * K.slow
	if K.freeze > 0 then K.freeze -= real dt = real * 0.02 end
	clock += dt
	local due = {}
	for _, j in jobs do if clock >= j.t then table.insert(due, j) end end
	for _, j in due do
		if j.dur then
			local t = math.min((clock - j.t) / j.dur, 1)
			j.began = true
			if t >= 1 then local i = table.find(jobs, j) if i then table.remove(jobs, i) else continue end end
			local ok, e = pcall(j.fn, t, dt)
			if not ok then warn("effect: " .. tostring(e)) local i = table.find(jobs, j) if i then table.remove(jobs, i) end end
		else
			local i = table.find(jobs, j)
			if i then table.remove(jobs, i) local ok, e = pcall(j.fn) if not ok then warn("effect: " .. tostring(e)) end end
		end
	end
	local pace = if real > 0 then math.clamp(dt / real, 0, 1) else 1
	for e in emitters do e.TimeScale = pace end
	return dt
end

-- Meshes. Colour and see-through are set per point (alpha 0..1), smooth between points. Neon glows by itself; bloom adds the halo ---
local TINY = V3(0.001, 0.001, 0.001)
local function finish(p, o)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.DoubleSided = true, false, false, false, o.shadow or false, o.double ~= false
	p.Material, p.Color, p.Transparency = o.material or Enum.Material.Neon, o.tint or WHITE, if o.solid then 0 else 0.02 -- alpha per point only works on a part that is a little see-through
	if o.tex then p.TextureID = K.tex(o.tex) end
end
local templates = {}
-- K.shape(name, fn, o): a mesh drawn once, then copied. fn(b): local i = b.v(pos, color, alpha, uv) ; b.t(i, j, k) ; b.q(a, b, c, d). Yields: call it from preload.
-- o: material, solid (no see-through), tex, tint, shadow, double
function K.shape(name, fn, o)
	o = o or {}
	local em = AssetService:CreateEditableMesh()
	local vs, cs, us, lo, hi, ps = {}, {}, {}, V3(1, 1, 1) * math.huge, V3(1, 1, 1) * -math.huge, {}
	local b = {}
	function b.v(pos, color, alpha, uv)
		table.insert(vs, em:AddVertex(pos)) table.insert(cs, em:AddColor(color or WHITE, alpha or 1)) table.insert(us, em:AddUV(uv or Vector2.zero))
		lo, hi = lo:Min(pos), hi:Max(pos)
		ps[#vs] = pos
		return #vs
	end
	function b.t(i, j, k)
		local f = em:AddTriangle(vs[i], vs[j], vs[k])
		if f then em:SetFaceColors(f, { cs[i], cs[j], cs[k] }) em:SetFaceUVs(f, { us[i], us[j], us[k] }) end
	end
	function b.q(i, j, k, l) b.t(i, j, k) b.t(i, k, l) end
	fn(b)
	for i, v in vs do em:SetPosition(v, ps[i] - (lo + hi) / 2) end -- a mesh part does not centre its mesh: do it here
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	em:Destroy()
	assert(result == Enum.CreateContentResult.Success, `shape {name}: {result}`)
	local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	finish(p, o)
	p.Name = name
	templates[name] = { part = p, size = p.Size, center = (lo + hi) / 2 }
	return templates[name]
end
-- ready-made builders for b --
function K.grid(b, nu, nv, f, closed) -- f(u 0..1, v 0..1) -> pos, color, alpha, uv
	local rows = {}
	for j = 0, nv do rows[j] = {} for i = 0, nu do local u, v = i / nu, j / nv local p, c, a, uv = f(u, v) rows[j][i] = b.v(p, c, a, uv or Vector2.new(u, v)) end end
	for j = 0, nv - 1 do for i = 0, nu - 1 do b.q(rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]) end end
end
-- one copy of a shape: o.put(cframe, scale number|Vector3, transparency 0..1, tint). o.gone() removes it
function K.make(name)
	local s = templates[name]
	if not s then return nil end
	local p = s.part:Clone()
	p.Parent = holder
	local o = { part = p, size = s.size }
	function o.put(cf, scale, fade, tint)
		if typeof(scale) == "number" then scale = V3(scale, scale, scale) end
		scale = scale or Vector3.one
		p.Size = (s.size * scale):Max(TINY)
		p.CFrame = cf * CF(s.center * scale)
		if fade then p.Transparency = math.clamp(0.02 + fade * 0.98, 0, 1) end
		if tint then p.Color = tint end
	end
	function o.gone() p:Destroy() end
	return o
end
function K.show(name, delay, dur, fn, tag) -- fn(t) -> cframe, scale, fade, tint
	K.at(delay, function()
		local o = K.make(name)
		if not o then return end
		o.put(fn(0))
		K.anim(0, dur, function(t) if t >= 1 then o.gone() else o.put(fn(t)) end end, tag)
	end, tag)
end
-- a mesh whose points can move every frame: nu x nv squares. Yields: make it in preload and keep it. Points are relative to s.origin (a CFrame).
-- s.set(i, j, pos) i 0..nu, j 0..nv ; s.color(i, j, color, alpha) ; s.uv(i, j, Vector2) ; s.place(cframe) ; s.hide() ; s.part
function K.surface(nu, nv, o)
	o = o or {}
	local em = AssetService:CreateEditableMesh()
	local far = o.reach or 60 -- how far from its origin it may stretch
	for _, s in { -1, 1 } do em:AddTriangle(em:AddVertex(Vector3.one * far * s), em:AddVertex(V3(far, far, far - 0.01) * s), em:AddVertex(V3(far - 0.01, far, far) * s)) end
	local v, c, u = {}, {}, {}
	for j = 0, nv do for i = 0, nu do
		local k = j * (nu + 1) + i
		v[k], c[k], u[k] = em:AddVertex(Vector3.zero), em:AddColor(WHITE, 1), em:AddUV(Vector2.new(i / nu, j / nv))
	end end
	for j = 0, nv - 1 do for i = 0, nu - 1 do
		local a, b, d, e = j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i
		for _, t in { { a, b, d }, { a, d, e } } do
			local f = em:AddTriangle(v[t[1]], v[t[2]], v[t[3]])
			em:SetFaceColors(f, { c[t[1]], c[t[2]], c[t[3]] }) em:SetFaceUVs(f, { u[t[1]], u[t[2]], u[t[3]] })
		end
	end end
	do -- fixed size: the engine has room for only ~8 growing meshes, but 40+ of these
		local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(em), { FixedSize = true })
		em:Destroy() em = fixed
	end
	local p = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	finish(p, o)
	p.Parent = holder
	local s = { part = p, mesh = em, nu = nu, nv = nv }
	function s.set(i, j, pos) em:SetPosition(v[j * (nu + 1) + i], pos) end
	function s.color(i, j, color, alpha) local k = c[j * (nu + 1) + i] em:SetColor(k, color) em:SetColorAlpha(k, alpha or 1) end
	function s.uv(i, j, at) em:SetUV(u[j * (nu + 1) + i], at) end
	function s.place(cf) p.CFrame = cf end
	function s.hide() for _, q in v do em:SetPosition(q, Vector3.zero) end end
	return s
end

-- Pictures: tex/<element>/<name>.png becomes K.tex("<element>/<name>") ----------------------------
function K.room() -- for tests: how many MB of the client's 80 for editable pictures and meshes are free
	local made, mb = {}, 0
	for _, s in { 1024, 512, 256, 128 } do
		while true do
			local ok, im = pcall(function() return AssetService:CreateEditableImage({ Size = Vector2.new(s, s) }) end)
			if not ok or not im then break end
			table.insert(made, im) mb += s * s * 4 / 1048576
		end
	end
	for _, x in made do x:Destroy() end
	return mb
end
function K.tex(name) return K.textures[name] or (if name:find("rbx") then name else "") end
-- Glowing pictures on meshes (SurfaceAppearance) must be editable pictures, and the whole client has room for only ~19 of 1024 (76 MB, shared with meshes; a 512 one costs a quarter).
-- So big abilities take turns: the pixels wait in normal memory, and a move writes its pictures into shared slots (under 1 ms each, no lost frame).
--   K.slot("waterbig/moon", 3)     at load, may yield: this picture lives in slot 3 (1..K.SLOTS). Two pictures that are ever seen together need different slots.
--   K.look("waterbig/moon", 1.2)      a new SurfaceAppearance to parent to a MeshPart (SmoothPlastic, white, Transparency 0.02); number = how strongly it glows
--   K.use({ "waterbig/moon", ... })   when the move begins: puts them in their slots, one a frame. K.use(names, true) = all at once, before the next frame
K.SLOTS = 7
local pics, slots, looks = {}, {}, {}
function K.slot(name, slot, size)
	if pics[name] then return end
	assert(slot >= 1 and slot <= K.SLOTS, "no such picture slot")
	local side = Vector2.new(1024, 1024)
	local image
	for _ = 1, 8 do
		local ok, x = pcall(function() return AssetService:CreateEditableImageAsync(Content.fromUri(K.tex(name))) end)
		if ok and x then image = x break end
		task.wait(0.1)
	end
	assert(image and image.Size == side, name .. ": must load and be 1024 x 1024")
	pics[name] = { slot = slot, pixels = image:ReadPixelsBuffer(Vector2.zero, side) }
	image:Destroy()
	if not slots[slot] then slots[slot] = { image = AssetService:CreateEditableImage({ Size = side }) } end
	if not slots[slot].name then K.use({ name }, true) end
end
function K.use(names, now)
	local function put(name)
		local pic = pics[name]
		local s = pic and slots[pic.slot]
		if s and s.name ~= name then s.image:WritePixelsBuffer(Vector2.zero, s.image.Size, pic.pixels) s.name = name return true end
	end
	if now then for _, n in names do put(n) end return end
	task.spawn(function() for _, n in names do if put(n) then task.wait() end end end)
end
local matte
function K.matte() -- fully rough: without it the clear parts of a flame still mirror the sky, and a glassy outline shows round it
	if not matte then
		local n = 8
		local b = buffer.create(n * n * 4)
		buffer.fill(b, 0, 255)
		matte = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		matte:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b)
	end
	return Content.fromObject(matte)
end
function K.look(name, glow)
	local slot = assert(pics[name], name .. ": call K.slot first").slot
	local key = slot .. "/" .. glow
	if not looks[key] then
		local content = Content.fromObject(slots[slot].image)
		local a = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = content, EmissiveMask = content, RoughnessMap = K.matte() })
		a.AlphaMode, a.EmissiveStrength = Enum.AlphaMode.Transparency, glow
		looks[key] = a
	end
	return looks[key]:Clone()
end
local function seq(x, default) -- a number or { {t, v}, ... }
	if x == nil then return default end
	if typeof(x) == "NumberSequence" then return x end
	if typeof(x) == "number" then return NumberSequence.new(x) end
	local k = {}
	for _, p in x do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)) end
	return NumberSequence.new(k)
end
local function tones(x)
	if typeof(x) == "ColorSequence" then return x end
	if typeof(x) == "Color3" then return ColorSequence.new(x) end
	local k = {}
	for i, c in x or { WHITE } do table.insert(k, ColorSequenceKeypoint.new((i - 1) / math.max(#x - 1, 1), c)) end
	return if #k == 1 then ColorSequence.new(k[1].Value) else ColorSequence.new(k)
end
local function range(x, a, b) return if x == nil then NumberRange.new(a, b) elseif typeof(x) == "number" then NumberRange.new(x) else NumberRange.new(x[1], x[2]) end
--[[ K.emit{ at = Vector3 | CFrame | BasePart (follows it), dir = Vector3 (where they fly, default up), box = Vector3 (area they start in), n = burst count, or rate + dur = a stream,
  tex, grid = 2|4|8 (flipbook, plays once over the life), size (number or {{t,v}}), alpha ({{t,transparency}}), color (Color3 or {c1,c2,..} over the life), life {a,b}, speed {a,b}, spread (degrees),
  accel Vector3, drag, rot {a,b}, spin {a,b}, glow = LightEmission (1 adds light, 0 covers), lit = LightInfluence, bright, squash, orient = "up"|"velocity"|"flat", z = offset to the camera, delay }
  returns the emitter's host part, removed by itself ]]
function K.emit(s)
	if s.delay then local d = s.delay s = table.clone(s) s.delay = nil K.at(d, function() K.emit(s) end, s.tag) return end
	local host = Instance.new("Part")
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow, host.Transparency, host.Size = true, false, false, false, false, 1, s.box or V3(0.05, 0.05, 0.05)
	local function aim(pos) return CFrame.fromMatrix(pos, (s.dir.Unit:Cross(if math.abs(s.dir.Unit.Y) > 0.9 then V3(1, 0, 0) else V3(0, 1, 0))).Unit, s.dir.Unit) end
	local follow = typeof(s.at) == "Instance" and s.at or nil
	local start = if follow then follow.Position elseif typeof(s.at) == "CFrame" then s.at.Position else s.at
	host.CFrame = if s.dir then aim(start) elseif typeof(s.at) == "CFrame" then s.at else CF(start)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Size, e.Transparency, e.Color = K.tex(s.tex or ""), seq(s.size, NumberSequence.new(1)), seq(s.alpha, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.15), NumberSequenceKeypoint.new(1, 1) })), tones(s.color or WHITE)
	e.Lifetime, e.Speed = range(s.life, 0.3, 0.6), range(s.speed, 0, 0)
	e.SpreadAngle = Vector2.new(s.spread or 0, s.spread or 0)
	e.Acceleration, e.Drag, e.Rotation, e.RotSpeed = s.accel or Vector3.zero, s.drag or 0, range(s.rot, -180, 180), range(s.spin, 0, 0)
	e.LightEmission, e.LightInfluence, e.Brightness, e.ZOffset = s.glow or 1, s.lit or 0, s.bright or 1, s.z or 0
	if s.squash then e.Squash = seq(s.squash) end
	if s.orient then e.Orientation = ({ up = Enum.ParticleOrientation.FacingCameraWorldUp, velocity = Enum.ParticleOrientation.VelocityParallel, flat = Enum.ParticleOrientation.VelocityPerpendicular })[s.orient] end
	if s.grid then
		e.FlipbookLayout = ({ [2] = Enum.ParticleFlipbookLayout.Grid2x2, [4] = Enum.ParticleFlipbookLayout.Grid4x4, [8] = Enum.ParticleFlipbookLayout.Grid8x8 })[s.grid]
		e.FlipbookMode = s.loop and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		if s.fps then e.FlipbookFramerate = NumberRange.new(s.fps) end
		if s.one then e.FlipbookMode, e.FlipbookFramerate, e.FlipbookStartRandom = Enum.ParticleFlipbookMode.Loop, NumberRange.new(0), true end -- each particle keeps one picture of the sheet
	end
	if s.box then e.Shape, e.ShapeStyle = s.shape or Enum.ParticleEmitterShape.Box, if s.shell then Enum.ParticleEmitterShapeStyle.Surface else Enum.ParticleEmitterShapeStyle.Volume end
	if s.inout then e.ShapeInOut = s.inout end
	e.LockedToPart = s.locked or false
	e.Rate, e.Enabled = s.rate or 0, s.rate ~= nil
	e.Parent, host.Parent = host, holder
	emitters[e] = true
	local last = if typeof(s.life) == "table" then s.life[2] else s.life or 0.6
	if s.n then e:Emit(s.n) end
	local function done() K.at(last + 0.05, function() emitters[e] = nil host:Destroy() end) end
	if s.rate then K.anim(0, s.dur or 1, function(t)
		if follow and follow.Parent then host.CFrame = if s.dir then aim(follow.Position) else follow.CFrame end
		if s.move then host.CFrame = s.move(t) end
		if t >= 1 then e.Enabled = false done() end
	end) else done() end
	return host, e
end
-- a flat picture in the world. bright > 1 glows. fn(t) -> cframe (its -Z side shows), size Vector2 or number, transparency, Color3
function K.picture(tex, delay, dur, fn, bright, onTop)
	K.at(delay, function()
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
		local d1, d2 = Instance.new("Decal"), Instance.new("Decal")
		d1.Face, d2.Face, d1.Texture, d2.Texture, d1.Parent, d2.Parent = Enum.NormalId.Front, Enum.NormalId.Back, K.tex(tex), K.tex(tex), p, p
		d1.ZIndex, d2.ZIndex = onTop or 1, onTop or 1
		local function put(t)
			local cf, size, fade, c = fn(t)
			if typeof(size) == "number" then size = Vector2.new(size, size) end
			p.CFrame, p.Size = cf, V3(size.X, size.Y, 0.05)
			c = c or WHITE
			local g = bright or 1
			for _, d in { d1, d2 } do d.Transparency, d.Color3 = fade or 0, Color3.new(c.R * g, c.G * g, c.B * g) end
		end
		put(0)
		p.Parent = holder
		K.anim(0, dur, function(t) if t >= 1 then p:Destroy() else put(t) end end)
	end)
end
function K.mark(tex, pos, normal, size, dur, color, bright, turn, grow) -- a mark lying on the ground (or wall): opens at once, fades at the end
	local up = normal or V3(0, 1, 0)
	local base = CFrame.lookAlong(pos + up * (0.03 + rng:NextNumber() * 0.05), up, if math.abs(up.Y) > 0.9 then V3(0, 0, 1) else V3(0, 1, 0)) * CFrame.Angles(0, 0, turn or rng:NextNumber(0, 6.28))
	K.picture(tex, 0, dur, function(t) return base, size * (if grow then (1 - grow) + grow * K.out(math.min(1, t * 6)) else 1), if t > 0.65 then (t - 0.65) / 0.35 else 0, color end, bright)
end
function K.light(at, color, power, range, dur, shadows, tail, rise) -- rise: seconds it takes to come up (ice glows on, it does not switch on). at: Vector3 or part. Falls off by itself
	local a = Instance.new("Attachment")
	if typeof(at) == "Instance" then a.Parent = at else a.Parent = workspace.Terrain a.WorldPosition = at end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Shadows, l.Brightness, l.Parent = color, range, shadows or false, if rise then 0 else power, a
	K.anim(0, dur, function(t) l.Brightness = power * (1 - t) ^ (tail or 2) * (if rise then math.min(1, t * dur / rise) else 1) if t >= 1 then a:Destroy() end end)
	return l
end
function K.facing(pos, roll) return CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, roll or 0) end

-- Camera and screen ----------------------------------------------------------------------------------
local shake, kick, zoom, last = 0, Vector3.zero, 0, CFrame.identity
local film
function K.shake(x) shake = math.max(shake, x) end -- 1 small .. 6 huge
function K.kick(v) kick += v end
function K.zoom(x) zoom = x end -- degrees of view, eases back. + wider
-- While a filmed shot runs, whatever stands between the lens and the fighter (or right at the lens) disappears at once and comes back after the film. K.focus = fn() -> Vector3 for another subject; K.focus = false = off.
-- Hiding a map part yourself? Remember K.seen(part), not its LocalTransparencyModifier: that may be this fade's value.
local faded = {} -- part -> the value written last
function K.seen(p) return if faded[p] then 0 else p.LocalTransparencyModifier end
local look = OverlapParams.new()
look.FilterType = Enum.RaycastFilterType.Exclude
local function clearView(cam, dt)
	local want, filmed = {}, film ~= nil and film.fn ~= nil
	local me = Players.LocalPlayer.Character
	if film and film.fn and K.focus ~= false and me then
		local eye = cam.CFrame.Position
		local at = if K.focus then K.focus() else me:FindFirstChild("UpperTorso") and me.UpperTorso.Position
		look.FilterDescendantsInstances = { me, holder }
		if at then
			for _, p in cam:GetPartsObscuringTarget({ at, at + V3(0, 2, 0), at - V3(0, 2, 0) }, { me, holder }) do want[p] = true end
			local d = at - eye
			if d.Magnitude > 1 then for _, p in workspace:GetPartBoundsInBox(CFrame.lookAt(eye + d / 2, at), V3(4, 5, d.Magnitude), look) do want[p] = true end
				for _, p in workspace:GetPartBoundsInBox(CFrame.lookAt(eye + d * 0.36, at), V3(17, 5, d.Magnitude * 0.72), look) do if p.Size.Y > 3 then want[p] = true end end end -- nothing tall crowds the front of a filmed picture
		end
		for _, p in workspace:GetPartBoundsInRadius(eye, 5, look) do want[p] = true end
		for _, p in workspace:GetPartBoundsInRadius(eye, 13, look) do if p.Size.Y > 3 then want[p] = true end end -- before the lens backs into it
		for _, d in K.dummies do if (d.pos + V3(0, 3, 0) - eye).Magnitude < 14 then for _, x in d.parts do want[x.p] = true end end end -- a dummy right at the lens fills the picture, wherever it stands
	end
	if not filmed and me and me:FindFirstChild("UpperTorso") then -- a dummy between the player's own camera and the fighter steps out of the way
		local eye, at = cam.CFrame.Position, me.UpperTorso.Position
		local to = at - eye
		for _, d in K.dummies do
			local o = d.pos + V3(0, 3, 0) - eye
			local k = o:Dot(to) / math.max(1, to:Dot(to))
			if k > 0 and k < 0.95 and (o - to * k).Magnitude < 3.2 or o.Magnitude < 8 then for _, x in d.parts do want[x.p] = true end end
		end
	end
	for p in want do
		if not faded[p] and p.LocalTransparencyModifier < 0.01 and p.Transparency < 1 and math.max(p.Size.X, p.Size.Z) < 60 then faded[p] = 0 end
	end
	for p, v in faded do
		if not p.Parent or math.abs(p.LocalTransparencyModifier - v) > 0.02 then faded[p] = nil continue end -- somebody else has taken it over
		local now = if want[p] or filmed then math.min(1, v + dt * 40) else math.max(0, v - dt * 10) -- gone within two frames and gone until the film ends: half see-through walls look broken
		p.LocalTransparencyModifier = now
		for _, c in p:GetChildren() do if c:IsA("Decal") then c.LocalTransparencyModifier = now end end
		faded[p] = if now == 0 and not want[p] and not filmed then nil else p.LocalTransparencyModifier
	end
end
function K.hideNow(p) p.LocalTransparencyModifier = 1 for _, c in p:GetChildren() do if c:IsA("Decal") then c.LocalTransparencyModifier = 1 end end faded[p] = 1 end -- handed over unseen: it fades in once the film is over
function K.film(fn, back) -- cinematic camera: fn(dt) -> cframe, fov. K.film(nil, seconds) eases back to the player's own camera
	if fn then film = { fn = fn } elseif film then film = { from = film.cf or workspace.CurrentCamera.CFrame, fov = film.fov or 70, t = 0, dur = back or 0.5 } end
end
function K.filming() return film ~= nil and film.fn ~= nil end
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Parent = "SeerScreen", true, false, 3, Players.LocalPlayer:WaitForChild("PlayerGui")
local function frame(pos, size, color) local f = Instance.new("Frame") f.Position, f.Size, f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency, f.Parent = pos, size, color, 0, 1, gui return f end
local wash = frame(UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), WHITE)
local barA, barB = frame(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0), Color3.new()), frame(UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Color3.new())
barA.BackgroundTransparency, barB.BackgroundTransparency, barB.AnchorPoint = 0, 0, Vector2.new(0, 1)
function K.wash(color, from, dur, delay) -- the whole screen in one colour, from (0..1 strength) fading away. Use briefly
	K.at(delay or 0, function() wash.BackgroundColor3 = color K.anim(0, dur, function(t) wash.BackgroundTransparency = 1 - from * (1 - t) ^ 1.5 end, "wash") end)
end
function K.bars(on, dur) local a, b = barA.Size.Y.Scale, if on then 0.11 else 0 K.anim(0, dur or 0.4, function(t) local h = a + (b - a) * K.ease(t) barA.Size, barB.Size = UDim2.fromScale(1, h), UDim2.fromScale(1, h) end, "bars") end

-- The world's light: K.mood{...} eases Lighting, air and grade to these values and remembers the old ones; K.mood(nil, seconds) puts everything back ------
local grade, bloom = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect")
grade.Name, bloom.Name, grade.Parent, bloom.Parent = "SeerGrade", "SeerBloom", Lighting, Lighting
bloom.Intensity, bloom.Size, bloom.Threshold = 0.45, 22, 1.05
K.grade, K.bloom = grade, bloom
local PROPS = { "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "ColorShift_Top", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
local AIR = { "Density", "Haze", "Glare", "Color", "Decay" }
local saved, moods = nil, 0
local function mixv(a, b, t) return if typeof(a) == "number" then a + (b - a) * t else a:Lerp(b, t) end
function K.mood(m, dur) -- m: any of PROPS, air = { any of AIR }, grade = { TintColor, Contrast, Saturation, Brightness }
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if not saved then
		if not m then return end
		saved = { L = {}, A = {} }
		for _, k in PROPS do saved.L[k] = Lighting[k] end
		if air then for _, k in AIR do saved.A[k] = air[k] end end
	end
	moods += 1
	local mine, from, fromA, fromG, was = moods, {}, {}, {}, saved
	for _, k in PROPS do from[k] = Lighting[k] end
	if air then for _, k in AIR do fromA[k] = air[k] end end
	for _, k in { "TintColor", "Contrast", "Saturation", "Brightness" } do fromG[k] = grade[k] end
	local G = m and m.grade or {}
	local goal = { TintColor = G.TintColor or WHITE, Contrast = G.Contrast or 0, Saturation = G.Saturation or 0, Brightness = G.Brightness or 0 }
	K.anim(0, math.max(dur or 0.4, 0.01), function(t)
		if mine ~= moods then return end
		local e = K.ease(t)
		for _, k in PROPS do Lighting[k] = mixv(from[k], (m and m[k]) or was.L[k], e) end
		if air then for _, k in AIR do air[k] = mixv(fromA[k], (m and m.air and m.air[k]) or was.A[k], e) end end
		for k, v in goal do grade[k] = mixv(fromG[k], v, e) end
		if t >= 1 and not m then saved = nil end
	end)
end
-- While an empowered weapon is swung the world steps back a little, so that its light has something dark to stand on. Never touches a mood that an ability has set
local dimmed, dimEnd, easing
function K.dim(dark, tint, hold)
	if saved and dimmed ~= moods and easing ~= moods then return end -- easing: the last dimming is just wearing off, so it may start again
	dimEnd = clock + (hold or 0.75)
	if dimmed then return end
	local e, lit = if saved then saved.L.ExposureCompensation else Lighting.ExposureCompensation, if saved then saved.L.Brightness else Lighting.Brightness
	K.mood({ ExposureCompensation = e - dark, Brightness = lit * 0.62, grade = { TintColor = tint, Contrast = 0.07, Saturation = 0.02 } }, K.dimIn or 0.32)
	dimmed = moods
	local function look()
		if dimmed ~= moods then dimmed = nil return end
		if clock < dimEnd then K.at(dimEnd - clock + 0.01, look) return end
		dimmed = nil K.mood(nil, 0.55) easing = moods
	end
	K.at(hold or 0.75, look)
end
local flips = {}
function K.flip(frames) for _ = 1, frames or 1 do table.insert(flips, "flip") end table.insert(flips, "bleach") end -- frames of opposite colours, then one bleached
K.stark = 0 -- 0..1: the impact frame. The world goes black and colourless, and only what glows is left
local flipGrade = Instance.new("ColorCorrectionEffect")
flipGrade.Name, flipGrade.Parent = "SeerFlip", Lighting
Run:BindToRenderStep("SeerUnshake", Enum.RenderPriority.Camera.Value - 1, function() workspace.CurrentCamera.CFrame *= last:Inverse() last = CFrame.identity end)
Run:BindToRenderStep("SeerCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	local f = table.remove(flips, 1)
	flipGrade.Contrast, flipGrade.Saturation, flipGrade.Brightness = if f == "flip" then -2 elseif f then 0.7 else 0.95 * K.stark, if f == "bleach" then -1 elseif f then 0 else -K.stark, if f == "bleach" then 0.08 elseif f then 0 else -0.2 * K.stark
	shake *= math.exp(-6 * dt)
	kick *= math.exp(-12 * dt)
	zoom *= math.exp(-5 * dt)
	local fov = 70
	if film then
		if film.fn then
			local ok, cf, v = pcall(film.fn, dt)
			if ok and cf then film.cf, film.fov = cf, v or 70 else if not ok then warn("camera: " .. tostring(cf)) end film.cf, film.fov = film.cf or cam.CFrame, film.fov or 70 end
			cam.CFrame, fov = film.cf, film.fov
			cam.Focus = CF(film.cf.Position + film.cf.LookVector * 20)
		else
			film.t += dt / film.dur
			local e = K.ease(math.min(film.t, 1))
			cam.CFrame, fov = film.from:Lerp(cam.CFrame, e), film.fov + (70 - film.fov) * e
			if film.t >= 1 then film = nil end
		end
	end
	cam.FieldOfView = math.clamp(fov + zoom, 10, 115)
	clearView(cam, dt)
	if shake < 0.02 and kick.Magnitude < 0.01 then return end
	local n = os.clock() * 22
	last = CF(cam.CFrame:VectorToObjectSpace(kick)) * CFrame.Angles(math.rad(math.noise(n, 1) * shake), math.rad(math.noise(n, 7) * shake), math.rad(math.noise(n, 13) * shake * 1.3))
	cam.CFrame *= last
end)

-- Targets ----------------------------------------------------------------------------------------------
K.dummies = {} -- each: base CFrame (home), pos Vector3 (where it is now, feet), K.push(d, velocity), d.grab = fn() -> Vector3 (held there while set), d.flash
function K.addDummy(pos)
	local g = K.ground(pos, 8) or pos
	local d = { base = CF(g), pos = g, vel = Vector3.zero, tilt = Vector3.zero, tv = Vector3.zero, spin = 0, flash = 0, parts = {}, glow = WHITE }
	for _, x in { { V3(1.9, 0.35, 1.9), V3(0, 0.18, 0) }, { V3(0.45, 1.5, 0.45), V3(0, 1.05, 0) }, { V3(1.7, 1.9, 1), V3(0, 2.7, 0) }, { V3(3.5, 0.42, 0.42), V3(0, 3.2, 0) }, { V3(1.05, 1.1, 1.05), V3(0, 4.3, 0) } } do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color, p.Size, p.Parent = true, false, false, false, Enum.Material.SmoothPlastic, Color3.fromRGB(176, 172, 186), x[1], holder
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		table.insert(d.parts, { p = p, cf = CF(x[2]) })
	end
	table.insert(K.dummies, d)
	return d
end
function K.push(d, vel, turn) d.vel += vel d.tv += V3(vel.X, 0, vel.Z) * 0.12 d.spin += turn or 0 d.flash = 1 end
function K.near(pos, radius) local t = {} for _, d in K.dummies do local o = d.pos - pos if V3(o.X, 0, o.Z).Magnitude < radius then table.insert(t, d) end end return t end
function K.stepDummies(dt)
	for _, d in K.dummies do
		if d.grab then
			local want = d.grab()
			d.vel = (want - d.pos) / math.max(dt, 1e-3) * 0.25
			d.pos = d.pos:Lerp(want, math.min(1, dt * 14))
			d.tv += V3(math.noise(clock * 3, d.base.X), 0, math.noise(d.base.Z, clock * 3)) * dt * 30
		else
			local floor = d.base.Y
			if d.pos.Y > floor + 0.02 or d.vel.Y > 0.5 then d.vel += V3(0, -75, 0) * dt else
				local home = V3(d.base.X - d.pos.X, 0, d.base.Z - d.pos.Z)
				d.vel = V3(d.vel.X, 0, d.vel.Z) * math.exp(-5 * dt) + home * dt * 5
			end
			d.pos += d.vel * dt
			if d.pos.Y < floor then d.pos = V3(d.pos.X, floor, d.pos.Z) d.vel = V3(d.vel.X * 0.6, math.abs(d.vel.Y) * 0.2, d.vel.Z * 0.6) end
		end
		d.tv += (-d.tilt * 150 - d.tv * 8) * dt
		d.tilt += d.tv * dt
		d.spin *= math.exp(-1.6 * dt)
		d.yaw = (d.yaw or 0) + d.spin * dt
		if math.abs(d.spin) < 0.3 and d.pos.Y < d.base.Y + 0.1 then d.yaw *= math.exp(-3 * dt) end
		d.flash = math.max(0, d.flash - dt * 7)
		local m = d.tilt.Magnitude
		local lean = if m > 1e-3 then CFrame.fromAxisAngle(V3(d.tilt.Z, 0, -d.tilt.X).Unit, math.min(m, 1.3)) else CFrame.identity
		for _, x in d.parts do
			x.p.CFrame = CF(d.pos) * lean * CFrame.Angles(0, d.yaw, 0) * x.cf
			x.p.Color = Color3.fromRGB(176, 172, 186):Lerp(d.glow, d.flash * 0.85)
		end
	end
end
-- Things in the world that can break: K.smashables(pos, radius) -> parts standing there (not floors). K.smash(part, from, power, back, tint) hides the real part on this screen, throws
-- jagged pieces of it away from `from`, and after `back` seconds grows it whole again ---------
local broken, rubble = {}, 0
function K.smashables(pos, radius)
	local list = {}
	for _, p in workspace:GetPartBoundsInRadius(pos, radius) do
		if p:IsA("BasePart") and p.Transparency < 0.5 and p.Size.Magnitude < 60 and not broken[p] and not p:IsDescendantOf(holder) and not (p.Parent and p.Parent:FindFirstChildOfClass("Humanoid")) and p.Name ~= "Baseplate" then table.insert(list, p) end
	end
	return list
end
local function under(pos) -- the floor that stays: looks down through whatever is broken or standing upright (a pillar's own top is no floor for its pieces)
	local y = pos.Y
	for _ = 1, 8 do
		local hit = workspace:Raycast(V3(pos.X, y, pos.Z), V3(0, -90, 0), ray)
		if not hit then return nil end
		local z = hit.Instance.Size
		if not broken[hit.Instance] and (hit.Instance:IsA("Terrain") or z.Y <= math.min(z.X, z.Z)) then return hit.Position end
		y = hit.Position.Y - 0.05
	end
	return nil
end
function K.smash(p, from, power, back, edge) -- edge: colour of the broken faces (glowing) or nil
	if broken[p] then return end
	broken[p] = true
	local was, cf, size = K.seen(p), p.CFrame, p.Size
	faded[p] = nil -- from here on the breaking owns it, not the clear view
	p.LocalTransparencyModifier = 1
	local drawn = {} -- pictures on the part go and come back with it
	for _, c in p:GetChildren() do if c:IsA("Decal") then table.insert(drawn, c) c.LocalTransparencyModifier = 1 end end
	-- cut like stone breaks: split the longest side at an uneven place, again and again. Some cuts stop early (slabs), others go on (chips)
	local pieces = {}
	local most = if rubble > 420 then 2 elseif rubble > 220 then 4 else 5 -- a whole house at once: fewer, bigger pieces each
	local function cut(c0, sz, deep)
		local long = math.max(sz.X, sz.Y, sz.Z)
		if deep >= most or long < 0.7 or (deep >= 2 and long < 3.4 and rng:NextNumber() < 0.3) then table.insert(pieces, { c0, sz }) return end
		local axis = if long == sz.Y then V3(0, 1, 0) elseif long == sz.X then V3(1, 0, 0) else V3(0, 0, 1)
		local at = rng:NextNumber(0.22, 0.78)
		cut(c0 * CF(axis * long * (at - 1) / 2), sz - axis * long * (1 - at), deep + 1)
		cut(c0 * CF(axis * long * at / 2), sz - axis * long * at, deep + 1)
	end
	cut(cf, size, 0)
	rubble += #pieces
	local whole, near = size.X * size.Y * size.Z, 1e9
	for _, x in pieces do near = math.min(near, (x[1].Position - from).Magnitude) end
	for _, x in pieces do
		local home, sz = x[1], x[2]
		local roll = rng:NextNumber()
		local c = Instance.new(if roll < 0.45 then "WedgePart" elseif roll < 0.6 then "CornerWedgePart" else "Part")
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Material = true, false, false, false, true, p.Material
		local shade = p.Color:Lerp(Color3.new(), rng:NextNumber(0, 0.28))
		c.Color, c.Size = shade, sz * rng:NextNumber(0.8, 1)
		local small = 1 - math.min(1, (sz.X * sz.Y * sz.Z / whole * 7) ^ 0.4) -- 0 a slab .. 1 a chip
		local away = home.Position - from
		local reach = away.Magnitude
		local hard = power * (0.35 + 0.95 * small) * rng:NextNumber(0.6, 1.25) / (1 + (reach - near) * 0.035) -- chips fly, slabs topple
		local vel = (away.Unit * 26 + V3(rng:NextNumber(-9, 9), rng:NextNumber(4, 26), rng:NextNumber(-9, 9))) * hard
		local spin, floor = rng:NextUnitVector() * (1.2 + 13 * small) * rng:NextNumber(0.5, 1.2), under(home.Position)
		local pos, rot, life, wait = home.Position, home.Rotation, rng:NextNumber(1.7, 2.5) + 0.8 * (1 - small), (reach - near) / 90 -- the break runs through the stone
		local rest = math.min(sz.X, sz.Y, sz.Z) * 0.4
		c.CFrame, c.Parent = home, holder
		K.anim(0, life, function(t, dt)
			if edge then c.Color = shade:Lerp(edge, math.max(0, 0.6 - t * 1.6)) end
			if t >= 1 then c:Destroy() rubble -= 1 return end
			if t > 0.85 then c.Transparency = (t - 0.85) / 0.15 end
			wait -= dt
			if wait > 0 then return end
			vel += V3(0, -92, 0) * dt
			vel *= math.exp(-0.9 * small * dt)
			pos += vel * dt
			local low = floor and floor.Y + rest or -1e9
			if pos.Y < low then pos = V3(pos.X, low, pos.Z) vel = V3(vel.X * 0.5, math.abs(vel.Y) * (0.08 + 0.25 * small), vel.Z * 0.5) spin *= 0.35 end
			if spin.Magnitude > 0.05 then rot = CFrame.fromAxisAngle(spin.Unit, spin.Magnitude * dt) * rot end
			c.CFrame = rot + pos
		end)
	end
	K.at(back or 6, function()
		K.anim(0, 0.6, function(t) p.LocalTransparencyModifier = 1 + (was - 1) * t for _, c in drawn do c.LocalTransparencyModifier = p.LocalTransparencyModifier end if t >= 1 then broken[p] = nil end end) -- not breakable again until whole
	end)
end
function K.cue(name, at, power) if K.sound then K.sound(name, at, power) end end -- every visible event says its name here; the sound module answers
return K
end
