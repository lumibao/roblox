--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    StarterCharacter Material-Aware Footsteps & Smooth Climbing/Swimming Polish
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local character = script.Parent
local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
local hrp = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
if not humanoid or not hrp then
    return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioRegistry = require(Shared:WaitForChild("AudioRegistry"))

local stepSound = Instance.new("Sound")
stepSound.Name = "AsteriaFootstep"
stepSound.SoundId = AudioRegistry.VerifiedEngineSounds.Footstep
stepSound.Volume = 0.22
stepSound.RollOffMaxDistance = 45
stepSound.Parent = hrp

local MATERIAL_PITCH: { [Enum.Material]: number } = {
    [Enum.Material.Grass] = 0.82,
    [Enum.Material.LeafyGrass] = 0.80,
    [Enum.Material.Sand] = 0.74,
    [Enum.Material.Snow] = 0.70,
    [Enum.Material.Wood] = 0.96,
    [Enum.Material.WoodPlanks] = 0.94,
    [Enum.Material.Marble] = 1.18,
    [Enum.Material.Glass] = 1.32,
    [Enum.Material.Ice] = 1.26,
    [Enum.Material.Cobblestone] = 1.06,
}

local stepAccum = 0
RunService.Heartbeat:Connect(function(dt)
    if not character.Parent then
        return
    end
    local vel = hrp.AssemblyLinearVelocity
    local flat = Vector3.new(vel.X, 0, vel.Z).Magnitude
    local floorMat = humanoid.FloorMaterial

    if floorMat ~= Enum.Material.Air and flat > 1.5 and not humanoid.Sit then
        local cadence = math.clamp(11 / math.max(8, flat), 0.24, 0.52)
        stepAccum += dt
        if stepAccum >= cadence then
            stepAccum = 0
            stepSound.PlaybackSpeed = (MATERIAL_PITCH[floorMat] or 1.0) * (0.96 + math.random() * 0.08)
            stepSound:Play()
        end
    else
        stepAccum = 0
    end
end)
