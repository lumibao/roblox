--[[
	CinematicDirector.lua
	Marker-driven camera work.

	Every shot in Shared/StoryData.Cinematics names two to four markers that
	exist in the world (CAM_* / LOOK_*). This module turns those markers into a
	tracked, eased camera move with:

	  * smooth positional dolly (from -> to, or a slow drift when there is no `to`)
	  * interpolated look target (lookPart -> lookToPart)
	  * per-shot field of view
	  * a very small handheld float so the frame feels filmed, not welded
	  * a hold phase so the last beat of a shot can breathe

	The player keeps control outside cinematic sequences: the camera is only
	Scriptable while a sequence is running.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local WorldRefs = require(ReplicatedStorage.Shared.WorldRefs)
local PoseEngine = require(ReplicatedStorage.Shared.PoseEngine)

local CinematicDirector = {}

local camera = workspace.CurrentCamera
local playing = false
local skipRequested = false
local activeThread = nil

-- Small deterministic float; two sine waves at different rates read as "human".
local function handheld(seconds, intensity)
	local x = math.sin(seconds * 0.63) * 0.5 + math.sin(seconds * 1.71) * 0.22
	local y = math.cos(seconds * 0.51) * 0.5 + math.cos(seconds * 1.37) * 0.18
	return CFrame.Angles(x * intensity, y * intensity, math.sin(seconds * 0.37) * intensity * 0.5)
end

local function resolveCFrame(partName, fallback)
	if partName then
		local cf = WorldRefs.CFrame(partName)
		if cf then
			return cf
		end
		warn("[ThreeYears] Cinematic marker missing: " .. tostring(partName))
	end
	return fallback
end

function CinematicDirector.IsPlaying()
	return playing
end

function CinematicDirector.Skip()
	skipRequested = true
end

-- Builds a runtime shot table from a StoryData shot definition.
function CinematicDirector.CompileShot(shot)
	local fromCF = resolveCFrame(shot.fromPart, camera.CFrame)
	local toCF = shot.toPart and resolveCFrame(shot.toPart, fromCF) or nil
	local lookCF = shot.lookPart and resolveCFrame(shot.lookPart, nil) or nil
	local lookToCF = shot.lookToPart and resolveCFrame(shot.lookToPart, lookCF) or nil
	if not lookCF then
		lookCF = CFrame.new(fromCF.Position - fromCF.LookVector * 30)
	end
	if not lookToCF then
		lookToCF = lookCF
	end
	return {
		from = fromCF,
		to = toCF,
		lookFrom = lookCF.Position,
		lookTo = lookToCF.Position,
		duration = shot.duration or 6,
		hold = shot.hold or 0,
		fov = shot.fov or Config.Camera.CinematicFov,
		ease = shot.ease or "Sine",
		line = shot.line,
		floatIntensity = shot.floatIntensity or 0.0026,
	}
end

-- Plays one compiled shot. Yields.
local function playShot(compiled)
	local elapsed = 0
	local startFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable

	while elapsed < compiled.duration do
		if skipRequested then
			break
		end
		local dt = RunService.RenderStepped:Wait()
		elapsed = elapsed + dt
		local alpha = math.clamp(elapsed / compiled.duration, 0, 1)
		local eased = PoseEngine.Ease(compiled.ease, alpha)

		local position
		if compiled.to then
			position = compiled.from.Position:Lerp(compiled.to.Position, eased)
		else
			-- no destination: a slow drift along the shot's forward axis
			position = compiled.from.Position + compiled.from.LookVector * (eased * 1.6)
		end

		local lookTarget = compiled.lookFrom:Lerp(compiled.lookTo, eased)
		local baseCFrame = CFrame.lookAt(position, lookTarget)
		camera.CFrame = baseCFrame * handheld(elapsed, compiled.floatIntensity)
		camera.FieldOfView = startFov + (compiled.fov - startFov) * math.min(1, alpha * 3)
	end

	-- Hold phase: keep breathing on the final frame.
	local held = 0
	while held < compiled.hold do
		if skipRequested then
			break
		end
		local dt = RunService.RenderStepped:Wait()
		held = held + dt
		local position = compiled.to and compiled.to.Position or compiled.from.Position
		camera.CFrame = CFrame.lookAt(position, compiled.lookTo) * handheld(held + 10, compiled.floatIntensity * 0.7)
		camera.FieldOfView = compiled.fov
	end
end

--[[
	Plays a named cinematic from StoryData.Cinematics.
	options:
		onShot(shotIndex, shot)
		onLine(line)          -- called when a shot's subtitle should appear
		onDone()
	Yields until the sequence finishes or is skipped.
]]
function CinematicDirector.Play(cinematicName, options)
	options = options or {}
	local shots = StoryData.Cinematics[cinematicName]
	if not shots or #shots == 0 then
		warn("[ThreeYears] Unknown cinematic '" .. tostring(cinematicName) .. "'")
		if options.onDone then
			options.onDone()
		end
		return
	end

	playing = true
	skipRequested = false
	camera = workspace.CurrentCamera

	for index, shot in ipairs(shots) do
		if skipRequested then
			break
		end
		if options.onShot then
			options.onShot(index, shot)
		end
		if shot.line and options.onLine then
			options.onLine(shot.line)
		end
		playShot(CinematicDirector.CompileShot(shot))
	end

	playing = false
	skipRequested = false
	if options.onDone then
		options.onDone()
	end
end

-- Runs a cinematic in its own thread so the caller never blocks input handling.
function CinematicDirector.PlayAsync(cinematicName, options)
	if activeThread then
		task.cancel(activeThread)
	end
	activeThread = task.spawn(function()
		CinematicDirector.Play(cinematicName, options)
	end)
	return activeThread
end

-- Gently returns control to the player camera.
function CinematicDirector.Release(focusPart)
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(Config.Camera.BlendTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ FieldOfView = Config.Camera.DefaultFov }
	)
	tween:Play()
end

function CinematicDirector.AttachToSubject(character)
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

return CinematicDirector
