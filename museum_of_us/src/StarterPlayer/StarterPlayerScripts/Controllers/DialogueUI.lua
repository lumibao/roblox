--[[
	DialogueUI.lua
	One panel for the eleven people in the world.

	Lines are authored in World.lua and handed out by the server one at a time, so
	the same person says something different on the second visit — and nothing
	about your history is ever scripted here. They point at places. What happened
	there is yours.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UI = require(ReplicatedStorage.Shared.UI)
local World = require(ReplicatedStorage.Shared.World)

local DialogueUI = {}

local player = Players.LocalPlayer
local screen, panel, nameLabel, lineLabel, progressLabel, hintLabel
local currentNpc = nil

local function build()
	screen = UI.Screen("MoDialogue", 17)
	panel = UI.New("Frame", {
		Name = "Dialogue",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.new(0, 720, 0, 150),
		BackgroundColor3 = Config.Colors.Panel,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 4)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.3)
	nameLabel = UI.Label({
		Name = "Name",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 17,
		TextColor3 = Config.Colors.Brass,
		Size = UDim2.new(1, -48, 0, 24),
		Position = UDim2.new(0, 24, 0, 14),
		Parent = panel,
	})
	lineLabel = UI.Label({
		Name = "Line",
		Text = "",
		TextSize = 17,
		TextWrapped = true,
		TextColor3 = Config.Colors.Text,
		Size = UDim2.new(1, -48, 0, 66),
		Position = UDim2.new(0, 24, 0, 42),
		Parent = panel,
	})
	progressLabel = UI.Label({
		Name = "Progress",
		Text = "",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Size = UDim2.new(0, 180, 0, 18),
		Position = UDim2.new(0, 24, 1, -24),
		Parent = panel,
	})
	hintLabel = UI.Label({
		Name = "Hint",
		Text = "E  ·  next      ESC  ·  leave",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(0, 260, 1, 0),
		Position = UDim2.new(1, -284, 1, -24),
		Parent = panel,
	})
end

function DialogueUI.IsOpen()
	return panel ~= nil and panel.Visible
end

function DialogueUI.Open(npcId, line, index, total)
	if not screen then
		build()
	end
	currentNpc = npcId
	local npc = World.Npcs[npcId]
	nameLabel.Text = npc and string.upper(npc.Title) or "SOMEONE"
	lineLabel.Text = line
	progressLabel.Text = string.format("%s  ·  line %d of %d", npc and npc.Where or "here",
		tonumber(index) or 1, tonumber(total) or 1)
	panel.Visible = true
end

function DialogueUI.Next()
	if currentNpc then
		Net.Fire("TalkNpc", currentNpc)
	end
end

function DialogueUI.Close()
	currentNpc = nil
	if panel then
		panel.Visible = false
	end
end

function DialogueUI.Init()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			DialogueUI.Close()
		elseif (input.KeyCode == Enum.KeyCode.E and DialogueUI.IsOpen()) then
			DialogueUI.Next()
		end
	end)
end

return DialogueUI
