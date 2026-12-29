--[[
	FrameUI.lua
	The reading room for one exhibit: the photograph (or the honest absence of
	one), the title, the date, the text, and the way to the next frame in the wing.

	Photographs only appear if Media.lua has an id for that exhibit. There is no
	stock image and no fake plate: an empty slot says so, in the frame and here.
]]

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Media = require(ReplicatedStorage.Shared.Media)
local Rooms = require(ReplicatedStorage.Shared.Rooms)
local Story = require(ReplicatedStorage.Shared.Story)
local UI = require(ReplicatedStorage.Shared.UI)

local ClientState = require(script.Parent.ClientState)

local FrameUI = {}

local screen, backdrop, panel
local photoArea, titleLabel, dateLabel, bodyLabel, footerLabel
local prevButton, nextButton, closeButton, videoButton
local current = nil
local currentRoom = nil
local keyConnection = nil

local function build()
	screen = UI.Screen("MoFrame", 20)
	backdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Colors.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})

	panel = UI.New("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.86, 0, 0.8, 0),
		BackgroundColor3 = Config.Colors.Paper,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 4)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.3)

	local maxWidth = UI.New("UISizeConstraint", { MaxSize = Vector2.new(1180, 720), Parent = panel })

	photoArea = UI.New("Frame", {
		Name = "PhotoArea",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 34, 0.5, 0),
		Size = UDim2.new(0.44, -48, 1, -68),
		BackgroundColor3 = Config.Colors.PaperShade,
		BorderSizePixel = 0,
		Parent = panel,
	})

	local textArea = UI.New("Frame", {
		Name = "TextArea",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0.5, -60, 1, -68),
		BackgroundTransparency = 1,
		Parent = panel,
	})

	titleLabel = UI.Label({
		Name = "Title",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 26,
		TextColor3 = Config.Colors.Ink,
		Size = UDim2.new(1, 0, 0, 62),
		Parent = textArea,
	})
	dateLabel = UI.Label({
		Name = "Date",
		Text = "",
		TextSize = 14,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 0, 0, 66),
		Size = UDim2.new(1, 0, 0, 20),
		Parent = textArea,
	})
	local rule = UI.New("Frame", {
		BackgroundColor3 = Config.Colors.BrassDim,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 92),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = textArea,
	})

	local scroller = UI.Scroll({
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 106),
		Size = UDim2.new(1, 0, 1, -166),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = textArea,
	})
	bodyLabel = UI.Label({
		Name = "BodyText",
		Text = "",
		Font = UI.Font(Config.Fonts.Body),
		TextSize = 16,
		TextColor3 = Config.Colors.Ink,
		LineHeight = 1.24,
		Size = UDim2.new(1, -14, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = scroller,
	})

	footerLabel = UI.Label({
		Name = "Footer",
		Text = "",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -12),
		Size = UDim2.new(0.5, 0, 0, 18),
		Parent = textArea,
	})

	local function smallButton(text, position, callback)
		local button = UI.Button({
			Text = text,
			Font = UI.Font(Config.Fonts.Display),
			TextSize = 13,
			TextColor3 = Config.Colors.Paper,
			BackgroundColor3 = Config.Colors.Panel,
			AnchorPoint = Vector2.new(1, 1),
			Position = position,
			Size = UDim2.new(0, 96, 0, 32),
			Parent = textArea,
		})
		button.Activated:Connect(callback)
		return button
	end

	nextButton = smallButton("NEXT  ›", UDim2.new(1, 0, 1, -8), function()
		FrameUI.Step(1)
	end)
	prevButton = smallButton("‹  PREV", UDim2.new(1, -104, 1, -8), function()
		FrameUI.Step(-1)
	end)
	closeButton = smallButton("CLOSE", UDim2.new(1, -208, 1, -8), function()
		FrameUI.Close()
	end)
	videoButton = smallButton("PLAY CLIP", UDim2.new(1, -312, 1, -8), function()
		FrameUI.PlayVideo()
	end)
	videoButton.Visible = false

	-- Photo plate: the same engraving that hangs in the world behind the glass.
	-- The reader and the frame must never disagree about what is missing.
	local pendingPlate = UI.New("Frame", {
		Name = "PlateArt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.8, 0, 0.8, 0),
		BackgroundColor3 = Color3.fromRGB(17, 17, 19),
		BorderSizePixel = 0,
		Parent = photoArea,
	})
	UI.Corner(pendingPlate, 3)
	for _, band in ipairs({
		{ "BandTop", 0, 0.30, Color3.fromRGB(30, 27, 24) },
		{ "BandMid", 0.30, 0.40, Color3.fromRGB(44, 37, 29) },
		{ "BandLow", 0.70, 0.30, Color3.fromRGB(18, 17, 19) },
	}) do
		UI.New("Frame", {
			Name = band[1],
			Position = UDim2.fromScale(0, band[2]),
			Size = UDim2.fromScale(1, band[3]),
			BackgroundColor3 = band[4],
			BorderSizePixel = 0,
			Parent = pendingPlate,
		})
	end
	local medallion = UI.New("Frame", {
		Name = "Medallion",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -34),
		Size = UDim2.new(0, 128, 0, 128),
		BackgroundColor3 = Color3.fromRGB(20, 19, 18),
		BorderSizePixel = 0,
		Parent = pendingPlate,
	})
	UI.Corner(medallion, 64)
	UI.Stroke(medallion, Config.Colors.Brass, 2, 0.35)
	local photoNumber = UI.Label({
		Name = "PlateNumber",
		Text = "",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 44,
		TextColor3 = Config.Colors.Brass,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Parent = medallion,
	})
	local photoIndex = UI.Label({
		Name = "PendingIndex",
		Text = "",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(120, 108, 92),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -62),
		Size = UDim2.new(0.9, 0, 0, 18),
		Parent = pendingPlate,
	})
	local pendingCaption = UI.Label({
		Name = "PendingText",
		Text = "AWAITING PHOTOGRAPH",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 15,
		TextColor3 = Config.Colors.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.new(0.9, 0, 0, 20),
		Parent = pendingPlate,
	})
	photoArea:SetAttribute("Pending", true)

	backdrop.InputBegan = nil
	return screen
end

local WING_NUMERAL = { year1 = "I", year2 = "II", year3 = "III", archive = "IV" }
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }

local function setPhoto(photoId)
	local pendingPlate = photoArea:FindFirstChild("PlateArt")
	local image = photoArea:FindFirstChild("PhotoImage")
	if photoId ~= "" then
		if not image then
			image = UI.New("ImageLabel", {
				Name = "PhotoImage",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Config.Colors.Panel,
				BorderSizePixel = 0,
				ScaleType = Enum.ScaleType.Fit,
				Parent = photoArea,
			})
		end
		image.Image = photoId
		image.Visible = true
		if pendingPlate then
			pendingPlate.Visible = false
		end
	else
		if image then
			image.Visible = false
		end
		if pendingPlate then
			pendingPlate.Visible = true
			local memory = current
			local roomId = memory and memory.room or currentRoom or ""
			local index = (memory and memory.index) or 1
			local label = string.format("%s·%d", WING_NUMERAL[roomId] or "?", index)
			local numeral = pendingPlate:FindFirstChild("PlateNumber", true)
			if numeral then
				numeral.Text = ROMAN[index] or tostring(index)
			end
			local catalogue = pendingPlate:FindFirstChild("PendingIndex")
			if catalogue then
				catalogue.Text = "CAT. " .. label .. "   ·   NO PHOTOGRAPH"
			end
		end
	end
end

local function refreshNav()
	if not current then
		return
	end
	local room = Story.InRoom(current.room)
	local position = 1
	for index, memory in ipairs(room) do
		if memory.key == current.key then
			position = index
		end
	end
	footerLabel.Text = string.format("EXHIBIT %d OF %d  ·  %s", position, #room,
		string.upper(Rooms.DisplayName(current.room)))
	prevButton.Visible = position > 1
	nextButton.Visible = position < #room
	videoButton.Visible = Media.HasVideo(current.key)
end

function FrameUI.Init()
	if screen then
		return
	end
	build()
	keyConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not current or not panel.Visible or UI.TypingFocused() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.E then
			FrameUI.Close()
		elseif input.KeyCode == Enum.KeyCode.Right then
			FrameUI.Step(1)
		elseif input.KeyCode == Enum.KeyCode.Left then
			FrameUI.Step(-1)
		end
	end)
end

function FrameUI.IsOpen()
	return panel ~= nil and panel.Visible
end

function FrameUI.Open(memory)
	if not memory then
		return
	end
	FrameUI.Init()
	current = memory
	currentRoom = memory.room

	titleLabel.Text = memory.title
	dateLabel.Text = memory.date
	bodyLabel.Text = memory.body
	local scroller = bodyLabel.Parent
	scroller.CanvasSize = UDim2.new(0, 0, 0, bodyLabel.AbsoluteSize.Y + 12)
	task.defer(function()
		if bodyLabel and bodyLabel.Parent then
			scroller.CanvasSize = UDim2.new(0, 0, 0, bodyLabel.AbsoluteSize.Y + 12)
		end
	end)
	scroller.CanvasPosition = Vector2.new(0, 0)

	setPhoto(Media.Photo(memory.key))
	refreshNav()

	backdrop.Visible = true
	panel.Visible = true
	backdrop.BackgroundTransparency = 1
	panel.Position = UDim2.fromScale(0.5, 0.52)
	UI.Tween(backdrop, { BackgroundTransparency = 0.25 }, 0.25)
	UI.Tween(panel, { Position = UDim2.fromScale(0.5, 0.5) }, 0.35)

	if ClientState.IsVisited(memory.room, memory.index) then
		footerLabel.Text = footerLabel.Text .. "  ·  READ"
	end
end

function FrameUI.OpenEmpty(frame)
	if not frame then
		return
	end
	FrameUI.Init()
	current = { key = "empty_" .. frame.room, room = frame.room, index = frame.index,
		title = frame.title, date = "no date — no photograph yet", body = frame.body }
	titleLabel.Text = frame.title
	dateLabel.Text = "THIS FRAME IS INTENTIONALLY EMPTY"
	bodyLabel.Text = frame.body .. "\n\nWhat belongs here: " .. tostring(frame.needs)
	bodyLabel.Parent.CanvasSize = UDim2.new(0, 0, 0, bodyLabel.AbsoluteSize.Y + 12)
	setPhoto("")
	footerLabel.Text = "THE HONEST PLATE  ·  " .. string.upper(Rooms.DisplayName(frame.room))
	prevButton.Visible = false
	nextButton.Visible = false
	videoButton.Visible = false

	backdrop.Visible = true
	panel.Visible = true
	backdrop.BackgroundTransparency = 1
	UI.Tween(backdrop, { BackgroundTransparency = 0.25 }, 0.25)
	UI.Tween(panel, { Position = UDim2.fromScale(0.5, 0.5) }, 0.35)
end

function FrameUI.Step(direction)
	if not current or not current.key or string.sub(current.key, 1, 5) == "empty" then
		return
	end
	local room = Story.InRoom(current.room)
	local position = 1
	for index, memory in ipairs(room) do
		if memory.key == current.key then
			position = index
		end
	end
	local nextIndex = position + direction
	if nextIndex < 1 or nextIndex > #room then
		return
	end
	FrameUI.Open(room[nextIndex])
end

function FrameUI.PlayVideo()
	if not current or not Media.HasVideo(current.key) then
		return
	end
	local existing = panel:FindFirstChild("VideoOverlay")
	if existing then
		existing:Destroy()
		return
	end
	local overlay = UI.New("Frame", {
		Name = "VideoOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Colors.Ink,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = panel,
	})
	UI.Corner(overlay, 4)
	local video = UI.New("VideoFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0.82, 0, 0.68, 0),
		BackgroundColor3 = Config.Colors.Ink,
		Video = Media.Video(current.key),
		Looped = false,
		Playing = true,
		Parent = overlay,
	})
	local stop = UI.Button({
		Text = "CLOSE CLIP",
		Position = UDim2.new(0.5, 0, 1, -56),
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(0, 160, 0, 34),
		Parent = overlay,
	})
	stop.Activated:Connect(function()
		video:Destroy()
		overlay:Destroy()
	end)
end

function FrameUI.Close()
	if not panel or not panel.Visible then
		return
	end
	current = nil
	UI.Tween(panel, { Position = UDim2.fromScale(0.5, 0.48) }, 0.22)
	UI.Tween(backdrop, { BackgroundTransparency = 1 }, 0.22)
	task.delay(0.24, function()
		panel.Visible = false
		backdrop.Visible = false
	end)
end

return FrameUI
