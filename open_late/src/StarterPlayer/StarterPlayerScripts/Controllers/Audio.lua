--[[
	Audio.lua
	Three volume groups, one honest rule: a cue with no uploaded id is silent.

	No sound asset ids are invented anywhere in this project. `Config.Audio`
	ships every cue with `soundId = 0`; this controller skips those, and when the
	Owner pastes real ids in, the cues start playing with no code change.

	The groups map to the settings the server stores on the player's profile
	(music, sfx, ambience), so volume survives a rejoin.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local Audio = {}

local folder = nil
local sounds = {}
local volumes = {
	music = Config.Settings.DefaultMusicVolume,
	sfx = Config.Settings.DefaultSfxVolume,
	ambience = Config.Settings.DefaultAmbienceVolume,
}
local warned = {}

local function ensureFolder()
	if folder and folder.Parent then
		return folder
	end
	folder = SoundService:FindFirstChild("OpenLateAudio")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "OpenLateAudio"
		folder.Parent = SoundService
	end
	return folder
end

local function soundFor(cue)
	if sounds[cue.id] then
		return sounds[cue.id]
	end
	if cue.soundId == 0 then
		if not warned[cue.id] then
			warned[cue.id] = true
			warn(("[OpenLate] sound cue %s has no uploaded id yet — staying silent"):format(cue.id))
		end
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "Cue_" .. cue.id
	sound.SoundId = "rbxassetid://" .. tostring(cue.soundId)
	sound.Looped = cue.looped == true
	sound.Volume = volumes[cue.group] or 0.5
	sound.Parent = ensureFolder()
	sounds[cue.id] = sound
	return sound
end

function Audio.Play(cueId)
	local cue = Config.AudioById[cueId]
	if not cue then
		return false
	end
	local sound = soundFor(cue)
	if not sound then
		return false
	end
	sound.Volume = volumes[cue.group] or 0.5
	sound:Play()
	return true
end

function Audio.Stop(cueId)
	local sound = sounds[cueId]
	if sound then
		sound:Stop()
	end
end

function Audio.SetVolumes(settings)
	if type(settings) ~= "table" then
		return
	end
	for group, value in pairs(settings) do
		if volumes[group] ~= nil and type(value) == "number" then
			volumes[group] = math.clamp(value, 0, 1)
			for _, sound in pairs(sounds) do
				local cue = Config.AudioById[sound.Name:gsub("^Cue_", "")]
				if cue and cue.group == group then
					sound.Volume = volumes[group]
				end
			end
		end
	end
end

function Audio.Volumes()
	return volumes
end

function Audio.Init()
	ensureFolder()
	return Audio
end

return Audio
