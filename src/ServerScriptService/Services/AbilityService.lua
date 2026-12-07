--!strict
-- Server-owned unlocks, cooldowns, and physical spell effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AbilityData = require(Shared:WaitForChild("AbilityData"))
local Rules = require(Shared:WaitForChild("AbilityRules"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local Service = {}
local definitions = {}
local cooldowns: { [number]: { [string]: number } } = {}
for _, definition in ipairs(AbilityData) do definitions[definition.Id] = definition end

function Service.Cast(player: Player, abilityId: any): (boolean, string, number?)
    if type(abilityId) ~= "string" or #abilityId > 40 then return false, "Invalid ability.", nil end
    local ability = definitions[abilityId]
    local profile = DataService.GetProfile(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not profile or not profile.HasStartedJourney or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
        return false, "Your character is not ready.", nil
    end
    if QuestAndStoryService._proposalSessions[player.UserId] then return false, "Magic is unavailable during this moment.", nil end
    local userCooldowns = cooldowns[player.UserId] or {}
    local now = os.clock()
    local allowed, message, remaining = Rules.CanCast(ability, tonumber(profile.CurrentChapter) or 1, now, userCooldowns[abilityId] or 0)
    if not allowed then return false, message, remaining end

    if abilityId == "CelestialShield" then
        local shield = Instance.new("ForceField")
        shield.Name = "AsteriaCelestialShield"
        shield.Visible = true
        shield.Parent = character
        Debris:AddItem(shield, ability.Duration)
    elseif abilityId == "MoonlightDash" then
        if humanoid.Sit then return false, "Stand before dashing.", nil end
        local direction = root.CFrame.LookVector
        local flat = Vector3.new(direction.X, 0, direction.Z)
        if flat.Magnitude < 0.1 then return false, "Cannot dash in that direction.", nil end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { character }
        local hit = Workspace:Raycast(root.Position, flat.Unit * 8, params)
        if hit and hit.Distance < 6 then return false, "There is an obstacle ahead.", nil end
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(flat.Unit.X * ability.Speed, velocity.Y, flat.Unit.Z * ability.Speed)
        local spark = Instance.new("Sparkles")
        spark.Name = "MoonlightDashSparkles"
        spark.SparkleColor = Color3.fromRGB(189, 204, 255)
        spark.Parent = root
        Debris:AddItem(spark, 0.6)
    else
        return false, "Unknown ability.", nil
    end
    userCooldowns[abilityId] = now + ability.Cooldown
    cooldowns[player.UserId] = userCooldowns
    return true, ability.Name .. " cast!", ability.Cooldown
end

Players.PlayerRemoving:Connect(function(player) cooldowns[player.UserId] = nil end)
return Service
