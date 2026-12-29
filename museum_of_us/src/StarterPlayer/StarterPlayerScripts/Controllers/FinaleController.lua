--[[
	FinaleController.lua
	What happens when the last exhibit is read.

	The server unlocks the case at the centre of the rotunda, opens the lid and
	lights the letter. This controller handles the part that only makes sense on
	the client: the film, the lighting swell, and the closing line, held on screen
	long enough to actually land.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Story = require(ReplicatedStorage.Shared.Story)
local UI = require(ReplicatedStorage.Shared.UI)

local AudioController = require(script.Parent.AudioController)
local CameraRig = require(script.Parent.CameraRig)
local HUD = require(script.Parent.HUD)
local LightingController = require(script.Parent.LightingController)

local FinaleController = {}

local beganFinale = false
local revealedOnce = false
local lineScreen, lineBackdrop, lineLabel, dateLabel

local function buildLineScreen()
	lineScreen = UI.Screen("MoFinaleLine", 30)
	lineBackdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = lineScreen,
	})
	lineLabel = UI.Label({
		Name = "Line",
		Text = Story.Finale.Line,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 24,
		TextColor3 = Config.Colors.Paper,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.new(0.66, 0, 0, 160),
		Parent = lineBackdrop,
	})
	UI.Padding(lineLabel, 10, 20, 10, 20)
	dateLabel = UI.Label({
		Name = "Date",
		Text = Story.Finale.Subtitle,
		TextSize = 13,
		TextColor3 = Config.Colors.Brass,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.48, 100),
		Size = UDim2.new(0.6, 0, 0, 22),
		Parent = lineBackdrop,
	})
end

function FinaleController.Begin()
	if beganFinale then
		return
	end
	beganFinale = true
	AudioController.Play("music_finale")
	HUD.SetCinematic(true)
	CameraRig.Play(Story.Cinematics.finale.shots, { onLine = HUD.Subtitle })
	HUD.ClearSubtitle()
	HUD.SetCinematic(false)
	LightingController.Finale(true)
	HUD.SetHint("The case at the centre is open.")
	-- the server fires "revealed" as a fallback, but the exact moment belongs to
	-- the film that just finished playing on this client
	task.delay(0.6, function()
		FinaleController.Reveal()
	end)
end

function FinaleController.Reveal()
	if revealedOnce then
		return
	end
	revealedOnce = true
	if not lineScreen then
		buildLineScreen()
	end
	lineBackdrop.Visible = true
	lineBackdrop.BackgroundTransparency = 1
	lineScreen.Enabled = true
	UI.Tween(lineBackdrop, { BackgroundTransparency = 0.08 }, 1.6, Config.Ease.Soft)
	UI.Tween(lineLabel, { TextTransparency = 0 }, 2.2, Config.Ease.Soft)
	task.delay(1.4, function()
		UI.Tween(dateLabel, { TextTransparency = 0 }, 1.4, Config.Ease.Soft)
	end)
	task.delay(11.0, function()
		UI.Tween(lineLabel, { TextTransparency = 1 }, 1.8, Config.Ease.Soft)
		UI.Tween(dateLabel, { TextTransparency = 1 }, 1.8, Config.Ease.Soft)
		UI.Tween(lineBackdrop, { BackgroundTransparency = 1 }, 1.8, Config.Ease.Soft)
		task.delay(1.9, function()
			lineBackdrop.Visible = false
			lineScreen.Enabled = false
			HUD.Toast("Read the letter whenever you are ready.")
		end)
	end)
end

function FinaleController.Init()
	Net.On("FinaleStage", function(stage)
		if stage == "unlocked" then
			FinaleController.Begin()
		elseif stage == "revealed" then
			FinaleController.Reveal()
		end
	end)
end

function FinaleController.Reset()
	beganFinale = false
	revealedOnce = false
end

return FinaleController
