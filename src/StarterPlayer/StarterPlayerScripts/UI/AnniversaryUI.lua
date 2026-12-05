--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    THE ROOM OF US — Anniversary Cipher Modal & Multi-Page Personalized Letter Reader UI
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local DefaultLetter = require(Config:WaitForChild("AnniversaryLetterContent"))

local AudioController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("AudioController"))

local ProposalDirector = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("ProposalDirector"))
local AnniversaryUI = {}

function AnniversaryUI.ShowLetterReader(parentGui: ScreenGui, letterData: any?, remotesFolder: Folder)
    local data = letterData or DefaultLetter
    local pages = data.Pages or DefaultLetter.Pages
    if #pages == 0 then
        return
    end

    local existing = parentGui:FindFirstChild("AnniversaryLetterModal")
    if existing then
        existing:Destroy()
    end

    local overlay = Instance.new("Frame")
    overlay.Name = "AnniversaryLetterModal"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
    overlay.BackgroundTransparency = 0.25
    overlay.ZIndex = 90
    overlay.Parent = parentGui

    local folio = Instance.new("Frame")
    folio.AnchorPoint = Vector2.new(0.5, 0.5)
    folio.Position = UDim2.fromScale(0.5, 0.52)
    folio.Size = UDim2.fromOffset(660, 500)
    folio.BackgroundColor3 = ThemeConfig.Colors.ParchmentCream
    folio.ZIndex = 91
    folio.Parent = overlay
    local fit = Instance.new("UIScale")
    fit.Parent = folio
    local function fitFolio()
        fit.Scale = math.min(1, overlay.AbsoluteSize.X * 0.92 / 660, overlay.AbsoluteSize.Y * 0.84 / 500)
    end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitFolio)
    fitFolio()
    Instance.new("UICorner", folio).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge

    local goldBorder = Instance.new("UIStroke")
    goldBorder.Color = ThemeConfig.Colors.StardustGold
    goldBorder.Thickness = 2.5
    goldBorder.Parent = folio

    TweenService:Create(folio, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.fromScale(0.5, 0.5),
    }):Play()

    -- Top Stardust Ribbon Header
    local topBanner = Instance.new("Frame")
    topBanner.Size = UDim2.new(1, 0, 0, 68)
    topBanner.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    topBanner.ZIndex = 92
    topBanner.Parent = folio
    Instance.new("UICorner", topBanner).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge

    local envTitle = Instance.new("TextLabel")
    envTitle.Position = UDim2.fromOffset(24, 10)
    envTitle.Size = UDim2.new(1, -130, 0, 26)
    envTitle.BackgroundTransparency = 1
    envTitle.Font = ThemeConfig.Fonts.Title
    envTitle.TextXAlignment = Enum.TextXAlignment.Left
    envTitle.TextSize = 18
    envTitle.TextColor3 = ThemeConfig.Colors.StardustGold
    envTitle.Text = "✦ " .. tostring(data.EnvelopeTitle or "For You")
    envTitle.ZIndex = 93
    envTitle.Parent = topBanner

    local sealSub = Instance.new("TextLabel")
    sealSub.Position = UDim2.fromOffset(24, 36)
    sealSub.Size = UDim2.new(1, -130, 0, 20)
    sealSub.BackgroundTransparency = 1
    sealSub.Font = ThemeConfig.Fonts.Medium
    sealSub.TextXAlignment = Enum.TextXAlignment.Left
    sealSub.TextSize = 13
    sealSub.TextColor3 = ThemeConfig.Colors.AuroraPink
    sealSub.Text = "Anniversary Keepsake  ·  " .. tostring(data.AnniversaryDisplayDate or "February 25, 2024")
    sealSub.ZIndex = 93
    sealSub.Parent = topBanner

    local closeBtn = Instance.new("TextButton")
    closeBtn.AnchorPoint = Vector2.new(1, 0.5)
    closeBtn.Position = UDim2.new(1, -18, 0.5, 0)
    closeBtn.Size = UDim2.fromOffset(88, 36)
    closeBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    closeBtn.Font = ThemeConfig.Fonts.Heading
    closeBtn.TextSize = 13
    closeBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    closeBtn.Text = "Close ✕"
    closeBtn.ZIndex = 94
    closeBtn.Parent = topBanner
    Instance.new("UICorner", closeBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    -- Page Content Container (animates smoothly on page flip!)
    local pageContainer = Instance.new("Frame")
    pageContainer.Position = UDim2.fromOffset(34, 84)
    pageContainer.Size = UDim2.new(1, -68, 1, -158)
    pageContainer.BackgroundTransparency = 1
    pageContainer.ZIndex = 92
    pageContainer.Parent = folio

    local pageHeader = Instance.new("TextLabel")
    pageHeader.Size = UDim2.new(1, 0, 0, 32)
    pageHeader.BackgroundTransparency = 1
    pageHeader.Font = ThemeConfig.Fonts.SerifTitle
    pageHeader.TextXAlignment = Enum.TextXAlignment.Left
    pageHeader.TextSize = 28
    pageHeader.TextColor3 = ThemeConfig.Colors.TwilightPurple
    pageHeader.ZIndex = 93
    pageHeader.Parent = pageContainer

    local pageSub = Instance.new("TextLabel")
    pageSub.Position = UDim2.fromOffset(0, 34)
    pageSub.Size = UDim2.new(1, 0, 0, 20)
    pageSub.BackgroundTransparency = 1
    pageSub.Font = ThemeConfig.Fonts.Heading
    pageSub.TextXAlignment = Enum.TextXAlignment.Left
    pageSub.TextSize = 13
    pageSub.TextColor3 = ThemeConfig.Colors.NebulaViolet
    pageSub.ZIndex = 93
    pageSub.Parent = pageContainer

    local bodyScroll = Instance.new("ScrollingFrame")
    bodyScroll.Position = UDim2.fromOffset(0, 62)
    bodyScroll.Size = UDim2.new(1, 0, 1, -92)
    bodyScroll.BackgroundTransparency = 1
    bodyScroll.BorderSizePixel = 0
    bodyScroll.ScrollBarThickness = 4
    bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    bodyScroll.CanvasSize = UDim2.fromScale(0, 0)
    bodyScroll.ZIndex = 93
    bodyScroll.Parent = pageContainer

    local bodyText = Instance.new("TextLabel")
    bodyText.Size = UDim2.new(1, -10, 0, 0)
    bodyText.AutomaticSize = Enum.AutomaticSize.Y
    bodyText.BackgroundTransparency = 1
    bodyText.TextWrapped = true
    bodyText.Font = ThemeConfig.Fonts.Body
    bodyText.TextXAlignment = Enum.TextXAlignment.Left
    bodyText.TextYAlignment = Enum.TextYAlignment.Top
    bodyText.LineHeight = 1.32
    bodyText.TextSize = 16
    bodyText.TextColor3 = ThemeConfig.Colors.ParchmentInk
    bodyText.ZIndex = 94
    bodyText.Parent = bodyScroll

    local sigLabel = Instance.new("TextLabel")
    sigLabel.AnchorPoint = Vector2.new(0, 1)
    sigLabel.Position = UDim2.fromScale(0, 1)
    sigLabel.Size = UDim2.new(1, 0, 0, 24)
    sigLabel.BackgroundTransparency = 1
    sigLabel.Font = ThemeConfig.Fonts.Italic
    sigLabel.TextXAlignment = Enum.TextXAlignment.Right
    sigLabel.TextSize = 16
    sigLabel.TextColor3 = ThemeConfig.Colors.TwilightPurple
    sigLabel.ZIndex = 93
    sigLabel.Parent = pageContainer

    -- Footer Page Controls
    local footer = Instance.new("Frame")
    footer.AnchorPoint = Vector2.new(0, 1)
    footer.Position = UDim2.new(0, 24, 1, -16)
    footer.Size = UDim2.new(1, -48, 0, 44)
    footer.BackgroundTransparency = 1
    footer.ZIndex = 93
    footer.Parent = folio

    local prevBtn = Instance.new("TextButton")
    prevBtn.Size = UDim2.fromOffset(124, 38)
    prevBtn.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    prevBtn.Font = ThemeConfig.Fonts.Heading
    prevBtn.TextSize = 13
    prevBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    prevBtn.Text = "‹ Previous Page"
    prevBtn.ZIndex = 94
    prevBtn.Parent = footer
    Instance.new("UICorner", prevBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local readTogetherBtn = Instance.new("TextButton")
    readTogetherBtn.AnchorPoint = Vector2.new(0.5, 0)
    readTogetherBtn.Position = UDim2.new(0.43, 0, 0, 0)
    readTogetherBtn.Size = UDim2.fromOffset(195, 38)
    readTogetherBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    readTogetherBtn.Font = ThemeConfig.Fonts.Heading
    readTogetherBtn.TextSize = 13
    readTogetherBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    readTogetherBtn.Text = "✦ Read with Hatsuki"
    readTogetherBtn.ZIndex = 94
    readTogetherBtn.Parent = footer
    Instance.new("UICorner", readTogetherBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local pageCountLbl = Instance.new("TextLabel")
    pageCountLbl.AnchorPoint = Vector2.new(0.5, 0)
    pageCountLbl.Position = UDim2.new(0.71, 0, 0, 0)
    pageCountLbl.Size = UDim2.fromOffset(96, 38)
    pageCountLbl.BackgroundTransparency = 1
    pageCountLbl.Font = ThemeConfig.Fonts.Heading
    pageCountLbl.TextSize = 13
    pageCountLbl.TextColor3 = ThemeConfig.Colors.TwilightPurple
    pageCountLbl.ZIndex = 94
    pageCountLbl.Parent = footer

    local nextBtn = Instance.new("TextButton")
    nextBtn.AnchorPoint = Vector2.new(1, 0)
    nextBtn.Position = UDim2.fromScale(1, 0)
    nextBtn.Size = UDim2.fromOffset(124, 38)
    nextBtn.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    nextBtn.Font = ThemeConfig.Fonts.Heading
    nextBtn.TextSize = 13
    nextBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    nextBtn.Text = "Next Page ›"
    nextBtn.ZIndex = 94
    nextBtn.Parent = footer
    Instance.new("UICorner", nextBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local currentPage = 1
    local function renderPage(idx: number, direction: number)
        currentPage = math.clamp(idx, 1, #pages)
        local p = pages[currentPage]
        pageContainer.Position = UDim2.fromOffset(34 + direction * 22, 84)
        TweenService:Create(pageContainer, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(34, 84),
        }):Play()

        pageHeader.Text = tostring(p.Header or "")
        pageSub.Text = tostring(p.Subheader or "")
        bodyText.Text = tostring(p.Body or "")
        bodyScroll.CanvasPosition = Vector2.zero
        sigLabel.Text = if currentPage == #pages then tostring(data.SignatureLine or "") else tostring(p.FooterNote or "")
        pageCountLbl.Text = string.format("Page %d / %d", currentPage, #pages)
        prevBtn.BackgroundTransparency = if currentPage == 1 then 0.45 else 0
        nextBtn.BackgroundTransparency = 0
        nextBtn.Text = if currentPage == #pages then "Continue ✦" else "Next Page ›"
    end

    prevBtn.Activated:Connect(function()
        if currentPage > 1 then
            AudioController.PlayUIClick()
            renderPage(currentPage - 1, -1)
        end
    end)

    nextBtn.Activated:Connect(function()
        if currentPage < #pages then
            AudioController.PlayUIClick()
            renderPage(currentPage + 1, 1)
        elseif pages[currentPage].TriggersProposal then
            nextBtn.Active = false
            pageSub.Text = tostring(data.PreProposalTransitionPrompt or "There is one more thing...")
            task.wait(2)
            overlay:Destroy()
            ProposalDirector.Play(remotesFolder, false)
        end
    end)

    readTogetherBtn.Activated:Connect(function()
        AudioController.PlayChimeChord({ 0, 4, 7, 12 })
        local ev = remotesFolder:FindFirstChild("HatsukiCommand") :: RemoteEvent?
        if ev then
            ev:FireServer("BondInteraction", "ReadLetterTogether")
        end
    end)

    closeBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        overlay:Destroy()
    end)

    AudioController.PlayChimeChord({ 0, 4, 7, 11 })
    renderPage(1, 0)
end

function AnniversaryUI.ShowCipherModal(
    parentGui: ScreenGui,
    mode: string,
    remotesFolder: Folder,
    onToast: (string) -> ()
)
    local existing = parentGui:FindFirstChild("AnniversaryCipherModal")
    if existing then existing:Destroy() end

    local overlay = Instance.new("Frame")
    overlay.Name = "AnniversaryCipherModal"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
    overlay.BackgroundTransparency = 0.3
    overlay.ZIndex = 88
    overlay.Parent = parentGui

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(440, 260)
    card.BackgroundColor3 = ThemeConfig.Colors.DeepSpaceNavy
    card.ZIndex = 89
    card.Parent = overlay
    Instance.new("UICorner", card).CornerRadius = ThemeConfig.Dimensions.CornerRadiusLarge
    local st = Instance.new("UIStroke")
    st.Color = ThemeConfig.Colors.StardustGold
    st.Thickness = 2
    st.Parent = card

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromOffset(20, 18)
    title.Size = UDim2.new(1, -40, 0, 28)
    title.BackgroundTransparency = 1
    title.Font = ThemeConfig.Fonts.Title
    title.TextSize = 18
    title.TextColor3 = ThemeConfig.Colors.StardustGold
    title.Text = "✦ Star-Sealed Date Cipher ✦"
    title.ZIndex = 90
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Position = UDim2.fromOffset(24, 52)
    desc.Size = UDim2.new(1, -48, 0, 44)
    desc.BackgroundTransparency = 1
    desc.TextWrapped = true
    desc.Font = ThemeConfig.Fonts.Body
    desc.TextSize = 13
    desc.TextColor3 = ThemeConfig.Colors.MistSilver
    desc.Text = "Inscribe the cherished eight-digit anniversary date (MM / DD / YYYY) to awaken this constellation seal:"
    desc.ZIndex = 90
    desc.Parent = card

    local inputBox = Instance.new("TextBox")
    inputBox.AnchorPoint = Vector2.new(0.5, 0)
    inputBox.Position = UDim2.new(0.5, 0, 0, 112)
    inputBox.Size = UDim2.fromOffset(280, 44)
    inputBox.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    inputBox.Font = ThemeConfig.Fonts.Title
    inputBox.TextSize = 20
    inputBox.TextColor3 = ThemeConfig.Colors.StarlightWhite
    inputBox.PlaceholderText = "02 / 25 / 2024"
    inputBox.Text = ""
    inputBox.ZIndex = 90
    inputBox.Parent = card
    Instance.new("UICorner", inputBox).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local unlockBtn = Instance.new("TextButton")
    unlockBtn.Position = UDim2.fromOffset(55, 178)
    unlockBtn.Size = UDim2.fromOffset(185, 42)
    unlockBtn.BackgroundColor3 = ThemeConfig.Colors.NebulaViolet
    unlockBtn.Font = ThemeConfig.Fonts.Heading
    unlockBtn.TextSize = 14
    unlockBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    unlockBtn.Text = "✦ Awaken Seal"
    unlockBtn.ZIndex = 90
    unlockBtn.Parent = card
    Instance.new("UICorner", unlockBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Position = UDim2.fromOffset(255, 178)
    cancelBtn.Size = UDim2.fromOffset(130, 42)
    cancelBtn.BackgroundColor3 = ThemeConfig.Colors.TwilightPurple
    cancelBtn.Font = ThemeConfig.Fonts.Heading
    cancelBtn.TextSize = 14
    cancelBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    cancelBtn.Text = "Close"
    cancelBtn.ZIndex = 90
    cancelBtn.Parent = card
    Instance.new("UICorner", cancelBtn).CornerRadius = ThemeConfig.Dimensions.CornerRadiusSmall

    unlockBtn.Activated:Connect(function()
        AudioController.PlayUIConfirm()
        local code = inputBox.Text
        local ok = false
        local msg = ""
        if mode == "ArchiveCipher" then
            local rf = remotesFolder:FindFirstChild("PuzzleAction") :: RemoteFunction?
            if rf then ok, msg = rf:InvokeServer("AnniversaryCipherLock", code) end
        elseif mode == "DeskLatch" then
            local rf = remotesFolder:FindFirstChild("AnniversaryAction") :: RemoteFunction?
            if rf then ok, msg = rf:InvokeServer("OpenSecretCompartment", code) end
        else
            local rf = remotesFolder:FindFirstChild("AnniversaryAction") :: RemoteFunction?
            if rf then
                ok, msg = rf:InvokeServer("UnlockWithDate", code)
                if ok then
                    rf:InvokeServer("EnterRoom", "")
                end
            end
        end
        if type(msg) == "string" and #msg > 0 then
            onToast(msg)
        end
        if ok then
            AudioController.PlayChimeChord({ 0, 4, 7, 12, 16 })
            overlay:Destroy()
        end
    end)

    cancelBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        overlay:Destroy()
    end)
end

return AnniversaryUI
