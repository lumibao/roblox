--[[
	GuestbookUI.lua
	The book at the door. Your name goes into the save file and onto the brass
	plate on the lectern, where it stays.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UI = require(ReplicatedStorage.Shared.UI)

local ClientState = require(script.Parent.ClientState)

local GuestbookUI = {}

local screen, backdrop, panel, box, currentLabel, open = false

local function build()
	screen = UI.Screen("MoGuestbook", 24)
	backdrop = UI.New("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Colors.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	panel = UI.New("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 460, 0, 300),
		BackgroundColor3 = Config.Colors.Paper,
		BorderSizePixel = 0,
		Visible = false,
		Parent = screen,
	})
	UI.Corner(panel, 4)
	UI.Stroke(panel, Config.Colors.BrassDim, 1, 0.35)

	UI.Label({
		Name = "Header",
		Text = "THE VISITOR'S BOOK",
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 16,
		TextColor3 = Config.Colors.BrassDim,
		Position = UDim2.new(0, 26, 0, 24),
		Size = UDim2.new(1, -52, 0, 22),
		Parent = panel,
	})
	UI.Label({
		Name = "Blurb",
		Text = "Write your name, or a word you would leave for whoever reads this after you. It is kept with the museum.",
		TextSize = 13,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 26, 0, 52),
		Size = UDim2.new(1, -52, 0, 44),
		Parent = panel,
	})

	box = UI.New("TextBox", {
		Name = "Entry",
		PlaceholderText = "your name",
		Text = "",
		ClearTextOnFocus = false,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 16,
		TextColor3 = Config.Colors.Ink,
		BackgroundColor3 = Config.Colors.PaperShade,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 26, 0, 104),
		Size = UDim2.new(1, -52, 0, 40),
		Parent = panel,
	})
	UI.Padding(box, 0, 10, 0, 10)

	currentLabel = UI.Label({
		Name = "Current",
		Text = "",
		TextSize = 12,
		TextColor3 = Config.Colors.Muted,
		Position = UDim2.new(0, 26, 0, 152),
		Size = UDim2.new(1, -52, 0, 18),
		Parent = panel,
	})

	local sign = UI.Button({
		Name = "Sign",
		Text = "SIGN",
		Position = UDim2.new(0, 26, 1, -66),
		Size = UDim2.new(0, 150, 0, 40),
		Parent = panel,
	})
	sign.Activated:Connect(function()
		local text = string.gsub(box.Text or "", "^%s*(.-)%s*$", "%1")
		if text ~= "" then
			Net.Fire("SetGuestbook", text)
			GuestbookUI.Close()
		end
	end)

	local close = UI.Button({
		Name = "Close",
		Text = "LATER",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -26, 1, -66),
		Size = UDim2.new(0, 120, 0, 40),
		Parent = panel,
	})
	close.Activated:Connect(function()
		GuestbookUI.Close()
	end)
end

function GuestbookUI.Init()
	if screen then
		return
	end
	build()
	ClientState.Changed(function(snapshot)
		if currentLabel then
			currentLabel.Text = snapshot.guestbook ~= ""
				and ("Signed: " .. string.upper(snapshot.guestbook))
				or "Not signed yet."
		end
	end)
end

function GuestbookUI.Open()
	GuestbookUI.Init()
	open = true
	backdrop.Visible = true
	panel.Visible = true
	local snapshot = ClientState.Snapshot()
	currentLabel.Text = snapshot.guestbook ~= ""
		and ("Signed: " .. string.upper(snapshot.guestbook))
		or "Not signed yet."
	box.Text = snapshot.guestbook or ""
	task.defer(function()
		box:CaptureFocus()
	end)
end

function GuestbookUI.Close()
	open = false
	box:ReleaseFocus()
	backdrop.Visible = false
	panel.Visible = false
end

function GuestbookUI.IsOpen()
	return open
end

return GuestbookUI
