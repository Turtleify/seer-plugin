--!nocheck
-- WORKED EXAMPLE of the torn light style (see ../README.md): the two bursts in the stills. Not a library: learn the layering, then design your own.
-- K is a small toolkit: K.emit (emit.luau), K.at(delay, fn), K.anim(delay, seconds, fn(0..1)), K.tex(name) -> asset id, K.out = ease-out, K.rng, K.hex, K.holder = a folder,
-- K.light / K.shake / K.zoom / K.cue = light, camera and sound, K.freeze = seconds the clock stands still
return function(K)
	local V3, CF, UP, WHITE = Vector3.new, CFrame.new, Vector3.yAxis, Color3.new(1, 1, 1)
	local rng, hex = K.rng, K.hex
	local function r(a, b) return rng:NextNumber(a, b) end
	local A = {}
	A.BLUE = { core = WHITE, arc = WHITE, near = hex("9dbcff"), far = hex("8a6cff"), tint = hex("ff8ec4"), mid = hex("6f9dff"), halo = hex("3d62ff"), haze = hex("8ea2ff"), shard = hex("4a68ff"), deep = hex("1b2a78"), ink = hex("0b0e1c"), mark = hex("3a43c8"), accent = hex("ff5c78"), light = hex("7fa4ff") }
	A.ORANGE = { core = hex("fff4c0"), arc = hex("ffd27a"), near = hex("ff9c30"), far = hex("ff3c12"), tint = hex("ff7a3a"), mid = hex("ff8a1c"), halo = hex("ff5a0c"), haze = hex("ff9448"), shard = hex("ff6a12"), deep = hex("7a2406"), ink = hex("24100a"), mark = hex("ff6c0c"), accent = hex("ff6a4a"), light = hex("ffa040") }

	-- One stroke through the air: a Beam along a curve, drawn from its root and then eaten from its root. p1 / p2 pull the curve
	local host
	local function stroke(o)
		K.at(o.delay or 0, function()
			if not host or not host.Parent then host = Instance.new("Part") host.Name, host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency, host.Size, host.CFrame, host.Parent = "Strokes", true, false, false, false, 1, Vector3.one, CF(), K.holder end
			local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			local function axis(x) local s = if math.abs(x.Y) > 0.95 then V3(0, 0, 1) else UP local z = x:Cross(s).Unit return x, z:Cross(x) end
			local d0, d1 = o.p1 - o.from, o.to - o.p2
			local x, y = axis(d0.Unit) a.CFrame = CFrame.fromMatrix(o.from, x, y)
			x, y = axis(d1.Unit) b.CFrame = CFrame.fromMatrix(o.to, x, y)
			a.Parent, b.Parent = host, host
			beam.Attachment0, beam.Attachment1, beam.CurveSize0, beam.CurveSize1, beam.Segments, beam.FaceCamera = a, b, d0.Magnitude, d1.Magnitude, 40, true
			beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = K.tex("anime/" .. o.tex), Enum.TextureMode.Stretch, 1, -(o.run or 0)
			local phase = r(0, 6.28)
			beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset, beam.Color = o.glow or 0, 0, o.bright or 1, o.z or 0, if typeof(o.color) == "ColorSequence" then o.color else ColorSequence.new(o.color)
			local draw, hold, tear = o.draw or 0.08, o.hold or 0.12, o.tear or 0.2
			local all = draw + hold + tear
			local function put(t)
				local s = t * all
				local head = K.out(math.min(1, s / draw)) * 1.12
				local tail = if s > draw + hold then ((s - draw - hold) / tear) ^ 1.6 * 1.12 - 0.06 else -0.2
				local w = o.width * (if s > draw + hold then 1 - 0.55 * (s - draw - hold) / tear else 0.8 + 0.2 * math.min(1, s / draw))
				beam.Width0, beam.Width1 = w, if o.run then w * 0.25 else w
				if o.sway then beam.CurveSize0, beam.CurveSize1 = d0.Magnitude * (1 + o.sway * math.sin(s * 21 + phase)), d1.Magnitude * (1 + o.sway * math.cos(s * 17 + phase)) end -- it strains, it does not lie still
				local keys, last = {}, -1
				local function key(e, x) e = math.clamp(e, 0, 1) if e <= last + 0.0011 then return end last = e table.insert(keys, NumberSequenceKeypoint.new(e, x)) end
				local function see(e) return if e < tail or e > head then 1 else o.clear or 0 end
				if head < 0.05 or s < 0.012 then beam.Transparency = NumberSequence.new(1) return end -- nothing drawn yet: two keys alone would show the whole arc as one long fade
				key(0, see(0))
				if tail > 0 then key(tail, 1) key(tail + 0.03, see(tail + 0.03)) end
				if head < 1 then key(head - 0.04, see(head - 0.04)) key(head, 1) end
				if last < 0.998 then last = 0 table.insert(keys, NumberSequenceKeypoint.new(1, see(1))) else keys[#keys] = NumberSequenceKeypoint.new(1, see(1)) end
				beam.Transparency = NumberSequence.new(keys)
			end
			put(0) beam.Parent = host
			K.anim(0, all, function(t) if t >= 1 then a:Destroy() b:Destroy() beam:Destroy() else put(t) end end)
		end)
	end
	A.stroke = stroke
	-- a whole arc: ink behind, colour round it, white in front
	local function arc(P, from, to, high, w, o)
		o = o or {}
		local p1 = o.p1 or from + UP * high * 1.05 + (to - from) * (o.lean or 0.10)
		local p2 = o.p2 or to + UP * (from.Y - to.Y + high) * 0.95 - (to - from) * 0.12
		local base = { from = from, to = to, p1 = p1, p2 = p2, delay = o.delay, draw = o.draw, hold = o.hold, tear = o.tear }
		local function add(x) for k, v in base do if x[k] == nil then x[k] = v end end stroke(x) end
		local off = (workspace.CurrentCamera.CFrame.LookVector * V3(1, 0, 1)).Unit
		if o.ink ~= false then
			local s = o.inkOff or V3(0, -0.8, 0)
			add({ tex = "brush" .. rng:NextInteger(1, 3), from = from + s * 0.4, to = to + s, p1 = p1 + s * 1.6, p2 = p2 + s * 1.6, width = w * (o.inkWide or 0.95), color = P.ink, z = 0.1, delay = (o.delay or 0) + 0.02, hold = (o.hold or 0.12) + 0.05, tear = (o.tear or 0.2) + 0.03, sway = 0.05 })
		end
		if o.bare then return end
		-- the glow is a staircase of colours, widest and deepest first: far, halo, mid, near, white. Every step is a ragged body or its own blur; threads of force run along it
		add({ tex = "halo", width = w * 2.6, color = P.haze, z = -0.9, glow = 0.12, bright = 1.6, clear = 0.2 }) -- against a bright day light alone cannot tint: the haze is laid on as colour
		add({ tex = "surge2g", width = w * 2.3, color = P.far, z = -0.3, glow = 0.1, bright = 1.2, clear = 0.45, hold = (o.hold or 0.12) + 0.05, sway = 0.10 })
		add({ tex = "halo", width = w * 2.1, color = P.tint, z = -0.25, glow = 0.2, bright = 1.3, clear = 0.35, sway = 0.10 })
		add({ tex = "surge1g", width = w * 1.8, color = P.halo, z = -0.1, glow = 0.25, bright = 1.25, sway = 0.07 })
		add({ tex = "surge2", width = w * 1.45, color = P.mid, z = 0, glow = 0.1, bright = 1.2, clear = 0.05, sway = 0.08, hold = (o.hold or 0.12) + 0.03 })
		add({ tex = "current", width = w * 1.5, color = P.near, z = 0.2, glow = 0.5, bright = 1.6, run = 2.6, sway = 0.05 })
		add({ tex = "surge1", width = w * 0.95, color = P.arc, z = 0.4, glow = 1, bright = if P == A.ORANGE then 2 else 3, sway = 0.04 })
		-- what tears loose from it: scraps thrown off along the way, first at the root, last at the tip
		for i = 1, o.peel or 0 do
			local e = 0.12 + 0.8 * (i - r(0, 0.8)) / o.peel
			local u = 1 - e
			local p = from * u ^ 3 + p1 * 3 * u * u * e + p2 * 3 * u * e * e + to * e ^ 3
			local d = ((p1 - from) * u * u + (p2 - p1) * 2 * u * e + (to - p2) * e * e).Unit
			local out = (UP - d * d.Y)
			K.emit({ at = p + out * w * 0.2, dir = d + out * r(0.2, 1.1), n = 1, tex = "anime/shard" .. rng:NextInteger(1, 4), grid = 4, orient = "velocity", rot = -90, delay = (o.delay or 0) + e * (o.draw or 0.08) + r(0.02, 0.10), size = { { 0, w * 0.12 }, { 0.2, w * r(0.28, 0.5) }, { 1, w * 0.3 } }, squash = { { 0, 0.7 }, { 1, 0.2 } }, alpha = 0, color = { P.near, P.shard, P.shard, P.deep }, life = r(0.3, 0.6), speed = r(18, 46), spread = 16, drag = 3.5, glow = 0, bright = 1.3, z = 0.3 })
		end
	end
	A.arc = arc

	local function shards(P, at, dir, n, size, speed, spread, delay)
		for k = 1, 4 do
			local m = math.floor(n / 4 + (if k <= n % 4 then 1 else 0))
			if m > 0 then K.emit({ at = at, dir = dir, box = V3(1.5, 0.3, 1.5), n = m, tex = "anime/shard" .. k, grid = 4, orient = "velocity", rot = -90, delay = (delay or 0) + k * 0.006, size = { { 0, size * 0.3, size * 0.1 }, { 0.16, size, size * 0.45 }, { 1, size * 1.05, size * 0.45 } }, squash = { { 0, 0.8 }, { 0.25, 0.25 }, { 1, 0.1 } },
				alpha = 0, color = { P.near, P.shard, P.shard, P.shard:Lerp(P.deep, 0.45) }, life = { 0.42, 0.85 }, speed = speed, spread = spread, drag = 6.5, accel = V3(0, -5, 0), glow = 0, bright = 1.35, z = -0.3 }) end
		end
	end
	local function needles(o) -- sparks as long thin diamonds
		K.emit({ at = o.at, dir = o.dir, box = o.box or V3(1, 0.3, 1), n = o.n, tex = "anime/needle", orient = "velocity", rot = -90, delay = o.delay, size = { { 0, o.size * 0.5, o.size * 0.2 }, { 0.15, o.size, o.size * 0.45 }, { 1, 0 } }, alpha = 0, color = o.color, life = o.life or { 0.2, 0.5 }, speed = o.speed, spread = o.spread or 40, drag = o.drag or 5, accel = V3(0, o.fall or -8, 0), glow = o.glow or 1, bright = o.bright or 4, squash = o.thin or 0, z = o.z or 0.5 })
	end
	local function splash(P, at, size, delay, hot) -- the hit itself: tongues out of one point, painted in three tones, each inside the last
		local function layer(tex, s, color, glow, bright, z, life, d) K.emit({ at = at + UP * s * 0.45, n = 1, tex = "anime/" .. tex, grid = 4, orient = "up", rot = 0, delay = (delay or 0) + (d or 0), size = { { 0, s * 0.9 }, { 1, s } }, alpha = 0, color = color, life = life, glow = glow, bright = bright, z = z }) end
		layer("blast2", size * 0.5, P.core, 1, 3, 0.6, 0.16)
		-- the blaze: single flames standing in a ring round the hit, each with its own foot, height, lean and moment. Deep ones behind, white ones low in the middle
		local cam = (workspace.CurrentCamera.CFrame.LookVector * V3(1, 0, 1)).Unit
		local across = cam:Cross(UP)
		local function flame(x, y, s, k, color, glow, bright, z, life, d, blurred)
			local a = math.clamp(x * 2.3 / size, -0.75, 0.75) + r(-0.14, 0.14)
			local root = at + across * x - cam * y
			local base = { at = root + (across * math.sin(a) + UP * math.cos(a)) * s * 0.41, n = 1, grid = 4, orient = "up", rot = math.deg(a) * 0.8, delay = (delay or 0) + d, size = { { 0, s * 0.86 }, { 1, s } }, squash = { { 0, 0.1 }, { 0.3, 0.22 }, { 1, 0.42 } }, alpha = 0, life = life }
			local function put(tex, c, g, b, zz) local e = table.clone(base) e.tex, e.color, e.glow, e.bright, e.z = tex, c, g, b, zz K.emit(e) end
			if blurred then put("anime/lick" .. k .. "g", blurred, 0.2, 1.15, z - 0.4) end
			put("anime/lick" .. k, color, glow, bright, z)
		end
		local function row(n, wide, y, s, color, glow, bright, z, life, d, blurred)
			for i = 1, n do
				local e = (i - 0.5) / n * 2 - 1 + r(-0.14, 0.14)
				flame(e * wide * size, y * size * (1 - e * e) + r(-0.3, 0.3), s * size * (1.08 - 0.62 * math.abs(e)) * r(0.75, 1.15), rng:NextInteger(1, 3), color, glow, bright, z, life * r(0.85, 1.2), d + math.abs(e) * 0.03 + r(0, 0.05), blurred)
			end
		end
		row(6, 0.36, -0.16, 1.02, { P.shard, P.shard, P.shard:Lerp(P.deep, 0.6) }, 0, 1.2, -0.4, 0.42, 0.02, P.far)
		row(6, 0.30, -0.05, 0.9, { P.mid, P.mid, P.shard }, 0.05, 1.25, -0.1, 0.38, 0.01, P.halo)
		row(5, 0.22, 0.06, 0.72, { P.arc, P.near, P.mid }, 0.35, 1.5, 0.2, 0.36, 0)
		row(5, 0.15, 0.10, 0.54, { P.core, P.core, P.arc }, 1, 2.6, 0.5, 0.32, 0)
		row(7, 0.36, 0.18, 0.32, { P.arc, P.near, P.mid }, 0.3, 1.5, 0.4, 0.34, 0.03) -- low ones in front: nobody sees where the fire meets the floor
		K.emit({ at = at + UP * 0.12, dir = UP, n = 1, tex = "anime/glow", orient = "flat", rot = 0, delay = delay, size = { { 0, size * 1.1 }, { 0.3, size * 1.35 }, { 1, 0 } }, alpha = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }, color = P.mid, life = 0.4, speed = 0.02, glow = 0.7, bright = 1.4 }) -- light lying on the ground: it joins the blaze to the floor
		K.emit({ at = at + UP * size * 0.55, n = 1, tex = "anime/glow", rot = 0, delay = delay, size = { { 0, size * 1.3 }, { 0.3, size * 1.6 }, { 1, size * 0.8 } }, alpha = { { 0, 0.75 }, { 0.3, 0.45 }, { 1, 1 } }, color = P.haze, life = 0.42, glow = 0.12, bright = 1.6, z = -1.5 })
		K.emit({ at = at + UP * size * 0.5, n = 1, tex = "anime/glow", rot = 0, delay = delay, size = { { 0, size * 1.15 }, { 0.3, size }, { 1, 0 } }, alpha = { { 0, 0.7 }, { 0.3, 0.45 }, { 1, 1 } }, color = P.halo, life = 0.4, glow = 0.5, bright = 1.3, z = 0 })
	end
	local function floor(P, at, size, delay) -- what it does to the ground: a broken brush ring and marks torn outwards
		for _, x in { { "splat", size * 0.75, P.deep, 0, 1, 1.0, 0.72 }, { "splat", size * 0.7, P.shard, 0, 1.2, 0.5 }, { "splat", size * 0.42, P.arc, 0.8, 1.8, 0.34 }, { "ring", size * 0.78, P.mark, 0, 1.1, 0.62 }, { "scratch", size * 1.25, P.mark, 0, 1.2, 0.5 }, { "scratch", size * 0.55, P.core, 1, 3, 0.22 } } do
			K.emit({ at = at + UP * (0.08 + x[4] * 0.05), dir = UP, n = 1, tex = "anime/" .. x[1], grid = 2, orient = "flat", delay = delay, size = { { 0, x[2] * 0.45 }, { 0.14, x[2] * 0.92 }, { 1, x[2] * 1.05 } }, alpha = x[7] or 0, color = x[3], life = x[6], speed = 0.02, glow = x[4], bright = x[5], rot = { 0, 360 } })
		end
	end
	local function crumbs(P, at, n, power, delay)
		K.emit({ at = at, dir = UP, box = V3(2, 0.3, 2), n = n, tex = "anime/bit", grid = 2, one = true, delay = delay, size = { { 0, 0.24, 0.14 }, { 0.8, 0.2, 0.1 }, { 1, 0 } }, alpha = 0, color = P.ink, life = { 0.4, 0.9 }, speed = { 10 * power, 34 * power }, spread = 70, drag = 1.5, accel = V3(0, -50, 0), spin = { -500, 500 }, glow = 0 })
		K.emit({ at = at, dir = UP, box = V3(3, 0.3, 3), n = n, tex = "anime/bit", grid = 2, one = true, spin = { -400, 400 }, delay = delay, size = { { 0, 0.34, 0.2 }, { 1, 0 } }, alpha = 0, color = { P.core, P.mid }, life = { 0.3, 0.8 }, speed = { 8 * power, 30 * power }, spread = 80, drag = 2.5, accel = V3(0, -22, 0), glow = 1, bright = 4 })
	end
	local function flash(P, at, size, delay)
		K.emit({ at = at, n = 1, tex = "anime/flare", rot = { 0, 90 }, delay = delay, size = { { 0, size * 0.5 }, { 0.35, size }, { 1, size * 0.3 } }, alpha = 0, color = P.core, life = 0.075, glow = 1, bright = 5, z = 1.5 })
	end

	-- P colours, at point on the floor, side: which way the great arc leaps, far: away from the camera
	function A.blue(at, side, far)
		local P = A.BLUE
		K.cue("anime_blue", at, 1)
		flash(P, at + UP * 1.5, 8)
		splash(P, at, 7.6, 0, true)
		floor(P, at, 10.5, 0)
		arc(P, at - side * 0.4, at + side * 13.5 + UP * 5.2, 13.5, 4.6, { peel = 11, draw = 0.09, hold = 0.16, tear = 0.24, lean = 0.12, inkOff = V3(0, -2, 0) + far * 0.5 })
		arc(P, at + side * 5.4 + far, at + side * 15.5 + UP * 1.2 + far * 1.5, 9.5, 2.8, { peel = 5, delay = 0.045, hold = 0.14, tear = 0.22, inkWide = 2.1, inkOff = V3(0, -0.9, 0) + side * 0.6 })
		arc(P, at + side * 6.4 + far * 2, at + side * 13 + far * 2, 6.4, 1.4, { delay = 0.07, hold = 0.12, tear = 0.2, inkTex = "hair", inkWide = 2.4 })
		shards(P, at + UP * 2, UP - side * 0.62, 10, 2.2, { 48, 104 }, 30) shards(P, at + UP * 2, UP - side * 0.3, 9, 1.4, { 44, 108 }, 38)
		shards(P, at + UP + side * 5 + far * 2, UP + side * 0.1, 5, 1.7, { 50, 90 }, 22, 0.05) shards(setmetatable({ shard = P.ink, deep = P.ink }, { __index = P }), at + UP * 3 + side * 6 + far * 2, UP + side * 0.15, 7, 1.7, { 40, 85 }, 26, 0.04)
		needles({ at = at + UP, dir = UP - side * 0.5, n = 6, size = 3.4, color = P.mid, speed = { 40, 120 }, spread = 38 })
		needles({ at = at + UP * 1.6, dir = -side + UP * 0.12, n = 3, size = 5, thin = 0.7, color = P.mid, speed = { 60, 120 }, spread = 14, fall = 0 })
		needles({ at = at + UP * 1.6, dir = side + UP * 0.1, n = 2, size = 4.4, thin = 0.7, color = P.mid, speed = { 60, 110 }, spread = 16, fall = 0, delay = 0.03 })
		needles({ at = at + UP * 2 + side * 2, dir = UP + side * 0.35, n = 7, size = 2.4, color = P.accent, speed = { 35, 90 }, spread = 26, glow = 0, bright = 1.3, z = 0.1 })
		crumbs(P, at + UP * 0.4, 14, 1)
		local b = at + side * 12.5 + far * 3 -- where the arc comes down: a small second hit
		flash(P, b + UP, 6, 0.09) splash(P, b, 3.6, 0.09) floor(P, b, 5.5, 0.09) crumbs(P, b, 6, 0.6, 0.09)
		needles({ at = b + UP * 0.5, dir = UP, n = 8, size = 2.4, color = P.core, speed = { 25, 60 }, spread = 70, delay = 0.09 })
		K.light(at + UP * 4, P.light, 0.8, 26, 0.45, false, 1.6)
		K.shake(2.4) K.zoom(3) K.at(0.055, function() K.freeze = 0.05 end)
	end
	function A.orange(at, side, far)
		local P = A.ORANGE
		K.cue("anime_orange", at, 1)
		flash(P, at + UP * 1.5, 8)
		splash(P, at, 9.5, 0, true) splash(P, at + far * 0.6 - side * 0.8, 7.5, 0.06)
		floor(P, at, 10, 0)
		arc(P, at + side * 0.6, at + side * 10.5 + UP * 7.6, 10.5, 4.4, { peel = 10, draw = 0.09, hold = 0.14, tear = 0.24, lean = 0.16, ink = false })
		arc(P, at + side * 9.4 + UP * 7.6 + far, at + side * 13.4 + UP * 0.4 + far, 1.8, 2.8, { peel = 5, delay = 0.07, hold = 0.12, tear = 0.22, p1 = at + side * 12.4 + UP * 8 + far, p2 = at + side * 14.6 + UP * 4 + far, ink = false })
		for i, x in { { 3.2, 10.4, 11, 4.6 }, { 8.6, 14.6, 9.4, 3.8 } } do arc(P, at + side * x[1] + far * i * 0.5, at + side * x[2] + far * i * 0.5, x[3], x[4], { delay = 0.03 * i, bare = true, inkTex = "hair", inkWide = 1, inkOff = V3(r(-0.8, 0.8), r(-0.8, 0.4), 0), hold = 0.10, tear = 0.2 }) end
		arc(P, at - side * 1.6 + far, at - side * 7.4 + far * 2, 11, 3.8, { delay = 0.03, bare = true, inkWide = 1.2, inkOff = Vector3.zero, hold = 0.10, tear = 0.2 })
		shards(P, at + UP * 2, UP - side * 0.2, 10, 2.4, { 50, 102 }, 27) shards(P, at + UP * 2, UP - side * 0.1, 9, 1.5, { 48, 104 }, 35) shards(setmetatable({ shard = P.ink, deep = P.ink }, { __index = P }), at + UP * 2 - side * 2 + far * 2, UP - side * 0.3, 5, 1.7, { 45, 90 }, 24, 0.03)
		shards(P, at + UP + side * 6 + far * 2, UP, 5, 1.6, { 25, 65 }, 25, 0.05)
		needles({ at = at + UP, dir = UP, n = 6, size = 3.2, color = P.mid, speed = { 40, 120 }, spread = 40 })
		needles({ at = at + UP * 6 + side * 8, dir = side * 0.75 + UP, n = 6, size = 5.4, color = P.mid, speed = { 45, 100 }, spread = 9, delay = 0.04, fall = 0, life = { 0.3, 0.55 } })
		needles({ at = at + UP * 1.6, dir = side + UP * 0.08, n = 3, size = 5, thin = 0.7, color = { P.core, P.accent }, speed = { 60, 125 }, spread = 13, fall = 0 })
		needles({ at = at + UP * 1.6, dir = -side + UP * 0.08, n = 2, size = 4.4, thin = 0.7, color = { P.core, P.accent }, speed = { 60, 110 }, spread = 14, fall = 0 })
		crumbs(P, at + UP * 0.4, 18, 1)
		local b = at + side * 7.4 + far * 3.5
		flash(P, b + UP, 5, 0.09) splash(P, b, 3.4, 0.09) floor(P, b, 5, 0.09) crumbs(P, b, 6, 0.6, 0.09)
		K.light(at + UP * 4, P.light, 0.8, 28, 0.5, false, 1.6)
		K.shake(2.8) K.zoom(3) K.at(0.055, function() K.freeze = 0.05 end)
	end
	return A
end
