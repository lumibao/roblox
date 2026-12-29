--[[
	CameraRig.lua
	Marker-driven camera work.

	A shot names two parts that exist in the world: where the camera stands, and
	what it looks at. This module turns that into an eased move with a per-shot
	field of view, a tiny handheld float so the frame breathes, a cross-fade from
	wherever the camera already was, and a subtitle hook.

	Free play is untouched: the camera is only Scriptable while a sequence runs,
	and movement is restored the moment it ends or is skipped.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local CameraRig = {}

local camera = Workspace.CurrentCamera
local playing = false
local skipRequested = false

local function ease(kind, alpha)
	if kind == "Quad" then
		return 1 - (1 - alpha) ^ 2
	elseif kind == "Cubic" then
		return 1 - (1 - alpha) ^ 3
	elseif kind == "Linear" then
		return alpha
	end
	return math.sin(alpha * math.pi / 2)
end

local function handheld(seconds, intensity)
	local x = math.sin(seconds * 0.63) * 0.5 + math.sin(seconds * 1.71) * 0.22
	local y = math.cos(seconds * 0.51) * 0.5 + math.cos(seconds * 1.37) * 0.18
	return CFrame.Angles(x * intensity, y * intensity, math.sin(seconds * 0.37) * intensity * 0.5)
end

local function findPart(name)
	local root = Workspace:FindFirstChild("Museum")
	if not root or not name then
		return nil
	end
	return root:FindFirstChild(name, true)
end

function CameraRig.IsPlaying()
	return playing
end

function CameraRig.Skip()
	if playing then
		skipRequested = true
	end
end

local function lockMovement(lock)
	local character = game:GetService("Players").LocalPlayer.Character
	local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
	if humanoid then
		if lock then
			humanoid.WalkSpeed = 0
		else
			humanoid.WalkSpeed = 14
		end
	end
end

--[[
	Play(shots, options)
	  shots:   array of { from, look, duration, fov, ease }
	  options: { onLine(line, duration), onSkip(), title }
	Yields until the sequence finishes or is skipped.
]]
function CameraRig.Play(shots, options)
	if playing or type(shots) ~= "table" or #shots == 0 then
		return false
	end
	options = options or {}
	playing = true
	skipRequested = false

	camera = Workspace.CurrentCamera
	local previousType = camera.CameraType
	local previousFov = camera.FieldOfView
	local previousCframe = camera.CFrame

	local inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space
			or input.KeyCode == Enum.KeyCode.Return
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			CameraRig.Skip()
		end
	end)

	camera.CameraType = Enum.CameraType.Scriptable
	lockMovement(true)

	for _, shot in ipairs(shots) do
		if skipRequested then
			break
		end
		local fromPart = findPart(shot.from)
		local lookPart = findPart(shot.look)
		if fromPart and lookPart then
			local duration = shot.duration or 5
			local startFov = camera.FieldOfView
			local targetFov = shot.fov or Config.Camera.CinematicFov
			local entryCframe = camera.CFrame
			local lookPosition = lookPart.Position
			local elapsed = 0
			local beat = 0

			if options.onLine and shot.line then
				options.onLine(shot.line, duration)
			end

			while elapsed < duration and not skipRequested do
				local dt = RunService.RenderStepped:Wait()
				elapsed = elapsed + dt
				beat = beat + dt
				local alpha = math.clamp(elapsed / duration, 0, 1)
				local eased = ease(shot.ease, alpha)

				-- a slow push toward whatever is in frame
				local origin = fromPart.Position
				local direction = (lookPosition - origin).Unit
				local position = origin + direction * (eased * 2.2)
				local shotCframe = CFrame.lookAt(position, lookPosition) * handheld(elapsed, Config.Camera.FloatIntensity)

				-- cross-fade from the previous shot over the first third of a second
				local blend = math.clamp(elapsed / 0.35, 0, 1)
				camera.CFrame = entryCframe:Lerp(shotCframe, blend)
				camera.FieldOfView = startFov + (targetFov - startFov) * math.min(1, alpha * 2.5)
			end

			-- let the last frame sit for a beat
			if not skipRequested then
				local hold = 0.35
				local held = 0
				while held < hold do
					local dt = RunService.RenderStepped:Wait()
					held = held + dt
					beat = beat + dt
					local position = fromPart.Position
					local direction = (lookPosition - position).Unit
					camera.CFrame = CFrame.lookAt(position + direction * 2.2, lookPosition)
						* handheld(beat, Config.Camera.FloatIntensity * 0.7)
				end
			end
		else
			warn("[Museum] shot skipped, missing marker: " .. tostring(shot.from) .. " / " .. tostring(shot.look))
		end
	end

	inputConnection:Disconnect()
	lockMovement(false)
	camera.CameraType = previousType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or previousType
	TweenService:Create(camera, TweenInfo.new(0.6), { FieldOfView = Config.Camera.DefaultFov }):Play()
	if previousType == Enum.CameraType.Custom then
		camera.CFrame = previousCframe
	end
	playing = false
	return true
end

return CameraRig
