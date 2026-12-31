-- The sound of a place, driven by the place: where the shore is, how high you stand, what the sea is doing right now.
--   local air = require(Ambience).start({ ground = place, sea = sea, sounds = { surf = id, wave = id, crash = id, wind = id, stream = id, fall = id, lap = id, birds = id },
--                                         bodies = inland.bodies, roosts = { Vector3, .. } })      air.look()   air.stop()
-- surf   a bed that sits on the nearest shore on every side of you, louder as you come near and when the sea is up
-- wave   one roll-in for each wave that reaches that shore in the picture, never on a timer
-- crash  the same moment, where the shore is a cliff and the wave is big
-- wind   grows with height and with open sky; with `wind` (from Wind.luau) you hear each gust as it bends the grass       birds   now and then, over the cliffs, by day
-- leaves   in the crown nearest to you, swelling with the same gust that shakes it (needs `wind`)
-- stream   from the closest bend, faster and brighter where the water runs quicker      fall   from the foot of each waterfall: a small step chatters, a big one roars
-- lap    a lake or pond barely speaks: small waves at the nearest bank
-- Under water everything goes dull. All of it sits in one SoundGroup, so one slider in the settings can turn it down.
local Run, SoundService, Lighting = game:GetService("RunService"), game:GetService("SoundService"), game:GetService("Lighting")

return { start = function(o)
	local ids, depth, sea = o.sounds, nil, o.sea
	local folder = Instance.new("Folder")
	folder.Name = "SeerAmbience"
	folder.Parent = workspace
	local group = Instance.new("SoundGroup")
	group.Name, group.Volume = "Ambience", o.volume or 0.8
	local dull = Instance.new("EqualizerSoundEffect")
	dull.HighGain, dull.MidGain, dull.LowGain, dull.Enabled = -40, -16, 2, false
	dull.Parent = group
	group.Parent = SoundService
	depth = if sea then sea.depth else function() return -1e3 end

	local function voice(id, near, far, at)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.one
		p.Position = at or Vector3.zero
		p.Parent = folder
		local s = Instance.new("Sound")
		s.SoundId, s.SoundGroup, s.Volume = `rbxassetid://{id}`, group, 0
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, near, far
		s.Parent = p
		return s, p
	end
	local function flat(id)
		local s = Instance.new("Sound")
		s.SoundId, s.SoundGroup, s.Volume, s.Looped = `rbxassetid://{id}`, group, 0, true
		s.Parent = folder
		s:Play()
		return s
	end

	-- four shore spots, one for each side; each has its own bed and its own waves
	local shores = {}
	for i = 1, 4 do
		local bed, part = voice(ids.surf, 34, 520)
		bed.Looped, bed.PlaybackSpeed = true, 0.94 + i * 0.035
		bed:Play()
		task.delay(0, function() bed.TimePosition = i * 11 end) -- the same recording, but never in step with itself
		local rolls = {}
		for k = 1, 2 do local s = Instance.new("Sound") s.SoundId, s.SoundGroup, s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = `rbxassetid://{ids.wave}`, group, Enum.RollOffMode.InverseTapered, 26, 420 s.Parent = part rolls[k] = s end
		local crash
		if ids.crash then crash = Instance.new("Sound") crash.SoundId, crash.SoundGroup, crash.RollOffMode, crash.RollOffMinDistance, crash.RollOffMaxDistance = `rbxassetid://{ids.crash}`, group, Enum.RollOffMode.InverseTapered, 40, 700 crash.Parent = part end
		shores[i] = { bed = bed, part = part, rolls = rolls, crash = crash, turn = i * math.pi / 2, last = 0, rising = false, quiet = 0, waves = 0 }
	end
	local wind = ids.wind and flat(ids.wind)
	local rustle = if ids.leaves and o.wind then voice(ids.leaves, 16, 150) else nil
	if rustle then rustle.Looped = true rustle:Play() end
	local streams, falls, laps = {}, {}, {}
	for i, b in o.bodies or {} do
		if b.kind == "river" then
			if ids.stream then local s, p = voice(ids.stream, 13, 170) s.Looped = true s:Play() table.insert(streams, { s, p, b }) end
			for k, f in b.falls do
				if not ids.fall then break end
				local s = voice(ids.fall, 12 + f.drop, 110 + f.drop * 9, f.foot)
				s.Looped, s.PlaybackSpeed = true, math.clamp(1.32 - f.drop / 70, 0.78, 1.3) + k * 0.013
				s:Play()
				task.delay(0, function() s.TimePosition = k * 9 end)
				table.insert(falls, { s, math.clamp(0.14 + f.drop / 75, 0.16, 0.62) })
			end
		elseif ids.lap then
			local s, p = voice(ids.lap, 8, 90)
			s.Looped, s.PlaybackSpeed = true, if b.kind == "pond" then 1.08 else 0.92
			s:Play()
			table.insert(laps, { s, p, b })
		end
	end
	local birds = ids.birds and o.roosts and voice(ids.birds, 60, 900)

	local function ease(s, want, dt, slow) s.Volume += (want - s.Volume) * math.min(1, dt / (slow or 0.6)) end
	local function shore(s, eye) -- walk outward until the ground dips under the water, or rises out of it
		local first, best = depth(eye.X, eye.Z) > 0, nil
		for step = 6, 420, 10 do
			for _, swing in { 0, 0.35, -0.35 } do
				local x, z = eye.X + math.cos(s.turn + swing) * step, eye.Z + math.sin(s.turn + swing) * step
				if (depth(x, z) > 0) ~= first then best = Vector3.new(x, 1, z) break end
			end
			if best then break end
		end
		if not best then s.at = nil return end
		-- which way is out to sea, and is this a beach or a cliff
		local gx, gz = depth(best.X + 6, best.Z) - depth(best.X - 6, best.Z), depth(best.X, best.Z + 6) - depth(best.X, best.Z - 6)
		local out = Vector3.new(gx, 0, gz)
		s.steep = out.Magnitude / 12
		s.out = best + (if out.Magnitude > 0.01 then out.Unit * 34 else Vector3.zero)
		s.at = best
		if (s.part.Position - best).Magnitude > 60 then s.part.Position = best else s.part.Position = s.part.Position:Lerp(best, 0.3) end
	end

	local clock, nextBird, plays = 0, 6, { wave = 0, crash = 0, birds = 0 }
	local link = Run.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.1 then return end
		local step = clock
		clock = 0
		local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
		local rough = if sea then math.clamp(sea.settings.height / 7, 0.2, 2.2) else 0.5
		for i, s in if sea then shores else {} do
			if (now * 10 // 1 + i) % 4 == 0 then shore(s, eye) end
			if s.at then
				ease(s.bed, math.clamp(0.16 + 0.2 * rough, 0, 0.6), step)
				local h = sea.height(s.out.X, s.out.Z)
				if h > s.last then s.rising = true elseif s.rising and h > sea.settings.height * 0.12 and now > s.quiet then -- the crest has just passed this spot: here it breaks
					s.rising, s.quiet = false, now + 2.4
					s.waves += 1
					local power = math.clamp(h / 7, 0.15, 1.6)
					local roll = s.rolls[s.waves % 2 + 1]
					roll.PlaybackSpeed, roll.Volume, roll.TimePosition = 1.12 - power * 0.16 + math.random() * 0.08, math.clamp(0.22 + power * 0.4, 0, 0.8), 0
					roll:Play()
					plays.wave += 1
					if s.crash and s.steep > 1.1 and power > 0.55 then s.crash.Volume, s.crash.PlaybackSpeed = math.clamp(power * 0.38, 0, 0.7), 1.05 - power * 0.12 + math.random() * 0.1 s.crash:Play() plays.crash += 1 end
				else
					if h <= s.last then s.rising = false end
				end
				s.last = h
			else
				ease(s.bed, 0, step)
			end
		end
		if wind then
			local gust = if o.wind then o.wind.at(eye) else 0.65 + 0.55 * math.noise(now * 0.11, 3.7) + 0.25 * math.noise(now * 0.43, 9.1)
			local force = if o.wind then math.clamp(o.wind.look().speed / 11, 0, 3.5) else 0.7 + 0.3 * rough
			ease(wind, math.clamp((0.05 + eye.Y / 420) * gust * force, 0, 0.6), step, 1.4)
			wind.PlaybackSpeed = 0.86 + 0.18 * gust
		end
		if rustle then
			local at = o.wind.tree()
			if at then rustle.Parent.Position = rustle.Parent.Position:Lerp(at, if rustle.Volume < 0.01 then 1 else 0.25) end
			ease(rustle, if at then math.clamp(o.wind.strength(at) * 0.022, 0.03, 0.7) else 0, step, 1.2)
		end
		for _, r in streams do
			local best, far, quick = nil, 1e9, 5
			for k = 1, #r[3].rows - 1 do
				local a, b = r[3].rows[k].p, r[3].rows[k + 1].p
				local t = math.clamp((eye - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
				local p = a:Lerp(b, t)
				if (p - eye).Magnitude < far then best, far, quick = p, (p - eye).Magnitude, r[3].rows[k].speed end
			end
			r[2].Position = best
			ease(r[1], math.clamp(0.12 + quick * 0.02, 0.14, 0.4), step)
			r[1].PlaybackSpeed += (math.clamp(0.9 + quick * 0.012, 0.9, 1.15) - r[1].PlaybackSpeed) * 0.1
		end
		for _, f in falls do ease(f[1], f[2], step) end
		for _, l in laps do
			local x, z = eye.X - l[3].at.X, eye.Z - l[3].at.Z
			local far = math.sqrt(x * x + z * z) + 1e-3
			local d = l[3].rim(x, z)
			l[2].Position = l[3].at + Vector3.new(x / far, 0, z / far) * d
			ease(l[1], if l[3].kind == "pond" then 0.12 else 0.24, step)
		end
		nextBird -= step
		if birds and nextBird < 0 and Lighting.ClockTime > 5.5 and Lighting.ClockTime < 19 then
			nextBird = 14 + math.random() * 26
			birds.Parent.Position = o.roosts[math.random(#o.roosts)] + Vector3.new(math.random(-40, 40), 30, math.random(-40, 40))
			birds.TimePosition, birds.Volume, birds.PlaybackSpeed = math.random() * 20, 0.3, 0.95 + math.random() * 0.1
			birds:Play()
			plays.birds += 1
			task.delay(6 + math.random() * 5, function() for _ = 1, 20 do birds.Volume *= 0.8 task.wait(0.08) end birds:Stop() end)
		end
		local sunk = depth(eye.X, eye.Z) > 0 and eye.Y < sea.height(eye.X, eye.Z)
		for _, b in o.bodies or {} do if b.inside(eye) then sunk = eye.Y < b.height(eye.X, eye.Z) end end
		dull.Enabled = sunk
	end)
	return {
		look = function() local v = {} for i, s in shores do v[i] = string.format("%.2f %s", s.bed.Volume, if s.at then string.format("%d studs, steep %.1f", (s.at - workspace.CurrentCamera.CFrame.Position).Magnitude, s.steep) else "none") end return { shores = v, wind = wind and wind.Volume, leaves = rustle and rustle.Volume, stream = streams[1] and streams[1][1].Volume, falls = #falls, laps = #laps, plays = plays, dull = dull.Enabled } end,
		stop = function() link:Disconnect() folder:Destroy() group:Destroy() end,
	}
end }
