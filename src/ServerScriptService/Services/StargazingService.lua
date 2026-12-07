--!strict
-- Constellation answers and rewards are validated and persisted on the server.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StargazingData = require(Shared:WaitForChild("StargazingData"))
local StargazingRules = require(Shared:WaitForChild("StargazingRules"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))
local Service = {}
local sites = {}
for _, site in ipairs(StargazingData) do sites[site.Id] = site end

function Service.Solve(player: Player, siteId: any, choice: any): (boolean, string, any)
    if type(siteId) ~= "string" or #siteId > 50 or type(choice) ~= "number" or choice ~= choice or choice % 1 ~= 0 then
        return false, "Invalid constellation choice.", nil
    end
    local site = sites[siteId]
    local profile = DataService.GetProfile(player)
    if not site or not profile or not profile.HasStartedJourney then return false, "That chart is unavailable.", nil end
    if not profile.UnlockedRegions[site.RegionId] then return false, "Unlock this region first.", nil end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") or (root.Position - site.Position).Magnitude > 22 then
        return false, "Move closer to the star chart.", nil
    end
    if choice < 1 or choice > #site.Options then return false, "Choose an answer on the chart.", nil end
    profile.Constellations = profile.Constellations or {}
    local decision = StargazingRules.Evaluate(site.Answer, choice, Lighting.ClockTime, profile.Constellations[site.Id] == true)
    if decision == "Recorded" then return true, "You have already recorded this constellation.", { Story = site.Story, Reward = 0 } end
    if decision == "Daytime" then return false, "The stars appear after dusk. Return at night.", nil end
    if decision == "Incorrect" then return false, "That pattern does not match the clue. Look again.", nil end
    profile.Constellations[site.Id] = true
    profile.Stardust = (tonumber(profile.Stardust) or 0) + site.Reward
    DataService.MarkDirty(player)
    QuestAndStoryService.RecordProgress(player, "StudyConstellation", site.Id, 1)
    return true, "Constellation recorded!", { Story = site.Story, Reward = site.Reward }
end
return Service
