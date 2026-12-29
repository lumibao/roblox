--[[
	PoseController.lua
	Custom character animation, keyed in code instead of uploaded.

	Roblox ships a default animation set that is cheerful and completely wrong for
	this place, so this controller switches the default track off and drives the
	R15 Motor6D joints itself, every frame:

	    idle      breathing, a slow weight shift, hands not quite still
	    walk      a real gait: hips and shoulders in counter-rotation, knees
	              extending on the way through, elbows following the arms
	    run       the same cycle, faster and deeper
	    sit       knees folded, hands on thighs, head down a little
	    hold      one arm out and level, the other relaxed — for holding hands
	    hug       both arms forward and up, spine leaned in, head tilted
	    look      neck and waist turn toward whoever is being looked at

	Nothing is uploaded, so nothing can fail moderation and there is no asset id
	to lose. The trade-off is honestly documented: this is procedural animation,
	not keyframed by hand in a DCC tool.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local PoseController = {}

local player = Players.LocalPlayer
local character, humanoid, rootPart
local joints = {}
local base = {}
local phase = 0
local blinkPhase = 0

local interaction = { name = nil, until_ = 0, target = nil }
local lookAt = nil

local JOINT_NAMES = { "Neck", "Waist", "LeftHip", "RightHip", "LeftShoulder",
	"RightShoulder", "LeftKnee", "RightKnee", "LeftElbow", "RightElbow" }

local function findJoints(model)
	joints = {}
	base = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			joints[descendant.Name] = descendant
			base[descendant.Name] = descendant.C0
		end
	end
end

local function disableDefaultAnimation()
	local playerScripts = player:FindFirstChild("PlayerScripts")
	local animate = playerScripts and playerScripts:FindFirstChild("Animate")
	if animate and animate:IsA("BaseScript") then
		animate.Disabled = true
	end
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			pcall(function()
				track:Stop(0)
			end)
		end
	end
end

local function set(name, pitch, yaw, roll)
	local joint = joints[name]
	if not joint then
		return
	end
	joint.Transform = CFrame.Angles(math.rad(pitch or 0), math.rad(yaw or 0), math.rad(roll or 0))
end

local function approach(current, goal_, rate, dt)
	return current + (goal_ - current) * math.min(1, rate * dt)
end

-- smoothed state so nothing snaps between two frames
local blend = { lean = 0, armR = 0, armL = 0, neck = 0, knee = 0 }

local function poseIdle(dt, t)
	local breathe = math.sin(t * 1.6) * 0.8
	local shift = math.sin(t * 0.7) * 1.2
	set("Waist", breathe, shift * 0.4, 0)
	set("Neck", 2 + breathe * 0.4, shift * 0.6, 0)
	set("LeftShoulder", 0, 0, approach(blend.armL, 2, 6, dt))
	set("RightShoulder", 0, 0, -approach(blend.armR, 2, 6, dt))
	set("LeftHip", 0, 0, 1.5)
	set("RightHip", 0, 0, -1.5)
	set("LeftElbow", 0, 0, 6)
	set("RightElbow", 0, 0, -6)
	set("LeftKnee", 0, 0, 0)
	set("RightKnee", 0, 0, 0)
	return breathe
end

local function poseWalk(dt, t, speed, running)
	local stride = running and 1.35 or 1.0
	phase = phase + dt * (running and 11.0 or 7.4) * math.clamp(speed / 16, 0.35, 1.6)
	local swing = math.sin(phase) * 34 * stride
	local counter = math.cos(phase) * 7 * stride
	set("LeftHip", swing, 0, 0)
	set("RightHip", -swing, 0, 0)
	set("LeftKnee", math.max(0, -swing) * 0.9, 0, 0)
	set("RightKnee", math.max(0, swing) * 0.9, 0, 0)
	set("LeftShoulder", -swing * 0.55, 0, 3)
	set("RightShoulder", swing * 0.55, 0, -3)
	set("LeftElbow", -12 - math.max(0, swing) * 0.25, 0, 6)
	set("RightElbow", -12 - math.max(0, -swing) * 0.25, 0, -6)
	set("Waist", 3 + math.sin(phase * 2) * 1.5, counter, 0)
	set("Neck", 1, -counter * 0.5, 0)
end

local function poseSit(dt, t)
	local breathe = math.sin(t * 1.1) * 0.6
	set("LeftHip", -78, 0, 4)
	set("RightHip", -78, 0, -4)
	set("LeftKnee", 76, 0, 0)
	set("RightKnee", 76, 0, 0)
	set("Waist", 4 + breathe, 0, 0)
	set("Neck", 4 + breathe * 0.5, 0, 0)
	set("LeftShoulder", 4, 0, 6)
	set("RightShoulder", 4, 0, -6)
	set("LeftElbow", 34, 0, 8)
	set("RightElbow", 34, 0, -8)
end

local function poseInteraction(dt, t)
	local name = interaction.name
	if name == "hold" then
		set("RightShoulder", 74, -8, -14)
		set("RightElbow", 8, 0, -4)
		set("LeftShoulder", math.sin(t * 1.3) * 3, 0, 4)
		set("LeftElbow", 10, 0, 6)
		set("Waist", 2, -4, 0)
		set("Neck", 1, -8, 0)
	elseif name == "hug" then
		local lean = 10
		set("Waist", lean, 0, 0)
		set("Neck", -6, 0, 0)
		set("LeftShoulder", 96, 14, 8)
		set("RightShoulder", 96, -14, -8)
		set("LeftElbow", 42, 0, 26)
		set("RightElbow", 42, 0, -26)
		set("LeftHip", 2, 0, 3)
		set("RightHip", -2, 0, -3)
	end
end

local function lookToward(target)
	if not target then
		return
	end
	local neck = joints.Neck
	if not neck then
		return
	end
	local head = neck.Part1
	if not head then
		return
	end
	local to = target - head.Position
	if to.Magnitude < 0.1 then
		return
	end
	local flat = Vector3.new(to.X, 0, to.Z)
	local yaw = math.deg(math.atan2(-flat.X, -flat.Z))
	local pitch = math.deg(math.atan2(to.Y, flat.Magnitude))
	local joint = joints.Neck
	joint.Transform = CFrame.Angles(math.rad(math.clamp(pitch, -18, 18)), math.rad(math.clamp(yaw, -55, 55)), 0) * joint.Transform
end

function PoseController.SetInteraction(name, target, seconds)
	interaction.name = name
	interaction.target = target
	interaction.until_ = seconds and (os.clock() + seconds) or 0
end

function PoseController.LookAt(position)
	lookAt = position
end

function PoseController.Character()
	return character
end

local function step()
	local dt = RunService.RenderStepped:Wait()
	if not character or not character.Parent then
		return
	end
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local t = os.clock()
	if interaction.until_ > 0 and t > interaction.until_ then
		interaction.name = nil
		interaction.until_ = 0
	end

	if interaction.name then
		poseInteraction(dt, t)
	elseif humanoid.Sit then
		poseSit(dt, t)
	else
		local speed = humanoid.MoveDirection.Magnitude * (humanoid.WalkSpeed or 16)
		if speed > 1.2 then
			poseWalk(dt, t, speed, (humanoid.WalkSpeed or 16) > 20)
		else
			poseIdle(dt, t)
		end
	end

	if lookAt then
		lookToward(lookAt)
	end
end

function PoseController.Attach(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid", 10)
	rootPart = character:WaitForChild("HumanoidRootPart", 10)
	findJoints(character)
	disableDefaultAnimation()
end

function PoseController.Init()
	if player.Character then
		task.spawn(PoseController.Attach, player.Character)
	end
	player.CharacterAdded:Connect(function(newCharacter)
		task.wait(0.2)
		PoseController.Attach(newCharacter)
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(step)
			if not ok then
				warn("[Museum] pose step failed: " .. tostring(err))
				task.wait(0.5)
			end
		end
	end)
end

return PoseController
