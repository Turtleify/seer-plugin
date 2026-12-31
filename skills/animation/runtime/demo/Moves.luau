-- What there is. Clips are found by name: S_Stance (needed), S_Run, S_Air, S_Idle, S_Block, S_Dash, S_A1, S_A2 .. (the combo), S_Charge + S_Release.
-- A clip that is not there falls back to the stance.
return {
	prefix = "S",
	speed = 18, -- studs a second for a normal body
	blades = { m = { weapon = "main", tip = Vector3.new(0, 2.6, 0), inner = Vector3.new(0, 0.8, 0) } }, -- seen from the grip; F.tip("m"), F.sweep("m", ..)
	glow = { off = Color3.fromRGB(150, 160, 190), on = Color3.new(1, 1, 1) }, -- pieces called ..edge or ..glow
	-- uploaded = { S_A1 = "rbxassetid://.." }, -- from ToAnimation.luau: then every player sees the moves
	help = "Click: thrust",
}
