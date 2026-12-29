--[[
	LetterUI.lua
	The letter, revealed one paragraph at a time, at your pace.

	Rules baked in: it never advances on a timer, it never closes itself, the
	close button does not exist until the last paragraph has been shown, and
	Escape does nothing before then. The last line is the only thing on screen
	for a moment after the signature appears.
]]

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Letter = require(ReplicatedStorage.Shared.Letter)
local UI = require(ReplicatedStorage.Shared.UI)

local AudioController = require(script.Parent.AudioController)

local Players = game:GetService("Players")

local LetterUI = {}

-- The HUD steps aside while the letter is open; nothing else on screen competes
-- with it. Toggling the ScreenGui is safer than hiding each child.
local function setHudVisible(visible)
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("MoHud")
	if hud then
		hud.Enabled = visible
	end
end

local screen, backdrop, panel, scroller, list, continueButton, headerLabel, dateLabel
local revealed = 0
local open = false
local signatureLabel = nil

local function revealNext()
	if revealed >= #Letter.Paragraphs then
		return
	end
	revealed = revealed + 1
	local label = UI.Label({
		Name = "Paragraph" .. tostring(revealed),
		Text = Letter.Paragraphs[revealed],
		Font = UI.Font(Config.Fonts.Body),
		TextSize = 17,
		TextColor3 = Config.Colors.Ink,
		LineHeight = 1.32,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = revealed,
		Size = UDim2.new(1, -28, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextTransparency = 1,
		Parent = list,
	})
	UI.Tween(label, { TextTransparency = 0 }, 0.55, Config.Ease.Soft)

	task.defer(function()
		scroller.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 24)
	end)
	task.delay(0.2, function()
		local target = math.max(0, list.AbsoluteContentSize.Y - scroller.AbsoluteWindowSize.Y + 24)
		UI.Tween(scroller, { CanvasPosition = Vector2.new(0, target) }, 0.5, Config.Ease.Soft)
	end)

	if revealed >= #Letter.Paragraphs then
		continueButton.Text = "CLOSE THE LETTER"
		if not signatureLabel then
			signatureLabel = UI.Label({
				Name = "Signature",
				Text = Letter.Signature .. "\n" .. Letter.DateLabel,
				Font = UI.Font(Config.Fonts.Signature),
				TextSize = 16,
				TextColor3 = Config.Colors.BrassDim,
				TextXAlignment = Enum.TextXAlignment.Right,
				LayoutOrder = revealed + 1,
				Size = UDim2.new(1, -28, 0, 52),
				TextTransparency = 1,
				Parent = list,
			})
			UI.Tween(signatureLabel, { TextTransparency = 0 }, 1.2, Config.Ease.Soft)
		end
	end
end

local function advance()
	if revealed < #Letter.Paragraphs then
		revealNext()
	else
		LetterUI.Close()
	end
end

local function build()
	screen = UI.Screen("MoLetter", 40)
	backdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 6, 7),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	panel = UI.New("Frame", {
		Name = "Paper",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.62, 0, 0.88, 0),
		BackgroundColor3 = Config.Colors.Paper,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 3)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.45)
	UI.Padding(panel, 30, 34, 26, 34)
	UI.New("UISizeConstraint", { MaxSize = Vector2.new(760, 900), Parent = panel })

	headerLabel = UI.Label({
		Name = "Header",
		Text = Letter.Title,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 15,
		TextColor3 = Config.Colors.BrassDim,
		Size = UDim2.new(1, 0, 0, 22),
		Parent = panel,
	})
	dateLabel = UI.Label({
		Name = "Date",
		Text = Letter.DateLabel,
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, 0, 0, 18),
		Parent = panel,
	})

	scroller = UI.Scroll({
		Name = "Scroller",
		Position = UDim2.new(0, 0, 0, 52),
		Size = UDim2.new(1, 0, 1, -110),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = panel,
	})
	list = UI.New("Frame", {
		Name = "Paragraphs",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = scroller,
	})
	UI.New("UIListLayout", {
		Padding = UDim.new(0, 16),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	})

	continueButton = UI.Button({
		Name = "Continue",
		Text = "CONTINUE",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 13,
		TextColor3 = Config.Colors.Paper,
		BackgroundColor3 = Config.Colors.Panel,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(0, 260, 0, 38),
		Parent = panel,
	})
	continueButton.Activated:Connect(advance)
	UI.Label({
		Name = "TapHint",
		Text = "click the paper to continue",
		TextSize = 11,
		TextColor3 = Config.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 42),
		Size = UDim2.new(0, 320, 0, 16),
		Parent = panel,
	})

	local paperButton = UI.New("TextButton", {
		Name = "PaperClick",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Parent = panel,
	})
	paperButton.Activated:Connect(advance)
	paperButton.ZIndex = 0
	for _, child in ipairs(panel:GetChildren()) do
		if child:IsA("GuiObject") and child ~= paperButton then
			child.ZIndex = 2
		end
	end
end

function LetterUI.Init()
	if screen then
		return
	end
	build()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not open or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			advance()
		elseif input.KeyCode == Enum.KeyCode.Escape and revealed >= #Letter.Paragraphs then
			LetterUI.Close()
		end
	end)
end

function LetterUI.Open()
	LetterUI.Init()
	if open then
		return
	end
	open = true
	revealed = 0
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	signatureLabel = nil
	scroller.CanvasPosition = Vector2.new(0, 0)
	scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
	continueButton.Text = "BEGIN"
	backdrop.Visible = true
	panel.Visible = true
	backdrop.BackgroundTransparency = 1
	UI.Tween(backdrop, { BackgroundTransparency = 0.12 }, 0.8, Config.Ease.Soft)
	AudioController.Play("sfx_letter")
	setHudVisible(false)
end

function LetterUI.Close()
	if not open then
		return
	end
	open = false
	UI.Tween(backdrop, { BackgroundTransparency = 1 }, 0.6, Config.Ease.Soft)
	task.delay(0.62, function()
		backdrop.Visible = false
		panel.Visible = false
	end)
	setHudVisible(true)
end

function LetterUI.IsOpen()
	return open
end

return LetterUI
