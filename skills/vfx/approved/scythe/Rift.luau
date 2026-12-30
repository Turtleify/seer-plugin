--!nocheck
-- RIFT: what every clip event looks like. The tools are in Rift_Kit (script.Kit).
-- The idea: a cut is not a trail. The blade opens the air, the other sky stands behind it, and a moment later time runs back and closes it.
-- Every hit has its own way of tearing: 1 one long gash | 2 two crossed rings | 3 a saw that bites through the floor | 4 the whole horizon opened | 5 nothing... then an X | 6 a gate torn upwards | 7 the world split in two
-- Charged: hairlines only, while he passes. When he turns the scythe, all of them open at once, the picture breaks like glass, and time puts it back.
return function(K, F)
	local V3, CF, ANG, V2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
	local rng, pi = K.rng, math.pi
	local sin, cos, abs, min, max, clamp = math.sin, math.cos, math.abs, math.min, math.max, math.clamp
	local UP, WHITE = V3(0, 1, 0), Color3.new(1, 1, 1)
	local function smooth(a, b, x) x = clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
	local M = { events = {} }
	local kit = require(script.Kit)(K, F, M)
	local C = kit.C
	M.kit = kit
	local E = M.events
	local hits = 0
	local pending, coil, blinkFrom, opened = {}, nil, nil, nil
	local impact = nil -- the line across the picture while time stands still, and what is left of it

	local function name() return (F.clip()) end
	local function no() return tonumber(name():match("_A(%d)")) or 0 end
	-- the blade's own path in the world, from t0 to t1 of the clip; reach 1 = at the tip, less = nearer to the hand
	local function world(which, t0, t1, reach, steps)
		local base, path = F.flat(), {}
		for _, s in F.sweep(which, t0, t1, steps or 40) do
			local at = s.hub:Lerp(s.tip, reach or 1)
			local out = s.tip - s.hub
			table.insert(path, { pos = base * at, out = base:VectorToWorldSpace(if out.Magnitude > 1e-3 then out.Unit else UP) })
		end
		return path
	end
	local function line(a, b, out, bend) -- a straight wound from a to b, a little bowed
		local path = {}
		for i = 0, 20 do local t = i / 20 table.insert(path, { pos = a:Lerp(b, t) + out * (bend or 0) * sin(t * pi), out = out }) end
		return path
	end
	local function middle(path) return path[#path // 2 + 1].pos end
	local function body() return F.body().Position end

	-- width, how long it stays open, what flies with it: hit by hit
	local STYLE = {
		[1] = { reach = 1.1, trench = 0.4, width = 1.5, hold = 0.34, sheets = { { "slashA", 3.2, 0.5, 0.9 }, { "ink", 1.1, -0.7, 0.7 } }, cue = "rift_cut1" },
		[2] = { reach = 1.25, trench = 0, width = 0.95, hold = 0.30, sheets = { { "slashB", 2.4, 0.4, 0.75 }, { "ink", 0.7, 0.9, 0.5 } }, cue = "rift_cut2" },
		[3] = { reach = 1.55, trench = 0.5, width = 0.8, hold = 0.22, sheets = { { "slashB", 3.4, 0.3, 0.6 }, { "slashA", 1.2, 1.1, 0.4 } }, cue = "rift_cut3" },
		[4] = { reach = 1.6, trench = 0.8, width = 1.35, hold = 0.5, sheets = { { "slashA", 3.4, 0.6, 0.85 } }, cue = "rift_cut4" },
		[5] = { reach = 1.2, trench = 0.5, width = 1.7, hold = 0.42, sheets = { { "slashA", 2.2, 0.6, 1 } }, cue = "rift_cut5" },
		[6] = { reach = 1.2, trench = 0, width = 1.9, hold = 0.62, sheets = { { "slashB", 3.6, 0.8, 0.9 }, { "ink", 1.2, 1.5, 0.6 } }, cue = "rift_cut6" },
		[7] = { reach = 1, trench = 0, width = 2.4, hold = 0.95, sheets = { { "slashA", 5.4, 1, 0.9 }, { "ink", 2, -1.6, 0.8 } }, cue = "rift_cut7" },
	}
	-- the light that comes after: every hit has its own
	local AFTER = {
		[1] = { licks = 1, threads = 2, motes = 5, size = 3.4 },
		[2] = { licks = 1, threads = 3, motes = 4, size = 2.4, back = true, late = 0.05 },
		[3] = { licks = 2, threads = 1, motes = 4, size = 2.6, drift = 2.4, late = 0.04 },
		[4] = { licks = 1, threads = 4, motes = 8, size = 4.6, drift = 3, late = 0.1 },
		[5] = { licks = 1, threads = 1, motes = 4, size = 2.8, back = true, late = 0.22 },
		[6] = { licks = 1, threads = 2, motes = 6, size = 4, drift = 0.6, late = 0.09 },
		[7] = { licks = 2, threads = 4, motes = 12, size = 6, drift = 3.4, late = 0.16 },
	}
	function E.cut(id, which, t0, t1, power)
		power = power or 1
		local n, dur = no(), t1 - t0
		local path = world(which, t0, t1, 0.94)
		if name() == "S_Release" then -- a hairline now; it opens when he says so
			-- the sweep is far wider than the scythe: the air is torn out to `wide`, bites shut behind him, and only a thread stays
			local full = F.power or 1
			local i = #pending + 1
			local wide = world(which, t0, t1, 1.3 + 0.45 * full + 0.1 * i)
			local hub, tilt = F.feet() + UP * 3, CFrame.fromAxisAngle(F.look(), math.rad(({ 17, -21, 13 })[(i - 1) % 3 + 1])) -- each lies aslant its own way, so they stand up and cross
			for _, p in wide do p.pos, p.out = hub + tilt * (p.pos - hub), tilt * p.out end
			local w = kit.wound { path = wide, width = 0.9 + 0.8 * full, reveal = dur, hold = math.huge, rest = 0.62 - 0.2 * full, jag = 0.7, rim = 1, quiet = true } -- torn wide, then it hangs there half open, waiting
			table.insert(pending, { path = wide, w = w })
			kit.trench(wide, 0.35 + 0.2 * full, dur, 1.6 + 0.4 * (3 - i))
			kit.slice(body(), 26, 1.5, 1)
			kit.sheet { path = wide, tex = "slashA", depth = 5 + 2.5 * full, over = 0.8, reveal = dur, len = 0.95, life = 0.1 }
			kit.sheet { path = wide, tex = "ink", depth = 1.8, over = -1.4, reveal = dur, len = 0.8, life = 0.13, lag = 0.016 }
			kit.sheet { path = path, tex = "slashB", depth = 2.4, over = 0.4, reveal = dur, len = 0.7, life = 0.08, lag = 0.03 }
			K.at(dur * 0.4, function() kit.swirl(F.feet() + UP * 0.6, 7 + 3 * full, 0.16) kit.floorCrack(F.feet(), 9 + 3 * i, 1.6) K.kick(F.look() * 0.5) end)
			kit.after(wide, dur, { licks = 1, threads = 2 + i % 2, motes = 6, size = 3.5 + 2 * full, back = i == 2, late = 0.08, drift = 2 })
			for q = 1, 6 do
				local p = wide[clamp(math.floor(#wide * q / 6.5), 1, #wide)]
				K.at(dur * q / 6.5, function()
					kit.sparks(p.pos, 5, 1.2, 46, p.out, 34)
					kit.wisps(p.pos, 1, 3.4, 1.5)
				end)
			end
			K.shake(0.8 + 0.5 * i * full) K.zoom(3 + 2 * i)
			kit.light(middle(path), 4, 34, dur + 0.2)
			K.cue("rift_thread", middle(path), F.power)
			K.cue("rift_sweep", middle(path), full)
			return
		end
		local s = STYLE[n] or STYLE[1]
		path = world(which, t0, t1, s.reach) -- the cut runs on past the edge that made it
		if s.trench > 0 then kit.trench(path, s.trench, dur, s.hold + 0.5) end
		kit.wound { path = path, width = s.width * (0.8 + 0.2 * power), reveal = dur, hold = s.hold, jag = 0.6 }
		for i, x in s.sheets do kit.sheet { path = path, tex = x[1], depth = x[2], over = x[3], len = x[4], reveal = dur, life = 0.07 + 0.03 * i, lag = (i - 1) * 0.016 } end
		kit.after(path, dur, AFTER[n] or AFTER[1])
		-- what the edge leaves behind it: mist and sparks thrown off along the path, a moment after it has gone by
		for i = 1, 4 do
			local p = path[clamp(math.floor(#path * i / 4.6), 1, #path)]
			K.at(dur * i / 4.6, function()
				kit.sparks(p.pos, 4, 0.9 * power, 34, p.out, 40)
				if i % 2 == 0 then kit.wisps(p.pos, 2, 2.6, 1) end
			end)
		end
		K.at(dur * 0.7, function() kit.dust(middle(path), 9, 0.22, 5) end)
		K.at(dur, function() kit.pull(path, 6 + math.floor(5 * power), 5 + 2 * power, s.hold * 0.7) end)
		kit.light(middle(path), 4 * power, 26, dur + 0.25)
		K.cue(s.cue, middle(path), power)
		K.shake(0.5 * power)
		K.dim(0.8, Color3.fromRGB(198, 200, 255), 0.7)
		if n == 1 or n == 4 then kit.shadow(0.26) end
		if n == 1 then kit.slice(body(), 10, 0.9, 0.7)
		elseif n == 3 then -- the saw goes through the floor: a groove that opens behind him
			local f = F.flat()
			K.at(dur * 0.5, function() kit.floorCrack(F.feet() + F.look() * 2, 9, 1.3) kit.sparks(F.feet() + UP * 0.3, 14, 1.4, 60, -f.LookVector + UP * 0.7, 26) end)
		elseif n == 4 then
			K.at(dur * 0.35, function() kit.slice(body(), 24, 1.1, 1) K.kick(F.look() * 0.6)
				local g, l = F.feet(), F.look() -- and the floor is ripped on, far ahead of him
				kit.trench(line(g + l * 3 + UP, g + l * 30 + UP, l:Cross(UP), 1.5), 0.9, 0.12, 0.8) end)
		elseif n == 6 then
			K.at(0.05, function() local f = F.flat() kit.glass { cf = CF(middle(path)) * f.Rotation, size = V2(12, 13), power = 9, out = 0.5, still = 0.22, back = 0.26, round = true } K.cue("rift_glass", middle(path), 0.7) end)
		elseif n == 7 then M.guillotine(path, dur, power) end
	end

	-- 7: the world split in two, from the sky to forty studs ahead ---------------------------------------------------------------------------
	function M.guillotine(path, dur, power)
		local f = F.flat()
		K.at(dur * 0.8, function()
			local foot = F.feet()
			local look, right = f.LookVector, f.RightVector
			local mid = foot + look * 9
			K.freeze = max(K.freeze, 0.12)
			K.flip(3)
			kit.star(foot + look * 6 + UP * 6, 12, 0.08, 0.18)
			kit.shadow(0.9)
			-- the gash along the floor, and the wall of sky that stands on it
			local wall = kit.wound { path = line(foot - look * 9 + UP * 0.25, foot + look * 42 + UP * 0.25, right, 0), width = 1.7, reveal = 0.09, hold = 1.05, face = 0, jag = 0.7 }
			kit.wound { path = line(foot + look * 5 + UP * 33, foot + look * 9 - UP * 0.5, right, 1.2), width = 3.4, reveal = 0.05, hold = 0.95, face = 1, jag = 0.65, rim = 1.4 }
			K.at(0.03, function()
				kit.glass { cf = CFrame.lookAlong(mid + UP * 11, look), size = V2(46, 28), power = 26, out = 0.62, still = 0.24, back = 0.34, ripple = 0.1 }
				for i = 1, 5 do kit.floorCrack(foot + look * (i * 7 - 3) + right * rng:NextNumber(-2, 2), 11 + 2 * i, 1.7) end
				kit.slice(foot + look * 6, 26, 1.15, 1.2)
				K.shake(4) K.kick(-UP * 1.2) K.zoom(9)
				K.wash(C.pale, 0.2, 0.05)
			end)
			for i = 0, 6, 2 do K.at(0.025 * i, function()
				local at = foot + look * (i * 6 + 5)
				K.show("blade", 0, 0.1, function(t) return CF(at + UP * 6) * ANG(0, 0, pi / 2 + rng:NextNumber(-0.25, 0.25)), 8 + 9 * t, 0, WHITE end)
				kit.sparks(at, 12, 2, 80, UP, 34)
				if i % 2 == 0 then kit.wisps(at + UP, 2, 5, 3, { 0.35, 0.8 }, 6) end
			end) end
			kit.flurry(foot + look * 9 + UP * 5, 6, 0.22, 1)
			K.at(0.22, function() kit.crown(foot + UP * 0.2, 15) end) -- a second wave, after the split has been seen
			kit.light(foot + look * 5 + UP * 7, 5, 44, 0.7)
			K.dim(1.1, Color3.fromRGB(178, 182, 255), 1.5)
			K.cue("rift_split", foot + look * 6, power)
			K.at(0.86, function() K.cue("rift_rewind", mid, 1) end)
			K.at(1.2, function() -- closed: one breath of light runs back up the seam
				kit.dust(mid + UP * 4, 40, 0.3, V3(10, 9, 30), { 1.2, 2.8 })
				kit.light(mid + UP * 3, 5, 40, 0.5)
				K.shake(0.8)
			end)
		end)
	end

	-- hits on a body --------------------------------------------------------------------------------------------------------------------------
	function E.hit(power)
		power = power or 1
		local n = no()
		hits = 0
		F.hit(power, { reach = ({ 10, 10, 9, 14, 13, 10, 15 })[n] or 12, stop = 0.035 + 0.03 * power })
	end
	function M.struck(d, point, power, away) -- one after another, as the blade reaches them
		hits += 1
		if name() ~= "S_Release" then local n = no() K.at((hits - 1) * 0.045, function() M.wounded(d, point, power, away, n) end) else kit.echo(0.5, C.violet, 0.4) end
	end
	function M.wounded(d, point, power, away, n)
		local at = function() return d.pos + UP * 2.9 end
		if n == 4 and hits <= 1 then kit.star(point, min(6.5, 2.5 + 3.5 * power), 0.07 + 0.015 * power) end
		kit.flurry(at, (2.6 + 1.4 * power) * rng:NextNumber(0.8, 1.2), 0.13 + 0.07 * power, power, (away + UP * rng:NextNumber(-0.1, 0.8)).Unit)
		kit.sparks(point, 10, 1.5, 60, away, 50)
		kit.split(d, 0.3 + 0.14 * power, if n % 2 == 0 then -1 else 1)
		K.at(0.05, function() kit.floorCrack(d.pos + UP, (4 + 4 * power) * rng:NextNumber(0.7, 1.4), 0.5 + 0.2 * power) end) -- on the floor under him, never hanging in the air
	end

	-- the rest of the body's story ---------------------------------------------------------------------------------------------------------------
	function E.step() local g = F.feet() kit.wisps(g + UP * 0.4, 1, 1.6, 0.5) K.cue("rift_step", g, 0.6) end
	function E.leap()
		if name() == "S_Run" then local g = F.feet() kit.wisps(g + UP * 0.4, 2, 2, 0.8) K.cue("rift_step", g, 0.8) return end
		local g = F.feet()
		kit.floorCrack(g, 7, 0.9)
		kit.wisps(g + UP * 0.5, 5, 3.2, 2)
		kit.sparks(g, 8, 1.2, 40, UP, 50)
		kit.echo(0.34)
		K.cue("rift_leap", g, 0.9)
	end
	function E.land(power)
		if type(power) ~= "number" then power = 0.7 end
		local g = F.feet()
		kit.floorCrack(g, 6 + 5 * power, 1)
		kit.swirl(function() return F.feet() + UP * 0.7 end, 3 + 2 * power, 0.16)
		kit.wisps(g + UP * 0.4, 6, 3 + power, 3)
		kit.dust(g + UP, 8, 0.2, 5)
		K.shake(power) K.kick(-UP * 0.4 * power)
		K.cue("rift_land", g, power)
	end
	function E.plant() -- the lower blade goes into the floor: light comes up out of the wound
		local at = F.tip("n")
		local g = K.ground(at, 5, 9) or F.feet()
		kit.floorCrack(g, 15, 1.4)
		for i = 0, 5 do K.at(i * 0.03, function() kit.stroke(if i % 2 == 0 then "arcC" else "inkB", g + UP * (0.6 + 0.9 * i), ANG(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5)), 1.6 + 0.7 * i, 0.06, 2) end) end -- it winds up round the blade
		for i = 1, 3 do
			local a, l = i / 3 * 2 * pi + rng:NextNumber(-0.3, 0.3), rng:NextNumber(3, 7)
			local lean = CF(g) * ANG(0, a, 0) * ANG(0, 0, pi / 2 - rng:NextNumber(0.12, 0.5))
			K.show("beam", rng:NextNumber(0, 0.05), rng:NextNumber(0.12, 0.26), function(t) return lean * CF(l * 0.9 * K.out(t), 0, 0), V3(l, l * (1 - t), l * (1 - t)), 0, WHITE end)
		end
		kit.swirl(g + UP * 0.8, 6, 0.26)
		kit.sparks(g, 18, 1.5, 60, UP, 45)
		kit.light(g + UP * 2, 7, 26, 0.4)
		K.shake(1.6) K.kick(-UP * 0.6)
		K.cue("rift_plant", g, 1)
	end
	function E.rip() local g = F.feet() kit.sparks(g + UP * 0.4, 12, 1.4, 55, F.look() + UP, 40) kit.wisps(g + UP, 4, 3, 2) K.cue("rift_rip", g, 1) end
	function E.blink() -- gone: the air he stood in is a pane with a hole in it
		blinkFrom = body()
		kit.echo(0.42, C.violet, 0.4)
		kit.glass { cf = CF(blinkFrom) * F.flat().Rotation, size = V2(7, 8.5), power = 8, out = 0.3, still = 0.05, back = 0.2, round = true, ripple = 0.03 }
		kit.flurry(blinkFrom, 3.4, 0.1, 0.8)
		F.hide("main", true) F.vanish(true)
		K.cue("rift_blink", blinkFrom, 1)
	end
	function E.unblink()
		F.hide("main", nil) F.vanish(false)
		local at = body()
		if blinkFrom and (at - blinkFrom).Magnitude > 3 then
			local way = (at - blinkFrom).Unit
			kit.wound { path = line(blinkFrom, at, way:Cross(UP).Unit, 0), width = 0.34, reveal = 0.04, hold = 0.14, jag = 0.4, quiet = true }
			kit.sparks(at, 10, 1.6, 50, way, 24)
		end
		blinkFrom = nil
		kit.shadow(0.35)
		kit.flurry(at, 3, 0.1, 0.8)
		K.cue("rift_unblink", at, 1)
	end
	function E.hang() -- nothing moves for a breath
		if no() ~= 6 then return end
		K.slow = 0.35
		K.at(0.07, function() K.slow = 1 end)
		kit.shadow(0.2)
		kit.echo(0.5, C.blue, 0.4)
		K.cue("rift_hang", body(), 1)
	end
	function E.dash()
		local b = body()
		if name() == "S_Release" then
			K.cue("rift_release", b, F.power)
			kit.shadow(0.22)
			F.grow(1.35) K.at(1.15, function() F.grow(1) end) -- the blades swell for the three sweeps
			if (F.power or 0) > 0.95 then -- seen from above his shoulder, where the blades lie broad side to the lens
				local cam, t, at = workspace.CurrentCamera.CFrame, 0, b
				local back = (cam.LookVector * V3(-1, 0, -1)).Unit
				K.film(function(dt)
					t += dt
					at = at:Lerp(body(), 1 - math.exp(-9 * dt))
					return cam:Lerp(CFrame.lookAt(at + back * 13.5 + UP * 10, at + UP * 1), K.ease(min(1, t / 0.28))), 66
				end)
			end
			kit.glass { cf = CF(b) * F.flat().Rotation, size = V2(10, 10), power = 12, out = 0.4, still = 0.05, back = 0.25, round = true, ripple = 0.03 }
			K.zoom(16)
			K.wash(C.pale, 0.4 * F.power, 0.16)
		elseif name() ~= "S_Dash" then K.cue("rift_dash", b, 0.9) K.zoom(6)
		else -- he does not run there, he steps through: a slit opens behind him, the way between is one long tear, and a second slit lets him out
			K.cue("rift_dash", b, 0.9) K.zoom(6)
			local function slit(at, w, hold)
				local r = F.flat().RightVector
				local lean = r * rng:NextNumber(-1.4, 1.4)
				kit.wound { path = line(at - UP * 2.8 - lean, at + UP * 4.2 + lean, r, 0.5), width = w, reveal = 0.045, hold = hold, face = 1, jag = 0.7, rim = 1.1, quiet = true }
				kit.flurry(at, 3.2, 0.12, 0.8)
			end
			slit(b, 1.5, 0.07)
			K.dim(0.45, Color3.fromRGB(206, 206, 255), 0.45)
			K.at(0.34, function()
				local now = body()
				slit(now - F.look() * 1.5, 1.1, 0.12)
				kit.wound { path = line(b - UP * 0.4, now - UP * 0.2, UP, 0.4), width = 0.55, reveal = 0.05, hold = 0.14, jag = 0.7, quiet = true }
				kit.dust(now, 8, 0.18, 4, { 0.4, 0.9 })
			end)
		end
		local g = F.feet()
		kit.floorCrack(g, 8, 0.8)
		for i = 0, 3 do K.at(i * 0.05, function() kit.echo(0.3 + 0.05 * i, if i % 2 == 0 then C.violet else C.blue, 0.55) kit.wisps(body(), 2, 2.6, 1.5) end) end
		kit.sparks(b, 14, 1.3, 75, -F.look(), 18)
	end
	function E.slide()
		if name() == "S_Release" then -- whatever the charge: the cuts never just hang there
			K.at(0.12, function() if name() == "S_Release" then K.slow = 1.55 end for _, x in pending do x.w.strain() end end) -- a short breath, and it is no rest: the cuts swell and leak
			for q = 1, 9 do K.at(0.1 + q * 0.09, function() for i, x in pending do if (i + q) % 2 == 0 then
				local p = x.path[rng:NextInteger(4, #x.path - 3)]
				kit.sparks(p.pos, 3, 0.8 + 0.1 * q, 24 + 5 * q, p.out, 50) kit.wisps(p.pos, 1, 1.6 + 0.2 * q, 0.8)
				if q > 4 then kit.stroke(if q % 2 == 0 then "arcC" else "inkB", p.pos, kit.any(), 1.5 + 0.35 * q, 0.05, 2) end
			end end K.shake(0.12 * q) end) end
		end
		if name() == "S_Release" and (F.power or 0) > 0.95 then -- full charge: the lens stands in front of him, and all he cut hangs behind his back
			local f, t, at = F.flat(), 0, body()
			opened = nil
			K.bars(true, 0.25)
			K.film(function(dt)
				if impact then dt *= 0.1 end -- a frozen picture is frozen
				t += dt
				at = at:Lerp(body(), 1 - math.exp(-8 * dt))
				local e = K.ease(min(1, t / 1.6))
				local far = if opened then K.out(min(1, (K.clock() - opened) / 0.35)) else 0 -- it steps back when the sky opens, so that all of it is in the picture
				local push = if opened then K.ease(clamp((K.clock() - opened - 0.35) / 1.2, 0, 1)) else 0 -- then it creeps in on him
				local eye = at + f.LookVector * (18 - 2.5 * e + 6 * far - 4.5 * push) + f.RightVector * (8 - 3 * e) + UP * (6.5 + 1.5 * e - 2.5 * far) -- from above the lips, so he stands clear inside what he cut
				return CFrame.lookAt(eye, at - f.LookVector * 9 + UP * (1.6 + 0.6 * e + 3.8 * far - 1.2 * push)), 62 + 10 * far
			end)
			K.at(2.5, function() K.film(nil, 0.6) K.bars(false, 0.4) end)
		end
		local g = F.feet() for i = 0, 6 do K.at(i * 0.05, function() local p = F.feet() kit.sparks(p + UP * 0.15, 3, 0.9, 28, F.look() * -1 + UP * 0.6, 24) if i % 2 == 0 then kit.wisps(p + UP * 0.3, 1, 1.8, 0.4) end end) end K.cue("rift_slide", g, 0.8) end

	function E.spin() K.cue("rift_spin", body(), 1) end

	-- the charge: the world loses its light to the blade ---------------------------------------------------------------------------------------------
	function E.coil()
		if coil then return end
		local mine = { began = K.clock(), next = 0, crackAt = 0.3 }
		coil = mine
		local ex = game.Lighting.ExposureCompensation
		K.mood({ ExposureCompensation = ex - 0.7, Brightness = 0.85, Ambient = Color3.fromRGB(44, 40, 96), OutdoorAmbient = Color3.fromRGB(52, 48, 112), grade = { TintColor = Color3.fromRGB(196, 194, 255), Contrast = 0.12, Saturation = -0.12 } }, 0.9)
		K.cue("rift_charge", body(), 1)
	end
	local night = false -- the dark of the charge stays until all that he cut has closed again
	local function dawn(dur) if night then night = false K.mood(nil, dur) end end
	local function uncoil(dur) if coil then coil = nil K.mood(nil, dur or 0.6) K.cue("rift_charge_end", body(), 1) end end
	local function charging()
		local now = K.clock() - coil.began
		local k = clamp(now / 1.5, 0, 1)
		if now < coil.next then return end
		coil.next = now + 0.034
		local tip, b = F.tip("m"), body()
		-- streaks fall into the blade from all round; they come faster the fuller it gets
		for _ = 1, 1 + math.floor(k * 2) do
			local d = rng:NextUnitVector() d = V3(d.X, abs(d.Y) * 0.8, d.Z)
			local far, dur = rng:NextNumber(7, 15), 0.3 - 0.12 * k
			K.show("beam", 0, dur, function(t)
				local p, l = tip + d * far * (1 - t * t), (0.5 + 1.8 * k) * (0.3 + t)
				return CFrame.lookAt(p, tip) * ANG(0, pi / 2, 0), V3(l, l * 0.7, l * 0.7), 0, C.blue:Lerp(WHITE, t)
			end)
		end
		if rng:NextNumber() < 0.5 then kit.wisps(tip, 1, 1.8 + 2 * k, 1, { 0.12, 0.28 }) end
		if rng:NextNumber() < 0.25 + 0.4 * k then kit.stroke(if rng:NextNumber() < 0.5 then "inkA" else "arcC", tip, kit.any(), rng:NextNumber(1, 2) + 2.2 * k, 0.05, 2) end
		if now > coil.crackAt then -- the air round him cannot hold it: small wounds open and stay
			coil.crackAt = now + 0.42 - 0.2 * k
			local a = rng:NextNumber(0, 2 * pi)
			local at = b + V3(cos(a) * rng:NextNumber(4, 9), rng:NextNumber(-1, 5), sin(a) * rng:NextNumber(4, 9))
			local d = (rng:NextUnitVector() + UP * 0.6).Unit * rng:NextNumber(1.4, 3.2)
			kit.wound { path = line(at - d, at + d, d:Cross(F.look()).Unit, 0.3), width = 0.28 + 0.35 * k, reveal = 0.05, hold = 0.5, jag = 0.7, quiet = true }
			K.shake(0.25 + 0.7 * k)
			K.cue("rift_tick", at, 0.4 + 0.6 * k)
			if k > 0.6 then kit.floorCrack(F.feet(), 8 + 8 * k, 0.8) end
		end
		if k >= 1 and not coil.full then
			coil.full = true
			kit.shadow(30) kit.light(tip, 5, 36, 0.4)
			K.flip(1) K.shake(1.6)
			K.cue("rift_full", tip, 1)
		end
	end

	-- the end of the charge, in five beats and in real time, for the world stands still: a line draws itself across the picture | it hangs there | it is
	-- stretched open | nothing moves and nothing is heard | everything comes out of it
	local DRAWN, HANG, OPEN, BLOW, FULL = 0.1, 0.17, 0.33, 0.52, 0.67 -- BLOW: it rips wide open, until the other sky is all there is. FULL: that sky breaks
	function E.snap()
		local p = F.power or 1
		local cam = workspace.CurrentCamera
		local eye, size = cam.CFrame, cam.ViewportSize
		local at = body() + UP * 1.6
		local deep, far = 9, max(9, (at - eye.Position):Dot(eye.LookVector)) -- it lies right before the lens, so nothing in the world can break it; his cut-out is drawn over it
		local mid = eye.Position + (at - eye.Position) * (deep / far)
		local half = deep * math.tan(math.rad(cam.FieldOfView / 2)) * size.X / max(1, size.Y) * 1.35
		local way = (eye.RightVector + eye.UpVector * 0.13).Unit
		local up = eye.LookVector:Cross(way).Unit
		if up.Y < 0 then up = -up end
		local t = { now = 0 }
		impact = { t = 0, p = p, clock = t, path = line(mid - way * half, mid + way * half, up, 0.5), mid = mid }
		local there = {} -- the same line out where he stands: this is where everything comes from
		for i, x in impact.path do there[i] = { pos = eye.Position + (x.pos - eye.Position) * (far / deep), out = x.out } end
		impact.eye = eye
		impact.there, impact.mid = there, there[11].pos
		K.slow, K.freeze = 1, BLOW
		K.flip(1) K.stark = 1
		kit.shadow(0.6)
		impact.w = kit.wound { path = impact.path, width = 1.1 + 0.4 * p, reveal = DRAWN, hold = math.huge, close = 0.02, jag = 0.7, rim = 1.3, face = 1, quiet = true, wild = 0.12, now = function() return t.now end, open = function(now)
			if now < HANG then return 0.015 end
			if now < BLOW then return 0.015 + 0.985 * K.back(clamp((now - HANG) / (OPEN - HANG), 0, 1)) end
			return 1 + 15 * clamp((now - BLOW) / 0.11, 0, 1) ^ 1.6 -- the lips fly off the picture
		end }
		impact.w.lens = true
		kit.alone(impact.w)
		K.cue("rift_line", mid, p)
	end
	local function impactStep(real)
		local i = impact
		i.t += real
		i.clock.now = i.t
		if name() ~= "S_Release" then i.w.shut() kit.alone() impact, K.stark, K.freeze = nil, 0, 0 return end
		if i.t < BLOW then K.freeze = max(K.freeze, 0.06) end
		i.w.ride(workspace.CurrentCamera.CFrame * i.eye:Inverse())
		if i.t >= HANG and not i.said then i.said = true K.cue("rift_open", i.mid, i.p) end
		K.stark = 1 - 0.55 * smooth(HANG, OPEN, i.t) - 0.45 * smooth(BLOW, FULL - 0.04, i.t) -- the other sky brings a little colour back
		if i.t >= BLOW and not i.blown then i.blown = true K.freeze = 0 K.cue("rift_snap", i.mid, i.p) K.shake(2 + 2 * i.p) end
		if i.t >= FULL - 0.02 and not i.lit then i.lit = true K.wash(WHITE, 0.3, 0.05) end
		if i.t >= FULL then -- the camera changes its place while nothing but sky can be seen
			impact, K.stark = nil, 0
			i.w.drop() kit.alone()
			i.path = i.there
			E.burst(i)
		end
	end

	-- and then all he cut opens at once -----------------------------------------------------------------------------------------------------------
	function E.burst(from)
		local p = F.power or 1
		local list = pending
		K.slow, opened = 1, K.clock()
		pending = {}
		local f, b = F.flat(), body()
		local mid = Vector3.zero
		for _, x in list do mid += middle(x.path) end
		mid = if #list > 0 then (mid / #list):Lerp(from.mid, 0.5) else from.mid
		kit.shadow(0.5)
		-- out of the line itself: light, stone dust and torn air along all of it, both ways at once
		for q = 1, 7 do if q ~= 4 then -- never out of him
			local x = from.path[2 + math.floor(q * 2.3)]
			K.at(0.012 * abs(q - 4), function()
				kit.sparks(x.pos, 9, 2.6, 80, x.out * (if q % 2 == 0 then 1 else -1), 45)
				kit.stroke(if q == 2 then "inkB" else "arcA", x.pos + x.out * (if q % 2 == 0 then 3 else -2), kit.any(), 3 + 2 * p, 0.07, 2)
			end)
		end end
		kit.sparks(from.mid + UP * 2, 26, 3.2, 120)
		kit.after(from.path, 0.16, { licks = 0, threads = 4, motes = 10, size = 3 + 1.5 * p, late = 0.05, drift = 5 })
		local a, z = from.path[1].pos, from.path[#from.path].pos
		local wide = (z - a).Magnitude / 1.35
		kit.shards { cf = CFrame.lookAt(from.mid, from.eye.Position, from.path[11].out), size = V2(wide * 0.95, wide * 0.5), clear = 5.5, power = 11 + 7 * p, home = 1.05 }
		for i, x in list do
			x.w.shut()
			K.at(0.018 * i, function()
				kit.wound { path = x.path, width = 0.9 + 0.9 * p, reveal = 0.03, hold = 0.8 + 0.35 * p, jag = 0.8, rim = 0.75, wild = 0.6 }
				local m = middle(x.path)
				kit.flurry(m, 4 + 4 * p, 0.24, 0.7 + 0.6 * p)
				kit.after(x.path, 0.2, { licks = 0, threads = 4, motes = 12, size = 4 + 2 * p, back = i % 2 == 0, late = 0.3 + 0.16 * i, drift = 4 }) -- long after the burst light still runs round what he cut
				K.at(0.14 + 0.06 * i, function() kit.swirl(V3(m.X, b.Y - 1, m.Z), 7 + 5 * p, 0.3) if i == 1 then kit.crown(V3(m.X, b.Y - 2.6, m.Z), 8 + 6 * p) end end) -- the ground answers after the air
				kit.sparks(m, 16, 2.4, 90)
				kit.pull(x.path, 14, 12, 0.7)
				kit.slice(m, 9 + 6 * p, 1.2, 1.2)
			end)
		end
		-- the long one: aslant across the whole sky behind him, so it reads from the front and from the back
		local r = f.RightVector
		local root = from.path[7].pos -- it runs out of the line and on into the sky
		local head = root + (mid - root) * 1.9 + UP * (13 + 10 * p)
		kit.wound { path = line(root, head, (UP - (head - root).Unit * 0.5).Unit, 2.5), width = 1.8 + 2.4 * p, reveal = 0.05, hold = 0.9 + 0.35 * p, jag = 0.6, rim = 1.6, wild = 0.7 }
		for q = 1, 9 do K.at(0.25 + q * 0.09, function() -- it stays open and is never still: light is torn into it, new cracks run, pieces come off the lips
			local x = if #list > 0 then list[q % #list + 1].path else nil
			local at = root:Lerp(head, rng:NextNumber(0.05, 0.8))
			kit.sparks(at, 5, 1.6, 36, rng:NextUnitVector(), 40) kit.stroke(if q % 3 == 0 then "inkA" else "arcC", at, kit.any(), 2.5 + 2 * p, 0.05, 2)
			if x then kit.pull(x, 4, 9, 0.12) kit.sparks(x[rng:NextInteger(4, #x - 3)].pos, 4, 1, 26, UP, 50) end
			if q % 3 == 1 then kit.floorCrack(mid + V3(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)), 7 + 6 * p, 0.7) kit.wisps(mid + V3(rng:NextNumber(-9, 9), 1, rng:NextNumber(-9, 9)), 2, 4, 3, { 0.4, 0.9 }, 7) end
		end) end
		K.at(0.04, function()
			K.cue("rift_glass", mid, p)
			K.shake(2.5 + 3 * p) K.zoom(6 + 8 * p)
			for i = 1, 6 do kit.floorCrack(mid + V3(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12)), 12 + 8 * p, 1.9) end
			for _, d in K.near(mid, 20 + 8 * p) do
				K.push(d, (d.pos - mid) * V3(1, 0, 1) * 0.5 + UP * (22 + 16 * p), rng:NextNumber(-5, 5))
				d.glow = C.pale
				kit.split(d, 0.9, 1)
				kit.flurry(function() return d.pos + UP * 2.9 end, 4 + 2 * p, 0.3, 1.2)
			end
			kit.light(mid + UP * 14, 7, 55, 0.9)
			if not night then K.dim(1, Color3.fromRGB(176, 180, 255), 1.4) end
		end)
		K.at(1.05, function() K.cue("rift_rewind", mid, p) end)
		K.at(1.3, function() dawn(1.1) end)
		K.at(1.5, function() kit.dust(mid + UP * 5, 60, 0.2, V3(26, 12, 26), { 1.2, 2.8 }) kit.light(mid + UP * 3, 5, 50, 0.6) end)
	end

	local was = nil
	function M.step(dt, real)
		local now = name()
		if now ~= was then
			if was == "S_Charge" and now == "S_Release" and coil then coil, night = nil, true K.cue("rift_charge_end", body(), 1)
			elseif was == "S_Charge" then uncoil(0.6) end
			if was == "S_Release" then dawn(0.5) end
			if was == "S_A5" and blinkFrom then E.unblink() end -- never leave him invisible
			if was == "S_Release" and now ~= "S_Release" and #pending > 0 then for _, x in pending do x.w.shut() end pending = {} end
			if now == "S_Charge" then E.coil() end
			local hit = tonumber(now:match("^S_A(%d)"))
			if hit then kit.nextHit(if hit == 5 or hit == 6 then 0.45 else 1) elseif now == "S_Charge" then kit.nextHit(1) end
			was = now
		end
		if coil then charging() end
		if impact then impactStep(real) end
		kit.trace(now:match("^S_A%d") ~= nil or now == "S_Release")
		kit.step(dt)
	end
	function M.footfall(side) local g = F.feet() kit.wisps(g + UP * 0.3, 1, 1.5, 0.4) K.cue("rift_step", g, 0.35) end
	function M.clean() K.film(nil, 0.1) if coil or night then coil, night = nil, false K.mood(nil, 0.2) end K.slow = 1 impact, K.stark = nil, 0 pending = {} kit.clean() end
	function M.preload() kit.preload() end
	return M
end
