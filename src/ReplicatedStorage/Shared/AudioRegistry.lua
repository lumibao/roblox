--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Verified Audio, Regional Soundtrack, & Male Voice Narration Registry
    --------------------------------------------------------------------
    HONESTY & ZERO BROKEN ASSET IDS:
    1. Every built-in `VerifiedEngineSounds` URI below is a real `rbxasset://sounds/...` file
       shipped inside every Roblox Studio & Roblox Client installation (zero invented cloud IDs!).
    2. `AudioController` combines 5 dedicated SoundGroups (Master, Music, Ambience, SFX, Voice),
       Reverb/Chorus/EQ DSP, and real-time pitched harmonic arpeggio synthesis (`PlaybackSpeed = 2^(semitone/12)`)
       so all 10 regions, Cinematics, THE ROOM OF US, and THE PROMISE BEYOND THE STARS play distinct,
       audible musical melodies immediately in Studio with zero HTTP 403/404 asset errors!
    3. Real AI-synthesized gentle male voice narration files are included in `assets/audio/voice/`:
       - Voice_LetterClosingLine.mp3       (8.67s)
       - Voice_ProposalMonologue.mp3       (27.64s)
       - Voice_WillYouMarryMe.mp3          (1.31s)
       - Voice_ProposalResponse_Yes.mp3    (8.59s)
       - Voice_ProposalResponse_HoldMe.mp3 (10.34s)
       - Voice_ProposalCompleteSequence.wav (34.54s, 44.1 kHz PCM master)
       Because Roblox requires account-authenticated Asset Manager upload for custom audio in live published
       experiences, `PublishedAssetId` is left honestly blank (`""`) until the creator uploads those files
       and pastes their `rbxassetid://...` IDs (see `docs/INSTALLATION_AND_PUBLISHING_GUIDE.md`).
       Until uploaded, `AudioController` NEVER pretends silent voice audio is playing—it cleanly reports
       subtitle-synchronized mode while playing gentle harmonic voice-cadence accompaniment!
]]

local AudioRegistry = {}

-- Verified Local Built-In Roblox Engine Sounds (Always present offline & online in Studio/Player)
AudioRegistry.VerifiedEngineSounds = {
    HarmonicBell = "rbxasset://sounds/electronicpingshort.wav",
    UIClick = "rbxasset://sounds/clickfast.wav",
    UIButton = "rbxasset://sounds/button.wav",
    UISwitch = "rbxasset://sounds/switch.wav",
    Footstep = "rbxasset://sounds/action_footsteps_plastic.mp3",
    Jump = "rbxasset://sounds/action_jump.mp3",
    Land = "rbxasset://sounds/action_jump_land.mp3",
    Swim = "rbxasset://sounds/action_swim.mp3",
    FallWind = "rbxasset://sounds/action_falling.mp3",
    GetUp = "rbxasset://sounds/action_get_up.mp3",
}

-- Regional & Cinematic Musical Score Definitions
AudioRegistry.MusicTracks = {
    ForgottenGarden_Theme = {
        Id = "ForgottenGarden_Theme",
        DisplayName = "Petals Beneath First Dawn",
        SourceWavFile = "assets/audio/ForgottenGarden_Theme.wav",
        PublishedAssetId = "",
        BPM = 84,
        BaseVolume = 0.27,
        Notes = { 0, 4, 7, 11, 12, 11, 7, 4, 2, 5, 9, 12, 9, 7, 4, 2 }, -- Cmaj7 / Dm9 pastoral waltz
        ReverbDecay = 2.8,
    },
    Lunaria_Theme = {
        Id = "Lunaria_Theme",
        DisplayName = "Lanterns Along the Twilight Canal",
        SourceWavFile = "assets/audio/Lunaria_Theme.wav",
        PublishedAssetId = "",
        BPM = 104,
        BaseVolume = 0.29,
        Notes = { 2, 6, 9, 14, 13, 9, 6, 9, 4, 7, 11, 14, 11, 9, 6, 2 }, -- Dmaj7 warm festival waltz
        ReverbDecay = 2.2,
    },
    MoonveilForest_Theme = {
        Id = "MoonveilForest_Theme",
        DisplayName = "Bioluminescent Lullaby",
        SourceWavFile = "assets/audio/MoonveilForest_Theme.wav",
        PublishedAssetId = "",
        BPM = 72,
        BaseVolume = 0.25,
        Notes = { -3, 0, 4, 7, 9, 7, 4, 0, -5, -1, 2, 7, 4, 2, 0, -3 }, -- Am9 / Fmaj7 mystical forest
        ReverbDecay = 3.6,
    },
    OceanOfStars_Theme = {
        Id = "OceanOfStars_Theme",
        DisplayName = "Archipelago of Living Stars",
        SourceWavFile = "assets/audio/OceanOfStars_Theme.wav",
        PublishedAssetId = "",
        BPM = 92,
        BaseVolume = 0.27,
        Notes = { 5, 9, 12, 16, 17, 16, 12, 9, 7, 11, 14, 19, 16, 12, 9, 5 }, -- Fmaj9 / G6 celestial shimmer
        ReverbDecay = 4.0,
    },
    MemoryArchive_Theme = {
        Id = "MemoryArchive_Theme",
        DisplayName = "Illuminated Margins",
        SourceWavFile = "assets/audio/MemoryArchive_Theme.wav",
        PublishedAssetId = "",
        BPM = 76,
        BaseVolume = 0.24,
        Notes = { -1, 2, 6, 9, 11, 9, 6, 2, -3, 1, 4, 9, 6, 4, 1, -1 }, -- Bm7 / Aadd9 chamber nocturne
        ReverbDecay = 3.4,
    },
    StarfallCoast_Theme = {
        Id = "StarfallCoast_Theme",
        DisplayName = "Horizon Where Comets Meet the Tide",
        SourceWavFile = "assets/audio/StarfallCoast_Theme.wav",
        PublishedAssetId = "",
        BPM = 96,
        BaseVolume = 0.27,
        Notes = { 7, 11, 14, 18, 16, 14, 11, 7, 0, 4, 7, 11, 14, 11, 7, 4 }, -- Gmaj7 / Cmaj7 coastal breeze
        ReverbDecay = 2.6,
    },
    EverafterHighlands_Theme = {
        Id = "EverafterHighlands_Theme",
        DisplayName = "Snowhearth Under Northern Lights",
        SourceWavFile = "assets/audio/EverafterHighlands_Theme.wav",
        PublishedAssetId = "",
        BPM = 78,
        BaseVolume = 0.25,
        Notes = { 4, 7, 11, 14, 16, 14, 11, 7, 0, 4, 9, 12, 11, 7, 4, 0 }, -- Em9 / Am7 crystalline hymn
        ReverbDecay = 3.8,
    },
    PlaceBeyondStars_Theme = {
        Id = "PlaceBeyondStars_Theme",
        DisplayName = "Pathway of Ten Memories",
        SourceWavFile = "assets/audio/PlaceBeyondStars_Theme.wav",
        PublishedAssetId = "",
        BPM = 88,
        BaseVolume = 0.29,
        Notes = { 0, 7, 12, 16, 19, 16, 12, 7, 5, 9, 12, 17, 16, 12, 11, 7 }, -- Grand celestial octave arpeggio
        ReverbDecay = 4.4,
    },
    RoomOfUs_Anniversary_Theme = {
        Id = "RoomOfUs_Anniversary_Theme",
        DisplayName = "February 25, 2024 — Music Box for Two",
        SourceWavFile = "assets/audio/RoomOfUs_Anniversary_Theme.wav",
        PublishedAssetId = "",
        BPM = 68,
        BaseVolume = 0.28,
        Notes = { 0, 4, 7, 12, 11, 7, 9, 12, 5, 9, 12, 16, 14, 11, 7, 12 }, -- Intimate music-box romance
        ReverbDecay = 3.5,
    },
    PromiseGarden_Theme = {
        Id = "PromiseGarden_Theme",
        DisplayName = "Moonlit Pathway of Purple Tulips",
        SourceWavFile = "assets/audio/RoomOfUs_Anniversary_Theme.wav",
        PublishedAssetId = "",
        BPM = 62,
        BaseVolume = 0.24,
        Notes = { -3, 4, 7, 11, 12, 11, 7, 4, -7, 0, 4, 9, 11, 9, 7, 4 }, -- Tender nocturnal piano nocturne
        ReverbDecay = 4.2,
    },
    Proposal_Overture = {
        Id = "Proposal_Overture",
        DisplayName = "The Promise Beyond the Stars (Emotional Peak)",
        SourceWavFile = "assets/audio/Cinematic_Finale.wav",
        PublishedAssetId = "",
        BPM = 96,
        BaseVolume = 0.34,
        Notes = { 0, 7, 12, 16, 19, 24, 23, 19, 17, 12, 9, 12, 16, 19, 23, 24 }, -- Soaring major-9th resolution
        ReverbDecay = 4.6,
    },
    Cinematic_Finale = {
        Id = "Cinematic_Finale",
        DisplayName = "The World I Built for You (Finale Overture)",
        SourceWavFile = "assets/audio/Cinematic_Finale.wav",
        PublishedAssetId = "",
        BPM = 94,
        BaseVolume = 0.33,
        Notes = { 0, 4, 7, 12, 16, 19, 17, 16, 12, 9, 5, 9, 12, 14, 19, 24 },
        ReverbDecay = 4.5,
    },
}

-- Environmental Ambience Profiles
AudioRegistry.AmbienceProfiles = {
    ValleyMeadow = { WindPitch = 0.65, WindVol = 0.10, WaterVol = 0.14, ChimeRate = 0.25, SourceWav = "assets/audio/Ambience_ValleyMeadow.wav" },
    LanternCity = { WindPitch = 0.72, WindVol = 0.07, WaterVol = 0.12, ChimeRate = 0.35, SourceWav = "assets/audio/Ambience_LanternCity.wav" },
    MysticForest = { WindPitch = 0.52, WindVol = 0.12, WaterVol = 0.16, ChimeRate = 0.40, SourceWav = "assets/audio/Ambience_MysticForest.wav" },
    CelestialSky = { WindPitch = 0.88, WindVol = 0.14, WaterVol = 0.08, ChimeRate = 0.50, SourceWav = "assets/audio/Ambience_CelestialSky.wav" },
    GrandLibrary = { WindPitch = 0.45, WindVol = 0.05, WaterVol = 0.00, ChimeRate = 0.22, SourceWav = "assets/audio/Ambience_GrandLibrary.wav" },
    OceanCoast = { WindPitch = 0.60, WindVol = 0.14, WaterVol = 0.24, ChimeRate = 0.20, SourceWav = "assets/audio/Ambience_OceanCoast.wav" },
    AlpineWind = { WindPitch = 0.82, WindVol = 0.18, WaterVol = 0.04, ChimeRate = 0.28, SourceWav = "assets/audio/Ambience_AlpineWind.wav" },
    CosmicSanctuary = { WindPitch = 0.95, WindVol = 0.10, WaterVol = 0.10, ChimeRate = 0.55, SourceWav = "assets/audio/Ambience_CosmicSanctuary.wav" },
    SanctuaryLullaby = { WindPitch = 0.55, WindVol = 0.04, WaterVol = 0.00, ChimeRate = 0.30, SourceWav = "assets/audio/Ambience_RoomOfUs.wav" },
    PromiseGarden = { WindPitch = 0.58, WindVol = 0.06, WaterVol = 0.09, ChimeRate = 0.42, SourceWav = "assets/audio/Ambience_RoomOfUs.wav" },
}

-- Real Synthesized Male Voice Narration Clips (Stored in assets/audio/voice/)
-- Paste your uploaded rbxassetid://<ID> into PublishedAssetId after importing in Roblox Studio Asset Manager!
AudioRegistry.VoiceClips = {
    Voice_LetterClosingLine = {
        Id = "Voice_LetterClosingLine",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_LetterClosingLine.mp3",
        PublishedAssetId = "",
        StudioLocalAssetUri = "", -- Optional: e.g. "rbxasset://asteria_voice/Voice_LetterClosingLine.mp3" for local Studio test
        DurationSeconds = 8.67,
        BaseVolume = 0.92,
    },
    Voice_ProposalMonologue = {
        Id = "Voice_ProposalMonologue",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_ProposalMonologue.mp3",
        PublishedAssetId = "",
        StudioLocalAssetUri = "",
        DurationSeconds = 27.64,
        BaseVolume = 0.95,
    },
    Voice_WillYouMarryMe = {
        Id = "Voice_WillYouMarryMe",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_WillYouMarryMe.mp3",
        PublishedAssetId = "",
        StudioLocalAssetUri = "",
        DurationSeconds = 1.31,
        BaseVolume = 1.00,
    },
    Voice_ProposalResponse_Yes = {
        Id = "Voice_ProposalResponse_Yes",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_ProposalResponse_Yes.mp3",
        PublishedAssetId = "",
        StudioLocalAssetUri = "",
        DurationSeconds = 8.59,
        BaseVolume = 0.94,
    },
    Voice_ProposalResponse_HoldMe = {
        Id = "Voice_ProposalResponse_HoldMe",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_ProposalResponse_HoldMe.mp3",
        PublishedAssetId = "",
        StudioLocalAssetUri = "",
        DurationSeconds = 10.34,
        BaseVolume = 0.94,
    },
    Voice_ProposalCompleteSequence = {
        Id = "Voice_ProposalCompleteSequence",
        Speaker = "Hatsuki",
        SourceFile = "assets/audio/voice/Voice_ProposalCompleteSequence.wav",
        PublishedAssetId = "",
        StudioLocalAssetUri = "",
        DurationSeconds = 34.54,
        BaseVolume = 0.96,
    },
}

function AudioRegistry.ResolveVoiceAssetUri(clipId: string): (string?, number)
    local entry = AudioRegistry.VoiceClips[clipId]
    if not entry then
        return nil, 4.0
    end
    if type(entry.PublishedAssetId) == "string" and entry.PublishedAssetId ~= "" then
        local uri = entry.PublishedAssetId
        if not string.find(uri, "://") then
            uri = "rbxassetid://" .. uri
        end
        return uri, entry.DurationSeconds
    end
    if type(entry.StudioLocalAssetUri) == "string" and entry.StudioLocalAssetUri ~= "" then
        return entry.StudioLocalAssetUri, entry.DurationSeconds
    end
    return nil, entry.DurationSeconds
end

return AudioRegistry
