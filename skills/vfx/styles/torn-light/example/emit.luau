--!nocheck
-- The particle helper Bursts.luau calls as K.emit: one table in, one burst or stream out, cleaned up by itself.
-- K needs tex(name) -> asset id, at(delay, fn, tag) and anim(delay, seconds, fn(0..1)). Load it with require(emit)(K, folder)
return function(K, holder)
	local V3, CF, WHITE, emitters = Vector3.new, CFrame.new, Color3.new(1, 1, 1), {}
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
end
