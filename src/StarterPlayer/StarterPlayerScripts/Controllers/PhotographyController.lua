--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    In-Game Photography Viewfinder Mode (Framing, Rule-of-Thirds, Zoom, Filters, Subject Detection, & Album Save)
    Note: Captures & stores authentic in-game photo compositions to your Photo Album & Cottage/Room-of-Us Photo Walls
    (does not claim external OS device gallery export).
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local AudioController = require(script.Parent:WaitForChild("AudioController"))
local PlayerMovementController = require(script.Parent:WaitForChild("PlayerMovementController"))

local FILTERS = {
    { Id = "TwilightBloom", Label = "Twilight Bloom", Tint = Color3.fromRGB(245, 232, 255), Sat = 0.22, Contrast = 0.12 },
    { Id = "SakuraWarmth", Label = "Sakura Warmth", Tint = Color3.fromRGB(255, 228, 236), Sat = 0.18, Contrast = 0.08 },
    { Id = "StarlightCrisp", Label = "Starlight Crisp", Tint = Color3.fromRGB(224, 242, 255), Sat = 0.28, Contrast = 0.18 },
    { Id = "NostalgicGold", Label = "Golden Keepsake", Tint = Color3.fromRGB(255, 236, 198), Sat = -0.08, Contrast = 0.14 },
}

local PhotographyController = {}
PhotographyController.IsActive = false
PhotographyController._gui = nil :: ScreenGui?
PhotographyController._filterIndex = 1
PhotographyController._fov = 55
PhotographyController._previousFov = nil :: number?
PhotographyController._photoCamera = nil :: Camera?
PhotographyController._remotes = nil :: Folder?
PhotographyController._onStatusToast = nil :: ((string) -> ())?

local function detectFramedSubject(): (string, string, string, boolean)
    local cam = Workspace.CurrentCamera
    local player = Players.LocalPlayer
    local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local pos = if hrp then hrp.Position else (if cam then cam.CFrame.Position else Vector3.zero)
    local regId = WorldData.GetRegionAtPosition(pos)
    local reg = WorldData.Regions[regId] or WorldData.Regions.ForgottenGarden

    local withHatsuki = false
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local hatsuki = world and world:FindFirstChild("Hatsuki", true)
    if hatsuki and hatsuki:IsA("Model") and hatsuki.PrimaryPart and cam then
        local _, onScreen = cam:WorldToViewportPoint(hatsuki.PrimaryPart.Position)
        local dist = (hatsuki.PrimaryPart.Position - cam.CFrame.Position).Magnitude
        if onScreen and dist < 65 then
            withHatsuki = true
        end
    end

    local bestSubject = reg.Name .. " Vista"
    if cam then
        for _, lm in ipairs(reg.Landmarks) do
            local _, visible = cam:WorldToViewportPoint(lm.Position)
            local dist = (lm.Position - cam.CFrame.Position).Magnitude
            if visible and dist < 240 then
                bestSubject = lm.Name
                break
            end
        end
    end

    if withHatsuki then
        bestSubject = bestSubject .. " (with Hatsuki)"
    end
    return regId, reg.Name, bestSubject, withHatsuki
end

local function applyFilterPreview(idx: number?)
    local cc = Lighting:FindFirstChild("AsteriaPhotoFilterCC") :: ColorCorrectionEffect?
    if not idx then
        if cc then cc.Enabled = false end
        return
    end
    if not cc then
        local created = Instance.new("ColorCorrectionEffect")
        created.Name = "AsteriaPhotoFilterCC"
        created.Parent = Lighting
        cc = created
    end
    local f = FILTERS[idx] or FILTERS[1]
    local activeCc = cc :: ColorCorrectionEffect
    activeCc.TintColor = f.Tint
    activeCc.Saturation = f.Sat
    activeCc.Contrast = f.Contrast
    activeCc.Enabled = true
end

function PhotographyController.Close()
    if not PhotographyController.IsActive then
        return
    end
    PhotographyController.IsActive = false
    applyFilterPreview(nil)
    local cam = PhotographyController._photoCamera
    if cam and cam == Workspace.CurrentCamera and PhotographyController._previousFov then
        cam.FieldOfView = PhotographyController._previousFov
    end
    PhotographyController._photoCamera = nil
    PhotographyController._previousFov = nil
    PlayerMovementController.SetPhotoCameraActive(false)
    if PhotographyController._gui then
        PhotographyController._gui:Destroy()
        PhotographyController._gui = nil
    end
end

function PhotographyController.Toggle()
    if PhotographyController.IsActive then
        PhotographyController.Close()
        return
    end

    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChild("PlayerGui")
    local cam = Workspace.CurrentCamera
    if not playerGui or not cam then
        return
    end
    if cam.CameraType ~= Enum.CameraType.Custom then
        if PhotographyController._onStatusToast then PhotographyController._onStatusToast("Photo mode is unavailable during this scene.") end
        return
    end

    PhotographyController.IsActive = true
    PhotographyController._photoCamera = cam
    PhotographyController._previousFov = cam.FieldOfView
    PlayerMovementController.SetPhotoCameraActive(true)
    PhotographyController._fov = 55
    cam.FieldOfView = PhotographyController._fov
    applyFilterPreview(PhotographyController._filterIndex)

    local gui = Instance.new("ScreenGui")
    gui.Name = "AsteriaPhotoViewfinder"
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 320
    gui.ResetOnSpawn = false
    gui.Parent = playerGui
    PhotographyController._gui = gui

    -- Rule-of-thirds composition lines
    for _, frac in ipairs({ 0.333, 0.666 }) do
        local vLine = Instance.new("Frame")
        vLine.Position = UDim2.fromScale(frac, 0.08)
        vLine.Size = UDim2.new(0, 1, 0.78, 0)
        vLine.BackgroundColor3 = ThemeConfig.Colors.StarlightWhite
        vLine.BackgroundTransparency = 0.72
        vLine.BorderSizePixel = 0
        vLine.Parent = gui

        local hLine = Instance.new("Frame")
        hLine.Position = UDim2.fromScale(0.06, 0.08 + 0.78 * frac)
        hLine.Size = UDim2.new(0.88, 0, 0, 1)
        hLine.BackgroundColor3 = ThemeConfig.Colors.StarlightWhite
        hLine.BackgroundTransparency = 0.72
        hLine.BorderSizePixel = 0
        hLine.Parent = gui
    end

    local flashFrame = Instance.new("Frame")
    flashFrame.Size = UDim2.fromScale(1, 1)
    flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
    flashFrame.BackgroundTransparency = 1
    flashFrame.BorderSizePixel = 0
    flashFrame.ZIndex = 20
    flashFrame.Parent = gui

    -- Bottom Camera Control Bar
    local bar = Instance.new("Frame")
    bar.AnchorPoint = Vector2.new(0.5, 1)
    bar.Position = UDim2.new(0.5, 0, 0.97, 0)
    bar.Size = UDim2.fromOffset(760, 84)
    bar.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    bar.BackgroundTransparency = 0.14
    bar.Parent = gui
    local barScale = Instance.new("UIScale")
    barScale.Parent = bar
    local function fitBar()
        barScale.Scale = math.min(1, math.max(0.1, gui.AbsoluteSize.X * 0.94 / 760), math.max(0.1, gui.AbsoluteSize.Y * 0.35 / 84))
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBar)
    fitBar()
    local bc = Instance.new("UICorner")
    bc.CornerRadius = ThemeConfig.Dimensions.CornerRadiusMedium
    bc.Parent = bar
    local bs = Instance.new("UIStroke")
    bs.Color = ThemeConfig.Colors.StardustGold
    bs.Thickness = 1.4
    bs.Parent = bar

    local subjectLabel = Instance.new("TextLabel")
    subjectLabel.Position = UDim2.fromOffset(18, 8)
    subjectLabel.Size = UDim2.fromOffset(420, 22)
    subjectLabel.BackgroundTransparency = 1
    subjectLabel.Font = ThemeConfig.Fonts.Heading
    subjectLabel.TextXAlignment = Enum.TextXAlignment.Left
    subjectLabel.TextSize = 14
    subjectLabel.TextColor3 = ThemeConfig.Colors.StardustGold
    subjectLabel.Text = "✦ Framing Composition..."
    subjectLabel.Parent = bar

    local captionBox = Instance.new("TextBox")
    captionBox.Position = UDim2.fromOffset(18, 36)
    captionBox.Size = UDim2.fromOffset(270, 34)
    captionBox.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    captionBox.Font = ThemeConfig.Fonts.Body
    captionBox.TextSize = 13
    captionBox.TextColor3 = ThemeConfig.Colors.StarlightWhite
    captionBox.PlaceholderText = "Optional photo caption..."
    captionBox.Text = "Under the stars of Asteria"
    captionBox.ClearTextOnFocus = false
    captionBox.Parent = bar
    Instance.new("UICorner", captionBox).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local function makeBtn(txt: string, x: number, w: number, accent: Color3): TextButton
        local b = Instance.new("TextButton")
        b.Position = UDim2.fromOffset(x, 34)
        b.Size = UDim2.fromOffset(w, 38)
        b.BackgroundColor3 = accent
        b.Font = ThemeConfig.Fonts.Heading
        b.TextSize = 13
        b.TextColor3 = ThemeConfig.Colors.StarlightWhite
        b.Text = txt
        b.Parent = bar
        Instance.new("UICorner", b).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall
        return b
    end

    local filterBtn = makeBtn("Filter: " .. FILTERS[PhotographyController._filterIndex].Label, 300, 158, ThemeConfig.Colors.TwilightPurple)
    local zoomInBtn = makeBtn("Zoom +", 468, 68, ThemeConfig.Colors.MidnightIndigo)
    local zoomOutBtn = makeBtn("Zoom -", 542, 68, ThemeConfig.Colors.MidnightIndigo)
    local snapBtn = makeBtn("✦ Capture", 618, 82, ThemeConfig.Colors.NebulaViolet)
    local exitBtn = makeBtn("✕", 706, 38, ThemeConfig.Colors.CrimsonWarning)

    filterBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        PhotographyController._filterIndex = (PhotographyController._filterIndex % #FILTERS) + 1
        filterBtn.Text = "Filter: " .. FILTERS[PhotographyController._filterIndex].Label
        applyFilterPreview(PhotographyController._filterIndex)
    end)

    zoomInBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        PhotographyController._fov = math.max(25, PhotographyController._fov - 8)
        cam.FieldOfView = PhotographyController._fov
    end)

    zoomOutBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        PhotographyController._fov = math.min(85, PhotographyController._fov + 8)
        cam.FieldOfView = PhotographyController._fov
    end)

    local capturePending = false
    snapBtn.Activated:Connect(function()
        if capturePending then return end
        capturePending = true
        AudioController.PlayChimeChord({ 0, 7, 12 })
        flashFrame.BackgroundTransparency = 0.15
        TweenService:Create(flashFrame, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()

        local regId, regName, subject, withHatsuki = detectFramedSubject()
        local caption = captionBox.Text
        local filterLabel = FILTERS[PhotographyController._filterIndex].Label
        local fov = PhotographyController._fov
        local rf = PhotographyController._remotes and PhotographyController._remotes:FindFirstChild("PhotoCapture") :: RemoteFunction?
        if rf then
            task.spawn(function()
                local called, _ok, msg = pcall(function() return rf:InvokeServer({
                    RegionId = regId,
                    RegionName = regName,
                    Subject = subject,
                    Filter = filterLabel,
                    Caption = caption,
                    FOV = fov,
                    WithHatsuki = withHatsuki,
                }) end)
                capturePending = false
                if PhotographyController._onStatusToast then
                    if called and type(msg) == "string" then PhotographyController._onStatusToast(msg)
                    elseif not called then PhotographyController._onStatusToast("Could not save this composition. Please try again.") end
                end
            end)
        else
            capturePending = false
            if PhotographyController._onStatusToast then PhotographyController._onStatusToast("Photo saving is unavailable.") end
        end
    end)

    exitBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        PhotographyController.Close()
    end)

    task.spawn(function()
        while PhotographyController.IsActive and gui.Parent do
            local _, regName, subject = detectFramedSubject()
            subjectLabel.Text = string.format("✦ %s  ·  %s  (FOV %d°)", regName, subject, PhotographyController._fov)
            task.wait(0.25)
        end
    end)
end

function PhotographyController.Init(remotesFolder: Folder, toastCallback: (string) -> ())
    PhotographyController._remotes = remotesFolder
    PhotographyController._onStatusToast = toastCallback

    Players.LocalPlayer.CharacterRemoving:Connect(function()
        PhotographyController.Close()
    end)
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.KeyCode == Enum.KeyCode.P then
            PhotographyController.Toggle()
        end
    end)
end

return PhotographyController
