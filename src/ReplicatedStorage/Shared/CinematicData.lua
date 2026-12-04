--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Multi-Shot Cinematic Timeline Registry (Chapters 1–10 + Room of Us Reveal)
]]

export type CinematicShot = {
    ShotType: "Establishing" | "Wide" | "CloseUp" | "Tracking" | "Dolly" | "OverShoulder" | "OrbitReveal",
    Duration: number,
    StartPos: Vector3,
    StartLookAt: Vector3,
    EndPos: Vector3,
    EndLookAt: Vector3,
    StartFOV: number,
    EndFOV: number,
    FocusDistance: number?,
    Speaker: string?,
    Subtitle: string,
    HatsukiAnim: string?,
    ClockTimeOverride: number?,
}

export type CinematicDefinition = {
    Id: string,
    Title: string,
    ChapterNumber: number?,
    MusicTrackId: string,
    Shots: { CinematicShot },
}

local CinematicData: { [string]: CinematicDefinition } = {
    Cine_Ch01_Awakening = {
        Id = "Cine_Ch01_Awakening",
        Title = "Chapter I · When the Stars Awaken",
        ChapterNumber = 1,
        MusicTrackId = "ForgottenGarden_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.6,
                StartPos = Vector3.new(0, 145, 220), StartLookAt = Vector3.new(0, 58, -120),
                EndPos = Vector3.new(0, 92, 130), EndLookAt = Vector3.new(0, 54, -120),
                StartFOV = 68, EndFOV = 58, FocusDistance = 180,
                Subtitle = "In a valley where starlight gathers on purple tulip petals, an ancient sakura tree stirs from slumber...",
            },
            {
                ShotType = "Dolly", Duration = 4.2,
                StartPos = Vector3.new(55, 38, 25), StartLookAt = Vector3.new(0, 42, -120),
                EndPos = Vector3.new(18, 33, -12), EndLookAt = Vector3.new(0, 32, -45),
                StartFOV = 58, EndFOV = 50, FocusDistance = 42,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_Wave",
                Subtitle = "Every blossom on the Tree of First Meeting knew the moment you arrived.",
            },
            {
                ShotType = "CloseUp", Duration = 4.0,
                StartPos = Vector3.new(4, 32.5, -36), StartLookAt = Vector3.new(0, 31.8, -45),
                EndPos = Vector3.new(-3, 32.3, -37), EndLookAt = Vector3.new(0, 31.8, -45),
                StartFOV = 44, EndFOV = 40, FocusDistance = 10,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookAtPlayer",
                Subtitle = "Welcome to Asteria—the world built for you.",
            },
        },
    },

    Cine_Ch02_RuinsReveal = {
        Id = "Cine_Ch02_RuinsReveal",
        Title = "Chapter II · A World Without a Map",
        ChapterNumber = 2,
        MusicTrackId = "ForgottenGarden_Theme",
        Shots = {
            {
                ShotType = "Wide", Duration = 4.2,
                StartPos = Vector3.new(-110, 68, -95), StartLookAt = Vector3.new(-190, 32, -180),
                EndPos = Vector3.new(-145, 46, -135), EndLookAt = Vector3.new(-190, 32, -180),
                StartFOV = 66, EndFOV = 54,
                Subtitle = "At the Ruins of First Dawn, fluted marble pillars await the alignment of three ancient stars...",
            },
            {
                ShotType = "Tracking", Duration = 4.0,
                StartPos = Vector3.new(190, 56, -145), StartLookAt = Vector3.new(260, 40, -210),
                EndPos = Vector3.new(225, 44, -175), EndLookAt = Vector3.new(260, 36, -210),
                StartFOV = 60, EndFOV = 52,
                Speaker = "Hatsuki",
                Subtitle = "Listen to Twinveil Falls—and watch how the eastern bridge gleams toward Lunaria!",
            },
        },
    },

    Cine_Ch03_LunariaArrival = {
        Id = "Cine_Ch03_LunariaArrival",
        Title = "Chapter III · The City That Never Sleeps",
        ChapterNumber = 3,
        MusicTrackId = "Lunaria_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.8,
                StartPos = Vector3.new(990, 88, -200), StartLookAt = Vector3.new(1180, 38, -200),
                EndPos = Vector3.new(1070, 52, -200), EndLookAt = Vector3.new(1160, 34, -200),
                StartFOV = 68, EndFOV = 56, ClockTimeOverride = 19.8,
                Subtitle = "Thousands of warm golden lanterns float above the canals and rooftops of Lunaria...",
            },
            {
                ShotType = "OrbitReveal", Duration = 4.2,
                StartPos = Vector3.new(1120, 38, -165), StartLookAt = Vector3.new(1150, 33, -200),
                EndPos = Vector3.new(1180, 38, -165), EndLookAt = Vector3.new(1150, 33, -200),
                StartFOV = 54, EndFOV = 48,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookAround",
                Subtitle = "Here in the City of Lanterns, every wish cast into the fountain rises to join the stars.",
            },
        },
    },

    Cine_Ch04_FiveFlowers = {
        Id = "Cine_Ch04_FiveFlowers",
        Title = "Chapter IV · Five Flowers, One Memory",
        ChapterNumber = 4,
        MusicTrackId = "ForgottenGarden_Theme",
        Shots = {
            {
                ShotType = "Dolly", Duration = 4.0,
                StartPos = Vector3.new(-195, 46, 185), StartLookAt = Vector3.new(-240, 34, 120),
                EndPos = Vector3.new(-215, 36, 160), EndLookAt = Vector3.new(-240, 33, 125),
                StartFOV = 60, EndFOV = 50,
                Subtitle = "Outside Starlight Cottage, rich garden soil awaits seeds gathered from across the realm...",
            },
            {
                ShotType = "CloseUp", Duration = 3.8,
                StartPos = Vector3.new(135, 29, 48), StartLookAt = Vector3.new(150, 27, 40),
                EndPos = Vector3.new(142, 28, 44), EndLookAt = Vector3.new(150, 27, 40),
                StartFOV = 46, EndFOV = 40,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_GiveObject",
                Subtitle = "Five blossoms tended with care—each petal holding a promise that never wilts.",
            },
        },
    },

    Cine_Ch05_Moonveil = {
        Id = "Cine_Ch05_Moonveil",
        Title = "Chapter V · The Forest That Remembers",
        ChapterNumber = 5,
        MusicTrackId = "MoonveilForest_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.6,
                StartPos = Vector3.new(-985, 68, -320), StartLookAt = Vector3.new(-1150, 48, -350),
                EndPos = Vector3.new(-1075, 44, -340), EndLookAt = Vector3.new(-1150, 44, -350),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 21.2,
                Subtitle = "Bioluminescent veins pulse up the towering trunks of Moonveil Forest...",
            },
            {
                ShotType = "Tracking", Duration = 4.0,
                StartPos = Vector3.new(-1220, 42, -405), StartLookAt = Vector3.new(-1260, 36, -440),
                EndPos = Vector3.new(-1240, 38, -420), EndLookAt = Vector3.new(-1260, 36, -440),
                StartFOV = 54, EndFOV = 46,
                Speaker = "Hatsuki",
                Subtitle = "When the four Sylvan Chime Pillars sing in harmony, the forest shares what it remembers.",
            },
        },
    },

    Cine_Ch06_Archive = {
        Id = "Cine_Ch06_Archive",
        Title = "Chapter VI · The Library of Unfinished Stories",
        ChapterNumber = 6,
        MusicTrackId = "MemoryArchive_Theme",
        Shots = {
            {
                ShotType = "Wide", Duration = 4.5,
                StartPos = Vector3.new(-1100, 52, -1440), StartLookAt = Vector3.new(-1100, 62, -1600),
                EndPos = Vector3.new(-1100, 58, -1505), EndLookAt = Vector3.new(-1100, 64, -1645),
                StartFOV = 68, EndFOV = 56,
                Subtitle = "Soaring arches of mahogany and stained glass cradle thousands of illuminated chronicles...",
            },
            {
                ShotType = "Dolly", Duration = 4.0,
                StartPos = Vector3.new(-1085, 66, -1605), StartLookAt = Vector3.new(-1100, 64, -1648),
                EndPos = Vector3.new(-1095, 65, -1625), EndLookAt = Vector3.new(-1100, 64, -1648),
                StartFOV = 50, EndFOV = 42,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_Read",
                Subtitle = "Behind the grand sliding bookcase rests a chamber where our own constellation is recorded.",
            },
        },
    },

    Cine_Ch07_OceanOfStars = {
        Id = "Cine_Ch07_OceanOfStars",
        Title = "Chapter VII · Above the Clouds",
        ChapterNumber = 7,
        MusicTrackId = "OceanOfStars_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.8,
                StartPos = Vector3.new(200, 415, -1160), StartLookAt = Vector3.new(200, 355, -1450),
                EndPos = Vector3.new(200, 372, -1290), EndLookAt = Vector3.new(200, 360, -1450),
                StartFOV = 70, EndFOV = 56, ClockTimeOverride = 22.5,
                Subtitle = "High above the cloud sea, crystal bridges link nine floating islands in the Ocean of Stars...",
            },
            {
                ShotType = "OrbitReveal", Duration = 4.2,
                StartPos = Vector3.new(155, 368, -1405), StartLookAt = Vector3.new(200, 362, -1450),
                EndPos = Vector3.new(245, 368, -1405), EndLookAt = Vector3.new(200, 362, -1450),
                StartFOV = 54, EndFOV = 48,
                Speaker = "Hatsuki",
                Subtitle = "From the Grand Celestial Observatory, every star aligns toward our final destination.",
            },
        },
    },

    Cine_Ch08_TwinHorizons = {
        Id = "Cine_Ch08_TwinHorizons",
        Title = "Chapter VIII · The Places We Keep",
        ChapterNumber = 8,
        MusicTrackId = "StarfallCoast_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.4,
                StartPos = Vector3.new(1180, 74, 960), StartLookAt = Vector3.new(1420, 38, 1020),
                EndPos = Vector3.new(1240, 52, 1020), EndLookAt = Vector3.new(1460, 48, 920),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 17.9,
                Subtitle = "Golden sunset waves kiss the piers and lighthouse cliffs of Starfall Coast...",
            },
            {
                ShotType = "Wide", Duration = 4.4,
                StartPos = Vector3.new(-1090, 148, 960), StartLookAt = Vector3.new(-1320, 138, 1020),
                EndPos = Vector3.new(-1180, 132, 1010), EndLookAt = Vector3.new(-1360, 148, 940),
                StartFOV = 66, EndFOV = 54,
                Speaker = "Hatsuki",
                Subtitle = "...while across the world, northern lights dance above the snow-crowned Everafter Highlands.",
            },
        },
    },

    Cine_Ch09_AscentBeyond = {
        Id = "Cine_Ch09_AscentBeyond",
        Title = "Chapter IX · What Remains",
        ChapterNumber = 9,
        MusicTrackId = "PlaceBeyondStars_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 4.8,
                StartPos = Vector3.new(0, 625, -2460), StartLookAt = Vector3.new(0, 574, -2810),
                EndPos = Vector3.new(0, 586, -2580), EndLookAt = Vector3.new(0, 574, -2810),
                StartFOV = 70, EndFOV = 56, ClockTimeOverride = 23.4,
                Subtitle = "Beyond cloud and mountain rises the Pathway of Ten Memories, suspended in pure starlight...",
            },
            {
                ShotType = "OverShoulder", Duration = 4.2,
                StartPos = Vector3.new(8, 570, -2640), StartLookAt = Vector3.new(0, 574, -2810),
                EndPos = Vector3.new(-8, 572, -2710), EndLookAt = Vector3.new(0, 574, -2810),
                StartFOV = 52, EndFOV = 46,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookAtPlayer",
                Subtitle = "Every step we shared is carved in light along this causeway. Come—the Cathedral awaits.",
            },
        },
    },

    Cine_Ch10_GrandFinale = {
        Id = "Cine_Ch10_GrandFinale",
        Title = "Chapter X · The World I Built for You",
        ChapterNumber = 10,
        MusicTrackId = "Cinematic_Finale",
        Shots = {
            {
                ShotType = "OrbitReveal", Duration = 5.0,
                StartPos = Vector3.new(-68, 605, -2755), StartLookAt = Vector3.new(0, 582, -2810),
                EndPos = Vector3.new(68, 605, -2755), EndLookAt = Vector3.new(0, 582, -2810),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 23.6,
                Subtitle = "Above the Cathedral of Eternity, interlocking golden halos awaken across the cosmos...",
            },
            {
                ShotType = "Dolly", Duration = 4.6,
                StartPos = Vector3.new(0, 582, -2765), StartLookAt = Vector3.new(0, 578, -2825),
                EndPos = Vector3.new(0, 578, -2792), EndLookAt = Vector3.new(0, 577, -2845),
                StartFOV = 52, EndFOV = 44,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_Emotional",
                Subtitle = "Every valley of purple tulips, every lantern street, every starlit ocean... was built for you.",
            },
            {
                ShotType = "CloseUp", Duration = 4.8,
                StartPos = Vector3.new(12, 580, -2855), StartLookAt = Vector3.new(0, 578, -2890),
                EndPos = Vector3.new(0, 579, -2868), EndLookAt = Vector3.new(0, 578, -2892),
                StartFOV = 48, EndFOV = 40,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_GiveObject",
                Subtitle = "Step through the Sanctuary Threshold into The Room of Us—where February 25, 2024 shines forever.",
            },
        },
    },

    Cine_RoomOfUs_Reveal = {
        Id = "Cine_RoomOfUs_Reveal",
        Title = "The Room of Us · February 25, 2024",
        ChapterNumber = 10,
        MusicTrackId = "RoomOfUs_Anniversary_Theme",
        Shots = {
            {
                ShotType = "Wide", Duration = 4.6,
                StartPos = Vector3.new(0, 829, -3572), StartLookAt = Vector3.new(0, 826, -3622),
                EndPos = Vector3.new(0, 827, -3592), EndLookAt = Vector3.new(0, 825, -3622),
                StartFOV = 62, EndFOV = 50,
                Subtitle = "Beneath a ceiling of living constellations, purple tulips frame our quiet sanctuary...",
            },
            {
                ShotType = "CloseUp", Duration = 4.4,
                StartPos = Vector3.new(8, 826, -3614), StartLookAt = Vector3.new(0, 824.2, -3622),
                EndPos = Vector3.new(3, 825.4, -3617), EndLookAt = Vector3.new(0, 824.2, -3622),
                StartFOV = 44, EndFOV = 38,
                Speaker = "Hatsuki",
                Subtitle = "Resting on the mahogany desk beside our February 25, 2024 calendar... your letter awaits.",
            },
        },
    },
}

return CinematicData
