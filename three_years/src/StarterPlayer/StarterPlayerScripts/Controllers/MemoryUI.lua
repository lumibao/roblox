--[[
	MemoryUI.lua
	The memory reader: the screen a player sees when they touch a memory.

	Layout (phone-first, scales up on desktop):
		[ eyebrow ]  chapter + date
		[ title ]
		[ media stage ]  photo, screenshot or video with a small carousel
		[ body ]         scrollable, at your own pace
		[ footer ]       page dots, close

	Honest media handling: a slot with no uploaded asset shows a labelled empty
	frame and the caption, never a broken image and never a fake button. Video
	slots that do not exist yet fall back to the still-image behaviour.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local MediaRegistry = require(ReplicatedStorage.Shared.MediaRegistry)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)

local StageUI = require(script.Parent.StageUI)
local AudioController = require(script.Parent.AudioController)

local MemoryUI = {}

local current = nil
local closeCallbacks = {}

local function clearCurrent()
	if current and current.root then
		current.root:Destroy()
	end
	current = nil
end

-- ------------------------------------------------------------
-- MEDIA STAGE
-- ------------------------------------------------------------
local function buildMediaStage(parent, mediaIds, heightScale)
	local stage = UIUtil.frame({
		Name = "MediaStage",
		Size = UDim2.new(1, 0, heightScale, 0),
		BackgroundColor3 = Color3.fromRGB(26, 28, 40),
		Parent = parent,
	})
	UIUtil.corner(stage, UDim.new(0, 10))

	local image = UIUtil.new("ImageLabel", {
		Name = "Photo",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		Parent = stage,
	})
	UIUtil.corner(image, UDim.new(0, 10))

	local video = UIUtil.new("VideoFrame", {
		Name = "Clip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Volume = 0.35,
		Parent = stage,
	})

	local emptySlot = UIUtil.frame({
		Name = "EmptySlot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = stage,
	}, {
		UIUtil.label("PHOTO SLOT", {
			Size = UDim2.new(1, 0, 0, 22),
			Position = UDim2.new(0, 0, 0.42, 0),
			Font = Config.Fonts.Heading,
			TextSize = 13,
			TextColor3 = Config.Palette.GoldSoft,
			TextTransparency = 0.25,
		}),
		UIUtil.label("", {
			Name = "SlotCaption",
			Size = UDim2.new(0.86, 0, 0, 40),
			Position = UDim2.new(0.07, 0, 0.53, 0),
			Font = Config.Fonts.Quote,
			TextSize = 15,
			TextWrapped = true,
			TextColor3 = Config.Palette.Mist,
			TextTransparency = 0.35,
		}),
	})

	local caption = UIUtil.label("", {
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -8),
		Size = UDim2.new(1, -20, 0, 22),
		Font = Config.Fonts.Body,
		TextSize = 13,
		TextColor3 = Config.Palette.Paper,
		TextTransparency = 0.15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = stage,
	})

	local dots = UIUtil.frame({
		Name = "Dots",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -10),
		Size = UDim2.new(0, 120, 0, 8),
		BackgroundTransparency = 1,
		Parent = stage,
	})
	UIUtil.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 5),
		Parent = dots,
	})

	local function showIndex(index)
		if #mediaIds == 0 then
			image.Visible = false
			video.Visible = false
			emptySlot.Visible = false
			caption.Text = ""
			return
		end
		local mediaId = mediaIds[index]
		local entry = MediaRegistry.Get(mediaId)
		local url = MediaRegistry.AssetUrl(mediaId)
		local kind = entry and entry.kind or "Image"
		caption.Text = MediaRegistry.Caption(mediaId)

		image.Visible = false
		video.Visible = false
		emptySlot.Visible = false

		if url and kind == "Video" then
			video.Video = url
			video.Visible = true
			video:Play()
		elseif url then
			image.Image = url
			image.Visible = true
		else
			emptySlot.Visible = true
			local slotCaption = emptySlot:FindFirstChild("SlotCaption")
			if slotCaption then
				slotCaption.Text = (entry and entry.caption or "Media") .. "\nnot uploaded yet"
			end
		end

		for dotIndex, dot in ipairs(dots:GetChildren()) do
			if dot:IsA("Frame") then
				dot.BackgroundColor3 = (dotIndex == index) and Config.Palette.Gold or Config.Palette.Mist
				dot.BackgroundTransparency = (dotIndex == index) and 0 or 0.6
			end
		end
	end

	for index = 1, #mediaIds do
		UIUtil.frame({
			Name = "Dot" .. index,
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = Config.Palette.Mist,
			Parent = dots,
		})
	end

	local index = 1

	local function step(delta)
		if #mediaIds == 0 then
			return
		end
		video:Pause()
		index = ((index - 1 + delta) % #mediaIds) + 1
		showIndex(index)
		AudioController.Play("SFX_PageTurn")
	end

	if #mediaIds > 1 then
		local left = UIUtil.button("‹", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 4, 0.5, 0),
			Size = UDim2.fromOffset(38, 54),
			BackgroundColor3 = Config.Palette.Ink,
			BackgroundTransparency = 0.35,
			TextColor3 = Config.Palette.Paper,
			Font = Config.Fonts.Display,
			TextSize = 26,
			Parent = stage,
			OnActivated = function()
				step(-1)
			end,
		})
		UIUtil.corner(left, UDim.new(0, 8))

		local right = UIUtil.button("›", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(38, 54),
			BackgroundColor3 = Config.Palette.Ink,
			BackgroundTransparency = 0.35,
			TextColor3 = Config.Palette.Paper,
			Font = Config.Fonts.Display,
			TextSize = 26,
			Parent = stage,
			OnActivated = function()
				step(1)
			end,
		})
		UIUtil.corner(right, UDim.new(0, 8))
	end

	showIndex(1)
	return stage
end

-- ------------------------------------------------------------
-- MAIN MODAL
-- ------------------------------------------------------------
local function close()
	local callback = current and current.onClose
	local root = current and current.root
	current = nil
	if root then
		UIUtil.fade(root, 1, 0.25)
		task.delay(0.3, function()
			root:Destroy()
		end)
	end
	if callback then
		callback()
	end
end

function MemoryUI.Close()
	if current then
		close()
	end
end

function MemoryUI.IsOpen()
	return current ~= nil
end

-- Shows a memory by id. options: { onClose = fn }
function MemoryUI.Show(memoryId, options)
	options = options or {}
	local memory, chapter = StoryData.FindMemory(memoryId)
	if not memory then
		warn("[ThreeYears] MemoryUI.Show called with unknown memory " .. tostring(memoryId))
		return
	end

	clearCurrent()
	AudioController.Play("SFX_MemoryOpen")

	local root = UIUtil.frame({
		Name = "MemoryModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 1,
		Active = true,
		Parent = StageUI.Layer("Modal"),
	})

	local scrim = UIUtil.frame({
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.35,
		Parent = root,
	})

	local card = UIUtil.frame({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0.9, 0),
		BackgroundColor3 = Config.Palette.Paper,
		Parent = root,
	})
	UIUtil.corner(card, UDim.new(0, 14))
	UIUtil.stroke(card, chapter.accent or Config.Palette.Gold, 2, 0.3)
	UIUtil.new("UISizeConstraint", {
		MaxSize = Vector2.new(760, 620),
		Parent = card,
	})

	local accentBar = UIUtil.frame({
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = chapter.accent or Config.Palette.Rose,
		Parent = card,
	})
	UIUtil.corner(accentBar, UDim.new(0, 3))

	local inner = UIUtil.frame({
		Position = UDim2.new(0, 0, 0, 5),
		Size = UDim2.new(1, 0, 1, -5),
		BackgroundTransparency = 1,
		Parent = card,
	})
	UIUtil.padding(inner, 18)

	UIUtil.label(string.upper((chapter.eyebrow or "") .. "  ·  " .. (memory.date or chapter.date or "")), {
		Size = UDim2.new(1, -44, 0, 18),
		Font = Config.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Config.Palette.RoseDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = inner,
	})

	UIUtil.label(Config.Format(memory.title or ""), {
		Name = "Title",
		Position = UDim2.new(0, 0, 0, 20),
		Size = UDim2.new(1, -44, 0, 40),
		Font = Config.Fonts.Display,
		TextSize = 30,
		TextScaled = true,
		TextColor3 = Config.Palette.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = inner,
	})

	local closeButton = UIUtil.button("✕", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.86,
		TextColor3 = Config.Palette.Ink,
		Font = Config.Fonts.Heading,
		TextSize = 16,
		Parent = inner,
		OnActivated = function()
			close()
		end,
	})
	UIUtil.corner(closeButton, UDim.new(0, 17))

	local mediaIds = StoryData.MediaFor(memory.id)
	local hasMedia = #mediaIds > 0
	if hasMedia then
		local stage = buildMediaStage(inner, mediaIds, 0.4)
		stage.Position = UDim2.new(0, 0, 0, 66)
		stage.Size = UDim2.new(1, 0, 0.42, 0)
	end

	local bodyFrame = UIUtil.new("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, hasMedia and 0.44 or 0.72, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Config.Palette.RoseDeep,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = inner,
	})
	bodyFrame.Position = hasMedia and UDim2.new(0, 0, 0.56, 8) or UDim2.new(0, 0, 0, 70)

	local bodyText = UIUtil.label(Config.Format(memory.body or ""), {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Config.Fonts.Quote,
		TextSize = 17,
		LineHeight = 1.25,
		TextWrapped = true,
		TextColor3 = Color3.fromRGB(38, 36, 46),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = bodyFrame,
	})

	if memory.needs then
		UIUtil.label("Still needed from you: " .. Config.Format(memory.needs), {
			Name = "Needs",
			Position = UDim2.new(0, 0, 1, -46),
			Size = UDim2.new(1, 0, 0, 40),
			Font = Config.Fonts.Body,
			TextSize = 11,
			TextWrapped = true,
			TextColor3 = Config.Palette.RoseDeep,
			TextTransparency = 0.25,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = inner,
		})
	end

	current = {
		root = root,
		onClose = options.onClose,
	}

	UIUtil.fade(root, 0, 0.3)
	card.Position = UDim2.fromScale(0.5, 0.54)
	UIUtil.tween(card, 0.35, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

	-- Keyboard + touch close
	local inputConnection
	inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			close()
		end
	end)

	local originalClose = current.onClose
	current.onClose = function()
		if inputConnection then
			inputConnection:Disconnect()
		end
		if originalClose then
			originalClose()
		end
	end
end

-- Full-screen single-media viewer used by frame prompts in the gallery.
function MemoryUI.ShowMedia(mediaId)
	clearCurrent()
	AudioController.Play("SFX_PageTurn")

	local url = MediaRegistry.AssetUrl(mediaId)
	local entry = MediaRegistry.Get(mediaId) or {}

	local root = UIUtil.frame({
		Name = "MediaModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.15,
		Active = true,
		Parent = StageUI.Layer("Modal"),
	})

	local frame = UIUtil.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0.8, 0),
		BackgroundColor3 = Config.Palette.Ink,
		Parent = root,
	})
	UIUtil.corner(frame, UDim.new(0, 12))
	UIUtil.new("UISizeConstraint", { MaxSize = Vector2.new(900, 640), Parent = frame })

	if url and entry.kind == "Video" then
		UIUtil.new("VideoFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Video = url,
			Looped = false,
			Volume = 0.4,
			Parent = frame,
		}):Play()
	elseif url then
		UIUtil.new("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = url,
			ScaleType = Enum.ScaleType.Fit,
			Parent = frame,
		})
	else
		UIUtil.label((entry.caption or "Media") .. "\n\nnot uploaded yet", {
			Size = UDim2.fromScale(1, 1),
			Font = Config.Fonts.Quote,
			TextSize = 18,
			TextColor3 = Config.Palette.Mist,
			TextWrapped = true,
			Parent = frame,
		})
	end

	UIUtil.label(MediaRegistry.Caption(mediaId), {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -10),
		Size = UDim2.new(1, -28, 0, 22),
		Font = Config.Fonts.Body,
		TextSize = 13,
		TextColor3 = Config.Palette.Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	UIUtil.button("✕", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Config.Palette.Ink,
		TextColor3 = Config.Palette.Paper,
		Font = Config.Fonts.Heading,
		TextSize = 16,
		Parent = frame,
		OnActivated = function()
			root:Destroy()
			current = nil
		end,
	})

	local scrimButton = UIUtil.button("", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 0,
		Parent = root,
		OnActivated = function()
			root:Destroy()
			current = nil
		end,
	})
	scrimButton.ZIndex = 0

	current = { root = root }
end

-- Exposed so the journal can reuse the same media stage.
MemoryUI.BuildMediaStage = buildMediaStage

return MemoryUI
