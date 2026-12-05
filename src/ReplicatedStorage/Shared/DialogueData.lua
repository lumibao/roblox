--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Character Dialogue Library (Hatsuki Across All 10 Chapters + Post-Game + 14 Regional NPCs + Lore Books)
]]

local DialogueData = {}

DialogueData.HatsukiByChapter = {
    [1] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Happy",
        Animation = "Hatsuki_Wave",
        Lines = {
            "You're finally awake! Look above us—the blossoms on the Tree of First Meeting only glow like this when the person Asteria was made for steps onto the grass.",
            "My name is Hatsuki. I've been keeping watch over these purple tulips and the lantern roads beyond the valley, waiting to walk every mile of this world with you.",
            "Try gathering a few Starlight Purple Tulips nearby and take a peek at Starlight Cottage on the western hill. Whenever you're ready, come tell me what you think!",
        },
        Choices = {
            { Label = "It's breathtaking, Hatsuki. Let's explore!", NextExpression = "Excited", Reply = "Right?! And this valley is only the very first page. Wait until you see the lanterns of Lunaria!" },
            { Label = "Walk beside me?", NextExpression = "Embarrassed", BondAction = "WalkTogether", Reply = "Always. Just stay close—I know every secret stepping-stone in the garden." },
        },
    },
    [2] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Thinking",
        Animation = "Hatsuki_Gesture",
        Lines = {
            "See the mist veiling the eastern arch? Long ago, the Constellation Sundial at the Ruins of First Dawn guided travelers across Asteria.",
            "Look at the three star carvings on the marble arch: first the Dawn Star (1), then the Tulip Star (2), and finally the Crown Star (3). Plus, there's a hidden crystal cave right behind Twinveil Falls!",
        },
        Choices = {
            { Label = "Let's solve the Sundial together!", NextExpression = "Happy", Reply = "Lead the way! Once the beam aligns, the bridge to Lunaria will shine bright." },
            { Label = "Hold my hand while we walk?", NextExpression = "Embarrassed", BondAction = "HoldHands", Reply = "Gladly... the breeze off the waterfall is cooler near the ruins anyway." },
        },
    },
    [3] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Excited",
        Animation = "Hatsuki_LookAround",
        Lines = {
            "Welcome to Lunaria, the City That Never Sleeps! Every paper lantern overhead carries a wish made under twilight.",
            "Master Cartographer Orin is waiting by the Wishing Fountain, Mooncrumb Café smells like warm Starberry tarts, and from the rooftop sky-bridge we have the best view of the fireworks!",
        },
        Choices = {
            { Label = "Let's watch the fireworks from the rooftops!", NextExpression = "Excited", BondAction = "WatchFireworks", Reply = "Look up—gold, violet, and aurora pink! I hoped we'd stand right here together." },
            { Label = "Let's visit Mooncrumb Café first.", NextExpression = "Happy", Reply = "Ooh, save me a slice of Starlight Berry Tart!" },
        },
    },
    [4] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Happy",
        Animation = "Hatsuki_GiveObject",
        Lines = {
            "Florist Lyra told me about the Five Flowers of Asteria: Dawnbloom for beginnings, Purple Tulip for devotion, Moonveil Lily for remembrance, Aurora Rose for warmth, and Starbloom for eternity.",
            "Try planting a bulb in the garden outside your cottage, and capture a photo with [P] so we can hang it on the Photo Wall!",
        },
        Choices = {
            { Label = "Pose for a photograph with me!", NextExpression = "Happy", BondAction = "TakePhoto", Reply = "Ready! Make sure the purple tulips are in the frame too!" },
            { Label = "Onward to Moonveil Forest!", NextExpression = "Excited", Reply = "The giant glowing trees to the west are calling our names." },
        },
    },
    [5] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Surprised",
        Animation = "Hatsuki_LookAround",
        Lines = {
            "Listen closely... Moonveil Forest doesn't keep records in ink—it keeps memories inside harmonic echoes.",
            "Caelan mentioned the four Sylvan Chime Pillars near the ruins sing in the sequence inscribed on the Elder Moon-Banyan: Second, Fourth, First, then Third (2 -> 4 -> 1 -> 3).",
        },
        Choices = {
            { Label = "That melody feels strangely familiar.", NextExpression = "Emotional", Reply = "Because every note in this forest was tuned to lead us closer to the heart of Asteria." },
            { Label = "Let's try fishing at the Mirror Pool too!", NextExpression = "Happy", Reply = "Shh—step softly on the moss! Moonscale Koi love calm water." },
        },
    },
    [6] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Thinking",
        Animation = "Hatsuki_Read",
        Lines = {
            "The Memory Archive... four stories of gilded bookshelves, floating manuscripts, and stained glass!",
            "Archivist Seraphina guards the upper gallery where three Chronicle Index Pedestals control a giant sliding bookcase. And behind it... I think there's a cipher tied to a very special date.",
        },
        Choices = {
            { Label = "February 25, 2024?", NextExpression = "Emotional", Reply = "Your eyes lit up the moment you said it. Remember those numbers: 02 · 25 · 2024." },
            { Label = "Let's search the upper gallery!", NextExpression = "Happy", Reply = "Right behind you! Mind the floating pages on the spiral stairs." },
        },
    },
    [7] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Excited",
        Animation = "Hatsuki_Wave",
        Lines = {
            "Look down past the crystal railings—we're standing above a sea of clouds in the Ocean of Stars!",
            "If we activate all three Starlight Prism Relays around the Grand Observatory, the armillary sphere will illuminate both Starfall Coast and Everafter Highlands.",
        },
        Choices = {
            { Label = "Look at the stars with me for a moment.", NextExpression = "Emotional", BondAction = "LookAtSky", Reply = "Up here, it feels like we could reach out and trace our own constellation." },
            { Label = "Let's align the Observatory!", NextExpression = "Happy", Reply = "Astronomer Vesper has the dome wide open for us!" },
        },
    },
    [8] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Happy",
        Animation = "Hatsuki_LookAtPlayer",
        Lines = {
            "Warm golden waves on Starfall Coast, and shimmering northern lights over the snows of Everafter Highlands...",
            "Once we unseal the Tide Runes (1 -> 3 -> 2) in the sea cave, watch the sunset from the cliff gazebo, and light the four Aurora Braziers at the Highland summit temple, the final skyway will awaken!",
        },
        Choices = {
            { Label = "Watch the coastal sunset with me?", NextExpression = "Emotional", BondAction = "WatchSunset", Reply = "Golden light on the water and starlight overhead... I never want to forget this view." },
            { Label = "Give me a warm hug before the snowy climb!", NextExpression = "Embarrassed", BondAction = "Hug", Reply = "Okay, now we're definitely warm enough for Everafter's snow!" },
        },
    },
    [9] = {
        Speaker = "Hatsuki",
        Title = "Starlight Companion",
        Expression = "Emotional",
        Animation = "Hatsuki_LookAtPlayer",
        Lines = {
            "We made it... The Place Beyond the Stars. Look at the ten glowing steles lining this starlight causeway—each one holds a chapter of how far you've traveled.",
            "Take my hand whenever you're ready, and let's walk up to the Cathedral of Eternity together.",
        },
        Choices = {
            { Label = "Hold my hand, Hatsuki.", NextExpression = "Emotional", BondAction = "HoldHands", Reply = "Every step from the Tree of First Meeting led right here." },
        },
    },
    [10] = {
        Speaker = "Hatsuki",
        Title = "Guardian of Asteria",
        Expression = "Emotional",
        Animation = "Hatsuki_GiveObject",
        Lines = {
            "Do you see how the entire sky of Asteria turns around this altar? None of these valleys, lantern bridges, or starlit oceans happened by chance.",
            "Every corner of Asteria was built for you—as a living keepsake of love, wonder, and February 25, 2024.",
            "Look just beyond the altar: the Sanctuary Threshold to The Room of Us is open now. Inside, on the mahogany desk beside the purple tulips, a letter is waiting for you.",
        },
        Choices = {
            { Label = "Witness the Finale & open The Room of Us", NextExpression = "Emotional", TriggerFinale = true, Reply = "May the stars of Asteria shine for you—today and always." },
            { Label = "Read the letter together?", NextExpression = "Happy", BondAction = "ReadLetterTogether", Reply = "I'll be right here beside you whenever you turn the pages." },
        },
    },
    [11] = { -- Post-Game Endless Exploration dialogue (Pre-Proposal)
        Speaker = "Hatsuki",
        Title = "Eternal Companion",
        Expression = "Happy",
        Animation = "Hatsuki_Wave",
        Lines = {
            "The skies of Asteria are completely open to us now! Meteor showers, rare mythic fish, Starbloom harvests, and new horizon expeditions await across every region.",
            "Whenever you want quiet starlight, step inside The Room of Us and read all five pages of the letter waiting on the mahogany desk... there's one more garden beyond the stars I want to show you.",
        },
        Choices = {
            { Label = "Let's walk side-by-side!", NextExpression = "Happy", BondAction = "WalkTogether", Reply = "Anywhere you want to go—ocean, mountain, or stars!" },
            { Label = "Share your umbrella with me.", NextExpression = "Embarrassed", BondAction = "ShareUmbrella", Reply = "Come closer—there's plenty of room under the starlight canopy for both of us." },
            { Label = "Share a warm hug!", NextExpression = "Embarrassed", BondAction = "Hug", Reply = "My favorite adventure partner in every universe." },
        },
    },
    [12] = { -- Post-Proposal Eternal Promise dialogue
        Speaker = "Hatsuki",
        Title = "Promised Companion · 02·25·2024",
        Expression = "Emotional",
        Animation = "Hatsuki_TalkGesture",
        Lines = {
            "Every time I look at the purple amethyst glow in The Room of Us, my heart still skips a beat like it did beneath that cherry blossom tree.",
            "As we travel back through the eight regions together now, look for the glowing Memory Echoes at our favorite spots—and remember you can replay our promise anytime from your Memory Journal.",
        },
        Choices = {
            { Label = "Hold my hand, always.", NextExpression = "Emotional", BondAction = "HoldHands", Reply = "In every world, in every lifetime—I've got your hand." },
            { Label = "Share an umbrella together.", NextExpression = "Happy", BondAction = "ShareUmbrella", Reply = "Even the rain in Asteria feels warmer when you're right beside me." },
            { Label = "Embrace beneath the stars.", NextExpression = "Emotional", BondAction = "Hug", Reply = "Our story doesn't end here. It's only just beginning." },
        },
    },
}

-- 14 NAMED REGIONAL NPCS
DialogueData.NPCs = {
    NPC_Orin = {
        Name = "Master Orin",
        Role = "Royal Cartographer of Lunaria",
        RegionId = "Lunaria",
        Expression = "Happy",
        Lines = {
            "Ah, a traveler arriving from the Forgotten Garden! Look at Lunaria's Grand Wishing Fountain—each ripple mirrors a constellation.",
            "Take my Astral Wayfinder Compass. With it, you can open your World Map [M] and fast-travel between any region beacon you've awakened!",
        },
    },
    NPC_Colette = {
        Name = "Chef Colette",
        Role = "Patissier · Mooncrumb Bakery & Café",
        RegionId = "Lunaria",
        Expression = "Excited",
        Lines = {
            "Bonjour, starlight traveler! Step right up to our copper hearth whenever you gather Wild Honey, Pastry Flour, or Nebula Starberries.",
            "Warm dishes grant real blessings—faster sprinting, gentler stamina recovery, and sharper luck when fishing!",
        },
    },
    NPC_Lyra = {
        Name = "Florist Lyra",
        Role = "Keeper of Astral Botanicals",
        RegionId = "Lunaria",
        Expression = "Happy",
        Lines = {
            "Purple tulips are rare outside the Forgotten Garden, yet wherever you walk they seem to lean toward the light!",
            "Water your planted bulbs outside Starlight Cottage to double their bloom speed, then weave bouquets or bake celebratory cakes.",
        },
    },
    NPC_TailorMina = {
        Name = "Madame Mina",
        Role = "Starweaver Tailor Boutique",
        RegionId = "Lunaria",
        Expression = "Happy",
        Lines = {
            "Every protagonist deserves attire worthy of constellations! Open the Appearance Studio from the menu or mirror anytime to tailor your hair, cloak palette, eyes, and tulip hairpin.",
        },
    },
    NPC_Ren = {
        Name = "Conductor Ren",
        Role = "Astral Express Stationmaster",
        RegionId = "Lunaria",
        Expression = "Surprised",
        Lines = {
            "The Astral Express glides on rails of condensed starlight! Once the upper prisms awaken, even the floating islands of the Ocean of Stars become reachable.",
        },
    },
    NPC_Aoi = {
        Name = "Lanternsmith Aoi",
        Role = "Master of Festival Fireworks",
        RegionId = "Lunaria",
        Expression = "Excited",
        Lines = {
            "Climb the wooden stairs to the Rooftop Sky-Bridge! When you and Hatsuki stand together under the night sky, I'll launch our grandest aurora shells!",
        },
    },
    NPC_Caelan = {
        Name = "Keeper Caelan",
        Role = "Warden of Moonveil Forest",
        RegionId = "MoonveilForest",
        Expression = "Thinking",
        Lines = {
            "Welcome beneath the Elder Moon-Banyan. Touch the bark gently—those cyan veins carry centuries of rain and lullabies.",
            "Remember the Sylvan Chime Pillar order carved in moss: Pillar II, Pillar IV, Pillar I, then Pillar III.",
        },
    },
    NPC_Nia = {
        Name = "Herbalist Nia",
        Role = "Sporelight Angler & Gatherer",
        RegionId = "MoonveilForest",
        Expression = "Happy",
        Lines = {
            "Cast a line into the Sporelight Mirror Pool! Release the reel right inside the golden sweet-spot bar to land elusive Moonscale Spirit Koi.",
        },
    },
    NPC_Seraphina = {
        Name = "Archivist Seraphina",
        Role = "Curator of The Memory Archive",
        RegionId = "MemoryArchive",
        Expression = "Thinking",
        Lines = {
            "Hush now—listen to the rustle of floating vellum. Every volume in this cathedral holds a story someone refused to let fade.",
            "On the second-floor balcony, three Chronicle Index Pedestals unlock the Sliding Bookcase. Inside waits a cipher sealed by eight digits of devotion...",
        },
    },
    NPC_Theo = {
        Name = "Scribe Theo",
        Role = "Keeper of Illuminated Folios",
        RegionId = "MemoryArchive",
        Expression = "Happy",
        Lines = {
            "Examine the open podium tomes around the atrium! Each one records how the eight regions of Asteria were shaped around a single promise.",
        },
    },
    NPC_Vesper = {
        Name = "Astronomer Vesper",
        Role = "Director of the Celestial Observatory",
        RegionId = "OceanOfStars",
        Expression = "Excited",
        Lines = {
            "Magnificent view from 350 studs above the valley, isn't it? Activate the three Starlight Prism Relays outside the dome so our brass armillary aligns with the zenith!",
        },
    },
    NPC_Celeste = {
        Name = "Sky-Weaver Celeste",
        Role = "Guardian of the Crystal Bridges",
        RegionId = "OceanOfStars",
        Expression = "Happy",
        Lines = {
            "Up on Hidden Crescent Isle, celestial waterfalls pour straight into the clouds—and Zodiac Coelacanths swim among fallen stars!",
        },
    },
    NPC_Maris = {
        Name = "Captain Maris",
        Role = "Keeper of Starfall Lighthouse",
        RegionId = "StarfallCoast",
        Expression = "Happy",
        Lines = {
            "Ahoy from Tidewhisper Pier! Our lighthouse twin-beams guide star-ships past the sunken galleon reef.",
            "Inside the luminous sea cave, strike Tide Seal I, Tide Seal III, and Tide Seal II to reveal the Starlight Pearl—then catch the sunset from the cliff pavilion!",
        },
    },
    NPC_Kaito = {
        Name = "Fisher Kaito",
        Role = "Tidewhisper Dockmaster",
        RegionId = "StarfallCoast",
        Expression = "Excited",
        Lines = {
            "If you grill a fresh Starfall Sea Bream with coastal sea salt at our dockside hearth, even the legendary Comet-Crest Marlin might bite your hook!",
        },
    },
    NPC_Freya = {
        Name = "Elder Freya",
        Role = "Guardian of Snowhearth & Eternal Winter",
        RegionId = "EverafterHighlands",
        Expression = "Happy",
        Lines = {
            "Warm your hands by our chalet fires, travelers! Climb the stone trail past Mirrorice Lake and ignite all four Dawn Braziers at the summit temple to awaken the Frost Crest.",
        },
    },
    NPC_Pip = {
        Name = "Gardener Pip",
        Role = "Starlight Cottage Botanist",
        RegionId = "ForgottenGarden",
        Expression = "Happy",
        Lines = {
            "Welcome home to Starlight Cottage! The eight stone-bordered soil beds beside your porch are rich with starlight dew.",
            "Plant any flower bulb, water it once to double its growth speed, and step inside to customize your furniture or bake at the hearth!",
        },
    },
}
DialogueData.NPCs["NPC_Conductor Ren"] = nil

-- INTERACTIVE LORE BOOKS IN THE MEMORY ARCHIVE & WORLD
DialogueData.LoreBooks = {
    Book_01 = {
        Title = "Tome I · Genesis of the Forgotten Garden",
        Body = "Before the stars took their places, an architect dreamed of a valley carpeted in purple tulips, centered around a single colossal sakura tree where two paths would forever meet.",
    },
    Book_02 = {
        Title = "Tome II · Why Lunaria Never Sleeps",
        Body = "Each lantern strung across Lunaria's canals burns with a gentle vow: that even on the darkest evening, warm light and sweet pastries will guide you safely home.",
    },
    Book_03 = {
        Title = "Tome III · Harmonics of Moonveil",
        Body = "Trees in Moonveil Forest grow rings of bioluminescent crystal instead of ordinary wood, preserving laughter, footsteps, and melodies (II · IV · I · III) across seasons.",
    },
    Book_04 = {
        Title = "Tome IV · Tides & Summits",
        Body = "Starfall Coast holds the warmth of golden twilights (I · III · II), while Everafter Highlands keeps the quietclarity of northern lights—two halves of an unbreakable horizon.",
    },
    Book_05 = {
        Title = "Tome V · The Constellation of February",
        Body = "In the highest register of the Archive, one date gleams brighter than gold leaf: the twenty-fifth night of the second month, two thousand twenty-four (02 · 25 · 2024).",
    },
    Book_06 = {
        Title = "Tome VI · Companion of Starlight",
        Body = "Hatsuki was woven from twilight ribbons and steadfast kindness, entrusted with guiding the hero of Asteria to the threshold beyond the stars.",
    },
}

return DialogueData
