--[[
	Menu.lua
	The front door and the end of the night.

	Two screens live here because they are the same card seen twice: the title
	card a player meets on join, and the shift report they get when the lights are
	switched back on. Both are built from the same panel shape, both scale with
	UiKit.Metrics(), and neither decides anything — "CLOCK IN" asks the server to
	start a shift, and the report only displays what the server already counted.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Net = require(ReplicatedStorage.Shared.Net)
local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Hud = require(script.Parent.Hud)

local Menu = {}

local state = {
	gui = nil,
	panel = nil,
	body = nil,
	mode = nil, -- "title" | "report"
	open = false,
	shiftActive = false,
	lastShift = nil,
}

local render = function() end

local function panelSize()
	local m = UiKit.Metrics()
	if m.compact then
		return UDim2.new(1, -m.margin * 2, 0, 0), math.min(430, m.height - m.margin * 2 - 40)
	end
	return UDim2.new(0, math.min(520, m.width - 80), 0, 0), 400
end

local function build()
	local m = UiKit.Metrics()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoMenu"
	gui.DisplayOrder = 40
	gui.ResetOnSpawn = false
	UiKit.ApplyScreenGui(gui)

	local scrim = UiKit.frame(gui, {
		name = "Scrim",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Navy,
		transparency = 0.35,
		corner = false,
		zindex = 1,
	})
	scrim.Active = false

	local width, height = panelSize()
	local panel = UiKit.frame(gui, {
		name = "Panel",
		size = UDim2.new(width.X.Scale, width.X.Offset, 0, height),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.65,
		zindex = 5,
		padding = { top = 20, right = 20, bottom = 18, left = 20 },
	})

	local body = UiKit.frame(panel, {
		name = "Body",
		size = UDim2.new(1, 0, 1, 0),
		transparency = 1,
		corner = false,
		zindex = 6,
		list = { padding = 10, direction = Enum.FillDirection.Vertical },
	})
	body.Parent = panel

	state.gui = gui
	state.panel = panel
	state.body = body
	render()
	return gui
end

local function clear()
	if not state.body then
		return
	end
	UiKit.clearLayoutChildren(state.body)
end

local function titleView()
	local m = UiKit.Metrics()
	clear()

	UiKit.label(state.body, {
		text = ("NIGHT SHIFT  ·  %02d:00 — %02d:00"):format(Config.Shift.InGameStartHour, Config.Shift.InGameEndHour),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(state.body, {
		text = "AFTER HOURS",
		size = UDim2.new(1, 0, 0, m.compact and 36 or 42),
		textSize = m.compact and 30 or 36,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.White,
	})
	UiKit.label(state.body, {
		text = "One store, one night, five stages — and the quiet that follows you home.",
		size = UDim2.new(1, 0, 0, 34),
		textSize = 12,
		colour = UiKit.Theme.Silver,
		textWrapped = true,
	})

	local hints = UiKit.frame(state.body, {
		name = "Hints",
		size = UDim2.new(1, 0, 0, 26),
		transparency = 1,
		corner = false,
		zindex = 7,
		list = { padding = 6, direction = Enum.FillDirection.Horizontal },
	})
	for _, action in ipairs({ "interact", "sprint", "inventory" }) do
		UiKit.hintChip(hints, action, 20)
	end

	local buttons = UiKit.frame(state.body, {
		name = "Buttons",
		size = UDim2.new(1, 0, 0, m.targetSize + 8),
		transparency = 1,
		corner = false,
		zindex = 7,
		list = { padding = 8, direction = m.compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal },
	})
	local clockIn = UiKit.button(buttons, {
		name = "ClockIn",
		text = "CLOCK IN",
		size = m.compact and UDim2.new(1, 0, 0, m.targetSize) or UDim2.new(0, 170, 0, m.targetSize),
		height = m.targetSize,
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Navy,
		font = UiKit.Theme.FontBold,
		onClick = function()
			Menu.Close()
			if not state.shiftActive then
				Net.FireServer("ShiftRequest", "start")
			end
		end,
	})
	UiKit.button(buttons, {
		name = "Settings",
		text = "SETTINGS",
		size = m.compact and UDim2.new(1, 0, 0, m.targetSize) or UDim2.new(0, 130, 0, m.targetSize),
		colour = UiKit.Theme.Rain,
		onClick = function()
			Menu.Close()
			require(script.Parent.Settings).Open()
		end,
	})
	local focusables = { clockIn }
	for _, child in ipairs(buttons:GetChildren()) do
		if child:IsA("GuiButton") then
			table.insert(focusables, child)
		end
	end
	UiKit.FocusGroup(buttons)
	UiKit.ChainFocus(focusables, m.compact and "vertical" or "horizontal")
end

local function reportView()
	local m = UiKit.Metrics()
	clear()
	local shift = state.lastShift or {}
	local stats = shift.stats or {}
	local elapsed = shift.elapsed or 0
	local minutes = math.floor(elapsed / 60)
	local seconds = elapsed % 60

	UiKit.label(state.body, {
		text = "SHIFT COMPLETE",
		size = UDim2.new(1, 0, 0, 34),
		textSize = m.compact and 24 or 28,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(state.body, {
		text = ("You gave the store %d:%02d of the night. The store gave it back."):format(minutes, seconds),
		size = UDim2.new(1, 0, 0, 20),
		textSize = 12,
		colour = UiKit.Theme.Silver,
		textWrapped = true,
	})

	local rows = {
		{ "Customers served", tostring(stats.served or 0) },
		{ "Sales rung up", tostring(stats.sales or 0) },
		{ "Walked out", tostring(stats.abandoned or 0) },
		{ "Shift number", tostring(shift.shiftNumber or 1) },
	}
	for index, row in ipairs(rows) do
		local line = UiKit.frame(state.body, {
			name = "Row_" .. index,
			size = UDim2.new(1, 0, 0, 26),
			transparency = 1,
			corner = false,
			zindex = 7,
		})
		UiKit.label(line, { text = row[1], size = UDim2.new(0.7, 0, 1, 0), textSize = 12, colour = UiKit.Theme.Silver })
		UiKit.label(line, {
			text = row[2],
			size = UDim2.new(0.3, 0, 1, 0),
			position = UDim2.new(0.7, 0, 0, 0),
			textSize = 13,
			font = UiKit.Theme.FontCode,
			colour = UiKit.Theme.White,
			align = Enum.TextXAlignment.Right,
		})
	end

	UiKit.label(state.body, {
		text = "Cash, XP and shift credits were paid by the server when the doors locked.",
		size = UDim2.new(1, 0, 0, 30),
		textSize = 11,
		colour = UiKit.Theme.Cyan,
		textWrapped = true,
	})

	UiKit.button(state.body, {
		name = "Continue",
		text = "BACK TO THE FLOOR",
		size = UDim2.new(1, 0, 0, m.targetSize),
		colour = UiKit.Theme.Rain,
		font = UiKit.Theme.FontBold,
		onClick = function()
			Menu.Close()
		end,
	})
end

render = function()
	if not state.body then
		return
	end
	if state.mode == "report" then
		reportView()
	else
		titleView()
	end
end

function Menu.Layout()
	if not state.panel then
		return
	end
	local m = UiKit.Metrics()
	local width, height = panelSize()
	state.panel.Size = UDim2.new(width.X.Scale, width.X.Offset, 0, height)
	state.panel.Position = UDim2.fromScale(0.5, m.compact and 0.5 or 0.48)
	render()
end

function Menu.Open(mode)
	if not state.gui then
		build()
	end
	state.mode = mode or "title"
	render()
	state.gui.Enabled = true
	state.open = true
	UiKit.tween(state.panel, { BackgroundTransparency = 0 }, 0.18)
end

function Menu.Close()
	if not state.gui then
		return
	end
	state.open = false
	state.gui.Enabled = false
end

function Menu.ShowReport(snapshot)
	state.mode = "report"
	state.lastShift = snapshot
	Menu.Open("report")
end

function Menu.IsOpen()
	return state.open
end

function Menu.Init()
	build()
	state.gui.Enabled = false

	Net.OnClientEvent("ShiftState", function(snapshot)
		if type(snapshot) ~= "table" then
			return
		end
		local wasActive = state.shiftActive
		state.shiftActive = snapshot.active == true
		if state.shiftActive then
			state.lastShift = snapshot
			if state.mode == "report" and state.open then
				Menu.Close()
			end
		elseif wasActive then
			-- The server finished the night: show what it counted.
			Menu.ShowReport(state.lastShift or snapshot)
		end
	end)

	InputMap.OnAction("back", function()
		if state.open then
			Menu.Close()
		end
	end)

	-- The title card waits a beat so the store is visible behind it.
	task.delay(1.2, function()
		if not Menu.IsOpen() and not state.shiftActive then
			Menu.Open("title")
		end
	end)

	Hud.OnProfile(function()
		if state.open then
			Menu.Layout()
		end
	end)
	return Menu
end

return Menu
