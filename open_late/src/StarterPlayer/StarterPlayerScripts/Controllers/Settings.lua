--[[
	Settings.lua
	Music, sound effects and ambience, each with its own volume, saved on the
	player's server profile.

	Sliders are built from buttons rather than a draggable knob: a 12px knob is
	unusable on a phone, and precise dragging is not worth a custom input handler.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Hud = require(script.Parent.Hud)
local Audio = require(script.Parent.Audio)

local Settings = {}

local values = {
	music = Config.Settings.DefaultMusicVolume,
	sfx = Config.Settings.DefaultSfxVolume,
	ambience = Config.Settings.DefaultAmbienceVolume,
}

local LABELS = {
	music = "Music",
	sfx = "Sound effects",
	ambience = "Ambience",
}

local function push()
	Net.FireServer("SettingsUpdate", {
		music = values.music,
		sfx = values.sfx,
		ambience = values.ambience,
	})
	Audio.SetVolumes(values)
end

function Settings.Open()
	local body, close = Hud.Modal("SETTINGS", 460, 320)
	if not body then
		return
	end
	for _, group in ipairs({ "music", "sfx", "ambience" }) do
		local card = UiKit.card(body, { size = UDim2.new(1, 0, 0, 72) })
		UiKit.label(card, {
			text = LABELS[group]:upper(),
			size = UDim2.new(1, -110, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Cyan,
		})
		local valueLabel = UiKit.label(card, {
			text = ("%d%%"):format(math.floor(values[group] * 100)),
			size = UDim2.fromOffset(60, 20),
			position = UDim2.new(1, -60, 0, 0),
			font = UiKit.Theme.FontMono,
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
			align = Enum.TextXAlignment.Right,
		})
		local bar = UiKit.bar(card, {
			position = UDim2.new(0, 0, 0, 26),
			size = UDim2.new(1, 0, 0, 8),
			value = values[group],
			colour = UiKit.Theme.Cyan,
		})
		UiKit.button(card, {
			text = "−",
			size = UDim2.fromOffset(46, 32),
			position = UDim2.new(0, 0, 0, 40),
			onClick = function()
				values[group] = math.clamp(values[group] - 0.1, 0, 1)
				UiKit.setBar(bar, values[group], true)
				valueLabel.Text = ("%d%%"):format(math.floor(values[group] * 100))
				push()
			end,
		})
		UiKit.button(card, {
			text = "+",
			size = UDim2.fromOffset(46, 32),
			position = UDim2.new(0, 52, 0, 40),
			onClick = function()
				values[group] = math.clamp(values[group] + 0.1, 0, 1)
				UiKit.setBar(bar, values[group], true)
				valueLabel.Text = ("%d%%"):format(math.floor(values[group] * 100))
				push()
			end,
		})
	end
	UiKit.label(body, {
		text = "Saved on your profile. Audio cues stay silent until the owner uploads sound ids.",
		size = UDim2.new(1, 0, 0, 32),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	local done = UiKit.button(body, {
		text = "Done",
		size = UDim2.new(1, 0, 0, 40),
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Ink,
		onClick = function()
			close()
		end,
	})
	done.LayoutOrder = 90
end

function Settings.Init()
	Audio.Init()
	Hud.AddAction({ id = "Settings", text = "Settings", order = 80, onClick = Settings.Open })
	Net.OnClientEvent("HudUpdate", function(payload)
		if type(payload) == "table" and payload.profile and payload.profile.settings then
			for group, value in pairs(payload.profile.settings) do
				if values[group] ~= nil and type(value) == "number" then
					values[group] = value
				end
			end
			Audio.SetVolumes(values)
		end
	end)
	return Settings
end

return Settings
