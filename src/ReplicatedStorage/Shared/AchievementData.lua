--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    28 Tracked Achievements & Milestones
]]

local AchievementData = {
    { Id = "Ach_FirstAwakening", Title = "When the Stars Awaken", Description = "Complete Chapter I and meet Hatsuki beneath the Tree of First Meeting.", Stardust = 100, Category = "Story" },
    { Id = "Ach_CityOfLanterns", Title = "Lanterns Over Lunaria", Description = "Unlock Lunaria, City of Lanterns and receive the Astral Wayfinder Compass.", Stardust = 120, Category = "Story" },
    { Id = "Ach_MoonveilHeart", Title = "Echoes of the Elder Banyan", Description = "Harmonize Moonveil Forest and awaken the Heart of Moonveil.", Stardust = 150, Category = "Story" },
    { Id = "Ach_ArchiveSecret", Title = "Behind the Sliding Chronicle", Description = "Open the Moving Bookshelf in The Memory Archive.", Stardust = 160, Category = "Story" },
    { Id = "Ach_AboveTheClouds", Title = "Navigator of the Star Sea", Description = "Align the Grand Celestial Observatory in the Ocean of Stars.", Stardust = 180, Category = "Story" },
    { Id = "Ach_TwinHorizons", Title = "Tide & Aurora", Description = "Claim both the Starlight Pearl and the Crest of Eternal Winter.", Stardust = 220, Category = "Story" },
    { Id = "Ach_WorldIBuiltForYou", Title = "The World I Built for You", Description = "Complete Chapter X at the Cathedral of Eternity and unlock Endless Exploration.", Stardust = 500, Category = "Story" },

    -- PERSONAL ANNIVERSARY & PROPOSAL ACHIEVEMENTS
    { Id = "Ach_Feb25_Room", Title = "February 25, 2024", Description = "Step inside The Room of Us—our hidden celestial sanctuary.", Stardust = 300, Category = "Anniversary" },
    { Id = "Ach_Feb25_Letter", Title = "Every Word Written in Starlight", Description = "Read the personalized 5-page Anniversary Letter from cover to final page.", Stardust = 300, Category = "Anniversary" },
    { Id = "Ach_Feb25_Compartment", Title = "The Secret Beneath the Desk", Description = "Unlock the hidden compartment (02 · 25 · 2024) and claim the Eternal Purple Tulip Keepsake.", Stardust = 400, Category = "Anniversary" },
    { Id = "Ach_PromiseGarden", Title = "Garden Beyond the Stars", Description = "Step onto the moonlit pathway of the secret Proposal Sanctuary.", Stardust = 350, Category = "Anniversary" },
    { Id = "Ach_PromiseBeyondStars", Title = "The Promise Beyond the Stars", Description = "Experience the Proposal beneath the giant cherry blossom tree and treasure the Amethyst Engagement Ring.", Stardust = 1000, Category = "Anniversary" },
    { Id = "Ach_ShareUmbrella", Title = "Warmth Beneath the Rain", Description = "Share Hatsuki's starlight umbrella during a gentle rainfall.", Stardust = 180, Category = "Bond" },
    { Id = "Ach_MemoryEchoes", Title = "Footsteps We Keep", Description = "Revisit 3 post-proposal interactive Memory Echoes across Asteria together.", Stardust = 320, Category = "Anniversary" },

    -- GAMEPLAY & ACTIVITIES
    { Id = "Ach_FirstBloom", Title = "First Purple Tulip", Description = "Plant and water your first bulb in the Starlight Cottage garden.", Stardust = 80, Category = "Activities" },
    { Id = "Ach_MasterBotanist", Title = "Garden of Starlight", Description = "Harvest 10 homegrown flowers outside Starlight Cottage.", Stardust = 200, Category = "Activities" },
    { Id = "Ach_FirstCatch", Title = "Ripples on Still Water", Description = "Catch your first fish in Asteria.", Stardust = 80, Category = "Activities" },
    { Id = "Ach_MasterAngler", Title = "Angler of Five Waters", Description = "Catch 12 fish across Asteria's lakes, rivers, piers, and sky pools.", Stardust = 240, Category = "Activities" },
    { Id = "Ach_MythicCatch", Title = "Sovereign of the Deep", Description = "Reel in any Mythic-rarity spirit fish.", Stardust = 300, Category = "Activities" },
    { Id = "Ach_FirstDish", Title = "Warmth from the Hearth", Description = "Cook your first recipe at a kitchen or café hearth.", Stardust = 80, Category = "Activities" },
    { Id = "Ach_MasterChef", Title = "Royal Patissier of Asteria", Description = "Prepare 8 culinary dishes.", Stardust = 220, Category = "Activities" },
    { Id = "Ach_AnniversaryBaker", Title = "Sweetest Celebration", Description = "Bake the Starlight Tulip Anniversary Cake.", Stardust = 250, Category = "Activities" },

    -- PHOTOGRAPHY, HOME, MOUNT, & BOND
    { Id = "Ach_FirstPhoto", Title = "Framed in Twilight", Description = "Capture your first in-game photo composition [P].", Stardust = 80, Category = "Exploration" },
    { Id = "Ach_GalleryCurator", Title = "Memories on the Wall", Description = "Capture 8 scenic photo compositions for your Photo Wall.", Stardust = 220, Category = "Exploration" },
    { Id = "Ach_HomeSweetHome", Title = "Starlight Interior Designer", Description = "Unlock and place 3 custom upgrades or lighting moods in Starlight Cottage.", Stardust = 180, Category = "Exploration" },
    { Id = "Ach_AstralRider", Title = "Rider of the Lumina Stag", Description = "Summon and ride your Astral Lumina Stag mount [V].", Stardust = 120, Category = "Exploration" },
    { Id = "Ach_HandInHand", Title = "Never Walking Alone", Description = "Share a synchronized moment (hold hands, hug, or stargaze) with Hatsuki.", Stardust = 150, Category = "Bond" },
    { Id = "Ach_Inseparable", Title = "Heartbeats in Harmony", Description = "Experience 6 synchronized moments with Hatsuki across Asteria.", Stardust = 280, Category = "Bond" },

    { Id = "Ach_SevenWaters", Title = "Across Seven Waters", Description = "Catch a fish in every fishing region, including the Promise Garden.", Stardust = 300, Category = "Exploration" },
    { Id = "Ach_ConstellationAtlas", Title = "An Atlas of Eight Skies", Description = "Record all eight regional constellations.", Stardust = 250, Category = "Exploration" },
    { Id = "Ach_RegionalStories", Title = "Keeper of Small Stories", Description = "Discover all eight regional stories.", Stardust = 300, Category = "Exploration" },

    -- EXPLORATION & COLLECTIBLES
    { Id = "Ach_PuzzleMaster", Title = "Architect of Constellations", Description = "Solve all 6 regional environmental puzzles.", Stardust = 350, Category = "Exploration" },
    { Id = "Ach_Collector20", Title = "Seeker of Starlight", Description = "Discover 20 world collectibles across the eight regions.", Stardust = 200, Category = "Exploration" },
    { Id = "Ach_Collector50", Title = "Chronicler of Asteria", Description = "Discover 50 world collectibles across the eight regions.", Stardust = 400, Category = "Exploration" },
    { Id = "Ach_Loremaster", Title = "Reader of Unfinished Stories", Description = "Read all 6 illuminated lore volumes.", Stardust = 240, Category = "Exploration" },
}

return AchievementData
