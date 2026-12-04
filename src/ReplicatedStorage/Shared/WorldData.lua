--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete 8-Region Open World + Starlight Cottage + THE ROOM OF US Registry
]]

export type RegionDefinition = {
    Id: string,
    Order: number,
    Name: string,
    Subtitle: string,
    Description: string,
    Center: Vector3,
    Radius: number,
    SpawnCFrame: CFrame,
    FastTravelCFrame: CFrame,
    UnlockedByDefault: boolean,
    RequiredChapter: number,
    Hidden: boolean?,
    MapPinUV: Vector2,
    MusicTrackId: string,
    AmbienceProfile: string,
    WeatherPool: { string },
    LightingPreset: {
        Ambient: Color3,
        OutdoorAmbient: Color3,
        ColorShiftTop: Color3,
        ColorShiftBottom: Color3,
        FogColor: Color3,
        AtmosphereDensity: number,
        AtmosphereColor: Color3,
        AtmosphereDecay: Color3,
        Brightness: number,
        BloomIntensity: number,
    },
    Landmarks: { { Id: string, Name: string, Position: Vector3, Description: string } },
}

local WorldData = {}

WorldData.Regions = {
    ForgottenGarden = {
        Id = "ForgottenGarden",
        Order = 1,
        Name = "The Forgotten Garden",
        Subtitle = "Valley of Purple Tulips & First Dawn",
        Description = "A sweeping emerald-and-lavender valley crowned by the colossal Tree of First Meeting, twin waterfalls, ancient marble ruins, sakura groves, and endless fields of purple tulips.",
        Center = Vector3.new(0, 24, 0),
        Radius = 720,
        SpawnCFrame = CFrame.new(0, 29, 68) * CFrame.Angles(0, 0, 0),
        FastTravelCFrame = CFrame.new(18, 29, 48) * CFrame.Angles(0, math.rad(15), 0),
        UnlockedByDefault = true,
        RequiredChapter = 1,
        MapPinUV = Vector2.new(0.50, 0.56),
        MusicTrackId = "ForgottenGarden_Theme",
        AmbienceProfile = "ValleyMeadow",
        WeatherPool = { "SakuraBreeze", "ClearStarlight", "GoldenSunset", "GentleRain" },
        LightingPreset = {
            Ambient = Color3.fromRGB(72, 62, 108),
            OutdoorAmbient = Color3.fromRGB(116, 104, 156),
            ColorShiftTop = Color3.fromRGB(246, 188, 224),
            ColorShiftBottom = Color3.fromRGB(68, 56, 112),
            FogColor = Color3.fromRGB(168, 146, 212),
            AtmosphereDensity = 0.28,
            AtmosphereColor = Color3.fromRGB(218, 188, 244),
            AtmosphereDecay = Color3.fromRGB(98, 72, 146),
            Brightness = 2.5,
            BloomIntensity = 0.55,
        },
        Landmarks = {
            { Id = "TreeOfFirstMeeting", Name = "Tree of First Meeting", Position = Vector3.new(0, 34, -120), Description = "The ancient luminous sakura-celestial tree where your journey with Hatsuki begins." },
            { Id = "PurpleTulipMeadow", Name = "Purple Tulip Fields", Position = Vector3.new(150, 26, 40), Description = "Rolling meadows carpeted with blooming starlight purple tulips." },
            { Id = "TwinveilWaterfall", Name = "Twinveil Falls & Secret Grotto", Position = Vector3.new(260, 40, -210), Description = "Thundering silver cascades concealing a crystal memory cave behind the water." },
            { Id = "RuinsOfFirstDawn", Name = "Ruins of First Dawn", Position = Vector3.new(-190, 30, -180), Description = "Fluted marble colonnades housing the Constellation Sundial Puzzle." },
            { Id = "StarlightCottage", Name = "Starlight Cottage (Your Home)", Position = Vector3.new(-240, 32, 120), Description = "Your customizable two-story sanctuary with flower garden, kitchen, and photo wall." },
        },
    },

    Lunaria = {
        Id = "Lunaria",
        Order = 2,
        Name = "Lunaria, City of Lanterns",
        Subtitle = "The Twilight Metropolis That Never Sleeps",
        Description = "A romantic canal-and-plaza fantasy city draped in thousands of warm glowing lanterns, bustling cafés, rooftop walkways, tailor boutiques, and the Astral Express Train Station.",
        Center = Vector3.new(1150, 28, -200),
        Radius = 680,
        SpawnCFrame = CFrame.new(980, 31, -200) * CFrame.Angles(0, math.rad(-90), 0),
        FastTravelCFrame = CFrame.new(1110, 31, -170) * CFrame.Angles(0, math.rad(-45), 0),
        UnlockedByDefault = false,
        RequiredChapter = 2,
        MapPinUV = Vector2.new(0.76, 0.48),
        MusicTrackId = "Lunaria_Theme",
        AmbienceProfile = "LanternCity",
        WeatherPool = { "ClearStarlight", "MeteorShower", "GentleRain", "GoldenSunset" },
        LightingPreset = {
            Ambient = Color3.fromRGB(88, 66, 98),
            OutdoorAmbient = Color3.fromRGB(132, 98, 138),
            ColorShiftTop = Color3.fromRGB(255, 206, 152),
            ColorShiftBottom = Color3.fromRGB(58, 42, 92),
            FogColor = Color3.fromRGB(118, 88, 148),
            AtmosphereDensity = 0.25,
            AtmosphereColor = Color3.fromRGB(244, 188, 168),
            AtmosphereDecay = Color3.fromRGB(76, 52, 118),
            Brightness = 2.2,
            BloomIntensity = 0.72,
        },
        Landmarks = {
            { Id = "StarlightPlazaFountain", Name = "Grand Wishing Fountain", Position = Vector3.new(1150, 30, -200), Description = "The octagonal lotus fountain at the heart of Lunaria's lantern plaza." },
            { Id = "MooncrumbCafe", Name = "Mooncrumb Bakery & Café", Position = Vector3.new(1090, 30, -275), Description = "Warm pastry café with outdoor parasols and an interactive Cooking Hearth." },
            { Id = "StarweaverBoutique", Name = "Starweaver Tailor Boutique", Position = Vector3.new(1215, 30, -275), Description = "Artisan atelier offering outfit tailoring and appearance customization." },
            { Id = "AstralTrainStation", Name = "Astral Express Station", Position = Vector3.new(1380, 34, -200), Description = "Vaulted glass-and-brass celestial railway terminal overlooking the eastern sky." },
            { Id = "LunariaRooftopBridge", Name = "Lantern Sky-Bridge Overlook", Position = Vector3.new(1150, 58, -120), Description = "Elevated timber bridge strung between rooftops for watching fireworks together." },
        },
    },

    MoonveilForest = {
        Id = "MoonveilForest",
        Order = 3,
        Name = "Moonveil Forest",
        Subtitle = "Sanctuary of Giant Bioluminescent Trees",
        Description = "An ancient cathedral woodland of towering rune-veined trees, giant luminous mushrooms, mist-veiled waterfalls, resonant chime monoliths, and firefly trails.",
        Center = Vector3.new(-1150, 30, -350),
        Radius = 680,
        SpawnCFrame = CFrame.new(-960, 33, -320) * CFrame.Angles(0, math.rad(90), 0),
        FastTravelCFrame = CFrame.new(-1110, 33, -330) * CFrame.Angles(0, math.rad(35), 0),
        UnlockedByDefault = false,
        RequiredChapter = 4,
        MapPinUV = Vector2.new(0.22, 0.45),
        MusicTrackId = "MoonveilForest_Theme",
        AmbienceProfile = "MysticForest",
        WeatherPool = { "ClearStarlight", "GentleRain", "AuroraBorealis" },
        LightingPreset = {
            Ambient = Color3.fromRGB(44, 72, 96),
            OutdoorAmbient = Color3.fromRGB(68, 112, 138),
            ColorShiftTop = Color3.fromRGB(122, 238, 232),
            ColorShiftBottom = Color3.fromRGB(32, 46, 82),
            FogColor = Color3.fromRGB(64, 108, 136),
            AtmosphereDensity = 0.36,
            AtmosphereColor = Color3.fromRGB(116, 214, 226),
            AtmosphereDecay = Color3.fromRGB(36, 54, 98),
            Brightness = 1.9,
            BloomIntensity = 0.80,
        },
        Landmarks = {
            { Id = "ElderMoonbanyan", Name = "The Elder Moon-Banyan", Position = Vector3.new(-1150, 38, -350), Description = "A colossal hollow spirit tree illuminated by cyan-violet rune veins." },
            { Id = "HarmonicChimeRuins", Name = "Sylvan Resonance Monoliths", Position = Vector3.new(-1260, 34, -440), Description = "Four ancient musical rune pillars guarding the Forest Spirit's memory." },
            { Id = "SporelightPond", Name = "Sporelight Mirror Pool", Position = Vector3.new(-1060, 30, -470), Description = "Tranquil bioluminescent forest pond home to rare Moonscale Koi." },
            { Id = "EchoingHollowCave", Name = "Echoing Crystal Hollow", Position = Vector3.new(-1310, 32, -250), Description = "A mossy cavern glowing with Moonveil Lilies and crystal stalagmites." },
        },
    },

    OceanOfStars = {
        Id = "OceanOfStars",
        Order = 4,
        Name = "Ocean of Stars",
        Subtitle = "Celestial Archipelago Above the Clouds",
        Description = "Nine shimmering floating islands linked by translucent crystal bridges, suspended waterfalls, drifting cloud seas, and the Grand Celestial Observatory.",
        Center = Vector3.new(200, 340, -1450),
        Radius = 740,
        SpawnCFrame = CFrame.new(200, 346, -1180) * CFrame.Angles(0, 0, 0),
        FastTravelCFrame = CFrame.new(200, 346, -1380) * CFrame.Angles(0, 0, 0),
        UnlockedByDefault = false,
        RequiredChapter = 7,
        MapPinUV = Vector2.new(0.56, 0.24),
        MusicTrackId = "OceanOfStars_Theme",
        AmbienceProfile = "CelestialSky",
        WeatherPool = { "ClearStarlight", "MeteorShower", "AuroraBorealis" },
        LightingPreset = {
            Ambient = Color3.fromRGB(68, 72, 128),
            OutdoorAmbient = Color3.fromRGB(112, 118, 188),
            ColorShiftTop = Color3.fromRGB(186, 214, 255),
            ColorShiftBottom = Color3.fromRGB(48, 42, 108),
            FogColor = Color3.fromRGB(92, 98, 176),
            AtmosphereDensity = 0.20,
            AtmosphereColor = Color3.fromRGB(168, 186, 255),
            AtmosphereDecay = Color3.fromRGB(54, 46, 124),
            Brightness = 2.6,
            BloomIntensity = 0.85,
        },
        Landmarks = {
            { Id = "GrandObservatory", Name = "Grand Celestial Observatory", Position = Vector3.new(200, 358, -1450), Description = "Domed marble rotunda housing the rotating brass Armillary Sphere & Starlight Beam Puzzle." },
            { Id = "PrismaticSkyBridge", Name = "Prismatic Crystal Span", Position = Vector3.new(200, 344, -1290), Description = "A shimmering bridge of starlight glass suspended above billowing clouds." },
            { Id = "CrescentHiddenIsle", Name = "Hidden Crescent Isle", Position = Vector3.new(420, 392, -1580), Description = "High floating sanctuary with an astral pool and celestial waterfall." },
        },
    },

    MemoryArchive = {
        Id = "MemoryArchive",
        Order = 5,
        Name = "The Memory Archive",
        Subtitle = "Cathedral Library of Unfinished Stories",
        Description = "A soaring multi-floor sanctuary of carved mahogany bookshelves, stained-glass rose windows, floating illuminated manuscripts, reading alcoves, and sliding secret bookcases.",
        Center = Vector3.new(-1100, 42, -1550),
        Radius = 560,
        SpawnCFrame = CFrame.new(-1100, 45, -1380) * CFrame.Angles(0, 0, 0),
        FastTravelCFrame = CFrame.new(-1100, 45, -1460) * CFrame.Angles(0, 0, 0),
        UnlockedByDefault = false,
        RequiredChapter = 6,
        MapPinUV = Vector2.new(0.25, 0.25),
        MusicTrackId = "MemoryArchive_Theme",
        AmbienceProfile = "GrandLibrary",
        WeatherPool = { "ClearStarlight", "GentleRain" },
        LightingPreset = {
            Ambient = Color3.fromRGB(88, 72, 104),
            OutdoorAmbient = Color3.fromRGB(118, 96, 138),
            ColorShiftTop = Color3.fromRGB(252, 214, 158),
            ColorShiftBottom = Color3.fromRGB(58, 44, 82),
            FogColor = Color3.fromRGB(98, 78, 124),
            AtmosphereDensity = 0.24,
            AtmosphereColor = Color3.fromRGB(224, 192, 168),
            AtmosphereDecay = Color3.fromRGB(68, 48, 96),
            Brightness = 2.1,
            BloomIntensity = 0.62,
        },
        Landmarks = {
            { Id = "ArchiveAtrium", Name = "Astrolabe Reading Atrium", Position = Vector3.new(-1100, 45, -1550), Description = "Central cathedral nave surrounded by four tiers of illuminated lore volumes." },
            { Id = "MovingBookshelfWall", Name = "The Sliding Chronicle Wall", Position = Vector3.new(-1100, 63, -1645), Description = "A mechanical bookcase on the second gallery concealing the Chamber of Unfinished Stories." },
            { Id = "HiddenArchiveChamber", Name = "Secret Chamber & Astral Keyhole", Position = Vector3.new(-1100, 63, -1695), Description = "A quiet vault holding the cipher pedestal linked to February 25, 2024." },
        },
    },

    StarfallCoast = {
        Id = "StarfallCoast",
        Order = 6,
        Name = "Starfall Coast",
        Subtitle = "Horizon of Golden Tides & Falling Stars",
        Description = "Sun-kissed twilight beaches, towering sea cliffs, the sweeping Starfall Lighthouse, Tidewhisper Fishing Village, a sunken star-galleon, luminous sea caves, and romantic sunset lookouts.",
        Center = Vector3.new(1300, 14, 1050),
        Radius = 740,
        SpawnCFrame = CFrame.new(1140, 20, 940) * CFrame.Angles(0, math.rad(-135), 0),
        FastTravelCFrame = CFrame.new(1240, 20, 1010) * CFrame.Angles(0, math.rad(-140), 0),
        UnlockedByDefault = false,
        RequiredChapter = 8,
        MapPinUV = Vector2.new(0.79, 0.77),
        MusicTrackId = "StarfallCoast_Theme",
        AmbienceProfile = "OceanCoast",
        WeatherPool = { "GoldenSunset", "ClearStarlight", "MeteorShower", "GentleRain" },
        LightingPreset = {
            Ambient = Color3.fromRGB(92, 74, 108),
            OutdoorAmbient = Color3.fromRGB(158, 118, 152),
            ColorShiftTop = Color3.fromRGB(255, 178, 142),
            ColorShiftBottom = Color3.fromRGB(58, 78, 128),
            FogColor = Color3.fromRGB(214, 152, 178),
            AtmosphereDensity = 0.26,
            AtmosphereColor = Color3.fromRGB(255, 186, 162),
            AtmosphereDecay = Color3.fromRGB(78, 68, 132),
            Brightness = 2.6,
            BloomIntensity = 0.68,
        },
        Landmarks = {
            { Id = "StarfallLighthouse", Name = "Starfall Headland Lighthouse", Position = Vector3.new(1460, 48, 920), Description = "Striped coastal beacon casting twin starlight beams across the twilight sea." },
            { Id = "TidewhisperDocks", Name = "Tidewhisper Village & Pier", Position = Vector3.new(1260, 16, 1090), Description = "Bustling wooden pier with lantern boats, seafood hearth, and deep-sea fishing." },
            { Id = "SunkenStarGalleon", Name = "Wreck of the Astral Galleon", Position = Vector3.new(1490, 10, 1210), Description = "Ancient timber hull resting on glowing coral shoals." },
            { Id = "SunsetCliffGazebo", Name = "Horizon Sunset Pavilion", Position = Vector3.new(1160, 56, 1180), Description = "Cliffside marble gazebo built for watching the sun melt into the starlit tide." },
        },
    },

    EverafterHighlands = {
        Id = "EverafterHighlands",
        Order = 7,
        Name = "Everafter Highlands",
        Subtitle = "Snow-Crowned Peaks Beneath the Aurora",
        Description = "Majestic alpine summits, frozen mirror lakes, cozy chimney-lit chalets, crystalline ice caves, suspension bridges, and the ancient Temple of Eternal Winter.",
        Center = Vector3.new(-1200, 95, 1050),
        Radius = 740,
        SpawnCFrame = CFrame.new(-1040, 98, 940) * CFrame.Angles(0, math.rad(135), 0),
        FastTravelCFrame = CFrame.new(-1150, 98, 1010) * CFrame.Angles(0, math.rad(145), 0),
        UnlockedByDefault = false,
        RequiredChapter = 8,
        MapPinUV = Vector2.new(0.21, 0.78),
        MusicTrackId = "EverafterHighlands_Theme",
        AmbienceProfile = "AlpineWind",
        WeatherPool = { "AuroraBorealis", "Snowfall", "ClearStarlight" },
        LightingPreset = {
            Ambient = Color3.fromRGB(76, 88, 126),
            OutdoorAmbient = Color3.fromRGB(128, 146, 192),
            ColorShiftTop = Color3.fromRGB(162, 242, 228),
            ColorShiftBottom = Color3.fromRGB(62, 74, 122),
            FogColor = Color3.fromRGB(168, 192, 232),
            AtmosphereDensity = 0.30,
            AtmosphereColor = Color3.fromRGB(192, 222, 255),
            AtmosphereDecay = Color3.fromRGB(68, 84, 142),
            Brightness = 2.4,
            BloomIntensity = 0.66,
        },
        Landmarks = {
            { Id = "SnowhearthVillage", Name = "Snowhearth Chalet Village", Position = Vector3.new(-1160, 96, 1020), Description = "Warm timber chalets with glowing hearths and steaming cocoa." },
            { Id = "MirrorfrostLake", Name = "Mirrorfrost Frozen Lake", Position = Vector3.new(-1290, 92, 1130), Description = "Crystalline frozen lake concealing mythic Glacier Char beneath the ice." },
            { Id = "TempleOfEternalWinter", Name = "Temple of Eternal Winter", Position = Vector3.new(-1360, 148, 940), Description = "High mountain sanctuary housing the Aurora Torch Igniter Puzzle." },
            { Id = "GlacialIceCave", Name = "Prismatic Ice Cavern", Position = Vector3.new(-1080, 94, 1190), Description = "Vaulted sapphire-violet ice cave echoing with harmonic frost crystals." },
        },
    },

    PlaceBeyondTheStars = {
        Id = "PlaceBeyondTheStars",
        Order = 8,
        Name = "The Place Beyond the Stars",
        Subtitle = "Crown of Eternity & Heart of Asteria",
        Description = "The transcendent celestial zenith suspended amidst twin nebulae—home to the Pathway of Ten Memories, upward-flowing starlight waterfalls, interlocking golden halo rings, and the Heart of Asteria.",
        Center = Vector3.new(0, 560, -2750),
        Radius = 700,
        SpawnCFrame = CFrame.new(0, 565, -2520) * CFrame.Angles(0, 0, 0),
        FastTravelCFrame = CFrame.new(0, 565, -2610) * CFrame.Angles(0, 0, 0),
        UnlockedByDefault = false,
        RequiredChapter = 9,
        MapPinUV = Vector2.new(0.50, 0.09),
        MusicTrackId = "PlaceBeyondStars_Theme",
        AmbienceProfile = "CosmicSanctuary",
        WeatherPool = { "MeteorShower", "AuroraBorealis", "ClearStarlight" },
        LightingPreset = {
            Ambient = Color3.fromRGB(84, 68, 136),
            OutdoorAmbient = Color3.fromRGB(138, 114, 204),
            ColorShiftTop = Color3.fromRGB(251, 191, 36),
            ColorShiftBottom = Color3.fromRGB(108, 74, 182),
            FogColor = Color3.fromRGB(88, 62, 148),
            AtmosphereDensity = 0.18,
            AtmosphereColor = Color3.fromRGB(218, 168, 255),
            AtmosphereDecay = Color3.fromRGB(48, 32, 98),
            Brightness = 2.8,
            BloomIntensity = 0.92,
        },
        Landmarks = {
            { Id = "PathwayOfTenMemories", Name = "Pathway of Ten Memories", Position = Vector3.new(0, 563, -2640), Description = "Luminous starlight causeway flanked by ten inscribed chapter steles." },
            { Id = "HeartOfAsteriaAltar", Name = "Cathedral of Eternity", Position = Vector3.new(0, 574, -2810), Description = "The grand celestial amphitheater where the tenth chapter culminates." },
            { Id = "RoomOfUsGateway", Name = "Sanctuary Threshold (02·25·2024)", Position = Vector3.new(0, 576, -2890), Description = "Shimmering constellation arch leading into The Room of Us." },
        },
    },

    RoomOfUs = {
        Id = "RoomOfUs",
        Order = 9,
        Name = "The Room of Us",
        Subtitle = "Hidden Anniversary Sanctuary · February 25, 2024",
        Description = "A private starlit chamber crowned by a living constellation ceiling, arched nebula windows, fresh purple tulips, our February 2024 calendar, photo gallery, heirloom writing desk, hidden keepsake drawer, and your personalized letter.",
        Center = Vector3.new(0, 820, -3600),
        Radius = 180,
        SpawnCFrame = CFrame.new(0, 823, -3568) * CFrame.Angles(0, 0, 0),
        FastTravelCFrame = CFrame.new(0, 823, -3568) * CFrame.Angles(0, 0, 0),
        UnlockedByDefault = false,
        RequiredChapter = 10,
        Hidden = true,
        MapPinUV = Vector2.new(0.50, 0.03),
        MusicTrackId = "RoomOfUs_Anniversary_Theme",
        AmbienceProfile = "SanctuaryLullaby",
        WeatherPool = { "ClearStarlight" },
        LightingPreset = {
            Ambient = Color3.fromRGB(98, 78, 132),
            OutdoorAmbient = Color3.fromRGB(142, 116, 178),
            ColorShiftTop = Color3.fromRGB(251, 204, 168),
            ColorShiftBottom = Color3.fromRGB(92, 64, 138),
            FogColor = Color3.fromRGB(72, 52, 118),
            AtmosphereDensity = 0.14,
            AtmosphereColor = Color3.fromRGB(238, 188, 232),
            AtmosphereDecay = Color3.fromRGB(52, 36, 94),
            Brightness = 2.3,
            BloomIntensity = 0.78,
        },
        Landmarks = {
            { Id = "AnniversaryWritingDesk", Name = "Heirloom Writing Desk & Letter", Position = Vector3.new(0, 823, -3622), Description = "Carved mahogany desk holding the multi-page Anniversary Letter and secret compartment." },
            { Id = "February2024Calendar", Name = "February 25, 2024 Calendar", Position = Vector3.new(22, 827, -3618), Description = "Keepsake wall calendar marking February 25, 2024 in Stardust Gold." },
            { Id = "RoomOfUsPhotoWall", Name = "Memory & Photo Gallery", Position = Vector3.new(-24, 827, -3602), Description = "Illuminated gallery displaying captured moments from across Asteria." },
        },
    },
}

WorldData.RegionOrder = {
    "ForgottenGarden",
    "Lunaria",
    "MoonveilForest",
    "MemoryArchive",
    "OceanOfStars",
    "StarfallCoast",
    "EverafterHighlands",
    "PlaceBeyondTheStars",
    "RoomOfUs",
}

WorldData.StarlightCottageCFrame = CFrame.new(-240, 33, 148) * CFrame.Angles(0, math.rad(180), 0)

-- Environmental Puzzles Registry (6 Regional Puzzles + Secret Anniversary Cipher)
WorldData.Puzzles = {
    SundialConstellation = {
        Id = "SundialConstellation",
        RegionId = "ForgottenGarden",
        Name = "Constellation Sundial of First Dawn",
        Type = "Sequence",
        RequiredSequence = { 1, 2, 3 }, -- Dawn Star -> Tulip Star -> Crown Star
        RewardItem = "MemoryShard_Garden",
        RewardStardust = 120,
        ChapterHook = 2,
    },
    MoonveilChimes = {
        Id = "MoonveilChimes",
        RegionId = "MoonveilForest",
        Name = "Sylvan Resonance Chime Pillars",
        Type = "Sequence",
        RequiredSequence = { 2, 4, 1, 3 }, -- Inscribed on the Elder Banyan tablet
        RewardItem = "HeartOfMoonveil",
        RewardStardust = 180,
        ChapterHook = 5,
    },
    ArchiveSlidingWall = {
        Id = "ArchiveSlidingWall",
        RegionId = "MemoryArchive",
        Name = "Chronicle Index Pedestals",
        Type = "ToggleAll",
        RequiredNodes = 3,
        RewardItem = "UnfinishedManuscript",
        RewardStardust = 200,
        ChapterHook = 6,
    },
    ObservatoryStarBeam = {
        Id = "ObservatoryStarBeam",
        RegionId = "OceanOfStars",
        Name = "Celestial Armillary Alignment",
        Type = "ToggleAll",
        RequiredNodes = 3,
        RewardItem = "AstralPrismCore",
        RewardStardust = 220,
        ChapterHook = 7,
    },
    StarfallTideRunes = {
        Id = "StarfallTideRunes",
        RegionId = "StarfallCoast",
        Name = "Luminous Sea-Cave Tide Seals",
        Type = "Sequence",
        RequiredSequence = { 1, 3, 2 },
        RewardItem = "StarlightPearl",
        RewardStardust = 200,
        ChapterHook = 8,
    },
    EverafterAuroraBraziers = {
        Id = "EverafterAuroraBraziers",
        RegionId = "EverafterHighlands",
        Name = "Braziers of Eternal Winter",
        Type = "ToggleAll",
        RequiredNodes = 4,
        RewardItem = "EverafterFrostCrest",
        RewardStardust = 240,
        ChapterHook = 8,
    },
    AnniversaryCipherLock = {
        Id = "AnniversaryCipherLock",
        RegionId = "MemoryArchive",
        Name = "The Star-Sealed Date Cipher",
        Type = "Code",
        RequiredCode = "02252024",
        RewardItem = "KeyToTheRoomOfUs",
        RewardStardust = 500,
    },
}

-- Deterministically generated 80 World Collectibles across all 8 regions
WorldData.Collectibles = {}
do
    local regionDefs = {
        { Region = "ForgottenGarden", Prefix = "FG_Petal", ItemId = "PurpleTulipPetal", Label = "Starlight Tulip Petal", Base = Vector3.new(0, 27, 0), Radius = 360, Count = 12 },
        { Region = "Lunaria", Prefix = "LU_Ember", ItemId = "LanternSpark", Label = "Lunaria Lantern Spark", Base = Vector3.new(1150, 31, -200), Radius = 280, Count = 10 },
        { Region = "MoonveilForest", Prefix = "MV_Dew", ItemId = "MoonveilDewdrop", Label = "Moonveil Dewdrop", Base = Vector3.new(-1150, 33, -350), Radius = 300, Count = 10 },
        { Region = "OceanOfStars", Prefix = "OS_Fragment", ItemId = "StarFragment", Label = "Celestial Star Fragment", Base = Vector3.new(200, 345, -1450), Radius = 260, Count = 10 },
        { Region = "MemoryArchive", Prefix = "MA_Page", ItemId = "IlluminatedLeaf", Label = "Illuminated Archive Page", Base = Vector3.new(-1100, 45, -1550), Radius = 110, Count = 10 },
        { Region = "StarfallCoast", Prefix = "SC_Shell", ItemId = "StarfallConch", Label = "Iridescent Star-Shell", Base = Vector3.new(1300, 17, 1050), Radius = 300, Count = 10 },
        { Region = "EverafterHighlands", Prefix = "EH_Crystal", ItemId = "AuroraRime", Label = "Aurora Rime Crystal", Base = Vector3.new(-1200, 99, 1050), Radius = 300, Count = 10 },
        { Region = "PlaceBeyondTheStars", Prefix = "PB_Memory", ItemId = "EternalMote", Label = "Mote of Eternity", Base = Vector3.new(0, 565, -2700), Radius = 180, Count = 8 },
    }

    for _, def in ipairs(regionDefs) do
        for i = 1, def.Count do
            local angle = (i - 1) * ((math.pi * 2) / def.Count) + 0.37
            local dist = def.Radius * (0.32 + 0.58 * ((i * 7) % 11) / 11)
            local pos = def.Base + Vector3.new(math.cos(angle) * dist, 1.8, math.sin(angle) * dist)
            local id = string.format("%s_%02d", def.Prefix, i)
            WorldData.Collectibles[id] = {
                Id = id,
                RegionId = def.Region,
                ItemId = def.ItemId,
                Label = string.format("%s #%d", def.Label, i),
                Position = pos,
                Stardust = 25,
            }
        end
    end
end

function WorldData.GetRegionAtPosition(pos: Vector3): string
    local bestId = "ForgottenGarden"
    local bestScore = math.huge
    for id, region in pairs(WorldData.Regions) do
        local d = (pos - region.Center).Magnitude
        if d <= region.Radius and d < bestScore then
            bestScore = d
            bestId = id
        end
    end
    return bestId
end

return WorldData
