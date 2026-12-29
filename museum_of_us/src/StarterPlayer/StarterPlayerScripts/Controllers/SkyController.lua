--[[
	SkyController.lua
	The sky, the rain, the wind and the clouds — all client-side, all cosmetic.

	Nothing here is replicated because nothing here changes the world: the server
	owns the hour and the weather, this file owns what that looks like. It is the
	only writer of Lighting while the player is outdoors; indoors the museum's own
	LightingController takes over and this file simply keeps the numbers warm.

	Cost control, because this runs every frame:
	  * cloud drift and rain follow the player, not the world
	  * wind sway only touches foliage within 140 studs, at most 90 parts a frame
	  * the foliage list is rebuilt every 6 seconds, not every frame
	  * street lighting is switched on for the ~72 nearest lamps only. There are
	    more than five hundred parts tagged MoNightLight in the place; lighting
	    all of them at once would be a lighting bug, not a lighting effect.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DayNight = require(ReplicatedStorage.Shared.DayNight)
local World = require(ReplicatedStorage.Shared.World)

local SkyController = {}

local player = Players.LocalPlayer
local hour = World.Clock.StartHour
local weatherKey = "clear"
local weather = World.Weather.Presets.clear
local indoor = false
local hourListeners = {}

local rainPart, rainEmitter, snowPart
local clouds = {}
local foliage = {}
local foliageTimer = 0
local nightLights = {}          -- { part, light, base } for every tagged lamp
local litNearest = {}           -- the ones currently on, so we can switch them off
local nightTimer = 0
local NIGHT_LIGHT_BUDGET = 72
local NIGHT_LIGHT_RADIUS = 260
local collectNightLights        -- forward: Init calls it before its definition
local clock = os.clock()

local function notifyHour()
	for _, fn in ipairs(hourListeners) do
		pcall(fn, hour, weatherKey)
	end
end

local function ensureAtmosphere()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	return atmosphere
end

local function makeCloud(index)
	local model = Instance.new("Model")
	model.Name = "Cloud_" .. tostring(index)
	local size = 90 + math.random() * 120
	for piece = 1, 3 do
		local part = Instance.new("Part")
		part.Name = "Puff" .. tostring(piece)
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(size * (0.7 + math.random() * 0.6), size * 0.28, size * 0.6)
		part.Color = Color3.fromRGB(246, 248, 252)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.35
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
		part.CFrame = CFrame.new(
			(math.random() - 0.5) * size * 1.2,
			(math.random() - 0.3) * size * 0.2,
			(math.random() - 0.5) * size * 0.5)
	end
	model.Parent = Workspace
	model:SetAttribute("MoCloud", true)
	return model
end

function SkyController.Init()
	-- rain and snow ride above the player; one emitter each, never one per drop
	rainPart = Instance.new("Part")
	rainPart.Name = "MoRain"
	rainPart.Size = Vector3.new(220, 2, 220)
	rainPart.Transparency = 1
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.CanTouch = false
	rainPart.Parent = Workspace

	rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Name = "Rain"
	rainEmitter.Texture = "rbxasset://textures/particles/rain.png"
	rainEmitter.Rate = 0
	rainEmitter.Lifetime = NumberRange.new(0.7, 1.1)
	rainEmitter.Speed = NumberRange.new(120, 150)
	rainEmitter.SpreadAngle = Vector2.new(4, 4)
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(206, 218, 232))
	rainEmitter.Transparency = NumberSequence.new(0.35)
	rainEmitter.LightEmission = 0.15
	rainEmitter.Size = NumberSequence.new(0.28)
	rainEmitter.Enabled = false
	rainEmitter.Parent = rainPart

	for index = 1, 12 do
		table.insert(clouds, makeCloud(index))
	end

	SkyController.RefreshFoliage()
	RunService.Heartbeat:Connect(SkyController.Step)
	collectNightLights()
end

function SkyController.RefreshFoliage()
	foliage = {}
	local world = Workspace:FindFirstChild("World")
	if not world then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local origin = root and root.Position or Vector3.new(0, 0, 0)
	for _, descendant in ipairs(world:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant:GetAttribute("MoWind") then
			local offset = (descendant.Position - origin).Magnitude
			if offset <= 150 then
				table.insert(foliage, {
					part = descendant,
					base = descendant.CFrame,
					phase = math.random() * math.pi * 2,
				})
			end
		end
	end
end

function SkyController.SetHour(value)
	hour = (value or 0) % 24
	SkyController.ApplyLighting()
	notifyHour()
end

function SkyController.SetWeather(key)
	if not World.Weather.Presets[key] then
		return
	end
	weatherKey = key
	weather = World.Weather.Presets[key]
	SkyController.ApplyLighting()
	notifyHour()
end

function SkyController.SetIndoor(value)
	indoor = value == true
	SkyController.ApplyLighting()
end

function SkyController.Hour()
	return hour
end

function SkyController.Weather()
	return weatherKey
end

function SkyController.Label()
	return DayNight.Label(hour)
end

function SkyController.OnHour(fn)
	table.insert(hourListeners, fn)
	return function()
		for index, existing in ipairs(hourListeners) do
			if existing == fn then
				table.remove(hourListeners, index)
				return
			end
		end
	end
end

-- The museum's LightingController owns the indoor moods; this hands it the
-- outdoor numbers whenever the player steps outside.
local function pushLighting(props)
	local ok = pcall(function()
		require(script.Parent.LightingController).SetWorld(props, 1.6)
	end)
	if not ok then
		warn("[Museum] lighting bridge failed")
	end
end

function SkyController.ApplyLighting()
	local props = DayNight.Properties(hour, weather)
	SkyController.Properties = props
	Lighting.ClockTime = hour
	local atmosphere = ensureAtmosphere()
	atmosphere.Density = math.clamp(0.28 + (weather.Rain or 0) * 0.25, 0, 0.6)
	atmosphere.Haze = math.clamp(0.55 + (weather.Rain or 0) * 0.4, 0, 2)
	atmosphere.Color = props.FogColour
	atmosphere.Decay = props.FogColour
	Lighting.FogStart = props.FogStart
	Lighting.FogEnd = props.FogEnd
	Lighting.FogColor = props.FogColour
	if not indoor then
		pushLighting(props)
	end
	if rainEmitter then
		local rate = (weather.Rain or 0) * 900
		rainEmitter.Rate = rate
		rainEmitter.Enabled = rate > 5
	end
end

-- ---------------------------------------------------------------- night ----

function collectNightLights()
	nightLights = {}
	local world = Workspace:FindFirstChild("World")
	local museum = Workspace:FindFirstChild("Museum")
	for _, root in ipairs({ world, museum }) do
		if root then
			for _, part in ipairs(root:GetDescendants()) do
				if part:IsA("BasePart") and part:GetAttribute("MoNightLight") then
					local light = part:FindFirstChildOfClass("PointLight")
					-- A lamp the builder left dark is ours to switch on. A lamp it
					-- built at full brightness is interior lighting and stays on.
					if light and light.Brightness <= 0.05 then
						table.insert(nightLights, { part = part, light = light,
							base = part:GetAttribute("MoLampBrightness") or 0.85 })
					end
				end
			end
		end
	end
end

local function isNight()
	return hour >= World.Clock.NightFrom or hour < World.Clock.NightTo
end

-- Rebuild the nearest-N set, then set only what changed. This runs every second
-- and a half, not every frame: a lamp coming on 1.5 s after dusk is invisible.
local function refreshNightLights(origin)
	local want = {}
	if isNight() then
		local scored = {}
		for _, entry in ipairs(nightLights) do
			local part = entry.part
			if part.Parent then
				local distance = (part.Position - origin).Magnitude
				if distance <= NIGHT_LIGHT_RADIUS then
					table.insert(scored, { entry = entry, distance = distance })
				end
			end
		end
		table.sort(scored, function(a, b) return a.distance < b.distance end)
		for index = 1, math.min(#scored, NIGHT_LIGHT_BUDGET) do
			want[scored[index].entry] = true
		end
	end
	for entry in pairs(litNearest) do
		if not want[entry] then
			if entry.light.Parent then
				entry.light.Enabled = false
			end
			litNearest[entry] = nil
		end
	end
	for entry in pairs(want) do
		if not litNearest[entry] then
			if entry.light.Parent then
				entry.light.Brightness = entry.base
				entry.light.Enabled = true
			end
			litNearest[entry] = true
		end
	end
end

function SkyController.Step(dt)
	clock = os.clock()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local origin = root and root.Position or Vector3.new(0, 0, 0)

	if rainPart then
		rainPart.CFrame = CFrame.new(origin + Vector3.new(0, 70, 0))
	end

	local drift = (weather.Wind or 1) * dt * 12
	for _, cloud in ipairs(clouds) do
		if cloud.Parent then
			local pivot = cloud:GetPivot()
			local position = pivot.Position + Vector3.new(drift, 0, 0)
			if position.X - origin.X > 900 then
				position = Vector3.new(origin.X - 900, position.Y, position.Z)
			end
			cloud:PivotTo(CFrame.new(position))
		end
	end

	foliageTimer = foliageTimer + dt
	if foliageTimer > 6 then
		foliageTimer = 0
		SkyController.RefreshFoliage()
		if #nightLights == 0 then
			collectNightLights()
		end
	end

	nightTimer = nightTimer + dt
	if nightTimer > 1.5 then
		nightTimer = 0
		refreshNightLights(origin)
	end

	local sway = 0.006 * (weather.Wind or 1)
	local budget = 0
	for _, entry in ipairs(foliage) do
		if budget >= 90 then
			break
		end
		local part = entry.part
		if part.Parent then
			local offset = part.Position - origin
			if offset.Magnitude < 140 then
				local angle = math.sin(clock * 0.9 + entry.phase) * sway
				part.CFrame = entry.base * CFrame.Angles(0, 0, angle)
				budget = budget + 1
			end
		end
	end
end

return SkyController
