--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Regional Atmosphere Interpolator & Distance-Culled Client Weather VFX Controller
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldData = require(Shared:WaitForChild("WorldData"))
local AnimationController = require(script.Parent:WaitForChild("AnimationController"))

local WeatherVisualController = {}
WeatherVisualController.ParticleDensity = "High"
WeatherVisualController.CurrentRegionId = "ForgottenGarden"
WeatherVisualController.CurrentWeather = "SakuraBreeze"

local canopyPart: Part? = nil
local emitterSakura: ParticleEmitter? = nil
local emitterRain: ParticleEmitter? = nil
local emitterSnow: ParticleEmitter? = nil
local emitterStars: ParticleEmitter? = nil

local function ensureLightingEffects(): (Atmosphere, BloomEffect, ColorCorrectionEffect)
    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
    if not atmo then
        atmo = Instance.new("Atmosphere")
        atmo.Parent = Lighting
    end
    local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    if not bloom then
        bloom = Instance.new("BloomEffect")
        bloom.Size = 28
        bloom.Threshold = 0.85
        bloom.Parent = Lighting
    end
    local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
    if not cc then
        cc = Instance.new("ColorCorrectionEffect")
        cc.Contrast = 0.08
        cc.Saturation = 0.14
        cc.Parent = Lighting
    end
    return atmo, bloom, cc
end

local function createClientWeatherCanopy()
    local p = Instance.new("Part")
    p.Name = "AsteriaClientWeatherCanopy"
    p.Size = Vector3.new(95, 1, 95)
    p.Transparency = 1
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Parent = Workspace
    canopyPart = p

    local sak = Instance.new("ParticleEmitter")
    sak.Name = "SakuraPetals"
    sak.Color = ColorSequence.new(Color3.fromRGB(248, 168, 212), Color3.fromRGB(196, 148, 248))
    sak.LightEmission = 0.45
    sak.Size = NumberSequence.new(0.32)
    sak.Lifetime = NumberRange.new(4.5, 6.5)
    sak.Speed = NumberRange.new(4, 8)
    sak.EmissionDirection = Enum.NormalId.Bottom
    sak.SpreadAngle = Vector2.new(32, 32)
    sak.RotSpeed = NumberRange.new(-90, 90)
    sak.Rate = 24
    sak.Parent = p
    emitterSakura = sak

    local rain = Instance.new("ParticleEmitter")
    rain.Name = "GentleRain"
    rain.Color = ColorSequence.new(Color3.fromRGB(175, 215, 255))
    rain.LightEmission = 0.35
    rain.Transparency = NumberSequence.new(0.35)
    rain.Size = NumberSequence.new(0.14)
    rain.Lifetime = NumberRange.new(1.2, 1.7)
    rain.Speed = NumberRange.new(38, 48)
    rain.EmissionDirection = Enum.NormalId.Bottom
    rain.Rate = 0
    rain.Parent = p
    emitterRain = rain

    local snow = Instance.new("ParticleEmitter")
    snow.Name = "HighlandSnow"
    snow.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
    snow.LightEmission = 0.6
    snow.Size = NumberSequence.new(0.24)
    snow.Lifetime = NumberRange.new(4.0, 6.0)
    snow.Speed = NumberRange.new(6, 11)
    snow.EmissionDirection = Enum.NormalId.Bottom
    snow.SpreadAngle = Vector2.new(25, 25)
    snow.Rate = 0
    snow.Parent = p
    emitterSnow = snow

    local stars = Instance.new("ParticleEmitter")
    stars.Name = "StarlightMotes"
    stars.Color = ColorSequence.new(Color3.fromRGB(251, 191, 36), Color3.fromRGB(103, 232, 249))
    stars.LightEmission = 1.0
    stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.26), NumberSequenceKeypoint.new(1, 0) })
    stars.Lifetime = NumberRange.new(3.0, 5.0)
    stars.Speed = NumberRange.new(1.5, 4.0)
    stars.SpreadAngle = Vector2.new(180, 180)
    stars.Rate = 18
    stars.Parent = p
    emitterStars = stars
end

function WeatherVisualController.SetGraphicsQuality(quality: string)
    local effective = if quality == "Auto" then (if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Low" else "High") else quality
    WeatherVisualController.SetParticleDensity(effective)
end

function WeatherVisualController.SetParticleDensity(density: string)
    WeatherVisualController.ParticleDensity = density
end

function WeatherVisualController.Init(remotesFolder: Folder)
    local atmo, bloom, _cc = ensureLightingEffects()
    createClientWeatherCanopy()

    local weatherEv = remotesFolder:WaitForChild("WeatherChanged", 10) :: RemoteEvent?
    if weatherEv then
        weatherEv.OnClientEvent:Connect(function(newWeather)
            if type(newWeather) == "string" then
                WeatherVisualController.CurrentWeather = newWeather
                AnimationController.SetWeatherState(newWeather)
            end
        end)
    end

    local accum = 0
    RunService.RenderStepped:Connect(function(dt)
        local cam = Workspace.CurrentCamera
        if cam and canopyPart then
            canopyPart.Position = cam.CFrame.Position + Vector3.new(0, 28, 0)
        end

        accum += dt
        if accum < 0.12 then
            return
        end
        local step = accum
        accum = 0

        local player = Players.LocalPlayer
        local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
        if hrp then
            WeatherVisualController.CurrentRegionId = WorldData.GetRegionAtPosition(hrp.Position)
        end

        local reg = WorldData.Regions[WeatherVisualController.CurrentRegionId] or WorldData.Regions.ForgottenGarden
        local preset = reg.LightingPreset
        local alpha = math.clamp(step * 1.8, 0, 1)

        Lighting.Ambient = Lighting.Ambient:Lerp(preset.Ambient, alpha)
        Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(preset.OutdoorAmbient, alpha)
        Lighting.ColorShift_Top = Lighting.ColorShift_Top:Lerp(preset.ColorShiftTop, alpha)
        Lighting.ColorShift_Bottom = Lighting.ColorShift_Bottom:Lerp(preset.ColorShiftBottom, alpha)
        Lighting.FogColor = Lighting.FogColor:Lerp(preset.FogColor, alpha)
        Lighting.Brightness = Lighting.Brightness + (preset.Brightness - Lighting.Brightness) * alpha

        atmo.Density = atmo.Density + (preset.AtmosphereDensity - atmo.Density) * alpha
        atmo.Color = atmo.Color:Lerp(preset.AtmosphereColor, alpha)
        atmo.Decay = atmo.Decay:Lerp(preset.AtmosphereDecay, alpha)
        bloom.Intensity = bloom.Intensity + (preset.BloomIntensity - bloom.Intensity) * alpha

        -- Particle Density Multiplier (Performance Optimization)
        local mult = if WeatherVisualController.ParticleDensity == "Low" then 0.25 elseif WeatherVisualController.ParticleDensity == "Medium" then 0.6 else 1.0
        local w = tostring(Workspace:GetAttribute("CurrentWeather") or WeatherVisualController.CurrentWeather)

        if WeatherVisualController.CurrentRegionId == "RoomOfUs" or WeatherVisualController.CurrentRegionId == "MemoryArchive" then
            -- Indoor sanctuary: only soft starlight motes, never outdoor rain/snow!
            if emitterSakura then emitterSakura.Rate = 0 end
            if emitterRain then emitterRain.Rate = 0 end
            if emitterSnow then emitterSnow.Rate = 0 end
            if emitterStars then emitterStars.Rate = math.floor(22 * mult) end
        elseif WeatherVisualController.CurrentRegionId == "EverafterHighlands" then
            if emitterSakura then emitterSakura.Rate = 0 end
            if emitterRain then emitterRain.Rate = 0 end
            if emitterSnow then emitterSnow.Rate = math.floor(42 * mult) end
            if emitterStars then emitterStars.Rate = math.floor(16 * mult) end
        else
            if emitterSakura then
                emitterSakura.Rate = if WeatherVisualController.CurrentRegionId == "ForgottenGarden" or w == "SakuraBreeze" then math.floor(26 * mult) else 0
            end
            if emitterRain then
                emitterRain.Rate = if w == "GentleRain" then math.floor(65 * mult) else 0
            end
            if emitterSnow then
                emitterSnow.Rate = 0
            end
            if emitterStars then
                emitterStars.Rate = if w == "MeteorShower" or w == "ClearStarlight" or w == "AuroraBorealis" then math.floor(28 * mult) else math.floor(12 * mult)
            end
        end
    end)
end

return WeatherVisualController
