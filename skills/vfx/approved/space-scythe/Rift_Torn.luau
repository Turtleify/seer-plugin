--!nocheck
-- TORN SPACE: the pieces of the look. Everything comes out of the cut, white at its heart, then pale, violet and a breath of magenta; night with stars stands inside; ink holds it up against the day.
-- Nothing fades: strokes are eaten from their root, scraps come apart in strips, holes shut.
return function(K, F, kit, resample)
	local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local rng, pi, C = K.rng, math.pi, kit.C
	local min, max, clamp, floor, sin, cos = math.min, math.max, math.clamp, math.floor, math.sin, math.cos
	local UP, WHITE = Vector3.yAxis, Color3.new(1, 1, 1)
	local T = {}
	local host
	local function home()
		if not host or not host.Parent then host = Instance.new("Part") host.Name, host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency, host.Size, host.CFrame, host.Parent = "Strokes", true, false, false, false, 1, Vector3.one, CF(), K.holder end
		return host
	end

	--[[ T.brush{ path = { {pos, out} .. }, tex, width, color, glow, bright, z, clear, draw, hold, tear, delay, aside (studs towards the inner side) }
	 One picture laid along the blade's real path, however far that turns: a chain of Beams, each a curve that begins where the last one ends and shows its own share of the picture. ]]
	function T.brush(o)
		K.at(o.delay or 0, function()
			local turned, path = 0, o.path
			local pts, len = resample(path, 24)
			for i = 1, 23 do
				local a, b = pts[i].pos - pts[i - 1].pos, pts[i + 1].pos - pts[i].pos
				if a.Magnitude > 1e-3 and b.Magnitude > 1e-3 then turned += math.acos(clamp(a.Unit:Dot(b.Unit), -1, 1)) end
			end
			local N = clamp(math.ceil(turned / 1.1), 1, 7)
			pts = resample(path, N * 8)
			local body, eye = F.body().Position, workspace.CurrentCamera.CFrame.Position
			local spots, beams = {}, {}
			for k = 0, N do
				local i = k * 8
				local t = pts[min(N * 8, i + 1)].pos - pts[max(0, i - 1)].pos
				t = if t.Magnitude > 1e-3 then t.Unit else UP
				local a = Instance.new("Attachment")
				a.Parent = home()
				-- between the lens and the fighter it is only a thread: he is never lost behind his own cut
				local into, to = pts[i].pos - eye, body - eye
				local q = into:Dot(to) / max(1, to:Dot(to))
				local slim = clamp(into.Magnitude / 16, 0.2, 1) * (if q > 0 and q < 0.97 then 0.35 + 0.65 * kit.smooth(2, 6, (into - to * q).Magnitude) else 1)
				local over = Instance.new("Attachment") -- the end of one piece, a hair past the start of the next: no line of daylight at the joint
				over.Parent = home()
				-- a cut that goes most of the way round is a crescent, never a tyre: it starts as a needle, is fattest late, and runs out thin
				local u = k / N
				if turned > 1.8 then slim *= 1.2 * (if u < 0.6 then 0.22 + 0.78 * (u / 0.6) else 1 - 0.6 * ((u - 0.6) / 0.4) ^ 1.4) end
				spots[k] = { a = a, over = over, w = slim, p = pts[i].pos, t = t, out = pts[i].out }
			end
			-- turned to the lens at every joint by hand: a Beam's own FaceCamera leaves a crack between two pieces. Its outer side stays outside all along
			local side = 0
			for _, s in spots do side += s.t:Cross(eye - s.p).Unit:Dot(s.out) end
			side = if side >= 0 then 1 else -1
			local function turn()
				local e = workspace.CurrentCamera.CFrame.Position
				for _, s in spots do
					local w = s.t:Cross(e - s.p)
					if w.Magnitude > 0.05 then w = w.Unit * side s.a.CFrame = CFrame.fromMatrix(s.p + w * (o.aside or 0) * min(1, s.w), s.t, w) s.over.CFrame = s.a.CFrame + s.t * (if (o.clear or 0) > 0 then 0 else 0.015) end
				end
			end
			turn()
			for k = 1, N do
				local b = Instance.new("Beam")
				local l = 0
				for i = (k - 1) * 8 + 1, k * 8 do l += (pts[i].pos - pts[i - 1].pos).Magnitude end
				local bend = math.acos(clamp(spots[k - 1].t:Dot(spots[k].t), -1, 1))
				local arm = if bend > 0.1 then l * 4 / 3 * math.tan(bend / 4) / bend else l / 3
				b.Attachment0, b.Attachment1, b.CurveSize0, b.CurveSize1, b.Segments, b.FaceCamera = spots[k - 1].a, if k < N then spots[k].over else spots[k].a, arm, arm, 90, false
				b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = K.tex(o.tex), Enum.TextureMode.Stretch, 1 / N, 0
				b:SetTextureOffset((k - 1) / N)
				b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = o.glow or 0, 0, o.bright or 1, o.z or 0
				b.Color = if typeof(o.color) == "ColorSequence" then o.color else ColorSequence.new(o.color or WHITE)
				beams[k] = b
			end
			local draw, hold, tear, clear = o.draw or 0.08, o.hold or 0.1, o.tear or 0.2, o.clear or 0
			local most = if turned > 0.6 then len / turned * 0.85 else 1e3
			local broad = min(o.width, most)
			local all = draw + hold + tear
			local function put(t)
				local s = t * all
				turn()
				local head = K.out(min(1, s / draw)) * 1.04
				local tail = if s > draw + hold then ((s - draw - hold) / tear) ^ 1.5 * 1.06 - 0.03 else -1
				local wide = broad * (if s > draw + hold then 1 - 0.55 * (s - draw - hold) / tear else 0.75 + 0.25 * min(1, s / draw))
				for k, b in beams do
					b.Width0, b.Width1 = wide * spots[k - 1].w, wide * spots[k].w
					local h, q = clamp(head * N - (k - 1), 0, 1), clamp(tail * N - (k - 1), 0, 1)
					if s < 0.012 or h < 0.06 or q > 0.94 or q > h - 0.05 then b.Transparency = NumberSequence.new(1)
					else
						local keys = {}
						local function key(e, x) table.insert(keys, NumberSequenceKeypoint.new(e, x)) end
						if q > 0.004 then key(0, 1) key(q, 1) key(min(q + 0.03, 0.97), clear) else key(0, clear) end
						if h < 0.97 then if h - 0.03 > keys[#keys].Time + 0.002 then key(h - 0.03, clear) end key(max(h, keys[#keys].Time + 0.002), 1) key(1, 1) else key(1, clear) end
						b.Transparency = NumberSequence.new(keys)
					end
				end
			end
			put(0)
			for _, b in beams do b.Parent = home() end
			K.anim(0, all, function(t) if t >= 1 then for _, b in beams do b:Destroy() end for _, s in spots do s.a:Destroy() s.over:Destroy() end else put(t) end end)
		end)
	end
	--[[ T.surge{ path, width, draw, hold, tear, delay, ink = false, thin (fewer steps), z, peel (scraps thrown off along the way), heart = false }
	 The staircase: haze, magenta, violet, full colour, pale threads, white. The night itself is a kit.wound on the same path, in front of it ]]
	function T.surge(o)
		local w, z = o.width, o.z or 0
		local function add(x) for _, k in { "path", "draw", "hold", "tear", "delay" } do if x[k] == nil then x[k] = o[k] end end T.brush(x) end
		local hold, tear, late = o.hold or 0.1, o.tear or 0.2, o.delay or 0
		local n = rng:NextInteger(1, 2)
		if o.ink ~= false then add { tex = "torn/brush" .. rng:NextInteger(1, 3), width = w * (if o.thin then 1.5 else 1.25), color = C.ink, z = z - 0.2, aside = -0.3 * w, hold = hold + 0.07, tear = tear + 0.05, delay = late + 0.015 } end
		if not o.thin then
			add { tex = "torn/halo", width = w * 3, color = C.haze, z = z - 0.26, glow = 0.15, bright = 1.4, clear = 0.35 }
			add { tex = "void/tear" .. (3 - n) .. "g", width = w * 2.5, color = C.near, z = z - 0.23, glow = 0.2, bright = 1.2, clear = 0.3, hold = hold + 0.05 }
		end
		add { tex = "void/tear" .. n .. "g", width = w * 2.05, color = C.full, z = z - 0.16, glow = 0.25, bright = 1.25 }
		add { tex = "void/tear" .. (3 - n), width = w * 1.95, color = C.violet, z = z - 0.12, glow = 0.05, bright = 1.2, hold = hold + 0.04 }
		if not o.thin then add { tex = "void/tear" .. n, width = w * 1.8, color = C.blue, z = z - 0.08, glow = 0.3, bright = 1.4 } end
		if o.heart ~= false then add { tex = "void/tear" .. n, width = w * (if w > 2.6 then 0.62 else 0.8), aside = 0.14 * w, color = WHITE, z = z, glow = 1, bright = 2.6, hold = hold * 0.1, tear = tear * 0.4 } end
		add { tex = "void/tear" .. n .. "n", width = w * 1.75, color = WHITE, z = z - 0.04, glow = 0, bright = 1.45, hold = hold + 0.06, tear = tear + 0.06 } -- as the white burns off, the night stands behind it
		for i = 1, o.peel or 0 do
			local e = 0.08 + 0.84 * (i - rng:NextNumber(0, 0.8)) / o.peel
			local k = clamp(floor(e * (#o.path - 1)) + 1, 2, #o.path - 1)
			local p, t = o.path[k], o.path[k + 1].pos - o.path[k - 1].pos
			if t.Magnitude > 1e-3 then T.scraps(p.pos + p.out * w * 0.3, 1, w * rng:NextNumber(0.55, 1), t.Unit + p.out * rng:NextNumber(0.2, 1.1), { 16, 46 }, 14, { delay = late + e * (o.draw or 0.08) + rng:NextNumber(0.02, 0.1) }) end
		end
	end

	-- pieces of night torn out of the air: sharp, coloured inside, flying fast and stopping soon. o: box, life, delay, rise
	function T.scraps(at, n, size, dir, speed, spread, o)
		o = o or {}
		size *= 0.75
		local here = if typeof(at) == "Instance" then at.Position else at
		local eye = workspace.CurrentCamera.CFrame
		local near = (here - eye.Position).Magnitude
		if near < 13 then return end -- nothing is thrown into the lens
		size *= clamp(near / 24, 0.45, 1)
		dir = dir.Unit
		local back = dir:Dot(eye.LookVector)
		dir += eye.LookVector * (0.45 - min(0, back)) -- what would fly at the lens flies past the fighter instead
		n = math.ceil(n * 1.3)
		for k = 1, 3 do
			local m = floor(n / 3) + (if (k + rng:NextInteger(0, 2)) % 3 < n % 3 then 1 else 0)
			if m > 0 then K.emit { at = at, dir = dir, box = if typeof(o.box) == "number" then V3(o.box, o.box, o.box) else o.box or V3(0.8, 0.5, 0.8), n = m, tex = "void/scrap" .. k, grid = 4, orient = "velocity", rot = -90, delay = o.delay, size = { { 0, size * 0.5, size * 0.15 }, { 0.14, size * 1.5, size * 0.7 }, { 1, size * 1.5, size * 0.6 } }, squash = { { 0, 0.5 }, { 0.3, 0.1 }, { 1, 0 } },
				alpha = 0, color = WHITE, life = o.life or { 0.4, 0.8 }, speed = speed, spread = spread or 30, drag = 6, accel = V3(0, o.rise or 1.5, 0), glow = 0, bright = 1.25, z = o.z or 0.4 } end
		end
	end
	function T.needles(at, n, size, dir, speed, spread, life)
		for i, c in { WHITE, C.blue, if rng:NextNumber() < 0.5 then C.near else C.teal } do
			local m = if i == 1 then math.ceil(n * 0.5) elseif i == 2 then floor(n * 0.35) else floor(n * 0.25)
			if m > 0 then K.emit { at = at, dir = dir, n = m, tex = "torn/needle", orient = "velocity", rot = -90, size = { { 0, size * 0.6, size * 0.25 }, { 0.15, size * 1.2, size * 0.5 }, { 1, 0 } }, alpha = 0, color = c, life = life or { 0.16, 0.42 }, speed = speed, spread = spread or 40, drag = 5, glow = if i == 3 then 0.3 else 1, bright = if i == 3 then 1.4 else 3, z = 0.5 } end
		end
	end
	function T.bits(at, n, power, dir)
		K.emit { at = at, dir = dir or UP, box = V3(1.4, 0.4, 1.4), n = max(1, floor(n * 0.6)), tex = "torn/bit", grid = 2, one = true, size = { { 0, 0.3, 0.18 }, { 0.8, 0.24, 0.12 }, { 1, 0 } }, alpha = 0, color = C.ink, life = { 0.4, 0.9 }, speed = { 8 * power, 32 * power }, spread = 75, drag = 2.5, accel = V3(0, -16, 0), spin = { -400, 400 }, glow = 0 }
		K.emit { at = at, dir = dir or UP, box = V3(2, 0.4, 2), n = max(1, floor(n * 0.6)), tex = "torn/bit", grid = 2, one = true, size = { { 0, 0.32, 0.2 }, { 1, 0 } }, alpha = 0, color = { WHITE, C.violet }, life = { 0.3, 0.8 }, speed = { 8 * power, 34 * power }, spread = 85, drag = 3, accel = V3(0, -8, 0), spin = { -400, 400 }, glow = 1, bright = 3 }
	end
	function T.glints(at, n, box, size, life) -- stars that got out: they hang in the day, wink twice and are gone
		size = size or 0.8
		K.emit { at = at, n = max(1, n), tex = "void/glint", rot = { -8, 8 }, size = { { 0, 0 }, { 0.12, size * 1.6, size * 0.8 }, { 0.3, size * 0.5 }, { 0.5, size * 1.2, size * 0.6 }, { 0.75, size * 0.35 }, { 0.85, size * 0.8 }, { 1, 0 } }, alpha = 0, color = { WHITE, C.pale, C.blue }, life = life or { 0.35, 0.95 }, speed = { 0.4, 4 }, spread = 180, drag = 2, accel = V3(0, 1.6, 0), box = if typeof(box) == "Vector3" then box else Vector3.one * (box or 1.5), glow = 0.8, bright = 2.4, z = 0.5 }
	end
	function T.fall(to, from, dur, delay) -- one needle dragged into a point, longer the nearer it gets
		local axis, start = from.Unit:Cross(UP + V3(0.01, 0, 0)).Unit, from
		K.show("beam", delay or 0, dur, function(t)
			local p = to + CFrame.fromAxisAngle(axis:Cross(from.Unit), 0.9 * t * t) * (start * (1 - t * t))
			local l = (0.4 + 1.7 * t) * (if t > 0.85 then (1 - t) / 0.15 else 1)
			return CFrame.lookAt(p, to + UP * 0.001) * ANG(0, pi / 2, 0), V3(l, l * 0.6, l * 0.6), 0, C.blue:Lerp(WHITE, t)
		end)
	end

	-- pictures that lie in the world and turn: arms round a hole, bent light. cf(t) -> CFrame, size(t) -> number, spin radians a second
	local function layer(tex, delay, dur, cf, size, spin, color, bright, fade)
		local turn, t0 = rng:NextNumber(0, 6.28), 0
		K.picture(tex, delay, dur, function(t) local s = t * dur return cf(t) * ANG(0, 0, turn + spin * s * (1 + s)), size(t), if fade then fade(t) else 0, color end, bright)
	end
	--[[ T.hole(at, R, o): a hole in the day. It snaps open, everything near falls in, the arms wind up faster and faster, then it shuts to a point. o: dur, tilt (CFrame the arms lie in), pull (needles), delay, quiet, burst ]]
	function T.hole(at, R, o)
		o = o or {}
		local dur, delay = o.dur or 0.5, o.delay or 0
		local function where() return if type(at) == "function" then at() else at end
		local function swell(t) -- open with a jolt, breathe, shut with a snap
			local s = t * dur
			local open = K.back(clamp(s / 0.09, 0, 1))
			return max(0.001, open * (1 + 0.05 * sin(s * 40)) * (1 - K.inn(clamp((s - dur + 0.13) / 0.13, 0, 1))))
		end
		local cam = function(z) return function() local p, eye = where(), workspace.CurrentCamera.CFrame.Position return CFrame.lookAt(p + (eye - p).Unit * z, eye) end end
		local tilt = o.tilt or ANG(rng:NextNumber(-0.5, -0.25), 0, rng:NextNumber(-0.4, 0.4)) * ANG(pi / 2, 0, 0)
		local function flat(z) return function() return CF(where() + UP * z) * tilt end end
		-- the arms lie in their own plane, so the far half goes behind the hole and the near half before it
		layer("void/arms1g", delay, dur, flat(-0.02), function(t) return R * 4.4 * swell(t) end, 7, C.near, 1.1, function() return 0.35 end)
		layer("void/arms2g", delay + 0.01, dur, flat(0), function(t) return R * 3.9 * swell(t) end, 9, C.full, 1.2)
		layer("void/arms1", delay + 0.02, dur, flat(0.02), function(t) return R * 3.7 * swell(t) end, 9, C.violet, 1.15)
		layer("void/arms2", delay + 0.03, dur, flat(0.05), function(t) return R * 3.1 * swell(t) end, 13, C.pale, 2.2)
		for _, x in { { "torn/glow", 4.2, C.haze, 0.15, 1.3, -1.6, 0.35 }, { "torn/glow", 3, C.full, 0.3, 1.2, -1.2, 0.2 } } do
			K.at(delay, function() K.emit { at = where(), n = 1, tex = x[1], rot = 0, size = { { 0, R * x[2] * 0.5 }, { 0.15, R * x[2] }, { 0.8, R * x[2] * 0.9 }, { 1, 0 } }, alpha = x[7], color = x[3], life = dur, glow = x[4], bright = x[5], z = x[6] } end)
		end
		layer("void/void", delay, dur, cam(0.1), function(t) return R * 2.9 * swell(t) end, -2.5, nil, 1.15)
		layer("void/bend", delay + 0.02, dur, cam(0.3), function(t) return R * (3 + 0.4 * t) * swell(t) end, 5, WHITE, 2.4)
		for i = 1, o.pull or floor(6 + R * 2) do
			local d = rng:NextUnitVector()
			K.at(delay + rng:NextNumber(0.03, max(0.05, dur - 0.25)), function() T.fall(where(), V3(d.X, math.abs(d.Y) * 0.7, d.Z) * R * rng:NextNumber(2.2, 4), rng:NextNumber(0.16, 0.26)) end)
		end
		K.at(delay + dur - 0.02, function() kit.star(where(), R * 1.6, 0.07) T.glints(where(), 4, R * 0.6, 0.9) if o.burst then T.nova(where(), R * o.burst) end end)
	end
	-- everything it swallowed, thrown out again: torn blades all round, deep ones behind, white in the middle. o.flat: lying on the floor
	function T.nova(at, R, o)
		o = o or {}
		R *= clamp((at - workspace.CurrentCamera.CFrame.Position).Magnitude / 30, 0.35, 1)
		local function one(tex, s, color, glow, bright, z, life, d) K.emit { at = at, n = 1, tex = "void/" .. tex, grid = 4, orient = if o.flat then "flat" else nil, dir = if o.flat then UP else nil, speed = if o.flat then 0.02 else nil, delay = (o.delay or 0) + d, size = { { 0, s * 1.6 }, { 0.25, s * 2.1 }, { 1, s * 2.3 } }, alpha = 0, color = color, life = life, glow = glow, bright = bright, z = z } end
		one("nova2", R * 1.25, C.ink, 0, 1, -1.3, 0.36, 0.02)
		one("nova1g", R * 1.25, C.near, 0.2, 1.2, -1, 0.34, 0)
		one("nova1", R * 1.15, { C.violet, C.violet, C.deep }, 0, 1.25, -0.7, 0.38, 0.01)
		one("nova2g", R, C.full, 0.3, 1.25, -0.4, 0.38, 0)
		one("nova2", R * 0.9, { C.pale, C.blue, C.violet }, 0.35, 1.5, 0, 0.38, 0)
		one("nova1", R * 0.62, WHITE, 1, 2.6, 0.5, 0.28, 0)
		if o.bare then return end
		K.at(o.delay or 0, function()
			T.scraps(at, floor(5 + R), R * 0.3, UP, { R * 5, R * 14 }, 110)
			T.needles(at, floor(5 + R), 1.4 + R * 0.35, UP, { 50, 50 + R * 14 }, 120)
			T.bits(at, floor(6 + R), 0.7 + R * 0.06)
		end)
	end
	function T.bend(at, R, dur) -- one ripple of bent light
		local function face() local eye = workspace.CurrentCamera.CFrame.Position return CFrame.lookAt(at, eye) end
		layer("void/bend", 0, dur or 0.25, face, function(t) return R * (0.6 + 1.7 * K.out(t)) end, 3, WHITE, 2.4, function(t) return kit.smooth(0.7, 1, t) end)
	end
	function T.whirl(at, R, dur) -- torn arms turning flat round something
		local function where() return if type(at) == "function" then at() else at end
		local most = min(0.15, 0.4 / R)
		local lean = ANG(rng:NextNumber(-most, most), 0, rng:NextNumber(-most, most)) * ANG(pi / 2, 0, 0)
		local seen, lift = -1, 0
		local function cf()
			local p = where()
			if os.clock() - seen > 0.05 then
				seen, lift = os.clock(), 0
				for i = 0, 11 do
					local d = i * pi / 6
					local g = K.ground(p + V3(cos(d), 0, sin(d)) * R * (if i % 2 == 0 then 0.9 else 0.5), 1.5, 4)
					if g then lift = max(lift, (if typeof(g) == "Vector3" then g.Y else g.Position.Y) + 0.35 + most * R - p.Y) end
				end
			end
			return CF(p + UP * lift) * lean
		end
		dur += 0.16
		local function s(k) return function(t) return R * k * (0.55 + 0.6 * K.out(t)) * (1 - K.inn(clamp((t - 0.6) / 0.4, 0, 1))) + 0.01 end end
		local function up(z) return function() return CF(UP * z) * cf() end end
		-- black in the middle with stars going under, one thin bright edge, and only then the arms: a hole, not a whirlwind
		layer("void/arms1g", 0, dur, cf, s(2.7), 9, C.full, 1.2)
		layer("void/arms1", 0.01, dur, up(0.02), s(2.5), 9, C.violet, 1.1)
		layer("void/arms2", 0.02, dur, up(0.04), s(2.2), 13, C.blue, 1.3)
		layer("void/void", 0, dur, up(0.09), s(2.1), 6, nil, 1.25)
		for _ = 1, 5 do local d = rng:NextNumber(0, 6.28) K.at(rng:NextNumber(0, dur * 0.4), function() T.fall(where() + UP * 0.2, V3(cos(d), rng:NextNumber(0.05, 0.4), sin(d)) * R * rng:NextNumber(1, 1.7), rng:NextNumber(0.16, 0.28)) end) end
	end
	function T.splat(at, size, delay) -- what the floor gets: thrown ink with colour inside, loose strokes, scratches in clusters
		local g = K.ground(at, 3, 14)
		if not g then return end
		for _, x in { { "splat", 0.75, C.ink, 0, 1, 1, 0.45 }, { "splat", 0.66, C.violet, 0, 1.15, 0.5 }, { "splat", 0.4, C.pale, 0.8, 1.7, 0.34 }, { "ring", 0.8, C.violet, 0, 1.1, 0.6 }, { "scratch", 1.25, C.violet, 0, 1.15, 0.5 }, { "scratch", 0.55, WHITE, 1, 2.6, 0.22 } } do
			K.emit { at = g + UP * (0.09 + x[4] * 0.05), dir = UP, n = 1, tex = "torn/" .. x[1], grid = 2, orient = "flat", delay = delay, size = { { 0, x[2] * size * 0.45 }, { 0.14, x[2] * size * 0.92 }, { 1, x[2] * size * 1.05 } }, alpha = x[7] or 0, color = x[3], life = x[6], speed = 0.02, glow = x[4], bright = x[5], rot = { 0, 360 } }
		end
	end
	function T.clean() if host then host:Destroy() host = nil end end
	return T
end
