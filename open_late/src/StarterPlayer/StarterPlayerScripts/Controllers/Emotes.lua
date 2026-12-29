--[[
	Emotes.lua
	Eight cosmetic emotes, drawn without a single animation asset id.

	The brief forbids inventing asset ids, so an emote is a floating label, a
	little lean, and a colour — all made at runtime. When the Owner uploads real
	animations, `Config.Emotes` gains an `assetId` field and `play` uses it; the
	remote and the rate limit stay exactly the same.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Hud = require(script.Parent.Hud)

local Emotes = {}

local function floatLabel(character, text, colour)
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "EmoteFloat"
	billboard.Size = UDim2.fromOffset(140, 44)
	billboard.StudsOffset = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = UiKit.Theme.FontBold
	label.TextScaled = true
	label.TextColor3 = colour or UiKit.Theme.Cyan
	label.Text = text
	label.Parent = billboard
	TweenService:Create(label, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 1,
		Position = UDim2.fromOffset(0, -30),
	}):Play()
	task.delay(1.7, function()
		billboard:Destroy()
	end)
end

function Emotes.Play(playerName, emoteId)
	local emote = Config.EmoteById[emoteId]
	local target = Players:FindFirstChild(playerName)
	local character = target and target.Character
	if not (emote and character) then
		return
	end
	floatLabel(character, emote.label, emote.id == "celebrate" and UiKit.Theme.Amber or UiKit.Theme.Cyan)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and emote.id == "celebrate" then
		humanoid.Jump = true
	end
end

function Emotes.Open()
	local body, close = Hud.Modal("EMOTES", 480, 360)
	if not body then
		return
	end
	local grid = UiKit.frame(body, {
		name = "Grid",
		size = UDim2.new(1, 0, 0, 260),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
	})
	UiKit.grid(grid, UDim2.fromOffset(130, 56), UDim2.fromOffset(8, 8))
	for index, emote in ipairs(Config.Emotes) do
		local button = UiKit.button(grid, {
			text = emote.label,
			size = UDim2.fromOffset(130, 56),
			colour = UiKit.Theme.Navy,
			textSize = UiKit.Theme.Body,
			onClick = function()
				Net.FireServer("EmoteRequest", emote.id)
				close()
			end,
		})
		button.LayoutOrder = index
	end
	UiKit.label(body, {
		text = "Emotes are cosmetic and rate-limited; they never affect the shift.",
		size = UDim2.new(1, 0, 0, 20),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
end

function Emotes.Init()
	Hud.AddAction({ id = "Emotes", text = "Emotes", actionId = "emotes", order = 30,
		onClick = Emotes.Open })
	InputMap.OnAction("emotes", function()
		if not Hud.IsModalOpen() then
			Emotes.Open()
		end
	end)
	Net.OnClientEvent("Emote", Emotes.Play)
	return Emotes
end

return Emotes
