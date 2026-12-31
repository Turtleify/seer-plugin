-- A baked clip -> a KeyframeSequence, so it can be uploaded and seen by every player.
--   local Convert = require(ToAnimation)       clipModule = a child of the packed script's Clips folder
--   local sequence = Convert(clipModule, { priority = Enum.AnimationPriority.Action, step = 2 })     step 2 = every second frame
-- Look first, without uploading (Studio only):
--   game:GetService("AnimationClipProvider"):RegisterAnimationClip(sequence)   gives an id for a test Animation
-- Upload, only after the user agreed, in Edit:
--   game:GetService("AssetService"):CreatePlatformContentAsync(sequence, Enum.AssetType.Animation, { Name = "MyGame Slash 1" }).Uri
-- The weapon and the travel (clip.mv) are not in it: weld the weapon to the hand, move the character by script. An event list comes along as markers.
local Decode, Http = game:GetService("EncodingService"), game:GetService("HttpService")
local TREE = { -- part, its joint's place in a frame, parts below
	{ "LowerTorso", 1, { { "UpperTorso", 2, { { "Head", 3, {} },
		{ "RightUpperArm", 4, { { "RightLowerArm", 5, { { "RightHand", 6, {} } } } } },
		{ "LeftUpperArm", 7, { { "LeftLowerArm", 8, { { "LeftHand", 9, {} } } } } } } },
		{ "RightUpperLeg", 10, { { "RightLowerLeg", 11, { { "RightFoot", 12, {} } } } } },
		{ "LeftUpperLeg", 13, { { "LeftLowerLeg", 14, { { "LeftFoot", 15, {} } } } } } } },
}
return function(module, options)
	options = options or {}
	local raw = require(module)
	local clip = Http:JSONDecode(raw.info)
	local data = Decode:Base64Decode(buffer.fromstring(raw.data))
	local frames = buffer.len(data) // 126
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name, sequence.Loop, sequence.Priority = module.Name, clip.loop, options.priority or Enum.AnimationPriority.Action
	local step = options.step or 2
	local function add(f)
		local function n(i, s) return buffer.readi16(data, (f * 63 + i) * 2) / s end
		local key = Instance.new("Keyframe")
		key.Time = f / clip.fps
		local function pose(node, parent)
			local p, i = Instance.new("Pose"), node[2] * 3 - 3
			local v = Vector3.new(n(i, 1e4), n(i + 1, 1e4), n(i + 2, 1e4))
			local turn = if v.Magnitude > 1e-6 then CFrame.fromAxisAngle(v.Unit, v.Magnitude) else CFrame.identity
			if node[2] == 1 then turn += Vector3.new(n(45, 800), n(46, 800), n(47, 800)) end
			p.Name, p.CFrame, p.EasingStyle, p.Parent = node[1], turn, Enum.PoseEasingStyle.Linear, parent
			for _, below in node[3] do pose(below, p) end
		end
		local root = Instance.new("Pose")
		root.Name, root.Weight, root.Parent = "HumanoidRootPart", 0, key
		for _, node in TREE do pose(node, root) end
		for _, e in clip.events or {} do
			if math.abs(e[1] - key.Time) <= step / clip.fps / 2 then
				local mark = Instance.new("KeyframeMarker")
				mark.Name, mark.Parent = tostring(e[2]), key
			end
		end
		key.Parent = sequence
	end
	for f = 0, frames - 2, step do add(f) end
	add(frames - 1)
	return sequence
end
