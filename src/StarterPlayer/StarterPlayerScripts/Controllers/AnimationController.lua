--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Dual-Mode Character, Companion (Hatsuki), NPC, Expression, & Synchronized Pair Animation Controller
    ------------------------------------------------------------------------------------------------------------
    - Registers real embedded `KeyframeSequence` assets via `KeyframeSequenceProvider` in Roblox Studio
      AND runs a real-time `RunService.Stepped` hierarchical `Motor6D.Transform` Pose Evaluator with smooth
      priority & weight crossfading so all 42 custom animations animate cleanly on R15 rigs in EVERY environment!
]]

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimationRegistry = require(Shared:WaitForChild("AnimationRegistry"))

type ActiveRigTrack = {
    ClipId: string,
    Elapsed: number,
    Weight: number,
    TargetWeight: number,
    FadeRate: number,
    PriorityOrder: number,
    Looped: boolean,
    Duration: number,
}

type ManagedRig = {
    Model: Model,
    Motors: { [string]: Motor6D },
    Tracks: { [string]: ActiveRigTrack },
    AnimatorTracks: { [string]: AnimationTrack },
    Expression: string,
}

local PRIORITY_RANK: { [Enum.AnimationPriority]: number } = {
    [Enum.AnimationPriority.Core] = 0,
    [Enum.AnimationPriority.Idle] = 1,
    [Enum.AnimationPriority.Movement] = 2,
    [Enum.AnimationPriority.Action] = 3,
    [Enum.AnimationPriority.Action2] = 4,
    [Enum.AnimationPriority.Action3] = 5,
    [Enum.AnimationPriority.Action4] = 6,
}

local JOINT_TO_MOTOR_PART1 = {
    LowerTorso = "LowerTorso",
    UpperTorso = "UpperTorso",
    Head = "Head",
    LeftUpperArm = "LeftUpperArm",
    LeftLowerArm = "LeftLowerArm",
    LeftHand = "LeftHand",
    RightUpperArm = "RightUpperArm",
    RightLowerArm = "RightLowerArm",
    RightHand = "RightHand",
    LeftUpperLeg = "LeftUpperLeg",
    LeftLowerLeg = "LeftLowerLeg",
    LeftFoot = "LeftFoot",
    RightUpperLeg = "RightUpperLeg",
    RightLowerLeg = "RightLowerLeg",
    RightFoot = "RightFoot",
}

local AnimationController = {}
AnimationController._rigs = {} :: { [Model]: ManagedRig }
AnimationController._studioRegisteredHashes = {} :: { [string]: string }
AnimationController._playerLocomotionState = "Player_Idle_Breath"
AnimationController._playerOverrideClip = nil :: string?
AnimationController._playerOverrideEndsAt = 0
AnimationController._sprinting = false

local function poseSpecToCFrame(spec: AnimationRegistry.JointPoseSpec?): CFrame
    if not spec then
        return CFrame.identity
    end
    local pos = spec.Pos or Vector3.zero
    local rot = spec.RotDeg or Vector3.zero
    return CFrame.new(pos) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

local function sampleClipJointCFrame(clip: AnimationRegistry.CustomClipSpec, jointName: string, t: number): CFrame?
    local kfs = clip.Keyframes
    if #kfs == 0 then
        return nil
    end

    local prevKf: AnimationRegistry.KeyframeSpec? = nil
    local nextKf: AnimationRegistry.KeyframeSpec? = nil

    for i = 1, #kfs do
        local kf = kfs[i]
        if kf.Poses[jointName] ~= nil then
            if kf.Time <= t then
                prevKf = kf
            end
            if kf.Time >= t and not nextKf then
                nextKf = kf
            end
        end
    end

    if not prevKf and not nextKf then
        return nil
    end
    if prevKf and not nextKf then
        return poseSpecToCFrame(prevKf.Poses[jointName])
    end
    if nextKf and not prevKf then
        return poseSpecToCFrame(nextKf.Poses[jointName])
    end

    local p = prevKf :: AnimationRegistry.KeyframeSpec
    local n = nextKf :: AnimationRegistry.KeyframeSpec
    if math.abs(n.Time - p.Time) < 1e-4 then
        return poseSpecToCFrame(p.Poses[jointName])
    end

    -- Smooth Cubic InOut easing between keyframes
    local rawAlpha = math.clamp((t - p.Time) / (n.Time - p.Time), 0, 1)
    local smoothAlpha = rawAlpha * rawAlpha * (3 - 2 * rawAlpha)
    local cf0 = poseSpecToCFrame(p.Poses[jointName])
    local cf1 = poseSpecToCFrame(n.Poses[jointName])
    return cf0:Lerp(cf1, smoothAlpha)
end

local function collectMotors(model: Model): { [string]: Motor6D }
    local map = {}
    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("Motor6D") and desc.Part1 then
            local p1Name = desc.Part1.Name
            if JOINT_TO_MOTOR_PART1[p1Name] then
                map[p1Name] = desc
            end
        end
    end
    return map
end

function AnimationController.RegisterRig(model: Model): ManagedRig
    local existing = AnimationController._rigs[model]
    if existing then
        existing.Motors = collectMotors(model)
        return existing
    end

    local rig: ManagedRig = {
        Model = model,
        Motors = collectMotors(model),
        Tracks = {},
        AnimatorTracks = {},
        Expression = "Happy",
    }
    AnimationController._rigs[model] = rig
    return rig
end

function AnimationController.ApplyExpression(model: Model, exprName: string)
    local expr = AnimationRegistry.Expressions[exprName] or AnimationRegistry.Expressions.Happy
    local rig = AnimationController.RegisterRig(model)
    rig.Expression = exprName

    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("BasePart") then
            if desc.Name == "BlushL" or desc.Name == "BlushR" then
                desc.Transparency = math.clamp(1.0 - expr.BlushAlpha, 0.15, 0.95)
            end
        end
    end

    if expr.ClipId then
        AnimationController.PlayClipOnModel(model, expr.ClipId, 0.2)
    end
end

function AnimationController.PlayClipOnModel(model: Model, clipId: string, fadeTime: number?)
    local clip = AnimationRegistry.Clips[clipId]
    if not clip then
        return
    end
    local rig = AnimationController.RegisterRig(model)
    local fade = math.max(0.05, fadeTime or 0.22)
    local rank = PRIORITY_RANK[clip.Priority] or 1

    -- Fade out other tracks of the same priority category
    for id, tr in pairs(rig.Tracks) do
        if id ~= clipId and tr.PriorityOrder == rank then
            tr.TargetWeight = 0
            tr.FadeRate = 1 / fade
        end
    end

    local existing = rig.Tracks[clipId]
    if existing then
        existing.TargetWeight = 1
        existing.FadeRate = 1 / fade
        if not existing.Looped and existing.Elapsed >= existing.Duration * 0.95 then
            existing.Elapsed = 0
        end
    else
        rig.Tracks[clipId] = {
            ClipId = clipId,
            Elapsed = 0,
            Weight = 0.05,
            TargetWeight = 1,
            FadeRate = 1 / fade,
            PriorityOrder = rank,
            Looped = clip.Looped,
            Duration = clip.Duration,
        }
    end

    -- If creator published a cloud asset ID OR Studio registered the KeyframeSequence, also load via Animator
    local animAssetUri = ""
    if clip.PublishedCloudAssetId ~= "" then
        animAssetUri = clip.PublishedCloudAssetId
    elseif AnimationController._studioRegisteredHashes[clipId] then
        animAssetUri = AnimationController._studioRegisteredHashes[clipId]
    end

    if animAssetUri ~= "" then
        local hum = model:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if animator then
            pcall(function()
                local loaded = rig.AnimatorTracks[clipId]
                if not loaded then
                    local animObj = Instance.new("Animation")
                    animObj.AnimationId = animAssetUri
                    loaded = animator:LoadAnimation(animObj)
                    loaded.Priority = clip.Priority
                    loaded.Looped = clip.Looped
                    rig.AnimatorTracks[clipId] = loaded
                end
                if loaded and not loaded.IsPlaying then
                    loaded:Play(fade)
                end
            end)
        end
    end
end

function AnimationController.StopClipOnModel(model: Model, clipId: string, fadeTime: number?)
    local rig = AnimationController._rigs[model]
    if not rig then
        return
    end
    local tr = rig.Tracks[clipId]
    if tr then
        tr.TargetWeight = 0
        tr.FadeRate = 1 / math.max(0.05, fadeTime or 0.2)
    end
    local atr = rig.AnimatorTracks[clipId]
    if atr and atr.IsPlaying then
        pcall(function()
            atr:Stop(fadeTime or 0.2)
        end)
    end
end

function AnimationController.SetSprinting(isSprinting: boolean)
    AnimationController._sprinting = isSprinting
end

function AnimationController.PlayPlayerAction(clipId: string, durationOverride: number?)
    local player = Players.LocalPlayer
    if not player or not player.Character then
        return
    end
    local clip = AnimationRegistry.Clips[clipId]
    if not clip then
        return
    end
    AnimationController._playerOverrideClip = clipId
    AnimationController._playerOverrideEndsAt = os.clock() + (durationOverride or clip.Duration)
    AnimationController.PlayClipOnModel(player.Character, clipId, 0.2)
end

function AnimationController.ClearPlayerAction()
    local player = Players.LocalPlayer
    if player and player.Character and AnimationController._playerOverrideClip then
        AnimationController.StopClipOnModel(player.Character, AnimationController._playerOverrideClip, 0.25)
    end
    AnimationController._playerOverrideClip = nil
    AnimationController._playerOverrideEndsAt = 0
end

local function registerStudioKeyframeSequences()
    if not RunService:IsStudio() then
        return
    end
    local animFolder = ReplicatedStorage:FindFirstChild("Animations")
    local kfsFolder = animFolder and animFolder:FindFirstChild("KeyframeSequences")
    if not kfsFolder then
        return
    end
    for _, item in ipairs(kfsFolder:GetChildren()) do
        if item:IsA("KeyframeSequence") then
            pcall(function()
                local hashUri = KeyframeSequenceProvider:RegisterKeyframeSequence(item)
                if type(hashUri) == "string" and #hashUri > 0 then
                    AnimationController._studioRegisteredHashes[item.Name] = hashUri
                end
            end)
        end
    end
end

function AnimationController.Init(remotesFolder: Folder)
    registerStudioKeyframeSequences()

    local player = Players.LocalPlayer
    local idleVariationTimer = 0
    local wasAirborne = false

    local function bindCharacter(char: Model)
        task.defer(function()
            char:WaitForChild("Humanoid", 6)
            task.wait(0.2)
            AnimationController.RegisterRig(char)
            AnimationController.PlayClipOnModel(char, "Player_Idle_Breath", 0.2)
        end)
    end

    if player.Character then
        bindCharacter(player.Character)
    end
    player.CharacterAdded:Connect(bindCharacter)

    -- Listen for Synchronized Two-Character Interactions from Server
    local syncEv = remotesFolder:WaitForChild("SynchronizedInteraction", 10) :: RemoteEvent?
    if syncEv then
        syncEv.OnClientEvent:Connect(function(data)
            if type(data) ~= "table" then
                return
            end
            if player.Character and data.PlayerClip then
                AnimationController.PlayPlayerAction(data.PlayerClip, data.Duration)
                if data.Expression then
                    AnimationController.ApplyExpression(player.Character, data.Expression)
                end
            end
            local world = Workspace:FindFirstChild("AsteriaWorld")
            local hatsuki = world and world:FindFirstChild("Hatsuki", true)
            if hatsuki and hatsuki:IsA("Model") and data.HatsukiClip then
                AnimationController.PlayClipOnModel(hatsuki, data.HatsukiClip, 0.2)
                if data.Expression then
                    AnimationController.ApplyExpression(hatsuki, data.Expression)
                end
            end
        end)
    end

    -- Bind World NPCs & Hatsuki
    task.spawn(function()
        while true do
            local world = Workspace:FindFirstChild("AsteriaWorld")
            local chars = world and world:FindFirstChild("Characters")
            if chars then
                for _, npc in ipairs(chars:GetChildren()) do
                    if npc:IsA("Model") then
                        AnimationController.RegisterRig(npc)
                        local desiredAnim = tostring(npc:GetAttribute("CurrentAnim") or (npc.Name == "Hatsuki" and "Hatsuki_Idle" or "Player_Idle_Breath"))
                        AnimationController.PlayClipOnModel(npc, desiredAnim, 0.25)
                        local desiredExpr = npc:GetAttribute("CurrentExpression")
                        if type(desiredExpr) == "string" then
                            local rig = AnimationController._rigs[npc]
                            if rig and rig.Expression ~= desiredExpr then
                                AnimationController.ApplyExpression(npc, desiredExpr)
                            end
                        end
                    end
                end
            end
            task.wait(0.35)
        end
    end)

    -- Real-time Stepped Motor6D Pose Evaluator & Player Locomotion State Machine
    RunService.Stepped:Connect(function(_time, dt)
        -- 1. Update Protagonist Locomotion State
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?

        if char and hum and hrp then
            if AnimationController._playerOverrideClip and os.clock() >= AnimationController._playerOverrideEndsAt then
                AnimationController.ClearPlayerAction()
            end

            local state = hum:GetState()
            local vel = hrp.AssemblyLinearVelocity
            local flatSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
            local desiredLoco = "Player_Idle_Breath"

            if char:GetAttribute("RidingMount") == true then
                desiredLoco = "Mount_Rider_Sit"
            elseif hum.Sit then
                desiredLoco = "Player_Sit"
            elseif state == Enum.HumanoidStateType.Swimming then
                desiredLoco = "Player_Swim"
            elseif state == Enum.HumanoidStateType.Climbing then
                desiredLoco = "Player_Climb"
            elseif state == Enum.HumanoidStateType.Jumping then
                wasAirborne = true
                desiredLoco = "Player_Jump"
            elseif state == Enum.HumanoidStateType.Freefall then
                wasAirborne = true
                desiredLoco = "Player_Fall"
            else
                if wasAirborne then
                    wasAirborne = false
                    AnimationController.PlayClipOnModel(char, "Player_Land", 0.08)
                end
                if flatSpeed > 21 or (flatSpeed > 12 and AnimationController._sprinting) then
                    desiredLoco = "Player_Sprint"
                elseif flatSpeed > 13 then
                    desiredLoco = "Player_Run"
                elseif flatSpeed > 0.8 then
                    desiredLoco = "Player_Walk"
                else
                    idleVariationTimer += dt
                    if idleVariationTimer > 11 then
                        idleVariationTimer = 0
                        AnimationController.PlayClipOnModel(char, "Player_Idle_Look", 0.3)
                    end
                    desiredLoco = "Player_Idle_Breath"
                end
            end

            if desiredLoco ~= AnimationController._playerLocomotionState then
                AnimationController._playerLocomotionState = desiredLoco
                AnimationController.PlayClipOnModel(char, desiredLoco, 0.18)
            end
        end

        -- 2. Evaluate & Blend KeyframeSequence Poses onto Motor6D.Transform for every registered rig
        for model, rig in pairs(AnimationController._rigs) do
            if not model.Parent then
                AnimationController._rigs[model] = nil
                continue
            end

            -- Refresh motors if character streamed in new body parts
            if next(rig.Motors) == nil then
                rig.Motors = collectMotors(model)
            end

            -- Advance track timers & weights
            local activeList = {}
            for clipId, tr in pairs(rig.Tracks) do
                tr.Elapsed += dt
                if tr.Looped then
                    if tr.Duration > 0 then
                        tr.Elapsed = tr.Elapsed % tr.Duration
                    end
                elseif tr.Elapsed >= tr.Duration then
                    tr.TargetWeight = 0
                end

                if tr.Weight < tr.TargetWeight then
                    tr.Weight = math.min(tr.TargetWeight, tr.Weight + tr.FadeRate * dt)
                elseif tr.Weight > tr.TargetWeight then
                    tr.Weight = math.max(tr.TargetWeight, tr.Weight - tr.FadeRate * dt)
                end

                if tr.Weight <= 0.001 and tr.TargetWeight == 0 then
                    rig.Tracks[clipId] = nil
                else
                    table.insert(activeList, tr)
                end
            end

            table.sort(activeList, function(a, b)
                return a.PriorityOrder < b.PriorityOrder
            end)

            for jointName, motor in pairs(rig.Motors) do
                local blended = CFrame.identity
                local touched = false
                for _, tr in ipairs(activeList) do
                    local clip = AnimationRegistry.Clips[tr.ClipId]
                    if clip then
                        local sampled = sampleClipJointCFrame(clip, jointName, tr.Elapsed)
                        if sampled then
                            blended = blended:Lerp(sampled, math.clamp(tr.Weight, 0, 1))
                            touched = true
                        end
                    end
                end
                if touched then
                    motor.Transform = blended
                end
            end
        end
    end)
end

return AnimationController
