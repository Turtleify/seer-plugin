--!nocheck
-- The tools every cut is made of. A wound (kit.wound) is a real opening in the air: its inside is drawn by the direction one looks through it, so the stars behind stand still like the sky does
-- in a window. Round it: sheets that follow the blade, black and white strokes that live for two or three frames, glass that breaks and flies back when time rewinds, sliced stone, echoes of the body.
return function(K, F, M)
	local AssetService = game:GetService("AssetService")
	local V3, CF, ANG, V2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
	local rng, pi = K.rng, math.pi
	local sin, cos, abs, min, max, clamp, floor, noise = math.sin, math.cos, math.abs, math.min, math.max, math.clamp, math.floor, math.noise
	local UP, WHITE = V3(0, 1, 0), Color3.new(1, 1, 1)
	local C = { deep = K.hex("241CB8"), violet = K.hex("5A50FF"), blue = K.hex("98A4FF"), pale = K.hex("DCE2FF"), ink = K.hex("07050F"), lamp = K.hex("7E86FF") }
	local kit = { C = C, UP = UP }
	local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
	kit.smooth = smooth

	-- wounds ----------------------------------------------------------------------------------------------------------------------
	local NU, ROWS = 56, 13
	local wounds, sheets = {}, {}
	local function any() return ANG(rng:NextNumber(-pi, pi), rng:NextNumber(-pi, pi), rng:NextNumber(-pi, pi)) end
	local function free(pool) -- an idle one, or the one that began first
		local old
		for _, s in pool do if not s.busy then return s end if not old or s.busy < old.busy then old = s end end
		if old and old.stop then old.stop() end
		return old
	end
	local function resample(path, n) -- n + 1 points at even steps along it
		local len, out = { 0 }, {}
		for i = 2, #path do len[i] = len[i - 1] + (path[i].pos - path[i - 1].pos).Magnitude end
		local k = 2
		for i = 0, n do
			local want = len[#path] * i / n
			while k < #path and len[k] < want do k += 1 end
			local a, b = path[k - 1], path[k]
			local f = clamp((want - len[k - 1]) / max(1e-4, len[k] - len[k - 1]), 0, 1)
			local p0, p3 = (path[k - 2] or a).pos, (path[k + 1] or b).pos -- a curve through the points, never straight pieces between them
			local p1, p2, f2 = a.pos, b.pos, f * f
			out[i] = { pos = 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f2 + (3 * p1 - p0 - 3 * p2 + p3) * f2 * f), out = a.out:Lerp(b.out, f) }
		end
		return out, len[#path]
	end
	kit.resample = resample
	--[[ kit.wound{ path = { {pos, out} .. }, width (half, studs), reveal (s the blade needs), hold (s it stays open; math.huge = until w.shut()), close, jag 0..1, face 0..1 (how far it turns to the lens), quiet, rest 0..1 (after the blade has passed it sinks to this much of its width and stays) }
	 returns w: w.shut(delay) ; w.path ; w.mid ]]
	-- a clean combo: when a new hit begins the tear of the last one steps back, and those before it close
	kit.turn, kit.busy = 0, 1 -- busy: how much of the small stuff flies (0..1)
	function kit.nextHit(busy)
		kit.turn += 1
		kit.busy = busy or 1
		for _, s in wounds do if s.w and s.turn and s.w.open() then
			if s.turn <= kit.turn - 2 then s.w.shut() elseif s.turn == kit.turn - 1 then if kit.busy < 1 then s.w.shut() else s.w.calm() end end
		end end
	end
	function kit.wound(o)
		local s = free(wounds)
		if not s then return { shut = function() end, path = o.path } end
		local pts = resample(o.path, NU)
		local mid = pts[NU // 2].pos
		local gp, _, gn = K.ground(mid, 3, 40)
		local low = if gp and gn.Y > 0.9 then gp.Y + 0.12 - mid.Y else -1e3 -- it runs along the floor instead of being chopped by it
		local tag = {}
		s.busy = K.clock()
		local W, reveal, hold, close = o.width or 1, o.reveal or 0.1, o.hold or 0.5, o.close or (if (o.width or 1) > 1.6 then 0.3 else 0.2)
		local eye = workspace.CurrentCamera.CFrame.Position
		local jag = o.jag or 0.55
		local rim = min(1, 0.35 + W * 0.3) * (o.rim or 1)
		local side, along = {}, {}
		for i = 0, NU do
			local t = (pts[min(NU, i + 1)].pos - pts[max(0, i - 1)].pos)
			t = if t.Magnitude > 1e-3 then t.Unit else UP
			local d = pts[i].out - t * pts[i].out:Dot(t)
			d = if d.Magnitude > 1e-3 then d.Unit else t:Cross(UP).Unit
			local f = t:Cross(eye - pts[i].pos) -- the direction in which it opens widest for the lens
			if f.Magnitude > 1e-3 then f = f.Unit if f:Dot(d) < 0 then f = -f end d = d:Lerp(f, o.face or 0.6).Unit end
			if i > 0 and d:Dot(side[i - 1]) < -0.2 then d = -d end
			side[i], along[i] = d, t
		end
		local edge = { {}, {} } -- torn, not drawn: straight runs between uneven corners
		for e = 1, 2 do
			local i, v = 0, rng:NextNumber(1 - jag, 1)
			while i <= NU do
				local n, v2 = rng:NextInteger(1, 4), rng:NextNumber(1 - jag, 1.12)
				for k = 0, n - 1 do if i + k <= NU then edge[e][i + k] = v + (v2 - v) * k / n end end
				i += n v = v2
			end
			local slow = rng:NextNumber(0, 99) -- each lip wanders in and out by itself, so a round cut never becomes a clean ring
			for k = 0, NU do edge[e][k] *= clamp(0.95 + 1.1 * noise(k * 0.11, slow, e), 0.35, 1.45) end
			local k = rng:NextInteger(3, 7)
			while k < NU - 2 do -- teeth: a narrow split runs out of the lip, leaning the way the blade went
				local far = 1.12 + 0.95 * rng:NextNumber() ^ 2.2 -- mostly nicks, now and then a long one
				edge[e][k] *= far edge[e][k + 1] *= 1 + (far - 1) * 0.4 edge[e][k - 1] *= 0.8
				k += if rng:NextNumber() < 0.3 then 2 else rng:NextInteger(6, 19)
			end
		end
		for e = 1, 2 do -- no square corners: every tooth leans a little into its neighbours
			local was = edge[e][0]
			for k = 1, NU - 1 do local own = edge[e][k] edge[e][k] = 0.7 * own + 0.15 * (was + edge[e][k + 1]) was = own end
		end
		local top, foot = -1e9, 1e9
		for i = 0, NU do top, foot = max(top, pts[i].pos.Y), min(foot, pts[i].pos.Y) end
		local standing = low > -1e3 and top - foot > 4 -- an upright tear runs out to a point where it meets the floor
		local thick = { {}, {} } -- the light on the lip: a hair here, a finger there, never an even border
		local seed = rng:NextNumber(0, 99)
		for e = 1, 2 do for i = 0, NU do thick[e][i] = clamp(0.95 + 2.6 * noise(i * 0.19, seed, e * 7), 0.22, 2.3) end end
		s.win.place(CF(mid)) s.rim.place(CF(mid))
		-- it is a hole with walls: the other sky stands behind the lips, and from the side one wall shows and hides the other
		local inward = {}
		for i = 0, NU do local n = along[i]:Cross(side[i]) if n:Dot(pts[i].pos - eye) < 0 then n = -n end inward[i] = n end
		if W > 0.45 and not o.open then -- slivers of the broken air hang about the lips and drift in
			for _ = 1, min(5, 1 + floor(W * 2)) do
				local i, e = rng:NextInteger(4, NU - 4), rng:NextInteger(1, 2)
				local d = side[i] * (if e == 1 then -1 else 1)
				local from, turn, size = pts[i].pos + d * W * rng:NextNumber(1.1, 1.9), any(), rng:NextNumber(0.7, 1.5) * min(1.5, W)
				local life = if hold < 9 then hold + 0.1 else 1.1
				K.show("blade", reveal * i / NU, life, function(t) return CF(from:Lerp(pts[i].pos + d * W * 0.7, t * t)) * turn * ANG(t * 1.5, 0, t), size * (1 - t * t * 0.4), 0, WHITE end)
			end
		end
		local began, shutAt, done, strain, drawn = K.clock(), nil, false, nil, -1
		local w = { path = pts, mid = mid }
		local calmAt
		s.w, s.turn = w, kit.turn
		function w.calm() calmAt = K.clock() - began end
		s.live = { mid = mid, pos = {}, eye = nil }
		local function finish() if done then return end done = true K.stop(tag) s.win.hide() s.rim.hide() s.win.part.Transparency, s.rim.part.Transparency = 1, 1 s.busy, s.live, s.stop = nil, nil, nil end
		s.stop = finish
		s.win.part.Transparency, s.rim.part.Transparency = 0.02, 0.02
		local function draw()
			if done then return end
			local now = if o.now then o.now() else K.clock() - began -- o.now: a clock of its own, for a tear that opens while time stands still
			if not shutAt and now > reveal + hold then shutAt = now if not o.quiet then K.cue("rift_shut", mid, min(1, W / 3)) end end
			local q = if shutAt then clamp((now - shutAt) / close, 0, 1) else 0
			local tail = if shutAt then clamp((now - shutAt - close) / 0.16, 0, 1) else 0 -- a hairline of light is the last of it
			if tail >= 1 then finish() return end
			local pull = if strain then smooth(strain, strain + 0.55, now) else 0
			local tick = floor(now * (14 + 14 * pull)) -- the lips keep tearing: another drawing fourteen times a second
			if tick == drawn and now > reveal + 0.35 and not shutAt and not o.open then return end -- between two drawings nothing has to be sent
			drawn = tick
			local live = s.live.pos
			local lens = workspace.CurrentCamera.CFrame.Position
			local settle = if o.rest then 1 - (1 - o.rest) * smooth(reveal + 0.05, reveal + 0.3, now) else 1
			if o.open then settle = o.open(now) end
			settle += (1.5 - settle) * pull * (0.8 + 0.2 * sin(now * 40))
			local shake = (o.wild or 0.34) + 0.4 * pull
			local function lip(i, j, p) s.rim.set(i, j, if p.Y < low + 0.02 then V3(p.X, low + 0.02 + 0.006 * j, p.Z) else p) end
			for i = 0, NU do
				local u = i / NU
				local open = clamp((now - reveal * u) / 0.05, 0, 1)
				open = K.back(open) * (1 + 0.05 * sin(now * 9 + u * 14)) * smooth(0, 1, clamp(1.7 * (1 - q) - 0.7 * (2 * u - 1) ^ 2, 0, 1)) * (1 - 0.18 * smooth(reveal, reveal + max(hold, 0.4), now))
				local taper = (4 * u * (1 - u)) ^ 0.62
				local base, d = pts[i].pos - mid, side[i]
				open *= settle
				if standing then open *= 0.06 + 0.94 * smooth(0, W * 1.3 + 0.4, base.Y - low) end
				local a, b = W * taper * open * edge[1][i] * (1 + shake * noise(i * 0.83, tick * 0.37, seed)), W * taper * open * edge[2][i] * (1 + shake * noise(i * 0.83, tick * 0.37, seed + 40))
				local into = pts[i].pos - lens
				local to = F.body().Position - lens -- in front of the fighter, or at the lens, a tear is only a thread: it never covers the one who made it
				local k = into:Dot(to) / max(1, to:Dot(to))
				local slim = clamp(into.Magnitude / 13, 0.25, 1) * (if k > 0 and k < 0.9 then 0.3 + 0.7 * smooth(1.5, 5, (into - to * k).Magnitude) else 1)
				if o.open then slim = 1 end
				a *= slim b *= slim
				local back = inward[i] * (if o.open then 0.12 else min(1.1, W * 0.5)) * taper * open * smooth(0.15, 0.6, inward[i]:Dot(into) / max(1, into.Magnitude)) -- no wall is ever seen from outside
				local shown = if now >= reveal * u then 1 else 0
				local thin = shown * (0.25 + 0.75 * taper) * (1 - tail) * (if u < tail * 0.5 or u > 1 - tail * 0.5 then 0 else 1)
				local e, g = (0.05 + 0.075 * rim) * thin * (1 + 1.1 * sin(q * pi)), (0.1 + 1.0 * rim) * thin * (1 + 0.8 * sin(q * pi))
				for j = 0, 4 do
					local p = base + d * (-a + (a + b) * j / 4) + back
					if p.Y < low then p = V3(p.X, low, p.Z) end
					s.win.set(i, j, p)
					live[j * (NU + 1) + i] = p
				end
				local ta, tb = thick[1][i], thick[2][i]
				local near = clamp(into.Magnitude / 20, 0.18, 1) -- close to the lens the light is no wider than far away
				e *= 0.4 + 0.6 * near g *= near
				if o.open then local c = 0.34 + 0.66 * min(1, settle) e *= c g *= c end
				if calmAt then local c = 1 - 0.6 * smooth(calmAt, calmAt + 0.12, now) e *= c g *= c end
				local ga, gb, ea, eb = g * (0.45 + 0.55 * ta), g * (0.45 + 0.55 * tb), e * ta, e * tb
				local l, r = base - d * a, base + d * b
				lip(i, 0, l - d * ga) lip(i, 1, l - d * ga * 0.36) lip(i, 2, l - d * ea) lip(i, 3, l) lip(i, 4, l + d * min(a, ea * 0.7)) lip(i, 5, l + back) lip(i, 6, l + back)
				lip(i, 7, r + back) lip(i, 8, r + back) lip(i, 9, r - d * min(b, eb * 0.7)) lip(i, 10, r) lip(i, 11, r + d * eb) lip(i, 12, r + d * gb * 0.36) lip(i, 13, r + d * gb)
			end
		end
		K.anim(0, 60, draw, tag)
		draw()
		function w.shut(delay) if delay then K.at(delay, function() w.shut() end) return end if not shutAt and not done then hold = -1 end end
		function w.strain() if not strain then strain = K.clock() - began end end -- it can no longer be held: it swells and shivers until it is opened
		function w.ride(move) s.win.place(move * CF(mid)) s.rim.place(move * CF(mid)) end -- goes with the lens
		function w.drop() if s.w == w then finish() end end -- gone, without closing
		function w.empty() s.win.part.Transparency = 1 end -- only its two lips are left
		function w.open() return not done and not shutAt end
		return w
	end
	function kit.alone(w) -- for an impact frame: nothing glows but this one tear; kit.alone() closes the others for good, unseen
		for _, s in wounds do if s.live and s.w ~= w and not (s.w and s.w.lens) then s.win.part.Transparency, s.rim.part.Transparency = 1, 1 if not w and s.stop then s.stop() end end end
		for _, s in sheets do if s.busy then s.f.part.Transparency = 1 end end
	end
	local TILE = 6 -- the other sky goes round the horizon this many times
	local function windows() -- every frame: what is seen through each opening
		local eye = workspace.CurrentCamera.CFrame.Position
		local drift = K.clock() * 0.006
		for _, s in wounds do
			local live = s.live
			local TILE = if s.w and s.w.lens then 3.2 else TILE -- one that fills the screen must not show the same cloud twice
			if live and live.pos[0] then
				local m = live.mid - eye
				local az0 = math.atan2(m.X, -m.Z)
				local U, V = az0 / (2 * pi) * TILE + drift, 0.3
				if s.w and s.w.lens then U, V = 0.9375 + drift % 0.05, 0.656 + math.atan2(m.Y, math.sqrt(m.X * m.X + m.Z * m.Z)) / pi * TILE / 2 end -- before the lens: always the brightest cloud, right behind him
				for j = 0, 4 do for i = 0, NU do
					local d = m + live.pos[j * (NU + 1) + i]
					local az = math.atan2(d.X, -d.Z)
					az = az0 + (az - az0 + pi) % (2 * pi) - pi
					s.win.uv(i, j, V2((az - az0) / (2 * pi) * TILE + U, -math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)) / pi * TILE / 2 + V))
				end end
			end
		end
	end

	-- a sheet of light (or ink) that follows the blade: its head runs with the edge, its tail is eaten away behind ------------------
	-- kit.sheet{ path, tex, depth (studs inward), over (studs outward), reveal, len 0..1, life (after the blade has passed), tint, lag }
	function kit.sheet(o)
		local s = free(sheets)
		if not s then return end
		local pts = resample(o.path, 64)
		local mid = pts[32].pos
		s.busy = K.clock()
		local tag, done = {}, false
		s.f.part.TextureID, s.f.part.Color, s.f.part.Transparency = K.tex("rift/" .. o.tex), o.tint or WHITE, 0.02
		s.f.place(CF(mid))
		s.stop = function() if done then return end done = true K.stop(tag) s.f.hide() s.f.part.Transparency = 1 s.busy, s.stop = nil, nil end
		local reveal, life, len, depth, over = o.reveal or 0.1, (o.life or 0.12) + 0.05, o.len or 0.8, o.depth or 2, o.over or 0.2
		local gp = K.ground(mid, 3, 40)
		local floorY = if gp then gp.Y - mid.Y else -1e3
		local total, flip = reveal + life, if rng:NextNumber() < 0.5 then 0 else 0
		K.anim(o.lag or 0, total, function(t)
			if done then return end
			if t >= 1 then s.stop() return end
			local now = t * total
			local head = clamp(now / reveal, 0, 1)
			local tail = max(0, head - len) + (1 - max(0, 1 - len)) * smooth(reveal * 0.8, total, now)
			local thin = 1 - 0.55 * smooth(reveal, total, now)
			local burn = smooth(reveal * 0.9, total, now) -- it does not go out all at once: it is eaten from its tail and its inside, in uneven bites
			for i = 0, 64 do
				local u = i / 64
				local bite = 1 - burn * clamp(0.75 + 1.5 * noise(i * 0.27, o.depth or 2, reveal * 9), 0, 1)
				local x = (u - tail) / max(0.02, head - tail)
				local p, d = pts[i].pos - mid, pts[i].out
				if o.drift then p += (d * o.drift + UP * (o.rise or 0)) * K.out(t) end
				local a = if x < 0 or x > 1.04 then 0 else 1
				local wide = (0.35 + 0.65 * clamp(x, 0, 1) ^ 0.6) * thin * a * bite * (if o.tex == "lick" then 1 + 0.5 * noise(i * 0.12, 3, o.over or 0) else 0.62 + 0.3 * noise(i * 0.12, 3, o.over or 0))
				wide *= smooth(3, 13, (pts[i].pos - workspace.CurrentCamera.CFrame.Position).Magnitude) -- close to the lens it is a thread, never a disc across the picture
				if p.Y > floorY - 1 and p.Y < floorY + depth * wide and d.Y > 0.3 then wide *= clamp((p.Y - floorY) / max(0.1, depth * wide), 0.05, 1) end -- and it is not sawn off by the floor
				s.f.set(i, 0, p - d * depth * wide) s.f.set(i, 1, p - d * depth * 0.45 * wide) s.f.set(i, 2, p + d * over * a)
				local c = clamp(x, 0.01, 0.985)
				s.f.uv(i, 0, V2(c, 0.02)) s.f.uv(i, 1, V2(c, 0.55)) s.f.uv(i, 2, V2(c, 0.985))
			end
		end, tag)
	end

	-- strokes: meshes drawn once. Hard edges, unlike each other, there for two or three frames ----------------------------------------------
	local BRIGHT, DARK = { "arcA", "arcB", "arcC", "arcD" }, { "inkA", "inkB", "fan", "bow", "needle", "blade" }
	local lastStroke = ""
	--[[ What the slice leaves for the eye: it is gone, and light is still catching up with it. kit.after(path, dur, o): o.licks (tongues of light that chase the edge), o.threads (thin arcs, each later than the last),
	 o.motes, o.size (studs), o.back (the threads run the other way), o.late (s before the first of it), o.drift (how far it floats off) ]]
	function kit.after(path, dur, o)
		local size, late, mid = o.size or 3, o.late or 0.07, path[#path // 2 + 1].pos
		for i = 1, o.licks or 1 do
			kit.sheet { path = path, tex = "lick", depth = size * (1.5 - 0.35 * i), over = size * (0.2 + 0.25 * i), reveal = dur * 1.4 + 0.06, len = 0.75, life = 0.24 + 0.06 * i, lag = late + 0.09 * (i - 1), drift = (o.drift or 1.2) * (0.6 + 0.5 * i), rise = 0.5 }
		end
		for i = 1, o.threads or 2 do
			local off, lift, n, thread = size * rng:NextNumber(-0.55, 0.75), rng:NextNumber(-0.9, 1.3), #path, {}
			for k = 1, n do
				local q = path[if o.back and i % 2 == 0 then n + 1 - k else k]
				local u = (k - 1) / (n - 1)
				thread[k] = { pos = q.pos + q.out * (off + 0.5 * size * noise(u * 2.3, i * 7.1, mid.X)) + UP * (lift * (0.3 + u) + 0.8 * noise(u * 2.9, mid.Z, i * 3.3)), out = q.out }
			end
			kit.sheet { path = thread, tex = "slashB", depth = 0.3 + 0.08 * i, over = 0.05, reveal = dur * 1.3 + 0.14, len = 0.42, life = 0.16, lag = late + 0.05 + 0.08 * i, drift = o.drift or 1.2, rise = 0.8 }
		end
		for i = 1, o.motes or 5 do -- small soft lights that hang about, wink, and rise
			K.at(late + 0.05 + dur * i / 5 + rng:NextNumber(0, 0.16), function()
				local q = path[rng:NextInteger(3, #path - 2)]
				local at = q.pos + q.out * rng:NextNumber(-0.4, 0.6) * size + rng:NextUnitVector() * 0.8
				K.emit { at = at, n = 2, tex = "rift/glow", size = { { 0, 0 }, { 0.2, 0.42, 0.22 }, { 0.5, 0.2, 0.1 }, { 0.65, 0.4, 0.2 }, { 1, 0 } }, alpha = { { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }, color = { WHITE, C.blue }, life = { 0.35, 0.95 }, speed = { 0.6, 4 }, spread = 180, drag = 2, accel = V3(0, 2.2, 0), box = V3(1.6, 1.2, 1.6), bright = 2.2, z = 0.4 }
				if i % 2 == 0 then kit.stroke(if i % 4 == 0 then "arcD" else "arcA", at, any(), rng:NextNumber(0.5, 1.1) * min(2.6, size * 0.6), 0.07, 2.5) end
			end)
		end
		K.at(late + dur, function() kit.light(mid, 2.4, 22, 0.35) K.cue("rift_thread", mid, 0.3) end)
	end
	function kit.stroke(name, at, cf, R, life, turn, delay) -- cf: rotation; the stroke grows a touch and is gone, never faded
		if (name == "needle" or name == "blade") and (at - workspace.CurrentCamera.CFrame.Position).Magnitude < 9 + R then return end -- a long splinter at the lens is only a flat bar
		local spin = turn or 0
		K.show(name, delay or 0, life, function(t) return CF(at) * cf * ANG(0, spin * t, 0), R * (0.94 + 0.12 * t), 0, WHITE end)
	end
	kit.any = any
	-- kit.flurry(where, R, dur, power): every frame another drawing. where: Vector3 or function
	function kit.flurry(where, R, dur, power, dir) -- dir: the way the blade went; mist is torn out along it
		local at = if type(where) == "function" then where else function() return where end
		local step = 1 / 30
		local n = max(1, floor(dur / step))
		K.emit { at = at(), n = 1, tex = "rift/glow", size = { { 0, R * 1.6 }, { 0.5, R * 2.6 }, { 1, R * 2 } }, alpha = { { 0, 0.72 }, { 0.7, 0.8 }, { 1, 1 } }, color = C.deep, life = dur + 0.1, bright = 1, z = -1 }
		local busy = kit.busy
		for k = 0, n - 1 do K.at(k * step, function()
			local c = at()
			local off = c - F.body().Position -- the burst belongs to what was hit, never on top of the one who hits
			local room = if busy < 1 then 7 else 5
			if off.Magnitude < room then c += (if off.Magnitude > 0.3 then off.Unit else F.look()) * (room - off.Magnitude) end
			local swell = 0.7 + 0.45 * sin((k + 0.5) / n * pi)
			for _ = 1, if rng:NextNumber() < 0.3 * power * busy then 2 else 1 do
				kit.stroke(BRIGHT[rng:NextInteger(1, #BRIGHT)], c + rng:NextUnitVector() * R * 0.18, any(), R * swell * rng:NextNumber(0.62, 1.12), rng:NextNumber(0.034, 0.06), rng:NextNumber(1, 3))
			end
			if busy < 1 and k % 2 == 1 then return end
			local name
			repeat name = DARK[rng:NextInteger(1, #DARK)] until name ~= lastStroke and (busy > 0.8 or name ~= "needle")
			lastStroke = name
			local long = if name == "needle" then rng:NextNumber(1.3, 2.2) elseif name == "blade" then rng:NextNumber(1, 1.5) else rng:NextNumber(0.6, 1.05)
			kit.stroke(name, c + rng:NextUnitVector() * R * 0.15, any(), R * swell * long, rng:NextNumber(0.045, 0.085), rng:NextNumber(-1, 1))
			if k % 3 == 0 then if dir then kit.torn(c, 2, R, dir) else kit.wisps(c, 2, R * 0.9, R * 0.5) end end
			if k % 4 == 1 then kit.sparks(c, floor(5 * busy + 0.5), R * 0.22, R * 9) end
		end) end
		kit.light(at(), 5 * power, R * 3.4, dur + 0.15)
	end
	local function clear(at, size, n) -- mist stands on the floor instead of being cut off by it, and leaves room round the fighter
		local g = K.ground(at, 1.5, size)
		if g then at = V3(at.X, max(at.Y, g.Y + size * 0.8), at.Z) end
		if (at - F.body().Position).Magnitude < 5 then size *= 0.55 n = max(1, floor(n * 0.5)) end
		return at, size, n
	end
	function kit.torn(at, n, R, dir)
		at = clear(at, R, n)
		for _ = 1, n do
			local s = R * rng:NextNumber(0.35, 1.15)
			K.emit { at = at + rng:NextUnitVector() * R * 0.35, dir = dir, n = 1, tex = "rift/wisp", grid = 2, orient = "velocity", squash = { { 0, 0.4 }, { 1, 1.3 } }, size = { { 0, s * 0.4 }, { 0.4, s }, { 1, s * 1.3 } }, alpha = { { 0, 0.3 }, { 0.4, 0.55 }, { 1, 1 } },
				life = { 0.16, 0.5 }, speed = { R * 1.5, R * 7 }, spread = 32, drag = 5, bright = 1.1, z = 0.3 }
		end
	end
	function kit.wisps(at, n, size, box, life, rise) -- electric mist: what is left hanging when a stroke is gone
		at, size, n = clear(at, size, n)
		K.emit { at = at, n = n, tex = "rift/wisp", grid = 2, orient = "velocity", squash = { { 0, 0.3, 0.3 }, { 1, 1.2, 0.5 } }, size = { { 0, size * 0.5, size * 0.15 }, { 0.4, size, size * 0.25 }, { 1, size * 1.15, size * 0.2 } }, alpha = { { 0, 0.35 }, { 0.45, 0.6 }, { 1, 1 } }, life = life or { 0.22, 0.5 },
			speed = { size * 0.6, size * 2.4 }, dir = UP, spread = 80, drag = 4, accel = V3(0, rise or 2, 0), box = if box then V3(box, box, box) else nil, bright = 1.1, z = 0.3 }
	end
	function kit.pull(path, n, far, dur) -- an open wound draws in whatever light is near it
		for _ = 1, n do
			local p = path[rng:NextInteger(3, #path - 2)]
			local from = p.pos + (rng:NextUnitVector() + p.out * 0.4 + UP * 0.2).Unit * far * rng:NextNumber(0.6, 1.2)
			local size = rng:NextNumber(0.5, 1.3)
			K.show("beam", rng:NextNumber(0, dur), rng:NextNumber(0.16, 0.3), function(t)
				local at = from:Lerp(p.pos, t * t)
				local l = size * (0.35 + 1.6 * t) * (if t > 0.85 then (1 - t) / 0.15 else 1)
				return CFrame.lookAt(at, p.pos + UP * 0.001) * ANG(0, pi / 2, 0), V3(l, l * 0.55, l * 0.55), 0, C.blue:Lerp(WHITE, t)
			end)
		end
	end
	function kit.sparks(at, n, size, speed, dir, spread, life)
		for k, tier in { { 1.7, 0.16 }, { 0.8, 0.3 }, { 0.36, 0.5 } } do -- few long, some short, many tiny: equal ones read as spilled matches
			local count = n * tier[2]
			count = floor(count) + (if rng:NextNumber() < count % 1 then 1 else 0)
			if count > 0 then kit.spark(at, count, size * tier[1], speed * (1.25 - 0.2 * k), dir, spread, life) end
		end
	end
	function kit.spark(at, n, size, speed, dir, spread, life)
		K.emit { at = at, dir = dir, n = n, tex = "rift/streak", orient = "velocity", rot = 90, size = { { 0, size, size * 0.6 }, { 0.5, size * 0.7, size * 0.4 }, { 1, 0 } }, alpha = 0, life = life or { 0.14, 0.42 }, speed = { speed * 0.25, speed }, spread = spread or 180, drag = 5, bright = 1.7 }
	end
	function kit.dust(at, n, size, box, life) -- grains of the other sky, drifting on after everything else is over
		K.emit { at = at, n = n, tex = "rift/mote", grid = 2, spin = { -120, 120 }, size = { { 0, 0 }, { 0.15, size * 2, size * 1.4 }, { 0.8, size * 1.2, size }, { 1, 0 } }, alpha = 0, color = { WHITE, C.blue, C.violet }, life = life or { 0.7, 1.9 }, speed = { 0.4, 3 }, spread = 180, drag = 1, accel = V3(0, 1.4, 0), box = if typeof(box) == "number" then V3(box, box, box) else box, bright = 2 }
	end
	function kit.light(at, power, range, dur) K.light(at, C.lamp, power * 0.16, min(44, range * 0.8), dur, false, 1.4) end
	function kit.star(at, size, dur, roll) -- the freeze star: dark, white tips, yellow where it lies over the light. Whole on its first frame
		roll = roll or rng:NextNumber(-0.3, 0.3)
		K.show("star", 0, dur or 0.085, function(t) local eye = workspace.CurrentCamera.CFrame.Position return CFrame.lookAt(at, eye) * CF(0, 0, -min(3, (eye - at).Magnitude * 0.2)) * ANG(0, 0, roll), size * (if t < 0.6 then 0.8 + 0.4 * t else 1.04 - 0.8 * (t - 0.6) / 0.4), 0, WHITE end)
	end
	function kit.crown(at, R, power) -- three drawings, three frames each at most
		for i = 0, 2 do K.at(i * 0.05, function() kit.stroke(if i == 1 then "crownB" else "crownA", at, ANG(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 6.28), rng:NextNumber(-0.1, 0.1)), V3(1, rng:NextNumber(0.8, 1.3), 1) * R * (0.75 + 0.22 * i), 0.05, 0.3) end) end
	end
	function kit.swirl(at, R, dur, power) -- tight rings of light whirling flat round something, every frame another set
		local where = if type(at) == "function" then at else function() return at end
		local turn = rng:NextNumber(0, 6.28)
		for k = 0, max(1, floor(dur * 30)) do K.at(k / 30, function()
			local u = k / max(1, dur * 30)
			local r = R * (0.55 + 0.6 * K.out(u))
			turn += 1.3
			for i = 1, 2 do
				local name = if i == 1 then (if k % 2 == 0 then "arcC" else "arcA") else (if k % 3 == 0 then "inkB" else "arcD")
				kit.stroke(name, where() + UP * rng:NextNumber(-0.1, 0.25) * R * 0.5, ANG(rng:NextNumber(-0.22, 0.22), turn + i * 2.4, rng:NextNumber(-0.22, 0.22)), r * rng:NextNumber(0.8, 1.15), 0.045, 1.5)
			end
		end) end
	end
	function kit.crack(at, size, dur, cf) -- broken air: cf a rotation, or facing the lens
		local base = if cf then CF(at) * cf else CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * ANG(0, 0, rng:NextNumber(0, 6))
		K.show(if rng:NextNumber() < 0.5 then "crackC" else "crack", 0, dur, function(t) return base, size * (0.55 + 0.45 * K.out(min(1, t * 7))), smooth(0.55, 1, t), WHITE end)
	end
	local CRACKS, crackNo = { "crack", "crackC", "crackB", "crackD" }, 0
	local function nextCrack() crackNo = crackNo % 4 + 1 return CRACKS[crackNo] end -- never the same twice running
	function kit.floorCrack(at, size, dur)
		local g, _, n = K.ground(at, 3, 12)
		if not g then return end
		local base = CFrame.lookAlong(g + n * rng:NextNumber(0.05, 0.12), n, if abs(n.Y) > 0.9 then V3(0, 0, 1) else UP) * ANG(0, 0, rng:NextNumber(0, 6.28))
		local shape = V3(rng:NextNumber(0.65, 1.25), rng:NextNumber(0.65, 1.25), 1) * size
		K.show(nextCrack(), 0, dur, function(t) return base, shape * (0.5 + 0.5 * K.out(min(1, t * 8))), smooth(0.6, 1, t), WHITE end)
	end
	-- the floor under a cut parts with it: a glowing trench along the blade's shadow, for as long as the cut and a while longer
	function kit.trench(path, width, reveal, hold)
		local pts = {}
		for i = 1, #path, 2 do
			local g, _, n = K.ground(path[i].pos, 1, 14)
			if g and n.Y > 0.9 then table.insert(pts, { pos = g + UP * 0.15, out = path[i].out }) end
		end
		if #pts < 5 then return end
		local z = pts[#pts].pos - pts[1].pos
		if z.Magnitude < 3 then return end
		for k, p in pts do local t = pts[min(#pts, k + 1)].pos - pts[max(1, k - 1)].pos p.out = if t.Magnitude > 1e-3 then t:Cross(UP).Unit else UP:Cross(z).Unit end
		kit.wound { path = pts, width = width, reveal = reveal, hold = hold, face = 0, jag = 0.85, rim = 1.1, quiet = true }
		for q = 1, 5 do local p = pts[max(1, floor(#pts * q / 5))].pos K.at(reveal * q / 5, function() kit.sparks(p + UP * 0.2, 4, 0.9, 30, UP, 40) if q % 2 == 1 then kit.wisps(p + UP * 0.5, 1, 2, 0.6) end end) end
	end

	-- glass: a sheet of the air itself, broken along shared edges, so that before it bursts and after time has rewound it is whole ---------------
	local GX, GY = 9, 7
	local clouds = {}
	local function makeCloud()
		local em = AssetService:CreateEditableMesh()
		for _, s in { -1, 1 } do em:AddTriangle(em:AddVertex(Vector3.one * 160 * s), em:AddVertex(V3(160, 160, 159.99) * s), em:AddVertex(V3(159.99, 160, 160) * s)) end
		local cells, lit = {}, em:AddUV(V2(0.5, 0.97)) -- the white strip at the foot of the picture
		for k = 1, GX * GY do
			local v, ci, cr = {}, em:AddColor(C.blue, 0.2), em:AddColor(WHITE, 1)
			for i = 1, 12 do v[i] = em:AddVertex(Vector3.zero) end -- 4 corners, 4 inner corners of the rim, 4 of the pane
			for i = 1, 4 do
				local j = i % 4 + 1
				for _, t in { { v[i], v[j], v[4 + j] }, { v[i], v[4 + j], v[4 + i] } } do local f = em:AddTriangle(t[1], t[2], t[3]) em:SetFaceColors(f, { cr, cr, cr }) em:SetFaceUVs(f, { lit, lit, lit }) end
			end
			local gx, gy, uv = (k - 1) % GX, (k - 1) // GX, {}
			for i, c in { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } } do uv[8 + i] = em:AddUV(V2((gx + c[1]) / GX, 0.9 - (gy + c[2]) / GY * 0.88)) end
			for _, t in { { 9, 10, 11 }, { 9, 11, 12 } } do local f = em:AddTriangle(v[t[1]], v[t[2]], v[t[3]]) em:SetFaceColors(f, { ci, ci, ci }) em:SetFaceUVs(f, { uv[t[1]], uv[t[2]], uv[t[3]] }) end
			cells[k] = { v = v, pane = ci, rim = cr }
		end
		local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(em), { FixedSize = true })
		em:Destroy()
		local p = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.DoubleSided, p.Material, p.Color, p.Transparency, p.Parent = true, false, false, false, false, true, Enum.Material.Neon, WHITE, 1, K.holder
		p.TextureID = K.tex("rift/pane")
		table.insert(clouds, { em = fixed, part = p, cells = cells })
	end
	--[[ kit.glass{ cf (plane: X right, Y up, -Z to the lens), size Vector2, power (studs it flies), out = how long it flies, still = how long time stands, back = how long the rewind takes, round (drops the corners),
	 ripple = seconds the break needs from the middle to the edge } ]]
	function kit.glass(o)
		local s = free(clouds)
		if not s then return end
		s.busy = K.clock()
		local done, tag = false, {}
		s.part.CFrame, s.part.Transparency = o.cf, 0.02
		local size, power = o.size, o.power or 14
		local node = {}
		for y = 0, GY do node[y] = {} for x = 0, GX do
			local jx, jy = if x == 0 or x == GX then 0 else rng:NextNumber(-0.42, 0.42), if y == 0 or y == GY then 0 else rng:NextNumber(-0.42, 0.42)
			node[y][x] = V3(((x + jx) / GX - 0.5) * size.X, ((y + jy) / GY - 0.5) * size.Y, 0)
		end end
		local bits = {}
		for y = 0, GY - 1 do for x = 0, GX - 1 do
			local c = { node[y][x], node[y][x + 1], node[y + 1][x + 1], node[y + 1][x] }
			local m = (c[1] + c[2] + c[3] + c[4]) / 4
			local r = V3(m.X / size.X * 2, m.Y / size.Y * 2, 0).Magnitude
			local b = { lip = { rng:NextNumber(0.15, 2.4), rng:NextNumber(0.15, 1.2), rng:NextNumber(0.3, 2.8), rng:NextNumber(0.15, 1) }, c = c, m = m, r = r, on = (not o.round and not ((x == 0 or y == 0 or x == GX - 1 or y == GY - 1) and rng:NextNumber() < 0.6) and not (r > 1.12)) or o.round and r < 0.98 + rng:NextNumber(-0.1, 0.1), axis = rng:NextUnitVector(), turn = rng:NextNumber(1.5, 6), 
				go = (V3(m.X, m.Y, 0) / max(size.X, size.Y) * 1.5 + V3(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.1, 0.35), -rng:NextNumber(0.15, 1.1))) * power * rng:NextNumber(0.55, 1.3) }
			table.insert(bits, b)
			local cell = s.cells[#bits]
			s.em:SetColor(cell.pane, if rng:NextNumber() < 0.3 then C.blue else WHITE) s.em:SetColorAlpha(cell.pane, if rng:NextNumber() < 0.45 then rng:NextNumber(0.75, 0.95) else rng:NextNumber(0.1, 0.35)) -- in some the other sky still stands s.em:SetColorAlpha(cell.rim, 1)
			if not b.on then for i = 1, 12 do s.em:SetPosition(cell.v[i], Vector3.zero) end end
		end end
		s.stop = function() if done then return end done = true K.stop(tag) s.part.Transparency = 1 s.busy, s.stop = nil, nil end
		local out, still, back, ripple = o.out or 0.6, o.still or 0.1, o.back or 0.35, o.ripple or 0.08
		local total = out + still + back
		local rimW = o.rim or 0.05
		K.anim(o.delay or 0, total, function(t)
			if done then return end
			if t >= 1 then s.stop() return end
			local now = t * total
			local lens = o.cf:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
			for k, b in bits do if b.on then
				local f = now - b.r * ripple
				local g = if now < out + still then 1 - math.exp(-4.2 * clamp(f, 0, out)) else (1 - math.exp(-4.2 * (out - b.r * ripple))) * (1 - K.inn(clamp((now - out - still) / back, 0, 1)))
				local rot = if g > 0.001 then CFrame.fromAxisAngle(b.axis, b.turn * g) else CFrame.identity
				local home = K.ease(clamp((now - out - still) / back, 0, 1)) -- the way back: each piece is drawn in and is gone before it arrives, no wall ever stands again
				local at = b.m + V3(0, 0, b.lip[3] * 2.4 - 3.7) * min(1, g * 5) + b.go * g + V3(0, -5 * g * g * min(1, power / 16), 0)
				at *= 1 - 0.5 * home
				local clear = smooth(14, 34, (at - lens).Magnitude) -- never a pane across the lens
				if now > out * 0.5 then b.cap = min(b.cap or 1, clear) clear = b.cap end -- and one that has gone does not come back
				local shrink = (1 - (o.shrink or 0.25) * g) * clear * (1 - home)
				shrink *= smooth(0.06, 0.24, abs(rot.LookVector:Dot((at - lens).Unit))) -- seen edge-on a pane is only a row of dots
				local cell = s.cells[k]
				for i = 1, 4 do
					local e = (b.c[i] - b.m) * shrink
					local l = e.Magnitude
					local inner = e * max(0.2, 1 - (rimW * (1 + 1.5 * g)) / max(0.1, l) * 1.6 * b.lip[i])
					local p, q = at + rot * e, at + rot * inner
					s.em:SetPosition(cell.v[i], p) s.em:SetPosition(cell.v[4 + i], q) s.em:SetPosition(cell.v[8 + i], q)
				end
			end end
		end, tag)
		return total
	end

	-- splinters: thick, uneven, cut like flint. Every one is a piece of the other sky: dark faces, lit faces, a bright edge on some sides only -----------
	local NS, OUTLINE = 78, { { -1, 0 }, { -0.4, 0.8 }, { 0.35, 1 }, { 1, 0.1 }, { 0.2, -0.75 }, { -0.5, -0.9 } }
	local heaps = {}
	local function makeHeap()
		local em = AssetService:CreateEditableMesh()
		for _, s in { -1, 1 } do em:AddTriangle(em:AddVertex(Vector3.one * 160 * s), em:AddVertex(V3(160, 160, 159.99) * s), em:AddVertex(V3(159.99, 160, 160) * s)) end
		local lit = em:AddUV(V2(0.5, 0.97))
		local edge = { em:AddColor(WHITE, 1), em:AddColor(WHITE, 1), em:AddColor(C.violet, 1), em:AddColor(C.deep, 1) }
		local face = { em:AddColor(WHITE, 1), em:AddColor(C.blue, 1), em:AddColor(WHITE, 1), em:AddColor(C.violet:Lerp(WHITE, 0.4), 1), em:AddColor(C.deep, 1) }
		local bits = {}
		for k = 1, NS do
			local v, uv = {}, {}
			local cx, cy = rng:NextNumber(0.2, 0.8), rng:NextNumber(0.2, 0.75)
			for i = 1, 20 do v[i] = em:AddVertex(Vector3.zero) end -- 6 outline | 6 inner front, tip | 6 inner back, tip
			for i, c in OUTLINE do uv[i] = em:AddUV(V2(cx + c[1] * 0.12, cy + c[2] * 0.07)) end
			local tip = em:AddUV(V2(cx, cy))
			for side = 0, 1 do for i = 1, 6 do
				local j, b = i % 6 + 1, 6 + side * 7
				local e = edge[rng:NextInteger(1, 4)]
				for _, t in { { v[i], v[j], v[b + j] }, { v[i], v[b + j], v[b + i] } } do local f = em:AddTriangle(t[1], t[2], t[3]) em:SetFaceColors(f, { e, e, e }) em:SetFaceUVs(f, { lit, lit, lit }) end
				local f, c = em:AddTriangle(v[b + i], v[b + j], v[b + 7]), face[rng:NextInteger(1, 5)]
				em:SetFaceColors(f, { c, c, c }) em:SetFaceUVs(f, { uv[i], uv[j], tip })
			end end
			bits[k] = v
		end
		local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(em), { FixedSize = true })
		em:Destroy()
		local p = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.DoubleSided, p.Material, p.Color, p.Transparency, p.Parent = true, false, false, false, false, true, Enum.Material.Neon, WHITE, 1, K.holder
		p.TextureID = K.tex("rift/pane")
		table.insert(heaps, { em = fixed, part = p, bits = bits })
	end
	--[[ kit.shards{ cf (plane: X right, Y up, -Z to the lens), size Vector2 (the sky that breaks), clear (studs kept free round the middle), power, home (s when time takes the last of them back) } ]]
	function kit.shards(o)
		local s = free(heaps)
		if not s then return end
		s.busy = K.clock()
		local done, tag, list = false, {}, {}
		s.part.CFrame, s.part.Transparency = o.cf, 0.02
		local home, clear = o.home or 1.05, o.clear or 5
		for k = 1, NS do
			local big = if k <= 16 then 3 elseif k <= 42 then 2 else 1
			local at
			for _ = 1, 12 do at = V3(rng:NextNumber(-0.5, 0.5) * o.size.X, rng:NextNumber(-0.5, 0.5) * o.size.Y, 0) if at.Magnitude > clear + big then break end end
			local far = at.Unit
			local long = if big == 3 then rng:NextNumber(2.6, 4.8) elseif big == 2 then rng:NextNumber(1, 1.9) else rng:NextNumber(0.25, 0.7)
			local wide = long * rng:NextNumber(0.22, 0.5)
			local thick = wide * rng:NextNumber(0.5, 0.9)
			local shape = {}
			for i, c in OUTLINE do shape[i] = V3((c[1] + rng:NextNumber(-0.18, 0.18)) * long, (c[2] + rng:NextNumber(-0.35, 0.35)) * wide, rng:NextNumber(-0.25, 0.25) * thick) end
			local tips = { V3(rng:NextNumber(-0.4, 0.4) * long, rng:NextNumber(-0.2, 0.2) * wide, thick), V3(rng:NextNumber(-0.4, 0.4) * long, rng:NextNumber(-0.2, 0.2) * wide, -thick) }
			for side = 0, 1 do for i = 1, 6 do shape[6 + side * 7 + i] = shape[i]:Lerp(tips[side + 1], 0.16) end shape[13 + side * 7] = tips[side + 1] end
			local stays = big == 1 and k % 2 == 0 -- these hang in the air until time takes them back
			list[k] = { v = s.bits[k], shape = shape, at = at, life = if stays then home + 0.3 elseif big == 1 then rng:NextNumber(0.4, 0.75) else rng:NextNumber(0.36, 0.5), stays = stays,
				go = (far * rng:NextNumber(0.5, 1.2) + V3(0, rng:NextNumber(0, 0.35), rng:NextNumber(-0.55, 0.9))) * o.power * (if big == 3 then 0.8 elseif big == 2 then 1 else 1.25),
				rest = CFrame.Angles(0, 0, math.atan2(far.Y, far.X) + rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), 0, 0), axis = rng:NextUnitVector(), turn = rng:NextNumber(3, 9) }
		end
		s.stop = function() if done then return end done = true K.stop(tag) s.part.Transparency = 1 s.busy, s.stop = nil, nil end
		local total = home + 0.32
		K.anim(0, total, function(t)
			if done then return end
			if t >= 1 then s.stop() return end
			local now = t * total
			local lens = o.cf:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
			for _, b in list do if not b.gone then
				local g = 1 - math.exp(-4.2 * now)
				local at = b.at + b.go * g + V3(0, -2.5 * now * now, 0)
				local q = clamp((now / b.life - 0.45) / 0.55, 0, 1)
				local long, thin = 1 - q ^ 3, 1 - q -- it wears down to a needle, then it is gone
				if b.stays then
					local k = clamp((now - home) / 0.28, 0, 1)
					at, long, thin = at:Lerp(Vector3.zero, k * k), 1 - k ^ 4, 1 - 0.6 * k
					if k >= 1 then b.gone = true end
				elseif q >= 1 then b.gone = true end
				local near = smooth(5, 13, (at - lens).Magnitude)
				local size = if b.gone then 0 else near
				local rot = CF(at) * CFrame.fromAxisAngle(b.axis, b.turn * g) * b.rest
				local sc = V3(long, thin, thin) * size
				for i, p in b.shape do s.em:SetPosition(b.v[i], rot * (p * sc)) end
			end end
		end, tag)
	end

	-- echoes: where he was a moment ago, still standing there -----------------------------------------------------------------------------------
	local ghosts = {}
	local function makeGhost()
		local g = { parts = {} }
		for _, d in F.character:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "HumanoidRootPart" then
				local c = d:Clone()
				for _, x in c:GetChildren() do if not x:IsA("SpecialMesh") then x:Destroy() elseif x:IsA("SpecialMesh") then x.TextureId = "" end end
				if c:IsA("MeshPart") then c.TextureID = "" end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Material, c.Transparency, c.Parent = true, false, false, false, false, Enum.Material.Neon, 1, K.holder
				table.insert(g.parts, { p = c, of = d })
			end
		end
		table.insert(ghosts, g)
	end
	function kit.echo(dur, color, from) -- from: how solid it begins (0..1)
		local g = free(ghosts)
		if not g then return end
		g.busy = K.clock()
		local mine = {}
		g.mine = mine
		for _, x in g.parts do x.p.CFrame, x.p.Color = x.of.CFrame, color or C.violet end
		K.anim(0, dur, function(t)
			if g.mine ~= mine then return end
			local lens = workspace.CurrentCamera.CFrame.Position
			for _, x in g.parts do x.p.Transparency = if t >= 1 then 1 else 1 - (from or 0.6) * (1 - t) ^ 1.3 * smooth(7, 15, (x.p.Position - lens).Magnitude) end -- no limbs hanging in front of the lens
			if t >= 1 then g.busy = nil end
		end)
	end
	local dark, darkMine = nil, 0
	function kit.trace(on) -- a thin line of light round him that shows through mist and tears, so he is never lost in his own attack
		if not dark or not dark.Parent then kit.shadow(0.01) return end
		if dark:GetAttribute("Cut") then return end
		dark.Enabled = on
		if on then dark.DepthMode, dark.FillTransparency, dark.OutlineTransparency, dark.OutlineColor = Enum.HighlightDepthMode.AlwaysOnTop, 1, 0.15, C.pale end
	end
	function kit.shadow(dur, fill, line) -- the caster as a cut-out, lit only by what he does
		if not dark or not dark.Parent then dark = Instance.new("Highlight") dark.DepthMode, dark.Adornee, dark.Parent = Enum.HighlightDepthMode.Occluded, F.character, K.holder end
		darkMine += 1
		local mine = darkMine
		dark:SetAttribute("Cut", true) dark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		dark.Enabled, dark.FillColor, dark.OutlineColor = true, fill or C.ink, line or C.pale
		K.anim(0, dur, function(t) if mine ~= darkMine then return end dark.FillTransparency, dark.OutlineTransparency = 0.05 + 0.95 * smooth(0.6, 1, t), 0.1 + 0.9 * smooth(0.6, 1, t) if t >= 1 then dark.Enabled = false dark:SetAttribute("Cut", nil) end end)
	end

	-- stone that the cut goes through: it parts along a clean slant, slides, hangs there while time stands, and is whole again after the rewind ----------------
	local sliced = {}
	function kit.slice(pos, radius, hold, power)
		for _, p in K.smashables(pos, radius) do
			local z = p.Size
			if not sliced[p] and p:IsA("Part") and p.Shape == Enum.PartType.Block and z.Y > 5 and z.Y > z.X * 1.2 and max(z.X, z.Z) < 14 and p.CFrame.UpVector.Y > 0.97 then
				local cf = p.CFrame
				local rise = clamp(z.Z * rng:NextNumber(0.5, 0.95), 0.6, z.Y * 0.4)
				local low = clamp((pos.Y - cf.Position.Y) + z.Y / 2 + rng:NextNumber(-0.5, 2), 0.8, z.Y - rise - 0.4) -- where the slant begins, from its foot
				local all, tops = { p }, {}
				for _, q in workspace:GetPartBoundsInBox(cf * CF(0, z.Y / 2 + 1.5, 0), V3(z.X, 3.4, z.Z)) do
					if q ~= p and q:IsA("BasePart") and q.Anchored and q.Size.Magnitude < 40 and q.Position.Y > cf.Position.Y + z.Y / 2 - 0.1 and not sliced[q] and not q:IsDescendantOf(K.holder) then table.insert(all, q) table.insert(tops, q) end
				end
				local made = {}
				local function piece(class, size, at, up)
					local c = Instance.new(class)
					c.Size, c.CFrame, c.Material, c.MaterialVariant, c.Color, c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.TopSurface, c.BottomSurface = size, cf * at, p.Material, p.MaterialVariant, p.Color, true, false, false, false, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
					c.Parent = K.holder
					table.insert(made, { p = c, home = c.CFrame, up = up })
				end
				local foot = -z.Y / 2
				piece("Part", V3(z.X, low, z.Z), CF(0, foot + low / 2, 0), false)
				piece("WedgePart", V3(z.X, rise, z.Z), CF(0, foot + low + rise / 2, 0), false)
				piece("WedgePart", V3(z.X, rise, z.Z), CF(0, foot + low + rise / 2, 0) * ANG(pi, 0, 0), true)
				piece("Part", V3(z.X, z.Y - low - rise, z.Z), CF(0, foot + low + rise + (z.Y - low - rise) / 2, 0), true)
				for _, q in tops do local c = q:Clone() c.CanCollide, c.CanQuery, c.CanTouch, c.Parent = false, false, false, K.holder table.insert(made, { p = c, home = q.CFrame, up = true }) end
				for _, q in all do sliced[q] = { m = K.seen(q), c = q.CanCollide } q.LocalTransparencyModifier, q.CanCollide = 1, false for _, d in q:GetChildren() do if d:IsA("Decal") or d:IsA("Texture") then d.LocalTransparencyModifier = 1 end end end
				local slant = V3(0, -rise, -z.Z).Unit -- down the slope
				local pivot = cf * CF(0, foot + low + rise / 2, 0)
				local glow = Instance.new("Part")
				glow.Size, glow.Color, glow.Material, glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.CastShadow = V3(z.X * 1.03, 0.07, math.sqrt(z.Z ^ 2 + rise ^ 2) * 1.02), C.pale, Enum.Material.Neon, true, false, false, false, false
				glow.CFrame, glow.Parent = pivot * ANG(-math.atan2(rise, z.Z), 0, 0), K.holder
				local out, back = hold or 0.9, 0.28
				local far, tip = min(z.Z * 0.75, 3.8) * power, rng:NextNumber(0.14, 0.3) * power
				kit.sparks(pivot.Position, 10, 1.6, 50)
				local gone = false
				K.anim(0, out + back, function(t)
					local now = t * (out + back)
					local g = if now < out then K.ease(clamp((now - 0.1) / 0.55, 0, 1)) else 1 - K.inn((now - out) / back)
					local move = pivot * CF(slant * far * g) * ANG(-tip * g, 0, tip * 0.4 * g) * pivot:Inverse()
					for _, x in made do if x.up then x.p.CFrame = move * x.home end end
					local lens = workspace.CurrentCamera.CFrame.Position -- a piece between the lens and the fighter is not drawn
					local to = F.body().Position - lens
					local o2 = (cf.Position - lens) * V3(1, 0, 1) local t2 = to * V3(1, 0, 1)
					local k2 = o2:Dot(t2) / max(1, t2:Dot(t2))
					local side = (o2 - t2 * k2).Magnitude - max(z.X, z.Z) * 0.7
					if K.filming() and (k2 > 0 and k2 < 1 and side < 2 or k2 > -0.7 and k2 < 0.72 and side < 9) then gone = true end -- and once gone it stays gone: no flicker
					local hide = if gone then 1 else 0
					for _, x in made do x.p.LocalTransparencyModifier = hide end
					glow.LocalTransparencyModifier = if K.stark > 0 then 1 else hide
					glow.Transparency = if now < out then smooth(0.1, 0.42, now) else 1 - sin((now - out) / back * pi)
					if t >= 1 then
						for _, x in made do x.p:Destroy() end
						glow:Destroy()
						for _, q in all do local was = sliced[q] sliced[q] = nil q.LocalTransparencyModifier, q.CanCollide = was.m, was.c for _, d in q:GetChildren() do if d:IsA("Decal") or d:IsA("Texture") then d.LocalTransparencyModifier = was.m end end if gone then K.hideNow(q) end end
						kit.sparks(pivot.Position, 6, 1, 30)
						K.cue("rift_mend", pivot.Position, 0.6)
					end
				end)
				K.cue("rift_stone", pivot.Position, power)
			end
		end
	end
	function kit.split(d, hold, way) -- a body that has been cut and does not know it yet
		if d.halves then return end
		d.halves = true
		local homes = {}
		for i = 3, 5 do homes[i] = d.parts[i].cf end
		K.anim(0, hold + 0.1, function(t)
			local now = t * (hold + 0.1)
			local g = if now < hold then K.out(min(1, now / 0.12)) else 1 - (now - hold) / 0.1
			for i = 3, 5 do d.parts[i].cf = CF(way * 0.75 * g, -0.12 * g, 0) * ANG(0, 0, -way * 0.16 * g) * homes[i] end
			if t >= 1 then for i = 3, 5 do d.parts[i].cf = homes[i] end d.halves = nil end
		end)
	end

	function kit.preload()
		local function arc(name, deg, inner, bowl, tex, taper)
			K.shape(name, function(b) K.grid(b, 30, 3, function(u, v)
				local a = math.rad(deg) * (u - 0.5)
				local w = if taper then sin(pi * clamp(u, 0.001, 0.999)) ^ 0.7 else 0.3 + 0.7 * u ^ 0.6
				local r = 1 - (1 - inner) * (1 - v) * w
				return V3(cos(a) * r, bowl * (r * r - 0.6), sin(a) * r), WHITE, 1, V2(0.01 + u * 0.975, 0.015 + v * 0.97)
			end) end, { tex = tex }) task.wait()
		end
		arc("arcA", 205, 0.42, 0.35, "rift/slashA") arc("arcB", 130, 0.25, 0.5, "rift/slashB") arc("arcC", 300, 0.72, 0.15, "rift/slashA") arc("arcD", 80, 0.3, -0.4, "rift/slashB")
		arc("inkA", 235, 0.70, 0.3, "rift/ink", true) arc("inkB", 210, 0.80, 0.12, "rift/ink", true)
		for k, x in { crownA = { 135, 0.6 }, crownB = { 85, 0.95 } } do -- saw-teeth flaring up and out all round, no two sides alike
			K.shape(k, function(b) K.grid(b, 44, 6, function(u, v)
				local a = math.rad(x[1]) * (u - 0.5)
				local tall = 0.75 + 0.5 * noise(u * 6, x[2] * 9, 1)
				local r = 0.42 + 0.2 * noise(u * 9, x[1], 4) + 0.62 * v * tall -- ragged at the root too; short arcs, so it never closes into an eye
				return V3(cos(a) * r, x[2] * v * v * tall * 0.7, sin(a) * r), WHITE, 1, V2(u * 1.6, v)
			end) end, { tex = "rift/fan" }) task.wait()
		end
		local function wedge(b, from, deg) K.grid(b, 14, 5, function(u, v) local a = from + math.rad(deg) * (u - 0.5) local r = 0.05 + 0.95 * v return V3(cos(a) * r, 0.25 * r * r, sin(a) * r), WHITE, 1, V2(u * 0.45 + 0.02, v) end) end
		K.shape("fan", function(b) wedge(b, 0, 64) end, { tex = "rift/fan" }) task.wait()
		K.shape("bow", function(b) wedge(b, 0, 46) wedge(b, pi, 52) end, { tex = "rift/fan" }) task.wait()
		local function lance(name, w, dark) K.shape(name, function(b) for _, turn in { 0, pi / 2 } do K.grid(b, 12, 4, function(u, v)
			local x, y = u * 2 - 1, v * 2 - 1
			local h = w * (1 - abs(x)) ^ 0.8 * (1 + 0.25 * noise(x * 5, 0, 2)) * (if turn == 0 then 1 else 0.6)
			return CFrame.Angles(turn, 0, 0) * V3(x, y * h, 0), if not dark then WHITE elseif turn ~= 0 then C.deep:Lerp(C.ink, 0.55) elseif abs(y) > 0.9 then WHITE else C.ink, 1
		end) end end) task.wait() end
		lance("needle", 0.018, false) lance("blade", 0.05, true) lance("beam", 0.05, false)
		for _, x in { "star", "crack", "crackB", "crackC", "crackD" } do K.shape(x, function(b) K.grid(b, 1, 1, function(u, v) return V3(u - 0.5, 0.5 - v, 0), WHITE, 1, V2(u, v) end) end, { tex = "rift/" .. x }) end
		for _ = 1, 15 do
			local s = { win = K.surface(NU, 4, { reach = 160, tex = "rift/cosmos" }), rim = K.surface(NU, ROWS, { reach = 160 }) }
			s.win.hide() s.rim.hide()
			local tone = { { C.deep, 0 }, { C.violet, 0.42 }, { C.blue, 0.95 }, { WHITE, 1 }, { C.deep, 0.9 }, { C.ink, 1 }, { C.ink, 0 } }
			for i = 0, NU do for j = 0, 6 do s.rim.color(i, j, tone[j + 1][1], tone[j + 1][2]) s.rim.color(i, 13 - j, tone[j + 1][1], tone[j + 1][2]) end end
			s.win.part.Transparency, s.rim.part.Transparency = 1, 1
			table.insert(wounds, s) task.wait()
		end
		for _ = 1, 18 do local f = K.surface(64, 2, { reach = 160, tex = "rift/slashA" }) f.hide() f.part.Transparency = 1 table.insert(sheets, { f = f }) task.wait() end
		for _ = 1, 3 do makeCloud() task.wait() end
		makeHeap()
		for _ = 1, 5 do makeGhost() end
	end
	function kit.step() windows() end
	function kit.clean() for _, pool in { wounds, sheets, clouds, heaps } do for _, s in pool do if s.stop then s.stop() end end end if dark then dark:Destroy() dark = nil end for _, g in ghosts do for _, x in g.parts do x.p:Destroy() end end table.clear(ghosts) end
	return kit
end
