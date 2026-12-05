--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Item, Collectible, Dish, Fish, Flora, Relic, & Keepsake Catalog
]]

export type ItemDefinition = {
    Id: string,
    Name: string,
    Category: "Flower" | "Seed" | "Fish" | "Ingredient" | "Dish" | "Relic" | "Decor" | "Keepsake",
    Rarity: "Common" | "Uncommon" | "Rare" | "Epic" | "Mythic" | "Eternal",
    Description: string,
    Usable: boolean?,
    BuffType: string?,
    BuffValue: number?,
    BuffDuration: number?,
    Value: number,
}

local ItemData: { [string]: ItemDefinition } = {
    -- COLLECTIBLES & FLORA
    PurpleTulipPetal = { Id = "PurpleTulipPetal", Name = "Starlight Purple Tulip", Category = "Flower", Rarity = "Rare", Description = "A velvet violet tulip kissed with silver starlight—the signature bloom of Asteria.", Value = 35 },
    SakuraDawnbloom = { Id = "SakuraDawnbloom", Name = "Sakura Dawnbloom", Category = "Flower", Rarity = "Common", Description = "Delicate pink blossom fallen from the Tree of First Meeting.", Value = 20 },
    MoonveilLily = { Id = "MoonveilLily", Name = "Moonveil Biolume Lily", Category = "Flower", Rarity = "Rare", Description = "A cyan-glowing forest lily that hums softly when held near water.", Value = 45 },
    NebulaOrchid = { Id = "NebulaOrchid", Name = "Nebula Sky-Orchid", Category = "Flower", Rarity = "Epic", Description = "Grows only along the floating crystal ledges of the Ocean of Stars.", Value = 65 },
    AuroraRose = { Id = "AuroraRose", Name = "Aurora Twilight Rose", Category = "Flower", Rarity = "Epic", Description = "Shifting pink-and-gold petals cultivated in Lunaria's rooftop planters.", Value = 60 },
    FrostbellBloom = { Id = "FrostbellBloom", Name = "Everafter Frostbell", Category = "Flower", Rarity = "Rare", Description = "A chime-shaped snow blossom resilient against highland blizzards.", Value = 50 },
    SuncoastHibiscus = { Id = "SuncoastHibiscus", Name = "Starfall Sunset Hibiscus", Category = "Flower", Rarity = "Uncommon", Description = "Warm coral-amber petals bathed in coastal twilight.", Value = 35 },
    EternalStarbloom = { Id = "EternalStarbloom", Name = "Eternal Starbloom", Category = "Flower", Rarity = "Mythic", Description = "A five-petaled golden constellation flower said to bloom once in a lifetime.", Value = 150 },

    -- SEEDS FOR GARDENING
    Seed_PurpleTulip = { Id = "Seed_PurpleTulip", Name = "Purple Tulip Bulb", Category = "Seed", Rarity = "Uncommon", Description = "Plant in your Starlight Cottage garden to grow radiant Purple Tulips.", Value = 15 },
    Seed_SakuraDawn = { Id = "Seed_SakuraDawn", Name = "Dawnbloom Seed", Category = "Seed", Rarity = "Common", Description = "Sprouts fragrant pastel sakura blossoms.", Value = 10 },
    Seed_MoonveilLily = { Id = "Seed_MoonveilLily", Name = "Moonveil Spore-Bulb", Category = "Seed", Rarity = "Rare", Description = "Grows luminous Moonveil Lilies that glow at dusk.", Value = 25 },
    Seed_NebulaOrchid = { Id = "Seed_NebulaOrchid", Name = "Nebula Orchid Seed", Category = "Seed", Rarity = "Epic", Description = "Produces levitating violet-gold orchids.", Value = 40 },
    Seed_AuroraRose = { Id = "Seed_AuroraRose", Name = "Aurora Rose Cutting", Category = "Seed", Rarity = "Rare", Description = "Blooms into romantic pink-and-stardust roses.", Value = 35 },
    Seed_Frostbell = { Id = "Seed_Frostbell", Name = "Frostbell Seed", Category = "Seed", Rarity = "Rare", Description = "Chilled highland seed yielding crystalline white-blue bells.", Value = 30 },
    Seed_Hibiscus = { Id = "Seed_Hibiscus", Name = "Starfall Hibiscus Seed", Category = "Seed", Rarity = "Uncommon", Description = "Warm coastal flower seed.", Value = 20 },
    Seed_EternalStarbloom = { Id = "Seed_EternalStarbloom", Name = "Celestial Starbloom Seed", Category = "Seed", Rarity = "Mythic", Description = "Rare astral seed blessed beyond the stars.", Value = 90 },

    -- WORLD REGIONAL COLLECTIBLES
    LanternSpark = { Id = "LanternSpark", Name = "Lunaria Lantern Spark", Category = "Relic", Rarity = "Uncommon", Description = "Warm amber wisp gathered from Lunaria's sky-lanterns.", Value = 30 },
    MoonveilDewdrop = { Id = "MoonveilDewdrop", Name = "Moonveil Dewdrop", Category = "Ingredient", Rarity = "Uncommon", Description = "Pure luminescent nectar condensed on giant forest leaves.", Value = 30 },
    StarFragment = { Id = "StarFragment", Name = "Celestial Star Fragment", Category = "Relic", Rarity = "Rare", Description = "Crystallized stardust fallen onto the floating islands.", Value = 50 },
    IlluminatedLeaf = { Id = "IlluminatedLeaf", Name = "Illuminated Archive Page", Category = "Relic", Rarity = "Rare", Description = "Gilded vellum leaf inscribed with forgotten verse.", Value = 45 },
    StarfallConch = { Id = "StarfallConch", Name = "Iridescent Star-Shell", Category = "Relic", Rarity = "Uncommon", Description = "Hold it close to hear the distant tide of Starfall Coast.", Value = 35 },
    AuroraRime = { Id = "AuroraRime", Name = "Aurora Rime Crystal", Category = "Relic", Rarity = "Rare", Description = "Never-melting prism of highland ice shimmering with green-violet light.", Value = 45 },
    EternalMote = { Id = "EternalMote", Name = "Mote of Eternity", Category = "Relic", Rarity = "Mythic", Description = "A timeless spark drifting along the Pathway of Ten Memories.", Value = 100 },

    -- INGREDIENTS
    WildHoney = { Id = "WildHoney", Name = "Forgotten Valley Honey", Category = "Ingredient", Rarity = "Common", Description = "Golden blossom honey harvested near the sakura groves.", Value = 15 },
    AstralWheat = { Id = "AstralWheat", Name = "Lunaria Pastry Flour", Category = "Ingredient", Rarity = "Common", Description = "Finely milled grain from Mooncrumb Bakery.", Value = 12 },
    LuminousMushroom = { Id = "LuminousMushroom", Name = "Mooncap Truffle", Category = "Ingredient", Rarity = "Uncommon", Description = "Savory glowing mushroom from Moonveil Forest.", Value = 24 },
    Starberry = { Id = "Starberry", Name = "Nebula Starberry", Category = "Ingredient", Rarity = "Uncommon", Description = "Sweet violet berry bursting with sparkling juice.", Value = 18 },
    HighlandCocoa = { Id = "HighlandCocoa", Name = "Snowhearth Spiced Cocoa", Category = "Ingredient", Rarity = "Uncommon", Description = "Rich roasted cocoa blend prized in Everafter Highlands.", Value = 22 },
    SeaSaltCrystal = { Id = "SeaSaltCrystal", Name = "Starfall Sea Salt", Category = "Ingredient", Rarity = "Common", Description = "Flaky pink-gold mineral salt evaporated on coastal cliffs.", Value = 14 },

    -- 20 FISH SPECIES ACROSS 5 BIOMES
    Fish_PetalMinnow = { Id = "Fish_PetalMinnow", Name = "Sakura Petal Minnow", Category = "Fish", Rarity = "Common", Description = "Tiny rosy-finned darter from the River of Whispers.", Value = 22 },
    Fish_VioletCarp = { Id = "Fish_VioletCarp", Name = "Tulip-Scale Koi", Category = "Fish", Rarity = "Uncommon", Description = "Graceful lavender koi sporting petal-shaped markings.", Value = 42 },
    Fish_GrottoEel = { Id = "Fish_GrottoEel", Name = "Waterfall Ribbon Eel", Category = "Fish", Rarity = "Rare", Description = "Silvery ribbon fish hiding behind Twinveil Falls.", Value = 78 },
    Fish_GardenLeviathan = { Id = "Fish_GardenLeviathan", Name = "First-Dawn Dragonet", Category = "Fish", Rarity = "Mythic", Description = "Iridescent whiskered spirit fish of the Forgotten Garden.", Value = 210 },

    Fish_SporeTetra = { Id = "Fish_SporeTetra", Name = "Glowspore Tetra", Category = "Fish", Rarity = "Common", Description = "Translucent forest fish carrying a soft cyan lantern.", Value = 26 },
    Fish_MoonscaleKoi = { Id = "Fish_MoonscaleKoi", Name = "Moonscale Spirit Koi", Category = "Fish", Rarity = "Rare", Description = "Reflects the forest canopy like polished silver.", Value = 85 },
    Fish_BanyanCatfish = { Id = "Fish_BanyanCatfish", Name = "Rootweaver Catfish", Category = "Fish", Rarity = "Uncommon", Description = "Dwells peacefully beneath the Elder Moon-Banyan's roots.", Value = 48 },
    Fish_SylvanRay = { Id = "Fish_SylvanRay", Name = "Mistveil Glider Ray", Category = "Fish", Rarity = "Epic", Description = "Sweeps silently through Moonveil's emerald pools.", Value = 145 },

    Fish_CloudGuppy = { Id = "Fish_CloudGuppy", Name = "Cumulus Guppy", Category = "Fish", Rarity = "Common", Description = "Swims effortlessly up floating waterfalls.", Value = 32 },
    Fish_PrismAngelfish = { Id = "Fish_PrismAngelfish", Name = "Prismatic Angelfish", Category = "Fish", Rarity = "Rare", Description = "Refracts starlight into tiny rainbows.", Value = 95 },
    Fish_NebulaJelly = { Id = "Fish_NebulaJelly", Name = "Astral Bell-Medusa", Category = "Fish", Rarity = "Epic", Description = "Bioluminescent sky-jelly pulsing in harmonic rhythm.", Value = 155 },
    Fish_ConstellationCoelacanth = { Id = "Fish_ConstellationCoelacanth", Name = "Zodiac Coelacanth", Category = "Fish", Rarity = "Mythic", Description = "Ancient celestial guardian speckled with living constellations.", Value = 280 },

    Fish_SunBream = { Id = "Fish_SunBream", Name = "Starfall Sea Bream", Category = "Fish", Rarity = "Common", Description = "Prized coastal catch for seaside hearth grilling.", Value = 28 },
    Fish_CoralSeahorse = { Id = "Fish_CoralSeahorse", Name = "Aurora Crown Seahorse", Category = "Fish", Rarity = "Uncommon", Description = "Curled peacefully around luminous sea-cave fans.", Value = 54 },
    Fish_GalleonSnapper = { Id = "Fish_GalleonSnapper", Name = "Sunken Gold Snapper", Category = "Fish", Rarity = "Rare", Description = "Patrols the timber ribs of the Star-Galleon wreck.", Value = 92 },
    Fish_StarlightMarlin = { Id = "Fish_StarlightMarlin", Name = "Comet-Crest Marlin", Category = "Fish", Rarity = "Mythic", Description = "Leaps across the sunset horizon trailing golden spray.", Value = 260 },

    Fish_FrostSmelt = { Id = "Fish_FrostSmelt", Name = "Snowhearth Silver Smelt", Category = "Fish", Rarity = "Common", Description = "Crisp cold-water fish from Mirrorfrost Lake.", Value = 30 },
    Fish_GlacierChar = { Id = "Fish_GlacierChar", Name = "Mirrorfrost Arctic Char", Category = "Fish", Rarity = "Rare", Description = "Deep sapphire scales warmed by highland geothermal vents.", Value = 96 },
    Fish_CrystalNautilus = { Id = "Fish_CrystalNautilus", Name = "Rime-Spiral Nautilus", Category = "Fish", Rarity = "Epic", Description = "Ancient shelled swimmer from beneath the glacial shelf.", Value = 165 },
    Fish_AuroraSturgeon = { Id = "Fish_AuroraSturgeon", Name = "Everafter Aurora Sovereign", Category = "Fish", Rarity = "Mythic", Description = "Legendary highland fish whose dorsal fins shimmer like northern lights.", Value = 290 },

    -- COOKED DISHES (WITH REAL GAMEPLAY BUFFS)
    Dish_SakuraHoneyTea = {
        Id = "Dish_SakuraHoneyTea", Name = "Sakura Blossom Honey Tea", Category = "Dish", Rarity = "Common",
        Description = "Fragrant floral tea that restores stamina and warms the spirit. (+25% Stamina Regen for 5m)",
        Usable = true, BuffType = "StaminaRegen", BuffValue = 1.25, BuffDuration = 300, Value = 55,
    },
    Dish_LunariaStarTart = {
        Id = "Dish_LunariaStarTart", Name = "Lunaria Starlight Berry Tart", Category = "Dish", Rarity = "Uncommon",
        Description = "Flaky Mooncrumb pastry topped with glazed Starberries. (+15% Walk & Sprint Speed for 5m)",
        Usable = true, BuffType = "SpeedBoost", BuffValue = 1.15, BuffDuration = 300, Value = 80,
    },
    Dish_MoonveilRisotto = {
        Id = "Dish_MoonveilRisotto", Name = "Mooncap Truffle Risotto", Category = "Dish", Rarity = "Rare",
        Description = "Velvety forest risotto infused with Moonveil Dewdrops. (+30% Garden Growth Rate for 6m)",
        Usable = true, BuffType = "GardenBoost", BuffValue = 1.30, BuffDuration = 360, Value = 110,
    },
    Dish_GrilledSeaBream = {
        Id = "Dish_GrilledSeaBream", Name = "Salt-Crusted Starfall Sea Bream", Category = "Dish", Rarity = "Rare",
        Description = "Seaside delicacy sizzled over driftwood embers. (+35% Rare Fish Luck for 6m)",
        Usable = true, BuffType = "FishingLuck", BuffValue = 1.35, BuffDuration = 360, Value = 120,
    },
    Dish_EverafterCocoa = {
        Id = "Dish_EverafterCocoa", Name = "Snowhearth Spiced Hot Cocoa", Category = "Dish", Rarity = "Uncommon",
        Description = "Topped with whipped cloud-cream and cinnamon. (+35% Stamina Regen for 6m)",
        Usable = true, BuffType = "StaminaRegen", BuffValue = 1.35, BuffDuration = 360, Value = 85,
    },
    Dish_NebulaParfait = {
        Id = "Dish_NebulaParfait", Name = "Ocean-of-Stars Layered Parfait", Category = "Dish", Rarity = "Epic",
        Description = "Sparkling violet-and-gold parfait popular on Lunaria's rooftops. (+22% Speed Boost for 8m)",
        Usable = true, BuffType = "SpeedBoost", BuffValue = 1.22, BuffDuration = 480, Value = 160,
    },
    Dish_MoonscaleStew = {
        Id = "Dish_MoonscaleStew", Name = "Luminous Koi Lantern Broth", Category = "Dish", Rarity = "Epic",
        Description = "Delicate clear soup that sharpens focus at every fishing pier. (+50% Rare Fish Luck for 8m)",
        Usable = true, BuffType = "FishingLuck", BuffValue = 1.50, BuffDuration = 480, Value = 175,
    },
    Dish_AnniversaryTulipCake = {
        Id = "Dish_AnniversaryTulipCake", Name = "Starlight Tulip Anniversary Cake", Category = "Dish", Rarity = "Eternal",
        Description = "Two-tier lavender-and-gold sponge cake decorated with crystallized purple tulips. Grants All Blessings for 10m!",
        Usable = true, BuffType = "AllBlessing", BuffValue = 1.30, BuffDuration = 600, Value = 350,
    },

    -- STORY RELICS & KEYS
    MemoryShard_Garden = { Id = "MemoryShard_Garden", Name = "First-Dawn Constellation Shard", Category = "Relic", Rarity = "Epic", Description = "Awakened at the Ruins of First Dawn; unlocks the eastern lantern bridge to Lunaria.", Value = 0 },
    LunariaCompass = { Id = "LunariaCompass", Name = "Astral Wayfinder Compass", Category = "Relic", Rarity = "Epic", Description = "Gifted by Master Cartographer Orin in Lunaria; charts the world map and Fast Travel.", Value = 0 },
    BouquetOfFiveMemories = { Id = "BouquetOfFiveMemories", Name = "Bouquet of Five Memories", Category = "Keepsake", Rarity = "Eternal", Description = "Five symbolic blossoms woven together with Hatsuki.", Value = 0 },
    HeartOfMoonveil = { Id = "HeartOfMoonveil", Name = "Heart of Moonveil", Category = "Relic", Rarity = "Epic", Description = "Resonant emerald-cyan crystal awakened by the Sylvan Chime Pillars.", Value = 0 },
    UnfinishedManuscript = { Id = "UnfinishedManuscript", Name = "The Unfinished Chronicle", Category = "Relic", Rarity = "Epic", Description = "Recovered from behind the Memory Archive's sliding bookcase.", Value = 0 },
    AstralPrismCore = { Id = "AstralPrismCore", Name = "Celestial Observatory Prism", Category = "Relic", Rarity = "Epic", Description = "Focuses starlight bridges toward the upper cosmos.", Value = 0 },
    StarlightPearl = { Id = "StarlightPearl", Name = "Tide-Sealed Starlight Pearl", Category = "Relic", Rarity = "Epic", Description = "Luminous ocean pearl holding the memory of coastal sunsets.", Value = 0 },
    EverafterFrostCrest = { Id = "EverafterFrostCrest", Name = "Crest of Eternal Winter", Category = "Relic", Rarity = "Epic", Description = "Forged in aurora fire atop Everafter Highlands.", Value = 0 },
    CrownOfAsteria = { Id = "CrownOfAsteria", Name = "Heart-Crystal of Asteria", Category = "Keepsake", Rarity = "Eternal", Description = "Symbol of completing the main story of Asteria together with Hatsuki.", Value = 0 },
    KeyToTheRoomOfUs = { Id = "KeyToTheRoomOfUs", Name = "Constellation Key (02·25·2024)", Category = "Keepsake", Rarity = "Eternal", Description = "Opens the private portal and secret desk latch in The Room of Us.", Value = 0 },
    EternalTulipRing = { Id = "EternalTulipRing", Name = "Eternal Purple Tulip Keepsake", Category = "Keepsake", Rarity = "Eternal", Description = "Discovered inside the hidden compartment beneath the writing desk in The Room of Us—engraved with 02 · 25 · 2024.", Value = 0 },
    PromiseBeyondStarsRing = {
        Id = "PromiseBeyondStarsRing",
        Name = "Promise Beyond the Stars — Amethyst Engagement Ring",
        Category = "Keepsake",
        Rarity = "Eternal",
        Description = "A handcrafted 18k starlight-gold halo engagement ring crowned with a radiant purple amethyst centerpiece and diamond sidestones. Offered beneath the blossoms of The Promise Beyond the Stars and treasured forever in The Room of Us (February 25, 2024).",
        Value = 0,
    },
}

return ItemData
