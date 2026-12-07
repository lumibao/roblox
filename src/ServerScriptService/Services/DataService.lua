--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Server-Authoritative Persistent Data, Migration, Autosave, & Security Rate-Limiting Service
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteProtocol = require(Shared:WaitForChild("RemoteProtocol"))

local SAVE_STORE_NAME = "Asteria_UltimateSave_v2"
local CURRENT_SCHEMA_VERSION = 2
local AUTOSAVE_INTERVAL_SECONDS = 90
local MAX_RETRIES = 4

local DataService = {}
DataService._profiles = {} :: { [number]: { [string]: any } }
DataService._dirty = {} :: { [number]: boolean }
DataService._revision = {} :: { [number]: number }
DataService._loading = {} :: { [number]: boolean }
DataService._saving = {} :: { [number]: boolean }
DataService._loadFailed = {} :: { [number]: boolean }
DataService._rateBuckets = {} :: { [number]: { [string]: { Count: number, ResetAt: number } } }
DataService._studioMemoryStore = {} :: { [string]: any }
DataService._useFallbackMemory = false
DataService._dataStore = nil :: DataStore?

local function deepCopy(tbl: any): any
    if type(tbl) ~= "table" then
        return tbl
    end
    local copy = {}
    for k, v in pairs(tbl) do
        copy[deepCopy(k)] = deepCopy(v)
    end
    return copy
end

function DataService.CreateDefaultProfile(): { [string]: any }
    return {
        SaveVersion = CURRENT_SCHEMA_VERSION,
        CreatedAt = os.time(),
        UpdatedAt = os.time(),
        HasStartedJourney = false,

        Customization = {
            CharacterName = "Starlight",
            HairStyle = "StarlightLong",
            HairColor = "MidnightSilk",
            OutfitPalette = "TulipWaltz",
            EyeColor = "Amethyst",
            Accessory = "PurpleTulipPin",
            SkinTone = "WarmIvory",
        },

        CurrentChapter = 1,
        CompletedChapters = {},
        ChapterProgress = {}, -- [objectiveId] = number
        EndlessModeUnlocked = false,

        SideQuestProgress = {}, -- [questId] = number
        CompletedSideQuests = {}, -- [questId] = true

        Stardust = 120,
        Inventory = {
            PurpleTulipPetal = 1,
            Seed_PurpleTulip = 3,
            Seed_SakuraDawn = 2,
            WildHoney = 2,
            AstralWheat = 2,
            Dish_SakuraHoneyTea = 1,
        },

        Expeditions = {}, -- [trailId] = { NextStep, CompletedAt }
        DiscoveredStories = {}, -- region-specific discoveries, keyed by stable ID
        CollectedWorldNodes = {}, -- [collectibleId] = true (anti-duplicate!)
        SolvedPuzzles = {}, -- [puzzleId] = true
        ReadLoreBooks = {}, -- [bookId] = true
        CaughtFishSpecies = {}, -- [itemId] = { Count = n, MaxKg = w }
        CaughtFishRegions = {}, -- [regionId] = number of catches since regional tracking began
        CookedRecipeCounts = {}, -- [recipeId] = n
        TotalHarvestedFlowers = 0,
        TotalBondMoments = 0,

        UnlockedRegions = {
            ForgottenGarden = true,
        },
        LastRegion = "ForgottenGarden",
        FountainWishMade = false,
        Constellations = {}, -- completed stargazing sites

        UnlockedCinematics = {
            Cine_Ch01_Awakening = true,
        },

        Achievements = {}, -- [achId] = os.time()

        GardenPlots = {
            -- 8 plots outside Starlight Cottage
            ["1"] = { SeedId = "Seed_PurpleTulip", PlantedAt = 0, Watered = true, Ready = true },
        },

        HomeState = {
            LightingTheme = "WarmLantern",
            OwnedThemes = { WarmLantern = true },
            OwnedFurniture = { CanopyBed = true, CottageHearth = true, AstralTeaTable = true },
            PlacedFurniture = { CanopyBed = true, CottageHearth = true, AstralTeaTable = true },
        },

        MountUnlocked = false,

        PhotoAlbum = {}, -- up to 24 saved compositions
        PhotoRewardedRegions = {}, -- one discovery bonus per region

        Anniversary = {
            RoomUnlocked = false,
            LetterRead = false,
            SecretCompartmentOpened = false,
        },

        Proposal = {
            ProposalCompleted = false,
            ProposalChoice = nil, -- "Yes" | "HoldMe"
            RingKeepsakeUnlocked = false,
            VisitedPostProposalMemories = {}, -- [echoId] = true
            ProposalReplayCount = 0,
        },

        Settings = {
            MusicVolume = 0.75,
            AmbienceVolume = 0.70,
            SFXVolume = 0.85,
            VoiceVolume = 0.90,
            GraphicsQuality = "Auto", -- "Low" | "Medium" | "High" | "Auto"
            ParticleDensity = "High",
            CameraSensitivity = 1.0,
        },

        ActiveBuffs = {}, -- [buffType] = { Multiplier = n, ExpiresAt = tick }
    }
end

function DataService.MigrateProfile(raw: any): { [string]: any }
    local defaults = DataService.CreateDefaultProfile()
    if type(raw) ~= "table" then
        return defaults
    end

    local function reconcile(target: any, template: any)
        for k, defVal in pairs(template) do
            if target[k] == nil then
                target[k] = deepCopy(defVal)
            elseif type(defVal) == "table" and type(target[k]) == "table" then
                -- Only recursively reconcile dictionary schemas with known keys
                if next(defVal) ~= nil and k ~= "GardenPlots" and k ~= "Inventory" then
                    reconcile(target[k], defVal)
                end
            end
        end
    end

    reconcile(raw, defaults)
    -- Sparse plots are a string-keyed dictionary, not a sparse DataStore array.
    for i = 1, 8 do
        if raw.GardenPlots[i] ~= nil then
            if raw.GardenPlots[tostring(i)] == nil then raw.GardenPlots[tostring(i)] = raw.GardenPlots[i] end
            raw.GardenPlots[i] = nil
        end
    end
    if (tonumber(raw.SaveVersion) or 1) < CURRENT_SCHEMA_VERSION then
        -- v1 -> v2 migration ensures ForgottenGarden & Ch1 cinematic are unlocked
        raw.UnlockedRegions = raw.UnlockedRegions or {}
        raw.UnlockedRegions.ForgottenGarden = true
        raw.UnlockedCinematics = raw.UnlockedCinematics or {}
        raw.UnlockedCinematics.Cine_Ch01_Awakening = true
        raw.SaveVersion = CURRENT_SCHEMA_VERSION
    end
    return raw
end

function DataService.Init()
    local ok, storeOrErr = pcall(function()
        return DataStoreService:GetDataStore(SAVE_STORE_NAME)
    end)
    if ok and storeOrErr then
        DataService._dataStore = storeOrErr
    else
        DataService._useFallbackMemory = true
        warn("[Asteria DataService] Studio API Services disabled or offline; using safe session store.")
    end

    task.spawn(function()
        while true do
            task.wait(AUTOSAVE_INTERVAL_SECONDS)
            for _, player in ipairs(Players:GetPlayers()) do
                if DataService._dirty[player.UserId] then
                    DataService.SavePlayer(player)
                end
            end
        end
    end)

    game:BindToClose(function()
        for _, player in ipairs(Players:GetPlayers()) do
            DataService.SavePlayer(player)
        end
        if not RunService:IsStudio() then
            task.wait(2)
        end
    end)
end

function DataService.CheckRateLimit(player: Player, endpointName: string): boolean
    local uid = player.UserId
    local userBuckets = DataService._rateBuckets[uid]
    if not userBuckets then
        userBuckets = {}
        DataService._rateBuckets[uid] = userBuckets
    end

    local now = os.clock()
    local maxAllowed = RemoteProtocol.RateLimits[endpointName] or 15
    local bucket = userBuckets[endpointName]
    if not bucket or now >= bucket.ResetAt then
        userBuckets[endpointName] = { Count = 1, ResetAt = now + 5.0 }
        return true
    end

    if bucket.Count >= maxAllowed then
        return false
    end
    bucket.Count += 1
    return true
end

function DataService.LoadPlayer(player: Player): ({ [string]: any }, boolean)
    local uid = player.UserId
    while DataService._loading[uid] do task.wait() end
    if DataService._profiles[uid] then
        return DataService._profiles[uid], not DataService._loadFailed[uid] and not DataService._useFallbackMemory
    end
    DataService._loading[uid] = true
    local key = "Player_" .. tostring(player.UserId)
    local loadedData: any = nil
    local usedCloud = false

    if DataService._dataStore and not DataService._useFallbackMemory then
        for attempt = 1, MAX_RETRIES do
            local ok, res = pcall(function()
                return (DataService._dataStore :: DataStore):GetAsync(key)
            end)
            if ok then
                loadedData = res
                usedCloud = true
                break
            else
                if RunService:IsStudio() and (string.find(tostring(res), "StudioAccessToApisNotAllowed", 1, true)
                    or string.find(tostring(res), "403", 1, true)) then
                    DataService._useFallbackMemory = true
                    loadedData = DataService._studioMemoryStore[key]
                    break
                end
                task.wait(0.6 * (2 ^ (attempt - 1)))
            end
        end
    else
        loadedData = DataService._studioMemoryStore[key]
    end

    if not usedCloud and not DataService._useFallbackMemory then
        -- Never overwrite an existing cloud save after a failed read.
        DataService._loadFailed[uid] = true
        warn("[Asteria DataService] Read failed; cloud writes disabled for this session:", player.Name)
    end
    local profile = DataService.MigrateProfile(loadedData)
    DataService._profiles[uid] = profile
    DataService._dirty[uid] = false
    DataService._revision[uid] = 0
    DataService._loading[uid] = nil
    return profile, usedCloud
end

function DataService.GetProfile(player: Player): { [string]: any }?
    return DataService._profiles[player.UserId]
end

function DataService.MarkDirty(player: Player)
    if DataService._profiles[player.UserId] then
        DataService._dirty[player.UserId] = true
        DataService._revision[player.UserId] = (DataService._revision[player.UserId] or 0) + 1
    end
end

function DataService.SavePlayer(player: Player): boolean
    local profile = DataService._profiles[player.UserId]
    if not profile then
        return false
    end

    local uid = player.UserId
    if DataService._loadFailed[uid] then return false end
    while DataService._saving[uid] do task.wait() end
    DataService._saving[uid] = true
    local revision = DataService._revision[uid] or 0
    profile.UpdatedAt = os.time()
    local snapshot = deepCopy(profile)
    -- Strip transient runtime buffs before persisting
    snapshot.ActiveBuffs = {}

    local key = "Player_" .. tostring(player.UserId)
    DataService._studioMemoryStore[key] = snapshot

    if DataService._dataStore and not DataService._useFallbackMemory then
        for attempt = 1, MAX_RETRIES do
            local ok, err = pcall(function()
                (DataService._dataStore :: DataStore):UpdateAsync(key, function(_oldValue)
                    return snapshot
                end)
            end)
            if ok then
                if DataService._revision[uid] == revision then DataService._dirty[uid] = false end
                DataService._saving[uid] = nil
                return true
            else
                if RunService:IsStudio() and (string.find(tostring(err), "StudioAccessToApisNotAllowed", 1, true)
                    or string.find(tostring(err), "403", 1, true)) then
                    DataService._useFallbackMemory = true
                    if DataService._revision[uid] == revision then DataService._dirty[uid] = false end
                    DataService._saving[uid] = nil
                    return false
                end
                task.wait(0.75 * (2 ^ (attempt - 1)))
            end
        end
        warn("[Asteria DataService] Cloud save retries exhausted for", player.Name)
        DataService._saving[uid] = nil
        return false
    end

    if DataService._revision[uid] == revision then DataService._dirty[uid] = false end
    DataService._saving[uid] = nil
    return false -- session memory is not durable cloud persistence
end

function DataService.CleanupPlayer(player: Player)
    DataService.SavePlayer(player)
    DataService._profiles[player.UserId] = nil
    DataService._dirty[player.UserId] = nil
    DataService._revision[player.UserId] = nil
    DataService._loadFailed[player.UserId] = nil
    DataService._rateBuckets[player.UserId] = nil
end

function DataService.AddItem(player: Player, itemId: string, count: number)
    local profile = DataService.GetProfile(player)
    if not profile or count <= 0 then
        return
    end
    local current = tonumber(profile.Inventory[itemId]) or 0
    profile.Inventory[itemId] = current + math.floor(count)
    DataService.MarkDirty(player)
end

function DataService.ConsumeItem(player: Player, itemId: string, count: number): boolean
    local profile = DataService.GetProfile(player)
    if not profile or count <= 0 then
        return false
    end
    local current = tonumber(profile.Inventory[itemId]) or 0
    if current < count then
        return false
    end
    local remaining = current - count
    if remaining <= 0 then
        profile.Inventory[itemId] = nil
    else
        profile.Inventory[itemId] = remaining
    end
    DataService.MarkDirty(player)
    return true
end

return DataService
