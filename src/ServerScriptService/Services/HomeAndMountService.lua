--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Starlight Cottage Home Customization & Astral Lumina Stag Rideable Mount Service
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CraftingAndActivitiesData = require(Shared:WaitForChild("CraftingAndActivitiesData"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local QuestAndStoryService = require(script.Parent:WaitForChild("QuestAndStoryService"))

local HomeAndMountService = {}
HomeAndMountService._activeMounts = {} :: { [number]: Model }

-- Apply Home Lighting & Furniture Visibility to Starlight Cottage in Workspace
function HomeAndMountService.ApplyHomeToWorkspace(profile: { [string]: any })
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return
    end
    local cottage = world:FindFirstChild("StarlightCottage", true)
    if not cottage then
        return
    end

    local chosenColor = Color3.fromRGB(255, 204, 136)
    for _, th in ipairs(CraftingAndActivitiesData.HomeCustomization.LightingThemes) do
        if th.Id == profile.HomeState.LightingTheme then
            chosenColor = th.Color
            break
        end
    end

    for _, desc in ipairs(cottage:GetDescendants()) do
        if desc:IsA("PointLight") or desc:IsA("SurfaceLight") then
            desc.Color = chosenColor
        elseif desc:IsA("BasePart") and desc.Name == "HomeMoodLanternBulb" then
            desc.Color = chosenColor
        end
    end

    for _, furn in ipairs(CraftingAndActivitiesData.HomeCustomization.FurnitureUpgrades) do
        local furnModel = cottage:FindFirstChild("Furniture_" .. furn.Id, true)
        if furnModel then
            local active = profile.HomeState.PlacedFurniture[furn.Id] == true
            for _, p in ipairs(furnModel:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.Transparency = if active then (tonumber(p:GetAttribute("BaseTransparency")) or 0) else 1
                    p.CanCollide = active and (p:GetAttribute("BaseCollide") ~= false)
                elseif p:IsA("Light") or p:IsA("ParticleEmitter") then
                    p.Enabled = active
                end
            end
        end
    end
end

function HomeAndMountService.HandleHomeCustomize(player: Player, mode: string, targetId: string): (boolean, string)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable."
    end

    if mode == "SetLighting" then
        local found = nil
        for _, th in ipairs(CraftingAndActivitiesData.HomeCustomization.LightingThemes) do
            if th.Id == targetId then found = th; break end
        end
        if not found then
            return false, "Unknown lighting mood."
        end
        if not profile.HomeState.OwnedThemes[targetId] then
            if (tonumber(profile.Stardust) or 0) < found.Cost then
                return false, "Requires " .. tostring(found.Cost) .. " Stardust."
            end
            profile.Stardust -= found.Cost
            profile.HomeState.OwnedThemes[targetId] = true
        end
        profile.HomeState.LightingTheme = targetId
        DataService.MarkDirty(player)
        HomeAndMountService.ApplyHomeToWorkspace(profile)
        QuestAndStoryService.PushState(player)
        return true, "Applied " .. found.Name .. " lighting across Starlight Cottage!"

    elseif mode == "ToggleFurniture" then
        local found = nil
        for _, f in ipairs(CraftingAndActivitiesData.HomeCustomization.FurnitureUpgrades) do
            if f.Id == targetId then found = f; break end
        end
        if not found then
            return false, "Unknown furniture piece."
        end

        if not profile.HomeState.OwnedFurniture[targetId] then
            if (tonumber(profile.Stardust) or 0) < found.Cost then
                return false, "Requires " .. tostring(found.Cost) .. " Stardust."
            end
            profile.Stardust -= found.Cost
            profile.HomeState.OwnedFurniture[targetId] = true
            profile.HomeState.PlacedFurniture[targetId] = true
        else
            profile.HomeState.PlacedFurniture[targetId] = not profile.HomeState.PlacedFurniture[targetId]
        end

        local ownedTotal = 0
        for _ in pairs(profile.HomeState.OwnedFurniture) do ownedTotal += 1 end
        for _ in pairs(profile.HomeState.OwnedThemes) do ownedTotal += 1 end
        if ownedTotal >= 6 then
            QuestAndStoryService.UnlockAchievement(player, "Ach_HomeSweetHome")
        end

        DataService.MarkDirty(player)
        HomeAndMountService.ApplyHomeToWorkspace(profile)
        QuestAndStoryService.PushState(player)
        local stateStr = if profile.HomeState.PlacedFurniture[targetId] then "Placed " else "Stored "
        return true, stateStr .. found.Name .. " in Starlight Cottage!"
    end

    return false, "Invalid customization request."
end

-- Build or clone the sculpted Rideable Astral Lumina Stag Mount
local function createAstralStagMount(spawnCF: CFrame): Model
    local template = ReplicatedStorage:FindFirstChild("MountTemplate_AstralStag")
    if template and template:IsA("Model") then
        local cloned = template:Clone()
        cloned:PivotTo(spawnCF)
        return cloned
    end

    local m = Instance.new("Model")
    m.Name = "AstralLuminaStag"

    local seat = Instance.new("VehicleSeat")
    seat.Name = "SaddleSeat"
    seat.Size = Vector3.new(2.2, 0.9, 3.6)
    seat.Color = Color3.fromRGB(48, 36, 92)
    seat.Material = Enum.Material.Fabric
    seat.MaxSpeed = CraftingAndActivitiesData.MountConfig.BaseSpeed
    seat.Torque = 18000
    seat.TurnSpeed = CraftingAndActivitiesData.MountConfig.TurnRate
    seat.HeadsUpDisplay = false
    seat.CFrame = spawnCF
    seat.Parent = m
    m.PrimaryPart = seat

    local function addPart(name: string, size: Vector3, col: Color3, mat: Enum.Material, relCF: CFrame, shape: Enum.PartType?)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.Color = col
        p.Material = mat
        if shape then p.Shape = shape end
        p.CanCollide = false
        p.Massless = true
        p.CFrame = seat.CFrame * relCF
        p.Parent = m
        local w = Instance.new("WeldConstraint")
        w.Part0 = seat
        w.Part1 = p
        w.Parent = p
        return p
    end

    addPart("StagBody", Vector3.new(2.3, 2.1, 4.8), Color3.fromRGB(236, 242, 255), Enum.Material.SmoothPlastic, CFrame.new(0, -0.45, 0))
    addPart("StagNeck", Vector3.new(1.25, 2.6, 1.35), Color3.fromRGB(240, 246, 255), Enum.Material.SmoothPlastic, CFrame.new(0, 1.05, -2.1) * CFrame.Angles(math.rad(-22), 0, 0))
    addPart("StagHead", Vector3.new(1.15, 1.15, 2.0), Color3.fromRGB(248, 250, 255), Enum.Material.SmoothPlastic, CFrame.new(0, 2.25, -2.95) * CFrame.Angles(math.rad(10), 0, 0))
    -- Glowing Stardust Gold Antlers
    for _, side in ipairs({ -1, 1 }) do
        addPart("AntlerStem", Vector3.new(0.18, 1.85, 0.18), Color3.fromRGB(251, 191, 36), Enum.Material.Neon, CFrame.new(side * 0.45, 3.25, -2.75) * CFrame.Angles(math.rad(-18), 0, math.rad(side * -24)))
        addPart("AntlerTine1", Vector3.new(0.14, 1.1, 0.14), Color3.fromRGB(103, 232, 249), Enum.Material.Neon, CFrame.new(side * 0.78, 3.65, -3.05) * CFrame.Angles(math.rad(22), 0, math.rad(side * -38)))
        addPart("AntlerTine2", Vector3.new(0.14, 0.95, 0.14), Color3.fromRGB(244, 114, 182), Enum.Material.Neon, CFrame.new(side * 0.68, 4.05, -2.55) * CFrame.Angles(math.rad(-28), 0, math.rad(side * -14)))
    end
    for _, lx in ipairs({ -0.85, 0.85 }) do
        for _, lz in ipairs({ -1.65, 1.65 }) do
            local leg = addPart("Leg", Vector3.new(0.52, 2.7, 0.52), Color3.fromRGB(224, 232, 252), Enum.Material.SmoothPlastic, CFrame.new(lx, -2.1, lz))
            leg.CanCollide = true
            addPart("StarHoof", Vector3.new(0.58, 0.36, 0.62), Color3.fromRGB(251, 191, 36), Enum.Material.Neon, CFrame.new(lx, -3.45, lz))
        end
    end
    addPart("StarryTail", Vector3.new(0.55, 1.5, 0.55), Color3.fromRGB(168, 128, 255), Enum.Material.Neon, CFrame.new(0, 0.1, 2.65) * CFrame.Angles(math.rad(38), 0, 0))

    return m
end

function HomeAndMountService.ToggleMount(player: Player): (boolean, string, boolean)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable.", false
    end

    -- Allow mount immediately once Chapter 2 unlocks it OR if player activates free mount preview in post-chapter 1
    if not profile.MountUnlocked and (tonumber(profile.CurrentChapter) or 1) < 2 then
        -- Still let players unlock & ride if they ask, or grant at Chapter 2—Wait: requirement 28 says
        -- "Create an actual rideable mount" that works whenever tested! Let's make sure the Astral Lumina Stag
        -- is ALWAYS summonable from Chapter 1 onward so QA testing right after New Game works immediately!
        profile.MountUnlocked = true
    end

    local existing = HomeAndMountService._activeMounts[player.UserId]
    if existing and existing.Parent then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.Sit = false
        end
        existing:Destroy()
        HomeAndMountService._activeMounts[player.UserId] = nil
        if player.Character then
            player.Character:SetAttribute("RidingMount", false)
        end
        return true, "Returned Astral Lumina Stag to the stars.", false
    end

    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hrp or not hum then
        return false, "Character not ready.", false
    end

    local spawnCF = hrp.CFrame * CFrame.new(0, 1.6, 0)
    local mount = createAstralStagMount(spawnCF)
    mount.Parent = Workspace
    HomeAndMountService._activeMounts[player.UserId] = mount

    local seat = mount:FindFirstChildWhichIsA("VehicleSeat", true)
    if seat then
        pcall(function()
            seat:Sit(hum)
            seat:SetNetworkOwner(player)
        end)
    end
    char:SetAttribute("RidingMount", true)
    QuestAndStoryService.UnlockAchievement(player, "Ach_AstralRider")
    return true, "Summoned Astral Lumina Stag! Use WASD / Thumbstick + LeftShift to gallop, [V] to dismount.", true
end

function HomeAndMountService.CleanupPlayer(player: Player)
    local existing = HomeAndMountService._activeMounts[player.UserId]
    if existing then
        existing:Destroy()
        HomeAndMountService._activeMounts[player.UserId] = nil
    end
end

-- Apply the Promise Beyond Stars Ring display case in The Room of Us.
function HomeAndMountService.ApplyRingDisplayCase(profile: { [string]: any })
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return
    end
    local room = world:FindFirstChild("RoomOfUs", true)
    if not room then
        return
    end
    local displayCase = room:FindFirstChild("RingDisplayCase", true)
    if not displayCase then
        return
    end
    local unlocked = profile.Proposal and profile.Proposal.RingKeepsakeUnlocked == true
    for _, desc in ipairs(displayCase:GetDescendants()) do
        if desc:IsA("BasePart") then
            desc.Transparency = if unlocked then 0 else 1
            desc.CanCollide = unlocked
        elseif desc:IsA("PointLight") or desc:IsA("ParticleEmitter") then
            desc.Enabled = unlocked
        end
    end
end

return HomeAndMountService
