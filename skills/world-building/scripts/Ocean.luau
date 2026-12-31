--!native
-- A living sea for Roblox, after the recipe Rare published for Sea of Thieves: moving waves, a deep colour that turns to a lit-through
-- colour at the peaks and toward the sun, foam that is born at the peaks and trails away, foam around the shore, and calm, normal and storm.
-- They run a full wave simulation on the graphics card; here five rolling waves per point do that job, cheap enough for a script.
--
--   Client:  local sea = require(Ocean).start({ level = 0, state = "normal", ground = place, foam = { c = "rbxassetid://..", n = "..", r = ".." }, ripples = { n = "..", r = ".." }, puff = ".." })
--            Uploaded pictures have a number each: foam = { c = "rbxassetid://..", n = "..", r = ".." }. Local ones can be one address without the ending: "rbxasset://../foam" finds foam_c.png, foam_n.png, foam_r.png.
--            sea.state("storm", 20)   sea.stop()
-- Open sea and shore are two different waters: out deep, long swells that lift you and hardly carry you; near land they slow down, steepen, break and wash.
--   Both:    Ocean.height(x, z, workspace:GetServerTimeNow(), settings)   the same answer everywhere, so boats float alike for everyone
-- `ground` is what World.luau returned: the sea then lies down in shallow water and breaks on the shore. Needs the Mesh and Image APIs in a published game.
local Assets, Run, Lighting = game:GetService("AssetService"), game:GetService("RunService"), game:GetService("Lighting")
local Ocean = {}

-- length in studs, share of the height, turn from the wind in degrees
Ocean.WAVES = { { 430, 1.5, 0 }, { 262, 0.8, 24 }, { 148, 0.42, -31 }, { 83, 0.22, 52 }, { 47, 0.11, -58 } } -- long swells first: they make the sea feel big
Ocean.STATES = {
	calm = { height = 1.4, sharp = 0.4, foam = 0.15, wind = 25 },
	normal = { height = 7, sharp = 0.8, foam = 0.45, wind = 25 },
	storm = { height = 19, sharp = 1, foam = 1.35, wind = 25 },
}
Ocean.COLORS = { deep = Color3.fromRGB(12, 28, 44), body = Color3.fromRGB(20, 50, 68), lit = Color3.fromRGB(58, 150, 138), shallow = Color3.fromRGB(104, 190, 176) }
local GRAVITY, TAU = 26, math.pi * 2 -- slower than real: heavy water reads as big water

local function build(set)
	local list, tall = {}, 0
	for _, w in Ocean.WAVES do tall += w[2] end
	for i, w in Ocean.WAVES do
		local k, turn, high = TAU / w[1], math.rad(set.wind + w[3]), set.height * w[2] / tall * 1.7
		list[i] = { x = math.cos(turn) * k, z = math.sin(turn) * k, dx = math.cos(turn), dz = math.sin(turn), a = high, s = math.min(set.sharp / (#Ocean.WAVES * k), high * 1.6) * (if i < 3 then 1.5 else 1), w = math.sqrt(GRAVITY * k), k = k, p = i * 1.7 }
	end
	return list
end

-- depth in studs of the ground under a point, or nil outside the place
local function reader(ground)
	if not ground then return function() return 1e3 end end
	local d, half, n, o = ground.depth, ground.info.half, ground.info.size[1], ground.origin
	return function(x, z)
		local u, v = (x - o.X + half) / 4 - 0.5, (z - o.Z + half) / 4 - 0.5
		if u < 0 or v < 0 or u >= n - 1 or v >= n - 1 then return 1e3 end
		local i, j = math.floor(u), math.floor(v)
		local f, g, at = u - i, v - j, i * n + j
		local r = buffer.readu8
		return ((r(d, at) * (1 - g) + r(d, at + 1) * g) * (1 - f) + (r(d, at + n) * (1 - g) + r(d, at + n + 1) * g) * f - 128) / 3
	end
end

-- SURF. Near land the long swells slow down, bunch up, stand up steep, break and wash up the sand. world.py worked out how many seconds a wave
-- needs to get to each spot (deep water is fast, shallow water slow), so crests bend round the island and arrive in line with every beach.
-- d: depth, T: those seconds. Gives the height, how fast the height changes with time, how white it is, and the push toward land (minus: back out)
local BEAT, exp, PI = 6.6, math.exp, math.pi
function Ocean.surf(d, T, x, z, t, high)
	local q = TAU / BEAT * (t - T)
	local n = math.floor((q + PI) / TAU)
	q -= n * TAU -- 0 when the crest is here, below 0 before it comes
	local size = 0.78 + 0.5 * math.noise(n * 0.73, 4.1) + 0.55 * math.noise(x * 0.011, z * 0.011, n * 0.37) -- sets: some waves big, some small, none a straight wall
	local H = high * 0.56 * size * (26 / math.clamp(d, 3, 26)) ^ 0.25
	local broken = math.clamp(1.7 - 0.8 * math.max(d, 0) / math.max(H, 0.1), 0, 1) -- a wave falls over when it is about as high as the water is deep
	local A = math.max(math.min(H, 0.8 * d), 0.4 * high * 0.56 * size)
	local w = if q < 0 then 0.85 - 0.5 * broken else 1.35 -- steep in front once it breaks, long behind
	local s = exp(-(q / w) ^ 2)
	local y = A * s - 0.22 * high * 0.56
	local white = broken * (if q < 0 then exp(-(q / 0.32) ^ 2) else 0.5 * exp(-q * q * 3) + 0.5 * exp(-q / 0.5)) * math.clamp(size + 0.2, 0, 1)
	local near = math.clamp(1 - d / 24, 0, 1)
	return y, A * s * -2 * q / (w * w) * TAU / BEAT, white, (4 + high * 0.9) * near * (1.5 * s - 0.5), y + d
end
local surf = Ocean.surf

-- how high the water stands at a place: waves also push sideways, so walk back to the point that ended up here
function Ocean.height(x, z, t, set, deep, shore)
	local waves = set.list or build(set)
	local px, pz, y = x, z, 0
	local d = if deep then deep(x, z) else 1e3
	local lie = math.clamp(d / 26, 0, 1)
	lie *= 2 - lie
	local near = if shore then math.clamp((26 - d) / 13, 0, 1) else 0 -- how much the surf has taken over from the open sea
	lie *= 1 - 0.8 * near
	for _ = 1, 3 do
		local ox, oz = 0, 0
		y = 0
		for _, w in waves do
			local q = w.x * px + w.z * pz - w.w * t + w.p
			ox -= w.dx * math.sin(q) * w.s * lie oz -= w.dz * math.sin(q) * w.s * lie
			y += math.cos(q) * w.a * lie
		end
		px, pz = x - ox, z - oz
	end
	if near > 0 then y += surf(d, shore(x, z), x, z, t, set.height) * near end
	return y
end

-- how fast the top of the water moves at a place: forward on a crest, back in a trough, and stronger where it runs up a beach
function Ocean.flow(x, z, t, set, deep, shore)
	local d = if deep then deep(x, z) else 1e3
	local lie = math.clamp(d / 26, 0, 1)
	local vx, vz = 0, 0
	for _, w in set.list or build(set) do
		local c = math.cos(w.x * x + w.z * z - w.w * t + w.p) * w.a * w.w * math.sqrt(lie) * 1.7
		vx += w.dx * c vz += w.dz * c
	end
	if shore and d < 26 then -- surf: shoved in by the wave, dragged out again after it
		local gx, gz = shore(x + 5, z) - shore(x - 5, z), shore(x, z + 5) - shore(x, z - 5)
		local g = math.sqrt(gx * gx + gz * gz)
		if g > 0.02 then
			local _, _, _, push = surf(d, shore(x, z), x, z, t, set.height)
			vx += gx / g * push vz += gz / g * push
		end
	elseif deep and d < 20 then -- the same without a map of arrival times
		local gx, gz = deep(x + 5, z) - deep(x - 5, z), deep(x, z + 5) - deep(x, z - 5)
		local g = math.sqrt(gx * gx + gz * gz)
		if g > 0.05 then
			local w = (set.list or build(set))[1]
			local push = -math.cos(w.x * x + w.z * z - w.w * t + w.p + 0.6) * (3 + set.height * 0.7) * math.clamp(1 - d / 20, 0, 1)
			vx += gx / g * push vz += gz / g * push
		end
	end
	return Vector3.new(vx, 0, vz)
end

function Ocean.start(options)
	local level, colors = options.level or 0, options.colors or Ocean.COLORS
	local N = options.grid or 48 -- points along one side: 48 is 4,400 triangles a sheet
	local REACH, NEAR = math.min(options.reach or 1000, 1000), 10 -- half the width of the living sheet (a mesh may be 2048 wide at most), and the size of the squares under the player
	local deep = reader(options.ground)
	local shore
	if options.ground and options.ground.shore then
		local s, half, n, o = options.ground.shore, options.ground.info.half, options.ground.info.size[1], options.ground.origin
		local r = buffer.readf32
		shore = function(x, z)
			local u, v = math.clamp((x - o.X + half) / 4 - 0.5, 0, n - 1.01), math.clamp((z - o.Z + half) / 4 - 0.5, 0, n - 1.01)
			local i, j = math.floor(u), math.floor(v)
			local f, g, at = u - i, v - j, (i * n + j) * 4
			return (r(s, at) * (1 - g) + r(s, at + 4) * g) * (1 - f) + (r(s, at + n * 4) * (1 - g) + r(s, at + n * 4 + 4) * g) * f
		end
	end
	local set = table.clone(Ocean.STATES[options.state or "normal"])
	set.list = build(set)

	-- squares grow with distance: fine where you stand, huge at the horizon
	local line, half = table.create(N), (N - 1) / 2
	for i = 0, N - 1 do
		local u = (i - half) / half
		line[i + 1] = math.sign(u) * (math.abs(u) * NEAR * half + math.abs(u) ^ 5 * math.max(REACH - NEAR * half, 0))
	end

	local folder = Instance.new("Folder")
	folder.Name = "SeerOcean"
	local count = N * N
	local bx, bz = table.create(count), table.create(count)
	for i = 1, N do for j = 1, N do table.insert(bx, line[i]) table.insert(bz, line[j]) end end

	local function fresh() -- only about eight of these can exist at once, and old ones are given back late
		for _ = 1, 60 do
			local mesh = Assets:CreateEditableMesh()
			if mesh then return mesh end
			task.wait(0.5)
		end
		error("no room for another editable mesh: stop other scripts that hold one")
	end

	local function sheet(look, sink)
		local raw = fresh()
		local v, n, c, a, uv = table.create(count), table.create(count), table.create(count), table.create(count, 1), table.create(count)
		for i = 1, count do v[i] = Vector3.new(bx[i], 0, bz[i]) n[i] = Vector3.yAxis c[i] = Color3.new(1, 1, 1) a[i] = 1 uv[i] = Vector2.new(bx[i], bz[i]) / 90 end
		local M = Enum.MeshAttribute
		local ids = { v = raw:BatchAdd(M.Vertex, v), n = raw:BatchAdd(M.Normal, n), c = raw:BatchAdd(M.Color, c, a), u = raw:BatchAdd(M.UV, uv) }
		local face, fn, fc, fu = {}, {}, {}, {}
		for i = 0, N - 2 do
			for j = 1, N - 1 do
				local p, q, r, s = i * N + j, i * N + j + 1, (i + 1) * N + j + 1, (i + 1) * N + j
				for _, tri in { { p, q, r }, { p, r, s } } do
					table.insert(face, { ids.v[tri[1]], ids.v[tri[2]], ids.v[tri[3]] })
					table.insert(fn, { ids.n[tri[1]], ids.n[tri[2]], ids.n[tri[3]] })
					table.insert(fc, { ids.c[tri[1]], ids.c[tri[2]], ids.c[tri[3]] })
					table.insert(fu, { ids.u[tri[1]], ids.u[tri[2]], ids.u[tri[3]] })
				end
			end
		end
		local f = raw:BatchAdd(M.Face, face)
		raw:BatchSetFaceAttributes(f, fn) raw:BatchSetFaceAttributes(f, fc) raw:BatchSetFaceAttributes(f, fu)
		raw:RemoveUnused() -- faces bring colours and normals of their own; ours have replaced them
		local mesh = Assets:CreateEditableMeshAsync(Content.fromObject(raw), { FixedSize = true })
		raw:Destroy()
		-- the copy may number things its own way, so find each point again by where it is
		local where, sorted = {}, { v = table.create(count), n = table.create(count), c = table.create(count), u = table.create(count) }
		for i = 1, count do where[math.round(bx[i] * 8) * 100000 + math.round(bz[i] * 8)] = i end
		for _, one in mesh:GetFaces() do
			local cv, cn, cc, cu = mesh:GetFaceVertices(one), mesh:GetFaceNormals(one), mesh:GetFaceColors(one), mesh:GetFaceUVs(one)
			for k, id in cv do
				local at = mesh:GetPosition(id)
				local i = where[math.round(at.X * 8) * 100000 + math.round(at.Z * 8)]
				sorted.v[i], sorted.n[i], sorted.c[i], sorted.u[i] = id, cn[k], cc[k], cu[k]
			end
		end
		ids = sorted
		local part = Assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow, part.Material = true, false, false, false, false, Enum.Material.SmoothPlastic
		part.DoubleSided = true -- so there is a surface to look up at from below
		part.Color, part.Name, part.Transparency = Color3.new(1, 1, 1), look.name, 0.02 -- a hair see-through, or the points' own transparency is ignored
		if look.maps then look.maps.Parent = part end
		part.Parent = folder
		return { mesh = mesh, part = part, ids = ids, sink = sink }
	end

	local images = {}
	-- from: "address" (then _c.png, _n.png, _r.png are added) or { c = "rbxassetid://..", n = "..", r = ".." }. A picture that is not there is left out.
	local function maps(from, slots, mode)
		local got = {}
		for letter, slot in slots do
			local uri = if type(from) == "string" then `{from}_{letter}.png` else from[letter]
			if not uri then continue end
			local ok, image = pcall(function() return Assets:CreateEditableImageAsync(Content.fromUri(uri)) end)
			if ok and image then table.insert(images, image) got[slot] = Content.fromObject(image) else warn(`Seer: left out {uri}: {if ok then "no picture memory left" else image}`) end
		end
		if not next(got) or slots.c and not got[slots.c] then return nil end -- foam without its colour picture would be a white sheet
		local look = Assets:CreateSurfaceAppearanceAsync(got)
		if mode then look.AlphaMode = mode end
		return look
	end
	local WET, FOAM = { n = "NormalMap", r = "RoughnessMap" }, { c = "ColorMap", n = "NormalMap", r = "RoughnessMap" }
	-- no ColorMap on the water: a colour picture would hide the colours painted on the points
	local water = sheet({ name = "Water", maps = options.ripples and maps(options.ripples, WET) }, 0)
	local torn = options.foam and maps(options.foam, FOAM, Enum.AlphaMode.Transparency)
	local lace = torn and sheet({ name = "Foam", maps = torn }, 0.12)
	-- beyond the living sheet nobody can see single waves: flat sheets carry the same colour to the horizon
	local far = {}
	for i = -3, 3 do
		for j = -3, 3 do
			if i ~= 0 or j ~= 0 then
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				p.Material, p.Color, p.Size, p.Name = Enum.Material.SmoothPlastic, colors.deep:Lerp(colors.body, 0.35), Vector3.new(REACH * 2, 1, REACH * 2), "Far"
				p.Reflectance = 0.08
				p.Parent = folder
				table.insert(far, { p, i * REACH * 2, j * REACH * 2 })
			end
		end
	end
	folder.Parent = workspace

	local pos, nor, col, alp, fal, uvw, uvf, dep, clear = table.create(count), table.create(count), table.create(count), table.create(count, 1), table.create(count, 0), table.create(count), table.create(count), table.create(count, 1e3), {}
	local arr, arx, arz = table.create(count, 0), table.create(count, 0), table.create(count, 0) -- when waves arrive here, and which way that grows
	for i = 1, count do clear[i] = Color3.new(1, 1, 1) end
	if lace then lace.mesh:BatchSetValues(lace.ids.c, clear) end
	local lastx, lastz, spent, frames, skip = nil, nil, 0, 0, 0
	local dr, dg, db = colors.deep.R, colors.deep.G, colors.deep.B
	local br, bg, bb = colors.body.R - dr, colors.body.G - dg, colors.body.B - db
	local lr, lg, lb = colors.lit.R, colors.lit.G, colors.lit.B
	local sr, sg, sb = colors.shallow.R, colors.shallow.G, colors.shallow.B
	local sin, cos, clamp, sqrt, max, abs, noise = math.sin, math.cos, math.clamp, math.sqrt, math.max, math.abs, math.noise

	-- spray: a few emitters that jump to wherever the water breaks hardest near you
	local spray, turn = {}, 0
	if options.puff then
		for i = 1, 14 do
			local spot = Instance.new("Attachment")
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Enabled, e.Rate, e.LightInfluence, e.LightEmission = options.puff, false, 0, 1, 0.1
			e.Color, e.Lifetime, e.Speed, e.SpreadAngle = ColorSequence.new(Color3.fromRGB(255, 250, 240)), NumberRange.new(0.7, 1.7), NumberRange.new(6, 17), Vector2.new(38, 38)
			e.Acceleration, e.Drag, e.Rotation, e.RotSpeed = Vector3.new(5, -17, 3), 1.4, NumberRange.new(0, 360), NumberRange.new(-40, 40)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6, 0.8), NumberSequenceKeypoint.new(1, 7, 2) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.4, 0.6), NumberSequenceKeypoint.new(1, 1) })
			e.Parent = spot
			spot.Parent = workspace.Terrain
			spray[i] = { spot, e }
		end
	end

	-- where other water comes in (a river mouth, a waterfall): the sea there is white, uneven and runs away from it
	local stirs = {}
	local function stirred(x, z, t)
		local y, white, vx, vz = 0, 0, 0, 0
		for _, s in stirs do
			local dx, dz = x - s.x, z - s.z
			local d = sqrt(dx * dx + dz * dz)
			if d < s.r then
				local k = (1 - (d / s.r) ^ 2) ^ 1.3
				y += sin(d * 0.3 - t * 4.6) * k * s.power * 0.055
				white = max(white, k * (0.62 + s.power * 0.05))
				local out = k * (2 + s.power * 0.45) / (d + 1)
				vx += dx * out vz += dz * out
			end
		end
		return y, white, vx, vz
	end

	local function draw()
		local began, t = os.clock(), workspace:GetServerTimeNow() % 86400
		local cam = workspace.CurrentCamera.CFrame
		local cx, cz, cy = cam.X, cam.Z, max(cam.Y - level, 1)
		local ox, oz = math.round(cx / NEAR) * NEAR, math.round(cz / NEAR) * NEAR -- moves in whole squares, so points near you never swim
		local moved = ox ~= lastx or oz ~= lastz
		lastx, lastz = ox, oz
		local sun = Lighting:GetSunDirection()
		local sl = sqrt(sun.X * sun.X + sun.Z * sun.Z) + 1e-4
		local sx, sz, low = sun.X / sl, sun.Z / sl, clamp(1.25 - sun.Y, 0.25, 1)
		local waves, W = set.list, #set.list
		local tall, froth = set.height, set.foam
		local drift = t * 0.006
		-- points behind the camera keep their last place: nobody sees them, and that is about half the sea. All of them when looking steeply down or when the squares moved on
		local look = cam.LookVector
		local flat = sqrt(look.X * look.X + look.Z * look.Z)
		local size = workspace.CurrentCamera.ViewportSize
		local half = math.atan(math.tan(math.rad(workspace.CurrentCamera.FieldOfView) / 2) * size.X / max(size.Y, 1))
		local all = moved or flat < 0.8 or half > 1.3
		local lx, lz, edgeOf = look.X / max(flat, 0.01), look.Z / max(flat, 0.01), cos(math.min(half + 0.3, 3))
		for i = 1, count do
			local wx, wz = bx[i] + ox, bz[i] + oz
			if not all then
				local vx, vz = wx - cx, wz - cz
				local vl = sqrt(vx * vx + vz * vz)
				if vl > 110 and vx * lx + vz * lz < edgeOf * vl then continue end
			end
			local far = abs(bx[i]) + abs(bz[i])
			local d = dep[i]
			if moved then
				d = deep(wx, wz) dep[i] = d
				if shore and d < 26 then arr[i], arx[i], arz[i] = shore(wx, wz), (shore(wx + 4, wz) - shore(wx - 4, wz)) / 8, (shore(wx, wz + 4) - shore(wx, wz - 4)) / 8 end
			end
			local lie = clamp(d / 26, 0, 1)
			lie = lie * (2 - lie)
			local near = if shore and far < 1300 then clamp((26 - d) / 13, 0, 1) else 0
			lie *= 1 - 0.8 * near
			local fade = clamp(1.25 - max(abs(bx[i]), abs(bz[i])) / 800, 0, 1) -- lies down toward its edge, where the far sheets take over
			local y, x2, z2, nx, nz, peak, trail = 0, 0, 0, 0, 0, 0, 0
			for w = 1, (if far > 900 then 2 elseif far > 420 then 3 else W) do
				local v = waves[w]
				local q = v.x * wx + v.z * wz - v.w * t + v.p
				local s, c = sin(q), cos(q)
				local blend = lie * fade * (if w > 3 then clamp((420 - far) / 160, 0, 1) elseif w == 3 then clamp((900 - far) / 300, 0, 1) else 1) -- small waves melt away with distance, no line where they stop
				local a, r = v.a * blend, v.s * blend
				y += c * a x2 -= v.dx * s * r z2 -= v.dz * s * r
				nx += v.x * a * s nz += v.z * a * s
				peak += c * r * v.k
				if w < 4 then trail += cos(q + 0.75) * r * v.k end -- where the crest was a moment ago
			end
			local white, film = 0, 1e3
			if near > 0 and d > -14 then
				local h, rise, w, _, deepNow = surf(d, arr[i], wx, wz, t, tall)
				h *= near rise *= near
				y += h white = w * near film = deepNow
				nx += rise * arx[i] nz += rise * arz[i]
				peak = max(peak, clamp(h / (tall * 0.5), 0, 1) * 0.55)
			end
			pos[i] = Vector3.new(bx[i] + x2, y, bz[i] + z2)
			local nl = 1 / sqrt(nx * nx + nz * nz + 1)
			nor[i] = Vector3.new(nx * nl, nl, nz * nl)
			-- colour: deep, turning to lit-through where the water is thin (peaks), more so looking toward a low sun
			local ex, ez = wx - cx, wz - cz
			local el = sqrt(ex * ex + ez * ez) + 1
			local toward = max(0, (ex * sx + ez * sz) / el)
			local thin = clamp(peak * 0.7 + y / (tall * 1.25 + 0.6), 0, 1) -- the top third of a wave, more of it where the wave is steep
			local rim = clamp((el - 60) / 420, 0, 1) -- seen from the side, across the water, a wave lets the sky behind it through
			local glow = clamp(thin * sqrt(thin) * (0.25 + 0.6 * rim + 0.5 * toward * toward * low), 0, 1)
			local face = 0.35 + fade * clamp( (nx * -ex + nz * -ez) / el * 1.6 + y / (tall * 4 + 1), -0.35, 0.65) -- the slope that faces you shows its body
			local r, g, b = dr + br * face, dg + bg * face, db + bb * face
			r += (lr - r) * glow g += (lg - g) * glow b += (lb - b) * glow
			local thinning = clamp(1 - d / 34, 0, 1)
			thinning *= thinning
			r += (sr - r) * thinning g += (sg - g) * thinning b += (sb - b) * thinning
			col[i] = Color3.new(r, g, b)
			-- see-through where it is shallow, and where you look down into it; closed where you look across it
			local down = cy / sqrt(el * el + cy * cy)
			alp[i] = clamp(0.34 + d / 46, 0.34, 0.94) * (1 - 0.42 * down * down) + glow * 0.05
			-- foam: born at sharp peaks, left behind them; and rings that roll in and thin out along the shore
			local f = clamp((peak - 0.55) * 2.6, 0, 1) + clamp((trail - 0.42) * 0.9, 0, 0.4)
			-- loose patches that drift on the open sea, thickest on the back of a swell
			f += clamp(noise(wx * 0.0072 + drift * 2, wz * 0.0072, t * 0.02) * 1.9 + noise(wx * 0.021, wz * 0.021, t * 0.03) * 0.8 - (1 - 0.42 * froth), 0, 0.6) -- a storm lowers the bar, a normal day stays mostly clear
			f *= froth * fade
			local churn = 0
			if near > 0 and #stirs > 0 then
				local h, w = stirred(wx, wz, t)
				if w > 0 then
					pos[i] += Vector3.new(0, h, 0)
					churn = w * clamp(0.8 + 0.5 * noise(wx * 0.11, wz * 0.11, t * 0.6), 0.3, 1.2)
				end
			end
			if near > 0 then -- white where the wave has broken, torn into holes behind it, and a lace edge that runs up the sand and back
				local torn = 0.5 + 0.95 * noise(wx * 0.045, wz * 0.045, t * 0.12)
				local edge = clamp(1 - abs(film - 0.5) / 1.1, 0, 1) * 0.85
				f = max(f * (1 - near), (if white > 0.7 then white * (0.35 + torn) else white * torn), edge, churn) * clamp((film + 0.6) * 2, 0, 1)
			elseif d < 26 then
				local roll = sin(d * 0.42 + t * 1.15 + sin(wx * 0.045) * 1.4 + sin(wz * 0.037) * 1.4)
				local edge = clamp(1 - abs(d - 1.2) / 5, 0, 1)
				f = max(f, edge * (0.8 + 0.2 * roll), clamp(roll - 0.45, 0, 1) * 0.9 * clamp(1 - d / 26, 0, 1)) * clamp((d + 2.5) / 2, 0, 1)
			end
			-- white water where the sea meets a cliff: a neighbour of this point stands on rock
			if d > 0 and far < 620 and ((dep[i - 1] or 1) < 0 or (dep[i + 1] or 1) < 0 or (dep[i - N] or 1) < 0 or (dep[i + N] or 1) < 0) then
				local cell = max(abs(bx[i] - (bx[i - 1] or bx[i])), abs(bz[i] - (bz[i - N] or bz[i])), 1) -- far away one point covers a wide strip: less white there, or the line of surf becomes a belt
				if cell > 60 then cell = 6 end -- first point of a row: its neighbour is at the other end
				f = max(f, (0.62 + 0.3 * sin(t * 0.9 + wx * 0.05 + wz * 0.04)) * clamp(6 / cell, 0.22, 1) * clamp(0.75 + noise(wx * 0.03, wz * 0.03, t * 0.1), 0.3, 1))
			end
			fal[i] = clamp(f, 0, 1)
			uvw[i] = Vector2.new(wx / 76 + drift * 2, wz / 76 + drift)
			uvf[i] = Vector2.new(wx / 84 + x2 / 120, wz / 84 + z2 / 120)
		end
		if #spray > 0 and frames % 4 == 0 then
			for _ = 1, 24 do -- look at a few points at random, use the first that break
				local i = math.random(1, count)
				if fal[i] > 0.72 and abs(bx[i]) + abs(bz[i]) < 380 and (dep[i] < 9 and dep[i] > -2 or fal[i] > 0.93) then
					turn = turn % #spray + 1
					spray[turn][1].WorldPosition = pos[i] + Vector3.new(ox, level + 0.5, oz)
					spray[turn][2]:Emit(if dep[i] < 9 then 5 else 3)
					break
				end
			end
		end
		local at = CFrame.new(ox, level, oz)
		water.part.CFrame = at
		if moved then for _, f in far do f[1].CFrame = at * CFrame.new(f[2], -0.5, f[3]) end end
		water.mesh:BatchSetValues(water.ids.v, pos) water.mesh:BatchSetValues(water.ids.n, nor) water.mesh:BatchSetValues(water.ids.c, col) water.mesh:BatchSetValues(water.ids.c, alp) water.mesh:BatchSetValues(water.ids.u, uvw)
		if lace then
			lace.part.CFrame = at * CFrame.new(0, lace.sink, 0)
			lace.mesh:BatchSetValues(lace.ids.v, pos) lace.mesh:BatchSetValues(lace.ids.n, nor) lace.mesh:BatchSetValues(lace.ids.c, fal)
			if moved or frames % 3 == 0 then lace.mesh:BatchSetValues(lace.ids.u, uvf) end
		end
		spent += os.clock() - began frames += 1
	end
	local every = options.every or 1 -- 2 draws every other frame
	local link = Run.PreRender:Connect(function() -- seen from high above or far inland, every second frame looks the same
		skip += 1
		local up = workspace.CurrentCamera.CFrame.Y - level
		if skip % (if up > 45 then every * 2 else every) == 0 then draw() end
	end)

	local change = 0
	return {
		folder = folder, depth = deep, settings = set,
		stir = function(x, z, power) table.insert(stirs, { x = x, z = z, power = power, r = 16 + power * 1.5 }) end, -- power: studs the water fell
		height = function(x, z) local t = workspace:GetServerTimeNow() % 86400 return level + Ocean.height(x, z, t, set, deep, shore) + (stirred(x, z, t)) end,
		flow = function(x, z)
			local t = workspace:GetServerTimeNow() % 86400
			local _, _, vx, vz = stirred(x, z, t)
			return Ocean.flow(x, z, t, set, deep, shore) + Vector3.new(vx, 0, vz)
		end,
		normal = function(x, z)
			local t = workspace:GetServerTimeNow() % 86400
			local h = function(a, b) return Ocean.height(a, b, t, set, deep, shore) end
			return Vector3.new(h(x - 3, z) - h(x + 3, z), 6, h(x, z - 3) - h(x, z + 3)).Unit
		end,
		cost = function() local ms = spent / math.max(frames, 1) * 1000 spent, frames = 0, 0 return ms end,
		state = function(name, seconds) -- the sea builds up or settles, it never jumps
			change += 1
			local mine, from, to, t0 = change, table.clone(set), Ocean.STATES[name], os.clock()
			task.spawn(function()
				repeat
					local k = math.clamp((os.clock() - t0) / math.max(seconds or 12, 0.01), 0, 1)
					k = k * k * (3 - 2 * k)
					for _, p in { "height", "sharp", "foam" } do set[p] = from[p] + (to[p] - from[p]) * k end
					set.list = build(set)
					task.wait()
				until k >= 1 or change ~= mine
			end)
		end,
		stop = function() change += 1 link:Disconnect() folder:Destroy() for _, s in spray do s[1]:Destroy() end water.mesh:Destroy() if lace then lace.mesh:Destroy() end for _, i in images do i:Destroy() end end,
	}
end

return Ocean
