-- Four cinematic lights with soft shadows and rays where light really gets through. T goes to the next one.
-- Starting points from tested places: tune the numbers to your own game's colours before shipping.
-- Needs Lighting.LightingStyle = Realistic (set it in Studio's Properties). Runs on the player's own screen.
local Lighting, Run, Input = game:GetService("Lighting"), game:GetService("RunService"), game:GetService("UserInputService")
local rgb, V3 = Color3.fromRGB, Vector3.new
-- your own pictures for the ray and the floating dust, if the game has them. Left empty, plain built-in ones stand in
local RAY, MOTE = "", ""
local ORDER = { "Sunrise", "Daylight", "Sunset", "Moonlight" }
local LOOKS = {
	Sunrise = { -- pale gold and rose over blue shade, mist still lying in the distance
		light = { ClockTime = 6.9, GeographicLatitude = 20, Brightness = 3.3, ExposureCompensation = 0.12, Ambient = rgb(68, 68, 78), OutdoorAmbient = rgb(112, 112, 126),
			EnvironmentDiffuseScale = 0.55, EnvironmentSpecularScale = 0.9, ShadowSoftness = 0.45, ColorShift_Top = rgb(70, 38, 18) },
		air = { Density = 0.4, Haze = 2, Glare = 0.35, Offset = 0, Color = rgb(255, 204, 172), Decay = rgb(182, 156, 176) },
		grade = { TintColor = rgb(255, 246, 240), Contrast = 0.08, Saturation = 0.08, Brightness = 0 },
		rays = { Intensity = 0.08, Spread = 0.85 }, bloom = { Intensity = 0.2, Size = 14, Threshold = 1.7 }, sky = { SunAngularSize = 13, MoonAngularSize = 0 },
		shaft = { color = rgb(255, 214, 170), clear = 0.6, length = 34, motes = rgb(255, 232, 200) }, edge = 14, fill = 0.3,
	},
	Daylight = { -- a clear afternoon: the sun does the work, the shade is only slightly cool
		light = { ClockTime = 14.6, GeographicLatitude = 48, Brightness = 3.3, ExposureCompensation = 0.05, Ambient = rgb(70, 72, 80), OutdoorAmbient = rgb(112, 114, 126),
			EnvironmentDiffuseScale = 0.68, EnvironmentSpecularScale = 1, ShadowSoftness = 0.3, ColorShift_Top = rgb(0, 0, 0) },
		air = { Density = 0.18, Haze = 0.5, Glare = 0.3, Offset = 0.2, Color = rgb(205, 225, 255), Decay = rgb(110, 145, 205) },
		grade = { TintColor = rgb(255, 252, 244), Contrast = 0.09, Saturation = 0.07, Brightness = 0 },
		rays = { Intensity = 0.1, Spread = 0.7 }, bloom = { Intensity = 0.15, Size = 12, Threshold = 1.8 }, sky = { SunAngularSize = 11, MoonAngularSize = 0 },
		shaft = { color = rgb(255, 246, 220), clear = 0.66, length = 28, motes = rgb(255, 250, 230) }, edge = 11, fill = 0.4,
	},
	Sunset = { -- the orange lives in the air and on lit edges; the shade stays violet so it has something to stand against
		light = { ClockTime = 17.1, GeographicLatitude = -34, Brightness = 3.2, ExposureCompensation = 0.1, Ambient = rgb(86, 74, 84), OutdoorAmbient = rgb(124, 106, 112),
			EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 1, ShadowSoftness = 0.4, ColorShift_Top = rgb(104, 52, 8) },
		air = { Density = 0.3, Haze = 2.2, Glare = 0.4, Offset = 0, Color = rgb(255, 172, 116), Decay = rgb(186, 122, 126) },
		grade = { TintColor = rgb(255, 238, 220), Contrast = 0.11, Saturation = 0.06, Brightness = 0 },
		rays = { Intensity = 0.06, Spread = 0.9 }, bloom = { Intensity = 0.2, Size = 14, Threshold = 1.7 }, sky = { SunAngularSize = 14, MoonAngularSize = 0 },
		shaft = { color = rgb(255, 170, 92), clear = 0.58, length = 36, motes = rgb(255, 205, 140) }, edge = 16, fill = 0.3,
	},
	Moonlight = { -- night is told by the sky and the cool tint; players still get enough light to see
		light = { ClockTime = 3.85, GeographicLatitude = -5, Brightness = 8, ExposureCompensation = 0.45, Ambient = rgb(88, 96, 122), OutdoorAmbient = rgb(104, 116, 146),
			EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.8, ShadowSoftness = 0.3, ColorShift_Top = rgb(40, 60, 94) },
		air = { Density = 0.3, Haze = 1.7, Glare = 0, Offset = 0, Color = rgb(104, 118, 160), Decay = rgb(56, 66, 112) },
		grade = { TintColor = rgb(226, 236, 255), Contrast = 0.12, Saturation = -0.04, Brightness = 0 },
		rays = { Intensity = 0, Spread = 0.8 }, bloom = { Intensity = 0.2, Size = 16, Threshold = 1.5 }, sky = { SunAngularSize = 0, MoonAngularSize = 12 },
		shaft = { color = rgb(168, 200, 255), clear = 0.7, length = 38, motes = rgb(200, 220, 255) }, edge = 13, fill = 0.4, moon = 2.3,
	},
}

-- everything touched is remembered and put back when this script goes
local before = {}
local function remember(object, key) before[object] = before[object] or {} if before[object][key] == nil then before[object][key] = (object :: any)[key] end end
local made = {}
local function effect(class)
	local e = Lighting:FindFirstChildOfClass(class)
	if not e then e = Instance.new(class) e.Parent = Lighting table.insert(made, e) end
	return e
end
local grade = Instance.new("ColorCorrectionEffect") -- its own, so effects that flash the screen with theirs do not collide
grade.Name, grade.Parent = "CinematicGrade", Lighting
table.insert(made, grade)
local targets = { light = Lighting, air = effect("Atmosphere"), grade = grade, rays = effect("SunRaysEffect"), bloom = effect("BloomEffect"), sky = effect("Sky") }
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "CinematicLight", workspace

-- the engine's moon is too weak on its own: one unseen lamp stands in the moon's direction and follows the player in steps
local lamp = Instance.new("Attachment")
lamp.Parent = workspace.Terrain
local moon = Instance.new("SpotLight")
moon.Angle, moon.Range, moon.Shadows, moon.Color, moon.Face, moon.Brightness, moon.Parent = 76, 120, true, rgb(180, 206, 255), Enum.NormalId.Front, 0, lamp

-- the player: a thin edge of light on the side the sun comes from, and a soft fill so a face in shade can still be read.
-- Both ease as the player walks between sun and shade, so the light seems to fall on them, not to be switched
local edge, fill = Instance.new("SpotLight"), Instance.new("PointLight")
local edgeAt, fillAt = Instance.new("Attachment"), Instance.new("Attachment")
edgeAt.Parent, fillAt.Parent, edge.Parent, fill.Parent = workspace.Terrain, workspace.Terrain, edgeAt, fillAt
edge.Angle, edge.Range, edge.Shadows, edge.Face, edge.Brightness = 44, 13, false, Enum.NormalId.Front, 0
fill.Range, fill.Shadows, fill.Brightness = 9, false, 0
local sunlit = 0 -- 1 standing in the light, 0 in shade

local function toLight() -- the way to the sun, or to the moon at night
	local sun = Lighting:GetSunDirection()
	return if sun.Y > 0 then sun else Lighting:GetMoonDirection()
end

-- rays: find spots on the floor that are lit while the ground beside them is in shade. Light gets through there, so a ray belongs there
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local shafts = {}
local function lit(p, dir) return not workspace:Raycast(p + V3(0, 0.3, 0), dir * 400, params) end
local function findGaps(center, dir)
	local ignore = { folder }
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then table.insert(ignore, p.Character) end end
	params.FilterDescendantsInstances = ignore
	local STEP, N, grid, found = 2.5, 16, {}, {}
	for x = -N, N do
		grid[x] = {}
		for z = -N, N do
			local hit = workspace:Raycast(center + V3(x * STEP, 40, z * STEP), V3(0, -80, 0), params)
			-- the floor below a roof is what matters: look down again from under whatever was hit first
			local floor = workspace:Raycast(center + V3(x * STEP, 2, z * STEP), V3(0, -30, 0), params) or hit
			grid[x][z] = if floor then { p = floor.Position, on = lit(floor.Position, dir) } else false
		end
		if x % 4 == 0 then task.wait() end
	end
	for x = -N + 1, N - 1 do
		for z = -N + 1, N - 1 do
			local g = grid[x][z]
			if g and g.on then
				local dark = 0
				for dx = -1, 1 do for dz = -1, 1 do local n = grid[x + dx][z + dz] if n and not n.on then dark += 1 end end end
				if dark >= 4 then table.insert(found, { p = g.p, dark = dark + math.random() }) end
			end
		end
	end
	table.sort(found, function(a, b) return a.dark > b.dark end)
	local keep = {}
	for _, f in found do
		local free = #keep < 16
		for _, k in keep do if (k.p - f.p).Magnitude < 5.5 then free = false break end end
		if free then table.insert(keep, f) end
	end
	return keep
end
local job = 0
local function drawShafts(look)
	job += 1
	local mine = job
	for _, s in shafts do s:Destroy() end
	table.clear(shafts)
	local cam = workspace.CurrentCamera
	local dir = toLight()
	local gaps = findGaps(cam.Focus.Position, dir)
	if mine ~= job then return end
	for i, g in gaps do
		local host = Instance.new("Part") -- unseen: only holds the ray and its dust
		host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow, host.Transparency = true, false, false, false, false, 1
		local len = look.shaft.length * (0.75 + 0.5 * math.random())
		host.Size = V3(2.5, 2.5, len)
		host.CFrame = CFrame.lookAlong(g.p + dir * len / 2, dir)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position, a.Parent, b.Parent = V3(0, 0, len / 2), V3(0, 0, -len / 2), host, host
		local beam, wide = Instance.new("Beam"), 2.4 + 3 * math.random()
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 12 -- the fade is only drawn at segments: with 1 the ray is invisible
		beam.Width0, beam.Width1 = wide * 1.25, wide -- steady on purpose: no moving texture, no flicker
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = if RAY ~= "" then RAY else "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Stretch, 1, 0
		beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(look.shaft.color), 1, 0
		beam.Brightness = 1.6
		local c = look.shaft.clear + 0.04 * math.random()
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, c), NumberSequenceKeypoint.new(0.6, c + 0.03), NumberSequenceKeypoint.new(1, 1) })
		beam.Parent = host
		if i <= 8 then -- a little dust floats in the ray
			local dust = Instance.new("ParticleEmitter")
			dust.Texture, dust.Shape, dust.ShapeStyle = if MOTE ~= "" then MOTE else "rbxasset://textures/particles/sparkles_main.dds", Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
			dust.Rate, dust.Lifetime, dust.Speed, dust.SpreadAngle = 5, NumberRange.new(4, 8), NumberRange.new(0.1, 0.5), Vector2.new(180, 180)
			dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.09), NumberSequenceKeypoint.new(1, 0) })
			dust.Color, dust.LightEmission, dust.LightInfluence, dust.Transparency = ColorSequence.new(look.shaft.motes), 1, 0, NumberSequence.new(0.35)
			dust.Parent = host
			dust:Emit(14)
		end
		host.Parent = folder
		table.insert(shafts, host)
	end
end

-- changing looks: a short dip to black hides the sun jumping across the sky
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Parent = "CinematicLight", true, false, 5, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local black = Instance.new("Frame")
black.Size, black.BackgroundColor3, black.BorderSizePixel, black.BackgroundTransparency, black.Parent = UDim2.fromScale(1, 1), Color3.new(), 0, 1, gui
local label = Instance.new("TextLabel")
label.AnchorPoint, label.Position, label.Size, label.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.06), UDim2.fromOffset(300, 30), 1
label.TextColor3, label.TextStrokeTransparency, label.TextSize, label.Font, label.Parent = Color3.new(1, 1, 1), 0.6, 18, Enum.Font.GothamMedium, gui
local function fade(to, seconds)
	local from, t = black.BackgroundTransparency, 0
	while t < seconds do t += Run.RenderStepped:Wait() black.BackgroundTransparency = from + (to - from) * math.min(1, t / seconds) end
end
local now, busy, place = nil, false, nil
local function set(name)
	local look = LOOKS[name]
	if busy or not look then return end
	busy = true
	fade(0, if now then 0.2 else 0)
	for part, object in targets do
		for key, value in look[part] do remember(object, key); (object :: any)[key] = value end
	end
	remember(targets.sky, "CelestialBodiesShown")
	targets.sky.CelestialBodiesShown = true
	moon.Brightness, now, place = look.moon or 0, name, nil
	workspace:SetAttribute("Light", name)
	label.Text = name .. "   (T: next light)"
	task.wait(0.15)
	fade(1, 0.45)
	busy = false
end
local seen = RaycastParams.new()
seen.FilterType = Enum.RaycastFilterType.Exclude
local function lightPlayer(dt)
	local character = game:GetService("Players").LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (now and root) then edge.Brightness, fill.Brightness = 0, 0 return end
	local look, dir, cam = LOOKS[now], toLight(), workspace.CurrentCamera.CFrame
	seen.FilterDescendantsInstances = { character, folder }
	local open = 0
	for _, h in { -1.5, 0.5, 2 } do if not workspace:Raycast(root.Position + V3(0, h, 0), dir * 400, seen) then open += 1 / 3 end end
	sunlit += (open - sunlit) * math.min(1, dt * 7)
	local flat = V3(dir.X, 0, dir.Z).Unit
	local behind = (flat * 0.75 + cam.LookVector * V3(1, 0, 1) * 0.65).Unit -- from the light's side, a little behind them as seen on screen
	local from = root.Position + behind * 6 + V3(0, 0.6, 0)
	edgeAt.WorldCFrame = CFrame.lookAt(from, root.Position + V3(0, 2.4, 0)) -- low and tilted up, so it catches the body and leaves no pool on the floor
	edge.Color, edge.Brightness = look.shaft.color, look.edge * (0.3 + 0.7 * sunlit)
	fillAt.WorldPosition = root.Position - cam.LookVector * 4.5 + V3(0, 2.5, 0)
	fill.Color, fill.Brightness = look.light.OutdoorAmbient:Lerp(Color3.new(1, 1, 1), 0.4), look.fill * (1 - 0.7 * sunlit)
end
local function next() set(ORDER[(table.find(ORDER, now) or 0) % #ORDER + 1]) end
Input.InputBegan:Connect(function(input, typing) if not typing and input.KeyCode == Enum.KeyCode.T then next() end end)
workspace:GetAttributeChangedSignal("LightDo"):Connect(function() local v = workspace:GetAttribute("LightDo") if v then workspace:SetAttribute("LightDo", nil) set(v) end end)
local loop = Run.Heartbeat:Connect(function(dt)
	lightPlayer(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, host in shafts do -- a ray fades as the camera gets near it, or it would fog the whole picture
		local p = host.CFrame:PointToObjectSpace(eye)
		local beam = host:FindFirstChildOfClass("Beam")
		if beam then beam.Brightness = 1.6 * math.clamp((Vector2.new(p.X, p.Y).Magnitude - 4) / 10, 0, 1) end
	end
	if not now then return end
	local at = workspace.CurrentCamera.Focus.Position
	if not place or (at - place).Magnitude > 14 then -- rays and moon lamp are placed again only after a real move
		place = at
		if moon.Brightness > 0 then lamp.WorldCFrame = CFrame.lookAlong(at + toLight() * 85, -toLight()) end
		task.spawn(drawShafts, LOOKS[now])
	end
end)
script.Destroying:Connect(function()
	loop:Disconnect()
	for object, keys in before do for key, value in keys do (object :: any)[key] = value end end
	for _, e in made do e:Destroy() end
	folder:Destroy() lamp:Destroy() edgeAt:Destroy() fillAt:Destroy() gui:Destroy()
end)
set("Sunrise")
