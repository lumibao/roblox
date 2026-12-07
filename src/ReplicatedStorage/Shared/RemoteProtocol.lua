--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Centralized RemoteEvent & RemoteFunction Protocol + Validation Helpers
]]

local RemoteProtocol = {
    FolderName = "AsteriaRemotes",

    Functions = {
        GetInitialPlayerState = "GetInitialPlayerState",
        StartOrContinueGame = "StartOrContinueGame",
        UpdateCustomization = "UpdateCustomization",
        FastTravel = "FastTravel",
        InteractAction = "InteractAction",
        GardenAction = "GardenAction",
        FishingAction = "FishingAction",
        CookingAction = "CookingAction",
        PhotoCapture = "PhotoCapture",
        HomeCustomize = "HomeCustomize",
        MountToggle = "MountToggle",
        PuzzleAction = "PuzzleAction",
        AnniversaryAction = "AnniversaryAction",
        ProposalAction = "ProposalAction",
        DiscoveryAction = "DiscoveryAction",
        ExpeditionAction = "ExpeditionAction",
        CastAbility = "CastAbility",
        StargazingAction = "StargazingAction",
        ManualSave = "ManualSave",
        UseInventoryItem = "UseInventoryItem",
    },

    Events = {
        StateDelta = "StateDelta",
        Notification = "Notification",
        PlayCinematic = "PlayCinematic",
        CinematicCompleted = "CinematicCompleted",
        HatsukiCommand = "HatsukiCommand",
        SynchronizedInteraction = "SynchronizedInteraction",
        WeatherChanged = "WeatherChanged",
        UpdateSettings = "UpdateSettings",
        EndlessEventBroadcast = "EndlessEventBroadcast",
        ProposalStateChanged = "ProposalStateChanged",
        LandmarkReaction = "LandmarkReaction",
    },

    -- Rate limits (max requests per 5-second window per player)
    RateLimits = {
        GetInitialPlayerState = 8,
        StartOrContinueGame = 6,
        UpdateCustomization = 12,
        FastTravel = 6,
        InteractAction = 25,
        GardenAction = 20,
        FishingAction = 20,
        CookingAction = 15,
        PhotoCapture = 12,
        HomeCustomize = 20,
        MountToggle = 10,
        PuzzleAction = 25,
        AnniversaryAction = 12,
        ProposalAction = 12,
        DiscoveryAction = 12,
        ExpeditionAction = 12,
        CastAbility = 12,
        StargazingAction = 12,
        ManualSave = 4,
        UseInventoryItem = 15,
        CinematicCompleted = 10,
        HatsukiCommand = 20,
        UpdateSettings = 15,
    },
}

function RemoteProtocol.SanitizeString(input: any, maxLen: number, fallback: string): string
    if type(input) ~= "string" then
        return fallback
    end
    local trimmed = string.gsub(input, "^%s*(.-)%s*$", "%1")
    trimmed = string.gsub(trimmed, "[%c]", "")
    if #trimmed == 0 then
        return fallback
    end
    if #trimmed > maxLen then
        trimmed = string.sub(trimmed, 1, maxLen)
    end
    return trimmed
end

function RemoteProtocol.IsFiniteNumber(val: any): boolean
    return type(val) == "number" and val == val and val > -1e9 and val < 1e9
end

return RemoteProtocol
