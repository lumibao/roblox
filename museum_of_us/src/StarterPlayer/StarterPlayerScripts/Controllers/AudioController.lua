--[[
	AudioController.lua
	Ambience per room with a real crossfade, plus one-shot cues.

	If a cue has no id, nothing plays. Silence is a valid state here: it is what
	the museum sounds like until you add the songs you actually want in it.
]]

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)

local AudioController = {}

local ambience
local currentKey = nil
local fadeToken = 0

function AudioController.Init()
	ambience = Instance.new("Sound")
	ambience.Name = "MuseumAmbience"
	ambience.Looped = true
	ambience.Volume = 0
	ambience.Parent = SoundService
end

function AudioController.Play(cueKey)
	local cue = Audio.Get(cueKey)
	if not cue or cue.id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "Cue_" .. cueKey
	sound.SoundId = cue.id
	sound.Volume = cue.volume or 0.5
	sound.Looped = false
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
end

function AudioController.SetRoom(roomId)
	local key = Audio.RoomAmbience[roomId]
	if not key or key == currentKey then
		return
	end
	currentKey = key
	local cue = Audio.Get(key)
	fadeToken = fadeToken + 1
	local token = fadeToken

	local function swap()
		if token ~= fadeToken or not ambience then
			return
		end
		if not cue or cue.id == "" then
			ambience:Stop()
			ambience.SoundId = ""
			return
		end
		ambience.SoundId = cue.id
		ambience.Looped = cue.looped ~= false
		ambience:Play()
		TweenService:Create(ambience, TweenInfo.new(1.6), { Volume = cue.volume or 0.3 }):Play()
	end

	if ambience and ambience.Volume > 0.01 then
		local down = TweenService:Create(ambience, TweenInfo.new(0.7), { Volume = 0 })
		down:Play()
		down.Completed:Once(function()
			swap()
		end)
	else
		swap()
	end
end

function AudioController.StopAmbience()
	currentKey = nil
	fadeToken = fadeToken + 1
	if ambience then
		TweenService:Create(ambience, TweenInfo.new(0.8), { Volume = 0 }):Play()
	end
end

return AudioController
