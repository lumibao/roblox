--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Premium UI System:
    - Animated 3D Orbiting Main Menu (New Game, Continue, Appearance, Cinematics, Settings)
    - Protagonist Name & Appearance Customization Studio
    - Responsive Main HUD (PC, Mobile Touch Actions, & Gamepad Shortcuts)
    - Anime RPG Branching Dialogue Overlay
    - Interactive Constellation World Map & Server-Validated Fast Travel
    - Quest Journal (Chapters 1–10, Side Quests, Endless Expeditions, Cinematics Replay)
    - Categorized Inventory & Dish Buffs
    - Achievements & Collection Codex (Fish, Flora, Lore, Saved Photo Album)
    - Settings (Music / Ambience / SFX Volume Sliders, Particle Density, Manual Save) & Pause Menu
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local WorldData = require(Shared:WaitForChild("WorldData"))
local StoryData = require(Shared:WaitForChild("StoryData"))
local DialogueData = require(Shared:WaitForChild("DialogueData"))
local ItemData = require(Shared:WaitForChild("ItemData"))
local AchievementData = require(Shared:WaitForChild("AchievementData"))
local DiscoveryData = require(Shared:WaitForChild("DiscoveryData"))
local ExpeditionData = require(Shared:WaitForChild("ExpeditionData"))
local ExpeditionJournal = require(Shared:WaitForChild("ExpeditionJournal"))
local AbilityData = require(Shared:WaitForChild("AbilityData"))
local StargazingData = require(Shared:WaitForChild("StargazingData"))
local CinematicData = require(Shared:WaitForChild("CinematicData"))

local Controllers = script.Parent.Parent:WaitForChild("Controllers")
local AudioController = require(Controllers:WaitForChild("AudioController"))
local PlayerMovementController = require(Controllers:WaitForChild("PlayerMovementController"))
local CinematicController = require(Controllers:WaitForChild("CinematicController"))
local PhotographyController = require(Controllers:WaitForChild("PhotographyController"))
local ProposalDirector = require(Controllers:WaitForChild("ProposalDirector"))
local WeatherVisualController = require(Controllers:WaitForChild("WeatherVisualController"))

local AnniversaryUI = require(script.Parent:WaitForChild("AnniversaryUI"))
local ActivityModalsUI = require(script.Parent:WaitForChild("ActivityModalsUI"))

local MasterUIController = {}
MasterUIController.Profile = nil :: { [string]: any }?
MasterUIController._screenGui = nil :: ScreenGui?
MasterUIController._hudRoot = nil :: Frame?
MasterUIController._mainMenuFrame = nil :: Frame?
MasterUIController._activeWindow = nil :: Frame?
MasterUIController._remotes = nil :: Folder?
MasterUIController._inTitleMenu = true

function MasterUIController.ShowToast(message: string, titleOverride: string?)
    local gui = MasterUIController._screenGui
    if not gui then return end

    local stack = gui:FindFirstChild("ToastStack") :: Frame?
    if not stack then
        local created = Instance.new("Frame")
        created.Name = "ToastStack"
        created.AnchorPoint = Vector2.new(0.5, 0)
        created.Position = UDim2.new(0.5, 0, 0, 18)
        created.Size = UDim2.fromOffset(440, 220)
        created.BackgroundTransparency = 1
        created.ZIndex = 120
        created.Parent = gui
        local ul = Instance.new("UIListLayout")
        ul.Padding = UDim.new(0, 6)
        ul.HorizontalAlignment = Enum.HorizontalAlignment.Center
        ul.Parent = created
        stack = created
    end

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(420, 52)
    card.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    card.BackgroundTransparency = 0.08
    card.ZIndex = 121
    card.Parent = stack
    Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium
    local st = Instance.new("UIStroke")
    st.Color = ThemeConfig.Colors.StardustGold
    st.Thickness = 1.4
    st.Parent = card

    local txt = Instance.new("TextLabel")
    txt.Position = UDim2.fromOffset(16, 4)
    txt.Size = UDim2.new(1, -32, 1, -8)
    txt.BackgroundTransparency = 1
    txt.TextWrapped = true
    txt.Font = ThemeConfig.Fonts.Heading
    txt.TextSize = 13
    txt.TextColor3 = ThemeConfig.Colors.StarlightWhite
    txt.Text = if titleOverride then (titleOverride .. " — " .. message) else ("✦ " .. message)
    txt.ZIndex = 122
    txt.Parent = card

    task.delay(3.8, function()
        if card.Parent then
            local tw = TweenService:Create(card, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
            TweenService:Create(txt, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
            tw:Play()
            tw.Completed:Wait()
            card:Destroy()
        end
    end)
end

local function closeActiveWindow()
    if MasterUIController._activeWindow then
        MasterUIController._activeWindow:Destroy()
        MasterUIController._activeWindow = nil
    end
end

local function createWindowFrame(titleText: string, w: number, h: number): Frame
    closeActiveWindow()
    local gui = MasterUIController._screenGui :: ScreenGui

    local win = Instance.new("Frame")
    win.Name = "AsteriaWindow"
    win.AnchorPoint = Vector2.new(0.5, 0.5)
    win.Position = UDim2.fromScale(0.5, 0.52)
    win.Size = UDim2.fromOffset(w, h)
    win.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    win.BackgroundTransparency = 0.04
    win.ZIndex = 50
    win.Parent = gui
    local fit = Instance.new("UIScale")
    fit.Parent = win
    local function fitWindow()
        fit.Scale = math.min(1, (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.X or w) * .92 / w, (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y or h) * .84 / h)
    end
    if Workspace.CurrentCamera then
        local connection = Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitWindow)
        win.Destroying:Connect(function() connection:Disconnect() end)
    end
    fitWindow()
    Instance.new("UICorner", win).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge
    local st = Instance.new("UIStroke")
    st.Color = ThemeConfig.Colors.NebulaViolet
    st.Thickness = 1.8
    st.Parent = win

    TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = UDim2.fromScale(0.5, 0.5),
    }):Play()

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 52)
    header.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    header.ZIndex = 51
    header.Parent = win
    Instance.new("UICorner", header).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(22, 0)
    lbl.Size = UDim2.new(1, -110, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = ThemeConfig.Fonts.Title
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextSize = 18
    lbl.TextColor3 = ThemeConfig.Colors.StardustGold
    lbl.Text = "✦  " .. titleText
    lbl.ZIndex = 52
    lbl.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.AnchorPoint = Vector2.new(1, 0.5)
    closeBtn.Position = UDim2.new(1, -14, 0.5, 0)
    closeBtn.Size = UDim2.fromOffset(78, 34)
    closeBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    closeBtn.Font = ThemeConfig.Fonts.Heading
    closeBtn.TextSize = 13
    closeBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    closeBtn.Text = "Close ✕"
    closeBtn.ZIndex = 53
    closeBtn.Parent = header
    Instance.new("UICorner", closeBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    closeBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        closeActiveWindow()
    end)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Position = UDim2.fromOffset(20, 62)
    body.Size = UDim2.new(1, -40, 1, -78)
    body.BackgroundTransparency = 1
    body.ZIndex = 51
    body.Parent = win

    MasterUIController._activeWindow = win
    return body
end

-- ============================================================================
-- 1. CHARACTER CUSTOMIZATION STUDIO (Works both from Main Menu & Tailor Mirror)
-- ============================================================================
function MasterUIController.OpenCustomizationWindow(onSavedCallback: (({ [string]: any }) -> ())?)
    local profile = MasterUIController.Profile
    if not profile then return end
    local working = table.clone(profile.Customization)

    local body = createWindowFrame("Protagonist Name & Appearance Studio", 680, 470)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.fromOffset(180, 36)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = ThemeConfig.Fonts.Heading
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextSize = 14
    nameLbl.TextColor3 = ThemeConfig.Colors.MistSilver
    nameLbl.Text = "Protagonist Name:"
    nameLbl.ZIndex = 52
    nameLbl.Parent = body

    local nameInput = Instance.new("TextBox")
    nameInput.Position = UDim2.fromOffset(180, 0)
    nameInput.Size = UDim2.fromOffset(290, 36)
    nameInput.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    nameInput.Font = ThemeConfig.Fonts.Title
    nameInput.TextSize = 16
    nameInput.TextColor3 = ThemeConfig.Colors.StarlightWhite
    nameInput.Text = tostring(working.CharacterName or "Starlight")
    nameInput.ClearTextOnFocus = false
    nameInput.ZIndex = 52
    nameInput.Parent = body
    Instance.new("UICorner", nameInput).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local selectors = {
        { Key = "HairStyle", Label = "Hair Style", List = ThemeConfig.CustomizationOptions.HairStyles },
        { Key = "HairColor", Label = "Hair Color", List = ThemeConfig.CustomizationOptions.HairColors },
        { Key = "OutfitPalette", Label = "Attire & Cloak", List = ThemeConfig.CustomizationOptions.OutfitPalettes },
        { Key = "EyeColor", Label = "Starlight Eyes", List = ThemeConfig.CustomizationOptions.EyeColors },
        { Key = "Accessory", Label = "Keepsake Hairpin", List = ThemeConfig.CustomizationOptions.Accessories },
        { Key = "SkinTone", Label = "Complexion", List = ThemeConfig.CustomizationOptions.SkinTones },
    }

    for idx, sel in ipairs(selectors) do
        local y = 48 + (idx - 1) * 46
        local rowLbl = Instance.new("TextLabel")
        rowLbl.Position = UDim2.fromOffset(0, y)
        rowLbl.Size = UDim2.fromOffset(170, 36)
        rowLbl.BackgroundTransparency = 1
        rowLbl.Font = ThemeConfig.Fonts.Heading
        rowLbl.TextXAlignment = Enum.TextXAlignment.Left
        rowLbl.TextSize = 14
        rowLbl.TextColor3 = ThemeConfig.Colors.MistSilver
        rowLbl.Text = sel.Label .. ":"
        rowLbl.ZIndex = 52
        rowLbl.Parent = body

        local curIdx = 1
        for i, item in ipairs(sel.List) do
            if item.Id == working[sel.Key] then curIdx = i; break end
        end

        local cycleBtn = Instance.new("TextButton")
        cycleBtn.Position = UDim2.fromOffset(180, y)
        cycleBtn.Size = UDim2.fromOffset(440, 36)
        cycleBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        cycleBtn.Font = ThemeConfig.Fonts.Heading
        cycleBtn.TextSize = 14
        cycleBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
        cycleBtn.Text = "‹   " .. sel.List[curIdx].Label .. "   ›"
        cycleBtn.ZIndex = 52
        cycleBtn.Parent = body
        Instance.new("UICorner", cycleBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        cycleBtn.Activated:Connect(function()
            AudioController.PlayUIClick()
            curIdx = (curIdx % #sel.List) + 1
            working[sel.Key] = sel.List[curIdx].Id
            cycleBtn.Text = "‹   " .. sel.List[curIdx].Label .. "   ›"
        end)
    end

    local applyBtn = Instance.new("TextButton")
    applyBtn.AnchorPoint = Vector2.new(0.5, 1)
    applyBtn.Position = UDim2.new(0.5, 0, 1, -4)
    applyBtn.Size = UDim2.fromOffset(280, 44)
    applyBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    applyBtn.Font = ThemeConfig.Fonts.Title
    applyBtn.TextSize = 15
    applyBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    applyBtn.Text = "✦ Save Protagonist Appearance"
    applyBtn.ZIndex = 53
    applyBtn.Parent = body
    Instance.new("UICorner", applyBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium

    applyBtn.Activated:Connect(function()
        AudioController.PlayChimeChord({ 0, 4, 7, 12 })
        working.CharacterName = nameInput.Text
        local rf = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("UpdateCustomization") :: RemoteFunction?
        if rf then
            local ok, updated = rf:InvokeServer(working)
            if ok and type(updated) == "table" and MasterUIController.Profile then
                MasterUIController.Profile.Customization = updated
            end
        end
        closeActiveWindow()
        MasterUIController.ShowToast("Updated appearance for " .. tostring(working.CharacterName) .. "!")
        if onSavedCallback then
            onSavedCallback(working)
        end
    end)
end

-- ============================================================================
-- 2. INTERACTIVE CONSTELLATION WORLD MAP & SERVER-VALIDATED FAST TRAVEL [M]
-- ============================================================================
function MasterUIController.OpenWorldMapWindow()
    local profile = MasterUIController.Profile
    if not profile then return end
    local body = createWindowFrame("Constellation World Map & Fast Travel", 760, 480)

    local mapCanvas = Instance.new("Frame")
    mapCanvas.Size = UDim2.new(0.62, 0, 1, 0)
    mapCanvas.BackgroundColor3 = Color3.fromRGB(14, 18, 40)
    mapCanvas.ZIndex = 52
    mapCanvas.Parent = body
    Instance.new("UICorner", mapCanvas).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium
    local mst = Instance.new("UIStroke")
    mst.Color = ThemeConfig.Colors.TwilightPurple
    mst.Thickness = 1.4
    mst.Parent = mapCanvas

    local infoCard = Instance.new("Frame")
    infoCard.AnchorPoint = Vector2.new(1, 0)
    infoCard.Position = UDim2.fromScale(1, 0)
    infoCard.Size = UDim2.new(0.35, 0, 1, 0)
    infoCard.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    infoCard.ZIndex = 52
    infoCard.Parent = body
    Instance.new("UICorner", infoCard).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium

    local selTitle = Instance.new("TextLabel")
    selTitle.Position = UDim2.fromOffset(16, 16)
    selTitle.Size = UDim2.new(1, -32, 0, 28)
    selTitle.BackgroundTransparency = 1
    selTitle.Font = ThemeConfig.Fonts.Title
    selTitle.TextXAlignment = Enum.TextXAlignment.Left
    selTitle.TextWrapped = true
    selTitle.TextSize = 17
    selTitle.TextColor3 = ThemeConfig.Colors.StardustGold
    selTitle.ZIndex = 53
    selTitle.Parent = infoCard

    local selDesc = Instance.new("TextLabel")
    selDesc.Position = UDim2.fromOffset(16, 52)
    selDesc.Size = UDim2.new(1, -32, 0, 180)
    selDesc.BackgroundTransparency = 1
    selDesc.TextWrapped = true
    selDesc.Font = ThemeConfig.Fonts.Body
    selDesc.TextXAlignment = Enum.TextXAlignment.Left
    selDesc.TextYAlignment = Enum.TextYAlignment.Top
    selDesc.LineHeight = 1.25
    selDesc.TextSize = 13
    selDesc.TextColor3 = ThemeConfig.Colors.MistSilver
    selDesc.ZIndex = 53
    selDesc.Parent = infoCard

    local homeBtn = Instance.new("TextButton")
    homeBtn.AnchorPoint = Vector2.new(0.5, 1)
    homeBtn.Position = UDim2.new(0.5, 0, 1, -66)
    homeBtn.Size = UDim2.new(1, -32, 0, 40)
    homeBtn.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    homeBtn.Font = ThemeConfig.Fonts.Heading
    homeBtn.TextSize = 13
    homeBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    homeBtn.Text = "⌂ Return to Starlight Cottage"
    homeBtn.ZIndex = 53
    homeBtn.Parent = infoCard
    Instance.new("UICorner", homeBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local travelBtn = Instance.new("TextButton")
    travelBtn.AnchorPoint = Vector2.new(0.5, 1)
    travelBtn.Position = UDim2.new(0.5, 0, 1, -16)
    travelBtn.Size = UDim2.new(1, -32, 0, 42)
    travelBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    travelBtn.Font = ThemeConfig.Fonts.Title
    travelBtn.TextSize = 14
    travelBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    travelBtn.ZIndex = 53
    travelBtn.Parent = infoCard
    Instance.new("UICorner", travelBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local selectedRegionId = "ForgottenGarden"
    local rfTravel = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("FastTravel") :: RemoteFunction?

    local function selectRegion(regId: string)
        selectedRegionId = regId
        local r = WorldData.Regions[regId]
        local unlocked = profile.UnlockedRegions[regId] == true or (regId == "RoomOfUs" and profile.Anniversary and profile.Anniversary.RoomUnlocked)
        selTitle.Text = r.Name
        selDesc.Text = r.Subtitle .. "\n\n" .. r.Description
        travelBtn.Text = if unlocked then "✦ Fast Travel Now" else ("Locked (Chapter " .. tostring(r.RequiredChapter) .. ")")
        travelBtn.BackgroundColor3 = if unlocked then ThemeConfig.Colors.NebulaViolet else ThemeConfig.Colors.MutedSlate
    end

    for _, regId in ipairs(WorldData.RegionOrder) do
        local r = WorldData.Regions[regId]
        local unlocked = profile.UnlockedRegions[regId] == true or (regId == "RoomOfUs" and profile.Anniversary and profile.Anniversary.RoomUnlocked)
        if not r.Hidden or unlocked then
            local pin = Instance.new("TextButton")
            pin.AnchorPoint = Vector2.new(0.5, 0.5)
            pin.Position = UDim2.fromScale(r.MapPinUV.X, r.MapPinUV.Y)
            pin.Size = UDim2.fromOffset(132, 32)
            pin.BackgroundColor3 = if unlocked then ThemeConfig.Colors.TwilightPurple else Color3.fromRGB(32, 36, 56)
            pin.Font = ThemeConfig.Fonts.Heading
            pin.TextSize = 11
            pin.TextColor3 = if unlocked then ThemeConfig.Colors.StardustGold else ThemeConfig.Colors.MutedSlate
            pin.Text = (if unlocked then "✦ " else "🔒 ") .. r.Name
            pin.TextTruncate = Enum.TextTruncate.AtEnd
            pin.ZIndex = 54
            pin.Parent = mapCanvas
            Instance.new("UICorner", pin).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill
            local pst = Instance.new("UIStroke")
            pst.Color = if unlocked then ThemeConfig.Colors.StardustGold else ThemeConfig.Colors.MutedSlate
            pst.Thickness = 1.1
            pst.Parent = pin

            pin.Activated:Connect(function()
                AudioController.PlayUIClick()
                selectRegion(regId)
            end)
        end
    end

    homeBtn.Activated:Connect(function()
        if rfTravel then
            local ok, msg = rfTravel:InvokeServer("StarlightCottage")
            if ok then AudioController.PlayChimeChord({ 0, 4, 7, 12 }); closeActiveWindow() end
            if type(msg) == "string" then MasterUIController.ShowToast(msg) end
        end
    end)

    travelBtn.Activated:Connect(function()
        if rfTravel then
            local ok, msg = rfTravel:InvokeServer(selectedRegionId)
            if ok then
                AudioController.PlayChimeChord({ 0, 5, 9, 12 })
                closeActiveWindow()
            else
                AudioController.PlayUIClick()
            end
            if type(msg) == "string" then MasterUIController.ShowToast(msg) end
        end
    end)

    selectRegion(profile.LastRegion or "ForgottenGarden")
end

-- ============================================================================
-- 3. QUEST JOURNAL & CINEMATICS REPLAY [J]
-- ============================================================================
function MasterUIController.OpenQuestJournalWindow()
    local profile = MasterUIController.Profile
    if not profile then return end
    local body = createWindowFrame("Chronicle Quest Journal & Cinematics", 740, 470)

    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, 0, 0, 38)
    tabBar.BackgroundTransparency = 1
    tabBar.ZIndex = 52
    tabBar.Parent = body
    local tl = Instance.new("UIListLayout")
    tl.FillDirection = Enum.FillDirection.Horizontal
    tl.Padding = UDim.new(0, 8)
    tl.Parent = tabBar

    local scroll = Instance.new("ScrollingFrame")
    scroll.Position = UDim2.fromOffset(0, 46)
    scroll.Size = UDim2.new(1, 0, 1, -46)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.fromScale(0, 0)
    scroll.ZIndex = 52
    scroll.Parent = body

    local function clearScroll()
        for _, c in ipairs(scroll:GetChildren()) do
            c:Destroy()
        end
        local ul = Instance.new("UIListLayout")
        ul.Padding = UDim.new(0, 8)
        ul.Parent = scroll
    end

    local function renderMainStory()
        clearScroll()
        for _, ch in ipairs(StoryData.MainChapters) do
            local done = profile.CompletedChapters[ch.ChapterNumber] == true
            local isCurrent = (tonumber(profile.CurrentChapter) or 1) == ch.ChapterNumber
            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, -8, 0, if isCurrent then 156 else 72)
            card.BackgroundColor3 = if isCurrent then ThemeConfig.Colors.TwilightPurple else ThemeConfig.Colors.MidnightIndigo
            card.ZIndex = 53
            card.Parent = scroll
            Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            local badge = if done then "✓ COMPLETED" elseif isCurrent then "✦ ACTIVE CHAPTER" else "LOCKED"
            local t = Instance.new("TextLabel")
            t.Position = UDim2.fromOffset(14, 8)
            t.Size = UDim2.new(1, -160, 0, 22)
            t.BackgroundTransparency = 1
            t.Font = ThemeConfig.Fonts.Title
            t.TextXAlignment = Enum.TextXAlignment.Left
            t.TextSize = 15
            t.TextColor3 = if done then ThemeConfig.Colors.EmeraldBloom elseif isCurrent then ThemeConfig.Colors.StardustGold else ThemeConfig.Colors.MutedSlate
            t.Text = string.format("Chapter %d: %s  [%s]", ch.ChapterNumber, ch.Title, badge)
            t.ZIndex = 54
            t.Parent = card

            local syn = Instance.new("TextLabel")
            syn.Position = UDim2.fromOffset(14, 32)
            syn.Size = UDim2.new(1, -160, 0, 34)
            syn.BackgroundTransparency = 1
            syn.TextWrapped = true
            syn.Font = ThemeConfig.Fonts.Body
            syn.TextXAlignment = Enum.TextXAlignment.Left
            syn.TextSize = 12
            syn.TextColor3 = ThemeConfig.Colors.MistSilver
            syn.Text = ch.Synopsis
            syn.ZIndex = 54
            syn.Parent = card

            if isCurrent then
                local lines = {}
                for _, obj in ipairs(ch.Objectives) do
                    local prog = tonumber(profile.ChapterProgress[obj.Id]) or 0
                    local mark = if prog >= obj.RequiredCount then "✓" else "○"
                    table.insert(lines, string.format("%s %s (%d/%d)", mark, obj.Description, prog, obj.RequiredCount))
                end
                local objLbl = Instance.new("TextLabel")
                objLbl.Position = UDim2.fromOffset(18, 70)
                objLbl.Size = UDim2.new(1, -36, 0, 80)
                objLbl.BackgroundTransparency = 1
                objLbl.TextWrapped = true
                objLbl.Font = ThemeConfig.Fonts.Medium
                objLbl.TextXAlignment = Enum.TextXAlignment.Left
                objLbl.TextYAlignment = Enum.TextYAlignment.Top
                objLbl.TextSize = 12
                objLbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
                objLbl.Text = table.concat(lines, "\n")
                objLbl.ZIndex = 54
                objLbl.Parent = card
            end

            if profile.UnlockedCinematics and profile.UnlockedCinematics[ch.IntroCinematicId] then
                local replayBtn = Instance.new("TextButton")
                replayBtn.AnchorPoint = Vector2.new(1, 0)
                replayBtn.Position = UDim2.new(1, -12, 0, 12)
                replayBtn.Size = UDim2.fromOffset(132, 32)
                replayBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
                replayBtn.Font = ThemeConfig.Fonts.Heading
                replayBtn.TextSize = 12
                replayBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
                replayBtn.Text = "▶ Replay Scene"
                replayBtn.ZIndex = 55
                replayBtn.Parent = card
                Instance.new("UICorner", replayBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
                replayBtn.Activated:Connect(function()
                    closeActiveWindow()
                    CinematicController.PlayCinematic(ch.IntroCinematicId)
                end)
            end
        end
    end

    local function renderSideQuests()
        clearScroll()
        for _, sq in ipairs(StoryData.SideQuests) do
            if sq.Category ~= "Endless" or profile.EndlessModeUnlocked then
                local done = profile.CompletedSideQuests[sq.Id] == true
                local prog = tonumber(profile.SideQuestProgress[sq.Id]) or 0
                local card = Instance.new("Frame")
                card.Size = UDim2.new(1, -8, 0, 68)
                card.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
                card.ZIndex = 53
                card.Parent = scroll
                Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

                local t = Instance.new("TextLabel")
                t.Position = UDim2.fromOffset(14, 8)
                t.Size = UDim2.new(1, -28, 0, 22)
                t.BackgroundTransparency = 1
                t.Font = ThemeConfig.Fonts.Heading
                t.TextXAlignment = Enum.TextXAlignment.Left
                t.TextSize = 14
                t.TextColor3 = if done then ThemeConfig.Colors.EmeraldBloom else ThemeConfig.Colors.StardustGold
                t.Text = string.format("[%s] %s — %s (%d/%d)", sq.Category, sq.Title, if done then "Completed" else "In Progress", prog, sq.Objective.RequiredCount)
                t.ZIndex = 54
                t.Parent = card

                local d = Instance.new("TextLabel")
                d.Position = UDim2.fromOffset(14, 32)
                d.Size = UDim2.new(1, -28, 0, 28)
                d.BackgroundTransparency = 1
                d.TextWrapped = true
                d.Font = ThemeConfig.Fonts.Body
                d.TextXAlignment = Enum.TextXAlignment.Left
                d.TextSize = 12
                d.TextColor3 = ThemeConfig.Colors.MistSilver
                d.Text = sq.Description
                d.ZIndex = 54
                d.Parent = card
            end
        end
    end

    local function renderExpeditions()
        clearScroll()
        -- Use the latest server state each time this tab is selected.
        local current = MasterUIController.Profile or profile
        for _, route in ipairs(ExpeditionData) do
            local view = ExpeditionJournal.Describe(route, current)
            local region = WorldData.Regions[route.RegionId]
            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, -8, 0, 180)
            card.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            card.ZIndex = 53
            card.Parent = scroll
            Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            local heading = Instance.new("TextLabel")
            heading.Position = UDim2.fromOffset(14, 6)
            heading.Size = UDim2.new(1, -28, 0, 24)
            heading.BackgroundTransparency = 1
            heading.Font = ThemeConfig.Fonts.Heading
            heading.TextXAlignment = Enum.TextXAlignment.Left
            heading.TextSize = 14
            heading.TextColor3 = if view.Completed then ThemeConfig.Colors.EmeraldBloom else ThemeConfig.Colors.StardustGold
            heading.Text = route.Title .. " · " .. (if region then region.Name else route.RegionId)
            heading.ZIndex = 54
            heading.Parent = card

            local summary = Instance.new("TextLabel")
            summary.Position = UDim2.fromOffset(14, 30)
            summary.Size = UDim2.new(1, -28, 0, 35)
            summary.BackgroundTransparency = 1
            summary.TextWrapped = true
            summary.Font = ThemeConfig.Fonts.Body
            summary.TextXAlignment = Enum.TextXAlignment.Left
            summary.TextSize = 12
            summary.TextColor3 = ThemeConfig.Colors.MistSilver
            summary.Text = if view.Unlocked then route.Summary .. "  (" .. tostring(view.Visited) .. "/" .. tostring(#route.Steps) .. ")"
                else "Unlock this region to follow its trail."
            summary.ZIndex = 54
            summary.Parent = card

            for index, step in ipairs(view.Steps) do
                local button = Instance.new("TextButton")
                button.Position = UDim2.fromOffset(14, 66 + (index - 1) * 35)
                button.Size = UDim2.new(1, -28, 0, 31)
                button.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
                button.Font = ThemeConfig.Fonts.Body
                button.TextXAlignment = Enum.TextXAlignment.Left
                button.TextSize = 13
                button.TextColor3 = if step.State == "Visited" then ThemeConfig.Colors.StarlightWhite else ThemeConfig.Colors.MistSilver
                button.Text = "   " .. tostring(index) .. ". " .. step.Title .. "  ·  " .. step.State .. (if step.Text then "  [Read]" else "")
                button.ZIndex = 54
                button.Parent = card
                Instance.new("UICorner", button).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
                if step.Text then
                    button.Activated:Connect(function()
                        local gui = MasterUIController._screenGui
                        if gui then
                            closeActiveWindow()
                            ActivityModalsUI.OpenLoreBookModal(gui, route.Title .. " · " .. step.Title, step.Text)
                        end
                    end)
                end
            end
        end
    end

    local function renderConstellations()
        clearScroll()
        local current = MasterUIController.Profile or profile
        for _, site in ipairs(StargazingData) do
            local visited = current.Constellations and current.Constellations[site.Id] == true
            local region = WorldData.Regions[site.RegionId]
            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, -8, 0, if visited then 112 else 58)
            card.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            card.ZIndex = 53
            card.Parent = scroll
            Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
            local label = Instance.new("TextLabel")
            label.Position = UDim2.fromOffset(14, 8)
            label.Size = UDim2.new(1, -28, 1, -16)
            label.BackgroundTransparency = 1
            label.TextWrapped = true
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextYAlignment = Enum.TextYAlignment.Top
            label.Font = ThemeConfig.Fonts.Body
            label.TextSize = 14
            label.TextColor3 = if visited then ThemeConfig.Colors.StarlightWhite else ThemeConfig.Colors.MistSilver
            label.Text = if visited then "✦ " .. site.Title .. "\n" .. site.Story
                else "○ Unrecorded constellation · " .. (if region then region.Name else site.RegionId)
            label.ZIndex = 54
            label.Parent = card
        end
    end

    for _, tabInfo in ipairs({
        { Label = "Main Story", Fn = renderMainStory },
        { Label = "Side Quests", Fn = renderSideQuests },
        { Label = "Regional Trails", Fn = renderExpeditions },
        { Label = "Star Atlas", Fn = renderConstellations },
    }) do
        local tb = Instance.new("TextButton")
        tb.Size = UDim2.fromOffset(132, 34)
        tb.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        tb.Font = ThemeConfig.Fonts.Heading
        tb.TextSize = 13
        tb.TextColor3 = ThemeConfig.Colors.StarlightWhite
        tb.Text = tabInfo.Label
        tb.ZIndex = 53
        tb.Parent = tabBar
        Instance.new("UICorner", tb).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        tb.Activated:Connect(function()
            AudioController.PlayUIClick()
            tabInfo.Fn()
        end)
    end

    if profile.Proposal and profile.Proposal.ProposalCompleted then
        local replay = Instance.new("TextButton")
        replay.Size = UDim2.fromOffset(130, 34)
        replay.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
        replay.TextColor3 = ThemeConfig.Colors.StarlightWhite
        replay.Text = "✦ Replay Proposal"
        replay.Font = ThemeConfig.Fonts.Heading
        replay.TextSize = 12
        replay.ZIndex = 53
        replay.Parent = tabBar
        Instance.new("UICorner", replay)
        replay.Activated:Connect(function()
            closeActiveWindow()
            if MasterUIController._remotes then ProposalDirector.Play(MasterUIController._remotes, true) end
        end)
    end
    renderMainStory()
end

-- A compact spellbook uses the same touch-friendly window and server gateway.
function MasterUIController.OpenAbilityWindow()
    local profile = MasterUIController.Profile
    local remotes = MasterUIController._remotes
    if not profile or not remotes then return end
    local cast = remotes:FindFirstChild("CastAbility") :: RemoteFunction?
    if not cast then MasterUIController.ShowToast("Magic is unavailable."); return end
    local body = createWindowFrame("Celestial Spellbook", 560, 350)
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 10)
    list.Parent = body
    for _, ability in ipairs(AbilityData) do
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, 0, 0, 100)
        card.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        card.ZIndex = 53
        card.Parent = body
        Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        local label = Instance.new("TextLabel")
        label.Position = UDim2.fromOffset(12, 8)
        label.Size = UDim2.new(1, -130, 1, -16)
        label.BackgroundTransparency = 1
        label.TextWrapped = true
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.Font = ThemeConfig.Fonts.Body
        label.TextSize = 14
        label.TextColor3 = ThemeConfig.Colors.StarlightWhite
        label.Text = ability.Name .. "\n" .. ability.Description .. "\nCooldown: " .. tostring(ability.Cooldown) .. "s"
        label.ZIndex = 54
        label.Parent = card
        local button = Instance.new("TextButton")
        button.AnchorPoint = Vector2.new(1, 0.5)
        button.Position = UDim2.new(1, -12, 0.5, 0)
        button.Size = UDim2.fromOffset(102, 44)
        button.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
        button.TextColor3 = ThemeConfig.Colors.StarlightWhite
        button.Font = ThemeConfig.Fonts.Heading
        button.TextSize = 13
        button.Text = if (tonumber(profile.CurrentChapter) or 1) >= ability.Chapter then "Cast" else "Chapter " .. tostring(ability.Chapter)
        button.ZIndex = 54
        button.Parent = card
        Instance.new("UICorner", button).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        local pending = false
        button.Activated:Connect(function()
            if pending then return end
            pending = true
            local success, ok, message, seconds = pcall(function() return cast:InvokeServer(ability.Id) end)
            pending = false
            if not success then MasterUIController.ShowToast("Unable to cast; please try again."); return end
            if type(message) == "string" then MasterUIController.ShowToast(message) end
            if ok then AudioController.PlayChimeChord({0, 7, 12}) end
            if type(seconds) == "number" and seconds > 0 then
                local deadline = os.clock() + seconds
                task.spawn(function()
                    while button.Parent and os.clock() < deadline do
                        button.Text = tostring(math.ceil(deadline - os.clock())) .. "s"
                        task.wait(0.25)
                    end
                    if button.Parent then button.Text = "Cast" end
                end)
            end
        end)
    end
end

-- ============================================================================
-- 4. INVENTORY & USABLE DISHES WINDOW [I]
-- ============================================================================
function MasterUIController.OpenInventoryWindow()
    local profile = MasterUIController.Profile
    if not profile then return end
    local body = createWindowFrame("Starlight Satchel & Keepsake Inventory", 700, 450)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.fromScale(1, 1)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.fromScale(0, 0)
    scroll.ZIndex = 52
    scroll.Parent = body
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = scroll

    local rfUse = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("UseInventoryItem") :: RemoteFunction?

    for itemId, qty in pairs(profile.Inventory or {}) do
        local count = tonumber(qty) or 0
        if count > 0 then
            local def = ItemData[itemId]
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 56)
            row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            row.ZIndex = 53
            row.Parent = scroll
            Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            local nm = Instance.new("TextLabel")
            nm.Position = UDim2.fromOffset(14, 6)
            nm.Size = UDim2.new(1, -150, 0, 20)
            nm.BackgroundTransparency = 1
            nm.Font = ThemeConfig.Fonts.Heading
            nm.TextXAlignment = Enum.TextXAlignment.Left
            nm.TextSize = 14
            nm.TextColor3 = ThemeConfig.Colors.StardustGold
            nm.Text = string.format("%s  ×%d  [%s · %s]", def and def.Name or itemId, count, def and def.Category or "Item", def and def.Rarity or "Common")
            nm.ZIndex = 54
            nm.Parent = row

            local ds = Instance.new("TextLabel")
            ds.Position = UDim2.fromOffset(14, 27)
            ds.Size = UDim2.new(1, -150, 0, 24)
            ds.BackgroundTransparency = 1
            ds.TextWrapped = true
            ds.Font = ThemeConfig.Fonts.Body
            ds.TextXAlignment = Enum.TextXAlignment.Left
            ds.TextSize = 12
            ds.TextColor3 = ThemeConfig.Colors.MistSilver
            ds.Text = def and def.Description or ""
            ds.ZIndex = 54
            ds.Parent = row

            if def and def.Usable then
                local useBtn = Instance.new("TextButton")
                useBtn.AnchorPoint = Vector2.new(1, 0.5)
                useBtn.Position = UDim2.new(1, -12, 0.5, 0)
                useBtn.Size = UDim2.fromOffset(116, 34)
                useBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
                useBtn.Font = ThemeConfig.Fonts.Heading
                useBtn.TextSize = 13
                useBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
                useBtn.Text = "✦ Enjoy Dish"
                useBtn.ZIndex = 54
                useBtn.Parent = row
                Instance.new("UICorner", useBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

                useBtn.Activated:Connect(function()
                    if rfUse then
                        local ok, msg = rfUse:InvokeServer(itemId)
                        if ok then
                            AudioController.PlayChimeChord({ 0, 5, 9, 12 })
                            closeActiveWindow()
                        end
                        if type(msg) == "string" then MasterUIController.ShowToast(msg) end
                    end
                end)
            end
        end
    end
end

-- ============================================================================
-- 5. ACHIEVEMENTS & COLLECTION CODEX (Fish, Lore, & Photo Album) [K]
-- ============================================================================
function MasterUIController.OpenCodexAndAchievementsWindow()
    local profile = MasterUIController.Profile
    if not profile then return end
    local body = createWindowFrame("Achievements, Photo Album & Collection Journal", 740, 470)

    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, 0, 0, 36)
    tabBar.BackgroundTransparency = 1
    tabBar.ZIndex = 52
    tabBar.Parent = body
    local tl = Instance.new("UIListLayout")
    tl.FillDirection = Enum.FillDirection.Horizontal
    tl.Padding = UDim.new(0, 8)
    tl.Parent = tabBar

    local scroll = Instance.new("ScrollingFrame")
    scroll.Position = UDim2.fromOffset(0, 44)
    scroll.Size = UDim2.new(1, 0, 1, -44)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.fromScale(0, 0)
    scroll.ZIndex = 52
    scroll.Parent = body

    local function resetScroll()
        for _, c in ipairs(scroll:GetChildren()) do c:Destroy() end
        local ul = Instance.new("UIListLayout")
        ul.Padding = UDim.new(0, 6)
        ul.Parent = scroll
    end

    local function showAchievements()
        resetScroll()
        for _, ach in ipairs(AchievementData) do
            local unlocked = profile.Achievements and profile.Achievements[ach.Id] ~= nil
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 54)
            row.BackgroundColor3 = if unlocked then ThemeConfig.Colors.TwilightPurple else ThemeConfig.Colors.MidnightIndigo
            row.ZIndex = 53
            row.Parent = scroll
            Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            local lbl = Instance.new("TextLabel")
            lbl.Position = UDim2.fromOffset(14, 6)
            lbl.Size = UDim2.new(1, -28, 0, 20)
            lbl.BackgroundTransparency = 1
            lbl.Font = ThemeConfig.Fonts.Heading
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextSize = 14
            lbl.TextColor3 = if unlocked then ThemeConfig.Colors.StardustGold else ThemeConfig.Colors.MutedSlate
            lbl.Text = (if unlocked then "✦ UNLOCKED · " else "○ ") .. ach.Title .. " (+" .. tostring(ach.Stardust) .. " Stardust)"
            lbl.ZIndex = 54
            lbl.Parent = row

            local sub = Instance.new("TextLabel")
            sub.Position = UDim2.fromOffset(14, 28)
            sub.Size = UDim2.new(1, -28, 0, 20)
            sub.BackgroundTransparency = 1
            sub.Font = ThemeConfig.Fonts.Body
            sub.TextXAlignment = Enum.TextXAlignment.Left
            sub.TextSize = 12
            sub.TextColor3 = ThemeConfig.Colors.MistSilver
            sub.Text = ach.Description
            sub.ZIndex = 54
            sub.Parent = row
        end
    end

    local function showPhotos()
        resetScroll()
        local album = profile.PhotoAlbum or {}
        if #album == 0 then
            local empty = Instance.new("TextLabel")
            empty.Size = UDim2.new(1, 0, 0, 48)
            empty.BackgroundTransparency = 1
            empty.Font = ThemeConfig.Fonts.Medium
            empty.TextSize = 14
            empty.TextColor3 = ThemeConfig.Colors.MistSilver
            empty.Text = "No framed compositions yet—press [P] or tap Camera anytime to photograph Asteria & Hatsuki!"
            empty.ZIndex = 54
            empty.Parent = scroll
            return
        end
        for i, ph in ipairs(album) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 62)
            row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            row.ZIndex = 53
            row.Parent = scroll
            Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            local t = Instance.new("TextLabel")
            t.Position = UDim2.fromOffset(14, 6)
            t.Size = UDim2.new(1, -28, 0, 22)
            t.BackgroundTransparency = 1
            t.Font = ThemeConfig.Fonts.Heading
            t.TextXAlignment = Enum.TextXAlignment.Left
            t.TextSize = 14
            t.TextColor3 = ThemeConfig.Colors.AuroraPink
            t.Text = string.format("Frame #%d · %s (%s)", i, tostring(ph.Subject), tostring(ph.RegionName))
            t.ZIndex = 54
            t.Parent = row

            local c = Instance.new("TextLabel")
            c.Position = UDim2.fromOffset(14, 30)
            c.Size = UDim2.new(1, -28, 0, 24)
            c.BackgroundTransparency = 1
            c.Font = ThemeConfig.Fonts.Body
            c.TextXAlignment = Enum.TextXAlignment.Left
            c.TextSize = 12
            c.TextColor3 = ThemeConfig.Colors.StarlightWhite
            c.Text = string.format("\"%s\"  ·  Filter: %s  ·  %s", tostring(ph.Caption), tostring(ph.Filter), tostring(ph.Timestamp))
            c.ZIndex = 54
            c.Parent = row
        end
    end

    local function showFishAndLore()
        resetScroll()
        local current = MasterUIController.Profile or profile
        for _, regionId in ipairs({ "ForgottenGarden", "Lunaria", "MoonveilForest", "OceanOfStars", "StarfallCoast", "EverafterHighlands", "PromiseBeyondStars" }) do
            local region = WorldData.Regions[regionId]
            local count = tonumber(current.CaughtFishRegions and current.CaughtFishRegions[regionId]) or 0
            local regionRow = Instance.new("TextLabel")
            regionRow.Size = UDim2.new(1, -8, 0, 32)
            regionRow.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
            regionRow.Font = ThemeConfig.Fonts.Body
            regionRow.TextXAlignment = Enum.TextXAlignment.Left
            regionRow.TextSize = 13
            regionRow.TextColor3 = ThemeConfig.Colors.StarlightWhite
            regionRow.Text = "  " .. (if region then region.Name else regionId) .. " · " .. tostring(count) .. " catches"
            regionRow.ZIndex = 53
            regionRow.Parent = scroll
            Instance.new("UICorner", regionRow).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        end
        for itemId, def in pairs(ItemData) do
            if def.Category == "Fish" then
                local st = current.CaughtFishSpecies and current.CaughtFishSpecies[itemId]
                local row = Instance.new("Frame")
                row.Size = UDim2.new(1, -8, 0, 44)
                row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
                row.ZIndex = 53
                row.Parent = scroll
                Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

                local l = Instance.new("TextLabel")
                l.Position = UDim2.fromOffset(14, 0)
                l.Size = UDim2.new(1, -28, 1, 0)
                l.BackgroundTransparency = 1
                l.Font = ThemeConfig.Fonts.Medium
                l.TextXAlignment = Enum.TextXAlignment.Left
                l.TextSize = 13
                l.TextColor3 = if st then ThemeConfig.Colors.CelestialCyan else ThemeConfig.Colors.MutedSlate
                l.Text = if st
                    then string.format("✦ %s [%s] — Caught %dx (Record: %.2f kg)", def.Name, def.Rarity, st.Count, st.MaxKg)
                    else string.format("? Uncaught Fish [%s]", def.Rarity)
                l.ZIndex = 54
                l.Parent = row
            end
        end
    end

    local function showDiscoveries()
        resetScroll()
        for _, entry in ipairs(DiscoveryData) do
            local visited = profile.DiscoveredStories and profile.DiscoveredStories[entry.Id]
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, if visited then 105 else 55)
            row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            row.ZIndex = 53
            row.Parent = scroll
            Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
            local text = Instance.new("TextLabel")
            text.Position = UDim2.fromOffset(14, 8)
            text.Size = UDim2.new(1, -28, 1, -16)
            text.BackgroundTransparency = 1
            text.Font = ThemeConfig.Fonts.Body
            text.TextXAlignment = Enum.TextXAlignment.Left
            text.TextYAlignment = Enum.TextYAlignment.Top
            text.TextWrapped = true
            text.TextSize = 14
            text.TextColor3 = if visited then ThemeConfig.Colors.StarlightWhite else ThemeConfig.Colors.MutedSlate
            local region = WorldData.Regions[entry.RegionId]
            text.Text = if visited then "✦ " .. entry.Title .. "\n" .. entry.Body
                else "○ Undiscovered story · " .. (if region then region.Name else entry.RegionId)
            text.ZIndex = 54
            text.Parent = row
        end
    end

    for _, tab in ipairs({
        { Label = "Achievements", Fn = showAchievements },
        { Label = "Photo Album (" .. tostring(#(profile.PhotoAlbum or {})) .. ")", Fn = showPhotos },
        { Label = "Fish", Fn = showFishAndLore },
        { Label = "Discoveries", Fn = showDiscoveries },
    }) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(165, 32)
        b.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        b.Font = ThemeConfig.Fonts.Heading
        b.TextSize = 13
        b.TextColor3 = ThemeConfig.Colors.StarlightWhite
        b.Text = tab.Label
        b.ZIndex = 53
        b.Parent = tabBar
        Instance.new("UICorner", b).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        b.Activated:Connect(function()
            AudioController.PlayUIClick()
            tab.Fn()
        end)
    end

    showAchievements()
end

-- ============================================================================
-- 6. SETTINGS, AUDIO SLIDERS, MANUAL SAVE & PAUSE MENU [Esc / Gear]
-- ============================================================================
function MasterUIController.OpenSettingsAndPauseWindow()
    local profile = MasterUIController.Profile
    if not profile then return end
    local settings = profile.Settings
    local body = createWindowFrame("Settings, Audio Mixer & Pause Menu", 580, 520)

    local reSettings = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("UpdateSettings") :: RemoteEvent?
    local rfSave = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("ManualSave") :: RemoteFunction?

    local sliders = {
        { Key = "MusicVolume", Label = "Regional Music Volume" },
        { Key = "AmbienceVolume", Label = "World Ambience Volume" },
        { Key = "SFXVolume", Label = "Interaction & Footstep SFX" },
        { Key = "VoiceVolume", Label = "Voice Volume" },
    }

    for idx, sl in ipairs(sliders) do
        local y = (idx - 1) * 54
        local curVal = tonumber(settings[sl.Key]) or 0.75
        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(0, y)
        lbl.Size = UDim2.fromOffset(260, 38)
        lbl.BackgroundTransparency = 1
        lbl.Font = ThemeConfig.Fonts.Heading
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextSize = 14
        lbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
        lbl.Text = string.format("%s: %d%%", sl.Label, math.floor(curVal * 100 + 0.5))
        lbl.ZIndex = 52
        lbl.Parent = body

        for stepIdx, pct in ipairs({ 0, 0.25, 0.5, 0.75, 1.0 }) do
            local sb = Instance.new("TextButton")
            sb.Position = UDim2.fromOffset(265 + (stepIdx - 1) * 54, y + 3)
            sb.Size = UDim2.fromOffset(48, 32)
            sb.BackgroundColor3 = if math.abs(curVal - pct) < 0.08 then ThemeConfig.Colors.NebulaViolet else ThemeConfig.Colors.MidnightIndigo
            sb.Font = ThemeConfig.Fonts.Heading
            sb.TextSize = 12
            sb.TextColor3 = ThemeConfig.Colors.StarlightWhite
            sb.Text = tostring(math.floor(pct * 100)) .. "%"
            sb.ZIndex = 53
            sb.Parent = body
            Instance.new("UICorner", sb).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

            sb.Activated:Connect(function()
                settings[sl.Key] = pct
                AudioController.SetVolumes(settings.MusicVolume, settings.AmbienceVolume, settings.SFXVolume)
                AudioController.SetVoiceVolume(tonumber(settings.VoiceVolume) or 0.9)
                AudioController.PlayUIClick()
                if reSettings then reSettings:FireServer(settings) end
                MasterUIController.OpenSettingsAndPauseWindow()
            end)
        end
    end

    -- Particle Density Optimization Selector
    local pBtn = Instance.new("TextButton")
    pBtn.Position = UDim2.fromOffset(0, 228)
    pBtn.Size = UDim2.new(1, 0, 0, 40)
    pBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    pBtn.Font = ThemeConfig.Fonts.Heading
    pBtn.TextSize = 14
    pBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    pBtn.Text = "Environmental Particle Density: " .. tostring(settings.ParticleDensity or "High") .. " (Click to Cycle)"
    pBtn.ZIndex = 53
    pBtn.Parent = body
    Instance.new("UICorner", pBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    pBtn.Activated:Connect(function()
        local order = { "High", "Medium", "Low" }
        local nextIdx = 1
        for i, v in ipairs(order) do
            if v == settings.ParticleDensity then nextIdx = (i % #order) + 1; break end
        end
        settings.ParticleDensity = order[nextIdx]
        WeatherVisualController.SetParticleDensity(settings.ParticleDensity)
        pBtn.Text = "Environmental Particle Density: " .. settings.ParticleDensity .. " (Click to Cycle)"
        if reSettings then reSettings:FireServer(settings) end
        AudioController.PlayUIClick()
    end)

    local qualityBtn = Instance.new("TextButton")
    qualityBtn.Position = UDim2.fromOffset(0, 278)
    qualityBtn.Size = UDim2.new(1, 0, 0, 40)
    qualityBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    qualityBtn.Font = ThemeConfig.Fonts.Heading
    qualityBtn.TextSize = 14
    qualityBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    qualityBtn.Text = "Weather effects quality: " .. tostring(settings.GraphicsQuality or "Auto")
    qualityBtn.ZIndex = 53
    qualityBtn.Parent = body
    Instance.new("UICorner", qualityBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    qualityBtn.Activated:Connect(function()
        local order = { "Auto", "Low", "Medium", "High" }
        local index = table.find(order, settings.GraphicsQuality) or 1
        settings.GraphicsQuality = order[index % #order + 1]
        WeatherVisualController.SetGraphicsQuality(settings.GraphicsQuality)
        qualityBtn.Text = "Weather effects quality: " .. settings.GraphicsQuality
        if reSettings then reSettings:FireServer(settings) end
    end)

    local customBtn = Instance.new("TextButton")
    customBtn.Position = UDim2.fromOffset(0, 328)
    customBtn.Size = UDim2.fromOffset(260, 42)
    customBtn.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    customBtn.Font = ThemeConfig.Fonts.Heading
    customBtn.TextSize = 14
    customBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    customBtn.Text = "✦ Customize Protagonist"
    customBtn.ZIndex = 53
    customBtn.Parent = body
    Instance.new("UICorner", customBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    customBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        MasterUIController.OpenCustomizationWindow()
    end)

    local saveBtn = Instance.new("TextButton")
    saveBtn.Position = UDim2.fromOffset(280, 328)
    saveBtn.Size = UDim2.fromOffset(260, 42)
    saveBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    saveBtn.Font = ThemeConfig.Fonts.Title
    saveBtn.TextSize = 14
    saveBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    saveBtn.Text = "💾 Save Progress Now"
    saveBtn.ZIndex = 53
    saveBtn.Parent = body
    Instance.new("UICorner", saveBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    saveBtn.Activated:Connect(function()
        if rfSave then
            local _, msg = rfSave:InvokeServer()
            AudioController.PlayChimeChord({ 0, 7, 12 })
            if type(msg) == "string" then MasterUIController.ShowToast(msg) end
        end
    end)

    local titleMenuBtn = Instance.new("TextButton")
    titleMenuBtn.Position = UDim2.fromOffset(0, 382)
    titleMenuBtn.Size = UDim2.new(1, 0, 0, 42)
    titleMenuBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    titleMenuBtn.Font = ThemeConfig.Fonts.Heading
    titleMenuBtn.TextSize = 14
    titleMenuBtn.TextColor3 = ThemeConfig.Colors.AuroraPink
    titleMenuBtn.Text = "Return to Animated Main Menu"
    titleMenuBtn.ZIndex = 53
    titleMenuBtn.Parent = body
    Instance.new("UICorner", titleMenuBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
    titleMenuBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        closeActiveWindow()
        MasterUIController.ShowAnimatedMainMenu()
    end)
end

-- ============================================================================
-- 7. ANIME RPG BRANCHING DIALOGUE OVERLAY
-- ============================================================================
function MasterUIController.OpenDialogue(npcId: string)
    local gui = MasterUIController._screenGui
    local profile = MasterUIController.Profile
    if not gui or not profile then return end

    local existing = gui:FindFirstChild("AsteriaDialogueOverlay")
    if existing then existing:Destroy() end

    local rfInteract = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("InteractAction") :: RemoteFunction?
    local reHatsuki = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("HatsukiCommand") :: RemoteEvent?

    local speakerName = "Traveler"
    local roleTitle = "Citizen of Asteria"
    local lines: { string } = { "May the starlight guide your steps." }
    local choices: { any } = {}

    if npcId == "Hatsuki" then
        local chIdx = math.clamp(tonumber(profile.CurrentChapter) or 1, 1, 11)
        local d = DialogueData.HatsukiByChapter[chIdx] or DialogueData.HatsukiByChapter[1]
        speakerName = d.Speaker
        roleTitle = d.Title
        lines = d.Lines
        choices = d.Choices or {}
    else
        local npcDef = DialogueData.NPCs[npcId]
        if npcDef then
            speakerName = npcDef.Name
            roleTitle = npcDef.Role
            lines = npcDef.Lines
        end
    end

    if rfInteract then
        task.spawn(function()
            rfInteract:InvokeServer("TalkNPC", npcId, nil)
        end)
    end

    local box = Instance.new("Frame")
    box.Name = "AsteriaDialogueOverlay"
    box.AnchorPoint = Vector2.new(0.5, 1)
    box.Position = UDim2.new(0.5, 0, 0.96, 0)
    box.Size = UDim2.fromOffset(760, 195)
    box.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    box.BackgroundTransparency = 0.06
    box.ZIndex = 80
    box.Parent = gui
    Instance.new("UICorner", box).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge
    local bst = Instance.new("UIStroke")
    bst.Color = ThemeConfig.Colors.AuroraPink
    bst.Thickness = 1.8
    bst.Parent = box

    local spk = Instance.new("TextLabel")
    spk.Position = UDim2.fromOffset(24, 14)
    spk.Size = UDim2.fromOffset(480, 24)
    spk.BackgroundTransparency = 1
    spk.Font = ThemeConfig.Fonts.Title
    spk.TextXAlignment = Enum.TextXAlignment.Left
    spk.TextSize = 18
    spk.TextColor3 = ThemeConfig.Colors.StardustGold
    spk.Text = speakerName .. "  ·  " .. roleTitle
    spk.ZIndex = 81
    spk.Parent = box

    local bodyTxt = Instance.new("TextLabel")
    bodyTxt.Position = UDim2.fromOffset(24, 44)
    bodyTxt.Size = UDim2.new(1, -48, 0, 82)
    bodyTxt.BackgroundTransparency = 1
    bodyTxt.TextWrapped = true
    bodyTxt.Font = ThemeConfig.Fonts.Body
    bodyTxt.TextXAlignment = Enum.TextXAlignment.Left
    bodyTxt.TextYAlignment = Enum.TextYAlignment.Top
    bodyTxt.LineHeight = 1.28
    bodyTxt.TextSize = 15
    bodyTxt.TextColor3 = ThemeConfig.Colors.StarlightWhite
    bodyTxt.ZIndex = 81
    bodyTxt.Parent = box

    local choiceRow = Instance.new("Frame")
    choiceRow.AnchorPoint = Vector2.new(0, 1)
    choiceRow.Position = UDim2.new(0, 24, 1, -14)
    choiceRow.Size = UDim2.new(1, -48, 0, 42)
    choiceRow.BackgroundTransparency = 1
    choiceRow.ZIndex = 81
    choiceRow.Parent = box
    local cl = Instance.new("UIListLayout")
    cl.FillDirection = Enum.FillDirection.Horizontal
    cl.Padding = UDim.new(0, 10)
    cl.HorizontalAlignment = Enum.HorizontalAlignment.Right
    cl.Parent = choiceRow

    local lineIdx = 1
    local replyText: string? = nil
    local function renderLine()
        for _, ch in ipairs(choiceRow:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end

        bodyTxt.Text = replyText or lines[lineIdx] or ""
        if not replyText and lineIdx < #lines then
            local nextBtn = Instance.new("TextButton")
            nextBtn.Size = UDim2.fromOffset(145, 36)
            nextBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
            nextBtn.Font = ThemeConfig.Fonts.Heading
            nextBtn.TextSize = 13
            nextBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
            nextBtn.Text = "Continue  ›"
            nextBtn.ZIndex = 82
            nextBtn.Parent = choiceRow
            Instance.new("UICorner", nextBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
            nextBtn.Activated:Connect(function()
                AudioController.PlayUIClick()
                lineIdx += 1
                renderLine()
            end)
        else
            for _, choice in ipairs(choices) do
                local cb = Instance.new("TextButton")
                cb.Size = UDim2.fromOffset(250, 36)
                cb.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
                cb.Font = ThemeConfig.Fonts.Heading
                cb.TextSize = 12
                cb.TextColor3 = ThemeConfig.Colors.StardustGold
                cb.Text = "✦ " .. choice.Label
                cb.ZIndex = 82
                cb.Parent = choiceRow
                Instance.new("UICorner", cb).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
                cb.Activated:Connect(function()
                    AudioController.PlayUIConfirm()
                    if choice.BondAction and reHatsuki then
                        reHatsuki:FireServer("BondInteraction", choice.BondAction)
                    end
                    if choice.TriggerFinale and rfInteract then
                        rfInteract:InvokeServer("TalkNPC", "Hatsuki", "TriggerFinale")
                    end
                    if choice.Reply then
                        replyText = choice.Reply
                        choices = {}
                        renderLine()
                    else
                        box:Destroy()
                    end
                end)
            end

            local finishBtn = Instance.new("TextButton")
            finishBtn.Size = UDim2.fromOffset(120, 36)
            finishBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
            finishBtn.Font = ThemeConfig.Fonts.Heading
            finishBtn.TextSize = 13
            finishBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
            finishBtn.Text = "Farewell ✕"
            finishBtn.ZIndex = 82
            finishBtn.Parent = choiceRow
            Instance.new("UICorner", finishBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
            finishBtn.Activated:Connect(function()
                AudioController.PlayUIClick()
                box:Destroy()
            end)
        end
    end

    renderLine()
end

-- ============================================================================
-- 8. ANIMATED 3D ORBITING MAIN MENU
-- ============================================================================
function MasterUIController.ShowAnimatedMainMenu()
    local gui = MasterUIController._screenGui
    if not gui then return end

    MasterUIController._inTitleMenu = true
    if MasterUIController._hudRoot then
        MasterUIController._hudRoot.Visible = false
    end
    PlayerMovementController.SetControlsEnabled(false)

    local old = gui:FindFirstChild("AsteriaMainMenu")
    if old then old:Destroy() end

    local menu = Instance.new("Frame")
    menu.Name = "AsteriaMainMenu"
    menu.Size = UDim2.fromScale(1, 1)
    menu.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    menu.BackgroundTransparency = 0.28
    menu.ZIndex = 100
    menu.Parent = gui
    MasterUIController._mainMenuFrame = menu

    local leftPanel = Instance.new("Frame")
    leftPanel.Position = UDim2.new(0.06, 0, 0.14, 0)
    leftPanel.Size = UDim2.fromOffset(430, 460)
    leftPanel.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    leftPanel.BackgroundTransparency = 0.12
    leftPanel.ZIndex = 101
    leftPanel.Parent = menu
    Instance.new("UICorner", leftPanel).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge
    local st = Instance.new("UIStroke")
    st.Color = ThemeConfig.Colors.StardustGold
    st.Thickness = 1.6
    st.Parent = leftPanel

    local crest = Instance.new("TextLabel")
    crest.Position = UDim2.fromOffset(28, 24)
    crest.Size = UDim2.new(1, -56, 0, 20)
    crest.BackgroundTransparency = 1
    crest.Font = ThemeConfig.Fonts.Heading
    crest.TextXAlignment = Enum.TextXAlignment.Left
    crest.TextSize = 12
    crest.TextColor3 = ThemeConfig.Colors.StardustGold
    crest.Text = "✦  ORIGINAL ANIME FANTASY ADVENTURE  ✦"
    crest.ZIndex = 102
    crest.Parent = leftPanel

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromOffset(28, 48)
    title.Size = UDim2.new(1, -56, 0, 52)
    title.BackgroundTransparency = 1
    title.Font = ThemeConfig.Fonts.Title
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextSize = 42
    title.TextColor3 = ThemeConfig.Colors.StarlightWhite
    title.Text = "ASTERIA"
    title.ZIndex = 102
    title.Parent = leftPanel

    local subtitle = Instance.new("TextLabel")
    subtitle.Position = UDim2.fromOffset(28, 100)
    subtitle.Size = UDim2.new(1, -56, 0, 24)
    subtitle.BackgroundTransparency = 1
    subtitle.Font = ThemeConfig.Fonts.Heading
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.TextSize = 15
    subtitle.TextColor3 = ThemeConfig.Colors.AuroraPink
    subtitle.Text = "THE WORLD I BUILT FOR YOU"
    subtitle.ZIndex = 102
    subtitle.Parent = leftPanel

    local btnStack = Instance.new("Frame")
    btnStack.Position = UDim2.fromOffset(28, 148)
    btnStack.Size = UDim2.new(1, -56, 0, 270)
    btnStack.BackgroundTransparency = 1
    btnStack.ZIndex = 102
    btnStack.Parent = leftPanel
    local ul = Instance.new("UIListLayout")
    ul.Padding = UDim.new(0, 10)
    ul.Parent = btnStack

    local function addMenuBtn(txt: string, accent: Color3, textCol: Color3): TextButton
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 44)
        b.BackgroundColor3 = accent
        b.Font = ThemeConfig.Fonts.Title
        b.TextSize = 15
        b.TextColor3 = textCol
        b.Text = txt
        b.ZIndex = 103
        b.Parent = btnStack
        Instance.new("UICorner", b).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium
        return b
    end

    local hasSave = MasterUIController.Profile and MasterUIController.Profile.HasStartedJourney == true
    local continueBtn = addMenuBtn(
        if hasSave then ("✦  Continue Journey (Ch. " .. tostring(MasterUIController.Profile and MasterUIController.Profile.CurrentChapter or 1) .. ")") else "✦  Begin Journey in Asteria",
        ThemeConfig.Colors.NebulaViolet,
        ThemeConfig.Colors.StarlightWhite
    )
    local newGameBtn = addMenuBtn("✧  New Story Journey", ThemeConfig.Colors.TwilightPurple, ThemeConfig.Colors.StarlightWhite)
    local custBtn = addMenuBtn("♥  Character Name & Customization", ThemeConfig.Colors.MidnightIndigo, ThemeConfig.Colors.StardustGold)
    local cineBtn = addMenuBtn("▶  Cinematics & Chapter Gallery", ThemeConfig.Colors.MidnightIndigo, ThemeConfig.Colors.StarlightWhite)
    local setBtn = addMenuBtn("⚙  Audio & Settings", ThemeConfig.Colors.MidnightIndigo, ThemeConfig.Colors.MistSilver)

    -- Live 3D Orbit Camera around the Tree of First Meeting while in Title Menu!
    local cam = Workspace.CurrentCamera
    local orbitAngle = 0
    local orbitConn: RBXScriptConnection? = nil
    if cam then
        cam.CameraType = Enum.CameraType.Scriptable
        orbitConn = RunService.RenderStepped:Connect(function(dt)
            if not MasterUIController._inTitleMenu or not menu.Parent then
                if orbitConn then orbitConn:Disconnect() end
                return
            end
            orbitAngle += dt * 0.14
            local focus = Vector3.new(0, 52, -120)
            local camPos = focus + Vector3.new(math.cos(orbitAngle) * 165, 36 + math.sin(orbitAngle * 1.5) * 8, math.sin(orbitAngle) * 165)
            cam.CFrame = CFrame.lookAt(camPos, focus)
        end)
    end

    local startingJourney = false
    local function enterWorld(mode: string)
        if startingJourney then return end
        startingJourney = true
        local rfStart = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("StartOrContinueGame") :: RemoteFunction?
        if not rfStart then
            startingJourney = false
            MasterUIController.ShowToast("Unable to start the journey. Please try again.")
            return
        end
        local called, ok, updatedProfile = pcall(function()
            return rfStart:InvokeServer(mode, MasterUIController.Profile and MasterUIController.Profile.Customization or nil)
        end)
        if not called or not ok or type(updatedProfile) ~= "table" then
            startingJourney = false
            MasterUIController.ShowToast(if called and type(updatedProfile) == "string" then updatedProfile else "Unable to start the journey. Please try again.")
            return
        end
        MasterUIController.Profile = updatedProfile
        AudioController.PlayChimeChord({ 0, 4, 7, 12, 16 })
        MasterUIController._inTitleMenu = false
        if orbitConn then orbitConn:Disconnect() end
        if cam then
            cam.CameraType = Enum.CameraType.Custom
            local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then cam.CameraSubject = hum end
        end
        menu:Destroy()
        PlayerMovementController.SetControlsEnabled(true)
        if MasterUIController._hudRoot then MasterUIController._hudRoot.Visible = true end
    end

    continueBtn.Activated:Connect(function()
        enterWorld(if hasSave then "Continue" else "NewGame")
    end)

    local resetConfirmationUntil = 0
    newGameBtn.Activated:Connect(function()
        if hasSave and os.clock() > resetConfirmationUntil then
            resetConfirmationUntil = os.clock() + 8
            newGameBtn.Text = "⚠ Tap again to replace saved journey"
            MasterUIController.ShowToast("Starting a new story replaces this player's existing progress. Tap again within 8 seconds to confirm.")
            task.delay(8, function()
                if newGameBtn.Parent and os.clock() >= resetConfirmationUntil then newGameBtn.Text = "✧  New Story Journey" end
            end)
            return
        end
        enterWorld("NewGame")
    end)

    custBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        MasterUIController.OpenCustomizationWindow()
    end)

    cineBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        MasterUIController.OpenQuestJournalWindow()
    end)

    setBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        MasterUIController.OpenSettingsAndPauseWindow()
    end)
end

-- ============================================================================
-- 9. PERSISTENT RESPONSIVE MAIN HUD + KEYBINDS + MOBILE TOUCH BAR
-- ============================================================================
function MasterUIController.BuildHUD()
    local gui = MasterUIController._screenGui :: ScreenGui
    local hud = Instance.new("Frame")
    hud.Name = "AsteriaMainHUD"
    hud.Size = UDim2.fromScale(1, 1)
    hud.BackgroundTransparency = 1
    hud.Visible = false
    hud.ZIndex = 10
    hud.Parent = gui
    MasterUIController._hudRoot = hud

    -- Top-Left Protagonist Status Card (Name, Stardust, Stamina Bar)
    local statusCard = Instance.new("Frame")
    statusCard.Position = UDim2.fromOffset(18, 16)
    statusCard.Size = UDim2.fromOffset(265, 76)
    statusCard.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    statusCard.BackgroundTransparency = 0.14
    statusCard.Parent = hud
    Instance.new("UICorner", statusCard).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium
    local sst = Instance.new("UIStroke")
    sst.Color = ThemeConfig.Colors.TwilightPurple
    sst.Thickness = 1.4
    sst.Parent = statusCard

    local heroLbl = Instance.new("TextLabel")
    heroLbl.Position = UDim2.fromOffset(14, 8)
    heroLbl.Size = UDim2.new(1, -28, 0, 22)
    heroLbl.BackgroundTransparency = 1
    heroLbl.Font = ThemeConfig.Fonts.Title
    heroLbl.TextXAlignment = Enum.TextXAlignment.Left
    heroLbl.TextSize = 15
    heroLbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
    heroLbl.Text = "✦ Starlight"
    heroLbl.Parent = statusCard

    local dustLbl = Instance.new("TextLabel")
    dustLbl.Position = UDim2.fromOffset(14, 30)
    dustLbl.Size = UDim2.new(1, -28, 0, 18)
    dustLbl.BackgroundTransparency = 1
    dustLbl.Font = ThemeConfig.Fonts.Heading
    dustLbl.TextXAlignment = Enum.TextXAlignment.Left
    dustLbl.TextSize = 12
    dustLbl.TextColor3 = ThemeConfig.Colors.StardustGold
    dustLbl.Text = "Stardust: 120 ✦"
    dustLbl.Parent = statusCard

    local stamBg = Instance.new("Frame")
    stamBg.Position = UDim2.fromOffset(14, 54)
    stamBg.Size = UDim2.new(1, -28, 0, 8)
    stamBg.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    stamBg.Parent = statusCard
    Instance.new("UICorner", stamBg).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

    local stamFill = Instance.new("Frame")
    stamFill.Size = UDim2.fromScale(1, 1)
    stamFill.BackgroundColor3 = ThemeConfig.Colors.CelestialCyan
    stamFill.Parent = stamBg
    Instance.new("UICorner", stamFill).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

    -- Left Active Chapter & Objective Tracker Card
    local questTracker = Instance.new("Frame")
    questTracker.Position = UDim2.fromOffset(18, 102)
    questTracker.Size = UDim2.fromOffset(310, 118)
    questTracker.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    questTracker.BackgroundTransparency = 0.22
    questTracker.Parent = hud
    Instance.new("UICorner", questTracker).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium

    local qtTitle = Instance.new("TextLabel")
    qtTitle.Position = UDim2.fromOffset(12, 8)
    qtTitle.Size = UDim2.new(1, -24, 0, 20)
    qtTitle.BackgroundTransparency = 1
    qtTitle.Font = ThemeConfig.Fonts.Title
    qtTitle.TextXAlignment = Enum.TextXAlignment.Left
    qtTitle.TextSize = 13
    qtTitle.TextColor3 = ThemeConfig.Colors.StardustGold
    qtTitle.Parent = questTracker

    local qtBody = Instance.new("TextLabel")
    qtBody.Position = UDim2.fromOffset(12, 30)
    qtBody.Size = UDim2.new(1, -24, 1, -36)
    qtBody.BackgroundTransparency = 1
    qtBody.TextWrapped = true
    qtBody.Font = ThemeConfig.Fonts.Body
    qtBody.TextXAlignment = Enum.TextXAlignment.Left
    qtBody.TextYAlignment = Enum.TextYAlignment.Top
    qtBody.TextSize = 12
    qtBody.TextColor3 = ThemeConfig.Colors.StarlightWhite
    qtBody.Parent = questTracker

    -- Top-Right Region, Weather & Clock Banner + Quick Action Bar
    local regionBanner = Instance.new("Frame")
    regionBanner.AnchorPoint = Vector2.new(1, 0)
    regionBanner.Position = UDim2.new(1, -18, 0, 16)
    regionBanner.Size = UDim2.fromOffset(315, 52)
    regionBanner.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    regionBanner.BackgroundTransparency = 0.14
    regionBanner.Parent = hud
    Instance.new("UICorner", regionBanner).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium

    local regLbl = Instance.new("TextLabel")
    regLbl.Position = UDim2.fromOffset(14, 6)
    regLbl.Size = UDim2.new(1, -28, 0, 20)
    regLbl.BackgroundTransparency = 1
    regLbl.Font = ThemeConfig.Fonts.Title
    regLbl.TextXAlignment = Enum.TextXAlignment.Right
    regLbl.TextSize = 14
    regLbl.TextColor3 = ThemeConfig.Colors.AuroraPink
    regLbl.Text = "The Forgotten Garden"
    regLbl.Parent = regionBanner

    local envLbl = Instance.new("TextLabel")
    envLbl.Position = UDim2.fromOffset(14, 27)
    envLbl.Size = UDim2.new(1, -28, 0, 18)
    envLbl.BackgroundTransparency = 1
    envLbl.Font = ThemeConfig.Fonts.Body
    envLbl.TextXAlignment = Enum.TextXAlignment.Right
    envLbl.TextSize = 12
    envLbl.TextColor3 = ThemeConfig.Colors.MistSilver
    envLbl.Text = "Sakura Breeze · 18:30"
    envLbl.Parent = regionBanner

    -- Top-Right Dock Buttons (Works with Mouse, Touch, & Keyboard!)
    local dock = Instance.new("Frame")
    dock.AnchorPoint = Vector2.new(1, 0)
    dock.Position = UDim2.new(1, -18, 0, 76)
    dock.Size = UDim2.fromOffset(650, 38)
    dock.BackgroundTransparency = 1
    dock.Parent = hud
    local dl = Instance.new("UIListLayout")
    dl.FillDirection = Enum.FillDirection.Horizontal
    dl.HorizontalAlignment = Enum.HorizontalAlignment.Right
    dl.Padding = UDim.new(0, 6)
    dl.Parent = dock

    local rfMount = MasterUIController._remotes and MasterUIController._remotes:FindFirstChild("MountToggle") :: RemoteFunction?

    local dockItems = {
        { Label = "Map [M]", Fn = function() MasterUIController.OpenWorldMapWindow() end },
        { Label = "Quests [J]", Fn = function() MasterUIController.OpenQuestJournalWindow() end },
        { Label = "Bag [I]", Fn = function() MasterUIController.OpenInventoryWindow() end },
        { Label = "Magic", Fn = function() MasterUIController.OpenAbilityWindow() end },
        { Label = "Hatsuki [H]", Fn = function()
            if MasterUIController._remotes then
                ActivityModalsUI.OpenHatsukiBondModal(gui, MasterUIController._remotes)
            end
        end },
        { Label = "Mount [V]", Fn = function()
            if rfMount then
                local _, msg = rfMount:InvokeServer()
                if type(msg) == "string" then MasterUIController.ShowToast(msg) end
            end
        end },
        { Label = "Photo [P]", Fn = function() PhotographyController.Toggle() end },
        { Label = "Codex [K]", Fn = function() MasterUIController.OpenCodexAndAchievementsWindow() end },
        { Label = "Menu", Fn = function() MasterUIController.OpenSettingsAndPauseWindow() end },
    }

    for _, item in ipairs(dockItems) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(66, 34)
        b.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        b.BackgroundTransparency = 0.08
        b.Font = ThemeConfig.Fonts.Heading
        b.TextSize = 11
        b.TextColor3 = ThemeConfig.Colors.StarlightWhite
        b.Text = item.Label
        b.Parent = dock
        Instance.new("UICorner", b).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        b.Activated:Connect(function()
            AudioController.PlayUIClick()
            item.Fn()
        end)
    end

    -- Keep the upper HUD compact on small touch screens; leave the lower corners
    -- free for Roblox's thumbstick and jump control.
    if UserInputService.TouchEnabled then
        local camera = Workspace.CurrentCamera
        local function layoutTouch()
            if not camera then return end
            local small = camera.ViewportSize.X < 850
            statusCard.Size = if small then UDim2.fromOffset(180, 76) else UDim2.fromOffset(265, 76)
            regionBanner.Size = if small then UDim2.fromOffset(180, 52) else UDim2.fromOffset(315, 52)
            questTracker.Visible = not small
            dock.Position = if small then UDim2.new(0.5, 0, 0, 100) else UDim2.new(1, -18, 0, 76)
            dock.AnchorPoint = if small then Vector2.new(0.5, 0) else Vector2.new(1, 0)
            local scale = dock:FindFirstChildOfClass("UIScale")
            if scale then scale.Scale = if small then math.min(1, (camera.ViewportSize.X - 30) / 650) else 1 end
        end
        Instance.new("UIScale", dock)
        if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTouch) end
        layoutTouch()
    end

    -- Mobile Touch Sprint Button (Automatically shown on touch-enabled devices!)
    if UserInputService.TouchEnabled then
        local sprintTouch = Instance.new("TextButton")
        sprintTouch.AnchorPoint = Vector2.new(1, 1)
        sprintTouch.Position = UDim2.new(1, -24, 0.5, 0)
        sprintTouch.Size = UDim2.fromOffset(78, 44)
        sprintTouch.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
        sprintTouch.Font = ThemeConfig.Fonts.Title
        sprintTouch.TextSize = 13
        sprintTouch.TextColor3 = ThemeConfig.Colors.StarlightWhite
        sprintTouch.Text = "Sprint"
        sprintTouch.Parent = hud
        Instance.new("UICorner", sprintTouch).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

        sprintTouch.InputBegan:Connect(function() PlayerMovementController.SetSprintInput(true) end)
        sprintTouch.InputEnded:Connect(function() PlayerMovementController.SetSprintInput(false) end)
    end

    -- Keyboard & Gamepad Shortcuts
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp or MasterUIController._inTitleMenu or CinematicController.IsPlaying then
            return
        end
        local kc = input.KeyCode
        if kc == Enum.KeyCode.M then
            MasterUIController.OpenWorldMapWindow()
        elseif kc == Enum.KeyCode.J then
            MasterUIController.OpenQuestJournalWindow()
        elseif kc == Enum.KeyCode.I then
            MasterUIController.OpenInventoryWindow()
        elseif kc == Enum.KeyCode.K then
            MasterUIController.OpenCodexAndAchievementsWindow()
        elseif kc == Enum.KeyCode.H then
            if MasterUIController._remotes then
                ActivityModalsUI.OpenHatsukiBondModal(gui, MasterUIController._remotes)
            end
        elseif kc == Enum.KeyCode.V or kc == Enum.KeyCode.ButtonY then
            if rfMount then
                local _, msg = rfMount:InvokeServer()
                if type(msg) == "string" then MasterUIController.ShowToast(msg) end
            end
        elseif kc == Enum.KeyCode.Tab then
            MasterUIController.OpenSettingsAndPauseWindow()
        end
    end)

    -- Live HUD Refresh Loop
    RunService.RenderStepped:Connect(function()
        if not hud.Visible then return end
        stamFill.Size = UDim2.fromScale(math.clamp(PlayerMovementController.Stamina / PlayerMovementController.MaxStamina, 0, 1), 1)

        local prof = MasterUIController.Profile
        if prof then
            heroLbl.Text = "✦ " .. tostring(prof.Customization and prof.Customization.CharacterName or "Starlight")
            dustLbl.Text = "Stardust: " .. tostring(prof.Stardust or 0) .. " ✦"

            local chNum = tonumber(prof.CurrentChapter) or 1
            local ch = StoryData.MainChapters[chNum]
            if ch then
                qtTitle.Text = string.format("Ch. %d · %s", ch.ChapterNumber, ch.Title)
                local lines = {}
                for _, obj in ipairs(ch.Objectives) do
                    local cur = tonumber(prof.ChapterProgress and prof.ChapterProgress[obj.Id]) or 0
                    local mark = if cur >= obj.RequiredCount then "✓" else "•"
                    table.insert(lines, string.format("%s %s (%d/%d)", mark, obj.Description, cur, obj.RequiredCount))
                end
                qtBody.Text = table.concat(lines, "\n")
            else
                qtTitle.Text = "✦ Endless Exploration Mode"
                qtBody.Text = "All 8 regions & The Room of Us are open! Explore horizon expeditions, fish, garden, or visit Hatsuki."
            end
        end

        local reg = WorldData.Regions[WeatherVisualController.CurrentRegionId] or WorldData.Regions.ForgottenGarden
        regLbl.Text = reg.Name
        local hr = math.floor(Lighting.ClockTime)
        local mn = math.floor((Lighting.ClockTime - hr) * 60)
        local w = tostring(Workspace:GetAttribute("CurrentWeather") or "SakuraBreeze")
        envLbl.Text = string.format("%s  ·  %02d:%02d", w, hr, mn)
    end)
end

function MasterUIController.Init(remotesFolder: Folder)
    MasterUIController._remotes = remotesFolder

    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    local sg = Instance.new("ScreenGui")
    sg.Name = "AsteriaMasterUI"
    sg.IgnoreGuiInset = false
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 20
    sg.Parent = playerGui
    MasterUIController._screenGui = sg

    -- Fetch Initial Server Profile
    local rfInit = remotesFolder:WaitForChild("GetInitialPlayerState", 15) :: RemoteFunction?
    if rfInit then
        local ok, prof = pcall(function()
            return rfInit:InvokeServer()
        end)
        if ok and type(prof) == "table" then
            MasterUIController.Profile = prof
            if prof.Settings then
                AudioController.SetVolumes(
                    tonumber(prof.Settings.MusicVolume) or 0.75,
                    tonumber(prof.Settings.AmbienceVolume) or 0.70,
                    tonumber(prof.Settings.SFXVolume) or 0.85
                )
                AudioController.SetVoiceVolume(tonumber(prof.Settings.VoiceVolume) or 0.9)
                WeatherVisualController.SetGraphicsQuality(tostring(prof.Settings.GraphicsQuality or "Auto"))
            end
        end
    end

    -- Listen for Server Profile Deltas & Notifications
    local reState = remotesFolder:WaitForChild("StateDelta", 10) :: RemoteEvent?
    if reState then
        reState.OnClientEvent:Connect(function(newProfile)
            if type(newProfile) == "table" then
                MasterUIController.Profile = newProfile
            end
        end)
    end

    local reNotify = remotesFolder:WaitForChild("Notification", 10) :: RemoteEvent?
    if reNotify then
        reNotify.OnClientEvent:Connect(function(payload)
            if type(payload) == "table" then
                MasterUIController.ShowToast(tostring(payload.Message or ""), tostring(payload.Title or "Asteria"))
            end
        end)
    end

    local reEndless = remotesFolder:WaitForChild("EndlessEventBroadcast", 10) :: RemoteEvent?
    if reEndless then
        reEndless.OnClientEvent:Connect(function(payload)
            if type(payload) == "table" and payload.Message then
                MasterUIController.ShowToast(tostring(payload.Message), "✦ Starfall Event")
            end
        end)
    end

    CinematicController.SetHUDVisibilityCallback(function(visible)
        if MasterUIController._hudRoot and not MasterUIController._inTitleMenu then
            MasterUIController._hudRoot.Visible = visible
        end
    end)

    MasterUIController.BuildHUD()
    MasterUIController.ShowAnimatedMainMenu()

    -- Return prompt callback bindings for InteractionAndPuzzleController
    return {
        OpenDialogue = function(npcId: string)
            MasterUIController.OpenDialogue(npcId)
        end,
        OpenGardenPanel = function(plotIdx: number)
            if MasterUIController.Profile then
                ActivityModalsUI.OpenGardenModal(sg, plotIdx, MasterUIController.Profile, remotesFolder, MasterUIController.ShowToast)
            end
        end,
        OpenStargazing = function(siteId: string)
            ActivityModalsUI.OpenStargazing(sg, remotesFolder, siteId, MasterUIController.ShowToast)
        end,
        OpenFishingMinigame = function(spotRegionId: string)
            ActivityModalsUI.OpenFishingMinigame(sg, spotRegionId, remotesFolder, MasterUIController.ShowToast)
        end,
        OpenCookingPanel = function()
            if MasterUIController.Profile then
                ActivityModalsUI.OpenCookingModal(sg, MasterUIController.Profile, remotesFolder, MasterUIController.ShowToast)
            end
        end,
        OpenHomePanel = function()
            if MasterUIController.Profile then
                ActivityModalsUI.OpenHomeCustomizationModal(sg, MasterUIController.Profile, remotesFolder, MasterUIController.ShowToast)
            end
        end,
        OpenAppearanceStudio = function()
            MasterUIController.OpenCustomizationWindow()
        end,
        OpenLoreBookModal = function(titleTxt: string, bodyTxt: string)
            ActivityModalsUI.OpenLoreBookModal(sg, titleTxt, bodyTxt)
        end,
        OpenCipherModal = function(mode: string)
            AnniversaryUI.ShowCipherModal(sg, mode, remotesFolder, MasterUIController.ShowToast)
        end,
        OpenAnniversaryLetter = function(letterData: any)
            AnniversaryUI.ShowLetterReader(sg, letterData, remotesFolder)
        end,
        ShowToast = function(msg: string)
            MasterUIController.ShowToast(msg)
        end,
    }
end

return MasterUIController
