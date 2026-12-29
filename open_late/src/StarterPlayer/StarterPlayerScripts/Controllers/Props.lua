--[[
	Props.lua
	The store keeps moving when nobody is playing with it.

	Everything here is cosmetic and local: cameras pan, the wall clock follows the
	shift clock, the fridge lights hum, automatic doors open for a player, ceiling
	tubes die in a blackout. The server owns the *state* (PowerOn, event flags);
	this controller only draws it, and a player with a modified client can at most
	make their own store look wrong.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Props = {}

local player = Players.LocalPlayer

local props = {
	cameras = {},
	clockHour = nil,
	clockMinute = nil,
	fridgeDoors = {},
	fridgeLights = {},
	autoDoors = {},
	ceilingLights = {},
	scanners = {},
	drawers = {},
	streetLights = {},
}
local openState = {}
local doorBase = {}
local powered = true
local accumulator = 0
local scanClock = 0

local CAMERA_SPEED = 0.16

local function world()
	return Workspace:FindFirstChild("OpenLate")
end

function Props.Scan()
	props = { cameras = {}, fridgeDoors = {}, fridgeLights = {}, autoDoors = {},
		ceilingLights = {}, scanners = {}, drawers = {}, streetLights = {},
		clockHour = nil, clockMinute = nil }
	local root = world()
	local folder = root and root:FindFirstChild("Props")
	if not folder then
		return false
	end
	for _, part in ipairs(folder:GetDescendants()) do
		if part:IsA("BasePart") then
			local kind = part:GetAttribute("MoAnim")
			if kind == "camera" then
				table.insert(props.cameras, { part = part, base = part.CFrame, phase = #props.cameras * 1.7 })
			elseif kind == "clock_hour" then
				props.clockHour = { part = part, base = part.CFrame }
			elseif kind == "clock_minute" then
				props.clockMinute = { part = part, base = part.CFrame }
			elseif kind == "fridge_door" then
				table.insert(props.fridgeDoors, part)
			elseif kind == "fridge_light" then
				table.insert(props.fridgeLights, part)
			elseif kind == "auto_door" then
				table.insert(props.autoDoors, part)
			elseif kind == "ceiling_light" then
				table.insert(props.ceilingLights, part)
			elseif kind == "scanner" then
				table.insert(props.scanners, part)
			elseif kind == "drawer" then
				table.insert(props.drawers, part)
			elseif kind == "street_light" then
				table.insert(props.streetLights, part)
			end
		end
	end
	return true
end

local function nearestPlayerDistance(position)
	local best = math.huge
	for _, other in ipairs(Players:GetPlayers()) do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			best = math.min(best, (root.Position - position).Magnitude)
		end
	end
	return best
end

local function approach(current, target, speed, delta)
	local difference = target - current
	if math.abs(difference) < 0.001 then
		return target
	end
	return current + difference * math.min(1, speed * delta)
end

-- One pulse, triggered by a real interaction (see Interact.lua).
local PULSES = {
	register = function()
		for _, scanner in ipairs(props.scanners) do
			scanner.Transparency = 0
			TweenService:Create(scanner, TweenInfo.new(0.35), { Transparency = 0.4 }):Play()
		end
		for _, drawer in ipairs(props.drawers) do
			local base = drawer.CFrame
			TweenService:Create(drawer, TweenInfo.new(0.18), { CFrame = base * CFrame.new(0, 0, -1.4) }):Play()
			task.delay(0.9, function()
				if drawer.Parent then
					TweenService:Create(drawer, TweenInfo.new(0.25), { CFrame = base }):Play()
				end
			end)
		end
	end,
	fridge = function()
		for _, light in ipairs(props.fridgeLights) do
			light.Transparency = 0
			task.delay(1.2, function()
				if light.Parent then
					light.Transparency = 0.6
				end
			end)
		end
	end,
	cook = function()
		for _, light in ipairs(props.ceilingLights) do
			local base = light.Color
			light.Color = Color3.fromRGB(255, 214, 150)
			task.delay(0.8, function()
				if light.Parent then
					light.Color = base
				end
			end)
		end
	end,
	door = function()
		-- A door interaction just makes the leaves open eagerly; the proximity
		-- rule below keeps them open while somebody is standing there.
		for _, door in ipairs(props.autoDoors) do
			openState[door] = 1
		end
	end,
	mop = function() end,
	shelf = function() end,
	cctv = function() end,
}

function Props.Pulse(kind)
	local pulse = PULSES[kind]
	if pulse then
		pcall(pulse)
	end
end

function Props.Init()
	Props.Scan()

	RunService.Heartbeat:Connect(function(delta)
		scanClock = scanClock + delta
		if scanClock > 8 then
			scanClock = 0
			if #props.cameras == 0 then
				Props.Scan()
			end
		end

		accumulator = accumulator + delta
		if accumulator < 0.06 then
			return
		end
		local step = accumulator
		accumulator = 0

		-- Cameras: a slow pan, out of phase with each other.
		if not UiKit.ReducedMotion then
			for _, camera in ipairs(props.cameras) do
				camera.phase = camera.phase + step * CAMERA_SPEED
				local sweep = math.sin(camera.phase) * 0.45
				camera.part.CFrame = camera.base * CFrame.Angles(0, sweep, 0)
			end
		end

		-- Wall clock: the hour hand and minute hand read the shift clock, so a
		-- player can look up and see how far into the night it is.
		local hour = Lighting.ClockTime or 22
		if props.clockHour then
			local hourAngle = -(hour % 12) / 12 * math.pi * 2
			props.clockHour.part.CFrame = props.clockHour.base * CFrame.Angles(0, 0, hourAngle)
		end
		if props.clockMinute then
			local minuteAngle = -(hour % 1) * math.pi * 2
			props.clockMinute.part.CFrame = props.clockMinute.base * CFrame.Angles(0, 0, minuteAngle)
		end

		-- Automatic doors slide for a body, not for a button; the fridge doors
		-- swing on their hinge. Both remember their closed CFrame the first time
		-- they are seen, so the map does not need to encode hinges.
		for _, door in ipairs(props.autoDoors) do
			if not doorBase[door] then
				doorBase[door] = door.CFrame
			end
			local near = nearestPlayerDistance(door.Position) < 14
			openState[door] = approach(openState[door] or 0, near and 1 or 0, 3.5, step)
			local direction = door.Name:find("L") and -1 or 1
			door.CFrame = doorBase[door] * CFrame.new(direction * 3.0 * openState[door], 0, 0)
		end
		for _, door in ipairs(props.fridgeDoors) do
			if not doorBase[door] then
				doorBase[door] = door.CFrame
			end
			local near = nearestPlayerDistance(door.Position) < 11
			openState[door] = approach(openState[door] or 0, near and 1 or 0, 3, step)
			door.CFrame = doorBase[door] * CFrame.Angles(0, openState[door] * 1.1, 0)
		end

		-- Power state drives the ceiling tubes and the streetlights.
		local root = world()
		local live = root == nil or root:GetAttribute("PowerOn") ~= false
		if live ~= powered then
			powered = live
			for _, light in ipairs(props.ceilingLights) do
				TweenService:Create(light, TweenInfo.new(0.5), {
					Transparency = live and 0 or 1,
					Color = live and Color3.fromRGB(77, 208, 225) or Color3.fromRGB(40, 44, 52),
				}):Play()
			end
			for _, light in ipairs(props.streetLights) do
				TweenService:Create(light, TweenInfo.new(0.9), {
					Transparency = live and 0 or 0.35,
				}):Play()
			end
		end
	end)
	return Props
end

return Props
