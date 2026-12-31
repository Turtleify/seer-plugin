--!strict
-- The part of a menu nobody sees: fits any screen, one window at a time, button states for mouse, touch and controller, clean closing.
-- It draws nothing. Shapes, pictures, colours and movement belong to the game (see Trader.luau for a finished example).
local Tween, Gui, Input, Run = game:GetService("TweenService"), game:GetService("GuiService"), game:GetService("UserInputService"), game:GetService("RunService")
local Menu = {}

export type Window = { stage: Frame, open: () -> (), close: () -> (), isOpen: () -> boolean, destroy: () -> () }

local function tween(o: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, way: Enum.EasingDirection?): Tween
	local t = Tween:Create(o, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, way or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
Menu.tween = tween

-- design: the size you draw at. Everything inside 'stage' uses plain pixels of that size.
-- opts.shown(true/false): your own opening and closing movement; returns how many seconds it takes. opts.first: button a controller starts on.
function Menu.window(name: string, design: Vector2, opts: { shown: ((boolean) -> number)?, first: (() -> GuiObject?)?, dim: number? }): Window
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.Enabled, gui.DisplayOrder = name, false, false, 50
	gui.ZIndexBehavior, gui.ScreenInsets = Enum.ZIndexBehavior.Sibling, Enum.ScreenInsets.CoreUISafeInsets
	local back = Instance.new("ScreenGui") -- the darkened world fills the whole glass, also under a notch
	back.Name, back.ResetOnSpawn, back.Enabled, back.DisplayOrder, back.ScreenInsets = name .. "Back", false, false, 49, Enum.ScreenInsets.None
	local shade = Instance.new("Frame")
	shade.Size, shade.BackgroundColor3, shade.BackgroundTransparency, shade.BorderSizePixel, shade.Active = UDim2.fromScale(1, 1), Color3.fromRGB(8, 14, 20), 1, 0, true
	shade.Parent = back
	local stage = Instance.new("Frame")
	stage.Name, stage.BackgroundTransparency, stage.AnchorPoint, stage.Position = "Stage", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	stage.Size, stage.SelectionGroup = UDim2.fromOffset(design.X, design.Y), true
	for _, side in { "SelectionBehaviorUp", "SelectionBehaviorDown", "SelectionBehaviorLeft", "SelectionBehaviorRight" } do (stage :: any)[side] = Enum.SelectionBehavior.Stop end
	local scale = Instance.new("UIScale")
	scale.Parent = stage
	stage.Parent = gui
	local function fit()
		local room = gui.AbsoluteSize
		local small = workspace.CurrentCamera.ViewportSize.Y < 480 -- a phone needs the strip beside Roblox's own buttons too: put nothing to press in the top left
		local want = if small then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.CoreUISafeInsets
		if gui.ScreenInsets ~= want then gui.ScreenInsets = want room = gui.AbsoluteSize end
		if room.X > 0 then scale.Scale = math.min(room.X * 0.97 / design.X, room.Y * 0.97 / design.Y, 1.6) end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local open, turn, before = false, 0, nil :: GuiObject?
	local links: { RBXScriptConnection } = {}
	local win = {} :: any
	win.stage, win.isOpen = stage, function() return open end
	function win.open()
		if open then return end
		open, turn = true, turn + 1
		before = Gui.SelectedObject
		gui.Enabled, back.Enabled = true, true
		Gui.TouchControlsEnabled = false
		fit()
		tween(shade, 0.25, { BackgroundTransparency = opts.dim or 0.45 })
		if opts.shown then opts.shown(true) end
		if Input.PreferredInput == Enum.PreferredInput.Gamepad and opts.first then Gui.SelectedObject = opts.first() end
		table.insert(links, Input.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.ButtonB then win.close() end end))
	end
	function win.close()
		if not open then return end
		open, turn = false, turn + 1
		for _, l in links do l:Disconnect() end
		table.clear(links)
		Gui.TouchControlsEnabled = true
		Gui.SelectedObject = if before and before:IsDescendantOf(game) and before.Visible then before else nil
		tween(shade, 0.18, { BackgroundTransparency = 1 })
		local mine, seconds = turn, if opts.shown then opts.shown(false) else 0
		task.delay(seconds, function() if turn == mine then gui.Enabled, back.Enabled = false, false end end) -- opened again meanwhile? leave it
	end
	function win.destroy()
		win.close()
		gui:Destroy() back:Destroy()
	end
	local home = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	back.Parent, gui.Parent = home, home
	return win
end

-- look(state): "rest" | "over" | "down" | "off". Mouse, finger and controller all lead to the same four.
function Menu.button(b: GuiButton, look: (string) -> (), act: () -> ()): { set: (boolean) -> () }
	local on, over, down = true, false, false
	b.AutoButtonColor, b.SelectionImageObject = false, Menu.nothing
	local function show() look(if not on then "off" elseif down then "down" elseif over then "over" else "rest") end
	b.MouseEnter:Connect(function() if Input.PreferredInput ~= Enum.PreferredInput.Touch then over = true show() end end)
	b.MouseLeave:Connect(function() over, down = false, false show() end)
	b.SelectionGained:Connect(function() over = true show() end)
	b.SelectionLost:Connect(function() over, down = false, false show() end)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA then down = true show() end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA then down = false show() end
	end)
	b.Activated:Connect(act) -- also when off: a "no" deserves an answer too
	show()
	return { set = function(yes) if on ~= yes then on = yes show() end end }
end
local nothing = Instance.new("Frame") -- your 'over' look shows the focus, so the blue box is not needed
nothing.BackgroundTransparency, nothing.BorderSizePixel = 1, 0
Menu.nothing = nothing

local rolling: { [TextLabel]: number } = {}
function Menu.roll(label: TextLabel, from: number, to: number, seconds: number?)
	local id = (rolling[label] or 0) + 1
	rolling[label] = id
	local t0, len = os.clock(), seconds or 0.5
	task.spawn(function()
		repeat
			local k = math.min((os.clock() - t0) / len, 1)
			label.Text = tostring(math.round(from + (to - from) * (1 - (1 - k) ^ 3)))
			Run.RenderStepped:Wait()
		until k >= 1 or rolling[label] ~= id
	end)
end

return Menu
