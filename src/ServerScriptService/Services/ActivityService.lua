--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Server-Authoritative Gardening, Fishing, Cooking, Buffs, & Photography Service
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemData = require(Shared:WaitForChild("ItemData"))
local WorldData = require(Shared:WaitForChild("WorldData"))
local CraftingAndActivitiesData = require(Shared:WaitForChild("CraftingAndActivitiesData"))
local RemoteProtocol = require(Shared:WaitForChild("RemoteProtocol"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local ActivityService = {}
local cachedPhotoWalls: { SurfaceGui }? = nil

local function getBuffMultiplier(profile: { [string]: any }, buffType: string): number
    local buffs = profile.ActiveBuffs
    if type(buffs) ~= "table" then
        return 1.0
    end
    local now = os.clock()
    local mult = 1.0
    local specific = buffs[buffType]
    if specific and specific.ExpiresAt > now then
        mult = math.max(mult, tonumber(specific.Multiplier) or 1.0)
    end
    local omni = buffs.AllBlessing
    if omni and omni.ExpiresAt > now then
        mult = math.max(mult, tonumber(omni.Multiplier) or 1.0)
    end
    return mult
end

-- Validate interaction locations on the server rather than trusting prompts or UI.
local function nearAnchoredPart(player: Player, part: Instance?, maxDistance: number): boolean
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0
        and part ~= nil and part:IsA("BasePart") and part.Anchored
        and (root.Position - part.Position).Magnitude <= maxDistance
end

local function nearGardenPlot(player: Player, index: number): boolean
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local cottage = world and world:FindFirstChild("StarlightCottage")
    local garden = cottage and cottage:FindFirstChild("CottageGardenPlots")
    local plot = garden and garden:FindFirstChild("GardenPlot_" .. tostring(index))
    return nearAnchoredPart(player, plot and plot:FindFirstChild("SoilBed"), 36)
end

local function nearCookingHearth(player: Player, profile: { [string]: any }): boolean
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then return false end
    local cottage = world:FindFirstChild("StarlightCottage")
    local props = world:FindFirstChild("InteractiveProps")
    local stations = {
        { Region = "ForgottenGarden", Part = cottage and cottage:FindFirstChild("CottageHearth") },
        { Region = "Lunaria", Part = props and props:FindFirstChild("LunariaBakeryOven") },
        { Region = "StarfallCoast", Part = props and props:FindFirstChild("CoastalTavernHearth") },
    }
    for _, station in ipairs(stations) do
        if profile.UnlockedRegions[station.Region] and nearAnchoredPart(player, station.Part, 22) then return true end
    end
    return false
end

function ActivityService.RefreshPlayerBuffAttributes(player: Player)
    local profile = DataService.GetProfile(player)
    local character = player.Character
    if not profile or not character then return end
    character:SetAttribute("SpeedBuffMultiplier", getBuffMultiplier(profile, "SpeedBoost"))
    character:SetAttribute("StaminaBuffMultiplier", getBuffMultiplier(profile, "StaminaRegen"))
end

-- Update physical 3D garden plot flower models in Workspace outside Starlight Cottage
function ActivityService.RefreshWorldGardenPlots(profile: { [string]: any })
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return
    end
    local gardenFolder = world:FindFirstChild("CottageGardenPlots", true)
    if not gardenFolder then
        return
    end

    local now = os.time()
    for plotIdx = 1, 8 do
        local plotModel = gardenFolder:FindFirstChild("GardenPlot_" .. tostring(plotIdx))
        if plotModel then
            local existingPlant = plotModel:FindFirstChild("ActivePlantVisual")
            if existingPlant then
                existingPlant:Destroy()
            end

            local state = profile.GardenPlots[plotIdx] or profile.GardenPlots[tostring(plotIdx)]
            if state and state.SeedId then
                local spec = CraftingAndActivitiesData.GardenPlants[state.SeedId]
                if spec then
                    local elapsed = math.max(0, now - (tonumber(state.PlantedAt) or 0))
                    local speed = (if state.Watered then spec.WaterSpeedMultiplier else 1.0) * getBuffMultiplier(profile, "GardenBoost")
                    local progress = if state.Ready then 1.0 else math.clamp((elapsed * speed) / spec.GrowSeconds, 0.15, 1.0)
                    if progress >= 1.0 then
                        state.Ready = true
                    end

                    local basePart = plotModel:FindFirstChild("SoilBed") :: BasePart?
                    if basePart then
                        local vis = Instance.new("Model")
                        vis.Name = "ActivePlantVisual"
                        for cluster = -1, 1 do
                            local stemH = 0.6 + 1.6 * progress
                            local stem = Instance.new("Part")
                            stem.Size = Vector3.new(0.16, stemH, 0.16)
                            stem.Color = Color3.fromRGB(64, 156, 88)
                            stem.Material = Enum.Material.SmoothPlastic
                            stem.Anchored = true
                            stem.CanCollide = false
                            stem.CFrame = basePart.CFrame * CFrame.new(cluster * 0.95, 0.3 + stemH * 0.5, 0)
                            stem.Parent = vis

                            if progress >= 0.45 then
                                local bloom = Instance.new("Part")
                                bloom.Shape = Enum.PartType.Ball
                                bloom.Size = Vector3.new(0.65, 0.78, 0.65) * progress
                                bloom.Color = spec.BloomColor
                                bloom.Material = if progress >= 1.0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
                                bloom.Anchored = true
                                bloom.CanCollide = false
                                bloom.CFrame = stem.CFrame * CFrame.new(0, stemH * 0.5 + 0.25, 0)
                                bloom.Parent = vis
                            end
                        end
                        vis.Parent = plotModel
                    end
                end
            end
        end
    end
end

-- 1. GARDENING HANDLER
function ActivityService.HandleGardenAction(player: Player, action: string, plotIndex: number, seedId: string?): (boolean, string)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable."
    end
    if not profile.HasStartedJourney or not profile.UnlockedRegions.ForgottenGarden or not nearGardenPlot(player, plotIndex) then
        return false, "Move closer to the garden plot."
    end
    local idx = plotIndex
    local current = profile.GardenPlots[idx] or profile.GardenPlots[tostring(idx)]

    if action == "Plant" then
        if current ~= nil then
            return false, "This garden bed already holds a growing bulb!"
        end
        local chosenSeed = tostring(seedId or "Seed_PurpleTulip")
        local spec = CraftingAndActivitiesData.GardenPlants[chosenSeed]
        if not spec then
            return false, "Invalid flower bulb."
        end
        if not DataService.ConsumeItem(player, chosenSeed, 1) then
            return false, "You don't have any " .. (ItemData[chosenSeed] and ItemData[chosenSeed].Name or chosenSeed) .. " in your bag."
        end

        profile.GardenPlots[tostring(idx)] = {
            SeedId = chosenSeed,
            PlantedAt = os.time(),
            Watered = false,
            Ready = false,
        }
        DataService.MarkDirty(player)
        ActivityService.RefreshWorldGardenPlots(profile)
        QuestAndStoryService.UnlockAchievement(player, "Ach_FirstBloom")
        QuestAndStoryService.RecordProgress(player, "PlantSeed", chosenSeed, 1)
        return true, "Planted " .. spec.DisplayName .. " in Plot #" .. tostring(idx) .. "!"

    elseif action == "Water" then
        if not current then
            return false, "Plant a flower bulb in this plot first!"
        end
        current.Watered = true
        DataService.MarkDirty(player)
        ActivityService.RefreshWorldGardenPlots(profile)
        QuestAndStoryService.PushState(player)
        return true, "Watered Plot #" .. tostring(idx) .. " — bloom growth doubled!"

    elseif action == "Harvest" then
        if not current then
            return false, "Nothing is planted in Plot #" .. tostring(idx) .. "."
        end
        local spec = CraftingAndActivitiesData.GardenPlants[current.SeedId]
        if not spec then
            profile.GardenPlots[idx] = nil
            profile.GardenPlots[tostring(idx)] = nil
            DataService.MarkDirty(player)
            return false, "Cleared plot."
        end
        local elapsed = math.max(0, os.time() - (tonumber(current.PlantedAt) or 0))
        local speed = (if current.Watered then spec.WaterSpeedMultiplier else 1.0) * getBuffMultiplier(profile, "GardenBoost")
        if not current.Ready and (elapsed * speed) < spec.GrowSeconds then
            local rem = math.ceil((spec.GrowSeconds - elapsed * speed) / speed)
            return false, string.format("%s needs %ds more starlight to bloom!", spec.DisplayName, rem)
        end

        local yield = math.random(spec.YieldMin, spec.YieldMax)
        DataService.AddItem(player, spec.HarvestItemId, yield)
        profile.GardenPlots[idx] = nil
        profile.GardenPlots[tostring(idx)] = nil
        profile.TotalHarvestedFlowers = (tonumber(profile.TotalHarvestedFlowers) or 0) + yield
        profile.Stardust = (tonumber(profile.Stardust) or 0) + 15
        DataService.MarkDirty(player)
        ActivityService.RefreshWorldGardenPlots(profile)
        QuestAndStoryService.RecordProgress(player, "CollectItem", spec.HarvestItemId, yield)
        return true, string.format("Harvested %dx %s!", yield, spec.DisplayName)
    end

    return false, "Unknown garden action."
end

-- 2. FISHING HANDLER
function ActivityService.HandleFishingAction(player: Player, spotRegionId: string, timingPrecision: number): (boolean, string, any)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable.", nil
    end

    local poolDef = CraftingAndActivitiesData.FishingPools[spotRegionId]
    if not poolDef then return false, "Unknown fishing spot.", nil end
    local precision = math.clamp(tonumber(timingPrecision) or 0.5, 0, 1)
    if precision < 0.22 then
        return false, "The fish slipped off the line! Release inside the golden sweet-spot bar.", nil
    end

    local luckMult = getBuffMultiplier(profile, "FishingLuck") * (0.85 + precision * 0.65)
    local totalWeight = 0
    local adjustedWeights = {}
    for i, entry in ipairs(poolDef.Pool) do
        local itemDef = ItemData[entry.ItemId]
        local w = entry.Weight
        if itemDef and (itemDef.Rarity == "Rare" or itemDef.Rarity == "Epic" or itemDef.Rarity == "Mythic") then
            w = w * luckMult
        end
        adjustedWeights[i] = w
        totalWeight += w
    end

    local roll = math.random() * totalWeight
    local chosen = poolDef.Pool[1]
    local running = 0
    for i, entry in ipairs(poolDef.Pool) do
        running += adjustedWeights[i]
        if roll <= running then
            chosen = entry
            break
        end
    end

    local weightKg = math.floor((chosen.MinKg + math.random() * (chosen.MaxKg - chosen.MinKg)) * 100) / 100
    local itemDef = ItemData[chosen.ItemId]
    DataService.AddItem(player, chosen.ItemId, 1)

    local prev = profile.CaughtFishSpecies[chosen.ItemId] or { Count = 0, MaxKg = 0 }
    prev.Count = (tonumber(prev.Count) or 0) + 1
    prev.MaxKg = math.max(tonumber(prev.MaxKg) or 0, weightKg)
    profile.CaughtFishSpecies[chosen.ItemId] = prev
    profile.CaughtFishRegions = profile.CaughtFishRegions or {}
    local firstInRegion = (tonumber(profile.CaughtFishRegions[spotRegionId]) or 0) == 0
    profile.CaughtFishRegions[spotRegionId] = (tonumber(profile.CaughtFishRegions[spotRegionId]) or 0) + 1
    profile.Stardust = (tonumber(profile.Stardust) or 0) + (itemDef and math.floor(itemDef.Value * 0.5) or 20)
    DataService.MarkDirty(player)

    QuestAndStoryService.RecordProgress(player, "CatchFish", chosen.ItemId, 1)
    if firstInRegion then QuestAndStoryService.RecordProgress(player, "CatchFishRegion", spotRegionId, 1) end
    return true, string.format("Caught %s (%.2f kg)!", itemDef and itemDef.Name or chosen.ItemId, weightKg), {
        ItemId = chosen.ItemId,
        Name = itemDef and itemDef.Name or chosen.ItemId,
        Rarity = itemDef and itemDef.Rarity or "Common",
        WeightKg = weightKg,
    }
end

-- 3. COOKING & CONSUMABLE BUFF HANDLER
function ActivityService.HandleCookingAction(player: Player, recipeId: string): (boolean, string)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable."
    end
    if not profile.HasStartedJourney or not nearCookingHearth(player, profile) then
        return false, "Move closer to an unlocked cooking hearth."
    end

    local foundRecipe = nil
    for _, rec in ipairs(CraftingAndActivitiesData.Recipes) do
        if rec.Id == recipeId then
            foundRecipe = rec
            break
        end
    end
    if not foundRecipe then
        return false, "Unknown recipe."
    end

    for _, req in ipairs(foundRecipe.Ingredients) do
        local have = tonumber(profile.Inventory[req.ItemId]) or 0
        if have < req.Count then
            local ingName = ItemData[req.ItemId] and ItemData[req.ItemId].Name or req.ItemId
            return false, string.format("Missing ingredient: need %dx %s (have %d).", req.Count, ingName, have)
        end
    end

    for _, req in ipairs(foundRecipe.Ingredients) do
        DataService.ConsumeItem(player, req.ItemId, req.Count)
    end

    DataService.AddItem(player, foundRecipe.OutputItemId, 1)
    profile.CookedRecipeCounts[recipeId] = (tonumber(profile.CookedRecipeCounts[recipeId]) or 0) + 1
    profile.Stardust = (tonumber(profile.Stardust) or 0) + foundRecipe.StardustReward
    DataService.MarkDirty(player)

    QuestAndStoryService.RecordProgress(player, "CookDish", foundRecipe.OutputItemId, 1)
    return true, "Prepared " .. foundRecipe.Name .. "! (+" .. tostring(foundRecipe.StardustReward) .. " Stardust)"
end

function ActivityService.UseInventoryItem(player: Player, itemId: string): (boolean, string)
    local profile = DataService.GetProfile(player)
    local def = ItemData[itemId]
    if not profile or not def then
        return false, "Unknown item."
    end
    if not def.Usable or not def.BuffType then
        return false, def.Name .. " is a keepsake or crafting material."
    end
    if not DataService.ConsumeItem(player, itemId, 1) then
        return false, "You don't have any " .. def.Name .. " remaining."
    end

    local dur = def.BuffDuration or 300
    profile.ActiveBuffs = profile.ActiveBuffs or {}
    profile.ActiveBuffs[def.BuffType] = {
        Multiplier = def.BuffValue or 1.2,
        ExpiresAt = os.clock() + dur,
        Label = def.Name,
    }

    ActivityService.RefreshPlayerBuffAttributes(player)
    -- Recompute rather than blindly clearing: a newer or overlapping buff may
    -- still be active when this delayed callback fires.
    local expectedProfile = profile
    task.delay(dur + 0.1, function()
        if player.Parent and DataService.GetProfile(player) == expectedProfile then
            ActivityService.RefreshPlayerBuffAttributes(player)
        end
    end)

    QuestAndStoryService.PushState(player)
    return true, "Enjoyed " .. def.Name .. "! Blessing active for " .. tostring(math.floor(dur / 60)) .. " minutes."
end

-- 4. PHOTOGRAPHY COMPOSITION CAPTURE & PHOTO WALL DISPLAY
function ActivityService.CapturePhotoComposition(player: Player, payload: { [string]: any }): (boolean, string)
    local profile = DataService.GetProfile(player)
    if not profile or type(payload) ~= "table" then
        return false, "Unable to frame composition."
    end

    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return false, "Character not ready." end
    local regionId = WorldData.GetRegionAtPosition(root.Position)
    local region = WorldData.Regions[regionId]
    if not region or not profile.UnlockedRegions[regionId] or (root.Position - region.Center).Magnitude > region.Radius then
        return false, "Explore an unlocked region before saving a composition."
    end
    local fov = if RemoteProtocol.IsFiniteNumber(payload.FOV) then math.clamp(payload.FOV, 25, 90) else 55
    local entry = {
        Id = "Photo_" .. tostring(os.time()) .. "_" .. tostring(#profile.PhotoAlbum + 1),
        RegionId = regionId,
        RegionName = region.Name,
        Subject = RemoteProtocol.SanitizeString(payload.Subject, 48, "Scenic Vista"),
        Filter = RemoteProtocol.SanitizeString(payload.Filter, 24, "TwilightBloom"),
        Caption = RemoteProtocol.SanitizeString(payload.Caption, 64, "A quiet moment in Asteria"),
        FOV = fov,
        WithHatsuki = payload.WithHatsuki == true,
        Timestamp = os.date("!%Y-%m-%d %H:%M UTC"),
    }

    table.insert(profile.PhotoAlbum, 1, entry)
    while #profile.PhotoAlbum > 24 do
        table.remove(profile.PhotoAlbum)
    end
    profile.PhotoRewardedRegions = profile.PhotoRewardedRegions or {}
    if not profile.PhotoRewardedRegions[regionId] then
        profile.PhotoRewardedRegions[regionId] = true
        profile.Stardust = (tonumber(profile.Stardust) or 0) + 25
    end
    DataService.MarkDirty(player)

    -- Shared walls must not display unfiltered player-supplied caption or subject text.
    -- The detailed composition remains visible only to its owner in their album.
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if world then
        if not cachedPhotoWalls then
            local walls = {}
            for _, object in ipairs(world:GetDescendants()) do
                if object:IsA("SurfaceGui") and string.sub(object.Name, 1, 10) == "PhotoWall_" then
                    table.insert(walls, object)
                end
            end
            cachedPhotoWalls = walls
        end
        for _, gui in ipairs(cachedPhotoWalls :: { SurfaceGui }) do
            local slotNum = tonumber(string.match(gui.Name, "%d+")) or 1
            local lbl = gui:FindFirstChild("CaptionLabel")
            if gui.Parent and lbl and lbl:IsA("TextLabel") and profile.PhotoAlbum[slotNum] then
                lbl.Text = "✦ A captured memory\nOpen your own album to revisit it."
            end
        end
    end

    QuestAndStoryService.RecordProgress(player, "TakePhoto", entry.Subject, 1)
    return true, "Saved composition \"" .. entry.Subject .. "\" to your personal album."
end

-- 5. SHARE UMBRELLA BOND ACHIEVEMENT TRACKER
function ActivityService.RecordShareUmbrella(player: Player)
    local profile = DataService.GetProfile(player)
    if not profile then
        return
    end
    QuestAndStoryService.UnlockAchievement(player, "Ach_ShareUmbrella")
end

return ActivityService
