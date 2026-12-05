--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Complete 9-Scene Proposal Choreography, Voice Narration Timeline,
    Respectful Dual-Choice Configuration, & Post-Proposal Memory Echoes
]]

local ProposalData = {}

ProposalData.OfficialTitle = "THE PROMISE BEYOND THE STARS"
ProposalData.AnniversaryDateText = "FEBRUARY 25, 2024"

-- Coordinates inside the Secret Proposal Sanctuary ("PromiseBeyondStars" at (0, 440, -2920))
ProposalData.SanctuaryAnchor = Vector3.new(0, 440, -2920)
ProposalData.LetterTablePosition = Vector3.new(0, 441.5, -2896)
ProposalData.CherryTreePosition = Vector3.new(0, 443.0, -2952)
ProposalData.FlowerRingCenter = Vector3.new(0, 440.6, -2920)
ProposalData.GazeboPosition = Vector3.new(-32, 440.6, -2922)
ProposalData.MirrorLakePosition = Vector3.new(34, 439.8, -2922)
ProposalData.FinalTreeBenchPosition = Vector3.new(0, 443.6, -2938)

-- Voice Narration Clips & Synchronized Subtitle Sub-Cues
-- Real AI-generated male voice files are saved in `assets/audio/voice/`:
--   1. Voice_LetterClosingLine.mp3       (8.67s)
--   2. Voice_ProposalMonologue.mp3       (27.64s)
--   3. Voice_WillYouMarryMe.mp3          (1.31s)
--   4. Voice_ProposalResponse_Yes.mp3    (8.59s)
--   5. Voice_ProposalResponse_HoldMe.mp3 (10.34s)
--   6. Voice_ProposalCompleteSequence.wav (34.54s, 44.1kHz PCM master)
-- Paste uploaded `rbxassetid://...` IDs into `PublishedAssetId` after importing via Roblox Studio Asset Manager.
-- Never invent fake asset IDs!
ProposalData.VoiceLines = {
    LetterClosing = {
        Id = "LetterClosing",
        SourceFile = "assets/audio/voice/Voice_LetterClosingLine.mp3",
        LocalStudioFallback = "rbxasset://sounds/asteria_voice/Voice_LetterClosingLine.mp3",
        PublishedAssetId = "",
        Duration = 8.7,
        Subtitles = {
            { Start = 0.0, End = 5.4, Text = "\"If I could build a thousand worlds, I would still make every single one lead me back to you.\"" },
            { Start = 5.5, End = 8.7, Text = "There's one more thing I want to ask you..." },
        },
    },

    ProposalMonologue = {
        Id = "ProposalMonologue",
        SourceFile = "assets/audio/voice/Voice_ProposalMonologue.mp3",
        LocalStudioFallback = "rbxasset://sounds/asteria_voice/Voice_ProposalMonologue.mp3",
        PublishedAssetId = "",
        Duration = 27.7,
        Subtitles = {
            {
                Start = 0.0,
                End = 5.2,
                Text = "I know that no world could ever be perfect, and neither are we.",
            },
            {
                Start = 5.3,
                End = 12.6,
                Text = "But if there's one thing I would always choose, in every lifetime and every universe, it would be you.",
            },
            {
                Start = 12.7,
                End = 20.1,
                Text = "I want to keep making memories with you, growing with you, and choosing you through every season of our lives.",
            },
            {
                Start = 20.2,
                End = 27.7,
                Text = "And if the stars could grant me just one more wish, it would be to spend all the tomorrows I have with you.",
            },
        },
    },

    ProposalQuestion = {
        Id = "ProposalQuestion",
        SourceFile = "assets/audio/voice/Voice_WillYouMarryMe.mp3",
        LocalStudioFallback = "rbxasset://sounds/asteria_voice/Voice_WillYouMarryMe.mp3",
        PublishedAssetId = "",
        Duration = 2.6,
        GoldenDisplayBanner = "WILL YOU MARRY ME?",
        Subtitles = {
            { Start = 0.0, End = 2.6, Text = "Will you marry me?" },
        },
    },

    ResponseYes = {
        Id = "ResponseYes",
        SourceFile = "assets/audio/voice/Voice_ProposalResponse_Yes.mp3",
        LocalStudioFallback = "rbxasset://sounds/asteria_voice/Voice_ProposalResponse_Yes.mp3",
        PublishedAssetId = "",
        Duration = 8.6,
        Subtitles = {
            { Start = 0.0, End = 4.4, Text = "In every world, in every lifetime, I would still find you." },
            { Start = 4.5, End = 8.6, Text = "Thank you for being my favorite part of every universe." },
        },
    },

    ResponseHoldMe = {
        Id = "ResponseHoldMe",
        SourceFile = "assets/audio/voice/Voice_ProposalResponse_HoldMe.mp3",
        LocalStudioFallback = "rbxasset://sounds/asteria_voice/Voice_ProposalResponse_HoldMe.mp3",
        PublishedAssetId = "",
        Duration = 10.4,
        Subtitles = {
            { Start = 0.0, End = 5.6, Text = "Take all the time you need. I'm right here with you, now and in every season." },
            { Start = 5.7, End = 10.4, Text = "Thank you for being my favorite part of every universe." },
        },
    },
}

-- Respectful Dual-Choice Options (Scene 7)
ProposalData.Choices = {
    {
        Id = "YesAlways",
        Label = "✦  Yes, always.",
        VoiceLineId = "ResponseYes",
    },
    {
        Id = "HoldMe",
        Label = "♡  Hold me for a moment.",
        VoiceLineId = "ResponseHoldMe",
    },
}

-- Epilogue Title Cards (Scenes 8 & 9)
ProposalData.EndingCards = {
    PrimaryPromise = "IN EVERY WORLD, IN EVERY LIFETIME, I WOULD STILL FIND YOU.",
    ContinuationLine = "OUR STORY DOESN'T END HERE.",
    FinalGratitude = "Thank you for being my favorite part of every universe.",
    FinalDate = "FEBRUARY 25, 2024",
}

-- 8 Post-Proposal Interactive Memory Echoes unlocked across the 8 Regions!
ProposalData.PostProposalMemories = {
    {
        Id = "MemoryEcho_Garden",
        RegionId = "ForgottenGarden",
        Title = "Memory Echo · Beneath the First Blossoms",
        Position = Vector3.new(10, 30.2, -102),
        HatsukiLine = "Standing under the Tree of First Meeting with this ring between us feels like coming full circle. Every petal here was waiting for your 'yes'.",
    },
    {
        Id = "MemoryEcho_Lunaria",
        RegionId = "Lunaria",
        Title = "Memory Echo · Lanterns for Two",
        Position = Vector3.new(898, 50.0, -48),
        HatsukiLine = "Look down at the lanterns across Lunaria—people make thousands of wishes in that fountain, and mine already came true.",
    },
    {
        Id = "MemoryEcho_Moonveil",
        RegionId = "MoonveilForest",
        Title = "Memory Echo · What the Forest Keeps",
        Position = Vector3.new(-984, 25.0, -482),
        HatsukiLine = "Even when the rain falls through Moonveil's canopy, sharing one umbrella with you makes the whole forest feel warm.",
    },
    {
        Id = "MemoryEcho_Ocean",
        RegionId = "OceanOfStars",
        Title = "Memory Echo · Charting Our Tomorrow",
        Position = Vector3.new(120, 239.2, -1432),
        HatsukiLine = "Vael charts constellations that lasted ages—and now our own promise shines right beside them.",
    },
    {
        Id = "MemoryEcho_Archive",
        RegionId = "MemoryArchive",
        Title = "Memory Echo · Our Unfinished Chapters",
        Position = Vector3.new(-920, 69.0, -1618),
        HatsukiLine = "The best part about the Library of Unfinished Stories is knowing we get to write all the pages ahead together.",
    },
    {
        Id = "MemoryEcho_Starfall",
        RegionId = "StarfallCoast",
        Title = "Memory Echo · Golden Horizon",
        Position = Vector3.new(1305, 57.0, 938),
        HatsukiLine = "Every sunset over Starfall Coast just means another tomorrow I get to wake up and choose you.",
    },
    {
        Id = "MemoryEcho_Highlands",
        RegionId = "EverafterHighlands",
        Title = "Memory Echo · Warmth in the Snow",
        Position = Vector3.new(-1120, 155.0, 745),
        HatsukiLine = "Even at the highest snowy peak of Everafter, holding your hand keeps the winter away.",
    },
    {
        Id = "MemoryEcho_PromiseGarden",
        RegionId = "PromiseBeyondStars",
        Title = "Memory Echo · Where I Asked You",
        Position = Vector3.new(0, 441.0, -2920),
        HatsukiLine = "Whenever you want to read the letter again or relive our promise under these blossoms, this garden is ours forever.",
    },
}

return ProposalData
