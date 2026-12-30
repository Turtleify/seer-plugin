--!nocheck
-- The fighter's effects. Every shape was drawn in Blender (vfx/shapes.py) and is built while the game loads: nothing is uploaded.
-- Scythe: an eclipse. Each swing leaves a black moon in the air. Daggers: late cuts. The wound opens after the blade has gone.
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Decode = game:GetService("EncodingService")
local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rng = Random.new()
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local INK = {
	S = { [0] = rgb(3, 2, 6), rgb(255, 255, 255), rgb(118, 30, 255), rgb(196, 255, 40), rgb(38, 8, 92), rgb(150, 150, 150) },
	D = { [0] = rgb(2, 4, 7), rgb(255, 255, 255), rgb(0, 190, 255), rgb(255, 74, 20), rgb(0, 44, 74), rgb(150, 150, 150) },
}

return function(ctx) -- at(delay, fn), anim(delay, dur, fn(t)), holder, ray
	local at, anim, holder, ray = ctx.at, ctx.anim, ctx.holder, ctx.ray
	local X = { ready = false }
	local shapes = {}
	local dark = 0

	-- building ----------------------------------------------------------------
	local function build(data, ink)
		local b = Decode:Base64Decode(buffer.fromstring(data))
		local nv, nf, s = buffer.readu32(b, 0), buffer.readu32(b, 4), buffer.readf32(b, 8)
		local em = AssetService:CreateEditableMesh()
		local ids, lo, hi = table.create(nv), V3(1, 1, 1) * math.huge, V3(1, 1, 1) * -math.huge
		for i = 0, nv - 1 do
			local o = 12 + i * 6
			local p = V3(buffer.readi16(b, o), buffer.readi16(b, o + 2), buffer.readi16(b, o + 4)) / s
			ids[i + 1] = em:AddVertex(p)
			lo, hi = lo:Min(p), hi:Max(p)
		end
		local colors = {}
		for i = 0, nf - 1 do
			local o = 12 + nv * 6 + i * 8
			local c = buffer.readu16(b, o)
			colors[c] = colors[c] or em:AddColor(ink[c], 1)
			local f = em:AddTriangle(ids[buffer.readu16(b, o + 2) + 1], ids[buffer.readu16(b, o + 4) + 1], ids[buffer.readu16(b, o + 6) + 1])
			em:SetFaceColors(f, { colors[c], colors[c], colors[c] })
		end
		local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
		em:Destroy()
		assert(result == Enum.CreateContentResult.Success, `shape failed: {result}`)
		local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.DoubleSided = true, false, false, false, false, true
		p.Material, p.Color = Enum.Material.Neon, Color3.new(1, 1, 1)
		return { part = p, size = p.Size, center = (lo + hi) / 2 }
	end
	task.spawn(function()
		local began = os.clock()
		for _, m in ctx.shapes:GetChildren() do
			local name, data = m.Name, require(m)
			local both = name:match("^Burst") or name:match("^Lick") or name:match("^Chip") or name:match("^Ring") or name:match("^Crack")
				or name:match("^Stroke") or name:match("^Zig") or name:match("^Splat") or name:match("^Flecks") or name:match("^Wind")
			local d = (name:match("^D") and not name:match("^DW")) or name:match("^Cross") or name:match("^Needle") or name == "GuardD"
			if both then
				shapes[name .. "S"], shapes[name .. "D"] = build(data, INK.S), build(data, INK.D)
				if name:match("^Chip") then shapes[name .. "S"].chip, shapes[name .. "D"].chip = true, true end
			else
				shapes[name] = build(data, if d then INK.D else INK.S)
			end
			task.wait()
		end
		X.ready = true
		print(string.format("Seer fighter: effects ready in %.1f s", os.clock() - began))
	end)

	-- placing -------------------------------------------------------------------
	local function put(o, cf, scale)
		if typeof(scale) == "number" then scale = V3(scale, scale, scale) end
		if o.shape.chip and (cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 5 then scale *= 0.01 end -- never a chip in the lens
		o.part.Size = o.shape.size * scale:Max(V3(0.001, 0.001, 0.001))
		o.part.CFrame = cf * CF(o.shape.center * scale)
	end
	local function make(name, tint)
		local shape = shapes[name]
		if not shape then return nil end
		local p = shape.part:Clone()
		if tint then p.Color = tint end
		if name:sub(1, 4) == "Rock" then p.Material, p.CastShadow = Enum.Material.Slate, true end
		p.Parent = holder
		return { part = p, shape = shape }
	end
	-- one drawing, moved by fn(t) -> cframe, scale. Gone in one frame, never faded
	local function show(name, delay, dur, fn, tint)
		at(delay, function()
			local o = make(name, tint)
			if not o then return end
			put(o, fn(0))
			anim(0, dur, function(t)
				if t >= 1 then o.part:Destroy() else put(o, fn(t)) end
			end)
		end)
	end
	local function out(t) return 1 - (1 - t) ^ 3 end
	local function facing(pos, roll) return CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, roll or 0) end
	local function toward(pos, dir) -- faces the camera, its x axis along dir as seen on screen
		local f = facing(pos)
		local d = f:VectorToObjectSpace(dir)
		return f * CFrame.Angles(0, 0, math.atan2(d.Y, d.X))
	end
	-- a drawing near the camera shrinks, so no stroke ever bars the whole screen
	local function fit(pos, len) return math.min(len, (workspace.CurrentCamera.CFrame.Position - pos).Magnitude * 0.85) end
	local function ground(pos)
		local hit = workspace:Raycast(pos + V3(0, 3, 0), V3(0, -14, 0), ray)
		if not hit then return nil end
		return hit.Position, hit.Instance.Color, hit.Normal
	end
	X.ground = ground
	local function flash(pos, color, power, range, dur)
		local a = Instance.new("Attachment")
		a.WorldPosition, a.Parent = pos, workspace.Terrain
		a.WorldPosition = pos
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Shadows, l.Brightness, l.Parent = color, range, true, power, a
		anim(0, dur, function(t) l.Brightness = power * (1 - t) ^ 2 if t >= 1 then a:Destroy() end end)
	end

	-- pieces --------------------------------------------------------------------
	function X.puffs(pos, tint, count, size, dir, lift) -- inked clouds in the ground's own colour: four drawings each
		tint = tint:Lerp(Color3.new(1, 1, 1), 0.12):Lerp(Color3.new(), 0.25 * dark)
		for i = 1, count do
			local a = i / count * 2 * math.pi + rng:NextNumber(-0.4, 0.4)
			local go = (dir or Vector3.zero) + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0.5, 1.1)
			local s, roll, wait, step = size * rng:NextNumber(0.55, 1.15), rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 0.03), rng:NextNumber(0.055, 0.085)
			for k = 0, 3 do
				show("Puff" .. k, wait + k * step, step, function(t)
					local g = out((k + t) / 4)
					return facing(pos + go * size * 1.5 * g + V3(0, s * 0.3 + (lift or 0.5) * g, 0), roll), s * (0.65 + 0.6 * g)
				end, tint)
			end
		end
	end
	function X.chips(pos, dir, count, power, key) -- splinters of black glass, tumbling
		for _ = 1, count do
			local d = (dir + rng:NextUnitVector() * 0.8).Unit
			local size, speed, spin, life = rng:NextNumber(0.35, 1.1) * (0.6 + power * 0.5), rng:NextNumber(14, 40) * power, rng:NextUnitVector() * 16, rng:NextNumber(0.3, 0.62)
			show(`Chip{rng:NextInteger(0, 3)}{key}`, 0, life, function(t)
				local s = t * life
				return CF(pos + d * speed * s * (1 - 0.35 * t) + V3(0, 4 * s - 36 * s * s, 0)) * CFrame.lookAlong(Vector3.zero, d) * CFrame.Angles(spin.X * s, spin.Y * s, spin.Z * s), size * (1 - t ^ 3)
			end)
		end
	end
	function X.ring(cf, r0, r1, dur, key, delay) -- torn, and a new drawing three times on its way out. cf's up is its axis
		for k = 0, 2 do
			local turn = rng:NextNumber(0, 6)
			show(`Ring{k}{key}`, (delay or 0) + k * dur / 3, dur / 3, function(t)
				local g = out((k + t) / 3)
				local r = r0 + (r1 - r0) * g
				return cf * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0, turn), V3(r, r, 1)
			end)
		end
	end
	function X.licks(pos, count, spread, high, key, delay, dir) -- energy climbing off a wound
		for _ = 1, count do
			local p = pos + V3(rng:NextNumber(-1, 1) * spread, 0, rng:NextNumber(-1, 1) * spread)
			local h, life, wait, tilt = high * rng:NextNumber(0.5, 1.2), rng:NextNumber(0.22, 0.42), (delay or 0) + rng:NextNumber(0, 0.28), rng:NextNumber(-0.25, 0.25)
			local name = `Lick{rng:NextInteger(0, 2)}{key}`
			show(name, wait, life, function(t)
				local base = p + (dir or V3(0, 1, 0)) * h * 0.9 * t
				local f = if dir then toward(base, dir) * CFrame.Angles(0, 0, -math.pi / 2) else facing(base, tilt)
				return f, V3(h * 0.8 * (1 - t) ^ 0.7, h * (0.35 + 0.75 * out(t)), 1)
			end)
		end
	end
	function X.line(kind, pos, dir, len, fat, delay, dur, still) len = fit(pos, len) -- one straight cut
		local cam = workspace.CurrentCamera
		show("Needle" .. kind, delay, dur, function(t)
			local s = if still then 1 else math.min(1, 0.55 + t * 3)
			local x = dir.Unit
			local z = (cam.CFrame.Position - pos)
			z = (z - x * z:Dot(x)).Unit
			return CFrame.fromMatrix(pos, x, z:Cross(x), z), V3(len * s, len * fat * (1 - t ^ 4 * 0.8), 1)
		end)
	end
	function X.star(pos, size, key, steps) size = fit(pos, size) -- a freeze-frame star: new drawing each step, full size at once
		local name, roll = if key == "S" then "MoonStar" else "Cross", if key == "S" then 0 else rng:NextNumber(-0.5, 0.5)
		steps = steps or 3
		for k = 0, steps - 1 do
			show(name .. k % 3, k * 0.034, 0.034, function() return facing(pos, roll + k * 0.06) * CF(0, 0, 1.5), size * (1 - k / steps * 0.45) end)
		end
	end
	function X.burst(pos, dir, size, key)
		local first = rng:NextInteger(0, 2)
		for k = 0, 2 do
			show(`Burst{(first + k) % 3}{key}`, k * 0.034, 0.034, function() return toward(pos, dir) * CF(0, 0, 0.6), size * (0.8 + k * 0.17) end)
		end
	end

	-- the second wave: what the air, the floor and the ink do after the blade -------------------------
	function X.flecks(pos, size, key, delay, dir) -- a cloud of tiny sharp bits, bursting open and getting finer
		local spin, first = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), CF(pos)
		for k = 0, 2 do
			show(`Flecks{k}{key}`, (delay or 0) + ({ 0, 0.05, 0.13 })[k + 1], ({ 0.05, 0.08, 0.2 })[k + 1], function(t)
				local g = out((({ 0, 0.15, 0.4 })[k + 1] + t * ({ 0.15, 0.25, 0.6 })[k + 1]))
				return first * CF((dir or Vector3.zero) * g * size * 0.6 - V3(0, g * g * 1.1, 0)) * spin * CFrame.Angles(0, g * 0.7, 0), size * (0.25 + 0.75 * g)
			end)
		end
	end
	function X.motes(pos, count, spread, key, rise, dir) -- embers that stay behind, drifting on a slow swirl
		for i = 1, count do
			local p, seed, life = pos + rng:NextUnitVector() * spread * rng:NextNumber(0.2, 1), rng:NextNumber(0, 99), rng:NextNumber(0.5, 1.3)
			local s, go = rng:NextNumber(0.07, 0.24), (dir or Vector3.zero) * rng:NextNumber(0.4, 1.6)
			show(`Chip{i % 4}{key}`, rng:NextNumber(0, 0.1), life, function(t)
				local q = V3(math.noise(seed, t * 2.2), math.noise(t * 2.2, seed) * 0.6, math.noise(seed, 7, t * 2.2)) * 3.4 * t
				return CF(p + q + go * out(t) + V3(0, (rise or 1.6) * t, 0)) * CFrame.Angles(seed + t * 9, seed * 2 + t * 7, 0), s * (if t > 0.7 then (1 - t) / 0.3 else 1) * (0.75 + 0.25 * math.sin(t * 40 + seed))
			end)
		end
	end
	function X.wind(pos, dir, len, key, delay, count) -- gusts dragged along behind a fast thing
		for i = 1, count or 2 do
			local p, l, w = pos + rng:NextUnitVector() * 1.7, len * rng:NextNumber(0.6, 1.2), (delay or 0) + i * 0.028
			show(`Wind{i % 2}{key}`, w, 0.17, function(t)
				return toward(p + dir.Unit * l * 0.45 * out(t), dir), V3(l * (0.35 + 0.65 * out(t)), l * (if i % 2 == 0 then 1 else -1) * (1 - t ^ 3), 1)
			end)
		end
	end
	function X.stroke(kind, pos, dir, len, fat, key, delay, dur) len = fit(pos, len) -- a loose swipe of the brush, its own drawing, twice redrawn
		local flip = if rng:NextNumber() > 0.5 then 1 else -1
		for k = 0, 1 do
			show(`Stroke{(kind + k * 2) % 4}{key}`, delay + k * dur * 0.6, dur * (if k == 0 then 0.6 else 0.4), function(t)
				return toward(pos + dir * 0.6 * (k + t), dir) * CF(0, 0, 0.3), V3(len * (if k == 0 then 0.75 + 0.25 * out(t) else 1.08), fat * len * flip * (if k == 0 then 1 else 0.6), 1)
			end)
		end
	end
	function X.zig(pos, dir, len, key, delay, dur) len = fit(pos, len) show(`Zig{rng:NextInteger(0, 2)}{key}`, delay, dur, function(t) return toward(pos, dir) * CF(0, 0, 0.5), V3(len, len * 1.1 * (1 - t * 0.7), 1) end) end
	function X.splat(pos, size, key, delay) size = fit(pos, size) local roll = rng:NextNumber(0, 6) show(`Splat{rng:NextInteger(0, 2)}{key}`, delay, 0.07, function(t) return facing(pos, roll) * CF(0, 0, -1), size * (0.8 + 0.3 * out(t)) end) end
	function X.after(pos, dir, look, power, key) -- everything a hit sets off besides the hit
		local side = look:Cross(V3(0, 1, 0))
		local n = rng:NextInteger(0, 3)
		X.splat(pos + look * 0.8, 7 * power, key, 0.03)
		X.stroke(n, pos + look, (dir.Unit + V3(0, 1.1, 0) + side * rng:NextNumber(-0.6, 0.6)).Unit, 8 * power, 1.1, key, 0.045, 0.1)
		X.stroke(n + 1, pos + look * 1.4 - V3(0, 0.8, 0), (-dir.Unit + V3(0, rng:NextNumber(-0.7, 0.2), 0)).Unit, 6.5 * power, 0.9, key, 0.1, 0.1)
		X.zig(pos, (side * rng:NextNumber(-1, 1) + V3(0, 1, 0)).Unit, 6.5 * power, key, 0.075, 0.05)
		X.flecks(pos, 5.5 * power, key, 0, look)
		X.flecks(pos, 8 * power, key, 0.09, dir.Unit)
		X.motes(pos, math.floor(11 * power), 1.6, key, 1.4, look * 1.5 + dir.Unit)
		X.wind(pos, look, 7 * power, key, 0.05, 2)
	end
	function X.gust(root, tip, look, key, heavy) -- what a swing drags along even when it hits nothing
		local g, tint = ground(tip)
		if g and tip.Y - g.Y < 2.6 then
			X.puffs(g, tint, if heavy then 4 else 2, if heavy then 1.5 else 0.8, look * 0.7)
			show(`Zig{rng:NextInteger(0, 2)}{key}`, 0, 0.75, function(t) -- a scuff scratched into the floor
				return CFrame.lookAlong(g + V3(0, 0.05, 0), look:Cross(V3(0, 1, 0))) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(-math.pi / 2, 0, 0), V3(if heavy then 6 else 3, (if heavy then 2.4 else 1.1) * (1 - t * t), 1)
			end)
		end
		X.wind(root.Position + look * 1.5, tip - root.Position, if heavy then 8 else 4.5, key, 0.02, if heavy then 3 else 1)
		X.motes(tip, if heavy then 9 else 4, 1.3, key, 0.7, (tip - root.Position) * 0.4)
	end

	-- the cut itself: four drawings swept along the real path of the blade ------------------
	function X.cut(name, root, scale, lead, quick)
		local live = root.CFrame
		local function place(t0) return function() return live end end
		show(name .. "_0", lead * 0.45, lead * 0.55, function(t) live = root.CFrame return live, scale * (0.97 + 0.03 * t) end)
		local a = lead
		local b = if quick then 0.034 else 0.05
		show(name .. "_1", a, b, function() live = root.CFrame return live, scale end)
		show(name .. "_2", a + b, b + 0.012, function(t) return live, scale * (1.02 + 0.05 * t) end)
		if not quick then -- echoes: the same wind cuts again, thinner and off its line
			for i, tilt in { 0.24, -0.3 } do
				show(name .. "_2", a + b + 0.03 + i * 0.045, 0.034, function(t) return live * CFrame.Angles(tilt * 0.6, tilt * 1.4, tilt), scale * (1.1 + i * 0.16) end)
			end
		end
		show(name .. "_3", a + b * 2 + 0.012, b + 0.035, function(t) return live * CF(0, 0.3 * t, 0), scale * (1.08 + 0.12 * t) end)
	end
	function X.piece(name, cf, scale, delay, dur, grow) show(name, delay, dur, function(t) return cf, scale * (1 + (grow or 0) * t) end) end

	function X.hit(pos, dir, look, power, key, wound)
		flash(pos - look * 1.5, INK[key][2]:Lerp(Color3.new(1, 1, 1), 0.25), 1.6 * power, 9, 0.13)
		if key == "S" then
			if power < 1.5 then X.star(pos, 7.5 * power, "S") end
			X.burst(pos + look, dir, 5.5 * power, "S")
			X.chips(pos, dir.Unit + look * 0.5, math.floor(9 * power), 1, "S")
			wound(1, dir, 0.6)
		else -- a hairline now, the wound a moment later
			X.star(pos, 5 * power, "D", 2)
			X.line(3, pos, dir, 9, 1.6, 0, 0.09)
			X.line(4, pos - look * 0.2, dir, 5.5, 1.5, 0.075, 0.07)
			at(0.075, function() X.chips(pos, dir.Unit * 0.7 + look * 0.4, 5, 0.8, "D") wound(4, dir, 0.45) end)
		end
	end

	-- scythe: the leap goes dark in front of a moon, the slam breaks it ---------------------------
	function X.moonrise(root, character, dur, scale)
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = INK.S[0], INK.S[2], 1, 1
		h.Adornee, h.Parent = character, holder
		anim(0, dur, function(t)
			h.FillTransparency = if t > 0.35 then 0.04 else 1
			h.OutlineTransparency = if t > 0.35 then 0.2 else 1
			if t >= 1 then h:Destroy() end
		end)
		show("Moon", dur * 0.35, dur * 0.65, function(t)
			local cam = workspace.CurrentCamera.CFrame
			local pos = root.Position + (root.Position - cam.Position).Unit * 9 + V3(0, 1.4, 0)
			local g = ground(root.Position)
			if g then pos = V3(pos.X, math.max(pos.Y, g.Y + 6.9 * scale), pos.Z) end
			return facing(pos, -0.25 + t * 0.2), 13.5 * scale * (if t < 0.18 then 0.7 + 0.3 * out(t / 0.18) else 1 + 0.04 * t)
		end)
	end
	function X.slam(pos, look, floor, scale)
		local flat = CFrame.lookAlong(pos, V3(look.X, 0, look.Z).Unit)
		local tint = floor or rgb(150, 146, 166)
		flash(pos + V3(0, 2, 0), INK.S[2]:Lerp(Color3.new(1, 1, 1), 0.15), 3.2, 17, 0.45)
		X.star(pos + flat.LookVector * 1.5 + V3(0, 2.6, 0), 9.5, "S", 3)
		X.burst(pos + flat.LookVector * 1.5 + V3(0, 1, 0), V3(0, 1, 0), 12, "S")
		for i, a in { 0, -0.62, 0.62, -1.25, 1.25 } do -- the ground opens, then closes again
			local len = if i == 1 then 15 elseif i < 4 then 10.5 else 7
			show(`Crack{i % 2}S`, 0, 4.2, function(t)
				local open = math.min(1, t * 60) * (if t > 0.72 then 1 - ((t - 0.72) / 0.28) ^ 2 else 1)
				return flat * CFrame.Angles(0, a, 0) * CF(0, 0.05 + i * 0.012, 0.8), V3(len * open * 0.9, 1, len * (0.45 + 0.55 * out(math.min(1, t * 22))))
			end)
		end
		for i = 1, 13 do -- black tusks, standing in the shape of a crescent moon
			local side = (i - 7) / 6
			local a, r = side * 1.75, 6.4 - math.abs(side) * 1.6
			local h = (5.6 - math.abs(side) * 3.4) * rng:NextNumber(0.75, 1.15)
			local cf = flat * CF(0, 0, -3) * CFrame.Angles(0, -a, 0) * CF(0, -0.25, -r + 1.5) * CFrame.Angles(rad(rng:NextNumber(-4, 14)), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.14, 0.14))
			show("Horn" .. i % 4, 0.012 + math.abs(side) * 0.07, 0.95 - math.abs(side) * 0.2, function(t)
				local up = if t < 0.09 then out(t / 0.09) * 1.08 elseif t < 0.14 then 1.08 - 0.08 * (t - 0.09) / 0.05 elseif t > 0.68 then 1 - ((t - 0.68) / 0.32) ^ 2 else 1
				return cf, V3(h * (0.75 + 0.25 * up), math.max(h * up, 0.01), h)
			end)
		end
		for i = 1, 14 do -- slabs of the floor itself, thrown up and settling back
			local a, r = i / 14 * 6.28 + rng:NextNumber(-0.2, 0.2), rng:NextNumber(2.4, 5.6)
			local home = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
			local s, fly, spin = rng:NextNumber(0.5, 1.5), rng:NextNumber(1.2, 3.4), rng:NextUnitVector() * rng:NextNumber(2, 5)
			show("Rock" .. i % 3, 0, rng:NextNumber(0.6, 0.85), function(t)
				local y = fly * 4 * t * (1 - t)
				return CF(home + (home - pos).Unit * 2.6 * t + V3(0, y - 0.3 * t, 0)) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t), s * (if t > 0.8 then (1 - t) / 0.2 else 1)
			end, tint)
		end
		X.ring(CF(pos + V3(0, 0.2, 0)), 2, 15, 0.3, "S")
		X.ring(CF(pos + V3(0, 0.35, 0)) * CFrame.Angles(0.12, 0, 0.1), 1, 9, 0.42, "S", 0.05)
		X.puffs(pos, tint, 9, 2.6, nil, 1.2)
		X.chips(pos + V3(0, 1, 0), V3(0, 1.1, 0), 26, 1.25, "S")
		for i = 1, 7 do -- strokes thrown up out of the wound, one after another
			local a = (i - 4) * 0.42
			X.stroke(i, pos + V3(0, 2, 0) + flat.RightVector * a * 3, (V3(0, 1, 0) + flat.RightVector * a * 1.1 + flat.LookVector * 0.4).Unit, rng:NextNumber(8, 14), rng:NextNumber(0.7, 1.2), "S", 0.02 + i * 0.022, 0.11)
		end
		for i = 1, 4 do X.zig(pos + V3(0, rng:NextNumber(1, 4), 0), flat.RightVector * rng:NextNumber(-1, 1) + V3(0, rng:NextNumber(0.3, 1), 0), rng:NextNumber(8, 15), "S", 0.03 + i * 0.03, 0.05) end
		X.splat(pos + V3(0, 1.5, 0), 17, "S", 0.02)
		for i = 0, 2 do X.flecks(pos + V3(0, 1, 0), 9 + i * 5, "S", i * 0.06, V3(0, 0.6, 0)) end
		X.motes(pos + V3(0, 1, 0), 46, 5, "S", 5)
		for i = 1, 6 do X.wind(pos, CFrame.Angles(0, i * 1.05, 0).LookVector + V3(0, 0.15, 0), 13, "S", 0.02 * i, 1) end
		X.licks(pos + flat.LookVector * 3, 14, 4, 3.4, "S", 0.1)
	end

	-- daggers: nothing, then every cut at once ----------------------------------------------------
	function X.bloom(center, power, root) -- every cut opens at once: the air behind the fighter breaks like a pane of glass
		flash(center, INK.D[2]:Lerp(Color3.new(1, 1, 1), 0.25), 2.6, 15, 0.22)
		local cam = workspace.CurrentCamera.CFrame
		local flat = (cam.LookVector * V3(1, 0, 1)).Unit
		local back = root.Position + flat * 5 + V3(0, 3.4, 0) -- behind the fighter, so they stand in front of it
		local roll = rng:NextNumber(-0.12, 0.12)
		for k, d in { 0.05, 0.085, 0.13 } do
			show(`DPane{k - 1}`, ({ 0, 0.05, 0.135 })[k], d, function(t)
				return facing(back, roll), 21 * power * (({ 0.86, 0.96, 1.04 })[k] + 0.09 * out(t))
			end)
		end
		for i = 0, 5 do -- a few long cuts run on past the pane, one after another
			local a = (i % 2 * 2 - 1) * (0.2 + i * 0.13)
			X.line(i % 3, back + flat + V3(0, rng:NextNumber(-1.5, 1.5), 0), cam.RightVector * math.cos(a) + cam.UpVector * math.sin(a), rng:NextNumber(20, 30) * power, 1, 0.03 + i * 0.022, 0.06)
		end
		at(0.13, function() -- then it falls
			for i = -2, 2 do X.chips(back + cam.RightVector * i * 2.6, V3(0, 0.25, 0) + cam.RightVector * i * 0.3, 7, 1, "D") end
			for i = 0, 2 do X.flecks(back, (9 + i * 5) * power, "D", i * 0.05, V3(0, -0.2, 0)) end
			X.motes(back, 36, 5.5, "D", -1.4)
		end)
		X.stroke(1, center, V3(0, 1, 0) + cam.RightVector * 0.5, 9 * power, 0.9, "D", 0.02, 0.1)
		X.stroke(2, center, V3(0, 1, 0) - cam.RightVector * 0.6, 8 * power, 0.9, "D", 0.05, 0.1)
		X.chips(center, V3(0, 0.6, 0), 12, 1, "D")
	end
	function X.scratch(from, to) -- two thin wounds left in the floor under the drill
		for s = -1, 1, 2 do
			local d = to - from
			if d.Magnitude < 1 then return end
			local side = d.Unit:Cross(V3(0, 1, 0)) * 0.7 * s
			show(`Crack{(s + 1) / 2}D`, 0, 2.4, function(t)
				return CFrame.lookAlong(from + side + V3(0, 0.06, 0), d.Unit), V3(5 * (if t > 0.6 then 1 - ((t - 0.6) / 0.4) ^ 2 else 1), 1, d.Magnitude)
			end)
		end
	end

	-- held guard ------------------------------------------------------------------------------------
	local guard
	function X.guard(on, root, key, scale, now)
		if on and not guard then
			local o = make("Guard" .. key)
			if o then guard = { o = o, key = key, born = now } end
		elseif not on and guard then
			X.chips(guard.o.part.Position, root.CFrame.LookVector * 0.2, 6, 0.55, guard.key)
			guard.o.part:Destroy()
			guard = nil
		end
		if guard then
			local t = math.min((now - guard.born) / 0.09, 1)
			local beat = 1 + 0.02 * math.sin(now * 9)
			local cf = root.CFrame * CF(0, 0.3, -2.7) * CFrame.Angles(0, 0, if key == "S" then 0.25 * math.sin(now * 1.7) - (1 - out(t)) * 1.6 else (1 - out(t)) * 0.8)
			put(guard.o, cf, (if key == "S" then 3.3 else 3.4) * scale * beat * (0.45 + 0.55 * out(t)))
		end
	end

	-- light of the whole world: goes down for a held breath, always comes back by itself ------------------
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name, grade.Parent = "SeerFighterGrade", Lighting
	local glows = {} -- a wide glow fogs hard ink edges (only seen at high graphics quality), so it is kept thin
	for _, g in Lighting:GetDescendants() do
		if g:IsA("BloomEffect") then glows[g] = { g.Intensity, g.Size } g.Intensity, g.Size = math.min(g.Intensity, 0.2), math.min(g.Size, 10) end
	end
	local base = { b = Lighting.Brightness, a = Lighting.Ambient, o = Lighting.OutdoorAmbient, e = Lighting.ExposureCompensation }
	local want, untilT, tint, frames = 0, 0, INK.S[2], {}
	function X.hush(amount, seconds, key) want, untilT, tint = amount, os.clock() + seconds, INK[key][2] end
	function X.flip() frames = { "flip", "white" } end -- one frame of opposite colours, one bleached
	function X.light(dt)
		if dark == 0 then base.b, base.a, base.o = Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient end -- the place may change its own light between effects
		if os.clock() > untilT then want = 0 end
		dark += (want - dark) * math.min(1, dt * (if want > dark then 26 else 7))
		if dark < 0.004 and want == 0 then dark = 0 end
		Lighting.Brightness = base.b * (1 - 0.93 * dark)
		Lighting.Ambient = base.a:Lerp(tint:Lerp(Color3.new(), 0.86), dark)
		Lighting.OutdoorAmbient = base.o:Lerp(tint:Lerp(Color3.new(), 0.86), dark)
		local f = table.remove(frames, 1)
		if f == "flip" then grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = -2, 0, 0, Color3.new(1, 1, 1)
		elseif f == "white" then grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0.7, -1, 0.08, Color3.new(1, 1, 1)
		else grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0.22 * dark, -0.35 * dark, -0.1 * dark, Color3.new(1, 1, 1):Lerp(tint:Lerp(Color3.new(1, 1, 1), 0.35), dark * 0.8) end
	end
	function X.restore()
		Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = base.b, base.a, base.o
		for g, was in glows do g.Intensity, g.Size = was[1], was[2] end
		if guard then guard.o.part:Destroy() guard = nil end
	end
	return X
end
