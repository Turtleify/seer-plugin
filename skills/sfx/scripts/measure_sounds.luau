--!native
-- Measures store sounds from their real waveform, without playing them.
-- Fill IDS and run it with the Studio MCP's execute_luau (Client, in a playtest). About 15 at a time.
-- Columns: length | peak and loudest 10 ms | when it starts and when it hits hardest | time from the
-- hit until it stays 20 dB quieter | share of energy: low <150 Hz, body 150-2k, high 2-6k, air >6k |
-- envelope, one digit per 0.1 s (9 loudest, each step 5 dB, . is silence).
local IDS = { --[[ [asset id] = "name" ]] }
local LISTEN = 14 -- seconds of each sound

local RATE, FRAME = 48000, 480 -- 10 ms
local function pole(hz) return 1 - math.exp(-2 * math.pi * hz / RATE) end
local A, B, D = pole(150), pole(2000), pole(6000)

local function measure(id, name)
	local player = Instance.new("AudioPlayer")
	player.Asset = `rbxassetid://{id}`
	player.Parent = game:GetService("SoundService")
	local waited = 0
	while not player.IsReady and waited < 12 do waited += task.wait(0.1) end
	local length = math.min(player.TimeLength, LISTEN)
	local levels, n, sum, peak = {}, 0, 0, 0
	local a1, a2, b1, b2, d1, d2 = 0, 0, 0, 0, 0, 0
	local low, body, high, air = 0, 0, 0, 0
	local STEP = 0.16 -- one call returns 8192 samples at most
	for part = 0, math.floor(length / STEP) - 1 do
		for _, x in player:GetWaveformAsync(NumberRange.new(part * STEP, (part + 1) * STEP), STEP * RATE) do
			a1 += A * (x - a1) a2 += A * (a1 - a2)
			b1 += B * (x - b1) b2 += B * (b1 - b2)
			d1 += D * (x - d1) d2 += D * (d1 - d2)
			low += a2 * a2
			body += (b2 - a2) ^ 2
			high += (d2 - b2) ^ 2
			air += (x - d2) ^ 2
			peak = math.max(peak, math.abs(x))
			sum += x * x
			n += 1
			if n == FRAME then
				table.insert(levels, 10 * math.log10(sum / FRAME + 1e-12))
				n, sum = 0, 0
			end
		end
	end
	local whole = player.TimeLength
	player:Destroy()
	local top, at = -120, 1
	for i, v in levels do if v > top then top, at = v, i end end
	if top < -80 then return `{id} {name}: nothing to read (private, removed, or silent)` end
	local first, last = 1, at
	for i, v in levels do if v > top - 30 then first = i break end end
	for i = at, #levels do if levels[i] > top - 20 then last = i end end
	local shape = {}
	for i = 1, #levels, 10 do
		local m = -120
		for k = i, math.min(i + 9, #levels) do m = math.max(m, levels[k]) end
		table.insert(shape, if m < top - 45 then "." else tostring(math.clamp(9 - math.floor((top - m) / 5), 0, 9)))
	end
	local all = low + body + high + air
	return string.format("%s %s | %.1fs | peak %.1f dB rms %.1f | starts %.2f hits %.2f | tail %.2fs | low %d body %d high %d air %d | %s",
		tostring(id), name, whole, 20 * math.log10(peak + 1e-9), top, first / 100, at / 100, (last - at) / 100,
		100 * low / all, 100 * body / all, 100 * high / all, 100 * air / all, table.concat(shape))
end

local out, open = {}, 0
for id, name in IDS do
	open += 1
	task.spawn(function()
		local ok, line = pcall(measure, id, name)
		table.insert(out, if ok then line else `{id} {name}: {line}`)
		open -= 1
	end)
end
while open > 0 do task.wait(0.1) end
table.sort(out)
return table.concat(out, "\n")
