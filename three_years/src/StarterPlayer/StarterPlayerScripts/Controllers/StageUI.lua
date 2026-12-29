--[[
	StageUI.lua
	The presentation layer that every other screen sits inside.

	Owns:
		* the ScreenGui stack (fade > subtitles > modals > hud)
		* subtitle bar with a typewriter reveal
		* chapter title cards
		* toast notices ("Chapter unlocked", "Not uploaded yet", ...)
		* the full-screen fade used for teleports and scene transitions
		* a mobile-friendly "tap to continue" affordance

	Every element is created in code with UIUtil and scaled for phones, so there
	is nothing to rebuild by hand in Studio.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)

local StageUI = {}

StageUI.ZIndex = {
	Fade = 200,
	Subtitle = 60,
	TitleCard = 70,
	Notice = 80,
	HUD = 20,
	Modal = 100,
	Prompt = 50,
}

local playerGui = nil
local layers = {}
local subtitle = nil
local subtitleToken = 0
local noticeHost = nil
local currentFade = 1

local function palette()
	return Config.Palette
end

-- ============================================================
-- SETUP
-- ============================================================
function StageUI.Init(gui)
	playerGui = gui or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

	local screen = UIUtil.new("ScreenGui", {
		Name = "ThreeYearsStage",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	StageUI.Screen = screen

	layers.HUD = UIUtil.frame({
		Name = "HUDLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.HUD,
		Parent = screen,
	})

	layers.World = UIUtil.frame({
		Name = "WorldLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.Prompt,
		Parent = screen,
	})

	layers.Modal = UIUtil.frame({
		Name = "ModalLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.Modal,
		Parent = screen,
	})

	layers.Subtitle = UIUtil.frame({
		Name = "SubtitleLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = screen,
	})

	noticeHost = UIUtil.frame({
		Name = "NoticeHost",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 18),
		Size = UDim2.new(0.92, 0, 0, 84),
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.Notice,
		Parent = screen,
	})

	layers.Fade = UIUtil.frame({
		Name = "FadeLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = currentFade,
		ZIndex = StageUI.ZIndex.Fade,
		Parent = screen,
	})
	layers.Fade.Visible = true

	StageUI.BuildSubtitle()
	return StageUI
end

function StageUI.Layer(name)
	return layers[name] or layers.Modal
end

-- ============================================================
-- FADE
-- ============================================================
function StageUI.Fade(direction, duration)
	duration = duration or 0.5
	local target = (direction == "out") and 0 or 1
	currentFade = target
	local tween = TweenService:Create(
		layers.Fade,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = target }
	)
	tween:Play()
	return tween
end

-- ============================================================
-- SUBTITLES
-- ============================================================
function StageUI.BuildSubtitle()
	local holder = UIUtil.frame({
		Name = "SubtitleHolder",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -28),
		Size = UDim2.new(0.88, 0, 0, 118),
		BackgroundColor3 = palette().Ink,
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = layers.Subtitle,
	})
	UIUtil.corner(holder, UDim.new(0, 14))
	UIUtil.padding(holder, 16)

	local speaker = UIUtil.label("", {
		Name = "Speaker",
		Size = UDim2.new(1, 0, 0, 20),
		Font = Config.Fonts.Heading,
		TextSize = 14,
		TextColor3 = palette().Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 1,
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = holder,
	})

	local body = UIUtil.label("", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 26),
		Size = UDim2.new(1, 0, 1, -26),
		Font = Config.Fonts.Quote,
		TextSize = 22,
		TextColor3 = palette().Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextTransparency = 1,
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = holder,
	})

	local hint = UIUtil.label("tap to continue", {
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, 0),
		Size = UDim2.new(0, 160, 0, 16),
		Font = Config.Fonts.Body,
		TextSize = 12,
		TextColor3 = palette().Mist,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTransparency = 1,
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = holder,
	})

	local button = UIUtil.button("", {
		Name = "Advance",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = StageUI.ZIndex.Subtitle,
		Parent = holder,
	})

	subtitle = {
		holder = holder,
		speaker = speaker,
		body = body,
		hint = hint,
		button = button,
		holderVisible = false,
		pending = nil,
	}
end

local function subtitleVisible(visible)
	subtitle.holderVisible = visible
	UIUtil.tween(subtitle.holder, 0.3, {
		BackgroundTransparency = visible and 0.18 or 1,
	})
	UIUtil.tween(subtitle.body, 0.25, { TextTransparency = visible and 0 or 1 })
	UIUtil.tween(subtitle.speaker, 0.25, { TextTransparency = visible and 0.05 or 1 })
	UIUtil.tween(subtitle.hint, 0.25, { TextTransparency = visible and 0.55 or 1 })
end

-- Displays one subtitle line. Returns after it has been read (or skipped).
function StageUI.Say(line, options)
	options = options or {}
	local token = subtitleToken + 1
	subtitleToken = token

	local speaker = line.speaker or "Narration"
	local text = Config.Format(line.text or "")
	local cps = options.cps or Config.SubtitleCps

	subtitle.speaker.Text = string.upper(speaker)
	subtitle.body.Text = ""
	subtitleVisible(true)

	local length = #text
	local duration = (length / cps) + 1.4
	if options.duration then
		duration = options.duration
	end

	local revealed = 0
	local elapsed = 0
	local skipped = false

	local connection
	connection = subtitle.button.Activated:Connect(function()
		if revealed < length then
			revealed = length
			subtitle.body.Text = text
			skipped = true
		else
			elapsed = duration
			skipped = true
		end
	end)

	task.spawn(function()
		while revealed < length and token == subtitleToken do
			local dt = RunService.RenderStepped:Wait()
			if skipped then
				break
			end
			revealed = math.min(length, revealed + dt * cps)
			subtitle.body.Text = string.sub(text, 1, math.floor(revealed))
		end
		subtitle.body.Text = text
	end)

	local start = os.clock()
	while os.clock() - start < duration and token == subtitleToken do
		RunService.RenderStepped:Wait()
		if skipped and revealed >= length then
			-- small grace period so the line is not yanked away
			local graceStart = os.clock()
			while os.clock() - graceStart < 0.8 and token == subtitleToken do
				RunService.RenderStepped:Wait()
			end
			break
		end
	end

	if connection then
		connection:Disconnect()
	end

	if token == subtitleToken then
		subtitleVisible(false)
	end
end

-- Fire-and-forget subtitle (used by cinematics, which have their own timing).
function StageUI.SayAsync(line, options)
	task.spawn(function()
		StageUI.Say(line, options)
	end)
end

function StageUI.HideSubtitles()
	subtitleToken = subtitleToken + 1
	subtitleVisible(false)
end

-- Shows a list of lines one after another, waiting for taps. Yields.
function StageUI.PlayLines(lines, options)
	for _, line in ipairs(lines or {}) do
		StageUI.Say(line, options)
	end
end

-- ============================================================
-- NOTICES
-- ============================================================
function StageUI.Notice(data)
	data = data or {}
	local accent = data.accent or palette().Gold

	local card = UIUtil.frame({
		Name = "Notice",
		Size = UDim2.new(1, 0, 0, 78),
		BackgroundColor3 = palette().Ink,
		BackgroundTransparency = 1,
		Parent = noticeHost,
	})
	UIUtil.corner(card, UDim.new(0, 12))
	UIUtil.stroke(card, accent, 1, 0.4)

	local title = UIUtil.label(data.title or "Notice", {
		Size = UDim2.new(1, -32, 0, 24),
		Position = UDim2.new(0, 16, 0, 10),
		Font = Config.Fonts.Heading,
		TextSize = 16,
		TextColor3 = accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 1,
		Parent = card,
	})

	local body = UIUtil.label(Config.Format(data.body or ""), {
		Size = UDim2.new(1, -32, 0, 34),
		Position = UDim2.new(0, 16, 0, 34),
		Font = Config.Fonts.Body,
		TextSize = 14,
		TextColor3 = palette().Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextTransparency = 1,
		Parent = card,
	})

	UIUtil.tween(card, 0.35, { BackgroundTransparency = 0.12 })
	UIUtil.tween(title, 0.35, { TextTransparency = 0 })
	UIUtil.tween(body, 0.35, { TextTransparency = 0.1 })

	task.delay(5.5, function()
		if not card.Parent then
			return
		end
		UIUtil.tween(card, 0.5, { BackgroundTransparency = 1 })
		UIUtil.tween(title, 0.5, { TextTransparency = 1 })
		UIUtil.tween(body, 0.5, { TextTransparency = 1 })
		task.delay(0.6, function()
			card:Destroy()
		end)
	end)
end

-- ============================================================
-- CHAPTER TITLE CARD
-- ============================================================
function StageUI.TitleCard(chapter)
	local accent = chapter.accent or palette().Rose

	local holder = UIUtil.frame({
		Name = "TitleCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.new(0.9, 0, 0, 150),
		BackgroundColor3 = palette().Ink,
		BackgroundTransparency = 1,
		ZIndex = StageUI.ZIndex.TitleCard,
		Parent = layers.Subtitle,
	})
	UIUtil.corner(holder, UDim.new(0, 6))

	local eyebrow = UIUtil.label(string.upper(chapter.eyebrow or ""), {
		Size = UDim2.new(1, 0, 0, 20),
		Font = Config.Fonts.Heading,
		TextSize = 13,
		TextColor3 = accent,
		TextTransparency = 1,
		Parent = holder,
	})
	local title = UIUtil.label(Config.Format(chapter.title or ""), {
		Position = UDim2.new(0, 0, 0, 26),
		Size = UDim2.new(1, 0, 0, 62),
		Font = Config.Fonts.Display,
		TextSize = 40,
		TextScaled = true,
		TextColor3 = palette().Paper,
		TextTransparency = 1,
		Parent = holder,
	})
	UIUtil.new("UITextSizeConstraint", { MaxTextSize = 42, MinTextSize = 20, Parent = title })
	local dateLabel = UIUtil.label(Config.Format(chapter.date or ""), {
		Position = UDim2.new(0, 0, 0, 92),
		Size = UDim2.new(1, 0, 0, 26),
		Font = Config.Fonts.Quote,
		TextSize = 18,
		TextColor3 = palette().GoldSoft,
		TextTransparency = 1,
		Parent = holder,
	})

	UIUtil.tween(holder, 0.8, { BackgroundTransparency = 0.28 })
	UIUtil.tween(eyebrow, 0.8, { TextTransparency = 0 })
	UIUtil.tween(title, 0.9, { TextTransparency = 0 })
	UIUtil.tween(dateLabel, 1.0, { TextTransparency = 0.15 })

	task.delay(3.6, function()
		UIUtil.tween(holder, 0.7, { BackgroundTransparency = 1 })
		UIUtil.tween(eyebrow, 0.7, { TextTransparency = 1 })
		UIUtil.tween(title, 0.7, { TextTransparency = 1 })
		UIUtil.tween(dateLabel, 0.7, { TextTransparency = 1 })
		task.delay(0.8, function()
			holder:Destroy()
		end)
	end)
end

-- Small floating hint above the prompt bar (used by the hub).
function StageUI.PromptHint(text, duration)
	local label = UIUtil.label(text, {
		Name = "PromptHint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -168),
		Size = UDim2.new(0.8, 0, 0, 24),
		Font = Config.Fonts.Body,
		TextSize = 15,
		TextColor3 = palette().GoldSoft,
		TextTransparency = 1,
		ZIndex = StageUI.ZIndex.Prompt,
		Parent = layers.World,
	})
	UIUtil.tween(label, 0.4, { TextTransparency = 0.1 })
	task.delay(duration or 4, function()
		UIUtil.tween(label, 0.5, { TextTransparency = 1 })
		task.delay(0.6, function()
			label:Destroy()
		end)
	end)
end

function StageUI.IsTouch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

return StageUI
