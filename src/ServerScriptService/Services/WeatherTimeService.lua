--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Dynamic Day/Night Cycle, Regional Weather State Machine, & Post-Game Endless Starfall Events
]]

local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldData = require(Shared:WaitForChild("WorldData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local WeatherTimeService = {}
WeatherTimeService._currentWeather = "SakuraBreeze"
WeatherTimeService._remotes = nil :: Folder?

local WEATHER_ROTATION = {
    "SakuraBreeze",
    "ClearStarlight",
    "GoldenSunset",
    "MeteorShower",
    "GentleRain",
    "AuroraBorealis",
}

local function spawnEndlessStarfallChest()
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return
    end
    local existing = world:FindFirstChild("EndlessStarfallCache")
    if existing then
        existing:Destroy()
    end

    local regionKeys = { "ForgottenGarden", "Lunaria", "MoonveilForest", "OceanOfStars", "StarfallCoast", "EverafterHighlands" }
    local chosenKey = regionKeys[math.random(1, #regionKeys)]
    local reg = WorldData.Regions[chosenKey]
    if not reg then
        return
    end

    local offset = Vector3.new(math.random(-85, 85), 2.5, math.random(-85, 85))
    local pos = reg.FastTravelCFrame.Position + offset

    local chest = Instance.new("Part")
    chest.Name = "EndlessStarfallCache"
    chest.Size = Vector3.new(3.6, 2.6, 2.4)
    chest.Color = Color3.fromRGB(251, 191, 36)
    chest.Material = Enum.Material.Neon
    chest.Anchored = true
    chest.CanCollide = true
    chest.Position = pos
    chest.Parent = world

    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(251, 191, 36)
    light.Brightness = 4
    light.Range = 36
    light.Parent = chest

    local prompt = Instance.new("ProximityPrompt")
    prompt.ObjectText = "Fallen Starlight Cache"
    prompt.ActionText = "Claim Celestial Treasure"
    prompt.MaxActivationDistance = 14
    prompt.HoldDuration = 0.4
    prompt.Parent = chest

    prompt.Triggered:Connect(function(player)
        if not chest.Parent then
            return
        end
        local profile = DataService.GetProfile(player)
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not profile or not profile.EndlessModeUnlocked or not profile.UnlockedRegions[chosenKey] then
            QuestAndStoryService.Notify(player, "Fallen Starlight", "This cache is reserved for unlocked endless exploration.", "Info")
            return
        end
        if not root or not root:IsA("BasePart") or (root.Position - chest.Position).Magnitude > 20 then return end
        chest:Destroy()
        if profile then
            profile.Stardust = (tonumber(profile.Stardust) or 0) + 180
            DataService.AddItem(player, "StarFragment", 2)
            DataService.AddItem(player, "Seed_EternalStarbloom", 1)
            QuestAndStoryService.Notify(
                player,
                "✦ Starfall Treasure Claimed!",
                "+180 Stardust, 2x Star Fragment, & 1x Eternal Starbloom Seed!",
                "Achievement"
            )
            QuestAndStoryService.RecordProgress(player, "CollectItem", "StarFragment", 2)
        end
    end)

    Debris:AddItem(chest, 100)
    if WeatherTimeService._remotes then
        local ev = WeatherTimeService._remotes:FindFirstChild("EndlessEventBroadcast") :: RemoteEvent?
        if ev then
            ev:FireAllClients({
                RegionId = chosenKey,
                RegionName = reg.Name,
                Position = pos,
                Message = "A Fallen Starlight Cache has landed near " .. reg.Name .. "!",
            })
        end
    end
end

function WeatherTimeService.Init(remotesFolder: Folder)
    WeatherTimeService._remotes = remotesFolder
    Workspace:SetAttribute("CurrentWeather", WeatherTimeService._currentWeather)

    -- Smooth continuous Day/Night cycle (~16 minutes per full 24h cycle)
    RunService.Heartbeat:Connect(function(dt)
        local nextClock = (Lighting.ClockTime + dt * 0.025) % 24
        Lighting.ClockTime = nextClock
    end)

    -- Dynamic Weather Cycle & Post-Game Starfall Event Spawner
    task.spawn(function()
        local idx = 1
        while true do
            task.wait(110)
            idx = (idx % #WEATHER_ROTATION) + 1
            WeatherTimeService._currentWeather = WEATHER_ROTATION[idx]
            Workspace:SetAttribute("CurrentWeather", WeatherTimeService._currentWeather)
            local ev = remotesFolder:FindFirstChild("WeatherChanged") :: RemoteEvent?
            if ev then
                ev:FireAllClients(WeatherTimeService._currentWeather)
            end

            -- Spawn dynamic treasure event for explorers!
            if WeatherTimeService._currentWeather == "MeteorShower" then
                for _, player in ipairs(Players:GetPlayers()) do
                    local profile = DataService.GetProfile(player)
                    if profile and profile.EndlessModeUnlocked then
                        spawnEndlessStarfallChest()
                        break
                    end
                end
            end
        end
    end)
end

return WeatherTimeService
