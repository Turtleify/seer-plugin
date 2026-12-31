-- Builds a place packed by world.py: terrain with its own colours, water, and the list of where things grow.
--   local pack = game:GetObjects("rbxasset://textures/vfxpreview/NAME.rbxmx")[1]
--   local place = require(pack.Build)(Vector3.new(0, 0, 0), { props = function(kind, frame, scale) end })
-- Writes in small blocks with a pause between them, so Studio never freezes. place.clear() takes everything away again.
-- Run it in a playtest to try a place without changing the map; run it in Edit, with the owner's yes, to keep it.
local Encoding, Http = game:GetService("EncodingService"), game:GetService("HttpService")
local CELL, BLOCK = 4, 32

local function read(folder)
	local text = {}
	for i = 1, #folder:GetChildren() do text[i] = folder[tostring(i)].Value end
	return Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(table.concat(text))), Enum.CompressionAlgorithm.Zstd)
end

return function(origin: Vector3, options)
	options = options or {}
	local pack, terrain = script.Parent, workspace.Terrain
	local info = Http:JSONDecode(pack.Info.Value)
	local nx, ny, nz = info.size[1], info.size[2], info.size[3]
	local at = Vector3.new(math.round(origin.X / CELL), math.round(origin.Y / CELL), math.round(origin.Z / CELL)) * CELL
	local low = at + Vector3.new(-info.half, info.floor, -info.half)

	local function spot(p) return at + (if p[3] then Vector3.new(p[1], p[2], p[3]) else Vector3.new(p[1], 0, p[2])) end
	-- things: settled on the real surface with a ray, because voxels round the ground a little.
	-- scatter(function(kind, frame, scale, hit, number) end) works on the server and, in "data" mode, on a client that wants to draw them itself
	local function scatter(make)
		local rays = RaycastParams.new()
		rays.FilterType, rays.FilterDescendantsInstances, rays.IgnoreWater = Enum.RaycastFilterType.Include, { terrain }, true
		local list, missed = read(pack.Props), 0
		for i = 0, info.props - 1 do
			local n = function(k) return buffer.readf32(list, i * 32 + k * 4) end
			local x, y, z = at.X + n(1), at.Y + n(2), at.Z + n(3)
			local hit = workspace:Raycast(Vector3.new(x, y + 24, z), Vector3.new(0, -60, 0), rays)
			if hit then
				local up = Vector3.new(n(6), 1, n(7)).Unit
				local side = up:Cross(Vector3.zAxis).Unit
				make(info.kinds[n(0) + 1], CFrame.fromMatrix(hit.Position, side, up) * CFrame.Angles(0, math.rad(n(4)), 0), n(5), hit, i + 1)
			else
				missed += 1
			end
			if i % 60 == 59 then task.wait() end
		end
		return missed
	end

	-- things to bump into and stand on. The looks are drawn by each player (Layers.luau), so these are unseen copies.
	-- solid({ Tree = function(frame, scale, number) return CFrame, Vector3 size, Enum.PartType? end,        a plain shape: trunks
	--         Boulder = function(frame, scale, number) return CFrame, meshPart end })                      the thing's own shape: whatever people stand on
	-- `number` counts every scattered thing: give it to Layers.add too and both pick the same variant. Set the mesh's CollisionFidelity to Hull (one stone)
	-- or PreciseConvexDecomposition (steps, holes). Uploaded meshes: call it on the server. Previewed ones exist only where they were made: call it there.
	local function solid(shapes)
		local folder, count = Instance.new("Folder"), 0
		folder.Name = pack.Name .. "Solid"
		scatter(function(kind, frame, scale, _, number)
			if not shapes[kind] then return end
			local where, size, form = shapes[kind](frame, scale, number)
			local p
			if typeof(size) == "Instance" then
				p = size:Clone()
				p:ClearAllChildren()
				p.Size = size.Size * scale
				p.PivotOffset = CFrame.new(size.PivotOffset.Position * scale) * size.PivotOffset.Rotation
				p:PivotTo(where)
			else
				p = Instance.new("Part")
				p.Shape, p.Size, p.CFrame = form or Enum.PartType.Block, size, where
			end
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.Transparency, p.CastShadow, p.CanTouch = kind, true, true, true, 1, false, false
			p.Parent = folder
			count += 1
		end)
		folder.Parent = workspace
		return folder, count
	end

	-- clients need no terrain, only the map of depths for the ocean: ask with { only = "data" }
	if options.only == "data" then return { info = info, origin = at, spot = spot, scatter = scatter, solid = solid, depth = read(pack.Depth), shore = read(pack.Shore) } end

	-- one slot per paint, so this place's grass never recolours anyone else's
	local slots, free = {}, 23
	for i, p in info.paint do
		while terrain:GetMaterialSlot(free) ~= nil do free += 1 end
		assert(free <= 63, "no free terrain material slots")
		local variant = options.variants and options.variants[p.name] or ""
		terrain:SetMaterialSlot(free, Enum.Material[p.base], variant, Color3.fromRGB(p.color[1], p.color[2], p.color[3]))
		slots[i - 1] = free
	end

	local ground, paint, water = read(pack.Solid), read(pack.Paint), read(pack.Water)
	local byte, wrote = buffer.readu8, 0
	for x0 = 0, nx - 1, BLOCK do
		for z0 = 0, nz - 1, BLOCK do
			local wx, wz = math.min(BLOCK, nx - x0), math.min(BLOCK, nz - z0)
			local index, occupancy, liquid = table.create(wx), table.create(wx), table.create(wx)
			for x = 1, wx do
				local a, b, c = table.create(ny), table.create(ny), table.create(ny)
				for y = 1, ny do
					local d, e, f = table.create(wz), table.create(wz), table.create(wz)
					local row = ((x0 + x - 1) * ny + y - 1) * nz + z0
					for z = 0, wz - 1 do
						local o = byte(ground, row + z)
						d[z + 1] = if o == 0 then 0 else slots[byte(paint, row + z)]
						e[z + 1] = o / 255
						f[z + 1] = byte(water, row + z) / 255
					end
					a[y], b[y], c[y] = d, e, f
				end
				index[x], occupancy[x], liquid[x] = a, b, c
			end
			local corner = low + Vector3.new(x0, 0, z0) * CELL
			terrain:WriteVoxelChannels(Region3.new(corner, corner + Vector3.new(wx, ny, wz) * CELL), CELL, { SolidMaterialIndex = index, SolidOccupancy = occupancy, LiquidOccupancy = liquid })
			wrote += 1
			if options.progress then options.progress(wrote / (math.ceil(nx / BLOCK) * math.ceil(nz / BLOCK))) end
			task.wait()
		end
	end

	if options.props then scatter(options.props) end

	return {
		info = info, origin = at, slots = slots, spot = spot, scatter = scatter, solid = solid, depth = read(pack.Depth), -- depth: one byte per cell, 128 at the water line, 3 per stud
		clear = function()
			for x0 = 0, nx - 1, 64 do
				for z0 = 0, nz - 1, 64 do
					local corner = low + Vector3.new(x0, 0, z0) * CELL
					terrain:FillRegion(Region3.new(corner, corner + Vector3.new(math.min(64, nx - x0), ny, math.min(64, nz - z0)) * CELL), CELL, Enum.Material.Air)
					task.wait()
				end
			end
			for _, s in slots do terrain:ResetMaterialSlot(s) end
		end,
	}
end
