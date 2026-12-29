--[[
	LetterUI.lua
	The final letter.

	Rules this screen obeys:
		* It never closes itself. The player reads at their own pace.
		* Paragraphs fade in one at a time, like someone writing slowly.
		* There is no countdown, no "skip", no rewarded speed.
		* The close button only appears once the whole letter has been written
		  on screen, and even then the player can sit there as long as they want.
		* Music and camera do the emotional work, not effects.

	On close it tells the server, which starts the finale sequence (garden comes
	alive, the two characters turn to each other) and hands control back.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local LetterContent = require(ReplicatedStorage.Shared.LetterContent)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)
local Net = require(ReplicatedStorage.Shared.Net)

local StageUI = require(script.Parent.StageUI)
local AudioController = require(script.Parent.AudioController)

local LetterUI = {}

local open = false

function LetterUI.IsOpen()
	return open
end

-- options: { onClosed = function() }
function LetterUI.Show(options)
	options = options or {}
	if open then
		return
	end
	open = true

	AudioController.Play("SFX_LetterOpen")
	AudioController.PlayMusic("Music_Letter")

	local root = UIUtil.frame({
		Name = "LetterModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(8, 8, 12),
		BackgroundTransparency = 1,
		Active = true,
		Parent = StageUI.Layer("Modal"),
	})

	UIUtil.tween(root, 1.2, { BackgroundTransparency = 0.25 })

	local card = UIUtil.frame({
		Name = "Paper",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0.9, 0),
		BackgroundColor3 = Config.Palette.Paper,
		Parent = root,
	})
	UIUtil.corner(card, UDim.new(0, 6))
	UIUtil.new("UISizeConstraint", { MaxSize = Vector2.new(700, 640), Parent = card })
	UIUtil.stroke(card, Config.Palette.Gold, 1, 0.5)

	-- Paper grain: a very soft gradient, no textures required.
	UIUtil.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(252, 246, 236)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(247, 239, 226)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 230, 214)),
		}),
		Rotation = 90,
		Parent = card,
	})

	local margin = 26

	UIUtil.label(Config.Format(LetterContent.Overline), {
		Position = UDim2.new(0, margin, 0, 18),
		Size = UDim2.new(1, -margin * 2, 0, 18),
		Font = Config.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Config.Palette.RoseDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	UIUtil.label(Config.Format(LetterContent.Title), {
		Position = UDim2.new(0, margin, 0, 34),
		Size = UDim2.new(1, -margin * 2, 0, 34),
		Font = Config.Fonts.Handwriting,
		TextSize = 30,
		TextColor3 = Config.Palette.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local body = UIUtil.new("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.new(0, margin, 0, 78),
		Size = UDim2.new(1, -margin * 2, 1, -80 - 82),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Config.Palette.RoseDeep,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = card,
	})
	UIUtil.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 14),
		Parent = body,
	})

	local lines = {}
	local order = 0

	local function addLine(text, font, size, color, extraProps)
		order = order + 1
		local props = {
			Name = "Line" .. order,
			LayoutOrder = order,
			Size = UDim2.new(1, -10, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Font = font,
			Text = Config.Format(text),
			TextSize = size,
			TextColor3 = color or Color3.fromRGB(34, 32, 42),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.25,
			BackgroundTransparency = 1,
			TextTransparency = 1,
			Parent = body,
		}
		if extraProps then
			for key, value in pairs(extraProps) do
				props[key] = value
			end
		end
		local label = UIUtil.label(props.Text, props)
		table.insert(lines, label)
		return label
	end

	addLine(LetterContent.Opening, Config.Fonts.Handwriting, 26, Config.Palette.Ink)

	for _, paragraph in ipairs(LetterContent.Paragraphs) do
		addLine(paragraph, Config.Fonts.Letter, 15)
	end

	addLine("", Config.Fonts.Body, 6, Config.Palette.Ink)
	addLine(LetterContent.Signoff, Config.Fonts.Handwriting, 24, Config.Palette.Ink)
	addLine(LetterContent.Signature, Config.Fonts.Handwriting, 26, Config.Palette.RoseDeep)

	if LetterContent.Postscript and #LetterContent.Postscript > 0 then
		addLine("", Config.Fonts.Body, 6, Config.Palette.Ink)
		addLine(LetterContent.Postscript, Config.Fonts.Handwriting, 17, Color3.fromRGB(96, 84, 84))
	end

	-- Footer: appears only when the letter has finished writing itself.
	local footer = UIUtil.frame({
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, margin, 1, -18),
		Size = UDim2.new(1, -margin * 2, 0, 46),
		BackgroundTransparency = 1,
		Parent = card,
	})

	local hint = UIUtil.label("take your time — there is no timer here", {
		Name = "Hint",
		Size = UDim2.new(1, 0, 0, 16),
		Font = Config.Fonts.Body,
		TextSize = 11,
		TextColor3 = Config.Palette.RoseDeep,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = footer,
	})

	local closeButton = UIUtil.button("Put the letter down", {
		Name = "Close",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(0, 210, 0, 34),
		BackgroundColor3 = Config.Palette.Ink,
		TextColor3 = Config.Palette.Paper,
		Font = Config.Fonts.Body,
		TextSize = 14,
		BackgroundTransparency = 1,
		TextTransparency = 1,
		AutoButtonColor = false,
		Parent = footer,
	})
	UIUtil.corner(closeButton, UDim.new(0, 8))
	local closeStroke = UIUtil.stroke(closeButton, Config.Palette.Ink, 1, 1)

	local finished = false

	local function closeLetter()
		if not finished then
			return
		end
		open = false
		Net.ToServer("LetterClosed", {})
		UIUtil.fade(root, 1, 0.9)
		task.delay(1.0, function()
			root:Destroy()
		end)
		if options.onClosed then
			options.onClosed()
		end
	end

	closeButton.Activated:Connect(closeLetter)

	-- Gradual reveal ---------------------------------------------------------
	task.spawn(function()
		task.wait(1.6)
		for index, label in ipairs(lines) do
			local length = #label.Text
			local reveal = 0.55 + math.min(1.6, length / 110)
			UIUtil.tween(label, reveal, { TextTransparency = 0 })
			task.wait(math.max(0.35, reveal * 0.75))
			-- keep the newest line in view without stealing the player's scroll
			if index > 3 then
				body.CanvasPosition = Vector2.new(0, math.max(0, body.AbsoluteCanvasSize.Y - body.AbsoluteSize.Y))
			end
		end
		task.wait(0.8)
		finished = true
		UIUtil.tween(closeButton, 0.8, { BackgroundTransparency = 0.05, TextTransparency = 0 })
		UIUtil.tween(closeStroke, 0.8, { Transparency = 0.2 })
		UIUtil.tween(hint, 0.6, { TextTransparency = 0.5 })
	end)

	-- Escape is deliberately NOT wired to close: the player must consciously
	-- put the letter down, and only after it has finished writing.
	local inputConnection
	inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and finished then
			closeLetter()
		end
	end)

	task.delay(1, function()
		if not root.Parent then
			if inputConnection then
				inputConnection:Disconnect()
			end
		end
	end)
end

return LetterUI
