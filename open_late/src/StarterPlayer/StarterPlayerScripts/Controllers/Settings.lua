--[[
	Settings.lua
	Comfort and audio, per player, saved on the server profile.

	Rows are built from a description table rather than laid out by hand, so the
	panel stays consistent and a new option is one entry. Numeric options get
	−/+ buttons (a draggable knob is unusable on a phone and awkward on a
	controller); toggles are two-state buttons.

	These values are not decoration: the camera sensitivity is applied to the
	real input service, reduced motion switches off every tween in UiKit, and the
	screen-shake flag is read by anything that shakes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Hud = require(script.Parent.Hud)
local Audio = require(script.Parent.Audio)

local Settings = {}

local values = {
	music = Config.Settings.DefaultMusicVolume,
	sfx = Config.Settings.DefaultSfxVolume,
	ambience = Config.Settings.DefaultAmbienceVolume,
	cameraSensitivity = Config.Settings.DefaultCameraSensitivity,
	uiScale = Config.Settings.DefaultUiScale,
	reducedMotion = Config.Settings.DefaultReducedMotion,
	screenShake = Config.Settings.DefaultScreenShake,
}

local NUMERIC = {
	{ key = "music", label = "Music", min = 0, max = 1, step = 0.1, format = "percent" },
	{ key = "sfx", label = "Sound effects", min = 0, max = 1, step = 0.1, format = "percent" },
	{ key = "ambience", label = "Ambience", min = 0, max = 1, step = 0.1, format = "percent" },
	{ key = "cameraSensitivity", label = "Camera sensitivity",
		min = Config.Settings.SensitivityRange[1], max = Config.Settings.SensitivityRange[2],
		step = 0.1, format = "x" },
	{ key = "uiScale", label = "Interface scale",
		min = Config.Settings.UiScaleRange[1], max = Config.Settings.UiScaleRange[2],
		step = 0.05, format = "percent" },
}

local TOGGLES = {
	{ key = "reducedMotion", label = "Reduced motion", blurb = "No flicker, no sliding panels" },
	{ key = "screenShake", label = "Screen shake", blurb = "Camera movement on impacts" },
}

local function format(entry, value)
	if entry.format == "percent" then
		return ("%d%%"):format(math.floor(value * 100 + 0.5))
	end
	return ("%.2fx"):format(value)
end

local function apply()
	Audio.SetVolumes(values)
	UiKit.ApplyComfort(values)
	-- These are the real input properties the engine reads, not a fake slider.
	pcall(function()
		UserInputService.MouseDeltaSensitivity = 0.5 * values.cameraSensitivity
	end)
	pcall(function()
		UserInputService.GamepadCameraSensitivity = 0.5 * values.cameraSensitivity
	end)
end

local function push()
	apply()
	Net.FireServer("SettingsUpdate", {
		music = values.music,
		sfx = values.sfx,
		ambience = values.ambience,
		cameraSensitivity = values.cameraSensitivity,
		uiScale = values.uiScale,
		reducedMotion = values.reducedMotion,
		screenShake = values.screenShake,
	})
end

local function numericRow(body, entry, order)
	local m = UiKit.Metrics()
	local card = UiKit.card(body, { size = UDim2.new(1, 0, 0, m.touch and 84 or 76) })
	card.LayoutOrder = order
	UiKit.label(card, {
		text = entry.label:upper(),
		size = UDim2.new(1, -96, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Cyan,
	})
	local valueLabel = UiKit.label(card, {
		text = format(entry, values[entry.key]),
		size = UDim2.fromOffset(90, 18),
		position = UDim2.new(1, -90, 0, 0),
		font = UiKit.Theme.FontMono,
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Amber,
		align = Enum.TextXAlignment.Right,
	})
	local bar = UiKit.bar(card, {
		position = UDim2.new(0, 0, 0, 24),
		size = UDim2.new(1, 0, 0, 8),
		value = (values[entry.key] - entry.min) / (entry.max - entry.min),
		colour = UiKit.Theme.Cyan,
	})
	local function nudge(direction)
		local value = values[entry.key] + entry.step * direction
		values[entry.key] = math.clamp(value, entry.min, entry.max)
		valueLabel.Text = format(entry, values[entry.key])
		UiKit.setBar(bar, (values[entry.key] - entry.min) / (entry.max - entry.min), true)
		push()
	end
	local buttons = {
		UiKit.button(card, {
			text = "−",
			size = UDim2.fromOffset(m.targetSize, 32),
			position = UDim2.new(0, 0, 0, 40),
			onClick = function() nudge(-1) end,
		}),
		UiKit.button(card, {
			text = "+",
			size = UDim2.fromOffset(m.targetSize, 32),
			position = UDim2.new(0, m.targetSize + 8, 0, 40),
			onClick = function() nudge(1) end,
		}),
	}
	UiKit.ChainFocus(buttons, "horizontal")
	return card
end

local function toggleRow(body, entry, order)
	local m = UiKit.Metrics()
	local card = UiKit.card(body, { size = UDim2.new(1, 0, 0, 70) })
	card.LayoutOrder = order
	UiKit.label(card, {
		text = entry.label:upper(),
		size = UDim2.new(1, -110, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(card, {
		text = entry.blurb,
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, -110, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	local button = UiKit.button(card, {
		text = values[entry.key] and "On" or "Off",
		size = UDim2.fromOffset(92, m.targetSize),
		position = UDim2.new(1, -92, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		colour = values[entry.key] and UiKit.Theme.Rain or UiKit.Theme.DeepNavy,
		onClick = function()
			values[entry.key] = not values[entry.key]
			button.Text = values[entry.key] and "On" or "Off"
			button.BackgroundColor3 = values[entry.key] and UiKit.Theme.Rain or UiKit.Theme.DeepNavy
			push()
		end,
	})
	return button
end

function Settings.Open()
	local m = UiKit.Metrics()
	local body, close = Hud.Modal("SETTINGS", m.compact and 340 or 480, m.compact and 420 or 470)
	if not body then
		return
	end
	local order = 0
	for _, entry in ipairs(NUMERIC) do
		order = order + 1
		numericRow(body, entry, order)
	end
	for _, entry in ipairs(TOGGLES) do
		order = order + 1
		toggleRow(body, entry, order)
	end
	local note = UiKit.label(body, {
		text = "Saved on your profile. Audio cues stay silent until the owner uploads sound ids — this panel sets the volume they will play at.",
		size = UDim2.new(1, 0, 0, 44),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	note.LayoutOrder = 90
	local done = UiKit.button(body, {
		text = "Done",
		size = UDim2.new(1, 0, 0, 40),
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Ink,
		onClick = close,
	})
	done.LayoutOrder = 99
end

function Settings.Init()
	Audio.Init()
	apply()
	Hud.AddAction({ id = "Settings", text = "Settings", actionId = "settings", order = 80,
		onClick = Settings.Open })
	InputMap.OnAction("settings", function()
		if not Hud.IsModalOpen() then
			Settings.Open()
		end
	end)
	Hud.OnProfile(function(profile)
		if type(profile) == "table" and type(profile.settings) == "table" then
			for key, value in pairs(profile.settings) do
				if values[key] ~= nil and type(value) == type(values[key]) then
					values[key] = value
				end
			end
			apply()
		end
	end)
	return Settings
end

return Settings
