-- PLUMBING ONLY, far below the bar: it shows where things go in, not how an effect should look. Design yours with the vfx skill.
-- Each event of a clip, (time, "cut", label, blade, from, to), calls events.cut(label, blade, from, to). K = Toolkit.luau, F = the player (functions F.* in Player.client.luau).
return function(K, F)
	local M = { events = {} }
	function M.events.cut(_, blade, from, to) -- the event stands at the START of the swing, so the trail is there with the blade
		local path = F.sweep(blade, from, to, 12) -- where the blade really goes
		local home = F.root.CFrame
		for i, p in path do
			K.at(p.t - from, function() K.emit({ at = home * p.tip, n = 1, life = { 0.2, 0.3 }, size = 0.5, speed = { 0, 0 }, color = Color3.fromRGB(255, 226, 170), glow = 1 }) end)
		end
		K.at(to - from, function() F.hit(1) end) -- strikes, shakes and freezes a moment by itself; add marks, dust and sound here
	end
	function M.struck(_, point, _, away) K.emit({ at = point, dir = away, n = 8, life = { 0.2, 0.35 }, size = 0.3, speed = { 8, 16 }, color = Color3.fromRGB(255, 226, 170), glow = 1 }) end
	function M.footfall() K.cue("step", F.feet(), 0.3) end
	-- also: M.preload() draws shapes while the game loads, M.step(dt, real) every frame, M.state(name), M.clean()
	return M
end
