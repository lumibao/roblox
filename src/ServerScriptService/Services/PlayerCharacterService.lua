--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Protagonist Character Appearance, Nameplate, Outfit, Hair, & Attribute Service
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local WorldData = require(Shared:WaitForChild("WorldData"))
local RemoteProtocol = require(Shared:WaitForChild("RemoteProtocol"))

local PlayerCharacterService = {}

local function findOptionById(list: { any }, id: string): any
    for _, item in ipairs(list) do
        if item.Id == id then
            return item
        end
    end
    return list[1]
end

local function attachWeld(part0: BasePart, part1: BasePart, offset: CFrame)
    part1.Anchored = false
    part1.CanCollide = false
    part1.Massless = true
    part1.CFrame = part0.CFrame * offset
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = part0
    weld.Part1 = part1
    weld.Parent = part1
end

local function makeSculptPart(name: string, size: Vector3, color: Color3, mat: Enum.Material, meshType: Enum.MeshType?): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = mat
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.CastShadow = true
    if meshType then
        local m = Instance.new("SpecialMesh")
        m.MeshType = meshType
        m.Parent = p
    end
    return p
end

function PlayerCharacterService.ValidateAndApplyCustomization(
    profile: { [string]: any },
    payload: { [string]: any }
): { [string]: any }
    local cust = profile.Customization
    if type(payload) ~= "table" then
        return cust
    end

    cust.CharacterName = RemoteProtocol.SanitizeString(payload.CharacterName, 22, cust.CharacterName or "Starlight")
    cust.HairStyle = findOptionById(ThemeConfig.CustomizationOptions.HairStyles, tostring(payload.HairStyle or cust.HairStyle)).Id
    cust.HairColor = findOptionById(ThemeConfig.CustomizationOptions.HairColors, tostring(payload.HairColor or cust.HairColor)).Id
    cust.OutfitPalette = findOptionById(ThemeConfig.CustomizationOptions.OutfitPalettes, tostring(payload.OutfitPalette or cust.OutfitPalette)).Id
    cust.EyeColor = findOptionById(ThemeConfig.CustomizationOptions.EyeColors, tostring(payload.EyeColor or cust.EyeColor)).Id
    cust.Accessory = findOptionById(ThemeConfig.CustomizationOptions.Accessories, tostring(payload.Accessory or cust.Accessory)).Id
    cust.SkinTone = findOptionById(ThemeConfig.CustomizationOptions.SkinTones, tostring(payload.SkinTone or cust.SkinTone)).Id
    return cust
end

function PlayerCharacterService.ApplyToCharacter(player: Player, character: Model, profile: { [string]: any })
    local humanoid = character:WaitForChild("Humanoid", 8) :: Humanoid?
    local head = character:WaitForChild("Head", 8) :: BasePart?
    local upperTorso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
    local lowerTorso = character:FindFirstChild("LowerTorso") :: BasePart?
    if not humanoid or not head or not upperTorso then
        return
    end

    local cust = profile.Customization
    local hairColorDef = findOptionById(ThemeConfig.CustomizationOptions.HairColors, cust.HairColor)
    local outfitDef = findOptionById(ThemeConfig.CustomizationOptions.OutfitPalettes, cust.OutfitPalette)
    local eyeDef = findOptionById(ThemeConfig.CustomizationOptions.EyeColors, cust.EyeColor)
    local skinDef = findOptionById(ThemeConfig.CustomizationOptions.SkinTones, cust.SkinTone)

    humanoid.DisplayName = cust.CharacterName
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    character:SetAttribute("AsteriaProtagonistName", cust.CharacterName)
    character:SetAttribute("AsteriaEyeColor", eyeDef.Color)

    -- Remove previous Asteria visual dress-up folder
    local oldFolder = character:FindFirstChild("AsteriaAttire")
    if oldFolder then
        oldFolder:Destroy()
    end

    local attire = Instance.new("Folder")
    attire.Name = "AsteriaAttire"
    attire.Parent = character

    -- Apply body tones & anime RPG tunic coloring cleanly
    for _, desc in ipairs(character:GetDescendants()) do
        if desc:IsA("BasePart") and desc.Parent == character then
            local n = desc.Name
            if n == "Head" or n == "LeftHand" or n == "RightHand" then
                desc.Color = skinDef.Color
            elseif n == "UpperTorso" or n == "Torso" then
                desc.Color = outfitDef.Primary
            elseif n == "LowerTorso" or string.find(n, "UpperLeg") then
                desc.Color = outfitDef.Secondary
            elseif string.find(n, "UpperArm") or string.find(n, "LowerArm") then
                desc.Color = outfitDef.Primary
            elseif string.find(n, "LowerLeg") or string.find(n, "Foot") then
                desc.Color = Color3.fromRGB(36, 32, 56)
            end
        end
    end

    -- Sculpted Anime Hair Style
    local crown = makeSculptPart("HairCrown", Vector3.new(1.38, 0.95, 1.42), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
    crown.Parent = attire
    attachWeld(head, crown, CFrame.new(0, 0.28, 0.04))

    local bangsL = makeSculptPart("HairBangsL", Vector3.new(0.55, 0.58, 0.35), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
    bangsL.Parent = attire
    attachWeld(head, bangsL, CFrame.new(-0.34, 0.22, -0.52) * CFrame.Angles(0, 0, math.rad(16)))

    local bangsR = makeSculptPart("HairBangsR", Vector3.new(0.55, 0.58, 0.35), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
    bangsR.Parent = attire
    attachWeld(head, bangsR, CFrame.new(0.34, 0.22, -0.52) * CFrame.Angles(0, 0, math.rad(-16)))

    if cust.HairStyle == "StarlightLong" then
        for i = -1, 1 do
            local lock = makeSculptPart("LongWave_" .. tostring(i), Vector3.new(0.52, 1.95, 0.42), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
            lock.Parent = attire
            attachWeld(head, lock, CFrame.new(i * 0.36, -0.68, 0.54) * CFrame.Angles(math.rad(10), 0, math.rad(i * -5)))
        end
    elseif cust.HairStyle == "SakuraTwin" then
        for _, side in ipairs({ -1, 1 }) do
            local tail = makeSculptPart("TwinTail", Vector3.new(0.46, 1.75, 0.46), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
            tail.Parent = attire
            attachWeld(head, tail, CFrame.new(side * 0.78, -0.35, 0.18) * CFrame.Angles(math.rad(8), 0, math.rad(side * -18)))
            local bow = makeSculptPart("RibbonBow", Vector3.new(0.34, 0.22, 0.24), outfitDef.Secondary, Enum.Material.Fabric)
            bow.Parent = attire
            attachWeld(head, bow, CFrame.new(side * 0.68, 0.32, 0.16))
        end
    elseif cust.HairStyle == "CelestialBraid" then
        for step = 1, 4 do
            local seg = makeSculptPart("BraidSeg", Vector3.new(0.42 - step * 0.04, 0.46, 0.38), hairColorDef.Color, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
            seg.Parent = attire
            attachWeld(head, seg, CFrame.new(0.15, 0.1 - step * 0.38, 0.62 + step * 0.04))
        end
    end

    -- Anime Eyes & Expressive Blush Rig Parts (driven by AnimationController expressions!)
    for _, side in ipairs({ -1, 1 }) do
        local iris = makeSculptPart(side < 0 and "IrisL" or "IrisR", Vector3.new(0.18, 0.22, 0.08), eyeDef.Color, Enum.Material.Neon, Enum.MeshType.Sphere)
        iris.Parent = attire
        attachWeld(head, iris, CFrame.new(side * 0.23, 0.02, -0.58))

        local catchlight = makeSculptPart("StarHighlight", Vector3.new(0.06, 0.06, 0.09), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.MeshType.Sphere)
        catchlight.Parent = attire
        attachWeld(head, catchlight, CFrame.new(side * 0.20, 0.07, -0.60))

        local blush = makeSculptPart(side < 0 and "BlushL" or "BlushR", Vector3.new(0.20, 0.09, 0.07), ThemeConfig.Colors.AuroraPink, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
        blush.Transparency = 0.65
        blush.Parent = attire
        attachWeld(head, blush, CFrame.new(side * 0.32, -0.11, -0.56))
    end

    -- Outfit Cloak Mantle, Gold Trim Collar, & Flowing Skirt/Coat Panels
    local collar = makeSculptPart("AstralCollar", Vector3.new(2.18, 0.36, 1.24), outfitDef.Trim, Enum.Material.Foil)
    collar.Parent = attire
    attachWeld(upperTorso, collar, CFrame.new(0, 0.78, 0))

    local cape = makeSculptPart("TravelerCape", Vector3.new(2.05, 2.35, 0.16), outfitDef.Primary, Enum.Material.Fabric)
    cape.Parent = attire
    attachWeld(upperTorso, cape, CFrame.new(0, -0.45, 0.64) * CFrame.Angles(math.rad(11), 0, 0))

    local capeTrim = makeSculptPart("CapeGoldHem", Vector3.new(2.08, 0.14, 0.18), outfitDef.Trim, Enum.Material.Neon)
    capeTrim.Parent = attire
    attachWeld(upperTorso, capeTrim, CFrame.new(0, -1.58, 0.86) * CFrame.Angles(math.rad(11), 0, 0))

    if lowerTorso then
        for pIdx = 0, 5 do
            local ang = math.rad(pIdx * 60)
            local pleat = makeSculptPart("SkirtPleat", Vector3.new(0.86, 1.15, 0.18), pIdx % 2 == 0 and outfitDef.Secondary or outfitDef.Primary, Enum.Material.Fabric)
            pleat.Parent = attire
            attachWeld(lowerTorso, pleat, CFrame.Angles(0, ang, 0) * CFrame.new(0, -0.45, -0.66) * CFrame.Angles(math.rad(-14), 0, 0))
        end
    end

    -- Optional Hair Accessory
    if cust.Accessory == "PurpleTulipPin" then
        local tulip = makeSculptPart("TulipPin", Vector3.new(0.28, 0.32, 0.28), Color3.fromRGB(162, 88, 242), Enum.Material.Neon, Enum.MeshType.Sphere)
        tulip.Parent = attire
        attachWeld(head, tulip, CFrame.new(-0.56, 0.38, -0.28) * CFrame.Angles(0, 0, math.rad(24)))
    elseif cust.Accessory == "StarlightHalo" then
        local halo = makeSculptPart("StarHalo", Vector3.new(1.55, 0.08, 1.55), ThemeConfig.Colors.StardustGold, Enum.Material.Neon, Enum.MeshType.Cylinder)
        halo.Parent = attire
        attachWeld(head, halo, CFrame.new(0, 0.92, 0) * CFrame.Angles(0, 0, math.rad(90)))
    elseif cust.Accessory == "LunarRibbon" then
        local rib = makeSculptPart("AuroraRibbon", Vector3.new(0.45, 0.28, 0.22), ThemeConfig.Colors.AuroraPink, Enum.Material.Neon)
        rib.Parent = attire
        attachWeld(head, rib, CFrame.new(0.54, 0.38, -0.18) * CFrame.Angles(0, math.rad(-20), math.rad(-18)))
    end

    -- Overhead Protagonist Anime Nameplate
    local bg = Instance.new("BillboardGui")
    bg.Name = "ProtagonistTag"
    bg.Size = UDim2.fromOffset(200, 46)
    bg.StudsOffset = Vector3.new(0, 2.8, 0)
    bg.MaxDistance = 48
    bg.AlwaysOnTop = false
    bg.Parent = head

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.fromScale(1, 0.6)
    nameLbl.Font = ThemeConfig.Fonts.Title
    nameLbl.TextSize = 16
    nameLbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
    nameLbl.TextStrokeColor3 = ThemeConfig.Colors.DeepSpaceNavy
    nameLbl.TextStrokeTransparency = 0.25
    nameLbl.Text = cust.CharacterName
    nameLbl.Parent = bg

    local subLbl = Instance.new("TextLabel")
    subLbl.BackgroundTransparency = 1
    subLbl.Position = UDim2.fromScale(0, 0.58)
    subLbl.Size = UDim2.fromScale(1, 0.42)
    subLbl.Font = ThemeConfig.Fonts.Medium
    subLbl.TextSize = 11
    subLbl.TextColor3 = ThemeConfig.Colors.StardustGold
    subLbl.TextStrokeTransparency = 0.4
    subLbl.Text = "✦ Star of Asteria ✦"
    subLbl.Parent = bg
end

function PlayerCharacterService.TeleportToRegion(character: Model?, regionId: string, useFastTravelPad: boolean?)
    if not character then
        return
    end
    local region = WorldData.Regions[regionId] or WorldData.Regions.ForgottenGarden
    local targetCF = if useFastTravelPad then region.FastTravelCFrame else region.SpawnCFrame
    character:PivotTo(targetCF + Vector3.new(0, 2.5, 0))
end

return PlayerCharacterService
