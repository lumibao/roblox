--[[
	DayNight.lua
	One place that turns an hour of the day into lighting values.

	It is pure maths on purpose: no TweenService, no loops, no state. The client
	calls it whenever the clock moves or the weather changes, and the museum's
	own LightingController calls it for the outdoors too, so there is exactly one
	writer of Lighting in the whole game.
]]

local DayNight = {}

-- Key stops: hour, ambient, outdoor ambient, brightness, exposure, tint, fog tint.
local STOPS = {
	{ h = 0.0, ambient = Color3.fromRGB(18, 20, 32), outdoor = Color3.fromRGB(22, 26, 44), bright = 0.35, exposure = -0.05, tint = Color3.fromRGB(196, 208, 255) },
	{ h = 5.0, ambient = Color3.fromRGB(24, 26, 40), outdoor = Color3.fromRGB(32, 34, 52), bright = 0.45, exposure = -0.02, tint = Color3.fromRGB(214, 214, 240) },
	{ h = 7.0, ambient = Color3.fromRGB(96, 86, 88), outdoor = Color3.fromRGB(120, 108, 104), bright = 1.40, exposure = 0.00, tint = Color3.fromRGB(255, 232, 210) },
	{ h = 12.0, ambient = Color3.fromRGB(132, 134, 140), outdoor = Color3.fromRGB(150, 152, 158), bright = 2.10, exposure = 0.02, tint = Color3.fromRGB(255, 250, 240) },
	{ h = 17.0, ambient = Color3.fromRGB(140, 118, 96), outdoor = Color3.fromRGB(158, 132, 106), bright = 1.70, exposure = 0.00, tint = Color3.fromRGB(255, 226, 190) },
	{ h = 19.0, ambient = Color3.fromRGB(74, 56, 66), outdoor = Color3.fromRGB(84, 62, 68), bright = 0.95, exposure = -0.02, tint = Color3.fromRGB(255, 196, 168) },
	{ h = 21.0, ambient = Color3.fromRGB(26, 26, 38), outdoor = Color3.fromRGB(30, 32, 48), bright = 0.55, exposure = -0.06, tint = Color3.fromRGB(206, 216, 250) },
	{ h = 24.0, ambient = Color3.fromRGB(18, 20, 32), outdoor = Color3.fromRGB(22, 26, 44), bright = 0.35, exposure = -0.05, tint = Color3.fromRGB(196, 208, 255) },
}

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpColour(a, b, t)
	return Color3.new(lerp(a.R, b.R, t), lerp(a.G, b.G, t), lerp(a.B, b.B, t))
end

function DayNight.IsNight(hour)
	return hour >= 19.0 or hour < 6.0
end

function DayNight.SunHeight(hour)
	-- 0 at sunrise/sunset, 1 at noon; used by the sky to fade stars in and out
	local day = (hour - 6.0) / 12.0
	if day < 0 or day > 1 then
		return 0
	end
	return math.sin(day * math.pi)
end

function DayNight.Properties(hour, weather)
	hour = hour % 24.0
	local previous = STOPS[1]
	local nextStop = STOPS[#STOPS]
	for index = 1, #STOPS - 1 do
		if hour >= STOPS[index].h and hour <= STOPS[index + 1].h then
			previous = STOPS[index]
			nextStop = STOPS[index + 1]
			break
		end
	end
	local span = math.max(1e-3, nextStop.h - previous.h)
	local t = math.clamp((hour - previous.h) / span, 0, 1)
	local preset = weather or {}

	local brightness = lerp(previous.bright, nextStop.bright, t) * (preset.Brightness or 1.0)
	local fogColour = preset.FogColour or lerpColour(previous.tint, nextStop.tint, t)

	return {
		ClockTime = hour,
		Ambient = lerpColour(previous.ambient, nextStop.ambient, t),
		OutdoorAmbient = lerpColour(previous.outdoor, nextStop.outdoor, t),
		Brightness = brightness,
		ExposureCompensation = lerp(previous.exposure, nextStop.exposure, t),
		TintColor = lerpColour(previous.tint, nextStop.tint, t),
		FogColour = fogColour,
		FogStart = preset.FogStart or 800,
		FogEnd = preset.FogEnd or 3600,
		Clouds = preset.Clouds or 0.3,
		Wind = preset.Wind or 1.0,
		Rain = preset.Rain or 0,
	}
end

function DayNight.Label(hour)
	hour = hour % 24.0
	local h = math.floor(hour)
	local m = math.floor((hour - h) * 60)
	return string.format("%02d:%02d", h, m)
end

return DayNight
