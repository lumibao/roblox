--[[
	DiscoveryController.lua
	The card that opens when you touch a memory object outdoors.

	It is deliberately the same language as the frames inside: a title, a body, a
	numbered plate, and — if the slot is still empty — the words that say so. A
	voice recording, if you ever add one, plays from here.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Media = require(ReplicatedStorage.Shared.Media)
local UI = require(ReplicatedStorage.Shared.UI)
local World = require(ReplicatedStorage.Shared.World)

local DiscoveryController = {}

local player = Players.LocalPlayer
local screen, panel, backdrop
local titleLabel, bodyLabel, needsLabel, plateLabel, indexLabel, slotLabel
local photoArea, photoImage, plateArt
local voice
local currentKey = nil

local function build()
	screen = UI.Screen("MoDiscovery", 18)
	backdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 6, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	panel = UI.New("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 760, 0, 460),
		BackgroundColor3 = Config.Colors.Panel,
		BorderSizePixel = 0,
		Visible = false,
		Parent = backdrop,
	})
	UI.Corner(panel, 4)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.25)

	photoArea = UI.New("Frame", {
		Name = "PhotoArea",
		Position = UDim2.new(0, 24, 0, 24),
		Size = UDim2.new(0, 250, 0, 300),
		BackgroundColor3 = Color3.fromRGB(17, 17, 19),
		BorderSizePixel = 0,
		Parent = panel,
	})
	UI.Corner(photoArea, 3)
	UI.Stroke(photoArea, Config.Colors.BrassDim, 1, 0.45)

	plateArt = UI.New("Frame", {
		Name = "PlateArt",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = photoArea,
	})
	local medallion = UI.New("Frame", {
		Name = "Medallion",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -30),
		Size = UDim2.new(0, 96, 0, 96),
		BackgroundColor3 = Color3.fromRGB(20, 19, 18),
		BorderSizePixel = 0,
		Parent = plateArt,
	})
	UI.Corner(medallion, 48)
	UI.Stroke(medallion, Config.Colors.Brass, 2, 0.35)
	plateLabel = UI.Label({
		Name = "PlateNumber",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 32,
		TextColor3 = Config.Colors.Brass,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Parent = medallion,
	})
	slotLabel = UI.Label({
		Name = "PlateCaption",
		Text = "AWAITING PHOTOGRAPH",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 13,
		TextColor3 = Config.Colors.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -46),
		Size = UDim2.new(0.9, 0, 0, 18),
		Parent = plateArt,
	})
	indexLabel = UI.Label({
		Name = "PlateIndex",
		Text = "",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(120, 108, 92),
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0.9, 0, 0, 16),
		Parent = plateArt,
	})
	photoImage = UI.New("ImageLabel", {
		Name = "Photo",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Crop,
		Image = "",
		Visible = false,
		Parent = photoArea,
	})
	UI.Corner(photoImage, 3)

	titleLabel = UI.Label({
		Name = "Title",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 24,
		TextColor3 = Config.Colors.Text,
		Size = UDim2.new(1, -320, 0, 34),
		Position = UDim2.new(0, 296, 0, 26),
		Parent = panel,
	})
	bodyLabel = UI.Label({
		Name = "Body",
		Text = "",
		TextSize = 16,
		TextWrapped = true,
		TextColor3 = Config.Colors.Text,
		Size = UDim2.new(1, -320, 0, 150),
		Position = UDim2.new(0, 296, 0, 70),
		Parent = panel,
	})
	needsLabel = UI.Label({
		Name = "Needs",
		Text = "",
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = Config.Colors.Muted,
		Size = UDim2.new(1, -320, 0, 90),
		Position = UDim2.new(0, 296, 0, 230),
		Parent = panel,
	})
	local close = UI.Button({
		Name = "Close",
		Text = "CLOSE",
		TextSize = 14,
		TextColor3 = Config.Colors.Text,
		BackgroundColor3 = Config.Colors.PanelLight,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -22),
		Size = UDim2.new(0, 110, 0, 34),
		Parent = panel,
	})
	UI.Corner(close, 3)
	close.Activated:Connect(function()
		DiscoveryController.Close()
	end)

end

function DiscoveryController.IsOpen()
	return panel ~= nil and panel.Visible
end

function DiscoveryController.Open(key)
	local memory = World.Memory(key)
	if not memory then
		return
	end
	if not screen then
		build()
	end
	currentKey = key

	local number = 0
	for index, entry in ipairs(World.Memories) do
		if entry.key == key then
			number = index
		end
	end
	titleLabel.Text = string.upper(memory.title)
	bodyLabel.Text = memory.body
	needsLabel.Text = "TO MAKE IT YOURS: " .. memory.needs
	plateLabel.Text = tostring(number)
	indexLabel.Text = string.format("CAT. W%s  ·  %s", tostring(number), string.upper(memory.object))

	local photoId = Media.WorldPhoto(key)
	photoImage.Image = photoId
	photoImage.Visible = photoId ~= ""
	plateArt.Visible = photoId == ""
	slotLabel.Text = photoId == "" and "AWAITING PHOTOGRAPH" or ""

	if voice then
		voice:Destroy()
		voice = nil
	end
	local voiceId = Media.WorldVoice(key)
	if voiceId ~= "" then
		voice = Instance.new("Sound")
		voice.Name = "MemoryVoice"
		voice.SoundId = voiceId
		voice.Volume = 0.6
		voice.Parent = SoundService
		voice:Play()
	end

	backdrop.Visible = true
	panel.Visible = true
	backdrop.BackgroundTransparency = 1
	UI.Tween(backdrop, { BackgroundTransparency = 0.2 }, 0.25)
end

function DiscoveryController.Close()
	if not panel then
		return
	end
	if voice then
		voice:Destroy()
		voice = nil
	end
	UI.Tween(backdrop, { BackgroundTransparency = 1 }, 0.2)
	task.delay(0.2, function()
		if backdrop then
			backdrop.Visible = false
			panel.Visible = false
		end
	end)
end

function DiscoveryController.Init()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.E)
			and DiscoveryController.IsOpen() then
			DiscoveryController.Close()
		end
	end)
end

return DiscoveryController
