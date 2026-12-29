--[[
	Boot.client.lua
	A black door with the museum's name on it, gone as soon as the client says it
	is ready. It removes itself after eight seconds no matter what, so a fault in
	the client cannot leave a player staring at a black screen forever.
]]

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screen = Instance.new("ScreenGui")
screen.Name = "MoBoot"
screen.IgnoreGuiInset = true
screen.DisplayOrder = 100
screen.ResetOnSpawn = false
screen.Parent = playerGui

local black = Instance.new("Frame")
black.Name = "Curtain"
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.fromRGB(8, 8, 9)
black.BorderSizePixel = 0
black.Parent = screen

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 44)
title.Position = UDim2.new(0, 0, 0.5, -30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamMedium
title.Text = "THE MUSEUM OF US"
title.TextColor3 = Color3.fromRGB(201, 162, 39)
title.TextScaled = true
title.Parent = black

local note = Instance.new("TextLabel")
note.Size = UDim2.new(1, 0, 0, 22)
note.Position = UDim2.new(0, 0, 0.5, 22)
note.BackgroundTransparency = 1
note.Font = Enum.Font.Gotham
note.Text = "unlocking the doors"
note.TextColor3 = Color3.fromRGB(150, 146, 138)
note.TextScaled = true
note.Parent = black

local function reveal()
	if not screen.Parent then
		return
	end
	local tween = TweenService:Create(black, TweenInfo.new(1.2, Enum.EasingStyle.Sine), {
		BackgroundTransparency = 1,
	})
	tween:Play()
	TweenService:Create(title, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	TweenService:Create(note, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	tween.Completed:Wait()
	screen:Destroy()
end

task.spawn(function()
	for _ = 1, 80 do
		if not screen.Parent then
			return
		end
		local client = playerGui:FindFirstChild("MoReady")
		if client then
			break
		end
		task.wait(0.1)
	end
	reveal()
end)

task.delay(8, reveal)
