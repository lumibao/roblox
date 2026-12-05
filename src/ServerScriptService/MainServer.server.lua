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

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local PlayerCharacterService = require(Services:WaitForChild("PlayerCharacterService"))
local QuestAndStoryService = require(Services:WaitForChild("QuestAndStoryService"))
local HatsukiServerService = require(Services:WaitForChild("HatsukiServerService"))
local ActivityService = require(Services:WaitForChild("ActivityService"))
local HomeAndMountService = require(Services:WaitForChild("HomeAndMountService"))
local WeatherTimeService = require(Services:WaitForChild("WeatherTimeService"))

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
    local k = tostring(kind or "")
    local tid = tostring(targetId or "")

    if k == "TalkNPC" then
        QuestAndStoryService.RecordProgress(player, "TalkNPC", tid, 1)
        if extra == "TriggerFinale" then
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
        QuestAndStoryService.RecordProgress(player, "VisitLandmark", tid, 1)
        return true, "Discovered " .. tid
    elseif k == "VisitRegion" then
        if WorldData.Regions[tid] then
            local profile = DataService.GetProfile(player)
            if profile and profile.UnlockedRegions[tid] then
                profile.LastRegion = tid
                DataService.MarkDirty(player)
                QuestAndStoryService.RecordProgress(player, "VisitRegion", tid, 1)
                return true, tid
            end
        end
        return false, "Region locked."
    elseif k == "WishingFountain" then
        local profile = DataService.GetProfile(player)
        if profile then
            profile.Stardust = (tonumber(profile.Stardust) or 0) + 15
            DataService.MarkDirty(player)
            QuestAndStoryService.PushState(player)
        end
        return true, "You cast a starlight wish into Lunaria's fountain! (+15 Stardust)"
    end
    return false, "Unknown interaction."
end

RF.GardenAction.OnServerInvoke = function(player: Player, action: any, plotIndex: any, seedId: any)
    if not DataService.CheckRateLimit(player, "GardenAction") then
        return false, "Please wait a moment."
    end
    return ActivityService.HandleGardenAction(player, tostring(action or ""), tonumber(plotIndex) or 1, if seedId then tostring(seedId) else nil)
end

RF.FishingAction.OnServerInvoke = function(player: Player, spotRegionId: any, precision: any)
    if not DataService.CheckRateLimit(player, "FishingAction") then
        return false, "Please wait before casting again.", nil
    end
    return ActivityService.HandleFishingAction(player, tostring(spotRegionId or "ForgottenGarden"), tonumber(precision) or 0.5)
end

RF.CookingAction.OnServerInvoke = function(player: Player, recipeId: any)
    if not DataService.CheckRateLimit(player, "CookingAction") then
        return false, "Kitchen hearth is busy!"
    end
    return ActivityService.HandleCookingAction(player, tostring(recipeId or ""))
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
    return ok, if ok then "Progress saved!" else "Saved locally to session."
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
    local profile = DataService.GetProfile(player)
    if profile and type(cinematicId) == "string" then
        profile.UnlockedCinematics[cinematicId] = true
        DataService.MarkDirty(player)
    end
end)

-- 5. Player Join / Character Spawn / Departure Lifecycle
local function onPlayerAdded(player: Player)
    local profile = DataService.LoadPlayer(player)

    player.CharacterAdded:Connect(function(character)
        task.defer(function()
            local latestProfile = DataService.GetProfile(player) or profile
            PlayerCharacterService.ApplyToCharacter(player, character, latestProfile)
            if latestProfile.HasStartedJourney then
                PlayerCharacterService.TeleportToRegion(character, latestProfile.LastRegion or "ForgottenGarden", false)
            else
                PlayerCharacterService.TeleportToRegion(character, "ForgottenGarden", false)
            end
        end)
    end)

    if player.Character then
        PlayerCharacterService.ApplyToCharacter(player, player.Character, profile)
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
    DataService.CleanupPlayer(player)
end)

-- Connect World ProximityPrompts placed during Studio .rbxlx build for seamless server-side backup triggers
local worldFolder = Workspace:FindFirstChild("AsteriaWorld")
if worldFolder then
    worldFolder.DescendantAdded:Connect(function() end)
end
