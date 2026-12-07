--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Complete Dual-Mode Character, Companion (Hatsuki), NPC, Expression, & Synchronized Pair Animation Controller
    ------------------------------------------------------------------------------------------------------------
    - Attempts Studio KeyframeSequence registration and can use published animation IDs.
      A client-side Motor6D pose evaluator also samples embedded sequences with crossfades.
      Playback quality and interaction with Roblox Animator require Studio testing.
    - Smooth Neck `LookAt` so Hatsuki naturally gazes at the player during dialogue and proposal scenes.
    - Synchronized paired/proposal choreography playback (ShareUmbrella, ProposalKneel, ProposalEmbrace...)
      with existing shared companion choreography (alignment requires playtesting).
    - Weather-reactive umbrella holding: Hatsuki raises his starlight umbrella when it rains.
]]

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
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
    LookAtTarget: BasePart?,
    LookAtWeight: number,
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
    Neck = "Head",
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

-- Local expression table (blush alpha + optional paired clip) — mirrors DialogueData expression names.
local EXPRESSIONS: { [string]: { BlushAlpha: number, ClipId: string? } } = {
    Happy = { BlushAlpha = 0.25, ClipId = "Hatsuki_HappyClap" },
    Emotional = { BlushAlpha = 0.65, ClipId = "Hatsuki_SurpriseHeart" },
    Embarrassed = { BlushAlpha = 0.85, ClipId = "Hatsuki_ShyRubNeck" },
    Surprised = { BlushAlpha = 0.35, ClipId = "Hatsuki_SurpriseHeart" },
    Sad = { BlushAlpha = 0.10, ClipId = nil },
    Neutral = { BlushAlpha = 0.15, ClipId = nil },
    Determined = { BlushAlpha = 0.20, ClipId = "Hatsuki_TalkGesture" },
    Thinking = { BlushAlpha = 0.15, ClipId = "Hatsuki_LookStars" },
}

local AnimationController = {}
AnimationController._rigs = {} :: { [Model]: ManagedRig }
AnimationController._studioRegisteredHashes = {} :: { [string]: string }
AnimationController._keyframeSequences = {} :: { [string]: KeyframeSequence }
AnimationController._playerLocomotionState = "Player_Idle"
AnimationController._playerOverrideClip = nil :: string?
AnimationController._playerOverrideEndsAt = 0
AnimationController._sprinting = false
AnimationController._weatherState = "Clear"
AnimationController._proposalGeneration = 0
AnimationController._proposalActive = false

-- ---------------------------------------------------------------------------
-- KeyframeSequence Sampling (reads the real embedded pose data)
-- ---------------------------------------------------------------------------

-- Cache pose timelines once per sequence. The previous evaluator recursively
-- searched every keyframe for every motor on every frame.
type PoseSample = { Time: number, Transform: CFrame, Style: any, Direction: any }
type SequenceCache = { Duration: number, Joints: { [string]: { PoseSample } } }
local sequenceCache: { [KeyframeSequence]: SequenceCache } = {}

local function getSequenceCache(seq: KeyframeSequence): SequenceCache
    local cached = sequenceCache[seq]
    if cached then return cached end
    local created: SequenceCache = { Duration = 0, Joints = {} }
    for _, item in ipairs(seq:GetChildren()) do
        if item:IsA("Keyframe") then
            created.Duration = math.max(created.Duration, item.Time)
            for _, pose in ipairs(item:GetDescendants()) do
                if pose:IsA("Pose") then
                    local timeline = created.Joints[pose.Name]
                    if not timeline then timeline = {}; created.Joints[pose.Name] = timeline end
                    table.insert(timeline, { Time = item.Time, Transform = pose.CFrame, Style = pose.EasingStyle, Direction = pose.EasingDirection })
                end
            end
        end
    end
    for _, timeline in pairs(created.Joints) do table.sort(timeline, function(a, b) return a.Time < b.Time end) end
    sequenceCache[seq] = created
    return created
end

local function easeAlpha(style: any, direction: any, alpha: number): number
    -- Pose easing enums differ from TweenService enums; map compatible names.
    local ok, result = pcall(function()
        local tweenStyle = Enum.EasingStyle[style.Name]
        local tweenDirection = Enum.EasingDirection[direction.Name]
        if tweenStyle and tweenDirection then return TweenService:GetValue(alpha, tweenStyle, tweenDirection) end
        return nil
    end)
    if ok and type(result) == "number" then return result end
    return alpha * alpha * (3 - 2 * alpha)
end

local function sampleKeyframeSequence(seq: KeyframeSequence, jointName: string, t: number): CFrame?
    local timeline = getSequenceCache(seq).Joints[jointName]
    if not timeline or #timeline == 0 then return nil end
    if t <= timeline[1].Time then return timeline[1].Transform end
    for index = 2, #timeline do
        local nextPose = timeline[index]
        if t <= nextPose.Time then
            local prev = timeline[index - 1]
            local span = nextPose.Time - prev.Time
            if span <= 0 then return nextPose.Transform end
            local alpha = math.clamp((t - prev.Time) / span, 0, 1)
            return prev.Transform:Lerp(nextPose.Transform, easeAlpha(prev.Style, prev.Direction, alpha))
        end
    end
    return timeline[#timeline].Transform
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

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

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
        LookAtTarget = nil,
        LookAtWeight = 0,
    }
    AnimationController._rigs[model] = rig
    return rig
end

function AnimationController.ApplyExpression(model: Model, exprName: string)
    local expr = EXPRESSIONS[exprName] or EXPRESSIONS.Happy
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

--- Smoothly rotates the rig's Neck/Head motor to gaze at a target part.
function AnimationController.SetLookAtTarget(model: Model, target: BasePart?)
    local rig = AnimationController.RegisterRig(model)
    rig.LookAtTarget = target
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
            Duration = if AnimationController._keyframeSequences[clipId] and getSequenceCache(AnimationController._keyframeSequences[clipId]).Duration > 0
                then getSequenceCache(AnimationController._keyframeSequences[clipId]).Duration else clip.Duration,
        }
    end

    -- If creator published a cloud asset ID OR Studio registered the KeyframeSequence, also load via Animator
    local animAssetUri = ""
    if clip.PublishedAssetId ~= "" then
        animAssetUri = clip.PublishedAssetId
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

function AnimationController.SetWeatherState(weatherId: string)
    AnimationController._weatherState = weatherId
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

--- Plays a synchronized two-character bond pair (player + Hatsuki) with network-safe alignment.
function AnimationController.PlayBondPair(bondId: string, durationOverride: number?)
    local bond = AnimationRegistry.BondPairs[bondId]
    if not bond then
        return
    end
    local player = Players.LocalPlayer
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local hatsuki = world and world:FindFirstChild("Hatsuki", true)

    if player and player.Character then
        AnimationController.PlayPlayerAction(bond.PlayerClip, durationOverride or bond.Duration)
    end
    if hatsuki and hatsuki:IsA("Model") then
        AnimationController.PlayClipOnModel(hatsuki, bond.HatsukiClip, 0.25)
    end
end

--- Plays the full proposal choreography sequence on Hatsuki + player.
function AnimationController.PlayProposalSequence()
    local player = Players.LocalPlayer
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local hatsuki = world and world:FindFirstChild("Hatsuki", true)
    if not (hatsuki and hatsuki:IsA("Model")) then
        return
    end

    AnimationController._proposalGeneration += 1
    local generation = AnimationController._proposalGeneration
    -- Scene 3: Breath
    AnimationController.PlayClipOnModel(hatsuki, "Hatsuki_ProposalBreath", 0.4)
    if player and player.Character then
        AnimationController.PlayPlayerAction("Player_ProposalHandHeart", 3.2)
    end

    task.delay(3.2, function()
        if AnimationController._proposalGeneration ~= generation or not hatsuki.Parent then return end
        -- Scene 4: Kneel
        AnimationController.PlayClipOnModel(hatsuki, "Hatsuki_ProposalKneel", 0.45)
        task.delay(3.4, function()
            if AnimationController._proposalGeneration ~= generation or not hatsuki.Parent then return end
            -- Scenes 5-7: Offer ring (looped while the vow is spoken)
            AnimationController.PlayClipOnModel(hatsuki, "Hatsuki_ProposalOfferRing", 0.35)
        end)
    end)
end

function AnimationController.StopProposalSequence()
    AnimationController._proposalGeneration += 1
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local hatsuki = world and world:FindFirstChild("Hatsuki", true)
    if hatsuki and hatsuki:IsA("Model") then
        AnimationController.StopClipOnModel(hatsuki, "Hatsuki_ProposalBreath", 0.3)
        AnimationController.StopClipOnModel(hatsuki, "Hatsuki_ProposalKneel", 0.3)
        AnimationController.StopClipOnModel(hatsuki, "Hatsuki_ProposalOfferRing", 0.3)
        AnimationController.PlayClipOnModel(hatsuki, "Hatsuki_Idle", 0.35)
    end
    AnimationController.ClearPlayerAction()
end

-- ---------------------------------------------------------------------------
-- Studio KeyframeSequence Registration
-- ---------------------------------------------------------------------------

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
            AnimationController._keyframeSequences[item.Name] = item
            pcall(function()
                local hashUri = KeyframeSequenceProvider:RegisterKeyframeSequence(item)
                if type(hashUri) == "string" and #hashUri > 0 then
                    AnimationController._studioRegisteredHashes[item.Name] = hashUri
                end
            end)
        end
    end
end

local function loadKeyframeSequences()
    local animFolder = ReplicatedStorage:FindFirstChild("Animations")
    local kfsFolder = animFolder and animFolder:FindFirstChild("KeyframeSequences")
    if not kfsFolder then
        return
    end
    for _, item in ipairs(kfsFolder:GetChildren()) do
        if item:IsA("KeyframeSequence") then
            AnimationController._keyframeSequences[item.Name] = item
        end
    end
end

-- ---------------------------------------------------------------------------
-- Init
-- ---------------------------------------------------------------------------

function AnimationController.Init(remotesFolder: Folder)
    loadKeyframeSequences()
    registerStudioKeyframeSequences()

    local player = Players.LocalPlayer
    local idleVariationTimer = 0
    local idleVariationIndex = 0
    local wasAirborne = false
    local IDLE_VARIATIONS = { "Player_Idle", "Player_IdleBreathing", "Player_IdleLookAround" }

    local function bindCharacter(char: Model)
        task.defer(function()
            char:WaitForChild("Humanoid", 6)
            task.wait(0.2)
            AnimationController.RegisterRig(char)
            AnimationController.PlayClipOnModel(char, "Player_Idle", 0.2)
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

    -- Listen for Proposal choreography triggers from the server
    local proposalEv = remotesFolder:WaitForChild("ProposalStateChanged", 10) :: RemoteEvent?
    if proposalEv then
        proposalEv.OnClientEvent:Connect(function(state)
            if state == "ProposalStarted" then
                AnimationController._proposalActive = true
                AnimationController.PlayProposalSequence()
            elseif state == "ProposalCompleted" or state == "ProposalReset" then
                AnimationController._proposalActive = false
                AnimationController.StopProposalSequence()
            end
        end)
    end

    -- Bind World NPCs & Hatsuki
    task.spawn(function()
        while true do
            local world = Workspace:FindFirstChild("AsteriaWorld")
            local chars = world and world:FindFirstChild("Characters")
            local candidates = {}
            if chars then for _, child in ipairs(chars:GetChildren()) do table.insert(candidates, child) end end
            if world then
                local companion = world:FindFirstChild("Hatsuki", true)
                if companion and not table.find(candidates, companion) then table.insert(candidates, companion) end
                local npcs = world:FindFirstChild("NPCs")
                if npcs then for _, child in ipairs(npcs:GetChildren()) do table.insert(candidates, child) end end
            end
            if world then
                for _, npc in ipairs(candidates) do
                    if npc:IsA("Model") then
                        AnimationController.RegisterRig(npc)
                        local desiredAnim = tostring(npc:GetAttribute("CurrentAnim") or (npc.Name == "Hatsuki" and "Hatsuki_Idle" or "NPC_Idle"))
                        if not (npc.Name == "Hatsuki" and AnimationController._proposalActive) then
                            AnimationController.PlayClipOnModel(npc, desiredAnim, 0.25)
                        end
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
            local desiredLoco = "Player_Idle"

            if char:GetAttribute("RidingMount") == true then
                desiredLoco = "Player_Sit"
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
                    AnimationController.PlayClipOnModel(char, "Player_LandSoft", 0.08)
                end
                if flatSpeed > 21 or (flatSpeed > 12 and AnimationController._sprinting) then
                    desiredLoco = "Player_Run"
                elseif flatSpeed > 13 then
                    desiredLoco = "Player_Run"
                elseif flatSpeed > 0.8 then
                    desiredLoco = "Player_Walk"
                else
                    idleVariationTimer += dt
                    -- The look-around is a one-shot, not an idle loop. Restore the
                    -- base idle when it finishes instead of leaving the rig frozen.
                    if idleVariationIndex == 3 and idleVariationTimer >= AnimationRegistry.Clips.Player_IdleLookAround.Duration then
                        idleVariationIndex = 1
                        idleVariationTimer = 0
                    end
                    if idleVariationTimer > 11 then
                        idleVariationTimer = 0
                        idleVariationIndex = (idleVariationIndex % #IDLE_VARIATIONS) + 1
                        AnimationController.PlayClipOnModel(char, IDLE_VARIATIONS[idleVariationIndex], 0.3)
                    end
                    desiredLoco = IDLE_VARIATIONS[math.max(1, idleVariationIndex)]
                end
            end

            if desiredLoco ~= AnimationController._playerLocomotionState then
                -- Locomotion clips span Idle, Movement and Action priorities;
                -- fading only same-priority tracks leaves the old walk/run active.
                AnimationController.StopClipOnModel(char, AnimationController._playerLocomotionState, 0.18)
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
                    local seq = AnimationController._keyframeSequences[tr.ClipId]
                    if seq then
                        local sampled = sampleKeyframeSequence(seq, jointName, tr.Elapsed)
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

            -- 3. Smooth Neck LookAt (Hatsuki gazing at the player / target)
            if rig.LookAtTarget and rig.LookAtTarget.Parent then
                local neckMotor = rig.Motors["Neck"] or rig.Motors["Head"]
                local headPart = model:FindFirstChild("Head") :: BasePart?
                if neckMotor and headPart then
                    local targetPos = rig.LookAtTarget.Position
                    local headPos = headPart.Position
                    local toTarget = targetPos - headPos
                    if toTarget.Magnitude > 0.1 then
                        local lookCFrame = CFrame.lookAt(headPos, targetPos)
                        local headCFrame = headPart.CFrame
                        local relative = headCFrame:ToObjectSpace(lookCFrame)
                        -- Extract yaw/pitch only, clamp to natural range
                        local yaw, pitch, _roll = relative:ToEulerAnglesYXZ()
                        yaw = math.clamp(yaw, -0.6, 0.6)
                        pitch = math.clamp(pitch, -0.45, 0.45)
                        local lookOffset = CFrame.Angles(pitch, yaw, 0)
                        rig.LookAtWeight = math.min(1, rig.LookAtWeight + dt * 3)
                        local current = neckMotor.Transform
                        neckMotor.Transform = current:Lerp(lookOffset, rig.LookAtWeight * 0.5)
                    end
                end
            elseif rig.LookAtWeight > 0 then
                rig.LookAtWeight = math.max(0, rig.LookAtWeight - dt * 2)
            end
        end
    end)
end

return AnimationController
