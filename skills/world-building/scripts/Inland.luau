--!native
-- Water on land: lakes, ponds and rivers, each moving the way its size and slope make it move.
--   local inland = require(Inland).start({ ground = place, foam = { c = "rbxassetid://..", n = "..", r = ".." }, ripples = { n = "..", r = ".." }, calm = { n = ".." }, puff = "rbxassetid://..", ring = "rbxassetid://..", sea = sea })
--   Uploaded pictures have a number each: foam = { c = "rbxassetid://..", n = "..", r = ".." }. Local ones can be one address without the ending: "rbxasset://../foam" finds foam_c.png, foam_n.png, foam_r.png.
--   With `sea` (from Ocean.luau) a river stirs the sea where it runs in: white, restless water, rings, and a push away from the shore.
--   Water.luau takes inland.bodies, so you can wade, swim and dive in all of them.      inland.look()   inland.stop()
-- `ground` is what World.luau returned: world.py shaped the lakes and rivers and wrote down their levels.
-- Still water: one level. The wind needs room to build waves, so a pond is a mirror, a lake shivers, only the sea rolls.
--   Waves too small for the mesh live in the ripple picture. Whoever swims there makes real rings that run to the shore.
-- Running water: only downhill. Slow and clear in the pools, quicker toward the lip, white over the fall, foam that thins out below it.
--   The pictures ride on travel time, not on distance: they stretch where the water is fast and bunch up where it is slow, as real foam does.
local Assets, Run = game:GetService("AssetService"), game:GetService("RunService")
local Inland = {}

-- height and length in studs of the waves a wind (metres a second) can raise over open water this wide; shallow and small means nearly none
function Inland.waves(across, wind)
	local far, u = across * 0.28, wind or 7
	local x = 9.8 * far / (u * u)
	local high = 0.283 * math.tanh(0.0125 * x ^ 0.42) * u * u / 9.8
	local beat = 7.54 * math.tanh(0.077 * x ^ 0.25) * u / 9.8
	return high / 0.28, 1.56 * beat * beat / 0.28, beat
end

local function fresh() -- only about eight of these can exist at once, and old ones are given back late
	for _ = 1, 60 do
		local mesh = Assets:CreateEditableMesh()
		if mesh then return mesh end
		task.wait(0.5)
	end
	error("no room for another editable mesh: stop other scripts that hold one")
end

-- a mesh whose points we may move every frame. key: every point's place must be its own
local function sheet(name, v, uv, tris, maps, parent)
	local M = Enum.MeshAttribute
	local raw = fresh()
	local up, white, one = {}, {}, {}
	for i = 1, #v do up[i], white[i], one[i] = Vector3.yAxis, Color3.new(1, 1, 1), 1 end
	local a = { v = raw:BatchAdd(M.Vertex, v), n = raw:BatchAdd(M.Normal, up), c = raw:BatchAdd(M.Color, white, one), u = raw:BatchAdd(M.UV, uv) }
	local f, fn, fc, fu = {}, {}, {}, {}
	for i, t in tris do
		f[i], fn[i], fc[i], fu[i] = { a.v[t[1]], a.v[t[2]], a.v[t[3]] }, { a.n[t[1]], a.n[t[2]], a.n[t[3]] }, { a.c[t[1]], a.c[t[2]], a.c[t[3]] }, { a.u[t[1]], a.u[t[2]], a.u[t[3]] }
	end
	local faces = raw:BatchAdd(M.Face, f)
	raw:BatchSetFaceAttributes(faces, fn) raw:BatchSetFaceAttributes(faces, fc) raw:BatchSetFaceAttributes(faces, fu)
	raw:RemoveUnused()
	local mesh = Assets:CreateEditableMeshAsync(Content.fromObject(raw), { FixedSize = true })
	raw:Destroy()
	local function key(p) return `{math.round(p.X * 16)},{math.round(p.Y * 16)},{math.round(p.Z * 16)}` end
	local where, ids = {}, { v = table.create(#v, 0), n = table.create(#v, 0), c = table.create(#v, 0), u = table.create(#v, 0) }
	for i, p in v do where[key(p)] = i end
	for _, face in mesh:GetFaces() do
		local cv, cn, cc, cu = mesh:GetFaceVertices(face), mesh:GetFaceNormals(face), mesh:GetFaceColors(face), mesh:GetFaceUVs(face)
		for k, id in cv do local i = where[key(mesh:GetPosition(id))] ids.v[i], ids.n[i], ids.c[i], ids.u[i] = id, cn[k], cc[k], cu[k] end
	end
	local part = Assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow, part.DoubleSided = name, true, false, false, false, false, true
	part.Material, part.Color, part.Transparency = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), 0.02
	if maps then maps:Clone().Parent = part end
	part.Parent = parent
	return { mesh = mesh, part = part, ids = ids, white = white }
end

function Inland.start(o)
	local place, wind = o.ground, o.wind or 7
	local origin = place.origin
	local folder = Instance.new("Folder")
	folder.Name = "SeerInland"
	folder.Parent = workspace
	local images = {} -- they share one small memory budget with every live mesh: give them back at the end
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
	local skin = o.ripples and maps(o.ripples, WET)
	local still = o.calm and maps(o.calm, WET) or skin
	local lace = o.foam and maps(o.foam, FOAM, Enum.AlphaMode.Transparency)
	local bodies, draws, mists = {}, {}, {}
	local sin, cos, exp, clamp, sqrt = math.sin, math.cos, math.exp, math.clamp, math.sqrt

	-- STILL WATER ------------------------------------------------------------------------------------
	for index, lake in place.info.lakes or {} do
		local at = Vector3.new(origin.X + lake.at[1], origin.Y + lake.level, origin.Z + lake.at[2])
		local edge, n = lake.edge, #lake.edge
		local function rim(x, z) -- how far out the shore is in this direction
			local a = (math.atan2(z, x) / (math.pi * 2) % 1) * n
			local i = math.floor(a)
			return edge[i % n + 1] + (edge[(i + 1) % n + 1] - edge[i % n + 1]) * (a - i)
		end
		local tall, long = Inland.waves(lake.radius * 2, wind)
		tall *= 2.2 -- a little more than real, so the eye can read it
		local waves = {}
		for k, w in { { 1, 1, 0 }, { 0.62, 0.6, 41 }, { 1.45, 0.7, -33 } } do
			local len = math.max(long * w[1], 11 * w[1]) -- the mesh cannot show less than this
			local q, turn = math.pi * 2 / len, math.rad(25 + w[3])
			waves[k] = { x = cos(turn) * q, z = sin(turn) * q, w = sqrt(26 * q) * 0.7, a = tall * 0.5 * w[2], p = k * 2.1 }
		end
		local RINGS, SIDES = 12, 40
		local v, uv, tris, share = { Vector3.zero }, { Vector2.zero }, {}, { 0 }
		for r = 1, RINGS do
			for s = 0, SIDES - 1 do
				local a = s / SIDES * math.pi * 2
				local x, z = cos(a), sin(a)
				local d = (rim(x, z) + 5) * (r / RINGS) ^ 0.9 -- the last ring hides in the bank
				table.insert(v, Vector3.new(x * d, 0, z * d)) table.insert(uv, Vector2.new(x * d, z * d) / 26) table.insert(share, d / rim(x, z))
			end
		end
		local id = function(r, s) return if r == 0 then 1 else (r - 1) * SIDES + s % SIDES + 2 end
		for r = 1, RINGS do for s = 0, SIDES - 1 do
			table.insert(tris, { id(r, s), id(r - 1, s), id(r, s + 1) })
			if r > 1 then table.insert(tris, { id(r - 1, s), id(r - 1, s + 1), id(r, s + 1) }) end
		end end
		local w = sheet("Lake" .. index, v, uv, tris, still, folder)
		w.part.CFrame = CFrame.new(at)
		local small = lake.radius < 30
		local deep, shallow = if small then Color3.fromRGB(30, 62, 50) else Color3.fromRGB(36, 68, 74), if small then Color3.fromRGB(116, 146, 96) else Color3.fromRGB(122, 160, 146)
		local count = #v
		local col, alp = table.create(count), table.create(count)
		for i = 1, count do
			local d = clamp(1 - share[i] ^ 2, 0, 1) ^ 0.65 -- the shape of the bowl in world.py
			col[i], alp[i] = shallow:Lerp(deep, clamp(d * 1.15, 0, 1)), clamp(0.5 + d * lake.depth / 16, 0.5, 0.94)
			for _, river in place.info.rivers or {} do -- where a river leaves, the lake thins out and the river takes over
				local m = river.rows[1]
				local mx, mz = m[1] - lake.at[1], m[2] - lake.at[2]
				if math.abs(m[3] - lake.level) > 1.5 or sqrt(mx * mx + mz * mz) > lake.radius * 1.5 then continue end
				local len = sqrt(mx * mx + mz * mz)
				local ahead, aside = (v[i].X * mx + v[i].Z * mz) / len, math.abs(v[i].X * mz - v[i].Z * mx) / len
				if aside < river.width * 0.8 then alp[i] *= 1 - clamp((ahead - len + 12) / 12, 0, 1) * clamp((river.width * 0.8 - aside) / 4, 0, 1) end
			end
		end
		w.mesh:BatchSetValues(w.ids.c, col) w.mesh:BatchSetValues(w.ids.c, alp)
		local pokes = {}
		local function lift(x, z, t) -- x and z from the middle
			local y = 0
			for _, q in waves do y += sin(q.x * x + q.z * z - q.w * t + q.p) * q.a end
			for _, p in pokes do
				local age = t - p.t
				local d = sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - age * 9
				if d < 3 and d > -16 then y += sin(d * 0.85) * exp(-d * d / 50) * exp(-age * 0.85) * p.power end
			end
			return y
		end
		local pos, nor, uvs = table.create(count), table.create(count), table.create(count)
		table.insert(draws, { at = at, reach = 420, draw = function(t)
			for i, p in pokes do if t - p.t > 5 then table.remove(pokes, i) break end end
			for i = 1, count do
				local b = v[i]
				local y = lift(b.X, b.Z, t)
				local dx, dz = lift(b.X + 1.5, b.Z, t) - y, lift(b.X, b.Z + 1.5, t) - y
				pos[i], nor[i], uvs[i] = Vector3.new(b.X, y, b.Z), Vector3.new(-dx, 1.5, -dz).Unit, Vector2.new(uv[i].X + t * 0.012, uv[i].Y + t * 0.007)
			end
			w.mesh:BatchSetValues(w.ids.v, pos) w.mesh:BatchSetValues(w.ids.n, nor) w.mesh:BatchSetValues(w.ids.u, uvs)
		end, sheets = { w } })
		local now = function() return workspace:GetServerTimeNow() % 86400 end
		table.insert(bodies, {
			kind = if small then "pond" else "lake", at = at, radius = lake.radius, level = at.Y, waves = tall, murk = deep:Lerp(shallow, 0.5), rim = rim,
			inside = function(p) local x, z = p.X - at.X, p.Z - at.Z return x * x + z * z < (rim(x, z) + 3) ^ 2 and p.Y < at.Y + 14 and p.Y > at.Y - lake.depth - 10 end,
			depth = function(x, z) x -= at.X z -= at.Z return lake.depth * math.max(0, 1 - (x * x + z * z) / rim(x, z) ^ 2) ^ 0.65 end,
			height = function(x, z) return at.Y + lift(x - at.X, z - at.Z, now()) end,
			flow = function() return Vector3.zero end,
			normal = function(x, z) local t = now() local a, b = x - at.X, z - at.Z local y = lift(a, b, t) return Vector3.new(y - lift(a + 2, b, t), 2, y - lift(a, b + 2, t)).Unit end,
			-- plants that tell people what this water is: dress(function(kind, CFrame, scale) end) gives places for "Reed" along the rim and, on a pond, "Lily"
			dress = function(make, seed)
				local rng, rays = Random.new(seed or index), RaycastParams.new()
				rays.FilterType, rays.FilterDescendantsInstances, rays.IgnoreWater = Enum.RaycastFilterType.Include, { workspace.Terrain }, true
				for c = 1, if small then 6 else 5 do -- in clumps, with open shore between them
					local a = c * 2.4 + rng:NextNumber(-0.3, 0.3)
					for _ = 1, if small then 9 else 12 do
						local b = a + rng:NextNumber(-0.22, 0.22) * (30 / lake.radius)
						local x, z = cos(b), sin(b)
						local d = rim(x, z) + rng:NextNumber(-3.2, 1)
						local hit = workspace:Raycast(at + Vector3.new(x * d, 12, z * d), Vector3.new(0, -24, 0), rays)
						if hit then make("Reed", CFrame.new(hit.Position) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), rng:NextNumber(0.8, 1.35)) end
					end
				end
				if not small then return end
				for c = 1, 11 do
					local b, d = c * 2.4 + 1.1, rng:NextNumber(0.45, 0.86)
					local x, z = cos(b), sin(b)
					make("Lily", CFrame.new(at + Vector3.new(x, 0, z) * rim(x, z) * d + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), rng:NextNumber(0.8, 1.4))
				end
			end,
			poke = function(x, z, power) if #pokes >= 6 then table.remove(pokes, 1) end table.insert(pokes, { x = x - at.X, z = z - at.Z, t = now(), power = power }) end,
		})
	end

	-- RUNNING WATER ----------------------------------------------------------------------------------
	for index, river in place.info.rivers or {} do
		local rows, past = {}, 0
		local first, second = river.rows[1], river.rows[2]
		local mouthOf -- does it leave a lake? Then it starts well inside, and each melts into the other
		for _, lake in place.info.lakes or {} do
			if math.abs(lake.level - first[3]) < 1.5 and Vector2.new(lake.at[1] - first[1], lake.at[2] - first[2]).Magnitude < lake.radius * 1.5 then mouthOf = lake end
		end
		if mouthOf then
			local out = Vector2.new(first[1] - mouthOf.at[1], first[2] - mouthOf.at[2]).Unit
			for k = 5, 1, -1 do local q = Vector2.new(first[1], first[2]) - out * k * 4 table.insert(rows, { p = origin + Vector3.new(q.X, first[3], q.Y), steep = false, drop = 0, past = 0 }) end
		end
		for i, r in river.rows do
			if r[3] < place.info.sea + 1 then past += 1 end
			if past > 4 then break end -- a few steps into the sea, melting into it
			rows[#rows + 1] = { p = origin + Vector3.new(r[1], r[3], r[2]), steep = r[4] == 1, drop = r[5], past = past }
		end
		local R = #rows
		local base, half = rows[1].p, river.width * 0.5
		for i, r in rows do -- which way it runs
			local a, b = rows[math.max(i - 2, 1)].p, rows[math.min(i + 2, R)].p
			local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			r.along = if d.Magnitude > 0.01 then d.Unit else Vector3.zAxis
			r.side = Vector3.new(-r.along.Z, 0, r.along.X)
			r.speed, r.white = 4.2, 0
		end
		-- faster toward each lip, fastest in the air, loud and white below, then calm again
		local fall, since = nil, 1e9
		for i, r in rows do
			if i > 1 then since += (r.p - rows[i - 1].p).Magnitude end
			if r.drop > 0 then fall = r.drop since = 0 end
			if r.steep then
				r.speed, r.white = 10 + math.min(fall, 30) * 0.45, 0.9
				since = 0
			elseif fall then
				local calm = exp(-since / (7 + fall * 0.35))
				r.speed += 8 * calm r.white = math.max(r.white, calm * 0.95)
			end
		end
		local ahead = 1e9
		for i = R, 1, -1 do
			local r = rows[i]
			if i < R then ahead += (r.p - rows[i + 1].p).Magnitude end
			if r.steep then ahead = 0 else r.speed += 6 * exp(-ahead / 7) r.white = math.max(r.white, 0.4 * exp(-ahead / 4)) end
		end
		local clock = 0
		for i, r in rows do if i > 1 then clock += (r.p - rows[i - 1].p).Magnitude / ((r.speed + rows[i - 1].speed) / 2) end r.time = clock end

		local COLS = 9
		local function ragged(i, c) -- a fall is torn at its sides, never a straight-edged sheet
			local off = math.abs(c - 5) / 4
			return if off < 0.7 then 1 else clamp(0.55 + math.noise(i * 0.9, c * 1.7, index) * 1.5 - (off - 0.75) * 1.9, 0, 1)
		end
		local v, uv, tris, col, alp, foam = {}, {}, {}, {}, {}, {}
		local slow, quick, air = Color3.fromRGB(34, 92, 98), Color3.fromRGB(96, 172, 170), Color3.fromRGB(196, 230, 228)
		for i, r in rows do
			local show = clamp((i - 1) / (if mouthOf then 5 else 3), 0, 1) * (if past > 0 then clamp(1 - rows[i].past / 4.5, 0, 1) else clamp((R - i) / 6, 0, 1)) -- no edge where it leaves the lake or meets the sea
			for c = 1, COLS do
				local s = (c - 5) / 4
				local show = if mouthOf and i <= 8 then show * (1 - math.abs(s) ^ 3 * clamp((9 - i) / 3, 0, 1)) else show -- no side edges inside the lake
				local wide = half * (if r.steep then 0.98 + math.noise(i * 0.7, (if c < 5 then 3 else 8), index) * 0.34 else 1.2)
				local p = r.p + r.side * s * wide - Vector3.new(0, s * s * (if r.steep then 0.9 else 0.12), 0) + (if r.steep then r.along * (math.noise(c * 0.8, i * 0.35, index + 4) * 1.6 - s * s * 1.4) else Vector3.zero) - base
				table.insert(v, p + Vector3.new(0, i * 0.0004, 0)) table.insert(uv, Vector2.new(s * wide, 0))
				table.insert(col, slow:Lerp(quick, clamp(r.white + s * s * 0.5, 0, 1)):Lerp(air, r.white * 0.45)) table.insert(alp, clamp(0.72 - s * s * 0.34 + r.white * 0.2, 0.3, 0.92) * show * (if r.steep then ragged(i, c) else 1))
				table.insert(foam, (if r.steep then ragged(i, c) else 1) * show * clamp(r.white + clamp(math.abs(s) - 0.62, 0, 1) * 0.9 + 0.1, 0, 1))
				if i < R and c < COLS then local k = (i - 1) * COLS + c table.insert(tris, { k, k + 1, k + COLS }) table.insert(tris, { k + 1, k + COLS + 1, k + COLS }) end
			end
		end
		local w, f = sheet("River" .. index, v, uv, tris, skin, folder), lace and sheet("RiverFoam" .. index, v, uv, tris, lace, folder)
		w.part.CFrame = CFrame.new(base)
		w.mesh:BatchSetValues(w.ids.c, col) w.mesh:BatchSetValues(w.ids.c, alp)
		if f then
			f.part.CFrame = CFrame.new(base + Vector3.new(0, 0.14, 0))
			for i, r in rows do if r.white > 0.3 then for c = 1, COLS do f.white[(i - 1) * COLS + c] = Color3.fromRGB(214, 230, 232) end end end -- pure white burns out in full sun
			f.mesh:BatchSetValues(f.ids.c, f.white) f.mesh:BatchSetValues(f.ids.c, foam)
		end
		local nor = table.create(#v)
		for i, r in rows do
			local a, b = rows[math.max(i - 1, 1)].p, rows[math.min(i + 1, R)].p
			local up = r.side:Cross(b - a) if up.Y < 0 then up = -up end
			for c = 1, COLS do table.insert(nor, (up.Unit + r.side * (c - 5) / 4 * 0.12).Unit) end
		end
		w.mesh:BatchSetValues(w.ids.n, nor) if f then f.mesh:BatchSetValues(f.ids.n, nor) end
		local count = #v
		local pos, u1, u2 = table.create(count), table.create(count), table.create(count)
		local noise = math.noise
		local draw = { at = rows[R // 2].p, reach = 700, sheets = { w, f }, draw = function(t)
			local k = 0
			for i, r in rows do
				local ride, rough = (r.time - t) * 5, if r.steep then 0.5 else 0.12 + r.white * 0.75
				for c = 1, COLS do
					k += 1
					local b, x = v[k], uv[k].X
					pos[k] = b + Vector3.new(0, noise(x * 0.3, ride * 0.32, index) * rough, 0) + (if r.steep then r.along * noise(x * 0.5, ride * 0.4, 7) * 0.7 else Vector3.zero)
					u1[k], u2[k] = Vector2.new(x / 24, ride / 24), Vector2.new(x / 21 + 0.05 * sin(ride * 0.1 + x * 0.2), ride / 30)
				end
			end
			w.mesh:BatchSetValues(w.ids.v, pos) w.mesh:BatchSetValues(w.ids.u, u1)
			if f then f.mesh:BatchSetValues(f.ids.v, pos) f.mesh:BatchSetValues(f.ids.u, u2) end
		end }
		table.insert(draws, draw)

		-- mist and thrown drops at the foot of each fall, by how far the water fell
		local falls = {}
		for i, r in rows do
			if r.drop <= 0 then continue end
			local foot = i
			while foot < R and rows[foot + 1].steep do foot += 1 end
			local q, D = rows[foot], r.drop
			table.insert(falls, { lip = r.p, foot = q.p, drop = D, side = r.side, along = r.along })
			local box = Instance.new("Part")
			box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.CastShadow = "Mist", true, false, false, false, 1, false
			box.Size, box.CFrame = Vector3.new(river.width * 0.85, 1, 3), CFrame.lookAlong(q.p + Vector3.new(0, 0.6, 0), q.along)
			box.Parent = folder
			local N, K, big = NumberSequence.new, NumberSequenceKeypoint.new, clamp(D / 14, 0.45, 2.4)
			local function puffs(set) local e = Instance.new("ParticleEmitter") e.Texture, e.LightInfluence, e.Shape, e.ShapeStyle, e.EmissionDirection, e.Rotation = o.puff, 1, Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Top, NumberRange.new(0, 360) for k, x in set do e[k] = x end e.Parent = box return e end
			table.insert(mists, { at = q.p, list = {
				puffs({ Rate = 9 + D * 0.7, Lifetime = NumberRange.new(1.6, 3.2), Speed = NumberRange.new(2 * big, 5 * big), SpreadAngle = Vector2.new(50, 50), Drag = 1.2, WindAffectsDrag = true, Acceleration = Vector3.new(0.6, 1, 0.4), RotSpeed = NumberRange.new(-20, 20), Size = N({ K(0, 2 * big), K(1, 8 * big, 2) }), Transparency = N({ K(0, 1), K(0.15, 0.86), K(1, 1) }), Color = ColorSequence.new(Color3.fromRGB(206, 222, 228)) }),
				puffs({ Texture = o.ring or o.puff, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 2 + D * 0.12, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(0.05), Size = N({ K(0, 2), K(1, 9 * big ^ 0.5 + 3) }), Transparency = N({ K(0, 0.35), K(0.6, 0.7), K(1, 1) }) }),
				puffs({ Rate = 14 + D, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8 * big ^ 0.5, 17 * big ^ 0.5), SpreadAngle = Vector2.new(48, 48), Acceleration = Vector3.new(0, -52, 0), Size = N({ K(0, 0.6, 0.3), K(1, 1.8, 0.5) }), Transparency = N({ K(0, 0.45), K(1, 1) }), Color = ColorSequence.new(Color3.fromRGB(214, 230, 234)) }),
			} })
		end

		-- the meeting with the sea
		if o.sea then
			local last = falls[#falls]
			local m = rows[math.max(R - 2, 1)]
			local power = if last and (last.foot - m.p).Magnitude < 60 then last.drop * exp(-(last.foot - m.p).Magnitude / 45) else 3
			power = math.max(power, 3)
			local at = m.p + m.along * 5
			o.sea.stir(at.X, at.Z, power)
			if last and (last.foot - at).Magnitude > 12 and last.foot.Y < o.sea.height(last.foot.X, last.foot.Z) + 4 then o.sea.stir(last.foot.X, last.foot.Z, last.drop) end
			local box = Instance.new("Part")
			box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency, box.CastShadow = "Mouth", true, false, false, false, 1, false
			box.Size, box.Parent = Vector3.new(river.width * 1.5, 0.3, 14), folder
			local N, K = NumberSequence.new, NumberSequenceKeypoint.new
			local list = {}
			for k, set in {
				{ o.ring or o.puff, 3 + power * 0.15, NumberRange.new(1.6, 2.6), N({ K(0, 2), K(1, 15, 3) }), N({ K(0, 0.3), K(0.5, 0.65), K(1, 1) }) },
				{ o.puff, 7 + power * 0.4, NumberRange.new(1.8, 3.4), N({ K(0, 2.5), K(1, 8, 2) }), N({ K(0, 1), K(0.15, 0.35), K(0.6, 0.6), K(1, 1) }) },
			} do
				local e = Instance.new("ParticleEmitter")
				e.Texture, e.Rate, e.Lifetime, e.Size, e.Transparency = set[1], set[2], set[3], set[4], set[5]
				e.Orientation, e.Speed, e.Rotation, e.RotSpeed, e.LightInfluence, e.EmissionDirection = Enum.ParticleOrientation.VelocityPerpendicular, NumberRange.new(0.05), NumberRange.new(0, 360), NumberRange.new(-10, 10), 1, Enum.NormalId.Top
				e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
				e.Parent = box
				list[k] = e
			end
			table.insert(mists, { at = at, list = list })
			table.insert(draws, { at = at, reach = 420, sheets = {}, draw = function() box.CFrame = CFrame.lookAlong(Vector3.new(at.X, o.sea.height(at.X, at.Z) + 0.25, at.Z), m.along) end })
		end

		local function near(x, z) -- closest place on the river: row, how far along to the next, how far off the middle
			local best, bi, bk = 1e18, 1, 0
			for i = 1, R - 1 do
				local a, b = rows[i].p, rows[i + 1].p
				local ex, ez = b.X - a.X, b.Z - a.Z
				local k = clamp(((x - a.X) * ex + (z - a.Z) * ez) / (ex * ex + ez * ez + 1e-6), 0, 1)
				local d = (x - a.X - ex * k) ^ 2 + (z - a.Z - ez * k) ^ 2
				if d < best then best, bi, bk = d, i, k end
			end
			return bi, bk, sqrt(best)
		end
		local function level(i, k) return rows[i].p.Y + (rows[i + 1].p.Y - rows[i].p.Y) * k end
		table.insert(bodies, {
			kind = "river", rows = rows, falls = falls, width = river.width, murk = slow:Lerp(quick, 0.4),
			inside = function(p)
				local i, k, off = near(p.X, p.Z)
				if off > half * 1.15 or rows[i].steep and rows[i + 1].steep then return false end -- in a fall nothing holds you
				local y = level(i, k)
				return p.Y < y + 12 and p.Y > y - river.depth - 14 and y > origin.Y + place.info.sea + 0.7
			end,
			depth = function(x, z) local _, _, off = near(x, z) return river.depth * math.max(0, 1 - (off / (half * 1.15)) ^ 2) ^ 0.5 end,
			height = function(x, z) local i, k = near(x, z) return level(i, k) end,
			flow = function(x, z)
				local i, k, off = near(x, z)
				local r = rows[i]
				local s = off / half
				return r.along * (r.speed + (rows[i + 1].speed - r.speed) * k) * clamp(1.05 - 0.65 * s * s, 0.2, 1) -- slower along the banks
			end,
			normal = function() return Vector3.yAxis end,
		})
	end

	local spent, frames = 0, 0
	local link = Run.PreRender:Connect(function()
		local began, eye, t = os.clock(), workspace.CurrentCamera.CFrame.Position, workspace:GetServerTimeNow() % 86400
		local view = workspace.CurrentCamera.CFrame.LookVector
		frames += 1
		for i, d in draws do
			local far = (d.at - eye).Magnitude
			if far < d.reach and (far < 150 or (d.at - eye):Dot(view) > -150) and (far < d.reach * 0.4 or (frames + i) % 2 == 0) then d.draw(t) end -- far away every second frame is enough
		end
		if frames % 30 == 0 then for _, m in mists do local on = (m.at - eye).Magnitude < 420 for _, e in m.list do e.Enabled = on end end end
		spent += os.clock() - began
	end)
	return {
		folder = folder, bodies = bodies,
		look = function() local ms = spent / math.max(frames, 1) * 1000 spent, frames = 0, 0 return ms end,
		stop = function() link:Disconnect() for _, d in draws do for _, s in d.sheets do s.mesh:Destroy() end end folder:Destroy() for _, i in images do i:Destroy() end end,
	}
end

return Inland
