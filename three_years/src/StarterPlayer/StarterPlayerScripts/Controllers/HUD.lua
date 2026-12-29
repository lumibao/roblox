--[[
	HUD.lua
	Deliberately small. A romantic experience should not look like a game menu
	competition, so this is:

		top-left   the chapter you are currently inside (or "Memory Threshold")
		top-right  Journal · Help · Return to the threshold (contextual)
		bottom     "Skip cinematic" only while a cinematic is actually playing

	Everything is touch-sized (44px+) and works with mouse, keyboard and phone.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)

local StageUI = require(script.Parent.StageUI)
local AudioController = require(script.Parent.AudioController)

local HUD = {}

local callbacks = {}
local elements = {}
local inChapter = false

local function roundButton(text, order, size)
	local button = UIUtil.button(text, {
		Name = text,
		LayoutOrder = order,
		Size = size or UDim2.fromOffset(44, 44),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.25,
		TextColor3 = Config.Palette.Paper,
		Font = Config.Fonts.Heading,
		TextSize = 16,
		Parent = elements.buttonHost,
	})
	UIUtil.corner(button, UDim.new(0, 12))
	UIUtil.stroke(button, Config.Palette.Gold, 1, 0.6)
	return button
end

function HUD.Init()
	local layer = StageUI.Layer("HUD")

	elements.chapterChip = UIUtil.frame({
		Name = "ChapterChip",
		Position = UDim2.new(0, 16, 0, 14),
		Size = UDim2.new(0, 250, 0, 52),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.35,
		Parent = layer,
	})
	UIUtil.corner(elements.chapterChip, UDim.new(0, 12))
	UIUtil.padding(elements.chapterChip, 10)

	elements.chapterEyebrow = UIUtil.label("THE MEMORY THRESHOLD", {
		Size = UDim2.new(1, 0, 0, 14),
		Font = Config.Fonts.Heading,
		TextSize = 10,
		TextColor3 = Config.Palette.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = elements.chapterChip,
	})
	elements.chapterTitle = UIUtil.label(Config.Format(Config.Title), {
		Position = UDim2.new(0, 0, 0, 16),
		Size = UDim2.new(1, 0, 0, 22),
		Font = Config.Fonts.Heading,
		TextSize = 14,
		TextScaled = true,
		TextColor3 = Config.Palette.Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = elements.chapterChip,
	})
	UIUtil.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9, Parent = elements.chapterTitle })

	elements.buttonHost = UIUtil.frame({
		Name = "Buttons",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 14),
		Size = UDim2.new(0, 240, 0, 44),
		BackgroundTransparency = 1,
		Parent = layer,
	})
	elements.buttonLayout = UIUtil.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8),
		Parent = elements.buttonHost,
	})

	elements.journalButton = roundButton("Journal", 1, UDim2.fromOffset(84, 44))
	elements.journalButton.Activated:Connect(function()
		AudioController.Play("SFX_UIChime")
		if callbacks.onJournal then
			callbacks.onJournal()
		end
	end)

	elements.helpButton = roundButton("?", 2)
	elements.helpButton.Activated:Connect(function()
		AudioController.Play("SFX_UIChime")
		if callbacks.onHelp then
			callbacks.onHelp()
		end
	end)

	elements.hubButton = roundButton("↩", 3)
	elements.hubButton.Visible = false
	elements.hubButton.Activated:Connect(function()
		if callbacks.onReturnHub then
			callbacks.onReturnHub()
		end
	end)

	elements.skipButton = UIUtil.button("Skip ▸", {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(92, 40),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.35,
		TextColor3 = Config.Palette.Paper,
		Font = Config.Fonts.Body,
		TextSize = 13,
		Visible = false,
		Parent = layer,
	})
	UIUtil.corner(elements.skipButton, UDim.new(0, 10))
	UIUtil.stroke(elements.skipButton, Config.Palette.Gold, 1, 0.6)
	elements.skipButton.Activated:Connect(function()
		if callbacks.onSkip then
			callbacks.onSkip()
		end
	end)

	elements.sessionNote = UIUtil.label("session only — progress will not save", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -14),
		Size = UDim2.new(0, 280, 0, 16),
		Font = Config.Fonts.Body,
		TextSize = 10,
		TextColor3 = Config.Palette.Rose,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 0.45,
		Visible = false,
		Parent = layer,
	})

	return HUD
end

function HUD.SetCallbacks(list)
	callbacks = list or {}
end

function HUD.SetChapter(chapter)
	if not elements.chapterChip then
		return
	end
	inChapter = chapter ~= nil
	elements.hubButton.Visible = inChapter
	if chapter then
		elements.chapterEyebrow.Text = string.upper(chapter.eyebrow or "")
		elements.chapterTitle.Text = Config.Format(chapter.title or "")
	else
		elements.chapterEyebrow.Text = "THE MEMORY THRESHOLD"
		elements.chapterTitle.Text = Config.Format(Config.Title)
	end
	local tween = TweenService:Create(elements.chapterChip, TweenInfo.new(0.4), { BackgroundTransparency = 0.35 })
	tween:Play()
end

function HUD.SetCinematic(playing)
	if not elements.skipButton then
		return
	end
	elements.skipButton.Visible = playing
	elements.skipButton.Active = playing
	if playing then
		elements.skipButton.TextTransparency = 0
		elements.skipButton.BackgroundTransparency = 0.35
	else
		elements.skipButton.BackgroundTransparency = 1
	end
end

function HUD.SetSessionOnly(isSessionOnly)
	if elements.sessionNote then
		elements.sessionNote.Visible = isSessionOnly
	end
end

function HUD.ShowHelp()
	StageUI.Notice({
		title = "How to move",
		body = (UserInputService.TouchEnabled and "Left thumb to walk, drag to look. " or "WASD to walk, mouse to look. ")
			.. "Walk up to anything glowing and interact. Open the Journal (top right) to revisit a chapter, and press ? any time for this note.",
		accent = Config.Palette.Gold,
	})
end

return HUD
