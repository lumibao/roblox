--!strict
-- The client only requests cast/reel/cancel. Timing, spot and catch are server-owned.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("FishingRules"))
local Activities = require(Shared:WaitForChild("CraftingAndActivitiesData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local ActivityService = require(script.Parent:WaitForChild("ActivityService"))

local Service = {}
local sessions = {}
local serial = 0
local spotNames = {
    ForgottenGarden = { "InteractiveProps", "GardenFishingDock" },
    Lunaria = { "InteractiveProps", "LunariaCanalSteps" },
    MoonveilForest = { "InteractiveProps", "MoonveilFishingStone" },
    OceanOfStars = { "InteractiveProps", "CloudSeaPier" },
    StarfallCoast = { "InteractiveProps", "HarborFishingEnd" },
    EverafterHighlands = { "InteractiveProps", "MirroriceFishingSpot" },
    PromiseBeyondStars = { "PromiseBeyondStars", "PromiseFishingShore" },
}

local function canFishAt(player: Player, regionId: string): boolean
    local profile = DataService.GetProfile(player)
    if not profile or not profile.HasStartedJourney or not profile.UnlockedRegions[regionId] then return false end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local names = spotNames[regionId]
    local folder = world and names and world:FindFirstChild(names[1])
    local spot = folder and folder:FindFirstChild(names[2])
    return root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0
        and spot ~= nil and spot:IsA("BasePart") and (root.Position - spot.Position).Magnitude <= 24
end

function Service.Handle(player: Player, action: any, argument: any): (boolean, string, any)
    if type(action) ~= "string" then return false, "Invalid fishing request.", nil end
    local uid = player.UserId
    local now = Workspace:GetServerTimeNow()
    if action == "Begin" then
        if type(argument) ~= "string" or #argument > 40 or not spotNames[argument] or not Activities.FishingPools[argument] then
            return false, "Unknown fishing spot.", nil
        end
        if not canFishAt(player, argument) then return false, "Move closer to an unlocked fishing spot.", nil end
        local current = sessions[uid]
        if current and now <= current.StartsAt + Rules.Duration then return false, "Finish or close your current cast first.", nil end
        serial += 1
        local session = { Id = serial, RegionId = argument, StartsAt = now + 1, Phase = math.random(0, 199) / 100 }
        sessions[uid] = session
        return true, "Cast your line!", { Id = session.Id, StartsAt = session.StartsAt, Phase = session.Phase, Duration = Rules.Duration }
    elseif action == "Cancel" then
        local current = sessions[uid]
        if current and type(argument) == "number" and argument == current.Id then sessions[uid] = nil end
        return true, "Cast cancelled.", nil
    elseif action == "Reel" then
        local current = sessions[uid]
        if not current or type(argument) ~= "number" or argument ~= current.Id then return false, "Start a new cast first.", nil end
        -- Consume before any reward handling to prevent duplicate reels.
        sessions[uid] = nil
        if not canFishAt(player, current.RegionId) then return false, "Your line was lost when you moved away.", nil end
        local pool = Activities.FishingPools[current.RegionId]
        local outcome, precision = Rules.Judge(now, current.StartsAt, current.Phase, pool.SweetSpotWidth)
        if outcome == "TooEarly" then return false, "The line hasn't settled yet. Cast again.", nil end
        if outcome == "Expired" then return false, "The fish swam away. Cast again.", nil end
        if outcome == "Miss" then return false, "The fish slipped away. Try the golden zone again.", nil end
        return ActivityService.HandleFishingAction(player, current.RegionId, precision)
    end
    return false, "Unknown fishing action.", nil
end

Players.PlayerRemoving:Connect(function(player) sessions[player.UserId] = nil end)
return Service
