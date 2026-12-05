--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Typed Client <-> Server Remote Event & Function Protocol Registry
]]

local RemoteProtocol = {
    FolderName = "AsteriaRemotes",

    -- Server -> Client / Bidirectional Events
    Events = {
        StateSnapshot = "StateSnapshot",               -- Full or delta profile sync to client
        Notification = "Notification",                 -- Toast, milestone, or whisper banner
        TriggerCinematic = "TriggerCinematic",         -- Starts authored camera + subtitle + music sequence
        CinematicCompleted = "CinematicCompleted",     -- Client notifies server after cinematic ends/skips
        WeatherChanged = "WeatherChanged",             -- Dynamic weather & regional time broadcast
        HatsukiCommand = "HatsukiCommand",             -- Follow, Wait, WalkTogether, BondInteraction, ShareUmbrella, Expression
        HatsukiSyncAction = "HatsukiSyncAction",       -- Synchronized 2-character animation trigger
        PlayerFootstep = "PlayerFootstep",             -- Optional VFX sync
        LandmarkReaction = "LandmarkReaction",         -- Cinematic environmental reaction when entering special locations
        ProposalStateChanged = "ProposalStateChanged", -- Broadcasts proposal unlock / ring showcase / memory echo state
    },

    -- Client -> Server Request/Response Functions
    Functions = {
        GetInitialState = "GetInitialState",
        InteractAction = "InteractAction",             -- CollectNode, OpenDoor, TalkNPC, ReadBook, FastTravel, RevisitMemoryEcho
        PuzzleAction = "PuzzleAction",                 -- Constellation, Chime, Prism, Bookcase, TideRune, Brazier
        GardenAction = "GardenAction",                 -- Plant, Water, Harvest
        FishingAction = "FishingAction",               -- StartCast, CompleteCatch
        CookingAction = "CookingAction",               -- CookRecipe, ConsumeDish
        HomeCustomize = "HomeCustomize",               -- PlaceFurniture, SetLightingTheme, UpdatePhotoWall
        CharacterCustomize = "CharacterCustomize",     -- Outfit, Hair, Palette, Accessory, Title
        MountAction = "MountAction",                   -- ToggleSummon
        PhotoCaptured = "PhotoCaptured",               -- Save framed photo metadata to player album & wall
        AnniversaryAction = "AnniversaryAction",       -- UnlockRoom, EnterRoom, ReadLetter, OpenSecretCompartment
        ProposalAction = "ProposalAction",             -- EnterPromiseGarden, BeginProposal, RecordResponse, ReplayProposal
        UpdateSettings = "UpdateSettings",             -- Audio volumes (Master/Music/SFX/Ambience/Voice), GraphicsQuality, Subtitles
    },
}

return RemoteProtocol
