-- Detail where the player is, less further away: full models close, simpler ones behind them, flat pictures far off, nothing where nobody could tell.
--   local layers = require(Layers).start({
--       Tree = { { 170, { treeA, treeB } }, { 420, { simpleA, simpleB } }, { 1600, { cardA, cardB } } },   -- up to this many studs, use one of these
--       Tuft = { { 130, { tuftA, tuftB } } },                                                                -- small things simply end
--   })
--   layers.add("Tree", CFrame, scale, tint?)    layers.look() for numbers    layers.stop()
-- A model may carry loose leaves: MeshParts inside it, sharing its foot as pivot. Wind.luau lets each set shiver by itself.
-- Client only and only for looks: things to bump into (trunks, boulders) get simple invisible parts from the server.
-- For big things built in Edit (houses, bridges) let Roblox do it: Model.LevelOfDetail = SLIM, on one model per group of neighbours.
local Run = game:GetService("RunService")
local AWAY, CELL = CFrame.new(0, -5000, 0), 48

return { start = function(kinds, options)
	options = options or {}
	local scale = options.scale or 1 -- 0.6 on a phone brings every border closer
	local folder = Instance.new("Folder")
	folder.Name = "SeerLayers"
	folder.Parent = workspace
	local cells, pools, live, made = {}, {}, 0, 0

	local function key(kind, level, which) return `{kind}{level}{which}` end
	local function take(kind, level, which)
		local pool = pools[key(kind, level, which)]
		if pool and #pool > 0 then return table.remove(pool) end
		local new = kinds[kind][level][2][which]:Clone()
		new.Parent = folder
		made += 1
		return new
	end
	local function give(thing)
		if not thing.part then return end
		local k = key(thing.kind, thing.level, thing.which)
		pools[k] = pools[k] or {}
		thing.part.CFrame = AWAY
		for _, l in thing.leaves do l.part.CFrame = AWAY end
		table.insert(pools[k], thing.part)
		thing.part, thing.leaves = nil, nil
		live -= 1
	end
	local function show(thing, level)
		if thing.level == level then return false end
		give(thing)
		thing.level = level
		if level then
			thing.which = (thing.seed - 1) % #kinds[thing.kind][level][2] + 1
			local source = kinds[thing.kind][level][2][thing.which]
			local part = take(thing.kind, level, thing.which)
			local function place(piece, from)
				piece.Size = from.Size * thing.size
				piece.PivotOffset = CFrame.new(from.PivotOffset.Position * thing.size) * from.PivotOffset.Rotation
				piece.CFrame = thing.at * piece.PivotOffset:Inverse()
				if thing.tint then
					local tint = Color3.new(math.min(thing.tint.R, 1), math.min(thing.tint.G, 1), math.min(thing.tint.B, 1)) -- above 1 a part's colour wraps round to 0
					local skin = piece:FindFirstChildOfClass("SurfaceAppearance")
					if skin and skin.AlphaMode == Enum.AlphaMode.Transparency then skin.Color = tint else piece.Color = tint end -- a cut-out picture ignores the part's colour
				end
			end
			place(part, source)
			thing.leaves = {}
			for _, l in part:GetChildren() do
				if l:IsA("BasePart") then
					place(l, source[l.Name])
					table.insert(thing.leaves, { part = l, rest = l.CFrame, middle = l.Position })
				end
			end
			thing.part, thing.rest = part, part.CFrame -- rest: where it stands when no wind blows
			live += 1
		end
		return true
	end

	local queue, order = {}, 0
	local link = Run.Heartbeat:Connect(function()
		if #queue == 0 then for _, c in cells do table.insert(queue, c) end end
		local eye, began, checks = workspace.CurrentCamera.CFrame.Position, os.clock(), 0
		while #queue > 0 and os.clock() - began < 0.0012 and checks < 60 do -- a little every frame, never a hitch
			local cell = table.remove(queue)
			checks += 1
			local far = (cell.at - eye).Magnitude / scale
			for kind, list in cell.kinds do
				local want = nil
				for i, level in kinds[kind] do
					-- a border has some width, so nothing flickers while you stand on it
					local edge = level[1] * (if cell[kind] == i then 1.06 else 1)
					if far < edge then want = i break end
				end
				if cell[kind] ~= want or cell.new then
					for _, thing in list do show(thing, want) end
					cell[kind] = want
				end
			end
			cell.new = nil
		end
	end)
	return {
		folder = folder,
		add = function(kind, at, size, tint, number) -- number: which variant; the same number picks the same one in World.solid
			local p = at.Position
			local id = Vector3.new(p.X // CELL, p.Y // (CELL * 2), p.Z // CELL)
			local cell = cells[id]
			if not cell then
				cell = { at = (id * Vector3.new(CELL, CELL * 2, CELL)) + Vector3.new(CELL / 2, CELL, CELL / 2), kinds = {} }
				cells[id] = cell
			end
			order += 1
			cell.kinds[kind] = cell.kinds[kind] or {}
			cell.new = true
			table.insert(cell.kinds[kind], { kind = kind, at = at, size = size or 1, tint = tint, seed = number or order })
		end,
		each = function(eye, fn) -- everything shown now, with its distance; Wind.luau moves them
			for _, c in cells do
				if (c.at - eye).Magnitude > 320 then continue end
				for _, list in c.kinds do for _, thing in list do if thing.part then fn(thing, (thing.at.Position - eye).Magnitude) end end end
			end
		end,
		look = function()
			local count = {}
			for _, c in cells do for kind, list in c.kinds do local k = `{kind}{c[kind] or "-"}` count[k] = (count[k] or 0) + #list end end
			return count, live, made
		end,
		stop = function()
			link:Disconnect()
			for _, c in cells do for _, list in c.kinds do for _, thing in list do thing.part, thing.leaves = nil, nil end end end
			folder:Destroy()
		end,
	}
end }
