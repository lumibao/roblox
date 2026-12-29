--[[
	JournalUI.lua
	J opens the whole map of what you have and have not found: districts walked,
	memories found, secrets noticed, quests in progress, the hour and the weather.

	It reads from ClientState (the museum), WorldStateController (the world) and
	SkyController (the sky). It writes nothing.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Story = require(ReplicatedStorage.Shared.Story)
local UI = require(ReplicatedStorage.Shared.UI)
local World = require(ReplicatedStorage.Shared.World)

local ClientState = require(script.Parent.ClientState)
local SkyController = require(script.Parent.SkyController)
local WorldStateController = require(script.Parent.WorldStateController)

local JournalUI = {}

local screen, panel, list, headerLabel, footerLabel

local function build()
	screen = UI.Screen("MoJournal", 19)
	panel = UI.New("Frame", {
		Name = "Journal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 720, 0, 620),
		BackgroundColor3 = Config.Colors.Panel,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 4)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.25)
	headerLabel = UI.Label({
		Name = "Header",
		Text = "THE JOURNAL",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 20,
		TextColor3 = Config.Colors.Text,
		Size = UDim2.new(1, -48, 0, 30),
		Position = UDim2.new(0, 24, 0, 16),
		Parent = panel,
	})
	list = UI.Scroll({
		Name = "List",
		Size = UDim2.new(1, -48, 1, -92),
		Position = UDim2.new(0, 24, 0, 52),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 4,
		Parent = panel,
	})
	footerLabel = UI.Label({
		Name = "Footer",
		Text = "J or ESC closes",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Size = UDim2.new(1, -48, 0, 18),
		Position = UDim2.new(0, 24, 1, -26),
		Parent = panel,
	})
end

local function line(parent, text, height, colour, size, top)
	local label = UI.Label({
		Text = text,
		TextSize = size or 14,
		TextWrapped = true,
		TextColor3 = colour or Config.Colors.Text,
		Size = UDim2.new(1, -12, 0, height),
		Position = UDim2.new(0, 0, 0, top),
		Parent = parent,
	})
	return label
end

local function refresh()
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextLabel") or child:IsA("Frame") then
			child:Destroy()
		end
	end
	local y = 0
	local world = WorldStateController.Snapshot()
	local visited = ClientState.Count()
	local stars = ClientState.StarCount()

	local function section(title)
		line(list, string.upper(title), 24, Config.Colors.Brass, 13, y)
		y = y + 26
	end

	section("The clock")
	local weatherKey = SkyController.Weather()
	local preset = World.Weather.Presets[weatherKey]
	line(list, string.format("%s   ·   %s%s", SkyController.Label(), weatherKey,
		preset and "" or ""), 22, Config.Colors.Text, 15, y)
	y = y + 26

	section("The museum")
	line(list, string.format("%d of %d exhibits read   ·   %d of 12 brass stars",
		visited, Story.TotalExhibits, stars), 22, Config.Colors.Text, 15, y)
	y = y + 26

	section("The world")
	line(list, string.format("%d of %d districts walked", world.districtCount, world.totalDistricts),
		22, Config.Colors.Text, 15, y)
	y = y + 24
	for _, id in ipairs(World.DistrictOrder) do
		local district = World.Districts[id]
		local walked = world.districts[id] == true
		line(list, string.format("%s  %s", walked and "·" or "○", district.Label), 20,
			walked and Config.Colors.Text or Config.Colors.Muted, 13, y)
		y = y + 20
	end
	y = y + 6

	section("Memory objects")
	line(list, string.format("%d of %d found", world.foundCount, world.totalMemories),
		22, Config.Colors.Text, 15, y)
	y = y + 26
	for _, districtId in ipairs(World.DistrictOrder) do
		local entries = World.MemoriesIn(districtId)
		if #entries > 0 then
			local found = 0
			for _, entry in ipairs(entries) do
				if world.found[entry.key] then
					found = found + 1
				end
			end
			line(list, string.format("%s   %d/%d", World.Districts[districtId].Label, found,
				#entries), 20, found == #entries and Config.Colors.Good or Config.Colors.Muted,
				13, y)
			y = y + 20
		end
	end
	y = y + 6

	section("Hidden places")
	line(list, string.format("%d of %d noticed", world.secretCount, #World.Secrets),
		22, Config.Colors.Text, 15, y)
	y = y + 24
	for _, secret in ipairs(World.Secrets) do
		local found = world.secrets[secret.id] == true
		line(list, string.format("%s  %s", found and "·" or "○",
			found and secret.title or "somewhere in " .. World.Districts[secret.district].Label),
			20, found and Config.Colors.Text or Config.Colors.Muted, 13, y)
		y = y + 20
	end
	y = y + 6

	section("Optional work")
	for _, quest in ipairs(World.Quests) do
		local entry = WorldStateController.Quest(quest.id)
		local have = entry and entry.have or 0
		local need = entry and entry.need or 1
		local done = entry and entry.done
		line(list, string.format("%s  %s   (%d/%d)", done and "·" or "○", quest.title, have, need),
			20, done and Config.Colors.Good or Config.Colors.Text, 13, y)
		y = y + 20
	end
	y = y + 8

	section("Controls")
	line(list, "E read / talk      TAB catalogue      J journal      H companion      G hold hands      Y hug      K sit", 40,
		Config.Colors.Muted, 12, y)
	y = y + 44

	list.CanvasSize = UDim2.new(0, 0, 0, y + 12)
end

function JournalUI.IsOpen()
	return panel ~= nil and panel.Visible
end

function JournalUI.Toggle()
	if not screen then
		build()
	end
	local open = not panel.Visible
	panel.Visible = open
	if open then
		refresh()
	end
end

function JournalUI.Open()
	if not screen then
		build()
	end
	panel.Visible = true
	refresh()
end

function JournalUI.Close()
	if panel then
		panel.Visible = false
	end
end

function JournalUI.Init()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.J then
			JournalUI.Toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape and JournalUI.IsOpen() then
			JournalUI.Close()
		end
	end)
	WorldStateController.Changed(function()
		if JournalUI.IsOpen() then
			refresh()
		end
	end)
end

return JournalUI
