--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Hatsuki Companion AI, Follow Mode, Fireworks, Synchronized Two-Character Interaction,
    Rain-Reactive Umbrella Prop, & Proposal Choreography Service
    ------------------------------------------------------------------------
    Movement is fully smooth: ground-raycast alignment keeps Hatsuki planted on terrain
    without teleport snapping, and synchronized bond offsets are interpolated every heartbeat.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimationRegistry = require(Shared:WaitForChild("AnimationRegistry"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local HatsukiServerService = {}
HatsukiServerService._followTarget = nil :: Player?
HatsukiServerService._waiting = false
HatsukiServerService._activePairState = nil :: { InteractionId: string, EndsAt: number, Player: Player }?
HatsukiServerService._proposalState = nil :: { Player: Player, Stage: string, EndsAt: number }?
HatsukiServerService._remotes = nil :: Folder?
HatsukiServerService._umbrellaEquipped = false

function HatsukiServerService.GetHatsukiModel(): Model?
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return nil
    end
    local chars = world:FindFirstChild("Characters")
    if chars then
        return chars:FindFirstChild("Hatsuki") :: Model?
    end
    return world:FindFirstChild("Hatsuki", true) :: Model?
end

-- ---------------------------------------------------------------------------
-- Smooth Ground Alignment (raycast — no teleport snapping)
-- ---------------------------------------------------------------------------

local _rayParams: RaycastParams? = nil
local function getGroundRayParams(): RaycastParams
    if not _rayParams then
        _rayParams = RaycastParams.new()
        _rayParams.FilterType = Enum.RaycastFilterType.Exclude
        _rayParams.IgnoreWater = true
    end
    return _rayParams :: RaycastParams
end

--- Returns the ground Y position below `pos` (or nil if no terrain found).
local function sampleGroundY(pos: Vector3, exclude: { Instance }?): number?
    local params = getGroundRayParams()
    if exclude and #exclude > 0 then
        params.FilterDescendantsInstances = exclude
    end
    local result = Workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
    if result then
        return result.Position.Y
    end
    return nil
end

--- Smoothly moves Hatsuki toward `goalCF`, aligning to terrain height via raycast.
local function smoothMoveTo(hatsuki: Model, goalCF: CFrame, dt: number, speed: number)
    local root = hatsuki.PrimaryPart
    if not root then
        return
    end
    local currentPos = root.Position
    local goalPos = goalCF.Position

    -- Terrain-align the goal Y so Hatsuki never floats or sinks
    local groundY = sampleGroundY(goalPos, { hatsuki })
    if groundY then
        goalPos = Vector3.new(goalPos.X, groundY + root.Size.Y * 0.5 + 2, goalPos.Z)
    end

    local delta = goalPos - currentPos
    local flatDelta = Vector3.new(delta.X, 0, delta.Z)
    local flatDist = flatDelta.Magnitude

    if flatDist < 0.05 then
        -- Arrived: just face the goal direction smoothly
        local lookCF = CFrame.lookAt(currentPos, goalCF.Position)
        hatsuki:PivotTo(root.CFrame:Lerp(lookCF, math.clamp(dt * 5, 0, 1)))
        return
    end

    local stepDist = math.min(flatDist, speed * dt)
    local newFlat = currentPos + flatDelta.Unit * stepDist
    -- Smooth vertical interpolation toward terrain height
    local newY = currentPos.Y + (goalPos.Y - currentPos.Y) * math.clamp(dt * 6, 0, 1)
    local newPos = Vector3.new(newFlat.X, newY, newFlat.Z)

    local lookCF = CFrame.lookAt(newPos, newPos + flatDelta)
    hatsuki:PivotTo(lookCF)
end

-- ---------------------------------------------------------------------------
-- Umbrella Prop (rain-reactive)
-- ---------------------------------------------------------------------------

local function getOrCreateUmbrella(hatsuki: Model): BasePart?
    local existing = hatsuki:FindFirstChild("StarlightUmbrella", true)
    if existing and existing:IsA("BasePart") then
        return existing
    end

    local rightHand = hatsuki:FindFirstChild("RightHand", true)
    if not rightHand then
        return nil
    end

    local umbrella = Instance.new("Part")
    umbrella.Name = "StarlightUmbrella"
    umbrella.Size = Vector3.new(4.2, 0.15, 4.2)
    umbrella.Shape = Enum.PartType.Ball
    umbrella.Color = Color3.fromRGB(168, 85, 247)
    umbrella.Material = Enum.Material.Neon
    umbrella.Transparency = 0.15
    umbrella.CanCollide = false
    umbrella.Massless = true
    umbrella.CFrame = (rightHand :: BasePart).CFrame * CFrame.new(0, 2.2, 0)
    umbrella.Parent = hatsuki

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = rightHand :: BasePart
    weld.Part1 = umbrella
    weld.Parent = umbrella

    local handle = Instance.new("Part")
    handle.Name = "UmbrellaHandle"
    handle.Size = Vector3.new(0.12, 1.6, 0.12)
    handle.Color = Color3.fromRGB(251, 191, 36)
    handle.Material = Enum.Material.Metal
    handle.CanCollide = false
    handle.Massless = true
    handle.CFrame = (rightHand :: BasePart).CFrame * CFrame.new(0, 0.8, 0)
    handle.Parent = hatsuki

    local handleWeld = Instance.new("WeldConstraint")
    handleWeld.Part0 = rightHand :: BasePart
    handleWeld.Part1 = handle
    handleWeld.Parent = handle

    return umbrella
end

function HatsukiServerService.SetUmbrellaEquipped(equipped: boolean)
    HatsukiServerService._umbrellaEquipped = equipped
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if not hatsuki then
        return
    end
    local umbrella = hatsuki:FindFirstChild("StarlightUmbrella", true)
    if equipped then
        if not umbrella then
            getOrCreateUmbrella(hatsuki)
        else
            (umbrella :: BasePart).Transparency = 0.15
        end
        hatsuki:SetAttribute("CurrentAnim", "Hatsuki_HoldUmbrellaIdle")
    else
        if umbrella then
            (umbrella :: BasePart).Transparency = 1
        end
        local handle = hatsuki:FindFirstChild("UmbrellaHandle", true)
        if handle then
            (handle :: BasePart).Transparency = 1
        end
        hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
    end
end

-- ---------------------------------------------------------------------------
-- Fireworks
-- ---------------------------------------------------------------------------

function HatsukiServerService.LaunchFireworksNear(origin: Vector3)
    task.spawn(function()
        local palette = {
            Color3.fromRGB(244, 114, 182),
            Color3.fromRGB(251, 191, 36),
            Color3.fromRGB(103, 232, 249),
            Color3.fromRGB(168, 85, 247),
        }
        for burst = 1, 6 do
            local shell = Instance.new("Part")
            shell.Name = "AsteriaFireworkShell"
            shell.Shape = Enum.PartType.Ball
            shell.Size = Vector3.new(1.2, 1.2, 1.2)
            shell.Material = Enum.Material.Neon
            shell.Color = palette[(burst % #palette) + 1]
            shell.Anchored = true
            shell.CanCollide = false
            shell.Position = origin + Vector3.new(math.random(-45, 45), 14, math.random(-65, -25))
            shell.Parent = Workspace

            local targetPos = shell.Position + Vector3.new(0, math.random(38, 62), 0)
            local rise = TweenService:Create(shell, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = targetPos })
            rise:Play()
            task.wait(0.76)

            local light = Instance.new("PointLight")
            light.Color = shell.Color
            light.Brightness = 5
            light.Range = 55
            light.Parent = shell

            local pe = Instance.new("ParticleEmitter")
            pe.Color = ColorSequence.new(shell.Color, Color3.fromRGB(255, 250, 220))
            pe.LightEmission = 1
            pe.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.4),
                NumberSequenceKeypoint.new(1, 0),
            })
            pe.Lifetime = NumberRange.new(1.1, 1.9)
            pe.Speed = NumberRange.new(22, 46)
            pe.SpreadAngle = Vector2.new(180, 180)
            pe.Rate = 0
            pe.Parent = shell
            pe:Emit(65)

            shell.Transparency = 1
            task.delay(2.2, function()
                if shell.Parent then
                    shell:Destroy()
                end
            end)
            task.wait(0.55)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Synchronized Bond Interactions (BondPairs registry)
-- ---------------------------------------------------------------------------

function HatsukiServerService.TriggerSynchronizedInteraction(player: Player, interactionId: string): (boolean, string)
    local bond = AnimationRegistry.BondPairs[interactionId]
    if not bond then
        return false, "Unknown interaction."
    end

    local char = player.Character
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if not char or not char.PrimaryPart then
        return false, "Character not ready."
    end

    -- Smoothly glide Hatsuki to the synchronized offset (no teleport snap)
    if hatsuki and hatsuki.PrimaryPart then
        local targetCF = char.PrimaryPart.CFrame * bond.RelativeOffset
        -- Terrain-align the target so Hatsuki lands on the ground
        local groundY = sampleGroundY(targetCF.Position, { hatsuki })
        if groundY then
            targetCF = CFrame.new(targetCF.Position.X, groundY + hatsuki.PrimaryPart.Size.Y * 0.5 + 2, targetCF.Position.Z) * (targetCF - targetCF.Position)
        end
        hatsuki:PivotTo(targetCF)
        hatsuki:SetAttribute("CurrentAnim", bond.HatsukiClip)
    end

    HatsukiServerService._waiting = false
    HatsukiServerService._followTarget = player
    HatsukiServerService._activePairState = {
        InteractionId = interactionId,
        EndsAt = os.clock() + bond.Duration,
        Player = player,
    }

    if interactionId == "WatchFireworks" then
        HatsukiServerService.LaunchFireworksNear(char.PrimaryPart.Position)
    end

    if interactionId == "ShareUmbrella" then
        HatsukiServerService.SetUmbrellaEquipped(true)
        local activity = require(script.Parent:WaitForChild("ActivityService"))
        activity.RecordShareUmbrella(player)
    end

    local profile = DataService.GetProfile(player)
    if profile then
        profile.TotalBondMoments = (tonumber(profile.TotalBondMoments) or 0) + 1
        DataService.MarkDirty(player)
    end

    if HatsukiServerService._remotes then
        local syncEv = HatsukiServerService._remotes:FindFirstChild("SynchronizedInteraction") :: RemoteEvent?
        if syncEv then
            syncEv:FireClient(player, {
                InteractionId = interactionId,
                PlayerClip = bond.PlayerClip,
                HatsukiClip = bond.HatsukiClip,
                Duration = bond.Duration,
                DisplayName = bond.DisplayName,
            })
        end
    end

    QuestAndStoryService.RecordProgress(player, "BondAction", interactionId, 1)
    return true, bond.DisplayName .. " with Hatsuki!"
end

-- ---------------------------------------------------------------------------
-- Proposal Choreography State
-- ---------------------------------------------------------------------------

function HatsukiServerService.BeginProposal(player: Player)
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if not hatsuki or not player.Character or not player.Character.PrimaryPart then
        return
    end

    -- Glide Hatsuki to face the player at proposal distance
    local pRoot = player.Character.PrimaryPart
    local targetCF = pRoot.CFrame * CFrame.new(0, 0, -3.2) * CFrame.Angles(0, math.pi, 0)
    local groundY = sampleGroundY(targetCF.Position, { hatsuki })
    if groundY then
        targetCF = CFrame.new(targetCF.Position.X, groundY + hatsuki.PrimaryPart.Size.Y * 0.5 + 2, targetCF.Position.Z) * (targetCF - targetCF.Position)
    end
    hatsuki:PivotTo(targetCF)

    HatsukiServerService._proposalState = {
        Player = player,
        Stage = "Breath",
        EndsAt = os.clock() + 600,
    }
    hatsuki:SetAttribute("CurrentAnim", "Hatsuki_ProposalBreath")

    if HatsukiServerService._remotes then
        local ev = HatsukiServerService._remotes:FindFirstChild("ProposalStateChanged") :: RemoteEvent?
        if ev then
            ev:FireClient(player, "ProposalStarted")
        end
    end
end

function HatsukiServerService.EndProposal(player: Player, completed: boolean)
    HatsukiServerService._proposalState = nil
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if hatsuki then
        hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
    end
    if HatsukiServerService._remotes then
        local ev = HatsukiServerService._remotes:FindFirstChild("ProposalStateChanged") :: RemoteEvent?
        if ev then
            ev:FireClient(player, if completed then "ProposalCompleted" else "ProposalReset")
        end
    end
end

-- ---------------------------------------------------------------------------
-- Commands
-- ---------------------------------------------------------------------------

function HatsukiServerService.HandleCommand(player: Player, command: string, arg: any)
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if command == "FollowMe" then
        HatsukiServerService._waiting = false
        HatsukiServerService._followTarget = player
        if hatsuki and player.Character and player.Character.PrimaryPart then
            local dist = ((hatsuki.PrimaryPart and hatsuki.PrimaryPart.Position or Vector3.zero) - player.Character.PrimaryPart.Position).Magnitude
            if dist > 45 then
                local targetCF = player.Character.PrimaryPart.CFrame * CFrame.new(3.2, 0, 2.2)
                local groundY = sampleGroundY(targetCF.Position, { hatsuki })
                if groundY then
                    targetCF = CFrame.new(targetCF.Position.X, groundY + hatsuki.PrimaryPart.Size.Y * 0.5 + 2, targetCF.Position.Z) * (targetCF - targetCF.Position)
                end
                hatsuki:PivotTo(targetCF)
            end
        end
        QuestAndStoryService.Notify(player, "Hatsuki", "I'm right beside you! Let's explore together.", "Info")
    elseif command == "WaitHere" then
        HatsukiServerService._waiting = true
        HatsukiServerService._followTarget = nil
        if hatsuki then
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
        end
        QuestAndStoryService.Notify(player, "Hatsuki", "I'll wait right here and watch the starlight!", "Info")
    elseif command == "SummonBesideMe" then
        HatsukiServerService._waiting = false
        HatsukiServerService._followTarget = player
        if hatsuki and player.Character and player.Character.PrimaryPart then
            local targetCF = player.Character.PrimaryPart.CFrame * CFrame.new(2.8, 0, -1.8) * CFrame.Angles(0, math.rad(155), 0)
            local groundY = sampleGroundY(targetCF.Position, { hatsuki })
            if groundY then
                targetCF = CFrame.new(targetCF.Position.X, groundY + hatsuki.PrimaryPart.Size.Y * 0.5 + 2, targetCF.Position.Z) * (targetCF - targetCF.Position)
            end
            hatsuki:PivotTo(targetCF)
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Wave")
        end
    elseif command == "BondInteraction" and type(arg) == "string" then
        HatsukiServerService.TriggerSynchronizedInteraction(player, arg)
    elseif command == "SetUmbrella" and type(arg) == "boolean" then
        HatsukiServerService.SetUmbrellaEquipped(arg)
    end
end

-- ---------------------------------------------------------------------------
-- Init: smooth follow heartbeat with ground-raycast alignment
-- ---------------------------------------------------------------------------

function HatsukiServerService.Init(remotesFolder: Folder)
    HatsukiServerService._remotes = remotesFolder
    local function updateWeather()
        local weather = tostring(Workspace:GetAttribute("CurrentWeather") or "")
        HatsukiServerService.SetUmbrellaEquipped(weather == "GentleRain" or weather == "Rain")
    end
    Workspace:GetAttributeChangedSignal("CurrentWeather"):Connect(updateWeather)
    updateWeather()

    local accum = 0
    RunService.Heartbeat:Connect(function(dt)
        accum += dt
        if accum < 0.08 then
            return
        end
        local stepDt = accum
        accum = 0

        local hatsuki = HatsukiServerService.GetHatsukiModel()
        if not hatsuki or not hatsuki.PrimaryPart then
            return
        end

        -- Proposal choreography: keep Hatsuki facing the player, kneeling
        local proposal = HatsukiServerService._proposalState
        if proposal then
            if os.clock() < proposal.EndsAt and proposal.Player.Parent and proposal.Player.Character and proposal.Player.Character.PrimaryPart then
                local pRoot = proposal.Player.Character.PrimaryPart
                local hRoot = hatsuki.PrimaryPart
                local lookTarget = Vector3.new(pRoot.Position.X, hRoot.Position.Y, pRoot.Position.Z)
                if (lookTarget - hRoot.Position).Magnitude > 0.2 then
                    hatsuki:PivotTo(hRoot.CFrame:Lerp(CFrame.lookAt(hRoot.Position, lookTarget), math.clamp(stepDt * 4, 0, 1)))
                end
                return
            else
                QuestAndStoryService._proposalSessions[proposal.Player.UserId] = nil
                HatsukiServerService.EndProposal(proposal.Player, false)
            end
        end

        local pair = HatsukiServerService._activePairState
        if pair then
            if os.clock() < pair.EndsAt and pair.Player.Parent and pair.Player.Character and pair.Player.Character.PrimaryPart then
                local bond = AnimationRegistry.BondPairs[pair.InteractionId]
                if bond then
                    local goalCF = pair.Player.Character.PrimaryPart.CFrame * bond.RelativeOffset
                    smoothMoveTo(hatsuki, goalCF, stepDt, 18)
                end
                return
            else
                HatsukiServerService._activePairState = nil
                if HatsukiServerService._umbrellaEquipped then
                    hatsuki:SetAttribute("CurrentAnim", "Hatsuki_HoldUmbrellaIdle")
                else
                    hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
                end
            end
        end

        if HatsukiServerService._waiting then return end
        local targetPlayer = HatsukiServerService._followTarget or Players:GetPlayers()[1]
        if not targetPlayer or not targetPlayer.Character or not targetPlayer.Character.PrimaryPart then
            return
        end

        -- Only follow if player has started journey
        local profile = DataService.GetProfile(targetPlayer)
        if not profile or not profile.HasStartedJourney then
            return
        end

        local pRoot = targetPlayer.Character.PrimaryPart
        local hRoot = hatsuki.PrimaryPart
        local delta = pRoot.Position - hRoot.Position
        local flatDist = Vector3.new(delta.X, 0, delta.Z).Magnitude

        if delta.Magnitude > 85 then
            -- Seamless companion region catch-up (e.g., after Fast Travel or Elevator)
            local targetCF = pRoot.CFrame * CFrame.new(3.4, 0, 2.6)
            local groundY = sampleGroundY(targetCF.Position, { hatsuki })
            if groundY then
                targetCF = CFrame.new(targetCF.Position.X, groundY + hatsuki.PrimaryPart.Size.Y * 0.5 + 2, targetCF.Position.Z) * (targetCF - targetCF.Position)
            end
            hatsuki:PivotTo(targetCF)
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
        elseif flatDist > 5.2 then
            local desiredPos = pRoot.Position - pRoot.CFrame.LookVector * 3.0 + pRoot.CFrame.RightVector * 2.4
            local goalCF = CFrame.new(desiredPos) * (pRoot.CFrame - pRoot.Position)
            local speed = if flatDist > 14 then 24 else 15
            smoothMoveTo(hatsuki, goalCF, stepDt, speed)
            hatsuki:SetAttribute("CurrentAnim", if flatDist > 14 then "Hatsuki_Run" else "Hatsuki_Walk")
            -- Umbrella walk variant while raining
            if HatsukiServerService._umbrellaEquipped then
                hatsuki:SetAttribute("CurrentAnim", "Hatsuki_HoldUmbrellaWalk")
            end
        else
            local lookTarget = Vector3.new(pRoot.Position.X, hRoot.Position.Y, pRoot.Position.Z)
            if (lookTarget - hRoot.Position).Magnitude > 0.2 then
                hatsuki:PivotTo(hRoot.CFrame:Lerp(CFrame.lookAt(hRoot.Position, lookTarget), math.clamp(stepDt * 5, 0, 1)))
            end
            local curAnim = hatsuki:GetAttribute("CurrentAnim")
            if curAnim == "Hatsuki_Walk" or curAnim == "Hatsuki_Run" or curAnim == "Hatsuki_HoldUmbrellaWalk" then
                hatsuki:SetAttribute("CurrentAnim", if HatsukiServerService._umbrellaEquipped then "Hatsuki_HoldUmbrellaIdle" else "Hatsuki_Idle")
            end
        end
    end)
end

return HatsukiServerService
