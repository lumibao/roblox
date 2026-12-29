--[[
	HUD.lua
	Everything the player needs and nothing else: where they are, how far along
	the building they are, a hint line, and subtitles for the films.

	It hides itself during cutscenes so the camera work is not competing with a
	progress counter.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(ReplicatedStorage.Shared.UI)

local HUD = {}

local screen
local topLeft, titleLabel, roomLabel, roomSub, statsButton, hintLabel, subtitleLabel, toastLabel
local skipButton
local toastToken = 0
local subtitleToken = 0
local options = {}

local function tween(instance, props, time)
	TweenService:Create(instance, TweenInfo.new(time or 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

function HUD.Init(opts)
	options = opts or {}
	screen = UI.Screen("MoHud", 10)

	-- top left: what this is
	topLeft = UI.New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 24, 0, 20),
		Size = UDim2.new(0, 320, 0, 54),
		Parent = screen,
	})
	titleLabel = UI.Label({
		Name = "Title",
		Text = Config.Title,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 17,
		TextColor3 = Config.Colors.Brass,
		Size = UDim2.new(1, 0, 0, 20),
		Parent = topLeft,
	})
	roomLabel = UI.Label({
		Name = "Room",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 14,
		TextColor3 = Config.Colors.Text,
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, 0, 0, 18),
		Parent = topLeft,
	})
	roomSub = UI.Label({
		Name = "RoomSub",
		Text = "",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 0, 0, 40),
		Size = UDim2.new(1, 0, 0, 16),
		Parent = topLeft,
	})

	-- top right: progress opens the catalogue
	statsButton = UI.Button({
		Name = "Stats",
		Text = "0 / 28   ·   ★ 0",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 14,
		TextColor3 = Config.Colors.Paper,
		BackgroundColor3 = Config.Colors.Panel,
		BackgroundTransparency = 0.12,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 20),
		Size = UDim2.new(0, 210, 0, 36),
		Parent = screen,
	})
	statsButton.Activated:Connect(function()
		if options.onCatalogue then
			options.onCatalogue()
		end
	end)

	hintLabel = UI.Label({
		Name = "Hint",
		Text = "",
		Font = UI.Font(Config.Fonts.Body),
		TextSize = 13,
		TextColor3 = Config.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -28),
		Size = UDim2.new(0, 640, 0, 20),
		Parent = screen,
	})

	subtitleLabel = UI.Label({
		Name = "Subtitle",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 20,
		TextColor3 = Config.Colors.Paper,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.84, 0),
		Size = UDim2.new(0.7, 0, 0, 64),
		Parent = screen,
	})
	UI.Padding(subtitleLabel, 8, 18, 8, 18)

	toastLabel = UI.Label({
		Name = "Toast",
		Text = "",
		Font = UI.Font(Config.Fonts.Body),
		TextSize = 14,
		TextColor3 = Config.Colors.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -56),
		Size = UDim2.new(0, 620, 0, 22),
		Parent = screen,
	})

	skipButton = UI.Button({
		Name = "Skip",
		Text = "SKIP  ·  " .. Config.Camera.SkipHint,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		BackgroundColor3 = Config.Colors.Panel,
		BackgroundTransparency = 0.35,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0, 260, 0, 30),
		Visible = false,
		Parent = screen,
	})
	skipButton.Activated:Connect(function()
		if options.onSkip then
			options.onSkip()
		end
	end)

	return HUD
end

function HUD.SetRoom(displayName, subtitle)
	if not roomLabel then
		return
	end
	roomLabel.Text = displayName or ""
	roomSub.Text = subtitle or ""
end

function HUD.SetStats(snapshot)
	if not statsButton or not snapshot then
		return
	end
	statsButton.Text = string.format("%d / %d   ·   ★ %d", snapshot.visitedCount or 0,
		snapshot.total or 28, snapshot.starCount or 0)
end

function HUD.SetHint(text)
	if hintLabel then
		hintLabel.Text = text or ""
	end
end

function HUD.Toast(text, duration)
	if not toastLabel or not text then
		return
	end
	toastToken = toastToken + 1
	local token = toastToken
	toastLabel.Text = text
	tween(toastLabel, { TextTransparency = 0 }, 0.25)
	task.delay(duration or 3.4, function()
		if token == toastToken then
			tween(toastLabel, { TextTransparency = 1 }, 0.6)
		end
	end)
end

function HUD.Subtitle(text, duration)
	if not subtitleLabel then
		return
	end
	subtitleToken = subtitleToken + 1
	local token = subtitleToken
	subtitleLabel.Text = text or ""
	tween(subtitleLabel, { TextTransparency = 0 }, 0.3)
	task.delay(duration or 4.5, function()
		if token == subtitleToken then
			tween(subtitleLabel, { TextTransparency = 1 }, 0.7)
		end
	end)
end

function HUD.ClearSubtitle()
	if subtitleLabel then
		subtitleToken = subtitleToken + 1
		tween(subtitleLabel, { TextTransparency = 1 }, 0.4)
	end
end

function HUD.SetSkipVisible(visible)
	if skipButton then
		skipButton.Visible = visible
	end
end

function HUD.SetCinematic(on)
	if not screen then
		return
	end
	local target = on and 1 or 0
	for _, label in ipairs({ titleLabel, roomLabel, roomSub, subtitleLabel or titleLabel }) do
		if label then
			tween(label, { TextTransparency = target }, 0.4)
		end
	end
	tween(statsButton, { BackgroundTransparency = on and 1 or 0.12, TextTransparency = target }, 0.4)
	tween(hintLabel, { TextTransparency = on and 1 or 0 }, 0.4)
	HUD.SetSkipVisible(on)
end

function HUD.Screen()
	return screen
end

return HUD
