--[[
	Atmosphere.lua
	Makes the world state visible without letting the client invent it.

	The server writes attributes on `workspace.OpenLate` (PowerOn, Weather,
	CctvAnomaly…). This controller reads them and dresses the night: a blackout
	dims the room and thickens the fog, an anomaly flickers the emergency lights,
	and a mysterious customer pushes the colour toward magenta. None of it is
	authoritative — a modified client can only make its own screen prettier.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Atmosphere = {}

local baseline = {
	Brightness = Lighting.Brightness,
	FogEnd = Lighting.FogEnd,
	FogColor = Lighting.FogColor,
	Ambient = Lighting.Ambient,
	ClockTime = Lighting.ClockTime,
}

local blackout = false
local flickerPhase = 0
local anomalyPulse = 0

local function world()
	return Workspace:FindFirstChild("OpenLate")
end

local function setBlackout(on)
	if blackout == on then
		return
	end
	blackout = on
	local brightness = on and 0.25 or baseline.Brightness
	local fogEnd = on and 140 or baseline.FogEnd
	UiKit.tween(Lighting, { Brightness = brightness, FogEnd = fogEnd }, 0.9)
	if on then
		Lighting.Ambient = Color3.fromRGB(12, 14, 22)
	else
		Lighting.Ambient = baseline.Ambient
	end
end

function Atmosphere.Init()
	local heartbeat = RunService.Heartbeat
	local accumulator = 0
	heartbeat:Connect(function(delta)
		accumulator = accumulator + delta
		if accumulator < 0.15 then
			return
		end
		accumulator = 0
		local root = world()
		if not root then
			return
		end
		setBlackout(root:GetAttribute("PowerOn") == false)

		if blackout then
			-- Emergency strip lights: irregular, never a clean sine.
			flickerPhase = flickerPhase + 0.15
			local flicker = 0.18 + math.abs(math.sin(flickerPhase * 7.3) * math.cos(flickerPhase * 2.1)) * 0.35
			Lighting.Brightness = flicker
		end

		if root:GetAttribute("CctvAnomaly") then
			anomalyPulse = (anomalyPulse + 0.05) % 1
			Lighting.ColorShift_Top = Color3.fromRGB(90, 210, 230):Lerp(
				Color3.fromRGB(30, 60, 80), math.abs(math.sin(anomalyPulse * math.pi)))
		elseif not blackout then
			Lighting.ColorShift_Top = Color3.fromRGB(120, 190, 210)
		end

		if root:GetAttribute("StrangeCustomer") then
			Lighting.ColorShift_Bottom = Color3.fromRGB(60, 30, 80)
		elseif not blackout then
			Lighting.ColorShift_Bottom = Color3.fromRGB(16, 20, 34)
		end
	end)
	return Atmosphere
end

return Atmosphere
