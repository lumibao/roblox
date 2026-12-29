--[[
	RigService.lua
	Plays the pose clips from Shared/Poses.lua on the character rigs placed in
	the world, on the server, so every player sees the same performance.

	Rigs are found by the TYRig attribute written by the place generator
	(Workspace.ThreeYears.World.Characters.*). Each rig keeps its own track:
	the clip it is playing, when it started, and the pose it is blending from.

	Performance
	-----------
	A rig is only sampled while a player is within HOT_RADIUS studs, and the
	hot set is refreshed twice a second rather than every frame. Rigs outside
	the radius keep the last pose they were given, which is invisible to the
	player and costs nothing.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Poses = require(game:GetService("ReplicatedStorage").Shared.Poses)
local PoseEngine = require(game:GetService("ReplicatedStorage").Shared.PoseEngine)
local StoryData = require(game:GetService("ReplicatedStorage").Shared.StoryData)

local RigService = {}

local HOT_RADIUS = 260
local HOT_REFRESH = 0.5

local tracks = {}      -- rigName -> track table
local rigModels = {}   -- rigName -> Model
local hotRigs = {}     -- rigName -> true
local hotTimer = 0
local started = false

local function findRigs()
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant:IsA("Model") and descendant:GetAttribute("TYRig") == true then
			rigModels[descendant.Name] = descendant
		end
	end
	local count = 0
	for _ in pairs(rigModels) do
		count = count + 1
	end
	return count
end

local function refreshHotRigs()
	hotRigs = {}
	local playerPositions = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(playerPositions, root.Position)
		end
	end
	if #playerPositions == 0 then
		return
	end
	for name, model in pairs(rigModels) do
		local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		if primary then
			local position = primary.Position
			for _, playerPosition in ipairs(playerPositions) do
				if (position - playerPosition).Magnitude <= HOT_RADIUS then
					hotRigs[name] = true
					break
				end
			end
		end
	end
end

function RigService.Init()
	local count = findRigs()
	refreshHotRigs()

	-- Give every rig its resting performance so nobody stands in a T-pose.
	for _, chapter in ipairs(StoryData.Chapters) do
		for _, cast in ipairs(chapter.cast or {}) do
			RigService.Play(cast.rig, cast.clip, { blend = 0, loop = true })
		end
	end

	RunService.Heartbeat:Connect(function(delta)
		RigService.Update(delta)
	end)

	started = true
	print(string.format("[ThreeYears] RigService online with %d rigs.", count))
	return count
end

function RigService.GetRig(name)
	if rigModels[name] then
		return rigModels[name]
	end
	local world = Workspace:FindFirstChild("ThreeYears")
	if not world then
		return nil
	end
	local found = world:FindFirstChild(name, true)
	if found and found:IsA("Model") then
		rigModels[name] = found
		return found
	end
	return nil
end

function RigService.Play(rigName, clipName, options)
	options = options or {}
	local model = RigService.GetRig(rigName)
	if not model then
		warn("[ThreeYears] RigService could not find rig '" .. tostring(rigName) .. "'")
		return false
	end
	local clip = Poses.Get(clipName)
	if not Poses.Exists(clipName) then
		return false
	end
	local existing = tracks[rigName]
	local blendFromPose = nil
	if existing and (options.blend or 0) > 0 then
		blendFromPose = existing.lastPose
	end
	tracks[rigName] = {
		rigName = rigName,
		model = model,
		clip = clip,
		clipName = clipName,
		startTime = os.clock(),
		looped = (options.loop ~= false) and clip.looped,
		blendFrom = blendFromPose,
		blendStart = os.clock(),
		blendDuration = options.blend or 0.35,
		lastPose = nil,
		speed = options.speed or 1,
	}
	return true
end

function RigService.Stop(rigName)
	tracks[rigName] = nil
end

function RigService.Update(delta)
	if not started then
		return
	end
	hotTimer = hotTimer + delta
	if hotTimer >= HOT_REFRESH then
		hotTimer = 0
		refreshHotRigs()
	end

	local now = os.clock()
	for rigName, track in pairs(tracks) do
		if hotRigs[rigName] then
			local model = track.model
			if model and model.Parent then
				local elapsed = (now - track.startTime) * track.speed
				local pose = PoseEngine.Sample(track.clip, elapsed)

				if track.blendFrom and track.blendDuration > 0 then
					local weight = math.clamp((now - track.blendStart) / track.blendDuration, 0, 1)
					pose = PoseEngine.Blend(track.blendFrom, pose, PoseEngine.Ease("Sine", weight))
					if weight >= 1 then
						track.blendFrom = nil
					end
				end

				track.lastPose = pose
				local joints = PoseEngine.CollectJoints(model)
				PoseEngine.Apply(model, pose, joints)
			end
		end
	end
end

-- Plays every cue from StoryData.RigCues for a chapter, scheduled by `at`.
function RigService.PlayChapterCues(chapterId)
	local cues = StoryData.RigCues[chapterId]
	if not cues then
		return
	end
	for _, cue in ipairs(cues) do
		local delay = cue.at or 0
		task.delay(delay, function()
			RigService.Play(cue.rig, cue.clip, { blend = cue.blend or 0.6, loop = cue.loop })
		end)
	end
end

-- Plays a bare cue list (used by the finale).
function RigService.PlayCueList(cues)
	for _, cue in ipairs(cues or {}) do
		task.delay(cue.at or 0, function()
			RigService.Play(cue.rig, cue.clip, { blend = cue.blend or 0.8, loop = cue.loop })
		end)
	end
end

-- Dev helper: cycles a clip on one rig, used by the Studio tuning tool.
function RigService.PreviewClip(rigName, clipName)
	return RigService.Play(rigName, clipName, { blend = 0.4, loop = true })
end

function RigService.RigNames()
	local names = {}
	for name in pairs(rigModels) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return RigService
