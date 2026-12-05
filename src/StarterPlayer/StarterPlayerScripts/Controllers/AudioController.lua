--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Dynamic Regional Soundtrack, Polyphonic Harmonic Sequencer, Environmental Ambience, & UI Audio Controller
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioRegistry = require(Shared:WaitForChild("AudioRegistry"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local AudioController = {}
AudioController.MusicVolume = 0.75
AudioController.AmbienceVolume = 0.70
AudioController.SFXVolume = 0.85
AudioController._currentTrackId = "ForgottenGarden_Theme"
AudioController._currentAmbienceId = "ValleyMeadow"
AudioController._overrideTrackId = nil :: string?

local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "AsteriaMusicGroup"
musicGroup.Volume = 0.75
musicGroup.Parent = SoundService

local reverb = Instance.new("ReverbSoundEffect")
reverb.DecayTime = 3.0
reverb.Density = 0.85
reverb.Diffusion = 0.9
reverb.WetLevel = -4
reverb.DryLevel = 0
reverb.Parent = musicGroup

local ambienceGroup = Instance.new("SoundGroup")
ambienceGroup.Name = "AsteriaAmbienceGroup"
ambienceGroup.Volume = 0.70
ambienceGroup.Parent = SoundService

local voiceGroup = Instance.new("SoundGroup")
voiceGroup.Name = "AsteriaVoiceGroup"
voiceGroup.Volume = 0.9
voiceGroup.Parent = SoundService

function AudioController.SetVoiceVolume(value: number)
    voiceGroup.Volume = math.clamp(value, 0, 1)
end

function AudioController.ResolveVoice(id: string): string?
    local uri = AudioRegistry.ResolveVoiceAssetUri(id)
    return uri
end

local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "AsteriaSFXGroup"
sfxGroup.Volume = 0.85
sfxGroup.Parent = SoundService

-- Pool of 6 harmonic voice channels for smooth polyphonic celesta/music-box playback
local noteVoices: { Sound } = {}
for i = 1, 6 do
    local s = Instance.new("Sound")
    s.Name = "CelestaVoice_" .. tostring(i)
    s.SoundId = AudioRegistry.VerifiedEngineSounds.HarmonicBell
    s.Volume = 0.16
    s.SoundGroup = musicGroup
    s.Parent = musicGroup
    table.insert(noteVoices, s)
end

local streamedTrackSound = Instance.new("Sound")
streamedTrackSound.Name = "StreamedRegionalScore"
streamedTrackSound.Looped = true
streamedTrackSound.Volume = 0.35
streamedTrackSound.SoundGroup = musicGroup
streamedTrackSound.Parent = musicGroup

local ambientWindSound = Instance.new("Sound")
ambientWindSound.Name = "AmbientBreeze"
ambientWindSound.SoundId = AudioRegistry.VerifiedEngineSounds.FallWind
ambientWindSound.Looped = true
ambientWindSound.PlaybackSpeed = 0.65
ambientWindSound.Volume = 0.08
ambientWindSound.SoundGroup = ambienceGroup
ambientWindSound.Parent = ambienceGroup

local ambientWaterSound = Instance.new("Sound")
ambientWaterSound.Name = "AmbientWater"
ambientWaterSound.SoundId = AudioRegistry.VerifiedEngineSounds.Swim
ambientWaterSound.Looped = true
ambientWaterSound.PlaybackSpeed = 0.55
ambientWaterSound.Volume = 0.10
ambientWaterSound.SoundGroup = ambienceGroup
ambientWaterSound.Parent = ambienceGroup

local uiClickSound = Instance.new("Sound")
uiClickSound.Name = "UIClick"
uiClickSound.SoundId = AudioRegistry.VerifiedEngineSounds.UIClick
uiClickSound.Volume = 0.35
uiClickSound.SoundGroup = sfxGroup
uiClickSound.Parent = sfxGroup

local uiConfirmSound = Instance.new("Sound")
uiConfirmSound.Name = "UIConfirm"
uiConfirmSound.SoundId = AudioRegistry.VerifiedEngineSounds.UIButton
uiConfirmSound.Volume = 0.42
uiConfirmSound.SoundGroup = sfxGroup
uiConfirmSound.Parent = sfxGroup

function AudioController.SetVolumes(music: number, ambience: number, sfx: number)
    AudioController.MusicVolume = math.clamp(music, 0, 1)
    AudioController.AmbienceVolume = math.clamp(ambience, 0, 1)
    AudioController.SFXVolume = math.clamp(sfx, 0, 1)
    musicGroup.Volume = AudioController.MusicVolume
    ambienceGroup.Volume = AudioController.AmbienceVolume
    sfxGroup.Volume = AudioController.SFXVolume
end

function AudioController.PlayUIClick()
    uiClickSound.PlaybackSpeed = 1.05
    uiClickSound:Play()
end

function AudioController.PlayUIConfirm()
    uiConfirmSound.PlaybackSpeed = 1.0
    uiConfirmSound:Play()
end

function AudioController.PlayChimeChord(semitones: { number })
    for idx, semi in ipairs(semitones) do
        task.delay((idx - 1) * 0.09, function()
            local v = noteVoices[((idx - 1) % #noteVoices) + 1]
            v.PlaybackSpeed = 2 ^ (semi / 12)
            v.Volume = 0.22
            v:Play()
        end)
    end
end

function AudioController.SetCinematicTrackOverride(trackId: string?)
    AudioController._overrideTrackId = trackId
end

function AudioController.Init()
    pcall(function()
        ambientWindSound:Play()
        ambientWaterSound:Play()
    end)

    -- Track player's current region for seamless regional soundtrack & ambience transitions
    task.spawn(function()
        while true do
            local player = Players.LocalPlayer
            local char = player and player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp then
                local regId = WorldData.GetRegionAtPosition(hrp.Position)
                local reg = WorldData.Regions[regId]
                if reg then
                    AudioController._currentTrackId = reg.MusicTrackId
                    if AudioController._currentAmbienceId ~= reg.AmbienceId then
                        AudioController._currentAmbienceId = reg.AmbienceId
                        local prof = AudioRegistry.AmbienceProfiles[reg.AmbienceId]
                        if prof then
                            ambientWindSound.PlaybackSpeed = prof.WindPitch
                            ambientWindSound.Volume = prof.WindVol
                            ambientWaterSound.Volume = prof.WaterVol
                        end
                    end
                end
            end

            -- Adjust rain/weather ambience boost
            local weather = Workspace:GetAttribute("CurrentWeather")
            if weather == "GentleRain" then
                ambientWaterSound.Volume = math.max(ambientWaterSound.Volume, 0.22)
            end
            task.wait(0.8)
        end
    end)

    -- Regional Musical Score Player Loop
    task.spawn(function()
        local voiceIdx = 1
        local noteIdx = 1
        local activePublishedId = ""

        while true do
            local trackKey = AudioController._overrideTrackId or AudioController._currentTrackId
            local track = AudioRegistry.MusicTracks[trackKey] or AudioRegistry.MusicTracks.ForgottenGarden_Theme
            reverb.DecayTime = track.ReverbDecay or 3.0

            if track.PublishedAssetId and track.PublishedAssetId ~= "" then
                if activePublishedId ~= track.PublishedAssetId then
                    activePublishedId = track.PublishedAssetId
                    streamedTrackSound.SoundId = activePublishedId
                    streamedTrackSound.Volume = track.BaseVolume
                    streamedTrackSound:Play()
                end
                task.wait(1.0)
            else
                if streamedTrackSound.IsPlaying then
                    streamedTrackSound:Stop()
                    activePublishedId = ""
                end

                local notes = track.Notes
                if AudioController.MusicVolume > 0.02 and #notes > 0 then
                    local semi = notes[((noteIdx - 1) % #notes) + 1]
                    local v = noteVoices[voiceIdx]
                    voiceIdx = (voiceIdx % #noteVoices) + 1
                    v.PlaybackSpeed = 2 ^ ((semi - 5) / 12)
                    v.Volume = track.BaseVolume * 0.65
                    v:Play()

                    -- Gentle root harmony every 4th beat
                    if noteIdx % 4 == 1 then
                        local rootVoice = noteVoices[voiceIdx]
                        voiceIdx = (voiceIdx % #noteVoices) + 1
                        rootVoice.PlaybackSpeed = 2 ^ ((semi - 17) / 12)
                        rootVoice.Volume = track.BaseVolume * 0.42
                        rootVoice:Play()
                    end
                    noteIdx += 1
                end

                local beatSec = 60 / math.max(45, track.BPM or 84)
                task.wait(beatSec * 0.75)
            end
        end
    end)
end

return AudioController
