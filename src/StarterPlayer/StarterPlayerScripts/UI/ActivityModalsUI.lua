--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Interactive Gameplay Modals: Fishing Timing Bar, Gardening Studio, Cooking Hearth,
    Starlight Cottage Home Customization, Lore Tome Reader, & Hatsuki Bond Menu
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local ItemData = require(Shared:WaitForChild("ItemData"))
local CraftingAndActivitiesData = require(Shared:WaitForChild("CraftingAndActivitiesData"))
local AnimationRegistry = require(Shared:WaitForChild("AnimationRegistry"))
local StargazingData = require(Shared:WaitForChild("StargazingData"))
local FishingRules = require(Shared:WaitForChild("FishingRules"))

local AudioController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("AudioController"))

local ActivityModalsUI = {}

local function createModalShell(parentGui: ScreenGui, modalName: string, titleText: string, w: number, h: number): (Frame, Frame)
    local old = parentGui:FindFirstChild(modalName)
    if old then old:Destroy() end

    local overlay = Instance.new("Frame")
    overlay.Name = modalName
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
    overlay.BackgroundTransparency = 0.35
    overlay.ZIndex = 70
    overlay.Parent = parentGui

    local panel = Instance.new("Frame")
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(w, h)
    panel.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    panel.ZIndex = 71
    panel.Parent = overlay
    local scale = Instance.new("UIScale")
    scale.Parent = panel
    local function fitPanel()
        scale.Scale = math.min(1, overlay.AbsoluteSize.X * 0.92 / w, overlay.AbsoluteSize.Y * 0.84 / h)
    end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
    fitPanel()
    Instance.new("UICorner", panel).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge

    local st = Instance.new("UIStroke")
    st.Color = ThemeConfig.Colors.NebulaViolet
    st.Thickness = 1.8
    st.Parent = panel

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 52)
    header.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    header.ZIndex = 72
    header.Parent = panel
    Instance.new("UICorner", header).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromOffset(20, 0)
    title.Size = UDim2.new(1, -100, 1, 0)
    title.BackgroundTransparency = 1
    title.Font = ThemeConfig.Fonts.Title
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextSize = 17
    title.TextColor3 = ThemeConfig.Colors.StardustGold
    title.Text = "✦ " .. titleText
    title.ZIndex = 73
    title.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.AnchorPoint = Vector2.new(1, 0.5)
    closeBtn.Position = UDim2.new(1, -14, 0.5, 0)
    closeBtn.Size = UDim2.fromOffset(72, 32)
    closeBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    closeBtn.Font = ThemeConfig.Fonts.Heading
    closeBtn.TextSize = 13
    closeBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    closeBtn.Text = "Close ✕"
    closeBtn.ZIndex = 74
    closeBtn.Parent = header
    Instance.new("UICorner", closeBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    closeBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        overlay:Destroy()
    end)

    local content = Instance.new("Frame")
    content.Position = UDim2.fromOffset(18, 62)
    content.Size = UDim2.new(1, -36, 1, -78)
    content.BackgroundTransparency = 1
    content.ZIndex = 72
    content.Parent = panel

    return overlay, content
end

function ActivityModalsUI.OpenStargazing(parentGui: ScreenGui, remotes: Folder, siteId: string, onToast: (string) -> ())
    local site = nil
    for _, candidate in ipairs(StargazingData) do
        if candidate.Id == siteId then site = candidate; break end
    end
    if not site then onToast("Unknown star chart."); return end
    local rf = remotes:FindFirstChild("StargazingAction") :: RemoteFunction?
    if not rf then onToast("Stargazing is unavailable."); return end
    local overlay, content = createModalShell(parentGui, "AsteriaStargazing", site.Title, 510, 350)
    local clue = Instance.new("TextLabel")
    clue.Size = UDim2.new(1, 0, 0, 70)
    clue.BackgroundTransparency = 1
    clue.Font = ThemeConfig.Fonts.Body
    clue.TextWrapped = true
    clue.TextSize = 15
    clue.TextColor3 = ThemeConfig.Colors.StarlightWhite
    clue.Text = site.Clue .. "\nStudy the sky after dusk and choose a pattern."
    clue.ZIndex = 73
    clue.Parent = content
    local pending = false
    for index, option in ipairs(site.Options) do
        local button = Instance.new("TextButton")
        button.Position = UDim2.fromOffset(0, 78 + (index - 1) * 56)
        button.Size = UDim2.new(1, 0, 0, 48)
        button.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        button.TextColor3 = ThemeConfig.Colors.StarlightWhite
        button.Font = ThemeConfig.Fonts.Heading
        button.TextSize = 14
        button.Text = option
        button.ZIndex = 73
        button.Parent = content
        Instance.new("UICorner", button).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        button.Activated:Connect(function()
            if pending then return end
            pending = true
            local called, ok, message, result = pcall(function() return rf:InvokeServer(site.Id, index) end)
            pending = false
            if not called then onToast("Could not study the chart. Please try again."); return end
            if type(message) == "string" then onToast(message) end
            if ok and type(result) == "table" then
                AudioController.PlayChimeChord({0, 4, 7, 12})
                overlay:Destroy()
                ActivityModalsUI.OpenLoreBookModal(parentGui, site.Title, result.Story .. (if result.Reward > 0 then "\n\n✦ " .. tostring(result.Reward) .. " Stardust" else ""))
            end
        end)
    end
end

-- 1. INTERACTIVE FISHING SWEET-SPOT TIMING MINIGAME
function ActivityModalsUI.OpenFishingMinigame(
    parentGui: ScreenGui,
    spotRegionId: string,
    remotesFolder: Folder,
    onToast: (string) -> ()
)
    local poolDef = CraftingAndActivitiesData.FishingPools[spotRegionId] or CraftingAndActivitiesData.FishingPools.ForgottenGarden
    local overlay, content = createModalShell(parentGui, "AsteriaFishingModal", "Fishing · " .. poolDef.SpotName, 480, 265)

    local instr = Instance.new("TextLabel")
    instr.Size = UDim2.new(1, 0, 0, 36)
    instr.BackgroundTransparency = 1
    instr.TextWrapped = true
    instr.Font = ThemeConfig.Fonts.Body
    instr.TextSize = 14
    instr.TextColor3 = ThemeConfig.Colors.MistSilver
    instr.Text = "Watch the starlight bobber glide across the current and press [REEL IN] inside the golden sweet-spot!"
    instr.ZIndex = 73
    instr.Parent = content

    local trackBg = Instance.new("Frame")
    trackBg.Position = UDim2.fromOffset(12, 58)
    trackBg.Size = UDim2.new(1, -24, 0, 36)
    trackBg.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    trackBg.ZIndex = 73
    trackBg.Parent = content
    Instance.new("UICorner", trackBg).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

    local sweetCenter = FishingRules.Center
    local sweetWidth = poolDef.SweetSpotWidth or 0.24
    local sweetZone = Instance.new("Frame")
    sweetZone.AnchorPoint = Vector2.new(0.5, 0.5)
    sweetZone.Position = UDim2.fromScale(sweetCenter, 0.5)
    sweetZone.Size = UDim2.fromScale(sweetWidth, 0.82)
    sweetZone.BackgroundColor3 = ThemeConfig.Colors.StardustGold
    sweetZone.BackgroundTransparency = 0.25
    sweetZone.ZIndex = 74
    sweetZone.Parent = trackBg
    Instance.new("UICorner", sweetZone).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

    local cursor = Instance.new("Frame")
    cursor.AnchorPoint = Vector2.new(0.5, 0.5)
    cursor.Position = UDim2.fromScale(0.1, 0.5)
    cursor.Size = UDim2.fromOffset(12, 42)
    cursor.BackgroundColor3 = ThemeConfig.Colors.CelestialCyan
    cursor.ZIndex = 75
    cursor.Parent = trackBg
    Instance.new("UICorner", cursor).CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill

    local reelBtn = Instance.new("TextButton")
    reelBtn.AnchorPoint = Vector2.new(0.5, 0)
    reelBtn.Position = UDim2.new(0.5, 0, 0, 118)
    reelBtn.Size = UDim2.fromOffset(220, 48)
    reelBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    reelBtn.Font = ThemeConfig.Fonts.Title
    reelBtn.TextSize = 16
    reelBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    reelBtn.Text = "✦ REEL IN!"
    reelBtn.ZIndex = 74
    reelBtn.Parent = content
    Instance.new("UICorner", reelBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium

    local rf = remotesFolder:FindFirstChild("FishingAction") :: RemoteFunction?
    if not rf then overlay:Destroy(); onToast("Fishing is unavailable."); return end
    local active = true
    local session = nil
    local finished = false
    reelBtn.Text = "Casting..."
    overlay.Destroying:Connect(function()
        active = false
        if session and not finished then
            local id = session.Id
            task.spawn(function() pcall(function() rf:InvokeServer("Cancel", id) end) end)
        end
    end)
    local called, ok, msg, result = pcall(function() return rf:InvokeServer("Begin", spotRegionId) end)
    if not called or not ok or type(result) ~= "table" then
        if overlay.Parent then overlay:Destroy() end
        onToast(if called and type(msg) == "string" then msg else "Could not cast; please try again.")
        return
    end
    session = result
    if not overlay.Parent then
        task.spawn(function() pcall(function() rf:InvokeServer("Cancel", result.Id) end) end)
        return
    end
    reelBtn.Text = "✦ REEL IN!"
    local conn: RBXScriptConnection? = nil
    conn = RunService.RenderStepped:Connect(function()
        if not overlay.Parent or not active then
            if conn then conn:Disconnect() end
            return
        end
        local now = Workspace:GetServerTimeNow()
        cursor.Position = UDim2.fromScale(FishingRules.Position(now, result.StartsAt, result.Phase), 0.5)
        if now > result.StartsAt + result.Duration then
            finished = true
            overlay:Destroy()
            onToast("The fish swam away. Cast again.")
        end
    end)
    reelBtn.Activated:Connect(function()
        if not active then return end
        active = false
        finished = true
        local invoked, caught, message = pcall(function() return rf:InvokeServer("Reel", result.Id) end)
        if not invoked then task.spawn(function() pcall(function() rf:InvokeServer("Cancel", result.Id) end) end) end
        if invoked and caught then AudioController.PlayChimeChord({ 0, 4, 7, 12 })
        else AudioController.PlayUIClick() end
        if type(message) == "string" then onToast(message)
        elseif not invoked then onToast("The cast could not be completed.") end
        if overlay.Parent then overlay:Destroy() end
    end)
end

-- 2. GARDENING PLOT STUDIO
function ActivityModalsUI.OpenGardenModal(
    parentGui: ScreenGui,
    initialPlot: number,
    profile: { [string]: any },
    remotesFolder: Folder,
    onToast: (string) -> ()
)
    local overlay, content = createModalShell(parentGui, "AsteriaGardenModal", "Starlight Cottage Flower Garden", 620, 410)
    local selectedPlot = math.clamp(initialPlot, 1, 8)

    local plotHeader = Instance.new("TextLabel")
    plotHeader.Size = UDim2.new(1, 0, 0, 26)
    plotHeader.BackgroundTransparency = 1
    plotHeader.Font = ThemeConfig.Fonts.Heading
    plotHeader.TextXAlignment = Enum.TextXAlignment.Left
    plotHeader.TextSize = 14
    plotHeader.TextColor3 = ThemeConfig.Colors.StarlightWhite
    plotHeader.ZIndex = 73
    plotHeader.Parent = content

    local plotRow = Instance.new("Frame")
    plotRow.Position = UDim2.fromOffset(0, 32)
    plotRow.Size = UDim2.new(1, 0, 0, 42)
    plotRow.BackgroundTransparency = 1
    plotRow.ZIndex = 73
    plotRow.Parent = content
    local rowLayout = Instance.new("UIListLayout")
    rowLayout.FillDirection = Enum.FillDirection.Horizontal
    rowLayout.Padding = UDim.new(0, 8)
    rowLayout.Parent = plotRow

    local actionRow = Instance.new("Frame")
    actionRow.Position = UDim2.fromOffset(0, 84)
    actionRow.Size = UDim2.new(1, 0, 0, 42)
    actionRow.BackgroundTransparency = 1
    actionRow.ZIndex = 73
    actionRow.Parent = content

    local waterBtn = Instance.new("TextButton")
    waterBtn.Size = UDim2.fromOffset(180, 38)
    waterBtn.BackgroundColor3 = ThemeConfig.Colors.CelestialCyan
    waterBtn.Font = ThemeConfig.Fonts.Heading
    waterBtn.TextSize = 13
    waterBtn.TextColor3 = ThemeConfig.Colors.DeepSpaceNavy
    waterBtn.Text = "💧 Water Plot (2x Speed)"
    waterBtn.ZIndex = 74
    waterBtn.Parent = actionRow
    Instance.new("UICorner", waterBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local harvestBtn = Instance.new("TextButton")
    harvestBtn.Position = UDim2.fromOffset(192, 0)
    harvestBtn.Size = UDim2.fromOffset(180, 38)
    harvestBtn.BackgroundColor3 = ThemeConfig.Colors.StardustGold
    harvestBtn.Font = ThemeConfig.Fonts.Heading
    harvestBtn.TextSize = 13
    harvestBtn.TextColor3 = ThemeConfig.Colors.DeepSpaceNavy
    harvestBtn.Text = "✦ Harvest Bloom"
    harvestBtn.ZIndex = 74
    harvestBtn.Parent = actionRow
    Instance.new("UICorner", harvestBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local seedsScroll = Instance.new("ScrollingFrame")
    seedsScroll.Position = UDim2.fromOffset(0, 136)
    seedsScroll.Size = UDim2.new(1, 0, 1, -138)
    seedsScroll.BackgroundTransparency = 1
    seedsScroll.BorderSizePixel = 0
    seedsScroll.ScrollBarThickness = 4
    seedsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    seedsScroll.CanvasSize = UDim2.fromScale(0, 0)
    seedsScroll.ZIndex = 73
    seedsScroll.Parent = content
    local seedList = Instance.new("UIListLayout")
    seedList.Padding = UDim.new(0, 6)
    seedList.Parent = seedsScroll

    local plotButtons: { [number]: TextButton } = {}

    local function refreshPlotStatus()
        local pState = profile.GardenPlots and (profile.GardenPlots[selectedPlot] or profile.GardenPlots[tostring(selectedPlot)])
        if pState and pState.SeedId then
            local spec = CraftingAndActivitiesData.GardenPlants[pState.SeedId]
            plotHeader.Text = string.format(
                "Selected Plot #%d: %s (%s)",
                selectedPlot,
                spec and spec.DisplayName or pState.SeedId,
                if pState.Watered then "Watered & Thriving" else "Needs Watering"
            )
        else
            plotHeader.Text = string.format("Selected Plot #%d: Empty Rich Valley Soil — Choose a seed below to plant!", selectedPlot)
        end

        for i, btn in pairs(plotButtons) do
            btn.BackgroundColor3 = if i == selectedPlot then ThemeConfig.Colors.NebulaViolet else ThemeConfig.Colors.MidnightIndigo
        end
    end

    for i = 1, 8 do
        local pb = Instance.new("TextButton")
        pb.Size = UDim2.fromOffset(64, 38)
        pb.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        pb.Font = ThemeConfig.Fonts.Heading
        pb.TextSize = 13
        pb.TextColor3 = ThemeConfig.Colors.StarlightWhite
        pb.Text = "Plot " .. tostring(i)
        pb.ZIndex = 74
        pb.Parent = plotRow
        Instance.new("UICorner", pb).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        plotButtons[i] = pb
        pb.Activated:Connect(function()
            AudioController.PlayUIClick()
            selectedPlot = i
            refreshPlotStatus()
        end)
    end

    local rfGarden = remotesFolder:FindFirstChild("GardenAction") :: RemoteFunction?

    for seedId, spec in pairs(CraftingAndActivitiesData.GardenPlants) do
        local owned = tonumber(profile.Inventory and profile.Inventory[seedId]) or 0
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 44)
        row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        row.ZIndex = 74
        row.Parent = seedsScroll
        Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(14, 0)
        lbl.Size = UDim2.new(1, -150, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = ThemeConfig.Fonts.Medium
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextSize = 14
        lbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
        lbl.Text = string.format("%s  ·  Grow %ds  ·  In Bag: %d", spec.DisplayName, spec.GrowSeconds, owned)
        lbl.ZIndex = 75
        lbl.Parent = row

        local plantBtn = Instance.new("TextButton")
        plantBtn.AnchorPoint = Vector2.new(1, 0.5)
        plantBtn.Position = UDim2.new(1, -10, 0.5, 0)
        plantBtn.Size = UDim2.fromOffset(115, 32)
        plantBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
        plantBtn.Font = ThemeConfig.Fonts.Heading
        plantBtn.TextSize = 13
        plantBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
        plantBtn.Text = "Plant Bulb"
        plantBtn.ZIndex = 75
        plantBtn.Parent = row
        Instance.new("UICorner", plantBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        plantBtn.Activated:Connect(function()
            if rfGarden then
                local ok, msg = rfGarden:InvokeServer("Plant", selectedPlot, seedId)
                if ok then AudioController.PlayChimeChord({ 0, 5, 9 }) else AudioController.PlayUIClick() end
                if type(msg) == "string" then onToast(msg) end
                overlay:Destroy()
            end
        end)
    end

    waterBtn.Activated:Connect(function()
        if rfGarden then
            local _, msg = rfGarden:InvokeServer("Water", selectedPlot, nil)
            AudioController.PlayChimeChord({ 2, 7 })
            if type(msg) == "string" then onToast(msg) end
            refreshPlotStatus()
        end
    end)

    harvestBtn.Activated:Connect(function()
        if rfGarden then
            local ok, msg = rfGarden:InvokeServer("Harvest", selectedPlot, nil)
            if ok then AudioController.PlayChimeChord({ 0, 4, 7, 12 }) end
            if type(msg) == "string" then onToast(msg) end
            if ok then overlay:Destroy() end
        end
    end)

    refreshPlotStatus()
end

-- 3. COOKING HEARTH RECIPE BOOK
function ActivityModalsUI.OpenCookingModal(
    parentGui: ScreenGui,
    profile: { [string]: any },
    remotesFolder: Folder,
    onToast: (string) -> ()
)
    local overlay, content = createModalShell(parentGui, "AsteriaCookingModal", "Artisan Cooking Hearth & Recipes", 650, 430)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.fromScale(1, 1)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.fromScale(0, 0)
    scroll.ZIndex = 73
    scroll.Parent = content
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = scroll

    local rfCook = remotesFolder:FindFirstChild("CookingAction") :: RemoteFunction?

    for _, rec in ipairs(CraftingAndActivitiesData.Recipes) do
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, -8, 0, 68)
        card.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        card.ZIndex = 74
        card.Parent = scroll
        Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        local parts = {}
        for _, req in ipairs(rec.Ingredients) do
            local have = tonumber(profile.Inventory and profile.Inventory[req.ItemId]) or 0
            local nm = ItemData[req.ItemId] and ItemData[req.ItemId].Name or req.ItemId
            table.insert(parts, string.format("%s (%d/%d)", nm, have, req.Count))
        end

        local title = Instance.new("TextLabel")
        title.Position = UDim2.fromOffset(14, 8)
        title.Size = UDim2.new(1, -145, 0, 22)
        title.BackgroundTransparency = 1
        title.Font = ThemeConfig.Fonts.Heading
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextSize = 15
        title.TextColor3 = ThemeConfig.Colors.StardustGold
        title.Text = rec.Name
        title.ZIndex = 75
        title.Parent = card

        local ingLbl = Instance.new("TextLabel")
        ingLbl.Position = UDim2.fromOffset(14, 32)
        ingLbl.Size = UDim2.new(1, -145, 0, 28)
        ingLbl.BackgroundTransparency = 1
        ingLbl.TextWrapped = true
        ingLbl.Font = ThemeConfig.Fonts.Body
        ingLbl.TextXAlignment = Enum.TextXAlignment.Left
        ingLbl.TextSize = 12
        ingLbl.TextColor3 = ThemeConfig.Colors.MistSilver
        ingLbl.Text = "Ingredients: " .. table.concat(parts, "  ·  ")
        ingLbl.ZIndex = 75
        ingLbl.Parent = card

        local cookBtn = Instance.new("TextButton")
        cookBtn.AnchorPoint = Vector2.new(1, 0.5)
        cookBtn.Position = UDim2.new(1, -12, 0.5, 0)
        cookBtn.Size = UDim2.fromOffset(115, 38)
        cookBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
        cookBtn.Font = ThemeConfig.Fonts.Heading
        cookBtn.TextSize = 13
        cookBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
        cookBtn.Text = "✦ Cook Dish"
        cookBtn.ZIndex = 75
        cookBtn.Parent = card
        Instance.new("UICorner", cookBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        cookBtn.Activated:Connect(function()
            if rfCook then
                local ok, msg = rfCook:InvokeServer(rec.Id)
                if ok then
                    AudioController.PlayChimeChord({ 0, 4, 7, 12 })
                    overlay:Destroy()
                else
                    AudioController.PlayUIClick()
                end
                if type(msg) == "string" then onToast(msg) end
            end
        end)
    end
end

-- 4. STARLIGHT COTTAGE HOME CUSTOMIZATION STUDIO
function ActivityModalsUI.OpenHomeCustomizationModal(
    parentGui: ScreenGui,
    profile: { [string]: any },
    remotesFolder: Folder,
    onToast: (string) -> ()
)
    local _overlay, content = createModalShell(parentGui, "AsteriaHomeModal", "Starlight Cottage Interior & Garden Studio", 660, 440)
    local rfHome = remotesFolder:FindFirstChild("HomeCustomize") :: RemoteFunction?

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.fromScale(1, 1)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.fromScale(0, 0)
    scroll.ZIndex = 73
    scroll.Parent = content
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 7)
    layout.Parent = scroll

    for _, th in ipairs(CraftingAndActivitiesData.HomeCustomization.LightingThemes) do
        local owned = profile.HomeState and profile.HomeState.OwnedThemes and profile.HomeState.OwnedThemes[th.Id]
        local active = profile.HomeState and profile.HomeState.LightingTheme == th.Id
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 46)
        row.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        row.ZIndex = 74
        row.Parent = scroll
        Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(14, 0)
        lbl.Size = UDim2.new(1, -165, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = ThemeConfig.Fonts.Medium
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextSize = 14
        lbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
        lbl.Text = "Lighting Mood: " .. th.Name
        lbl.ZIndex = 75
        lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, -10, 0.5, 0)
        btn.Size = UDim2.fromOffset(140, 32)
        btn.BackgroundColor3 = if active then ThemeConfig.Colors.EmeraldBloom else ThemeConfig.Colors.NebulaViolet
        btn.Font = ThemeConfig.Fonts.Heading
        btn.TextSize = 12
        btn.TextColor3 = if active then ThemeConfig.Colors.DeepSpaceNavy else ThemeConfig.Colors.StarlightWhite
        btn.Text = if active then "Active" elseif owned then "Apply Mood" else ("Unlock (" .. tostring(th.Cost) .. " ✦)")
        btn.ZIndex = 75
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        btn.Activated:Connect(function()
            if rfHome then
                local ok, msg = rfHome:InvokeServer("SetLighting", th.Id)
                if ok then AudioController.PlayChimeChord({ 0, 7, 12 }) end
                if type(msg) == "string" then onToast(msg) end
            end
        end)
    end

    for _, furn in ipairs(CraftingAndActivitiesData.HomeCustomization.FurnitureUpgrades) do
        local owned = profile.HomeState and profile.HomeState.OwnedFurniture and profile.HomeState.OwnedFurniture[furn.Id]
        local placed = profile.HomeState and profile.HomeState.PlacedFurniture and profile.HomeState.PlacedFurniture[furn.Id]

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 48)
        row.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        row.ZIndex = 74
        row.Parent = scroll
        Instance.new("UICorner", row).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(14, 0)
        lbl.Size = UDim2.new(1, -165, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = ThemeConfig.Fonts.Medium
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextSize = 14
        lbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
        lbl.Text = string.format("[%s] %s", furn.Slot, furn.Name)
        lbl.ZIndex = 75
        lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, -10, 0.5, 0)
        btn.Size = UDim2.fromOffset(140, 32)
        btn.BackgroundColor3 = if placed then ThemeConfig.Colors.StardustGold else ThemeConfig.Colors.NebulaViolet
        btn.Font = ThemeConfig.Fonts.Heading
        btn.TextSize = 12
        btn.TextColor3 = if placed then ThemeConfig.Colors.DeepSpaceNavy else ThemeConfig.Colors.StarlightWhite
        btn.Text = if not owned then ("Buy (" .. tostring(furn.Cost) .. " ✦)") elseif placed then "Placed (Toggle)" else "Place Decor"
        btn.ZIndex = 75
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

        btn.Activated:Connect(function()
            if rfHome then
                local ok, msg = rfHome:InvokeServer("ToggleFurniture", furn.Id)
                if ok then AudioController.PlayChimeChord({ 2, 6, 11 }) end
                if type(msg) == "string" then onToast(msg) end
            end
        end)
    end
end

-- 5. INTERACTIVE LORE BOOK READER
function ActivityModalsUI.OpenLoreBookModal(parentGui: ScreenGui, titleText: string, bodyText: string)
    local _overlay, content = createModalShell(parentGui, "AsteriaLoreModal", titleText, 540, 300)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.TextWrapped = true
    lbl.Font = ThemeConfig.Fonts.Body
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
    lbl.LineHeight = 1.35
    lbl.TextSize = 16
    lbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
    lbl.Text = bodyText
    lbl.ZIndex = 74
    lbl.Parent = content
end

-- 6. HATSUKI COMPANION & SYNCHRONIZED INTERACTION MENU [H]
function ActivityModalsUI.OpenHatsukiBondModal(parentGui: ScreenGui, remotesFolder: Folder)
    local overlay, content = createModalShell(parentGui, "AsteriaBondModal", "Hatsuki · Companion & Synchronized Moments", 580, 410)
    local reHatsuki = remotesFolder:FindFirstChild("HatsukiCommand") :: RemoteEvent?

    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 42)
    topBar.BackgroundTransparency = 1
    topBar.ZIndex = 73
    topBar.Parent = content
    local topList = Instance.new("UIListLayout")
    topList.FillDirection = Enum.FillDirection.Horizontal
    topList.Padding = UDim.new(0, 8)
    topList.Parent = topBar

    for _, cmdInfo in ipairs({
        { Cmd = "SummonBesideMe", Label = "✦ Call Beside Me" },
        { Cmd = "FollowMe", Label = "Follow Together" },
        { Cmd = "WaitHere", Label = "Rest & Wait Here" },
    }) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(172, 36)
        b.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
        b.Font = ThemeConfig.Fonts.Heading
        b.TextSize = 13
        b.TextColor3 = ThemeConfig.Colors.StardustGold
        b.Text = cmdInfo.Label
        b.ZIndex = 74
        b.Parent = topBar
        Instance.new("UICorner", b).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        b.Activated:Connect(function()
            AudioController.PlayUIConfirm()
            if reHatsuki then reHatsuki:FireServer(cmdInfo.Cmd, nil) end
            overlay:Destroy()
        end)
    end

    local gridScroll = Instance.new("ScrollingFrame")
    gridScroll.Position = UDim2.fromOffset(0, 52)
    gridScroll.Size = UDim2.new(1, 0, 1, -54)
    gridScroll.BackgroundTransparency = 1
    gridScroll.BorderSizePixel = 0
    gridScroll.ScrollBarThickness = 4
    gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    gridScroll.CanvasSize = UDim2.fromScale(0, 0)
    gridScroll.ZIndex = 73
    gridScroll.Parent = content

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.fromOffset(262, 46)
    grid.CellPadding = UDim2.fromOffset(10, 8)
    grid.Parent = gridScroll

    for syncId, syncDef in pairs(AnimationRegistry.BondPairs) do
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
        btn.Font = ThemeConfig.Fonts.Heading
        btn.TextSize = 14
        btn.TextColor3 = ThemeConfig.Colors.StarlightWhite
        btn.Text = "♥  " .. syncDef.DisplayName
        btn.ZIndex = 74
        btn.Parent = gridScroll
        Instance.new("UICorner", btn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        local st = Instance.new("UIStroke")
        st.Color = ThemeConfig.Colors.AuroraPink
        st.Transparency = 0.45
        st.Thickness = 1.2
        st.Parent = btn

        btn.Activated:Connect(function()
            AudioController.PlayChimeChord({ 0, 4, 7, 11 })
            if reHatsuki then
                reHatsuki:FireServer("BondInteraction", syncId)
            end
            overlay:Destroy()
        end)
    end
end

return ActivityModalsUI
