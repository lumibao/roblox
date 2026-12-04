--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Hatsuki Companion AI, Follow Mode, Fireworks, & Synchronized Two-Character Interaction Service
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
HatsukiServerService._activePairState = nil :: { InteractionId: string, EndsAt: number, Player: Player }?
HatsukiServerService._remotes = nil :: Folder?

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

function HatsukiServerService.TriggerSynchronizedInteraction(player: Player, interactionId: string): (boolean, string)
    local syncDef = AnimationRegistry.SyncedInteractions[interactionId]
    if not syncDef then
        return false, "Unknown interaction."
    end

    local char = player.Character
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if not char or not char.PrimaryPart then
        return false, "Character not ready."
    end

    -- Bring Hatsuki smoothly to exact synchronized offset relative to the protagonist
    if hatsuki and hatsuki.PrimaryPart then
        local targetCF = char.PrimaryPart.CFrame * syncDef.HatsukiRelativeCFrame
        hatsuki:PivotTo(targetCF)
        hatsuki:SetAttribute("CurrentAnim", syncDef.HatsukiClip)
        hatsuki:SetAttribute("CurrentExpression", syncDef.Expression)
    end

    HatsukiServerService._followTarget = player
    HatsukiServerService._activePairState = {
        InteractionId = interactionId,
        EndsAt = os.clock() + syncDef.Duration,
        Player = player,
    }

    if interactionId == "WatchFireworks" then
        HatsukiServerService.LaunchFireworksNear(char.PrimaryPart.Position)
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
                PlayerClip = syncDef.PlayerClip,
                HatsukiClip = syncDef.HatsukiClip,
                Duration = syncDef.Duration,
                Looped = syncDef.Looped,
                Expression = syncDef.Expression,
                Label = syncDef.Label,
            })
        end
    end

    QuestAndStoryService.RecordProgress(player, "BondAction", interactionId, 1)
    return true, syncDef.Label .. " with Hatsuki!"
end

function HatsukiServerService.HandleCommand(player: Player, command: string, arg: any)
    local hatsuki = HatsukiServerService.GetHatsukiModel()
    if command == "FollowMe" then
        HatsukiServerService._followTarget = player
        if hatsuki and player.Character and player.Character.PrimaryPart then
            local dist = ((hatsuki.PrimaryPart and hatsuki.PrimaryPart.Position or Vector3.zero) - player.Character.PrimaryPart.Position).Magnitude
            if dist > 45 then
                hatsuki:PivotTo(player.Character.PrimaryPart.CFrame * CFrame.new(3.2, 0, 2.2))
            end
        end
        QuestAndStoryService.Notify(player, "Hatsuki", "I'm right beside you! Let's explore together.", "Info")
    elseif command == "WaitHere" then
        HatsukiServerService._followTarget = nil
        if hatsuki then
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
        end
        QuestAndStoryService.Notify(player, "Hatsuki", "I'll wait right here and watch the starlight!", "Info")
    elseif command == "SummonBesideMe" then
        HatsukiServerService._followTarget = player
        if hatsuki and player.Character and player.Character.PrimaryPart then
            hatsuki:PivotTo(player.Character.PrimaryPart.CFrame * CFrame.new(2.8, 0, -1.8) * CFrame.Angles(0, math.rad(155), 0))
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Wave")
        end
    elseif command == "BondInteraction" and type(arg) == "string" then
        HatsukiServerService.TriggerSynchronizedInteraction(player, arg)
    end
end

function HatsukiServerService.Init(remotesFolder: Folder)
    HatsukiServerService._remotes = remotesFolder

    -- Companion smooth follow & orientation heartbeat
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

        local pair = HatsukiServerService._activePairState
        if pair then
            if os.clock() < pair.EndsAt and pair.Player.Parent and pair.Player.Character and pair.Player.Character.PrimaryPart then
                local syncDef = AnimationRegistry.SyncedInteractions[pair.InteractionId]
                if syncDef and pair.InteractionId == "WalkTogether" then
                    local goalCF = pair.Player.Character.PrimaryPart.CFrame * syncDef.HatsukiRelativeCFrame
                    hatsuki:PivotTo(hatsuki.PrimaryPart.CFrame:Lerp(goalCF, math.clamp(stepDt * 8, 0, 1)))
                end
                return
            else
                HatsukiServerService._activePairState = nil
                hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
            end
        end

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
            hatsuki:PivotTo(pRoot.CFrame * CFrame.new(3.4, 0, 2.6))
            hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
        elseif flatDist > 5.2 then
            local desiredPos = pRoot.Position - pRoot.CFrame.LookVector * 3.0 + pRoot.CFrame.RightVector * 2.4
            local moveVec = desiredPos - hRoot.Position
            local moveFlat = Vector3.new(moveVec.X, 0, moveVec.Z)
            local speed = if flatDist > 14 then 24 else 15
            local stepDist = math.min(moveFlat.Magnitude, speed * stepDt)
            if moveFlat.Magnitude > 0.05 then
                local newPos = Vector3.new(
                    hRoot.Position.X + (moveFlat.Unit.X * stepDist),
                    hRoot.Position.Y + (pRoot.Position.Y - hRoot.Position.Y) * math.clamp(stepDt * 6, 0, 1),
                    hRoot.Position.Z + (moveFlat.Unit.Z * stepDist)
                )
                local lookCF = CFrame.lookAt(newPos, newPos + Vector3.new(moveFlat.X, 0, moveFlat.Z))
                hatsuki:PivotTo(lookCF)
                hatsuki:SetAttribute("CurrentAnim", if flatDist > 14 then "Hatsuki_Run" else "Hatsuki_Walk")
            end
        else
            local lookTarget = Vector3.new(pRoot.Position.X, hRoot.Position.Y, pRoot.Position.Z)
            if (lookTarget - hRoot.Position).Magnitude > 0.2 then
                hatsuki:PivotTo(hRoot.CFrame:Lerp(CFrame.lookAt(hRoot.Position, lookTarget), math.clamp(stepDt * 5, 0, 1)))
            end
            local curAnim = hatsuki:GetAttribute("CurrentAnim")
            if curAnim == "Hatsuki_Walk" or curAnim == "Hatsuki_Run" then
                hatsuki:SetAttribute("CurrentAnim", "Hatsuki_Idle")
            end
        end
    end)
end

return HatsukiServerService
