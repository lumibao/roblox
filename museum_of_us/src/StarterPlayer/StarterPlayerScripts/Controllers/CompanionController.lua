--[[
	CompanionController.lua
	Someone to walk the world with.

	This is a single-player anniversary piece, so the companion exists on your
	client only: no replication cost, no ownership fights, no other player seeing
	her hold your hand badly. She is built from parts (not a rig you have to
	upload), posed with the same Motor6D transforms as your own character, and she
	follows you on foot rather than teleporting.

	Controls
	  H  call her / send her home
	  G  hold hands (only when she is beside you)
	  Y  hug
	  K  sit down together (where you are standing)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local UI = require(ReplicatedStorage.Shared.UI)

local PoseController = require(script.Parent.PoseController)

local CompanionController = {}

local player = Players.LocalPlayer
local model, rootPart
local joints = {}
local holding = false
local hugging = false
local sitting = false
local phase = 0

local SKIN = Color3.fromRGB(226, 190, 164)
local HAIR = Color3.fromRGB(58, 44, 38)
local COAT = Color3.fromRGB(126, 92, 116)

local function makePart(parent, name, size, position, colour, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = colour
	part.Material = Enum.Material.Fabric
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Transparency = transparency or 0
	part.Parent = parent
	return part
end

local function joint(parent, part0, part1, name, c0)
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.Parent = part1
	return motor
end

local function build(origin)
	model = Instance.new("Model")
	model.Name = "Companion"

	rootPart = makePart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), origin + Vector3.new(0, 4, 0), COAT, 1)
	local upper = makePart(model, "UpperTorso", Vector3.new(2.1, 1.7, 1.05), origin + Vector3.new(0, 5.6, 0), COAT)
	local head = makePart(model, "Head", Vector3.new(1.35, 1.35, 1.3), origin + Vector3.new(0, 7.15, 0), SKIN)
	local hair = makePart(model, "Hair", Vector3.new(1.5, 0.7, 1.45), origin + Vector3.new(0, 7.75, -0.05), HAIR)
	local leftArm = makePart(model, "LeftArm", Vector3.new(0.75, 2.5, 0.75), origin + Vector3.new(-1.45, 4.9, 0), COAT)
	local rightArm = makePart(model, "RightArm", Vector3.new(0.75, 2.5, 0.75), origin + Vector3.new(1.45, 4.9, 0), COAT)
	local leftLeg = makePart(model, "LeftLeg", Vector3.new(0.85, 2.6, 0.85), origin + Vector3.new(-0.55, 2.0, 0), Color3.fromRGB(58, 52, 60))
	local rightLeg = makePart(model, "RightLeg", Vector3.new(0.85, 2.6, 0.85), origin + Vector3.new(0.55, 2.0, 0), Color3.fromRGB(58, 52, 60))

	joints = {}
	joints.Waist = joint(model, rootPart, upper, "Waist", CFrame.new(0, 0.7, 0))
	joints.Neck = joint(model, upper, head, "Neck", CFrame.new(0, 1.15, 0))
	joints.LeftShoulder = joint(model, upper, leftArm, "LeftShoulder", CFrame.new(-1.2, 0.5, 0))
	joints.RightShoulder = joint(model, upper, rightArm, "RightShoulder", CFrame.new(1.2, 0.5, 0))
	joints.LeftHip = joint(model, rootPart, leftLeg, "LeftHip", CFrame.new(-0.55, -1.0, 0))
	joints.RightHip = joint(model, rootPart, rightLeg, "RightHip", CFrame.new(0.55, -1.0, 0))

	model.PrimaryPart = rootPart
	model.Parent = Workspace
	return model
end

local function setJoint(name, pitch, yaw, roll)
	local motor = joints[name]
	if motor then
		motor.Transform = CFrame.Angles(math.rad(pitch or 0), math.rad(yaw or 0), math.rad(roll or 0))
	end
end

local function despawn()
	if model then
		model:Destroy()
		model = nil
		rootPart = nil
	end
	holding = false
	sitting = false
	hugging = false
	PoseController.SetInteraction(nil)
end

local function spawn()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	despawn()
	build(root.Position + root.CFrame.RightVector * 4)
end

function CompanionController.Toggle()
	if model then
		despawn()
	else
		spawn()
	end
end

function CompanionController.ToggleHold()
	if not model then
		return
	end
	holding = not holding
	PoseController.SetInteraction(holding and "hold" or nil)
end

function CompanionController.Hug()
	if not model then
		return
	end
	hugging = true
	PoseController.SetInteraction("hug", nil, 2.6)
	task.delay(2.6, function()
		hugging = false
		if holding then
			PoseController.SetInteraction("hold")
		else
			PoseController.SetInteraction(nil)
		end
	end)
end

function CompanionController.ToggleSit()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	sitting = not sitting
	humanoid.Sit = sitting
	if not model then
		return
	end
	if sitting then
		setJoint("LeftHip", -78, 0, 4)
		setJoint("RightHip", -78, 0, -4)
	else
		setJoint("LeftHip", 0, 0, 2)
		setJoint("RightHip", 0, 0, -2)
	end
end

local function step(dt)
	if not model or not rootPart or not model.Parent then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end

	local origin = root.Position
	local current = rootPart.Position
	local distance = (origin - current).Magnitude
	local speed = 0

	local goalPosition
	if hugging then
		goalPosition = origin + root.CFrame.LookVector * 2.6
	elseif holding or sitting then
		goalPosition = origin + root.CFrame.RightVector * 2.6
	elseif distance > 7 then
		goalPosition = origin + root.CFrame.LookVector * 4.5 - root.CFrame.RightVector * 1.5
	else
		goalPosition = current
	end
	if distance > 60 then
		goalPosition = origin + root.CFrame.RightVector * 4
		current = goalPosition
	end

	local target = Vector3.new(goalPosition.X, origin.Y + 0.0, goalPosition.Z)
	local newPosition = current:Lerp(target, math.min(1, dt * 4.2))
	local moved = (newPosition - current).Magnitude
	speed = moved / math.max(dt, 1e-3)

	local faceTarget
	if hugging then
		faceTarget = origin
	elseif holding or sitting then
		faceTarget = origin + root.CFrame.LookVector * 8
	elseif speed > 0.4 then
		faceTarget = newPosition + (newPosition - current).Unit * 4
	else
		faceTarget = origin
	end
	if faceTarget and (faceTarget - newPosition).Magnitude > 0.6 then
		local look = CFrame.lookAt(newPosition + Vector3.new(0, 1.2, 0), faceTarget + Vector3.new(0, 1.2, 0))
		model:PivotTo(look)
	else
		model:PivotTo(CFrame.new(newPosition))
	end

	-- pose
	phase = phase + dt * math.clamp(speed, 0, 20) * 0.5
	if hugging then
		setJoint("Waist", 10, 0, 0)
		setJoint("Neck", -5, 0, 0)
		setJoint("LeftShoulder", -92, -12, 10)
		setJoint("RightShoulder", -92, 12, -10)
	elseif holding then
		setJoint("Waist", 2, -4, 0)
		setJoint("Neck", 0, -6, 0)
		setJoint("RightShoulder", -70, 6, -16)
		setJoint("LeftShoulder", math.sin(os.clock() * 1.3) * 3, 0, 3)
	elseif sitting then
		setJoint("Waist", 4, 0, 0)
		setJoint("Neck", 6, 0, 0)
		setJoint("LeftShoulder", -4, 0, 6)
		setJoint("RightShoulder", -4, 0, -6)
	elseif speed > 0.3 then
		setJoint("LeftHip", math.sin(phase) * 30, 0, 0)
		setJoint("RightHip", -math.sin(phase) * 30, 0, 0)
		setJoint("LeftShoulder", -math.sin(phase) * 18, 0, 3)
		setJoint("RightShoulder", math.sin(phase) * 18, 0, -3)
		setJoint("Waist", 2, math.cos(phase) * 5, 0)
	else
		local breathe = math.sin(os.clock() * 1.5) * 0.8
		setJoint("Waist", breathe, math.sin(os.clock() * 0.6) * 1.2, 0)
		setJoint("Neck", 2 + breathe, 0, 0)
		setJoint("LeftShoulder", 0, 0, 3)
		setJoint("RightShoulder", 0, 0, -3)
		setJoint("LeftHip", 0, 0, 2)
		setJoint("RightHip", 0, 0, -2)
	end
end

function CompanionController.IsWithYou()
	return model ~= nil
end

function CompanionController.Init()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.H then
			CompanionController.Toggle()
		elseif input.KeyCode == Enum.KeyCode.G and model then
			CompanionController.ToggleHold()
		elseif input.KeyCode == Enum.KeyCode.Y and model then
			CompanionController.Hug()
		elseif input.KeyCode == Enum.KeyCode.K then
			CompanionController.ToggleSit()
		end
	end)
	player.CharacterAdded:Connect(function()
		despawn()
	end)
	task.spawn(function()
		while true do
			local dt = RunService.RenderStepped:Wait()
			local ok, err = pcall(step, dt)
			if not ok then
				warn("[Museum] companion step failed: " .. tostring(err))
				task.wait(0.5)
			end
		end
	end)
end

return CompanionController
