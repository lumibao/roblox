--[[
	Loading.lua
	The ninety seconds before the shutters go up.

	Roblox decides when the client can run; it does not decide what the player
	looks at while the controllers boot. This shows the wordmark, a single line
	about what is happening, and a bar that moves only because something actually
	finished starting — the counter is passed in by Client.client.lua, so it can
	never fill up while the client is still idle.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)

local Loading = {}

local state = {
	gui = nil,
	bar = nil,
	line = nil,
	done = false,
}

local LINES = {
	"opening the shutters",
	"checking the fridges",
	"counting the till",
	"waking the cameras",
	"unlocking the back room",
	"reading tonight's rota",
}

local function build()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoLoading"
	gui.DisplayOrder = 60
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local m = UiKit.Metrics()
	local root = UiKit.frame(gui, {
		name = "Backdrop",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Navy,
		corner = false,
	})

	-- A single streetlight cone, low in the frame: enough to imply a window.
	local glow = UiKit.frame(root, {
		name = "Glow",
		size = UDim2.new(1, 0, 0, math.floor(m.height * 0.5)),
		position = UDim2.new(0, 0, 1, -math.floor(m.height * 0.5)),
		transparency = 0.82,
		corner = false,
		zindex = 1,
	})
	glow.BackgroundColor3 = UiKit.Theme.Amber
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	gradient.Parent = glow

	local column = UiKit.frame(root, {
		name = "Column",
		size = UDim2.new(0, math.min(420, m.width - m.margin * 2), 0, 150),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		transparency = 1,
		corner = false,
		zindex = 3,
	})

	UiKit.label(column, {
		text = ("%02d:%02d"):format(Config.Shift.InGameStartHour, 0),
		size = UDim2.new(1, 0, 0, 14),
		textSize = 11,
		font = UiKit.Theme.FontCode,
		colour = UiKit.Theme.Cyan,
		align = Enum.TextXAlignment.Center,
	})
	UiKit.label(column, {
		text = "OPEN LATE",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 46),
		textSize = m.compact and 34 or 40,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.White,
		align = Enum.TextXAlignment.Center,
	})
	UiKit.label(column, {
		text = "A F T E R   H O U R S",
		position = UDim2.new(0, 0, 0, 62),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		font = UiKit.Theme.FontMedium,
		colour = UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Center,
	})

	local track = UiKit.frame(column, {
		name = "Track",
		size = UDim2.new(1, -80, 0, 3),
		position = UDim2.new(0.5, 0, 0, 104),
		anchor = Vector2.new(0.5, 0),
		colour = UiKit.Theme.Rain,
		corner = false,
		zindex = 4,
	})
	local fill = UiKit.frame(track, {
		name = "Fill",
		size = UDim2.new(0, 0, 1, 0),
		colour = UiKit.Theme.Cyan,
		corner = false,
		zindex = 5,
	})
	local line = UiKit.label(column, {
		name = "Line",
		text = LINES[1],
		position = UDim2.new(0, 0, 0, 114),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Center,
	})

	state.gui = gui
	state.bar = fill
	state.line = line
	return gui
end

function Loading.Start()
	if state.gui then
		return
	end
	pcall(build)
end

-- `index` of `total` controllers have finished starting.
function Loading.Step(index, total)
	if not state.gui or state.done then
		return
	end
	local fraction = math.clamp(total > 0 and index / total or 0, 0, 1)
	TweenService:Create(state.bar, TweenInfo.new(0.25), { Size = UDim2.new(fraction, 0, 1, 0) }):Play()
	local line = LINES[math.min(#LINES, 1 + math.floor(fraction * #LINES))]
	if line and state.line then
		state.line.Text = line
	end
end

function Loading.Finish()
	if not state.gui or state.done then
		return
	end
	state.done = true
	Loading.Step(1, 1)
	if state.line then
		state.line.Text = "shift starting"
	end
	task.delay(0.35, function()
		if not state.gui then
			return
		end
		local backdrop = state.gui:FindFirstChild("Backdrop")
		if backdrop then
			TweenService:Create(backdrop, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		end
		task.delay(0.6, function()
			if state.gui then
				state.gui:Destroy()
				state.gui = nil
			end
		end)
	end)
end

return Loading
