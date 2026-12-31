-- Starts a finished place for every player who joins: sea, lakes and rivers, swimming, plants, wind, sound, footsteps.
-- A LocalScript in StarterPlayer > StarterPlayerScripts. README.md says what must be in ReplicatedStorage.SeerWorld and in the saved place.
-- Anything missing is skipped with a warning in the output. It never builds terrain or solid parts: those are saved in the place.
local ORIGIN = Vector3.new(0, 0, 0) -- the same one World.luau built the terrain with. Keep its height at 0: surf and wind sounds count from there

-- numbers of the uploaded pictures (0: not there). The names are the files in starter/textures
local PICTURES = {
	foam = { c = 0, n = 0, r = 0 },
	ripples = { n = 0, r = 0 },
	calm = { n = 0 },
	puff = 0, -- puff_c
	ring = 0, -- ring_c
}
local SOUNDS = { surf = 9126201834, wave = 9120613130, crash = 9120611182, wind = 9125742262, leaves = 9116258071, stream = 9119646356, fall = 9120550276, lap = 9120572579, birds = 9112870623 } -- Creator Store
local SEA, WIND = "normal", 11 -- calm, normal or storm; studs a second
local VARIANTS = {} -- your own ground, as given to World.luau: { grass = "MyGrass", rock = "MyRock" }, names of MaterialVariants

-- plants: how far (studs) each kind is drawn, and how far a thing sits below or behind the spot in the plan, times its size (use the same for the solid parts)
local FAR = { Tree = 1600, Palm = 1600, Cliff = 2200, Boulder = 1400, Bush = 420, Stump = 420 } -- all others 200
local SINK = { Boulder = CFrame.new(0, -2, 0), Stones = CFrame.new(0, -2, 0), Cliff = CFrame.new(0, -8, -4) }

if not game:IsLoaded() then game.Loaded:Wait() end
local home = game:GetService("ReplicatedStorage"):WaitForChild("SeerWorld", 20)
if not home then warn("Place: no SeerWorld folder in ReplicatedStorage, nothing started") return end

local function address(id) return if id and id ~= 0 then `rbxassetid://{id}` else nil end
local function set(ids) -- { c = 1, n = 0 } becomes { c = "rbxassetid://1" }
	local got = {}
	for letter, id in ids do got[letter] = address(id) end
	return if next(got) then got else nil
end
local foam, ripples, calm, puff, ring = set(PICTURES.foam), set(PICTURES.ripples), set(PICTURES.calm), address(PICTURES.puff), address(PICTURES.ring)

local function start(name, lacks, options) -- lacks: what is missing, if anything
	local module = home:FindFirstChild(name)
	if not module then lacks = `no module {name} in SeerWorld` end
	if lacks then warn(`Place: {name} skipped: {lacks}`) return nil end
	local ok, got = pcall(function() return require(module).start(options) end)
	if ok then return got end
	warn(`Place: {name} did not start: {got}`)
	return nil
end

-- the pack world.py wrote (NAME.rbxmx): heights, rivers and where things grow
local data
for _, pack in home:GetChildren() do
	if pack:FindFirstChild("Build") and pack:FindFirstChild("Props") then
		local ok, got = pcall(function() return require(pack.Build)(ORIGIN, { only = "data" }) end)
		if ok then data = got else warn(`Place: the pack {pack.Name} did not load: {got}`) end
		break
	end
end
if not data then warn("Place: no pack from world.py in SeerWorld: no lakes, rivers or plants, and the sea knows no shore") end
local level = if data then data.origin.Y + data.info.sea else ORIGIN.Y

-- own ground colours, for players whose game did not get them with the place (a new map takes the slots from 23 up)
if data then
	for i, p in data.info.paint do
		if workspace.Terrain:GetMaterialSlot(22 + i) == nil then
			workspace.Terrain:SetMaterialSlot(22 + i, Enum.Material[p.base], VARIANTS[p.name] or "", Color3.fromRGB(p.color[1], p.color[2], p.color[3]))
		end
	end
end

local noPuff = if puff then nil else "PICTURES.puff is not filled in"
local noData = if data then nil else "no pack"
local sea = start("Ocean", nil, { level = level, state = SEA, ground = data, foam = foam, ripples = ripples, puff = puff })
local inland = start("Inland", noData or noPuff, { ground = data, foam = foam, ripples = ripples, calm = calm, puff = puff, ring = ring, sea = sea })
local bodies = inland and inland.bodies or {}
local water = start("Water", noPuff or (if sea or inland then nil else "no sea, lake or river started"), { sea = sea, bodies = bodies, puff = puff, ring = ring or puff })

-- PLANTS: MeshParts from SeerWorld.Plants, named as nature_kit.py names them: Tree1, Tree2 .., Tree1Leaves1 (rustles), Tree1Simple (further away), Tree1Card (a flat picture, furthest)
local function levels(plants, kind)
	local function list(ending)
		local found = {}
		for i = 1, 20 do
			local p = plants:FindFirstChild(kind .. i .. ending)
			if not p then break end
			found[i] = p
		end
		if #found == 0 and plants:FindFirstChild(kind .. ending) then found[1] = plants[kind .. ending] end
		return found
	end
	local full, simple, card, far = list(""), list("Simple"), list("Card"), FAR[kind] or 200
	if #full == 0 then return nil end
	local got = { { if #simple > 0 then 150 elseif #card > 0 then 420 else far, full } }
	if #simple > 0 then table.insert(got, { if #card > 0 then 420 else far, simple }) end
	if #card > 0 then table.insert(got, { far, card }) end
	return got
end

local layers
local source = home:FindFirstChild("Plants")
if data and source then
	local plants, kinds = Instance.new("Folder"), {}
	for _, p in source:GetDescendants() do
		if p:IsA("MeshPart") then
			local copy = p:Clone()
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.DoubleSided = true, false, false, false, true
			copy.Parent = plants
		end
	end
	for _, p in plants:GetChildren() do -- loose leaves belong inside their tree
		local owner = p.Name:match("^(.-)Leaves%d$")
		if owner and plants:FindFirstChild(owner) then p.Parent = plants[owner] end
	end
	local wanted = table.clone(data.info.kinds)
	table.insert(wanted, "Reed") table.insert(wanted, "Lily") -- Inland.luau finds places for these
	for _, kind in wanted do
		kinds[kind] = levels(plants, kind)
		if not kinds[kind] then warn(`Place: no {kind} in SeerWorld.Plants, left out`) end
	end
	layers = start("Layers", nil, kinds)
	if layers then
		for _, b in bodies do
			if b.dress then b.dress(function(kind, at, size) if kinds[kind] then layers.add(kind, at, size) end end) end
		end
		task.spawn(function() -- each plant needs the ground under it; with streaming, far ground arrives later, so ask again for those that found none
			local done = {}
			for try = 1, math.huge do
				local missed = data.scatter(function(kind, at, size, _, number)
					if done[number] then return end
					done[number] = true
					local sink, shade = SINK[kind], 0.86 + number * 0.618 % 1 * 0.14
					if sink then at *= CFrame.new(sink.Position * size) end
					if kinds[kind] then layers.add(kind, at, size, Color3.new(shade, shade, shade), number) end
				end)
				if missed == 0 then break end
				if try == 3 and not workspace.StreamingEnabled then warn(`Place: {missed} plants found no ground. Is the terrain saved in the place, at ORIGIN?`) break end
				task.wait(5)
			end
		end)
	end
else
	warn(`Place: plants skipped: {if data then "no Plants in SeerWorld" else "no pack"}`)
end

local wind = start("Wind", nil, { layers = layers, speed = WIND, turn = 25, puff = puff })
local high = data and data.info.points.landmark
start("Ambience", if SOUNDS.surf and SOUNDS.wave then nil else "SOUNDS needs surf and wave", { ground = data, sea = sea, bodies = bodies, wind = wind, sounds = SOUNDS, roosts = if high then { data.spot(high) } else nil })
start("Steps", noPuff, { puff = puff, water = water, sea = level, names = { Bridge = "wood", Wreck = "wood", Stump = "wood", Tree = "wood", Palm = "wood", Boulder = "stone", Cliff = "stone" } })
