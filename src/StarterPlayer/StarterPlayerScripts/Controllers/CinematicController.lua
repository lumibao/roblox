--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Multi-Shot Cinematic Camera Director, Subtitle Timeline, Skip & Replay Controller
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ThemeConfig = require(Shared:WaitForChild("ThemeConfig"))
local CinematicData = require(Shared:WaitForChild("CinematicData"))

local PlayerMovementController = require(script.Parent:WaitForChild("PlayerMovementController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local AnimationController = require(script.Parent:WaitForChild("AnimationController"))

local CinematicController = {}
CinematicController.IsPlaying = false
CinematicController._skipRequested = false
CinematicController._remotes = nil :: Folder?
CinematicController._onStateVisibilityChange = nil :: ((boolean) -> ())?

function CinematicController.SetHUDVisibilityCallback(fn: (boolean) -> ())
    CinematicController._onStateVisibilityChange = fn
end

function CinematicController.PlayCinematic(cinematicId: string)
    local def = CinematicData[cinematicId]
    if not def or CinematicController.IsPlaying then
        return
    end

    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChild("PlayerGui")
    local camera = Workspace.CurrentCamera
    if not playerGui or not camera then
        return
    end

    CinematicController.IsPlaying = true
    CinematicController._skipRequested = false
    if CinematicController._onStateVisibilityChange then
        CinematicController._onStateVisibilityChange(false)
    end
    PlayerMovementController.SetControlsEnabled(false)
    AudioController.SetCinematicTrackOverride(def.MusicTrackId)

    local savedCameraType = camera.CameraType
    local savedFOV = camera.FieldOfView
    local savedClock = Lighting.ClockTime

    -- Create Letterbox & Subtitle Overlay
    local gui = Instance.new("ScreenGui")
    gui.Name = "AsteriaCinematicOverlay"
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 400
    gui.ResetOnSpawn = false
    gui.Parent = playerGui

    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 0)
    topBar.BackgroundColor3 = Color3.new(0, 0, 0)
    topBar.BorderSizePixel = 0
    topBar.Parent = gui

    local botBar = Instance.new("Frame")
    botBar.AnchorPoint = Vector2.new(0, 1)
    botBar.Position = UDim2.fromScale(0, 1)
    botBar.Size = UDim2.new(1, 0, 0, 0)
    botBar.BackgroundColor3 = Color3.new(0, 0, 0)
    botBar.BorderSizePixel = 0
    botBar.Parent = gui

    TweenService:Create(topBar, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, 0.11, 0) }):Play()
    TweenService:Create(botBar, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, 0.13, 0) }):Play()

    local titleTag = Instance.new("TextLabel")
    titleTag.Position = UDim2.new(0.04, 0, 0.03, 0)
    titleTag.Size = UDim2.new(0.6, 0, 0, 28)
    titleTag.BackgroundTransparency = 1
    titleTag.Font = ThemeConfig.Fonts.Heading
    titleTag.TextXAlignment = Enum.TextXAlignment.Left
    titleTag.TextSize = 15
    titleTag.TextColor3 = ThemeConfig.Colors.StardustGold
    titleTag.Text = "✦ " .. def.Title
    titleTag.Parent = gui

    local skipBtn = Instance.new("TextButton")
    skipBtn.AnchorPoint = Vector2.new(1, 0)
    skipBtn.Position = UDim2.new(0.96, 0, 0.028, 0)
    skipBtn.Size = UDim2.fromOffset(142, 34)
    skipBtn.BackgroundColor3 = ThemeConfig.Colors.MidnightIndigo
    skipBtn.BackgroundTransparency = 0.2
    skipBtn.Font = ThemeConfig.Fonts.Medium
    skipBtn.TextSize = 13
    skipBtn.TextColor3 = ThemeConfig.Colors.StarlightWhite
    skipBtn.Text = "Skip Scene  »"
    skipBtn.Parent = gui
    local skipCorner = Instance.new("UICorner")
    skipCorner.CornerRadius = ThemeConfig.Dimensions.CornerRadiusPill
    skipCorner.Parent = skipBtn
    local skipStroke = Instance.new("UIStroke")
    skipStroke.Color = ThemeConfig.Colors.NebulaViolet
    skipStroke.Thickness = 1.2
    skipStroke.Parent = skipBtn

    skipBtn.Activated:Connect(function()
        AudioController.PlayUIClick()
        CinematicController._skipRequested = true
    end)

    local speakerLbl = Instance.new("TextLabel")
    speakerLbl.AnchorPoint = Vector2.new(0.5, 1)
    speakerLbl.Position = UDim2.new(0.5, 0, 0.915, 0)
    speakerLbl.Size = UDim2.new(0.75, 0, 0, 22)
    speakerLbl.BackgroundTransparency = 1
    speakerLbl.Font = ThemeConfig.Fonts.Title
    speakerLbl.TextSize = 15
    speakerLbl.TextColor3 = ThemeConfig.Colors.AuroraPink
    speakerLbl.Text = ""
    speakerLbl.Parent = gui

    local subtitleLbl = Instance.new("TextLabel")
    subtitleLbl.AnchorPoint = Vector2.new(0.5, 1)
    subtitleLbl.Position = UDim2.new(0.5, 0, 0.968, 0)
    subtitleLbl.Size = UDim2.new(0.78, 0, 0, 44)
    subtitleLbl.BackgroundTransparency = 1
    subtitleLbl.TextWrapped = true
    subtitleLbl.Font = ThemeConfig.Fonts.Medium
    subtitleLbl.TextSize = 18
    subtitleLbl.TextColor3 = ThemeConfig.Colors.StarlightWhite
    subtitleLbl.TextStrokeTransparency = 0.35
    subtitleLbl.Text = ""
    subtitleLbl.Parent = gui

    local dof = Lighting:FindFirstChild("AsteriaCinematicDOF") :: DepthOfFieldEffect?
    if not dof then
        local createdDof = Instance.new("DepthOfFieldEffect")
        createdDof.Name = "AsteriaCinematicDOF"
        createdDof.InFocusRadius = 35
        createdDof.FarIntensity = 0.35
        createdDof.NearIntensity = 0.15
        createdDof.Parent = Lighting
        dof = createdDof
    end
    local activeDof = dof :: DepthOfFieldEffect
    activeDof.Enabled = true

    camera.CameraType = Enum.CameraType.Scriptable

    task.spawn(function()
        local ok, err = pcall(function()
            for _, shot in ipairs(def.Shots) do
                if CinematicController._skipRequested then
                    break
                end

                if shot.ClockTimeOverride then
                    Lighting.ClockTime = shot.ClockTimeOverride
                end
                if shot.FocusDistance then
                    activeDof.FocusDistance = shot.FocusDistance
                end

                if shot.HatsukiAnim then
                    local world = Workspace:FindFirstChild("AsteriaWorld")
                    local hatsuki = world and world:FindFirstChild("Hatsuki", true)
                    if hatsuki and hatsuki:IsA("Model") then
                        AnimationController.PlayClipOnModel(hatsuki, shot.HatsukiAnim, 0.25)
                    end
                end

                speakerLbl.Text = if shot.Speaker then ("— " .. shot.Speaker .. " —") else ""
                subtitleLbl.TextTransparency = 1
                subtitleLbl.Text = shot.Subtitle
                TweenService:Create(subtitleLbl, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()

                local elapsed = 0
                local dur = math.max(0.5, shot.Duration)
                while elapsed < dur and not CinematicController._skipRequested do
                    local dt = RunService.RenderStepped:Wait()
                    elapsed += dt
                    local t = math.clamp(elapsed / dur, 0, 1)
                    local smooth = t * t * (3 - 2 * t)
                    local pos = shot.StartPos:Lerp(shot.EndPos, smooth)
                    local look = shot.StartLookAt:Lerp(shot.EndLookAt, smooth)
                    camera.CFrame = CFrame.lookAt(pos, look)
                    camera.FieldOfView = shot.StartFOV + (shot.EndFOV - shot.StartFOV) * smooth
                end
            end
        end)
        if not ok then
            warn("[Asteria CinematicController] Recovered safely:", err)
        end

        -- Guaranteed Camera & Controls Restoration
        activeDof.Enabled = false
        Lighting.ClockTime = savedClock
        camera.FieldOfView = savedFOV
        camera.CameraType = if savedCameraType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else savedCameraType
        if player.Character then
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                camera.CameraSubject = hum
            end
        end

        AudioController.SetCinematicTrackOverride(nil)
        PlayerMovementController.SetControlsEnabled(true)
        CinematicController.IsPlaying = false
        if CinematicController._onStateVisibilityChange then
            CinematicController._onStateVisibilityChange(true)
        end

        if CinematicController._remotes then
            local doneEv = CinematicController._remotes:FindFirstChild("CinematicCompleted") :: RemoteEvent?
            if doneEv then
                doneEv:FireServer(cinematicId)
            end
        end

        gui:Destroy()
    end)
end

function CinematicController.Init(remotesFolder: Folder)
    CinematicController._remotes = remotesFolder
    local playEv = remotesFolder:WaitForChild("PlayCinematic", 10) :: RemoteEvent?
    if playEv then
        playEv.OnClientEvent:Connect(function(cinematicId)
            if type(cinematicId) == "string" then
                CinematicController.PlayCinematic(cinematicId)
            end
        end)
    end
end

return CinematicController
