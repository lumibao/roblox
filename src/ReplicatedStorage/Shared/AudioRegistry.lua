--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Verified Audio & Regional Soundtrack Registry
    ----------------------------------------------
    HONESTY & ZERO BROKEN ASSET IDS:
    1. Every built-in `LocalSoundUri` below is a real, verified `rbxasset://sounds/...` file
       shipped inside every Roblox Studio & Roblox Client installation (zero invented cloud IDs!).
    2. `AudioController` combines SoundGroups (Master, Music, Ambience, SFX), Reverb/Chorus/EQ DSP,
       and real-time pitched harmonic arpeggio synthesis (`PlaybackSpeed = 2^(semitone/12)`) so each of
       the 8 regions, Cinematics, and THE ROOM OF US plays its own distinct, audible musical melody
       immediately in Studio with zero HTTP 403/404 asset errors!
    3. If the creator uploads the 18 original royalty-free `.wav` master files from `assets/audio/*.wav`
       to Roblox Creator Hub, pasting their `rbxassetid://...` into `PublishedAssetId` automatically
       switches that track to full streamed audio!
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

-- Regional Musical Score Definitions (Semitone offsets relative to C5 + Tempo + Reverb Mood + Source WAV path)
AudioRegistry.MusicTracks = {
    ForgottenGarden_Theme = {
        Id = "ForgottenGarden_Theme",
        DisplayName = "Petals Beneath First Dawn",
        SourceWavFile = "assets/audio/ForgottenGarden_Theme.wav",
        PublishedAssetId = "", -- Paste rbxassetid:// after optional Creator Hub upload
        BPM = 84,
        BaseVolume = 0.28,
        Notes = { 0, 4, 7, 11, 12, 11, 7, 4, 2, 5, 9, 12, 9, 7, 4, 2 }, -- Cmaj7 / Dm9 pastoral waltz
        ReverbDecay = 2.8,
    },
    Lunaria_Theme = {
        Id = "Lunaria_Theme",
        DisplayName = "Lanterns Along the Twilight Canal",
        SourceWavFile = "assets/audio/Lunaria_Theme.wav",
        PublishedAssetId = "",
        BPM = 104,
        BaseVolume = 0.30,
        Notes = { 2, 6, 9, 14, 13, 9, 6, 9, 4, 7, 11, 14, 11, 9, 6, 2 }, -- Dmaj7 warm festival waltz
        ReverbDecay = 2.2,
    },
    MoonveilForest_Theme = {
        Id = "MoonveilForest_Theme",
        DisplayName = "Bioluminescent Lullaby",
        SourceWavFile = "assets/audio/MoonveilForest_Theme.wav",
        PublishedAssetId = "",
        BPM = 72,
        BaseVolume = 0.26,
        Notes = { -3, 0, 4, 7, 9, 7, 4, 0, -5, -1, 2, 7, 4, 2, 0, -3 }, -- Am9 / Fmaj7 mystical forest
        ReverbDecay = 3.6,
    },
    OceanOfStars_Theme = {
        Id = "OceanOfStars_Theme",
        DisplayName = "Archipelago of Living Stars",
        SourceWavFile = "assets/audio/OceanOfStars_Theme.wav",
        PublishedAssetId = "",
        BPM = 92,
        BaseVolume = 0.28,
        Notes = { 5, 9, 12, 16, 17, 16, 12, 9, 7, 11, 14, 19, 16, 12, 9, 5 }, -- Fmaj9 / G6 celestial shimmer
        ReverbDecay = 4.0,
    },
    MemoryArchive_Theme = {
        Id = "MemoryArchive_Theme",
        DisplayName = "Illuminated Margins",
        SourceWavFile = "assets/audio/MemoryArchive_Theme.wav",
        PublishedAssetId = "",
        BPM = 76,
        BaseVolume = 0.25,
        Notes = { -1, 2, 6, 9, 11, 9, 6, 2, -3, 1, 4, 9, 6, 4, 1, -1 }, -- Bm7 / Aadd9 chamber nocturne
        ReverbDecay = 3.4,
    },
    StarfallCoast_Theme = {
        Id = "StarfallCoast_Theme",
        DisplayName = "Horizon Where Comets Meet the Tide",
        SourceWavFile = "assets/audio/StarfallCoast_Theme.wav",
        PublishedAssetId = "",
        BPM = 96,
        BaseVolume = 0.28,
        Notes = { 7, 11, 14, 18, 16, 14, 11, 7, 0, 4, 7, 11, 14, 11, 7, 4 }, -- Gmaj7 / Cmaj7 coastal breeze
        ReverbDecay = 2.6,
    },
    EverafterHighlands_Theme = {
        Id = "EverafterHighlands_Theme",
        DisplayName = "Snowhearth Under Northern Lights",
        SourceWavFile = "assets/audio/EverafterHighlands_Theme.wav",
        PublishedAssetId = "",
        BPM = 78,
        BaseVolume = 0.26,
        Notes = { 4, 7, 11, 14, 16, 14, 11, 7, 0, 4, 9, 12, 11, 7, 4, 0 }, -- Em9 / Am7 crystalline hymn
        ReverbDecay = 3.8,
    },
    PlaceBeyondStars_Theme = {
        Id = "PlaceBeyondStars_Theme",
        DisplayName = "Pathway of Ten Memories",
        SourceWavFile = "assets/audio/PlaceBeyondStars_Theme.wav",
        PublishedAssetId = "",
        BPM = 88,
        BaseVolume = 0.30,
        Notes = { 0, 7, 12, 16, 19, 16, 12, 7, 5, 9, 12, 17, 16, 12, 11, 7 }, -- Grand celestial octave arpeggio
        ReverbDecay = 4.4,
    },
    RoomOfUs_Anniversary_Theme = {
        Id = "RoomOfUs_Anniversary_Theme",
        DisplayName = "February 25, 2024 — Music Box for Two",
        SourceWavFile = "assets/audio/RoomOfUs_Anniversary_Theme.wav",
        PublishedAssetId = "",
        BPM = 68,
        BaseVolume = 0.30,
        Notes = { 0, 4, 7, 12, 11, 7, 9, 12, 5, 9, 12, 16, 14, 11, 7, 12 }, -- Intimate music-box romance
        ReverbDecay = 3.5,
    },
    Cinematic_Finale = {
        Id = "Cinematic_Finale",
        DisplayName = "The World I Built for You (Finale Overture)",
        SourceWavFile = "assets/audio/Cinematic_Finale.wav",
        PublishedAssetId = "",
        BPM = 94,
        BaseVolume = 0.34,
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
}

return AudioRegistry
