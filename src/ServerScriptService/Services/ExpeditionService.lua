--!strict
-- Server-authoritative, per-player regional trail progression.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ExpeditionData = require(Shared:WaitForChild("ExpeditionData"))
local Rules = require(Shared:WaitForChild("ExpeditionRules"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local Service = {}
local routes = {}
for _, route in ipairs(ExpeditionData) do routes[route.Id] = route end

local function validStepNumber(value: any): boolean
    return type(value) == "number" and value == value and value >= 1 and value <= 20 and value % 1 == 0
end

function Service.Inspect(player: Player, routeId: any, stepNumber: any): (boolean, any)
    if type(routeId) ~= "string" or not validStepNumber(stepNumber) then
        return false, "That trail marker is invalid."
    end
    local route = routes[routeId]
    local profile = DataService.GetProfile(player)
    if not route or not profile then return false, "That trail is unavailable." end
    if not profile.UnlockedRegions[route.RegionId] then return false, "Explore this region after unlocking it." end
    local step = route.Steps[stepNumber]
    if not step then return false, "That trail marker is invalid." end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") or (root.Position - step.Position).Magnitude > 22 then
        return false, "Move closer to this marker."
    end

    profile.Expeditions = profile.Expeditions or {}
    local progress = profile.Expeditions[routeId]
    if type(progress) ~= "table" then progress = { NextStep = 1 }; profile.Expeditions[routeId] = progress end
    local nextStep = tonumber(progress.NextStep) or 1
    local status, updated = Rules.Evaluate(nextStep, #route.Steps, stepNumber)
    if status == "Invalid" then return false, "This trail has invalid saved progress." end
    if status == "OutOfOrder" then
        local nextTitle = route.Steps[nextStep].Title
        return false, "Follow the trail in order. Your next stop is " .. nextTitle .. "."
    end

    local reward = 0
    if status == "Advanced" or status == "Finished" then
        progress.NextStep = updated
        if status == "Finished" then
            progress.CompletedAt = os.time()
            reward = route.Reward
            profile.Stardust = (tonumber(profile.Stardust) or 0) + reward
        end
        DataService.MarkDirty(player)
        QuestAndStoryService.PushState(player)
    end
    local nextTitle = if updated <= #route.Steps then route.Steps[updated].Title else nil
    return true, { Title = route.Title .. " · " .. step.Title, Body = step.Text, NextTitle = nextTitle, Reward = reward, Status = status }
end

return Service
