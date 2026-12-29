--[[
	LightingController.lua
	Chapter-to-chapter light. Each palette in Shared/Palettes.lua is tweened in
	over 2.5 seconds so the world feels like it is changing around the player,
	never snapping.

	Post effects are created on the client if the place file does not already
	contain them, so the look is guaranteed even if someone deletes an effect.
	All changes are local: two players in different chapters do not fight over
	Lighting.
]]

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palettes = require(ReplicatedStorage.Shared.Palettes)

local LightingController = {}

local effects = {}
local currentPaletteName = nil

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
	effects.atmosphere = ensure("Atmosphere", "TY_Atmosphere")
	effects.bloom = ensure("BloomEffect", "TY_Bloom")
	effects.colorCorrection = ensure("ColorCorrectionEffect", "TY_ColorCorrection")
	effects.depthOfField = ensure("DepthOfFieldEffect", "TY_DepthOfField")
	effects.sunRays = ensure("SunRaysEffect", "TY_SunRays")
	return LightingController
end

local function tweenObject(object, duration, properties)
	local tween = TweenService:Create(
		object,
		TweenInfo.new(duration or 2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		properties
	)
	tween:Play()
	return tween
end

function LightingController.Apply(palette, duration, name)
	if not palette then
		return
	end
	if not effects.atmosphere then
		LightingController.Init()
	end
	if name then
		currentPaletteName = name
	end
	duration = duration or 2.5

	tweenObject(Lighting, duration, {
		ClockTime = palette.clockTime,
		Brightness = palette.brightness,
		Ambient = palette.ambient,
		OutdoorAmbient = palette.outdoorAmbient,
		ExposureCompensation = palette.exposure or 0.1,
	})

	if palette.atmosphere then
		local atmosphere = palette.atmosphere
		effects.atmosphere.Density = atmosphere.density
		tweenObject(effects.atmosphere, duration, {
			Density = atmosphere.density,
			Haze = atmosphere.haze,
			Glare = atmosphere.glare,
			Color = atmosphere.color,
			Decay = atmosphere.decay,
		})
		effects.atmosphere.Enabled = true
		tweenObject(effects.atmosphere, duration, { Density = atmosphere.density })
	end

	if palette.bloom then
		tweenObject(effects.bloom, duration, {
			Intensity = palette.bloom.intensity,
			Size = palette.bloom.size,
			Threshold = palette.bloom.threshold,
		})
	end

	if palette.depthOfField then
		local dof = palette.depthOfField
		tweenObject(effects.depthOfField, duration, {
			FocusDistance = dof.focus,
			NearIntensity = dof.nearIntensity,
			FarIntensity = dof.farIntensity,
			InFocusRadius = dof.focus,
		})
		effects.depthOfField.Enabled = true
	end

	if palette.colorShift then
		local shift = palette.colorShift
		tweenObject(effects.colorCorrection, duration, {
			TintColor = shift.tint,
			Saturation = shift.saturation,
			Contrast = shift.contrast,
		})
	end
end

function LightingController.SetChapter(number, options)
	local palette = Palettes.ForChapter(number)
	local key = "ch" .. tostring(number)
	LightingController.Apply(palette, options and options.duration or 2.5, key)
	return palette
end

function LightingController.SetHub()
	LightingController.Apply(Palettes.Hub, 2.5, "hub")
	return Palettes.Hub
end

function LightingController.SetFinale()
	local palette = Palettes.Finale
	LightingController.Apply(palette, 5.0, "finale")
	return palette
end

-- A slow, subtle "inhale": used when the final letter closes.
function LightingController.Breathe(duration)
	local bloom = effects.bloom
	if not bloom then
		return
	end
	local start = bloom.Intensity
	TweenService:Create(bloom, TweenInfo.new((duration or 6) / 2, Enum.EasingStyle.Sine), { Intensity = start + 0.5 }):Play()
	task.delay((duration or 6) / 2, function()
		TweenService:Create(bloom, TweenInfo.new((duration or 6) / 2, Enum.EasingStyle.Sine), { Intensity = start }):Play()
	end)
end

function LightingController.Current()
	return currentPaletteName
end

return LightingController
