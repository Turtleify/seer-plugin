--!strict
-- One call per event, so the whole game stays in proportion: Feel.play("medium", { at = position, from = direction }).
-- Client only. It never changes the world, the character's body or the speed of the game, only what this player sees and feels.
local Run, Tween = game:GetService("RunService"), game:GetService("TweenService")
local Feel = {}
Feel.settings = { shake = 1, flash = true, calm = false } -- let players change these

local TIERS = { --  shake 0-1, kick in degrees, freeze in seconds, zoom in degrees, rumble
	small = { shake = 0.12, kick = 0, freeze = 0, zoom = 0 },
	medium = { shake = 0.4, kick = 0.7, freeze = 0.05, zoom = 1.5, haptic = Enum.HapticEffectType.GameplayCollision },
	big = { shake = 0.85, kick = 1.6, freeze = 0.11, zoom = 5, haptic = Enum.HapticEffectType.GameplayExplosion },
}
Feel.TIERS = TIERS
local trauma, kick, zoom, clock, applied, lens = 0, Vector3.zero, 0, 0, CFrame.identity, 0
local frozen: { [AnimationTrack]: { speed: number, till: number } } = {}

local function step(dt: number)
	local cam = workspace.CurrentCamera
	trauma, clock = math.max(trauma - dt * 1.6, 0), clock + dt
	kick *= math.exp(-dt * 14)
	zoom *= math.exp(-dt * 9)
	local s = trauma * trauma * Feel.settings.shake -- squared: small knocks stay small, big ones are felt
	local n = function(row: number) return math.noise(clock * 17, row) * 2 end -- smooth noise, not a new random spot every frame
	applied = CFrame.Angles(math.rad(n(1) * 2.2 * s + kick.X), math.rad(n(2) * 2.2 * s + kick.Y), math.rad(n(3) * 3 * s + kick.Z))
	cam.CFrame *= applied
	cam.FieldOfView += -zoom + lens
	lens = zoom
	for track, f in frozen do if os.clock() >= f.till then track:AdjustSpeed(f.speed) frozen[track] = nil end end
end
-- after the camera script (Camera = 200), which sets the camera new each frame, so nothing adds up. A camera nobody resets must be put back by its owner.
Run:BindToRenderStep("SeerFeel", Enum.RenderPriority.Camera.Value + 5, step)

function Feel.shake(amount: number) trauma = math.min(math.max(trauma, amount) + amount * 0.25, 1) end

-- Holds the pose of these animations for a moment. The game goes on: moving, dodging and pressing the next attack still work.
function Feel.freeze(tracks: { AnimationTrack }, seconds: number)
	local till = os.clock() + math.min(seconds, 0.15)
	for _, t in tracks do
		local f = frozen[t]
		if f then f.till = math.max(f.till, till) -- a second hit inside the first freeze must not remember speed 0
		elseif t.IsPlaying then frozen[t] = { speed = t.Speed, till = till } t:AdjustSpeed(0.02) end
	end
end

-- Squash and spring back. Works on a UIScale (1 = rest) or on a model that players only look at.
local resting: { [Instance]: number } = {}
function Feel.pop(o: UIScale | Model, amount: number?, seconds: number?)
	local by, len = amount or 0.15, seconds or 0.35
	local id = (resting[o] or 0) + 1
	resting[o] = id
	local t0 = os.clock()
	local rest = o:GetAttribute("Rest") or (if o:IsA("Model") then o:GetScale() else (o :: UIScale).Scale)
	o:SetAttribute("Rest", rest)
	task.spawn(function()
		repeat
			local k = math.min((os.clock() - t0) / len, 1)
			local v = rest * (1 + by * math.exp(-5 * k) * math.cos(k * 13) * (1 - k))
			if o:IsA("Model") then o:ScaleTo(v) else (o :: UIScale).Scale = v end
			Run.RenderStepped:Wait()
		until k >= 1 or resting[o] ~= id or not o.Parent
		if resting[o] == id then
			if o:IsA("Model") then o:ScaleTo(rest) else (o :: UIScale).Scale = rest end
			resting[o] = nil
		end
	end)
end

function Feel.flash(target: Instance, color: Color3?)
	if not Feel.settings.flash then return end
	local h = Instance.new("Highlight")
	h.FillColor, h.FillTransparency, h.OutlineTransparency, h.DepthMode, h.Adornee = color or Color3.new(1, 1, 1), 0.25, 1, Enum.HighlightDepthMode.Occluded, target
	h.Parent = target
	Tween:Create(h, TweenInfo.new(0.12), { FillTransparency = 1 }):Play()
	task.delay(0.14, h.Destroy, h)
end

type Options = { at: Vector3?, from: Vector3?, tracks: { AnimationTrack }?, target: Instance?, reach: number? }
function Feel.play(tier: string, opts: Options?)
	local t, o = (TIERS :: any)[tier], opts or {} :: Options
	if Feel.settings.calm then t = { shake = 0, kick = 0, freeze = 0, zoom = t.zoom * 0.4 } end -- a calm game: body and world do the work
	local cam, near = workspace.CurrentCamera, 1
	if o.at then near = math.clamp(1 - (cam.CFrame.Position - o.at).Magnitude / (o.reach or 120), 0, 1) end -- someone else's hit far away does not shake my screen
	Feel.shake(t.shake * near)
	if o.from then
		local d = cam.CFrame:VectorToObjectSpace(o.from).Unit
		kick += Vector3.new(d.Y, -d.X, -d.X * 0.6) * t.kick * near * Feel.settings.shake
	end
	zoom = math.max(zoom, t.zoom * near * Feel.settings.shake)
	if o.tracks and t.freeze > 0 then Feel.freeze(o.tracks, t.freeze) end
	if o.target and t.freeze > 0 then Feel.flash(o.target) end
	if t.haptic and near > 0.5 then
		local h = Instance.new("HapticEffect")
		h.Type = t.haptic
		h.Parent = workspace
		h:Play()
		task.delay(1, h.Destroy, h)
	end
end

-- "Pressed a little early" still counts: Feel.press("jump") on input, then if Feel.asked("jump") the moment it is allowed.
local asked: { [string]: number } = {}
function Feel.press(what: string) asked[what] = os.clock() end
function Feel.asked(what: string, seconds: number?): boolean
	local at = asked[what]
	if at and os.clock() - at <= (seconds or 0.12) then asked[what] = nil return true end
	return false
end

function Feel.state() return { trauma = trauma, zoom = zoom, kick = kick.Magnitude, frozen = next(frozen) ~= nil } end
function Feel.stop() Run:UnbindFromRenderStep("SeerFeel") workspace.CurrentCamera.FieldOfView += lens end
return Feel
