-- The trader on the wreck beach: an example of a menu made for one game. Driftwood, sailcloth, rope and brass from the island itself.
-- Trader.start(Menu, Feel, { art = "rbxassetid folder", sounds = {...}, coins = 260 }) returns the window; buying is asked through onBuy (the server decides).
local Trader = {}
local INK, FADED, SAIL, TEAL, RED = Color3.fromRGB(48, 36, 30), Color3.fromRGB(108, 84, 64), Color3.fromRGB(250, 238, 208), Color3.fromRGB(52, 158, 154), Color3.fromRGB(178, 50, 38)
local HEAD, TEXT = Font.new("rbxasset://fonts/families/Fondamento.json"), Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
Trader.WARES = {
	{ name = "Spyglass", price = 80, use = "Look far across the sea.", line = "One dent. Still sees tomorrow." },
	{ name = "Storm Lantern", price = 120, use = "Lights caves, and stays lit in the rain.", line = "Never once blown out." },
	{ name = "Compass", price = 45, use = "Points to your camp.", line = "It wants to go home as well." },
	{ name = "Grapple Hook", price = 200, use = "Climb 40-stud cliffs.", line = "Good rope. Better knots." },
	{ name = "Tide Shell", price = 60, use = "Blow it to call every friend near.", line = "Listen close. That's not the sea." },
	{ name = "Torn Chart", price = 350, use = "Marks one buried chest.", line = "Half a map is still half a treasure." },
}

function Trader.start(Menu, Feel, opts)
	local art = opts.art
	local wares, coins, chosen, slots, win, buyButton = Trader.WARES, opts.coins or 260, 1, {}, nil, nil
	local sounds = {}
	local function sound(name, pitch, volume)
		local id = (opts.sounds or {})[name]
		if not id then return end
		local s = sounds[name]
		if not s then
			s = Instance.new("AudioPlayer") s.Asset = id
			local out, wire = Instance.new("AudioDeviceOutput"), Instance.new("Wire")
			wire.SourceInstance, wire.TargetInstance = s, out
			out.Parent, wire.Parent = s, s
			s.Parent = win.stage sounds[name] = s
		end
		s.PlaybackSpeed, s.Volume, s.TimePosition = (pitch or 1) * (0.96 + math.random() * 0.08), volume or 0.5, 0
		s:Play()
	end
	local function pic(parent, name, x, y, w, h, z, kind)
		local i = Instance.new(kind or "ImageLabel")
		i.BackgroundTransparency, i.Image, i.AnchorPoint, i.Position, i.Size, i.ZIndex = 1, art .. name .. ".png", Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), z or 1
		i.Name, i.Parent = name, parent
		return i
	end
	local function words(parent, text, x, y, w, h, size, color, font, z)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.AnchorPoint, t.Position, t.Size, t.ZIndex = 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), z or 3
		t.Text, t.TextSize, t.TextColor3, t.FontFace, t.TextWrapped = text, size, color, font or TEXT, true
		t.Parent = parent
		return t
	end
	local function springy(o) local s = Instance.new("UIScale") s.Parent = o return s end
	local rope, sail

	win = Menu.window("Trader", Vector2.new(1290, 720), {
		first = function() return slots[chosen].button end,
		shown = function(yes)
			if yes then
				rope.Position, rope.Rotation = UDim2.fromOffset(455, -420), -5
				Menu.tween(rope, 0.42, { Position = UDim2.fromOffset(455, 372) }, Enum.EasingStyle.Back)
				Menu.tween(rope, 0.75, { Rotation = 0 }, Enum.EasingStyle.Elastic)
				sail.Size = UDim2.fromOffset(410, 0)
				task.delay(0.16, function() sound("cloth", 1, 0.5) Menu.tween(sail, 0.42, { Size = UDim2.fromOffset(410, 610) }, Enum.EasingStyle.Back) end)
				sound("wood", 0.7, 0.6)
				for i, s in slots do
					s.pop.Scale = 0
					task.delay(0.2 + i * 0.045, function() Menu.tween(s.pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end)
				end
				return 0.7
			end
			Menu.tween(rope, 0.24, { Position = UDim2.fromOffset(455, -440), Rotation = 4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Menu.tween(sail, 0.18, { Size = UDim2.fromOffset(410, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			sound("cloth", 1.25, 0.35)
			return 0.25
		end,
	})
	local stage = win.stage
	-- left: the board with six wares
	rope = Instance.new("Frame")
	rope.Name, rope.BackgroundTransparency, rope.AnchorPoint, rope.Size, rope.Position = "Board", 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(910, 635), UDim2.fromOffset(455, 372)
	rope.Parent = stage
	pic(rope, "board", 455, 317, 940, 668, 1)
	local sign = pic(rope, "sign", 455, 22, 520, 122, 5)
	sign.Rotation = -1.2
	local title = words(sign, "The Wreck Trader", 260, 57, 440, 80, 54, SAIL, HEAD, 6)
	local rim = Instance.new("UIStroke") rim.Color, rim.Thickness, rim.Transparency, rim.Parent = Color3.fromRGB(16, 52, 58), 3, 0.15, title

	-- right: the sail with the chosen ware
	sail = Instance.new("Frame")
	sail.Name, sail.BackgroundTransparency, sail.ClipsDescendants, sail.AnchorPoint, sail.Position, sail.Size = "Sail", 1, true, Vector2.new(0.5, 0), UDim2.fromOffset(1090, 96), UDim2.fromOffset(410, 610)
	sail.Parent = stage
	pic(sail, "sail", 205, 300, 410, 585, 1)
	local big = pic(sail, "i1", 205, 150, 228, 228, 3)
	local bigPop = springy(big)
	local name = words(sail, "", 205, 292, 350, 56, 50, INK, HEAD)
	local use = words(sail, "", 205, 354, 350, 76, 29, INK)
	local line = words(sail, "", 205, 432, 340, 66, 28, FADED, HEAD)
	local buy = pic(sail, "button", 205, 520, 318, 92, 3, "ImageButton")
	local buyPop = springy(buy)
	local buyText = words(buy, "", 159, 44, 290, 60, 34, SAIL, TEXT, 5)
	local edge = Instance.new("UIStroke") edge.Color, edge.Thickness, edge.Transparency, edge.Parent = Color3.fromRGB(14, 40, 44), 2.5, 0.2, buyText

	-- top right: the purse
	local purse = pic(stage, "tag", 1030, 46, 214, 80, 6)
	local pursePop = springy(purse)
	pic(purse, "coin", 46, 40, 46, 46, 7)
	local money = words(purse, tostring(coins), 126, 39, 110, 50, 36, INK, TEXT, 7)
	local shut = pic(stage, "close", 1240, 48, 96, 96, 7, "ImageButton")
	local shutPop = springy(shut)

	local function choose(i, quiet)
		local w = wares[i]
		for k, s in slots do s.button.Image = art .. (if k == i then "slotB" else "slot") .. ".png" end
		chosen = i
		big.Image, name.Text, use.Text, line.Text = art .. "i" .. i .. ".png", w.name, w.use, w.line
		local short = w.price - coins
		buyText.Text = if w.owned then "In your bag" elseif short > 0 then `Need {short} more` else `Buy for {w.price}`
		if buyButton then buyButton.set(not w.owned and short <= 0) end
		if not quiet then
			bigPop.Scale = 0.82
			Menu.tween(bigPop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			slots[i].hop()
		end
	end
	local function prices()
		for i, s in slots do
			local w = wares[i]
			s.price.Text = if w.owned then "Yours" else tostring(w.price)
			s.price.TextColor3 = if w.owned then Color3.fromRGB(32, 104, 100) elseif w.price > coins then RED else INK
			s.price.Position, s.price.Size = UDim2.fromOffset(if w.owned then 67 else 84, 26), UDim2.fromOffset(100, 40)
			s.coin.Visible = not w.owned
		end
	end

	for i, w in wares do
		local x, y = 189 + ((i - 1) % 3) * 266, 199 + ((i - 1) // 3) * 250
		local b = pic(rope, "slot", x, y, 226, 226, 2, "ImageButton")
		b.Name = w.name
		local pop = springy(b)
		local icon = pic(b, "i" .. i, 113, 100, 172, 172, 3)
		icon.Rotation = ({ -3, 2, -2, 3, -4, 2 })[i]
		local tag = pic(b, "tag", 156, 197, 134, 52, 4)
		tag.Rotation = ({ 2, -3, 1, -2, 3, -1 })[i]
		local s = { button = b, pop = pop, icon = icon, coin = pic(tag, "coin", 31, 26, 34, 34, 5), price = words(tag, "", 84, 26, 100, 40, 31, INK, TEXT, 5) }
		s.hop = function()
			icon.Position = UDim2.fromOffset(113, 88)
			Menu.tween(icon, 0.35, { Position = UDim2.fromOffset(113, 100) }, Enum.EasingStyle.Bounce)
		end
		slots[i] = s
		Menu.button(b, function(state)
			Menu.tween(pop, 0.12, { Scale = if state == "down" then 0.95 elseif state == "over" then 1.045 else 1 })
			Menu.tween(icon, 0.16, { Size = if state == "over" then UDim2.fromOffset(188, 188) else UDim2.fromOffset(172, 172) }, Enum.EasingStyle.Back)
			b.ImageColor3 = if state == "over" then Color3.new(1, 1, 1) else Color3.fromRGB(232, 226, 220)
			if state == "over" then sound("wood", 1.7, 0.12) end
		end, function() sound("wood", 1.15, 0.4) choose(i) end)
	end

	buyButton = Menu.button(buy, function(state)
		buy.ImageColor3 = if state == "off" then Color3.fromRGB(128, 116, 104) elseif state == "over" then Color3.fromRGB(74, 192, 184) else TEAL
		Menu.tween(buyPop, 0.1, { Scale = if state == "down" then 0.94 elseif state == "over" then 1.04 else 1 })
	end, function()
		local w, at = wares[chosen], chosen
		if w.owned then return end
		if w.price > coins then -- "no" is answered on the button and on the purse, where the reason is
			sound("wood", 0.6, 0.5)
			for k = 1, 5 do task.delay(k * 0.04, function() buy.Rotation = if k == 5 then 0 else (if k % 2 == 0 then 2.5 else -2.5) end) end
			money.TextColor3 = RED
			task.delay(0.5, function() money.TextColor3 = INK end)
			return
		end
		if opts.onBuy and not opts.onBuy(w.name) then return end
		local before = coins
		coins -= w.price
		w.owned = true
		Menu.roll(money, before, coins, 0.55)
		pursePop.Scale = 1.14
		Menu.tween(pursePop, 0.4, { Scale = 1 }, Enum.EasingStyle.Elastic)
		sound("coins", 1, 0.6)
		for k = 1, 7 do -- the price travels from the purse to the button
			local c = pic(stage, "coin", 985 + math.random(-12, 12), 46, 34, 34, 20)
			task.delay(k * 0.035, function()
				Menu.tween(c, 0.34, { Position = UDim2.fromOffset(1090 + math.random(-70, 70), 612), Rotation = math.random(-200, 200) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.wait(0.34) c:Destroy()
			end)
		end
		task.delay(0.5, function()
			prices()
			if chosen == at then choose(at, true) end
			sound("wood", 0.8, 0.7)
			buyPop.Scale = 0.88
			Menu.tween(buyPop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			bigPop.Scale = 1.22
			Menu.tween(bigPop, 0.45, { Scale = 1 }, Enum.EasingStyle.Elastic)
			slots[at].hop()
			if Feel then Feel.play("small") end
		end)
	end)
	Menu.button(shut, function(state)
		Menu.tween(shutPop, 0.12, { Scale = if state == "down" then 0.9 elseif state == "over" then 1.12 else 1 })
		Menu.tween(shut, 0.2, { Rotation = if state == "over" then 8 else 0 })
	end, function() win.close() end)

	-- the sea air never quite stops: only while it is open
	local life = game:GetService("RunService").RenderStepped:Connect(function()
		if not win.isOpen() then return end
		local t = os.clock()
		sail.Rotation = math.sin(t * 0.9) * 0.5
		big.Rotation, big.Position = math.sin(t * 1.3) * 2.2, UDim2.fromOffset(205, 150 + math.sin(t * 1.7) * 4)
	end)
	stage.Destroying:Connect(function() life:Disconnect() end)
	prices() choose(1, true)
	win.choose, win.slots, win.coins = choose, slots, function() return coins end
	return win
end
return Trader
