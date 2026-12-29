--[[
	CalendarUI.lua
	The interactive calendar in Chapter Three.

	February 2024 is a real calendar: 29 days (2024 is a leap year), February 1
	2024 was a Thursday. The 25th is the only day in this month that carries a
	memory, and it is the only day that says anything. Every other day is
	honestly empty — the game never invents an event for a date you have not
	given me.

	The strip underneath is the ongoing tradition: February 25 in 2024, 2025,
	2026 and then 2027, the date this experience is for.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)

local StageUI = require(script.Parent.StageUI)
local AudioController = require(script.Parent.AudioController)

local CalendarUI = {}

local openRoot = nil

local WEEKDAYS = { "S", "M", "T", "W", "T", "F", "S" }
local DAYS_IN_FEB_2024 = 29
local FIRST_WEEKDAY_OFFSET = 4 -- Feb 1 2024 was a Thursday (Sun = 1)

local YEAR_NOTES = {
	[2024] = "The day our calendar started.",
	[2025] = "One year. Still choosing you.",
	[2026] = "Two years. Still you.",
	[2027] = "Three years — the day this was built for.",
}

function CalendarUI.Close()
	if openRoot then
		local root = openRoot
		openRoot = nil
		UIUtil.fade(root, 1, 0.2)
		task.delay(0.25, function()
			root:Destroy()
		end)
	end
end

function CalendarUI.IsOpen()
	return openRoot ~= nil
end

function CalendarUI.Show(options)
	options = options or {}
	if openRoot then
		return
	end
	AudioController.Play("SFX_PageTurn")

	local root = UIUtil.frame({
		Name = "CalendarModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.2,
		Active = true,
		Parent = StageUI.Layer("Modal"),
	})
	openRoot = root

	local panel = UIUtil.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0.9, 0),
		BackgroundColor3 = Config.Palette.Paper,
		Parent = root,
	})
	UIUtil.corner(panel, UDim.new(0, 12))
	UIUtil.new("UISizeConstraint", { MaxSize = Vector2.new(560, 660), Parent = panel })
	UIUtil.padding(panel, 16)

	UIUtil.label("FEBRUARY 2024", {
		Size = UDim2.new(1, -50, 0, 22),
		Font = Config.Fonts.Heading,
		TextSize = 15,
		TextColor3 = Config.Palette.RoseDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	UIUtil.label("The calendar we did not know we were starting", {
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, -50, 0, 20),
		Font = Config.Fonts.Quote,
		TextSize = 12,
		TextColor3 = Config.Palette.Ink,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	local closeButton = UIUtil.button("✕", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.88,
		TextColor3 = Config.Palette.Ink,
		Font = Config.Fonts.Heading,
		TextSize = 15,
		Parent = panel,
		OnActivated = function()
			CalendarUI.Close()
		end,
	})
	UIUtil.corner(closeButton, UDim.new(0, 16))

	-- Weekday header ---------------------------------------------------------
	local headerGrid = UIUtil.frame({
		Position = UDim2.new(0, 0, 0, 50),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	UIUtil.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = headerGrid,
	})
	for index, day in ipairs(WEEKDAYS) do
		UIUtil.label(day, {
			LayoutOrder = index,
			Size = UDim2.new(1 / 7, 0, 1, 0),
			Font = Config.Fonts.Heading,
			TextSize = 11,
			TextColor3 = Config.Palette.RoseDeep,
			TextTransparency = 0.3,
			Parent = headerGrid,
		})
	end

	-- Day grid ---------------------------------------------------------------
	local grid = UIUtil.new("UIGridLayout", {
		CellSize = UDim2.new(1 / 7, -2, 0, 38),
		CellPadding = UDim2.new(0, 2, 0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = UIUtil.frame({
			Name = "Grid",
			Position = UDim2.new(0, 0, 0, 74),
			Size = UDim2.new(1, 0, 0, 240),
			BackgroundTransparency = 1,
			Parent = panel,
		}),
	})

	local noteCard = UIUtil.frame({
		Name = "NoteCard",
		Position = UDim2.new(0, 0, 0, 326),
		Size = UDim2.new(1, 0, 0, 92),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 0.92,
		Parent = panel,
	})
	UIUtil.corner(noteCard, UDim.new(0, 8))
	UIUtil.padding(noteCard, 10)

	local noteTitle = UIUtil.label("Tap a day", {
		Size = UDim2.new(1, 0, 0, 18),
		Font = Config.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Config.Palette.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = noteCard,
	})
	local noteBody = UIUtil.label("Only the 25th holds a memory in this month. The rest is honestly empty.", {
		Position = UDim2.new(0, 0, 0, 20),
		Size = UDim2.new(1, 0, 0, 60),
		Font = Config.Fonts.Body,
		TextSize = 12,
		TextWrapped = true,
		TextColor3 = Config.Palette.Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTransparency = 0.15,
		Parent = noteCard,
	})

	local function showDay(day)
		local gridLayout = grid
		gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		for _, cell in ipairs(gridLayout.Parent:GetChildren()) do
			if cell:IsA("TextButton") then
				local isTarget = tonumber(cell:GetAttribute("Day")) == day
				local isTwentyFifth = tonumber(cell:GetAttribute("Day")) == 25
				cell.BackgroundTransparency = isTarget and 0 or (isTwentyFifth and 0.55 or 0.95)
				cell.TextColor3 = isTarget and Config.Palette.Paper or Config.Palette.Ink
			end
		end
		if day == 25 then
			noteTitle.Text = "FEBRUARY 25, 2024"
			noteBody.Text = "The day our calendar started.\n\nThree years later, it is still the date I look for first."
			AudioController.Play("SFX_UIChime")
		else
			noteTitle.Text = "FEBRUARY " .. tostring(day) .. ", 2024"
			noteBody.Text = "No memory saved for this day.\n\nWhen you give me one, it will live here."
		end
	end

	for index = 1, DAYS_IN_FEB_2024 do
		local cellIndex = index + FIRST_WEEKDAY_OFFSET
		local cell = UIUtil.button(tostring(index), {
			Name = "Day" .. index,
			LayoutOrder = cellIndex,
			BackgroundColor3 = (index == 25) and Config.Palette.RoseDeep or Config.Palette.Mist,
			BackgroundTransparency = (index == 25) and 0.55 or 0.95,
			TextColor3 = Config.Palette.Ink,
			Font = Config.Fonts.Body,
			TextSize = 12,
			BorderSizePixel = 0,
			Parent = grid.Parent,
			OnActivated = function()
				showDay(index)
			end,
		})
		UIUtil.corner(cell, UDim.new(0, 6))
		cell:SetAttribute("Day", index)
	end

	-- Tradition strip --------------------------------------------------------
	UIUtil.label("AND EVERY YEAR SINCE", {
		Position = UDim2.new(0, 0, 0, 430),
		Size = UDim2.new(1, 0, 0, 16),
		Font = Config.Fonts.Heading,
		TextSize = 10,
		TextColor3 = Config.Palette.RoseDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	local strip = UIUtil.frame({
		Position = UDim2.new(0, 0, 0, 450),
		Size = UDim2.new(1, 0, 1, -466),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	UIUtil.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		Parent = strip,
	})

	local years = { 2024, 2025, 2026, 2027 }
	for orderIndex, year in ipairs(years) do
		local isTarget = year == 2027
		local row = UIUtil.frame({
			LayoutOrder = orderIndex,
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = isTarget and Config.Palette.RoseDeep or Config.Palette.Ink,
			BackgroundTransparency = isTarget and 0.25 or 0.9,
			Parent = strip,
		})
		UIUtil.corner(row, UDim.new(0, 6))

		UIUtil.label("February 25, " .. tostring(year), {
			Position = UDim2.new(0, 10, 0, 0),
			Size = UDim2.new(0.42, 0, 1, 0),
			Font = Config.Fonts.Body,
			TextSize = 12,
			TextColor3 = Config.Palette.Paper,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})

		UIUtil.label(YEAR_NOTES[year], {
			Position = UDim2.new(0.42, 0, 0, 0),
			Size = UDim2.new(0.58, -10, 1, 0),
			Font = Config.Fonts.Quote,
			TextSize = 11,
			TextColor3 = isTarget and Config.Palette.Paper or Config.Palette.Mist,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTransparency = 0.2,
			Parent = row,
		})
	end

	showDay(25)
	UIUtil.fade(root, 0.2, 0.25)
end

return CalendarUI
