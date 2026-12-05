--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Complete Multi-Shot Cinematic Timeline Registry (Chapters 1–10 + Room of Us + Promise Garden Reveal)
    All camera coordinates are aligned to the canonical `.rbxlx` world layout.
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
                StartPos = Vector3.new(0, 75, 90), StartLookAt = Vector3.new(0, 29.5, -120),
                EndPos = Vector3.new(0, 50, 30), EndLookAt = Vector3.new(0, 29.5, -120),
                StartFOV = 68, EndFOV = 58, FocusDistance = 180,
                Subtitle = "In a valley where starlight gathers on purple tulip petals, an ancient sakura tree stirs from slumber...",
            },
            {
                ShotType = "Dolly", Duration = 4.2,
                StartPos = Vector3.new(30, 30, -60), StartLookAt = Vector3.new(0, 29.5, -120),
                EndPos = Vector3.new(10, 26, -85), EndLookAt = Vector3.new(0, 29.5, -120),
                StartFOV = 58, EndFOV = 50, FocusDistance = 42,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_Wave",
                Subtitle = "Every blossom on the Tree of First Meeting knew the moment you arrived.",
            },
            {
                ShotType = "CloseUp", Duration = 4.0,
                StartPos = Vector3.new(4, 31, -100), StartLookAt = Vector3.new(0, 30, -110),
                EndPos = Vector3.new(-3, 30.5, -102), EndLookAt = Vector3.new(0, 30, -110),
                StartFOV = 44, EndFOV = 40, FocusDistance = 10,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_TalkGesture",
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
                StartPos = Vector3.new(40, 55, 130), StartLookAt = Vector3.new(120, 20, 48),
                EndPos = Vector3.new(80, 38, 100), EndLookAt = Vector3.new(120, 20, 48),
                StartFOV = 66, EndFOV = 54,
                Subtitle = "At the Ruins of First Dawn, fluted marble pillars await the alignment of three ancient stars...",
            },
            {
                ShotType = "Tracking", Duration = 4.0,
                StartPos = Vector3.new(150, 35, -80), StartLookAt = Vector3.new(195, 23.5, -172),
                EndPos = Vector3.new(175, 30, -130), EndLookAt = Vector3.new(195, 23.5, -172),
                StartFOV = 60, EndFOV = 52,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_PointHorizon",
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
                StartPos = Vector3.new(980, 90, 40), StartLookAt = Vector3.new(980, 26, -120),
                EndPos = Vector3.new(980, 55, -40), EndLookAt = Vector3.new(980, 26, -120),
                StartFOV = 68, EndFOV = 56, ClockTimeOverride = 19.8,
                Subtitle = "Thousands of warm golden lanterns float above the canals and rooftops of Lunaria...",
            },
            {
                ShotType = "OrbitReveal", Duration = 4.2,
                StartPos = Vector3.new(940, 32, -80), StartLookAt = Vector3.new(980, 26, -120),
                EndPos = Vector3.new(1020, 32, -80), EndLookAt = Vector3.new(980, 26, -120),
                StartFOV = 54, EndFOV = 48,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookStars",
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
                StartPos = Vector3.new(-135, 30, 70), StartLookAt = Vector3.new(-109, 19, 43),
                EndPos = Vector3.new(-120, 24, 58), EndLookAt = Vector3.new(-109, 19, 43),
                StartFOV = 60, EndFOV = 50,
                Subtitle = "Outside Starlight Cottage, rich garden soil awaits seeds gathered from across the realm...",
            },
            {
                ShotType = "CloseUp", Duration = 3.8,
                StartPos = Vector3.new(-104, 21, 52), StartLookAt = Vector3.new(-109, 19.5, 43),
                EndPos = Vector3.new(-107, 20.5, 49), EndLookAt = Vector3.new(-109, 19.5, 43),
                StartFOV = 46, EndFOV = 40,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_GiveLetter",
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
                StartPos = Vector3.new(-960, 70, -300), StartLookAt = Vector3.new(-960, 24, -420),
                EndPos = Vector3.new(-960, 45, -360), EndLookAt = Vector3.new(-960, 24, -420),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 21.2,
                Subtitle = "Bioluminescent veins pulse up the towering trunks of Moonveil Forest...",
            },
            {
                ShotType = "Tracking", Duration = 4.0,
                StartPos = Vector3.new(-920, 32, -380), StartLookAt = Vector3.new(-960, 28.2, -420),
                EndPos = Vector3.new(-940, 30, -400), EndLookAt = Vector3.new(-960, 28.2, -420),
                StartFOV = 54, EndFOV = 46,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookStars",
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
                StartPos = Vector3.new(-920, 95, -1420), StartLookAt = Vector3.new(-920, 68, -1598),
                EndPos = Vector3.new(-920, 80, -1480), EndLookAt = Vector3.new(-920, 68, -1598),
                StartFOV = 68, EndFOV = 56,
                Subtitle = "Soaring arches of mahogany and stained glass cradle thousands of illuminated chronicles...",
            },
            {
                ShotType = "Dolly", Duration = 4.0,
                StartPos = Vector3.new(-905, 72, -1560), StartLookAt = Vector3.new(-902, 70.2, -1592),
                EndPos = Vector3.new(-908, 71, -1578), EndLookAt = Vector3.new(-902, 70.2, -1592),
                StartFOV = 50, EndFOV = 42,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_IdleGentleSway",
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
                StartPos = Vector3.new(120, 290, -1120), StartLookAt = Vector3.new(120, 222, -1280),
                EndPos = Vector3.new(120, 255, -1200), EndLookAt = Vector3.new(120, 222, -1280),
                StartFOV = 70, EndFOV = 56, ClockTimeOverride = 22.5,
                Subtitle = "High above the cloud sea, crystal bridges link nine floating islands in the Ocean of Stars...",
            },
            {
                ShotType = "OrbitReveal", Duration = 4.2,
                StartPos = Vector3.new(85, 232, -1240), StartLookAt = Vector3.new(120, 222, -1280),
                EndPos = Vector3.new(155, 232, -1240), EndLookAt = Vector3.new(120, 222, -1280),
                StartFOV = 54, EndFOV = 48,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_PointHorizon",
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
                StartPos = Vector3.new(1180, 60, 860), StartLookAt = Vector3.new(1345, 56, 885),
                EndPos = Vector3.new(1220, 40, 920), EndLookAt = Vector3.new(1345, 56, 885),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 17.9,
                Subtitle = "Golden sunset waves kiss the piers and lighthouse cliffs of Starfall Coast...",
            },
            {
                ShotType = "Wide", Duration = 4.4,
                StartPos = Vector3.new(-1120, 180, 800), StartLookAt = Vector3.new(-1120, 156.3, 745),
                EndPos = Vector3.new(-1120, 165, 830), EndLookAt = Vector3.new(-1120, 156.3, 745),
                StartFOV = 66, EndFOV = 54,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookStars",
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
                StartPos = Vector3.new(0, 420, -2350), StartLookAt = Vector3.new(0, 361.8, -2645),
                EndPos = Vector3.new(0, 395, -2420), EndLookAt = Vector3.new(0, 361.8, -2645),
                StartFOV = 70, EndFOV = 56, ClockTimeOverride = 23.4,
                Subtitle = "Beyond cloud and mountain rises the Pathway of Ten Memories, suspended in pure starlight...",
            },
            {
                ShotType = "OverShoulder", Duration = 4.2,
                StartPos = Vector3.new(8, 368, -2560), StartLookAt = Vector3.new(0, 373, -2702),
                EndPos = Vector3.new(-8, 370, -2620), EndLookAt = Vector3.new(0, 373, -2702),
                StartFOV = 52, EndFOV = 46,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_TalkGesture",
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
                StartPos = Vector3.new(-50, 395, -2620), StartLookAt = Vector3.new(0, 373, -2702),
                EndPos = Vector3.new(50, 395, -2620), EndLookAt = Vector3.new(0, 373, -2702),
                StartFOV = 66, EndFOV = 54, ClockTimeOverride = 23.6,
                Subtitle = "Above the Cathedral of Eternity, interlocking golden halos awaken across the cosmos...",
            },
            {
                ShotType = "Dolly", Duration = 4.6,
                StartPos = Vector3.new(0, 375, -2640), StartLookAt = Vector3.new(0, 373, -2702),
                EndPos = Vector3.new(0, 374, -2670), EndLookAt = Vector3.new(0, 373, -2702),
                StartFOV = 52, EndFOV = 44,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_SurpriseHeart",
                Subtitle = "Every valley of purple tulips, every lantern street, every starlit ocean... was built for you.",
            },
            {
                ShotType = "CloseUp", Duration = 4.8,
                StartPos = Vector3.new(10, 376, -2680), StartLookAt = Vector3.new(0, 373, -2702),
                EndPos = Vector3.new(0, 375, -2690), EndLookAt = Vector3.new(0, 373, -2702),
                StartFOV = 48, EndFOV = 40,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_GiveLetter",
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
                StartPos = Vector3.new(0, 545, -3160), StartLookAt = Vector3.new(0, 520, -3214),
                EndPos = Vector3.new(0, 535, -3180), EndLookAt = Vector3.new(0, 520, -3214),
                StartFOV = 62, EndFOV = 50,
                Subtitle = "Beneath a ceiling of living constellations, purple tulips frame our quiet sanctuary...",
            },
            {
                ShotType = "CloseUp", Duration = 4.4,
                StartPos = Vector3.new(8, 526, -3202), StartLookAt = Vector3.new(0, 523.8, -3214),
                EndPos = Vector3.new(3, 525, -3206), EndLookAt = Vector3.new(0, 523.8, -3214),
                StartFOV = 44, EndFOV = 38,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_IdleGentleSway",
                Subtitle = "Resting on the mahogany desk beside our February 25, 2024 calendar... your letter awaits.",
            },
        },
    },

    Cine_PromiseGarden_Reveal = {
        Id = "Cine_PromiseGarden_Reveal",
        Title = "The Promise Beyond the Stars · The Garden of Vows",
        ChapterNumber = 10,
        MusicTrackId = "PromiseGarden_Theme",
        Shots = {
            {
                ShotType = "Establishing", Duration = 5.0,
                StartPos = Vector3.new(0, 480, -2840), StartLookAt = Vector3.new(0, 440, -2920),
                EndPos = Vector3.new(0, 465, -2880), EndLookAt = Vector3.new(0, 440, -2920),
                StartFOV = 68, EndFOV = 56, FocusDistance = 120, ClockTimeOverride = 21.5,
                Subtitle = "Beyond the final threshold, a garden of eternal twilight blooms—where every petal remembers a promise...",
            },
            {
                ShotType = "Dolly", Duration = 4.6,
                StartPos = Vector3.new(25, 448, -2890), StartLookAt = Vector3.new(0, 440, -2920),
                EndPos = Vector3.new(10, 445, -2905), EndLookAt = Vector3.new(0, 440, -2920),
                StartFOV = 56, EndFOV = 48, FocusDistance = 40,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_LookStars",
                Subtitle = "This is the place I dreamed of building for you since the very first star we wished upon.",
            },
            {
                ShotType = "CloseUp", Duration = 4.4,
                StartPos = Vector3.new(5, 443, -2910), StartLookAt = Vector3.new(0, 442, -2920),
                EndPos = Vector3.new(-3, 442.5, -2912), EndLookAt = Vector3.new(0, 442, -2920),
                StartFOV = 46, EndFOV = 40, FocusDistance = 12,
                Speaker = "Hatsuki", HatsukiAnim = "Hatsuki_TalkGesture",
                Subtitle = "There's one more thing I want to ask you...",
            },
        },
    },
}

return CinematicData
