--[[
	AudioController.lua
	Ambience, music and one-shots, all sourced from Shared/AudioRegistry.

	Behaviour with no uploaded audio (the default state of this project):
		* nothing errors, nothing loops silently forever
		* a single console note lists how many slots are still empty
		* as soon as you paste asset ids into AudioRegistry, it crossfades

	Music and ambience each get their own SoundGroup so a future settings menu
	can expose two sliders without touching this file.
]]

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AudioRegistry = require(ReplicatedStorage.Shared.AudioRegistry)

local AudioController = {}

local musicGroup
local ambienceGroup
local sfxGroup

local currentMusic = nil
local currentMusicKey = nil
local currentAmbience = nil
local currentAmbienceKey = nil
local warned = {}
local initialized = false

local function warnOnce(key)
	if warned[key] then
		return
	end
	warned[key] = true
	warn("[ThreeYears] Audio slot '" .. key .. "' has no asset id yet (see Shared/AudioRegistry.lua).")
end

function AudioController.Init()
	if initialized then
		return
	end
	initialized = true

	musicGroup = Instance.new("SoundGroup")
	musicGroup.Name = "TY_Music"
	musicGroup.Volume = 1
	musicGroup.Parent = SoundService

	ambienceGroup = Instance.new("SoundGroup")
	ambienceGroup.Name = "TY_Ambience"
	ambienceGroup.Volume = 1
	ambienceGroup.Parent = SoundService

	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "TY_SFX"
	sfxGroup.Volume = 1
	sfxGroup.Parent = SoundService

	local missing = AudioRegistry.MissingCount()
	if missing > 0 then
		local count, total = AudioRegistry.MissingCount()
		print(string.format("[ThreeYears] Audio: %d of %d slots are still empty — the experience runs silent until you add them.", count, total))
	end
end

function AudioController.Play(key)
	if not initialized then
		AudioController.Init()
	end
	local url = AudioRegistry.Url(key)
	if not url then
		warnOnce(key)
		return nil
	end
	local data = AudioRegistry.Get(key)
	local sound = Instance.new("Sound")
	sound.Name = "TY_" .. key
	sound.SoundId = url
	sound.Volume = data and data.volume or 0.4
	sound.SoundGroup = sfxGroup
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	task.delay(12, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
	return sound
end

local function crossfadeTo(current, newSound, duration)
	if current and current.Parent then
		TweenService:Create(current, TweenInfo.new(duration or 1.6), { Volume = 0 }):Play()
		local old = current
		task.delay(duration or 1.6, function()
			if old.Parent then
				old:Destroy()
			end
		end)
	end
	if newSound then
		newSound.Volume = 0
		newSound:Play()
		TweenService:Create(newSound, TweenInfo.new(duration or 1.6), { Volume = newSound:GetAttribute("TargetVolume") or 0.3 }):Play()
	end
end

local function makeSound(key, group)
	local url = AudioRegistry.Url(key)
	if not url then
		warnOnce(key)
		return nil
	end
	local data = AudioRegistry.Get(key)
	local sound = Instance.new("Sound")
	sound.Name = "TY_" .. key
	sound.SoundId = url
	sound.Looped = data and data.loop ~= false
	sound.SoundGroup = group
	sound:SetAttribute("TargetVolume", data and data.volume or 0.3)
	sound.Parent = SoundService
	return sound
end

function AudioController.PlayMusic(key, duration)
	if not initialized then
		AudioController.Init()
	end
	if key == currentMusicKey then
		return
	end
	local sound = makeSound(key, musicGroup)
	if not sound then
		return
	end
	crossfadeTo(currentMusic, sound, duration)
	currentMusic = sound
	currentMusicKey = key
end

function AudioController.PlayAmbience(key, duration)
	if not initialized then
		AudioController.Init()
	end
	if key == currentAmbienceKey then
		return
	end
	local sound = makeSound(key, ambienceGroup)
	if not sound then
		return
	end
	crossfadeTo(currentAmbience, sound, duration or 2.2)
	currentAmbience = sound
	currentAmbienceKey = key
end

function AudioController.StopMusic()
	if currentMusic and currentMusic.Parent then
		currentMusic:Destroy()
	end
	currentMusic = nil
	currentMusicKey = nil
end

function AudioController.SetChapter(number, ambienceKey)
	AudioController.PlayAmbience(ambienceKey or "Amb_Hub")
	local musicKey = "Music_Ch" .. tostring(number)
	if AudioRegistry.Get(musicKey) then
		AudioController.PlayMusic(musicKey)
	else
		AudioController.PlayMusic("Music_Hub")
	end
end

function AudioController.SetVolumes(music, ambience, sfx)
	if musicGroup then
		musicGroup.Volume = music
	end
	if ambienceGroup then
		ambienceGroup.Volume = ambience
	end
	if sfxGroup then
		sfxGroup.Volume = sfx
	end
end

return AudioController
