--[[
	LightingController.lua
	Each room has a mood; walking into it is a slow tween, never a snap.

	Post-processing instances are looked up by name and created if the place was
	built without them, so this cannot fail in a stripped-down place file.
]]

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rooms = require(ReplicatedStorage.Shared.Rooms)

local LightingController = {}

local bloom, colour, depth, atmosphere
local currentRoom = nil
local finaleMode = false

local function ensure(className, name)
	local existing = Lighting:FindFirstChild(name)
	if existing then
		return existing
	end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = Lighting
	return instance
end

function LightingController.Init()
	bloom = ensure("BloomEffect", "BloomEffect")
	colour = ensure("ColorCorrectionEffect", "ColorCorrectionEffect")
	depth = ensure("DepthOfFieldEffect", "DepthOfFieldEffect")
	atmosphere = ensure("Atmosphere", "Atmosphere")
end

local function tween(instance, props, duration)
	TweenService:Create(instance, TweenInfo.new(duration or 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), props):Play()
end

function LightingController.SetRoom(roomId, duration)
	local definition = Rooms.Get(roomId)
	if not definition or not definition.Lighting then
		return
	end
	currentRoom = roomId
	if finaleMode then
		return
	end
	local mood = definition.Lighting
	duration = duration or 1.2
	tween(Lighting, {
		Ambient = mood.Ambient,
		OutdoorAmbient = mood.OutdoorAmbient,
		ClockTime = mood.ClockTime,
		Brightness = mood.Brightness,
		ExposureCompensation = mood.ExposureCompensation,
	}, duration)
	tween(bloom, { Intensity = mood.BloomIntensity }, duration)
	tween(colour, {
		TintColor = mood.TintColor,
		Saturation = mood.Saturation,
		Contrast = mood.Contrast,
	}, duration)
	tween(depth, { FocusDistance = mood.FocusDistance }, duration)
end

--[[
	SetWorld(props, duration)
	The outdoor sky, handed in by SkyController: hour-derived ambient, brightness,
	exposure and tint, plus fog. It is deliberately the same writer as SetRoom so
	the two can never fight over Lighting.
]]
function LightingController.SetWorld(props, duration)
	if not props or finaleMode then
		return
	end
	duration = duration or 1.6
	currentRoom = nil
	tween(Lighting, {
		Ambient = props.Ambient,
		OutdoorAmbient = props.OutdoorAmbient,
		ClockTime = props.ClockTime,
		Brightness = props.Brightness,
		ExposureCompensation = props.ExposureCompensation,
		FogStart = props.FogStart,
		FogEnd = props.FogEnd,
		FogColor = props.FogColour,
	}, duration)
	tween(colour, {
		TintColor = props.TintColor,
		Saturation = 0.02,
		Contrast = 0.08,
	}, duration)
	tween(bloom, { Intensity = 0.45 }, duration)
	tween(depth, { FocusDistance = 60 }, duration)
end

function LightingController.Finale(on)
	finaleMode = on
	if on then
		tween(Lighting, {
			Ambient = Color3.fromRGB(44, 36, 30),
			OutdoorAmbient = Color3.fromRGB(46, 38, 32),
			Brightness = 1.35,
			ExposureCompensation = 0.12,
		}, 2.4)
		tween(bloom, { Intensity = 0.95 }, 2.4)
		tween(colour, {
			TintColor = Color3.fromRGB(255, 244, 226),
			Saturation = 0.06,
			Contrast = 0.10,
		}, 2.4)
		tween(depth, { FocusDistance = 22 }, 2.4)
	elseif currentRoom then
		LightingController.SetRoom(currentRoom, 1.4)
	end
end

function LightingController.CurrentRoom()
	return currentRoom
end

return LightingController
