--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Master Server Bootstrapper & Validated Remote Gateway
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteProtocol = require(Shared:WaitForChild("RemoteProtocol"))
local WorldData = require(Shared:WaitForChild("WorldData"))
local DialogueData = require(Shared:WaitForChild("DialogueData"))
local DiscoveryData = require(Shared:WaitForChild("DiscoveryData"))

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local PlayerCharacterService = require(Services:WaitForChild("PlayerCharacterService"))
local QuestAndStoryService = require(Services:WaitForChild("QuestAndStoryService"))
local HatsukiServerService = require(Services:WaitForChild("HatsukiServerService"))
local ActivityService = require(Services:WaitForChild("ActivityService"))
local HomeAndMountService = require(Services:WaitForChild("HomeAndMountService"))
local WeatherTimeService = require(Services:WaitForChild("WeatherTimeService"))
local ExpeditionService = require(Services:WaitForChild("ExpeditionService"))
local AbilityService = require(Services:WaitForChild("AbilityService"))
local StargazingService = require(Services:WaitForChild("StargazingService"))
local FishingSessionService = require(Services:WaitForChild("FishingSessionService"))

-- 1. Create or bind Remotes Folder in ReplicatedStorage
local remotesFolder = ReplicatedStorage:FindFirstChild(RemoteProtocol.FolderName) :: Folder?
if not remotesFolder then
    local created = Instance.new("Folder")
    created.Name = RemoteProtocol.FolderName
    created.Parent = ReplicatedStorage
    remotesFolder = created
end
local remotes = remotesFolder :: Folder

local function ensureRemoteFunction(name: string): RemoteFunction
    local existing = remotes:FindFirstChild(name)
    if existing and existing:IsA("RemoteFunction") then
        return existing
    end
    local rf = Instance.new("RemoteFunction")
    rf.Name = name
    rf.Parent = remotes
    return rf
end

local function ensureRemoteEvent(name: string): RemoteEvent
    local existing = remotes:FindFirstChild(name)
    if existing and existing:IsA("RemoteEvent") then
        return existing
    end
    local re = Instance.new("RemoteEvent")
    re.Name = name
    re.Parent = remotes
    return re
end

local RF = {} :: { [string]: RemoteFunction }
for _, fnName in pairs(RemoteProtocol.Functions) do
    RF[fnName] = ensureRemoteFunction(fnName)
end

local RE = {} :: { [string]: RemoteEvent }
for _, evName in pairs(RemoteProtocol.Events) do
    RE[evName] = ensureRemoteEvent(evName)
end

-- 2. Initialize Core Services
DataService.Init()
QuestAndStoryService.BindRemotes(remotes)
HatsukiServerService.Init(remotes)
WeatherTimeService.Init(remotes)

-- 3. Bind Rate-Limited Server-Authoritative RemoteFunctions
RF.GetInitialPlayerState.OnServerInvoke = function(player: Player)
    if not DataService.CheckRateLimit(player, "GetInitialPlayerState") then
        return nil
    end
    local profile = DataService.GetProfile(player)
    if not profile then
        profile = DataService.LoadPlayer(player)
    end
    return profile
end

RF.StartOrContinueGame.OnServerInvoke = function(player: Player, mode: any, customizationPayload: any)
    if not DataService.CheckRateLimit(player, "StartOrContinueGame") then
        return false, "Please wait a moment."
    end

    local profile = DataService.GetProfile(player)
    if not profile then
        profile = DataService.LoadPlayer(player)
    end

    if mode == "NewGame" then
        local preservedSettings = profile.Settings
        profile = DataService.CreateDefaultProfile()
        profile.Settings = preservedSettings
        DataService._profiles[player.UserId] = profile
    end

    if type(customizationPayload) == "table" then
        PlayerCharacterService.ValidateAndApplyCustomization(profile, customizationPayload)
    end

    local isFirstStart = not profile.HasStartedJourney
    profile.HasStartedJourney = true
    DataService.MarkDirty(player)

    if player.Character then
        PlayerCharacterService.ApplyToCharacter(player, player.Character, profile)
        local targetRegion = if mode == "Continue" and profile.LastRegion then profile.LastRegion else "ForgottenGarden"
        PlayerCharacterService.TeleportToRegion(player.Character, targetRegion, false)
    end

    ActivityService.RefreshWorldGardenPlots(profile)
    HomeAndMountService.ApplyHomeToWorkspace(profile)
    QuestAndStoryService.PushState(player)
    if DataService._loadFailed[player.UserId] then
        QuestAndStoryService.Notify(player, "Save unavailable", "Your cloud save could not be loaded. This session will not overwrite it; progress cannot be saved now.", "Warning")
    elseif DataService._useFallbackMemory then
        QuestAndStoryService.Notify(player, "Session-only progress", "Cloud saving is unavailable in Studio. Progress will not persist after this session.", "Warning")
    end

    if isFirstStart or mode == "NewGame" then
        task.delay(0.5, function()
            if player.Parent then
                QuestAndStoryService.TriggerCinematic(player, "Cine_Ch01_Awakening")
            end
        end)
    end

    return true, profile
end

RF.UpdateCustomization.OnServerInvoke = function(player: Player, payload: any)
    if not DataService.CheckRateLimit(player, "UpdateCustomization") then
        return false, "Too many requests."
    end
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable."
    end
    PlayerCharacterService.ValidateAndApplyCustomization(profile, payload)
    DataService.MarkDirty(player)
    if player.Character then
        PlayerCharacterService.ApplyToCharacter(player, player.Character, profile)
    end
    QuestAndStoryService.PushState(player)
    return true, profile.Customization
end

RF.FastTravel.OnServerInvoke = function(player: Player, regionId: any)
    if not DataService.CheckRateLimit(player, "FastTravel") then
        return false, "Please wait before traveling again."
    end
    if type(regionId) ~= "string" then
        return false, "Invalid destination."
    end
    return QuestAndStoryService.TryFastTravel(player, regionId)
end

RF.InteractAction.OnServerInvoke = function(player: Player, kind: any, targetId: any, extra: any)
    if not DataService.CheckRateLimit(player, "InteractAction") then
        return false, "Slow down a little!"
    end
    if type(kind) ~= "string" or type(targetId) ~= "string" or #kind > 40 or #targetId > 80 then
        return false, "Invalid interaction."
    end
    local k = kind
    local tid = targetId
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local position = if root and root:IsA("BasePart") then root.Position else nil

    if k == "TalkNPC" then
        local world = Workspace:FindFirstChild("AsteriaWorld")
        local npc = if tid == "Hatsuki" then HatsukiServerService.GetHatsukiModel() else world and world:FindFirstChild("NPCs") and world.NPCs:FindFirstChild(tid)
        local npcRoot = npc and npc:FindFirstChild("HumanoidRootPart")
        if not position or not npcRoot or not npcRoot:IsA("BasePart") or (position - npcRoot.Position).Magnitude > 30 then
            return false, "Move closer to this character."
        end
        QuestAndStoryService.RecordProgress(player, "TalkNPC", tid, 1)
        local profile = DataService.GetProfile(player)
        if extra == "TriggerFinale" and tid == "Hatsuki" and profile and profile.CurrentChapter == 10
            and (position - Vector3.new(0, 362, -2645)).Magnitude <= 100 then
            QuestAndStoryService.TriggerCinematic(player, "Cine_Ch10_GrandFinale")
        end
        return true, "Spoke with " .. tid
    elseif k == "CollectNode" then
        return QuestAndStoryService.CollectWorldNode(player, tid)
    elseif k == "ReadBook" then
        local book = DialogueData.LoreBooks[tid]
        if not book then
            return false, "Unknown volume."
        end
        local profile = DataService.GetProfile(player)
        if profile then
            profile.ReadLoreBooks[tid] = true
            DataService.MarkDirty(player)
        end
        QuestAndStoryService.RecordProgress(player, "ReadBook", tid, 1)
        return true, book
    elseif k == "VisitLandmark" then
        local profile = DataService.GetProfile(player)
        if not profile or not position then return false, "Character not ready." end
        for regionId, region in pairs(WorldData.Regions) do
            for _, landmark in ipairs(region.Landmarks) do
                if landmark.Id == tid and profile.UnlockedRegions[regionId] and (position - landmark.Position).Magnitude <= 80 then
                    QuestAndStoryService.RecordProgress(player, "VisitLandmark", tid, 1)
                    return true, "Discovered " .. tid
                end
            end
        end
        return false, "Move closer to an unlocked landmark."
    elseif k == "VisitRegion" then
        if WorldData.Regions[tid] then
            local profile = DataService.GetProfile(player)
            if profile and position and profile.UnlockedRegions[tid] and WorldData.GetRegionAtPosition(position) == tid
                and (position - WorldData.Regions[tid].Center).Magnitude <= WorldData.Regions[tid].Radius then
                profile.LastRegion = tid
                DataService.MarkDirty(player)
                QuestAndStoryService.RecordProgress(player, "VisitRegion", tid, 1)
                return true, tid
            end
        end
        return false, "Region locked."
    elseif k == "WishingFountain" then
        local profile = DataService.GetProfile(player)
        local fountain = Vector3.new(980, 27, -120)
        if not profile or not position or not profile.UnlockedRegions.Lunaria or (position - fountain).Magnitude > 35 then
            return false, "Move closer to Lunaria's fountain."
        end
        if profile.FountainWishMade then return true, "Your wish still shimmers in the fountain." end
        profile.FountainWishMade = true
        profile.Stardust = (tonumber(profile.Stardust) or 0) + 15
        DataService.MarkDirty(player)
        QuestAndStoryService.PushState(player)
        return true, "You cast a starlight wish into Lunaria's fountain! (+15 Stardust)"
    end
    return false, "Unknown interaction."
end

RF.DiscoveryAction.OnServerInvoke = function(player: Player, discoveryId: any)
    if not DataService.CheckRateLimit(player, "DiscoveryAction") or type(discoveryId) ~= "string" then
        return false, "Please wait before inspecting another story."
    end
    local profile = DataService.GetProfile(player)
    if not profile then return false, "Profile unavailable." end
    local found = nil
    for _, entry in ipairs(DiscoveryData) do
        if entry.Id == discoveryId then found = entry; break end
    end
    if not found then return false, "Unknown discovery." end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") or (root.Position - found.Position).Magnitude > 20 then
        return false, "Move closer to inspect this story."
    end
    if not profile.UnlockedRegions[found.RegionId] then return false, "This region has not yet been unlocked." end
    profile.DiscoveredStories = profile.DiscoveredStories or {}
    local first = not profile.DiscoveredStories[found.Id]
    if first then
        profile.DiscoveredStories[found.Id] = true
        profile.Stardust = (tonumber(profile.Stardust) or 0) + found.Reward
        DataService.MarkDirty(player)
        QuestAndStoryService.RecordProgress(player, "DiscoverStory", found.Id, 1)
    end
    return true, { Title = found.Title, Body = found.Body, FirstVisit = first, Reward = if first then found.Reward else 0 }
end

RF.ExpeditionAction.OnServerInvoke = function(player: Player, routeId: any, step: any)
    if not DataService.CheckRateLimit(player, "ExpeditionAction") then return false, "Please wait a moment." end
    return ExpeditionService.Inspect(player, routeId, step)
end

RF.StargazingAction.OnServerInvoke = function(player: Player, siteId: any, choice: any)
    if not DataService.CheckRateLimit(player, "StargazingAction") then return false, "Please wait a moment." end
    return StargazingService.Solve(player, siteId, choice)
end

RF.CastAbility.OnServerInvoke = function(player: Player, abilityId: any)
    if not DataService.CheckRateLimit(player, "CastAbility") then return false, "Please wait a moment." end
    return AbilityService.Cast(player, abilityId)
end

RF.GardenAction.OnServerInvoke = function(player: Player, action: any, plotIndex: any, seedId: any)
    if not DataService.CheckRateLimit(player, "GardenAction") then
        return false, "Please wait a moment."
    end
    if type(action) ~= "string" or not RemoteProtocol.IsFiniteNumber(plotIndex) or plotIndex % 1 ~= 0 or plotIndex < 1 or plotIndex > 8 then
        return false, "Invalid garden request."
    end
    if seedId ~= nil and (type(seedId) ~= "string" or #seedId > 64) then return false, "Invalid seed." end
    return ActivityService.HandleGardenAction(player, action, plotIndex, seedId)
end

RF.FishingAction.OnServerInvoke = function(player: Player, action: any, argument: any)
    if not DataService.CheckRateLimit(player, "FishingAction") then
        return false, "Please wait before casting again.", nil
    end
    return FishingSessionService.Handle(player, action, argument)
end

RF.CookingAction.OnServerInvoke = function(player: Player, recipeId: any)
    if not DataService.CheckRateLimit(player, "CookingAction") then
        return false, "Kitchen hearth is busy!"
    end
    if type(recipeId) ~= "string" or #recipeId > 64 then return false, "Invalid recipe." end
    return ActivityService.HandleCookingAction(player, recipeId)
end

RF.UseInventoryItem.OnServerInvoke = function(player: Player, itemId: any)
    if not DataService.CheckRateLimit(player, "UseInventoryItem") then
        return false, "Please wait a moment."
    end
    return ActivityService.UseInventoryItem(player, tostring(itemId or ""))
end

RF.PhotoCapture.OnServerInvoke = function(player: Player, payload: any)
    if not DataService.CheckRateLimit(player, "PhotoCapture") then
        return false, "Shutter cooling down!"
    end
    return ActivityService.CapturePhotoComposition(player, payload)
end

RF.HomeCustomize.OnServerInvoke = function(player: Player, mode: any, targetId: any)
    if not DataService.CheckRateLimit(player, "HomeCustomize") then
        return false, "Please wait."
    end
    return HomeAndMountService.HandleHomeCustomize(player, tostring(mode or ""), tostring(targetId or ""))
end

RF.MountToggle.OnServerInvoke = function(player: Player)
    if not DataService.CheckRateLimit(player, "MountToggle") then
        return false, "Please wait before summoning again.", false
    end
    return HomeAndMountService.ToggleMount(player)
end

RF.PuzzleAction.OnServerInvoke = function(player: Player, puzzleId: any, nodeOrCode: any)
    if not DataService.CheckRateLimit(player, "PuzzleAction") then
        return false, "Please wait."
    end
    return QuestAndStoryService.HandlePuzzleAction(player, tostring(puzzleId or ""), nodeOrCode)
end

RF.AnniversaryAction.OnServerInvoke = function(player: Player, action: any, codeInput: any)
    if not DataService.CheckRateLimit(player, "AnniversaryAction") then
        return false, "Please wait.", nil
    end
    return QuestAndStoryService.HandleAnniversaryAction(player, tostring(action or ""), codeInput)
end

RF.ProposalAction.OnServerInvoke = function(player: Player, action: any, arg: any)
    if not DataService.CheckRateLimit(player, "ProposalAction") or type(action) ~= "string" then
        return false, "Please wait a moment."
    end
    local active = HatsukiServerService._proposalState
    if (action == "BeginProposal" or action == "ReplayProposal") and active and active.Player ~= player then
        return false, "Hatsuki is sharing a moment with someone else. Please try again shortly."
    end
    local ok, message, data = QuestAndStoryService.HandleProposalAction(player, action, arg)
    if ok and (action == "BeginProposal" or action == "ReplayProposal") then
        HatsukiServerService.BeginProposal(player)
    elseif ok and (action == "ChooseYes" or action == "ChooseHoldMe" or action == "CancelProposal") then
        HatsukiServerService.EndProposal(player, action ~= "CancelProposal")
    end
    return ok, message, data
end

Players.PlayerRemoving:Connect(function(player)
    QuestAndStoryService._proposalSessions[player.UserId] = nil
    if HatsukiServerService._proposalState and HatsukiServerService._proposalState.Player == player then
        HatsukiServerService.EndProposal(player, false)
    end
end)

RF.ManualSave.OnServerInvoke = function(player: Player)
    if not DataService.CheckRateLimit(player, "ManualSave") then
        return false, "Recently saved—please wait a few seconds."
    end
    local ok = DataService.SavePlayer(player)
    return ok, if ok then "Progress saved!" else "Cloud save unavailable; progress may be lost when this session ends."
end

-- 4. Bind RemoteEvents
RE.HatsukiCommand.OnServerEvent:Connect(function(player: Player, cmd: any, arg: any)
    if not DataService.CheckRateLimit(player, "HatsukiCommand") then
        return
    end
    HatsukiServerService.HandleCommand(player, tostring(cmd or ""), arg)
end)

RE.UpdateSettings.OnServerEvent:Connect(function(player: Player, settingsPayload: any)
    if not DataService.CheckRateLimit(player, "UpdateSettings") or type(settingsPayload) ~= "table" then
        return
    end
    local profile = DataService.GetProfile(player)
    if not profile then
        return
    end
    if RemoteProtocol.IsFiniteNumber(settingsPayload.MusicVolume) then
        profile.Settings.MusicVolume = math.clamp(settingsPayload.MusicVolume, 0, 1)
    end
    if RemoteProtocol.IsFiniteNumber(settingsPayload.AmbienceVolume) then
        profile.Settings.AmbienceVolume = math.clamp(settingsPayload.AmbienceVolume, 0, 1)
    end
    if RemoteProtocol.IsFiniteNumber(settingsPayload.SFXVolume) then
        profile.Settings.SFXVolume = math.clamp(settingsPayload.SFXVolume, 0, 1)
    end
    if RemoteProtocol.IsFiniteNumber(settingsPayload.VoiceVolume) then
        profile.Settings.VoiceVolume = math.clamp(settingsPayload.VoiceVolume, 0, 1)
    end
    if settingsPayload.GraphicsQuality == "Low" or settingsPayload.GraphicsQuality == "Medium" or settingsPayload.GraphicsQuality == "High" or settingsPayload.GraphicsQuality == "Auto" then
        profile.Settings.GraphicsQuality = settingsPayload.GraphicsQuality
    end
    if type(settingsPayload.ParticleDensity) == "string" then
        profile.Settings.ParticleDensity = RemoteProtocol.SanitizeString(settingsPayload.ParticleDensity, 12, "High")
    end
    DataService.MarkDirty(player)
end)

RE.CinematicCompleted.OnServerEvent:Connect(function(player: Player, cinematicId: any)
    if not DataService.CheckRateLimit(player, "CinematicCompleted") then
        return
    end
    -- Completion is informational only. Unlocks are granted by server progression,
    -- never by a client claiming to have watched an arbitrary cinematic.
    local profile = DataService.GetProfile(player)
    if not profile or type(cinematicId) ~= "string" or not profile.UnlockedCinematics[cinematicId] then return end
end)

-- 5. Player Join / Character Spawn / Departure Lifecycle
local function onPlayerAdded(player: Player)
    local profile = DataService.LoadPlayer(player)

    player.CharacterAdded:Connect(function(character)
        task.defer(function()
            local latestProfile = DataService.GetProfile(player) or profile
            PlayerCharacterService.ApplyToCharacter(player, character, latestProfile)
            ActivityService.RefreshPlayerBuffAttributes(player)
            if latestProfile.HasStartedJourney then
                PlayerCharacterService.TeleportToRegion(character, latestProfile.LastRegion or "ForgottenGarden", false)
            else
                PlayerCharacterService.TeleportToRegion(character, "ForgottenGarden", false)
            end
        end)
    end)

    if player.Character then
        PlayerCharacterService.ApplyToCharacter(player, player.Character, profile)
        ActivityService.RefreshPlayerBuffAttributes(player)
    end

    ActivityService.RefreshWorldGardenPlots(profile)
    HomeAndMountService.ApplyHomeToWorkspace(profile)
end

for _, p in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, p)
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player)
    HomeAndMountService.CleanupPlayer(player)
    QuestAndStoryService._puzzleInputs[player.UserId] = nil
    QuestAndStoryService._puzzleToggles[player.UserId] = nil
    DataService.CleanupPlayer(player)
end)


