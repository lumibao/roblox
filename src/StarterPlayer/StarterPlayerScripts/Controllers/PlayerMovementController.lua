--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Responsive Anime-RPG Player Locomotion, Sprint Stamina, Starlight Glide, & Mount Riding Controller
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimationController = require(script.Parent:WaitForChild("AnimationController"))

local BASE_WALK_SPEED = 17
local BASE_SPRINT_SPEED = 27
local MAX_STAMINA = 100

local PlayerMovementController = {}
PlayerMovementController.Stamina = MAX_STAMINA
PlayerMovementController.MaxStamina = MAX_STAMINA
PlayerMovementController.IsSprinting = false
PlayerMovementController.ControlsEnabled = true
PlayerMovementController._doubleJumped = false
PlayerMovementController._cameraFovOwnedByPhoto = false

function PlayerMovementController.SetControlsEnabled(enabled: boolean)
    PlayerMovementController.ControlsEnabled = enabled
    if not enabled then
        PlayerMovementController.IsSprinting = false
        AnimationController.SetSprinting(false)
    end
    local player = Players.LocalPlayer
    local hum = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        if not enabled then
            hum.WalkSpeed = 0
            hum.JumpPower = 0
        else
            hum.WalkSpeed = BASE_WALK_SPEED
            hum.JumpPower = 54
        end
    end
end

function PlayerMovementController.SetPhotoCameraActive(active: boolean)
    PlayerMovementController._cameraFovOwnedByPhoto = active
end

function PlayerMovementController.SetSprintInput(active: boolean)
    if not PlayerMovementController.ControlsEnabled then
        PlayerMovementController.IsSprinting = false
        AnimationController.SetSprinting(false)
        return
    end
    if active and PlayerMovementController.Stamina > 8 then
        PlayerMovementController.IsSprinting = true
    else
        PlayerMovementController.IsSprinting = false
    end
    AnimationController.SetSprinting(PlayerMovementController.IsSprinting)
end

function PlayerMovementController.Init()
    local player = Players.LocalPlayer

    -- Bind Sprint (LeftShift on PC, ButtonL3 on Gamepad)
    ContextActionService:BindAction("AsteriaSprint", function(_actionName, inputState)
        if inputState == Enum.UserInputState.Begin then
            PlayerMovementController.SetSprintInput(true)
        elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
            PlayerMovementController.SetSprintInput(false)
        end
        return Enum.ContextActionResult.Pass
    end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

    -- Starlight Double-Jump / Soft Astral Leap
    UserInputService.JumpRequest:Connect(function()
        if not PlayerMovementController.ControlsEnabled then
            return
        end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not char or not hum or not hrp then
            return
        end

        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Freefall and not PlayerMovementController._doubleJumped and PlayerMovementController.Stamina >= 15 then
            PlayerMovementController._doubleJumped = true
            PlayerMovementController.Stamina = math.max(0, PlayerMovementController.Stamina - 15)
            hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 52, hrp.AssemblyLinearVelocity.Z)
            AnimationController.PlayClipOnModel(char, "Player_Jump", 0.1)
        end
    end)

    RunService.RenderStepped:Connect(function(dt)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not char or not hum or not hrp then
            return
        end

        if hum.FloorMaterial ~= Enum.Material.Air then
            PlayerMovementController._doubleJumped = false
        end

        if not PlayerMovementController.ControlsEnabled then
            return
        end

        local speedBuff = tonumber(char:GetAttribute("SpeedBuffMultiplier")) or 1.0
        local stamBuff = tonumber(char:GetAttribute("StaminaBuffMultiplier")) or 1.0

        local moveMag = hum.MoveDirection.Magnitude
        if PlayerMovementController.IsSprinting and moveMag > 0.1 and PlayerMovementController.Stamina > 0 then
            PlayerMovementController.Stamina = math.max(0, PlayerMovementController.Stamina - dt * 16)
            if PlayerMovementController.Stamina <= 0.5 then
                PlayerMovementController.SetSprintInput(false)
            end
            hum.WalkSpeed = BASE_SPRINT_SPEED * speedBuff
        else
            PlayerMovementController.Stamina = math.min(MAX_STAMINA, PlayerMovementController.Stamina + dt * 22 * stamBuff)
            hum.WalkSpeed = BASE_WALK_SPEED * speedBuff
        end

        -- Mount gallop boost when riding Astral Lumina Stag
        if char:GetAttribute("RidingMount") == true then
            local seat = hum.SeatPart
            if seat and seat:IsA("VehicleSeat") then
                seat.MaxSpeed = if PlayerMovementController.IsSprinting then 68 * speedBuff else 46 * speedBuff
            end
        end

        -- Subtle sprint FOV feel (only when camera is in standard Custom gameplay mode)
        local cam = Workspace.CurrentCamera
        if cam and cam.CameraType == Enum.CameraType.Custom and not PlayerMovementController._cameraFovOwnedByPhoto then
            local targetFov = if PlayerMovementController.IsSprinting and moveMag > 0.1 then 76 else 70
            cam.FieldOfView = cam.FieldOfView + (targetFov - cam.FieldOfView) * math.clamp(dt * 8, 0, 1)
        end
    end)
end

return PlayerMovementController
