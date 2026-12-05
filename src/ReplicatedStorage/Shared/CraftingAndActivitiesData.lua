--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Gardening, Fishing, Cooking, Home Customization, & Mount Configurations
]]

local CraftingAndActivitiesData = {}

-- 1. GARDENING SPECIES (8 plots outside Starlight Cottage)
CraftingAndActivitiesData.GardenPlants = {
    Seed_PurpleTulip = {
        SeedId = "Seed_PurpleTulip",
        HarvestItemId = "PurpleTulipPetal",
        DisplayName = "Starlight Purple Tulip",
        GrowSeconds = 35,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 4,
        BloomColor = Color3.fromRGB(156, 88, 236),
        AccentColor = Color3.fromRGB(251, 191, 36),
    },
    Seed_SakuraDawn = {
        SeedId = "Seed_SakuraDawn",
        HarvestItemId = "SakuraDawnbloom",
        DisplayName = "Sakura Dawnbloom",
        GrowSeconds = 25,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 5,
        BloomColor = Color3.fromRGB(246, 158, 202),
        AccentColor = Color3.fromRGB(255, 232, 244),
    },
    Seed_MoonveilLily = {
        SeedId = "Seed_MoonveilLily",
        HarvestItemId = "MoonveilLily",
        DisplayName = "Moonveil Biolume Lily",
        GrowSeconds = 45,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 3,
        BloomColor = Color3.fromRGB(88, 234, 238),
        AccentColor = Color3.fromRGB(168, 128, 255),
    },
    Seed_NebulaOrchid = {
        SeedId = "Seed_NebulaOrchid",
        HarvestItemId = "NebulaOrchid",
        DisplayName = "Nebula Sky-Orchid",
        GrowSeconds = 55,
        WaterSpeedMultiplier = 2.2,
        YieldMin = 1,
        YieldMax = 3,
        BloomColor = Color3.fromRGB(132, 78, 224),
        AccentColor = Color3.fromRGB(251, 191, 36),
    },
    Seed_AuroraRose = {
        SeedId = "Seed_AuroraRose",
        HarvestItemId = "AuroraRose",
        DisplayName = "Aurora Twilight Rose",
        GrowSeconds = 50,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 3,
        BloomColor = Color3.fromRGB(244, 114, 182),
        AccentColor = Color3.fromRGB(253, 224, 71),
    },
    Seed_Frostbell = {
        SeedId = "Seed_Frostbell",
        HarvestItemId = "FrostbellBloom",
        DisplayName = "Everafter Frostbell",
        GrowSeconds = 45,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 4,
        BloomColor = Color3.fromRGB(165, 228, 255),
        AccentColor = Color3.fromRGB(248, 250, 252),
    },
    Seed_Hibiscus = {
        SeedId = "Seed_Hibiscus",
        HarvestItemId = "SuncoastHibiscus",
        DisplayName = "Starfall Sunset Hibiscus",
        GrowSeconds = 35,
        WaterSpeedMultiplier = 2.0,
        YieldMin = 2,
        YieldMax = 4,
        BloomColor = Color3.fromRGB(255, 138, 108),
        AccentColor = Color3.fromRGB(251, 191, 36),
    },
    Seed_EternalStarbloom = {
        SeedId = "Seed_EternalStarbloom",
        HarvestItemId = "EternalStarbloom",
        DisplayName = "Eternal Starbloom",
        GrowSeconds = 70,
        WaterSpeedMultiplier = 2.5,
        YieldMin = 1,
        YieldMax = 2,
        BloomColor = Color3.fromRGB(251, 191, 36),
        AccentColor = Color3.fromRGB(255, 250, 220),
    },
}

-- 2. FISHING BIOMES & WEIGHTED CATCH POOLS
CraftingAndActivitiesData.FishingPools = {
    ForgottenGarden = {
        SpotName = "River of Whispers & Twinveil Basin",
        SweetSpotWidth = 0.28,
        Pool = {
            { ItemId = "Fish_PetalMinnow", Weight = 50, MinKg = 0.2, MaxKg = 0.9 },
            { ItemId = "Fish_VioletCarp", Weight = 30, MinKg = 1.2, MaxKg = 4.6 },
            { ItemId = "Fish_GrottoEel", Weight = 15, MinKg = 1.8, MaxKg = 5.5 },
            { ItemId = "Fish_GardenLeviathan", Weight = 5, MinKg = 8.5, MaxKg = 18.0 },
        },
    },
    Lunaria = {
        SpotName = "Lantern Reflection Canal",
        SweetSpotWidth = 0.26,
        Pool = {
            { ItemId = "Fish_PetalMinnow", Weight = 44, MinKg = 0.25, MaxKg = 1.0 },
            { ItemId = "Fish_VioletCarp", Weight = 34, MinKg = 1.4, MaxKg = 5.0 },
            { ItemId = "Fish_PrismAngelfish", Weight = 16, MinKg = 1.0, MaxKg = 3.4 },
            { ItemId = "Fish_GardenLeviathan", Weight = 6, MinKg = 9.0, MaxKg = 19.2 },
        },
    },
    PromiseBeyondStars = {
        SpotName = "Mirror Lake of Promises",
        SweetSpotWidth = 0.27,
        Pool = {
            { ItemId = "Fish_VioletCarp", Weight = 42, MinKg = 1.5, MaxKg = 5.2 },
            { ItemId = "Fish_PrismAngelfish", Weight = 32, MinKg = 1.1, MaxKg = 3.8 },
            { ItemId = "Fish_MoonscaleKoi", Weight = 18, MinKg = 2.0, MaxKg = 5.8 },
            { ItemId = "Fish_ConstellationCoelacanth", Weight = 8, MinKg = 15.0, MaxKg = 36.0 },
        },
    },
    MoonveilForest = {
        SpotName = "Sporelight Mirror Pool",
        SweetSpotWidth = 0.24,
        Pool = {
            { ItemId = "Fish_SporeTetra", Weight = 46, MinKg = 0.15, MaxKg = 0.7 },
            { ItemId = "Fish_BanyanCatfish", Weight = 30, MinKg = 2.0, MaxKg = 6.8 },
            { ItemId = "Fish_MoonscaleKoi", Weight = 17, MinKg = 1.6, MaxKg = 5.2 },
            { ItemId = "Fish_SylvanRay", Weight = 7, MinKg = 7.0, MaxKg = 16.4 },
        },
    },
    OceanOfStars = {
        SpotName = "Crescent Astral Pool",
        SweetSpotWidth = 0.20,
        Pool = {
            { ItemId = "Fish_CloudGuppy", Weight = 44, MinKg = 0.1, MaxKg = 0.6 },
            { ItemId = "Fish_PrismAngelfish", Weight = 30, MinKg = 0.9, MaxKg = 3.2 },
            { ItemId = "Fish_NebulaJelly", Weight = 19, MinKg = 1.5, MaxKg = 4.8 },
            { ItemId = "Fish_ConstellationCoelacanth", Weight = 7, MinKg = 14.0, MaxKg = 34.0 },
        },
    },
    StarfallCoast = {
        SpotName = "Tidewhisper Pier & Coral Shoals",
        SweetSpotWidth = 0.23,
        Pool = {
            { ItemId = "Fish_SunBream", Weight = 46, MinKg = 0.8, MaxKg = 3.4 },
            { ItemId = "Fish_CoralSeahorse", Weight = 28, MinKg = 0.2, MaxKg = 0.8 },
            { ItemId = "Fish_GalleonSnapper", Weight = 19, MinKg = 3.2, MaxKg = 9.5 },
            { ItemId = "Fish_StarlightMarlin", Weight = 7, MinKg = 22.0, MaxKg = 68.0 },
        },
    },
    EverafterHighlands = {
        SpotName = "Mirrorfrost Ice-Fishing Hole",
        SweetSpotWidth = 0.21,
        Pool = {
            { ItemId = "Fish_FrostSmelt", Weight = 45, MinKg = 0.3, MaxKg = 1.1 },
            { ItemId = "Fish_GlacierChar", Weight = 29, MinKg = 2.4, MaxKg = 7.6 },
            { ItemId = "Fish_CrystalNautilus", Weight = 19, MinKg = 1.8, MaxKg = 5.0 },
            { ItemId = "Fish_AuroraSturgeon", Weight = 7, MinKg = 18.0, MaxKg = 52.0 },
        },
    },
}

-- 3. COOKING RECIPES (Interactive Kitchen in Cottage, Mooncrumb Café, & Coastal Hearth)
CraftingAndActivitiesData.Recipes = {
    {
        Id = "Recipe_SakuraTea",
        OutputItemId = "Dish_SakuraHoneyTea",
        Name = "Sakura Blossom Honey Tea",
        Ingredients = { { ItemId = "SakuraDawnbloom", Count = 2 }, { ItemId = "WildHoney", Count = 1 } },
        StardustReward = 20,
    },
    {
        Id = "Recipe_StarTart",
        OutputItemId = "Dish_LunariaStarTart",
        Name = "Lunaria Starlight Berry Tart",
        Ingredients = { { ItemId = "AstralWheat", Count = 2 }, { ItemId = "Starberry", Count = 2 }, { ItemId = "WildHoney", Count = 1 } },
        StardustReward = 35,
    },
    {
        Id = "Recipe_MoonveilRisotto",
        OutputItemId = "Dish_MoonveilRisotto",
        Name = "Mooncap Truffle Risotto",
        Ingredients = { { ItemId = "LuminousMushroom", Count = 2 }, { ItemId = "MoonveilDewdrop", Count = 1 }, { ItemId = "AstralWheat", Count = 1 } },
        StardustReward = 45,
    },
    {
        Id = "Recipe_GrilledBream",
        OutputItemId = "Dish_GrilledSeaBream",
        Name = "Salt-Crusted Starfall Sea Bream",
        Ingredients = { { ItemId = "Fish_SunBream", Count = 1 }, { ItemId = "SeaSaltCrystal", Count = 1 } },
        StardustReward = 45,
    },
    {
        Id = "Recipe_EverafterCocoa",
        OutputItemId = "Dish_EverafterCocoa",
        Name = "Snowhearth Spiced Hot Cocoa",
        Ingredients = { { ItemId = "HighlandCocoa", Count = 2 }, { ItemId = "WildHoney", Count = 1 } },
        StardustReward = 35,
    },
    {
        Id = "Recipe_NebulaParfait",
        OutputItemId = "Dish_NebulaParfait",
        Name = "Ocean-of-Stars Layered Parfait",
        Ingredients = { { ItemId = "Starberry", Count = 3 }, { ItemId = "NebulaOrchid", Count = 1 }, { ItemId = "WildHoney", Count = 1 } },
        StardustReward = 65,
    },
    {
        Id = "Recipe_MoonscaleStew",
        OutputItemId = "Dish_MoonscaleStew",
        Name = "Luminous Koi Lantern Broth",
        Ingredients = { { ItemId = "Fish_MoonscaleKoi", Count = 1 }, { ItemId = "LuminousMushroom", Count = 1 }, { ItemId = "SeaSaltCrystal", Count = 1 } },
        StardustReward = 75,
    },
    {
        Id = "Recipe_AnniversaryCake",
        OutputItemId = "Dish_AnniversaryTulipCake",
        Name = "Starlight Tulip Anniversary Cake",
        Ingredients = {
            { ItemId = "PurpleTulipPetal", Count = 3 },
            { ItemId = "AstralWheat", Count = 2 },
            { ItemId = "WildHoney", Count = 2 },
            { ItemId = "Starberry", Count = 2 },
        },
        StardustReward = 150,
    },
}

-- 4. HOME CUSTOMIZATION SLOTS (Starlight Cottage)
CraftingAndActivitiesData.HomeCustomization = {
    LightingThemes = {
        { Id = "WarmLantern", Name = "Warm Lunaria Amber", Color = Color3.fromRGB(255, 204, 136), Cost = 0 },
        { Id = "TulipTwilight", Name = "Purple Tulip Twilight", Color = Color3.fromRGB(186, 128, 255), Cost = 80 },
        { Id = "AuroraRose", Name = "Aurora Rose Glow", Color = Color3.fromRGB(244, 132, 194), Cost = 100 },
        { Id = "MoonveilCyan", Name = "Moonveil Sylvan Mist", Color = Color3.fromRGB(112, 236, 245), Cost = 120 },
        { Id = "StardustGold", Name = "Celestial Stardust Gold", Color = Color3.fromRGB(251, 208, 92), Cost = 150 },
    },
    FurnitureUpgrades = {
        { Id = "CanopyBed", Slot = "Bedroom", Name = "Starlight Silk Canopy Bed", Cost = 0, DefaultOwned = true },
        { Id = "RoyalTulipBed", Slot = "Bedroom", Name = "Lavender Velvet Four-Poster Bed", Cost = 180, DefaultOwned = false },
        { Id = "CottageHearth", Slot = "Kitchen", Name = "Copper & Brick Artisan Stove", Cost = 0, DefaultOwned = true },
        { Id = "AstralTeaTable", Slot = "Living", Name = "Carved Oak & Tulip Tea Set", Cost = 0, DefaultOwned = true },
        { Id = "CelestialGramophone", Slot = "Living", Name = "Brass Starlight Music Box", Cost = 140, DefaultOwned = false },
        { Id = "BalconyTelescope", Slot = "Balcony", Name = "Brass Stargazer Telescope", Cost = 160, DefaultOwned = false },
        { Id = "BalconyLanternArch", Slot = "Balcony", Name = "Aurora Hanging Lantern Garland", Cost = 120, DefaultOwned = false },
        { Id = "GardenFountain", Slot = "Garden", Name = "Miniature Lotus Birdbath", Cost = 150, DefaultOwned = false },
        { Id = "TulipArchway", Slot = "Garden", Name = "Trellis Arch of Purple Tulips", Cost = 200, DefaultOwned = false },
    },
}

-- 5. MOUNT CONFIGURATION (Astral Lumina Stag)
CraftingAndActivitiesData.MountConfig = {
    Id = "AstralLuminaStag",
    Name = "Astral Lumina Stag",
    BaseSpeed = 46,
    GallopSpeed = 68,
    TurnRate = 2.8,
    JumpPower = 72,
}

return CraftingAndActivitiesData
