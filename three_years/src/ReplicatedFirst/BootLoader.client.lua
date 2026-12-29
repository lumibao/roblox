--[[
	BootLoader.client.lua
	Runs before everything else (ReplicatedFirst) and gives the experience its
	own opening card instead of Roblox's default grey screen:

		THREE YEARS, A THOUSAND MEMORIES
		In Every Lifetime, I Would Still Find You.

	A thin line fills as the world replicates, then the card dissolves into the
	Memory Threshold. If loading takes longer than the player's patience, the
	card still gets out of the way.
]]

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

ReplicatedFirst:RemoveDefaultLoadingScreen()

local playerGui = player:WaitForChild("PlayerGui", 30)
if not playerGui then
	return
end

local gui = Instance.new("ScreenGui")
gui.Name = "ThreeYearsBoot"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 500
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local background = Instance.new("Frame")
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = Color3.fromRGB(10, 11, 18)
background.BorderSizePixel = 0
background.Parent = gui

local glow = Instance.new("UIGradient")
glow.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 26, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(12, 12, 20)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 14)),
})
glow.Rotation = 90
glow.Parent = background

local overline = Instance.new("TextLabel")
overline.Size = UDim2.new(0.9, 0, 0, 18)
overline.Position = UDim2.new(0.05, 0, 0.42, -46)
overline.BackgroundTransparency = 1
overline.Font = Enum.Font.GothamBold
overline.TextSize = 12
overline.TextColor3 = Color3.fromRGB(226, 188, 128)
overline.TextTransparency = 1
overline.Text = "FEBRUARY 25, 2027"
overline.Parent = background

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0.9, 0, 0, 92)
title.Position = UDim2.new(0.05, 0, 0.42, -22)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(248, 242, 231)
title.TextTransparency = 1
title.Text = "THREE YEARS, A THOUSAND MEMORIES"
title.Parent = background
local sizeConstraint = Instance.new("UITextSizeConstraint")
sizeConstraint.MaxTextSize = 46
sizeConstraint.MinTextSize = 18
sizeConstraint.Parent = title

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0.9, 0, 0, 26)
subtitle.Position = UDim2.new(0.05, 0, 0.42, 74)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 16
subtitle.TextColor3 = Color3.fromRGB(206, 214, 226)
subtitle.TextTransparency = 1
subtitle.Text = "In Every Lifetime, I Would Still Find You."
subtitle.Parent = background

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0)
track.Position = UDim2.fromScale(0.5, 0.62)
track.Size = UDim2.new(0.4, 0, 0, 2)
track.BackgroundColor3 = Color3.fromRGB(54, 50, 66)
track.BorderSizePixel = 0
track.Parent = background

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(226, 188, 128)
fill.BorderSizePixel = 0
fill.Parent = track

local function tween(instance, duration, properties)
	TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Sine), properties):Play()
end

tween(overline, 1.2, { TextTransparency = 0.1 })
tween(title, 1.6, { TextTransparency = 0 })
tween(subtitle, 1.8, { TextTransparency = 0.25 })

-- Replicate what we can, but never hold the player hostage to a slow asset.
local function preload()
	local assets = {}
	local world = workspace:FindFirstChild("ThreeYears")
	if world then
		for _, descendant in ipairs(world:GetDescendants()) do
			if descendant:IsA("Decal") or descendant:IsA("Sound") or descendant:IsA("ImageLabel") or descendant:IsA("Texture") then
				table.insert(assets, descendant)
			end
			if #assets >= 240 then
				break
			end
		end
	end
	if #assets > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
	end
end

task.spawn(function()
	local startedAt = os.clock()
	preload()
	local minimum = 2.6
	local elapsed = os.clock() - startedAt
	if elapsed < minimum then
		task.wait(minimum - elapsed)
	end
	tween(fill, 0.4, { Size = UDim2.fromScale(1, 1) })
	task.wait(0.5)
	tween(background, 1.2, { BackgroundTransparency = 1 })
	tween(title, 1.2, { TextTransparency = 1 })
	tween(subtitle, 1.2, { TextTransparency = 1 })
	tween(overline, 1.2, { TextTransparency = 1 })
	tween(track, 0.6, { BackgroundTransparency = 1 })
	tween(fill, 0.6, { BackgroundTransparency = 1 })
	task.wait(1.4)
	gui:Destroy()
end)

-- Hard fail-safe: never leave the card stuck on screen.
task.delay(25, function()
	if gui.Parent then
		gui:Destroy()
	end
end)

script:Destroy()
