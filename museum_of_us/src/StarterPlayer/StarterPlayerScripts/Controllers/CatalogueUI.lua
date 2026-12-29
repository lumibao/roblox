--[[
	CatalogueUI.lua
	The whole visit in one page: every exhibit by year, whether it has been read,
	the twelve brass stars, the three frames that are still empty, and a button
	that walks you back to any of them.

	This is also the replay system. Nothing is gated: the catalogue lists exhibits
	you have not read yet with the same honesty as the ones you have.
]]

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Keepsakes = require(ReplicatedStorage.Shared.Keepsakes)
local Net = require(ReplicatedStorage.Shared.Net)
local Rooms = require(ReplicatedStorage.Shared.Rooms)
local Story = require(ReplicatedStorage.Shared.Story)
local UI = require(ReplicatedStorage.Shared.UI)

local ClientState = require(script.Parent.ClientState)

local CatalogueUI = {}

local screen, backdrop, panel, content, progressLabel, bar, tabsRow
local activeTab = "year1"
local tabButtons = {}
local open = false

local TABS = {
	{ id = "year1", label = "YEAR ONE" },
	{ id = "year2", label = "YEAR TWO" },
	{ id = "year3", label = "YEAR THREE" },
	{ id = "archive", label = "ARCHIVE" },
	{ id = "stars", label = "★ STARS" },
	{ id = "empty", label = "EMPTY FRAMES" },
}

local function clearContent()
	for _, child in ipairs(content:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	content.CanvasPosition = Vector2.new(0, 0)
end

local function addRow(layoutOrder, title, detail, stateText, stateColor, goRoom, goIndex)
	local row = UI.New("Frame", {
		Name = "Row",
		BackgroundColor3 = Config.Colors.Panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		LayoutOrder = layoutOrder,
		Size = UDim2.new(1, -10, 0, 62),
		Parent = content,
	})
	UI.Corner(row, 4)
	UI.Label({
		Name = "Title",
		Text = title,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 15,
		TextColor3 = Config.Colors.Paper,
		Position = UDim2.new(0, 14, 0, 9),
		Size = UDim2.new(1, -130, 0, 20),
		Parent = row,
	})
	UI.Label({
		Name = "Detail",
		Text = detail,
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 14, 0, 31),
		Size = UDim2.new(1, -130, 0, 22),
		Parent = row,
	})
	if stateText then
		UI.Label({
			Name = "State",
			Text = stateText,
			Font = UI.Font(Config.Fonts.Display),
			TextSize = 11,
			TextColor3 = stateColor or Config.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -96, 0, 8),
			Size = UDim2.new(0, 84, 0, 18),
			Parent = row,
		})
	end
	if goRoom and goIndex then
		local go = UI.Button({
			Name = "Go",
			Text = "GO",
			Font = UI.Font(Config.Fonts.Display),
			TextSize = 12,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(0, 64, 0, 30),
			Parent = row,
		})
		go.Activated:Connect(function()
			Net.Fire("TeleportTo", goRoom, goIndex)
			CatalogueUI.Close()
		end)
	end
	return row
end

local function buildExhibitTab(roomId)
	UI.Label({
		Name = "Opening",
		Text = Story.Wings[roomId].Opening,
		TextSize = 13,
		TextColor3 = Config.Colors.Muted,
		TextWrapped = true,
		LayoutOrder = 0,
		Size = UDim2.new(1, -10, 0, 42),
		Parent = content,
	})
	for _, memory in ipairs(Story.InRoom(roomId)) do
		local visited = ClientState.IsVisited(memory.room, memory.index)
		addRow(memory.index + 1,
			string.format("%02d  ·  %s", memory.index, memory.title),
			memory.date .. "   ·   " .. (visited and "read" or "not yet read"),
			visited and "READ" or "UNREAD",
			visited and Config.Colors.Good or Config.Colors.Muted,
			memory.room, memory.index)
	end
end

local function buildStarsTab()
	local found = ClientState.StarCount()
	UI.Label({
		Name = "StarHeader",
		Text = string.format("%d of %d brass stars found. They are hidden in the building, not in a menu: this list is only the record.",
			found, Keepsakes.Count),
		TextSize = 13,
		TextColor3 = Config.Colors.Muted,
		TextWrapped = true,
		LayoutOrder = 0,
		Size = UDim2.new(1, -10, 0, 46),
		Parent = content,
	})
	for _, star in ipairs(Keepsakes.All) do
		local has = ClientState.HasStar(star.index)
		addRow(star.index + 1, star.name,
			has and star.hint or "Not found yet — look again, slowly.",
			has and "★" or "·",
			has and Config.Colors.Brass or Config.Colors.Muted,
			nil, nil)
	end
end

local function buildEmptyTab()
	UI.Label({
		Name = "EmptyHeader",
		Text = "Three frames in this building are deliberately empty. They are not errors: each one is waiting for a real photograph, and says so on its own plate.",
		TextSize = 13,
		TextColor3 = Config.Colors.Muted,
		TextWrapped = true,
		LayoutOrder = 0,
		Size = UDim2.new(1, -10, 0, 56),
		Parent = content,
	})
	for index, frame in ipairs(Story.EmptyFrames) do
		addRow(index + 1, string.upper(Rooms.DisplayName(frame.room)) .. "  ·  " .. frame.title,
			"Needs: " .. frame.needs, "EMPTY", Config.Colors.Muted, frame.room, frame.index)
	end
end

local function rebuild()
	if not content then
		return
	end
	clearContent()
	if activeTab == "stars" then
		buildStarsTab()
	elseif activeTab == "empty" then
		buildEmptyTab()
	else
		buildExhibitTab(activeTab)
	end
	for _, tab in pairs(tabButtons) do
		if tab:GetAttribute("TabId") == activeTab then
			tab.BackgroundColor3 = Config.Colors.BrassDim
			tab.TextColor3 = Config.Colors.Paper
		else
			tab.BackgroundColor3 = Config.Colors.Panel
			tab.TextColor3 = Config.Colors.Muted
		end
	end
end

local function refreshHeader()
	local snapshot = ClientState.Snapshot()
	progressLabel.Text = string.format("%d / %d EXHIBITS   ·   %d / %d STARS",
		ClientState.Count(), Story.TotalExhibits, ClientState.StarCount(), Keepsakes.Count)
	if bar then
		bar.Size = UDim2.new(math.clamp(ClientState.Count() / Story.TotalExhibits, 0, 1), 0, 1, 0)
	end
	if snapshot.sessionOnly then
		progressLabel.Text = progressLabel.Text .. "   ·   NOT SAVING"
	end
end

local function build()
	screen = UI.Screen("MoCatalogue", 25)
	backdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Colors.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	panel = UI.New("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0.88, 0),
		BackgroundColor3 = Config.Colors.Panel,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 6)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.35)

	UI.Label({
		Name = "Header",
		Text = "THE CATALOGUE",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 18,
		TextColor3 = Config.Colors.Brass,
		Position = UDim2.new(0, 26, 0, 18),
		Size = UDim2.new(0, 400, 0, 24),
		Parent = panel,
	})
	progressLabel = UI.Label({
		Name = "Progress",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 26, 0, 44),
		Size = UDim2.new(0, 520, 0, 18),
		Parent = panel,
	})

	local barTrack = UI.New("Frame", {
		Name = "BarTrack",
		BackgroundColor3 = Config.Colors.Ink,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 26, 0, 66),
		Size = UDim2.new(1, -52, 0, 3),
		Parent = panel,
	})
	bar = UI.New("Frame", {
		Name = "Bar",
		BackgroundColor3 = Config.Colors.Brass,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
		Parent = barTrack,
	})

	tabsRow = UI.New("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 26, 0, 82),
		Size = UDim2.new(1, -52, 0, 34),
		Parent = panel,
	})
	UI.New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabsRow,
	})
	for index, tab in ipairs(TABS) do
		local button = UI.Button({
			Name = "Tab_" .. tab.id,
			Text = tab.label,
			Font = UI.Font(Config.Fonts.Display),
			TextSize = 11,
			LayoutOrder = index,
			Size = UDim2.new(0, 108, 1, 0),
			Parent = tabsRow,
		})
		button:SetAttribute("TabId", tab.id)
		button.Activated:Connect(function()
			activeTab = tab.id
			rebuild()
		end)
		tabButtons[tab.id] = button
	end

	local scrollHolder = UI.New("Frame", {
		Name = "ScrollHolder",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 26, 0, 128),
		Size = UDim2.new(1, -52, 1, -184),
		Parent = panel,
	})
	content = UI.Scroll({
		Name = "Content",
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = scrollHolder,
	})
	UI.New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = content,
	})

	local close = UI.Button({
		Name = "Close",
		Text = "CLOSE",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 12,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 26, 1, -18),
		Size = UDim2.new(0, 120, 0, 34),
		Parent = panel,
	})
	close.Activated:Connect(function()
		CatalogueUI.Close()
	end)
	UI.Label({
		Name = "Hint",
		Text = "TAB to close   ·   anything marked UNREAD is still waiting for you",
		TextSize = 11,
		TextColor3 = Config.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -26, 1, -22),
		Size = UDim2.new(0, 420, 0, 20),
		Parent = panel,
	})

	-- keep the canvas tall enough for however many rows were built
	content.ChildAdded:Connect(function()
		task.defer(function()
			local height = content:FindFirstChildOfClass("UIListLayout").AbsoluteContentSize.Y
			content.CanvasSize = UDim2.new(0, 0, 0, height + 8)
		end)
	end)
	content.ChildRemoved:Connect(function()
		task.defer(function()
			local layout = content:FindFirstChildOfClass("UIListLayout")
			if layout then
				content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
			end
		end)
	end)
end

function CatalogueUI.Init()
	if screen then
		return
	end
	build()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Tab then
			CatalogueUI.Toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape and open then
			CatalogueUI.Close()
		end
	end)
	ClientState.Changed(function()
		if open then
			refreshHeader()
			rebuild()
		else
			refreshHeader()
		end
	end)
	refreshHeader()
end

function CatalogueUI.Open()
	CatalogueUI.Init()
	open = true
	refreshHeader()
	rebuild()
	backdrop.Visible = true
	panel.Visible = true
	backdrop.BackgroundTransparency = 1
	UI.Tween(backdrop, { BackgroundTransparency = 0.2 }, 0.2)
end

function CatalogueUI.Close()
	if not panel then
		return
	end
	open = false
	UI.Tween(backdrop, { BackgroundTransparency = 1 }, 0.2)
	task.delay(0.22, function()
		backdrop.Visible = false
		panel.Visible = false
	end)
end

function CatalogueUI.Toggle()
	if open then
		CatalogueUI.Close()
	else
		CatalogueUI.Open()
	end
end

function CatalogueUI.IsOpen()
	return open
end

return CatalogueUI
