--[[
	Palettes.lua
	Lighting direction for each chapter.

	The base place file ships with a neutral dusk look. When the player enters a
	chapter, LightingController tweens Lighting + post effects toward the values
	here and back to the hub look on return. All values are tuned for soft,
	readable, film-like scenes rather than "everything is purple and glowing".

	Fields
	------
	clockTime     0-24, drives sun position and shadows
	brightness    Lighting.Brightness
	ambient / outdoorAmbient / indoorAmbient   Color3
	atmosphere    { density, haze, glare, color, decay }
	bloom         { intensity, size, threshold }
	depthOfField  { focus, nearIntensity, farIntensity, farDistance }
	exposure      Lighting.ExposureCompensation
	colorShift    { tint, saturation, contrast }
	sound         looped ambience key from AudioRegistry (client)
]]

local Palettes = {}

Palettes.Hub = {
	clockTime = 18.2,
	brightness = 2.2,
	ambient = Color3.fromRGB(96, 88, 112),
	outdoorAmbient = Color3.fromRGB(128, 118, 146),
	atmosphere = { density = 0.32, haze = 1.6, glare = 0.15, color = Color3.fromRGB(196, 186, 206), decay = Color3.fromRGB(118, 108, 138) },
	bloom = { intensity = 0.5, size = 26, threshold = 0.92 },
	depthOfField = { focus = 60, nearIntensity = 0.12, farIntensity = 0.28, farDistance = 420 },
	exposure = 0.1,
	colorShift = { tint = Color3.fromRGB(252, 246, 240), saturation = 0.05, contrast = 0.06 },
	sound = "Amb_Hub",
}

Palettes.ch1 = {
	clockTime = 15.4,
	brightness = 2.6,
	ambient = Color3.fromRGB(126, 120, 112),
	outdoorAmbient = Color3.fromRGB(166, 158, 146),
	atmosphere = { density = 0.24, haze = 2.4, glare = 0.22, color = Color3.fromRGB(236, 222, 198), decay = Color3.fromRGB(168, 148, 128) },
	bloom = { intensity = 0.32, size = 22, threshold = 0.95 },
	depthOfField = { focus = 70, nearIntensity = 0.1, farIntensity = 0.22, farDistance = 520 },
	exposure = 0.16,
	colorShift = { tint = Color3.fromRGB(255, 246, 228), saturation = 0.04, contrast = 0.04 },
	sound = "Amb_Campus",
}

Palettes.ch2 = {
	clockTime = 18.7,
	brightness = 1.9,
	ambient = Color3.fromRGB(92, 96, 126),
	outdoorAmbient = Color3.fromRGB(124, 128, 160),
	atmosphere = { density = 0.3, haze = 1.8, glare = 0.12, color = Color3.fromRGB(198, 200, 232), decay = Color3.fromRGB(112, 116, 156) },
	bloom = { intensity = 0.55, size = 24, threshold = 0.9 },
	depthOfField = { focus = 50, nearIntensity = 0.14, farIntensity = 0.3, farDistance = 380 },
	exposure = 0.1,
	colorShift = { tint = Color3.fromRGB(240, 244, 255), saturation = 0.02, contrast = 0.05 },
	sound = "Amb_Street",
}

Palettes.ch3 = {
	clockTime = 19.1,
	brightness = 1.7,
	ambient = Color3.fromRGB(120, 84, 96),
	outdoorAmbient = Color3.fromRGB(148, 108, 118),
	atmosphere = { density = 0.26, haze = 1.4, glare = 0.18, color = Color3.fromRGB(246, 200, 204), decay = Color3.fromRGB(150, 96, 112) },
	bloom = { intensity = 0.7, size = 30, threshold = 0.86 },
	depthOfField = { focus = 42, nearIntensity = 0.16, farIntensity = 0.34, farDistance = 320 },
	exposure = 0.14,
	colorShift = { tint = Color3.fromRGB(255, 240, 240), saturation = 0.08, contrast = 0.03 },
	sound = "Amb_Feb25",
}

Palettes.ch4 = {
	clockTime = 13.6,
	brightness = 2.4,
	ambient = Color3.fromRGB(150, 146, 138),
	outdoorAmbient = Color3.fromRGB(176, 172, 164),
	atmosphere = { density = 0.18, haze = 1.2, glare = 0.1, color = Color3.fromRGB(246, 242, 232), decay = Color3.fromRGB(180, 174, 160) },
	bloom = { intensity = 0.24, size = 20, threshold = 0.97 },
	depthOfField = { focus = 80, nearIntensity = 0.08, farIntensity = 0.18, farDistance = 600 },
	exposure = 0.18,
	colorShift = { tint = Color3.fromRGB(255, 252, 244), saturation = 0.0, contrast = 0.07 },
	sound = "Amb_Museum",
}

Palettes.ch5 = {
	clockTime = 20.4,
	brightness = 1.5,
	ambient = Color3.fromRGB(64, 78, 92),
	outdoorAmbient = Color3.fromRGB(84, 100, 116),
	atmosphere = { density = 0.42, haze = 2.0, glare = 0.1, color = Color3.fromRGB(168, 186, 200), decay = Color3.fromRGB(72, 88, 104) },
	bloom = { intensity = 0.6, size = 26, threshold = 0.88 },
	depthOfField = { focus = 40, nearIntensity = 0.18, farIntensity = 0.36, farDistance = 300 },
	exposure = 0.12,
	colorShift = { tint = Color3.fromRGB(236, 244, 252), saturation = -0.04, contrast = 0.05 },
	sound = "Amb_Rain",
}

Palettes.ch6 = {
	clockTime = 22.6,
	brightness = 1.1,
	ambient = Color3.fromRGB(52, 56, 72),
	outdoorAmbient = Color3.fromRGB(66, 70, 90),
	atmosphere = { density = 0.5, haze = 2.2, glare = 0.06, color = Color3.fromRGB(132, 142, 168), decay = Color3.fromRGB(52, 58, 78) },
	bloom = { intensity = 0.42, size = 22, threshold = 0.9 },
	depthOfField = { focus = 36, nearIntensity = 0.2, farIntensity = 0.4, farDistance = 260 },
	exposure = 0.06,
	colorShift = { tint = Color3.fromRGB(228, 234, 248), saturation = -0.12, contrast = 0.08 },
	sound = "Amb_Night",
}

Palettes.ch7 = {
	clockTime = 19.6,
	brightness = 1.8,
	ambient = Color3.fromRGB(96, 88, 100),
	outdoorAmbient = Color3.fromRGB(124, 114, 128),
	atmosphere = { density = 0.22, haze = 1.0, glare = 0.14, color = Color3.fromRGB(240, 226, 210), decay = Color3.fromRGB(120, 104, 112) },
	bloom = { intensity = 0.62, size = 28, threshold = 0.88 },
	depthOfField = { focus = 46, nearIntensity = 0.14, farIntensity = 0.3, farDistance = 340 },
	exposure = 0.12,
	colorShift = { tint = Color3.fromRGB(255, 246, 234), saturation = 0.06, contrast = 0.04 },
	sound = "Amb_Gallery",
}

Palettes.ch8 = {
	clockTime = 0.4,
	brightness = 1.2,
	ambient = Color3.fromRGB(44, 52, 80),
	outdoorAmbient = Color3.fromRGB(58, 66, 96),
	atmosphere = { density = 0.3, haze = 1.2, glare = 0.1, color = Color3.fromRGB(150, 164, 210), decay = Color3.fromRGB(40, 48, 76) },
	bloom = { intensity = 0.8, size = 32, threshold = 0.84 },
	depthOfField = { focus = 40, nearIntensity = 0.16, farIntensity = 0.34, farDistance = 320 },
	exposure = 0.16,
	colorShift = { tint = Color3.fromRGB(238, 244, 255), saturation = 0.04, contrast = 0.05 },
	sound = "Amb_Garden",
}

-- Applied briefly after the final letter is closed.
Palettes.Finale = {
	clockTime = 5.4,
	brightness = 2.0,
	ambient = Color3.fromRGB(96, 92, 128),
	outdoorAmbient = Color3.fromRGB(148, 142, 182),
	atmosphere = { density = 0.2, haze = 0.9, glare = 0.3, color = Color3.fromRGB(255, 224, 208), decay = Color3.fromRGB(198, 158, 168) },
	bloom = { intensity = 1.05, size = 36, threshold = 0.8 },
	depthOfField = { focus = 34, nearIntensity = 0.2, farIntensity = 0.3, farDistance = 300 },
	exposure = 0.22,
	colorShift = { tint = Color3.fromRGB(255, 244, 236), saturation = 0.12, contrast = 0.02 },
	sound = "Amb_Finale",
}

function Palettes.ForChapter(number)
	return Palettes["ch" .. tostring(number)] or Palettes.Hub
end

return Palettes
