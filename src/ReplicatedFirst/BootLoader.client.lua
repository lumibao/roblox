--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    ReplicatedFirst Loading & Celestial Introduction Sequence
]]

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

pcall(function()
    ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local player = Players.LocalPlayer
if not player then
    return
end
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AsteriaBootLoadingGui"
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 1000
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(11, 14, 30) -- Deep Space Navy
backdrop.BorderSizePixel = 0
backdrop.Parent = screenGui

local gradient = Instance.new("UIGradient")
gradient.Rotation = 45
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(11, 14, 30)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 27, 58)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 31, 78)),
})
gradient.Parent = backdrop

-- Decorative twinkling stars
for i = 1, 28 do
    local star = Instance.new("Frame")
    star.Size = UDim2.fromOffset((i % 3) + 2, (i % 3) + 2)
    star.Position = UDim2.fromScale(((i * 37) % 97) / 100, ((i * 53) % 91) / 100)
    star.BackgroundColor3 = if i % 4 == 0 then Color3.fromRGB(251, 191, 36) elseif i % 3 == 0 then Color3.fromRGB(244, 114, 182) else Color3.fromRGB(248, 250, 252)
    star.BackgroundTransparency = 0.25
    star.BorderSizePixel = 0
    local cr = Instance.new("UICorner")
    cr.CornerRadius = UDim.new(1, 0)
    cr.Parent = star
    star.Parent = backdrop
end

local centerBox = Instance.new("Frame")
centerBox.AnchorPoint = Vector2.new(0.5, 0.5)
centerBox.Position = UDim2.fromScale(0.5, 0.5)
centerBox.Size = UDim2.fromOffset(540, 260)
centerBox.BackgroundTransparency = 1
centerBox.Parent = backdrop

local crest = Instance.new("TextLabel")
crest.Size = UDim2.new(1, 0, 0, 36)
crest.BackgroundTransparency = 1
crest.Font = Enum.Font.GothamMedium
crest.TextSize = 16
crest.TextColor3 = Color3.fromRGB(251, 191, 36)
crest.Text = "✦   A N I M E   F A N T A S Y   A D V E N T U R E   ✦"
crest.Parent = centerBox

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(0, 40)
title.Size = UDim2.new(1, 0, 0, 62)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 52
title.TextColor3 = Color3.fromRGB(248, 250, 252)
title.Text = "A S T E R I A"
title.Parent = centerBox

local subtitle = Instance.new("TextLabel")
subtitle.Position = UDim2.fromOffset(0, 102)
subtitle.Size = UDim2.new(1, 0, 0, 28)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.GothamMedium
subtitle.TextSize = 18
subtitle.TextColor3 = Color3.fromRGB(244, 114, 182)
subtitle.Text = "THE WORLD I BUILT FOR YOU"
subtitle.Parent = centerBox

local barBg = Instance.new("Frame")
barBg.AnchorPoint = Vector2.new(0.5, 0)
barBg.Position = UDim2.new(0.5, 0, 0, 162)
barBg.Size = UDim2.fromOffset(380, 8)
barBg.BackgroundColor3 = Color3.fromRGB(22, 27, 58)
barBg.BorderSizePixel = 0
barBg.Parent = centerBox
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = barBg

local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0.08, 1)
barFill.BackgroundColor3 = Color3.fromRGB(251, 191, 36)
barFill.BorderSizePixel = 0
barFill.Parent = barBg
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = barFill

local statusText = Instance.new("TextLabel")
statusText.Position = UDim2.fromOffset(0, 182)
statusText.Size = UDim2.new(1, 0, 0, 24)
statusText.BackgroundTransparency = 1
statusText.Font = Enum.Font.Gotham
statusText.TextSize = 13
statusText.TextColor3 = Color3.fromRGB(194, 203, 224)
statusText.Text = "Awakening constellations & purple tulip valleys..."
statusText.Parent = centerBox

local dismissed = false
local function finishLoading()
    if dismissed then
        return
    end
    dismissed = true
    TweenService:Create(barFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(1, 1) }):Play()
    statusText.Text = "Starlight aligned."
    task.wait(0.3)

    local fade = TweenService:Create(backdrop, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
    for _, desc in ipairs(backdrop:GetDescendants()) do
        if desc:IsA("TextLabel") then
            TweenService:Create(desc, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
        elseif desc:IsA("Frame") then
            TweenService:Create(desc, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
        end
    end
    fade:Play()
    fade.Completed:Wait()
    screenGui:Destroy()
end

task.spawn(function()
    local steps = {
        { Pct = 0.30, Text = "Preparing the Tree of First Meeting..." },
        { Pct = 0.58, Text = "Lighting the lanterns of Lunaria..." },
        { Pct = 0.84, Text = "Tuning regional harmonies & companion rigs..." },
        { Pct = 1.00, Text = "Entering Asteria..." },
    }
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        ContentProvider:PreloadAsync({ rs })
    end)
    for _, st in ipairs(steps) do
        if dismissed then break end
        statusText.Text = st.Text
        TweenService:Create(barFill, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(st.Pct, 1) }):Play()
        task.wait(0.28)
    end
    finishLoading()
end)
