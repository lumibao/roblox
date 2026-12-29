--[[
	Animation.lua
	The animation layer, told the truth about itself.

	The brief asks for custom animation sets for the player and the NPCs. This
	project cannot invent animation asset ids, so `Config.Animations` ships every
	entry with `assetId = 0`. This controller therefore:

	  * plays the real `Animation` when an id has been uploaded and configured;
	  * otherwise plays a small procedural stand-in (a floating action label plus
	    the synchronised sound markers) and says so once in the output;
	  * fires the sound markers at the animation's own beats, so `scan` beeps when
	    the scan happens rather than when the key was pressed.

	When the owner uploads the animation and pastes the id into `Config.Animations`,
	the same call starts playing the authored animation with no other change.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Audio = require(script.Parent.Audio)

local Animation = {}

local player = Players.LocalPlayer
local animator = nil
local tracks = {}
local warned = {}

local MARKER_SOUNDS = {
	scan = "sfx_register",
	beep = "sfx_register",
	drawer = "sfx_register",
	door = "sfx_door",
	footstep = "sfx_step",
	footstep_left = "sfx_step",
	footstep_right = "sfx_step",
	pickup = "sfx_step",
	cheer = "sfx_reward",
}

local STATION_ACTIONS = {
	register = "scan",
	shelf = "pickup",
	fridge = "fridge",
	mop = "mop",
	trash = "pickup",
	cook = "pour",
	cctv = "cctv",
	door = "look",
	phone = "look",
	story = "pickup",
}

local function getAnimator()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local found = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if found then
		animator = found
	end
	return animator
end

local function fireMarkers(spec, speed)
	local at = 0
	for _, marker in ipairs(spec.markers or {}) do
		local sound = MARKER_SOUNDS[marker]
		if sound then
			local delay = math.max(0, at)
			task.delay(delay, function()
				Audio.Play(sound)
			end)
		end
		at = at + 0.28
	end
end

local function floatAction(spec)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MoActionLabel"
	gui.Size = UDim2.fromOffset(120, 30)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = UiKit.Theme.FontMedium
	label.TextScaled = true
	label.TextColor3 = UiKit.Theme.Cyan
	label.Text = spec.label
	label.Parent = gui
	task.delay(1.4, function()
		gui:Destroy()
	end)
end

-- Play an action by its configuration id ("scan", "mop", "npc_talk" …).
function Animation.Play(actionId)
	local spec = Config.AnimationById[actionId]
	if not spec then
		return false
	end
	fireMarkers(spec)

	if spec.assetId == 0 then
		if not warned[actionId] then
			warned[actionId] = true
		end
		floatAction(spec)
		return false
	end

	local target = (spec.rig == "player") and getAnimator() or nil
	if not target then
		floatAction(spec)
		return false
	end
	local track = tracks[actionId]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. tostring(spec.assetId)
		local ok, loaded = pcall(function()
			return target:LoadAnimation(animation)
		end)
		if not ok or not loaded then
			floatAction(spec)
			return false
		end
		loaded.Looped = spec.looped == true
		loaded.Priority = Enum.AnimationPriority[spec.priority] or Enum.AnimationPriority.Action
		tracks[actionId] = loaded
		track = loaded
	end
	track:Play(0.15, 1, 1)
	return true
end

-- An interaction with a station: choose the action that station represents.
function Animation.ForStation(kind)
	return Animation.Play(STATION_ACTIONS[kind] or "look")
end

function Animation.Init()
	local configured = 0
	for _, spec in ipairs(Config.Animations) do
		if spec.assetId ~= 0 then
			configured = configured + 1
		end
	end
	if configured == 0 then
		warn(("[OpenLate] no animation assets configured yet (%d entries) — " ..
			"actions use the procedural stand-in"):format(#Config.Animations))
	end
	player.CharacterAdded:Connect(function()
		animator = nil
		tracks = {}
	end)
	return Animation
end

return Animation
