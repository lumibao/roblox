--[[
	Haunting.lua
	The part of the night that watches you back.

	The brief asks for atmosphere rather than jumpscares, so this controller is
	deliberately slow: a beat arrives, the frame narrows, one line of text appears,
	and it is gone before you can decide whether you read it correctly. Nothing
	here screams, shakes the camera or spawns a monster.

	Events are the server's (`EventChanged`); this file only dresses them. The one
	world-space action, a customer turning to look at the player, moves a server
	NPC and is cosmetic — the NPC's behaviour is still the server's.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Net = require(ReplicatedStorage.Shared.Net)
local Audio = require(script.Parent.Audio)

local Haunting = {}

local player = Players.LocalPlayer

local state = {
	gui = nil,
	vignette = {},
	beam = nil,
	title = nil,
	sub = nil,
	dot = nil,
	static = nil,
	token = 0,
	busy = false,
}

local BEATS = {
	power_outage = { title = "the store holds its breath", sub = "somewhere behind you, a fridge stops humming" },
	cctv_anomaly = { title = "camera three is showing an aisle nobody stocked", sub = "the timestamp reads tomorrow", cctv = true },
	phone_call = { title = "the phone is ringing", sub = "the line was cut in 2009", ring = true },
	strange_customer = { title = "somebody by the door has not blinked", sub = "", stare = true },
	inspection = { title = "a clipboard appears at the glass", sub = "nobody is holding it" },
	missing_delivery = { title = "the crates never arrived", sub = "the loading bay door is still locked" },
	fridge_failure = { title = "something is dripping in aisle two", sub = "the light inside is still on" },
}

local function buildVignette(parent)
	local function edge(name, size, position, rotation)
		local frame = UiKit.frame(parent, {
			name = name,
			size = size,
			position = position,
			transparency = 1,
			corner = false,
			zindex = 2,
		})
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = rotation
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Color = ColorSequence.new(Color3.fromRGB(6, 9, 16))
		gradient.Parent = frame
		return frame
	end
	return {
		top = edge("VignetteTop", UDim2.new(1, 0, 0, 120), UDim2.new(0, 0, 0, 0), 90),
		bottom = edge("VignetteBottom", UDim2.new(1, 0, 0, 160), UDim2.new(0, 0, 1, -160), 270),
		left = edge("VignetteLeft", UDim2.new(0, 120, 1, 0), UDim2.new(0, 0, 0, 0), 0),
		right = edge("VignetteRight", UDim2.new(0, 120, 1, 0), UDim2.new(1, -120, 0, 0), 180),
	}
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoHaunting"
	gui.DisplayOrder = 32
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	UiKit.ApplyScreenGui(gui)
	gui.Enabled = false

	state.vignette = buildVignette(gui)

	-- The letterbox: text sits just above a thin rule, low enough to never cover
	-- the counter, high enough to read on a phone in landscape.
	local beam = UiKit.frame(gui, {
		name = "Beam",
		size = UDim2.new(1, 0, 0, 96),
		position = UDim2.new(0, 0, 1, -110),
		transparency = 1,
		corner = false,
		zindex = 4,
	})
	local rule = UiKit.frame(beam, {
		name = "Rule",
		size = UDim2.new(0, 2, 1, -10),
		position = UDim2.new(0, 32, 0, 5),
		colour = UiKit.Theme.Cyan,
		transparency = 0.2,
		corner = false,
		zindex = 5,
	})
	rule.Size = UDim2.new(0, 2, 1, -10)
	state.title = UiKit.label(beam, {
		name = "Title",
		text = "",
		size = UDim2.new(1, -80, 0, 24),
		position = UDim2.new(0, 46, 0, 14),
		textSize = 14,
		font = UiKit.Theme.FontMedium,
		colour = UiKit.Theme.White,
		textWrapped = true,
		zindex = 5,
	})
	state.sub = UiKit.label(beam, {
		name = "Sub",
		text = "",
		size = UDim2.new(1, -80, 0, 20),
		position = UDim2.new(0, 46, 0, 38),
		textSize = 12,
		colour = UiKit.Theme.Silver,
		textWrapped = true,
		zindex = 5,
	})
	state.dot = UiKit.frame(beam, {
		name = "Ring",
		size = UDim2.fromOffset(10, 10),
		position = UDim2.new(0, 44, 0, 66),
		colour = UiKit.Theme.Amber,
		transparency = 1,
		radius = UDim.new(1, 0),
		zindex = 5,
	})
	state.beam = beam

	local static = UiKit.frame(gui, {
		name = "Static",
		size = UDim2.fromScale(1, 1),
		transparency = 1,
		corner = false,
		zindex = 3,
	})
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 26, 36)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 140, 165)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 26, 36)),
	})
	gradient.Rotation = 12
	gradient.Parent = static
	static.BackgroundColor3 = Color3.fromRGB(30, 38, 50)
	static.Visible = false
	state.static = static

	state.gui = gui
end

local function setVisible(visible)
	if not state.gui then
		return
	end
	state.gui.Enabled = visible
end

local function stare()
	local root = Workspace:FindFirstChild("OpenLate")
	local folder = root and root:FindFirstChild("StoreLayout")
	local customers = folder and folder:FindFirstChild("Customers")
	if not customers then
		return
	end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return
	end
	for _, model in ipairs(customers:GetChildren()) do
		if model:IsA("Model") and model:GetAttribute("MoMysterious") and model.PrimaryPart then
			local position = model.PrimaryPart.Position
			if (position - rootPart.Position).Magnitude < 45 then
				local original = model:GetPivot()
				model:PivotTo(CFrame.lookAt(original.Position,
					Vector3.new(rootPart.Position.X, original.Position.Y, rootPart.Position.Z)))
				-- Put it back the way we found it. If the server has moved the NPC
				-- in the meantime, leave its new position alone: the stare is ours,
				-- the walk is not.
				task.delay(6, function()
					if model.Parent and (model:GetPivot().Position - original.Position).Magnitude < 0.5 then
						model:PivotTo(original)
					end
				end)
				return
			end
		end
	end
end

local function flickerStatic(duration, token)
	if UiKit.ReducedMotion then
		state.static.BackgroundTransparency = 0.82
		task.delay(duration, function()
			if state.token == token then
				state.static.Visible = false
			end
		end)
		return
	end
	state.static.Visible = true
	local until_ = os.clock() + duration
	task.spawn(function()
		while os.clock() < until_ and state.token == token do
			state.static.BackgroundTransparency = 0.72 + math.random() * 0.2
			state.static.Rotation = 0
			state.static.Position = UDim2.fromScale((math.random() - 0.5) * 0.01, (math.random() - 0.5) * 0.01)
			task.wait(0.08 + math.random() * 0.12)
		end
		state.static.Visible = false
	end)
end

-- One beat: narrow the frame, speak once, wait, let go.
function Haunting.Beat(id, duration)
	local beat = BEATS[id]
	if not beat or not state.gui then
		return
	end
	state.token = state.token + 1
	local token = state.token
	local hold = math.min(duration or 6, 9)

	setVisible(true)
	state.beam.BackgroundTransparency = 0.35
	state.title.Text = beat.title
	state.sub.Text = beat.sub or ""
	state.dot.BackgroundTransparency = beat.ring and 0.1 or 1

	TweenService:Create(state.beam, TweenInfo.new(0.4), { BackgroundTransparency = 0.15 }):Play()
	if not UiKit.ReducedMotion then
		for _, edge in pairs(state.vignette) do
			TweenService:Create(edge, TweenInfo.new(0.6), { BackgroundTransparency = 0.25 }):Play()
		end
	end
	if beat.cctv then
		flickerStatic(math.min(4, hold), token)
	end
	if beat.stare then
		stare()
	end
	Audio.Play(beat.ring and "sfx_phone" or "sfx_mystery")

	if beat.ring and not UiKit.ReducedMotion then
		local pulse = 0
		task.spawn(function()
			while state.token == token and pulse < 6 do
				pulse = pulse + 1
				state.dot.BackgroundTransparency = 0.1
				TweenService:Create(state.dot, TweenInfo.new(0.5), { BackgroundTransparency = 0.85 }):Play()
				task.wait(0.55)
			end
		end)
	end

	task.delay(hold, function()
		if state.token ~= token then
			return
		end
		TweenService:Create(state.beam, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		for _, edge in pairs(state.vignette) do
			TweenService:Create(edge, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		end
		task.delay(0.9, function()
			if state.token == token then
				state.static.Visible = false
				setVisible(false)
			end
		end)
	end)
end

function Haunting.Init()
	build()
	Net.OnClientEvent("EventChanged", function(id, active, payload)
		if type(id) ~= "string" then
			return
		end
		if active then
			local duration = type(payload) == "table" and payload.duration or 6
			Haunting.Beat(id, duration)
		end
	end)
	return Haunting
end

return Haunting
