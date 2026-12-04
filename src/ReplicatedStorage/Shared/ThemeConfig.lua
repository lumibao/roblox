--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Unified Premium Anime Fantasy UI Design Language
]]

local ThemeConfig = {
    GameTitle = "ASTERIA",
    GameSubtitle = "THE WORLD I BUILT FOR YOU",
    Version = "1.0.0 — Ultimate Complete Edition",

    Colors = {
        DeepSpaceNavy = Color3.fromRGB(11, 14, 30),      -- #0B0E1E Primary backdrop
        MidnightIndigo = Color3.fromRGB(22, 27, 58),     -- #161B3A Elevated panel surface
        TwilightPurple = Color3.fromRGB(45, 31, 78),     -- #2D1F4E Card & header fill
        NebulaViolet = Color3.fromRGB(108, 74, 182),     -- #6C4AB6 Primary interactive accent
        AuroraPink = Color3.fromRGB(244, 114, 182),      -- #F472B6 Romantic & highlight accent
        StardustGold = Color3.fromRGB(251, 191, 36),     -- #FBBF24 Legendary, title & anniversary gold
        CelestialCyan = Color3.fromRGB(103, 232, 249),   -- #67E8F9 Mana/stamina & astral glow
        EmeraldBloom = Color3.fromRGB(74, 222, 128),     -- #4ADE80 Success / quest complete
        CrimsonWarning = Color3.fromRGB(248, 113, 113),  -- #F87171 Alert / cancel
        StarlightWhite = Color3.fromRGB(248, 250, 252),  -- #F8FAFC Primary readable text
        MistSilver = Color3.fromRGB(194, 203, 224),      -- #C2CBE0 Secondary body text
        MutedSlate = Color3.fromRGB(124, 136, 168),      -- #7C88A8 Subtle captions
        ParchmentCream = Color3.fromRGB(250, 243, 228),  -- #FAF3E4 Anniversary letter folio
        ParchmentInk = Color3.fromRGB(38, 28, 56),       -- #261C38 Letter ink
    },

    Fonts = {
        Title = Enum.Font.GothamBold,
        SerifTitle = Enum.Font.Bodoni,
        Heading = Enum.Font.GothamSemibold,
        Body = Enum.Font.Gotham,
        Medium = Enum.Font.GothamMedium,
        Italic = Enum.Font.SourceSansItalic,
        Mono = Enum.Font.Code,
    },

    Dimensions = {
        CornerRadiusSmall = UDim.new(0, 8),
        CornerRadiusMedium = UDim.new(0, 14),
        CornerRadiusLarge = UDim.new(0, 20),
        CornerRadiusPill = UDim.new(1, 0),
        ButtonHeight = 44,
        CompactButtonHeight = 36,
        StrokeThickness = 1.5,
        PanelPadding = 18,
    },

    Timing = {
        Fast = 0.16,
        Standard = 0.28,
        Smooth = 0.45,
        Cinematic = 0.85,
    },

    CustomizationOptions = {
        HairStyles = {
            { Id = "StarlightLong", Label = "Starlight Long Waves" },
            { Id = "SakuraTwin", Label = "Sakura Ribbon Twin-Tails" },
            { Id = "LunarBob", Label = "Lunar Silk Bob" },
            { Id = "CelestialBraid", Label = "Celestial Crown Braid" },
        },
        HairColors = {
            { Id = "MidnightSilk", Label = "Midnight Silk", Color = Color3.fromRGB(28, 26, 46) },
            { Id = "ChestnutWarm", Label = "Warm Chestnut", Color = Color3.fromRGB(98, 62, 48) },
            { Id = "SakuraBlossom", Label = "Sakura Blossom", Color = Color3.fromRGB(242, 162, 198) },
            { Id = "SilverMoon", Label = "Silver Moonbeam", Color = Color3.fromRGB(222, 228, 245) },
            { Id = "TwilightViolet", Label = "Twilight Violet", Color = Color3.fromRGB(132, 94, 194) },
            { Id = "HoneyGold", Label = "Stardust Honey", Color = Color3.fromRGB(224, 178, 98) },
        },
        OutfitPalettes = {
            {
                Id = "AstralTraveler",
                Label = "Astral Traveler Cloak",
                Primary = Color3.fromRGB(36, 42, 88),
                Secondary = Color3.fromRGB(122, 88, 196),
                Trim = Color3.fromRGB(251, 191, 36),
            },
            {
                Id = "TulipWaltz",
                Label = "Purple Tulip Dress",
                Primary = Color3.fromRGB(92, 54, 148),
                Secondary = Color3.fromRGB(232, 152, 214),
                Trim = Color3.fromRGB(248, 250, 252),
            },
            {
                Id = "LunariaEvening",
                Label = "Lunaria Lantern Coat",
                Primary = Color3.fromRGB(24, 28, 54),
                Secondary = Color3.fromRGB(244, 114, 182),
                Trim = Color3.fromRGB(251, 191, 36),
            },
            {
                Id = "MoonveilSage",
                Label = "Moonveil Sylvan Cape",
                Primary = Color3.fromRGB(32, 68, 82),
                Secondary = Color3.fromRGB(103, 232, 249),
                Trim = Color3.fromRGB(214, 238, 255),
            },
            {
                Id = "StarfallBreeze",
                Label = "Starfall Mariner Attire",
                Primary = Color3.fromRGB(238, 244, 255),
                Secondary = Color3.fromRGB(68, 112, 188),
                Trim = Color3.fromRGB(251, 191, 36),
            },
        },
        EyeColors = {
            { Id = "Amethyst", Label = "Amethyst Star", Color = Color3.fromRGB(168, 85, 247) },
            { Id = "AmberGold", Label = "Stardust Amber", Color = Color3.fromRGB(245, 158, 11) },
            { Id = "Sapphire", Label = "Deep Sapphire", Color = Color3.fromRGB(59, 130, 246) },
            { Id = "RoseQuartz", Label = "Aurora Rose", Color = Color3.fromRGB(244, 114, 182) },
            { Id = "Hazel", Label = "Warm Hazel", Color = Color3.fromRGB(146, 98, 62) },
        },
        Accessories = {
            { Id = "PurpleTulipPin", Label = "Purple Tulip Hairpin" },
            { Id = "StarlightHalo", Label = "Starlight Circlet" },
            { Id = "LunarRibbon", Label = "Aurora Silk Ribbon" },
            { Id = "None", Label = "No Hair Accessory" },
        },
        SkinTones = {
            { Id = "Porcelain", Label = "Porcelain", Color = Color3.fromRGB(255, 228, 212) },
            { Id = "WarmIvory", Label = "Warm Ivory", Color = Color3.fromRGB(245, 211, 188) },
            { Id = "HoneySand", Label = "Golden Honey", Color = Color3.fromRGB(224, 178, 146) },
            { Id = "SunlitBronze", Label = "Sunlit Bronze", Color = Color3.fromRGB(190, 138, 104) },
            { Id = "RichUmber", Label = "Rich Umber", Color = Color3.fromRGB(132, 88, 64) },
        },
    },
}

return ThemeConfig
