--!strict
-- Proposal presentation. Audio assets must be uploaded by the experience owner;
-- when unavailable the same timed captions remain visible.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProposalData = require(Shared:WaitForChild("ProposalData"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local Movement = require(script.Parent:WaitForChild("PlayerMovementController"))
local Director = { IsPlaying = false }

function Director.Play(remotes: Folder, replay: boolean?)
    if Director.IsPlaying then return end
    Director.IsPlaying = true
    local remote = remotes:FindFirstChild("ProposalAction") :: RemoteFunction?
    local camera = Workspace.CurrentCamera
    local player = Players.LocalPlayer
    if not remote or not camera or not player.Character or not player.Character.PrimaryPart then Director.IsPlaying = false; return end
    local ok, accepted, message = pcall(function()
        return remote:InvokeServer(if replay then "ReplayProposal" else "BeginProposal", nil)
    end)
    if not ok or not accepted then
        local reason = tostring(message or (if ok then "The scene is unavailable." else "Could not start the scene."))
        warn("[Asteria proposal]", reason)
        pcall(function() StarterGui:SetCore("SendNotification", { Title = "The Promise Beyond the Stars", Text = reason, Duration = 5 }) end)
        Director.IsPlaying = false
        return
    end
    local savedType, savedSubject, savedFov, savedCFrame = camera.CameraType, camera.CameraSubject, camera.FieldOfView, camera.CFrame
    local gui = Instance.new("ScreenGui")
    gui.Name = "PromiseDirector"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = false
    gui.DisplayOrder = 400
    gui.Parent = player:WaitForChild("PlayerGui")
    local caption = Instance.new("TextLabel")
    caption.AnchorPoint = Vector2.new(0.5, 1)
    caption.Position = UDim2.fromScale(0.5, 0.84)
    caption.Size = UDim2.fromScale(0.84, 0.14)
    caption.BackgroundColor3 = Color3.fromRGB(12, 10, 29)
    caption.BackgroundTransparency = 0.25
    caption.TextColor3 = Color3.fromRGB(255, 224, 146)
    caption.TextWrapped = true
    caption.TextScaled = true
    caption.Font = Enum.Font.Garamond
    caption.Parent = gui
    Instance.new("UICorner", caption)
    local constraint = Instance.new("UITextSizeConstraint")
    constraint.MaxTextSize = 25
    constraint.MinTextSize = 12
    constraint.Parent = caption
    local sound = Instance.new("Sound")
    sound.Name = "ProposalVoice"
    sound.SoundGroup = SoundService:FindFirstChild("AsteriaVoiceGroup") :: SoundGroup?
    sound.Parent = gui
    local cancelled = false
    local cancelButton = Instance.new("TextButton")
    cancelButton.AnchorPoint = Vector2.new(1, 0)
    cancelButton.Position = UDim2.new(1, -16, 0, 16)
    cancelButton.Size = UDim2.fromOffset(120, 40)
    cancelButton.Text = "Leave scene"
    cancelButton.TextColor3 = Color3.fromRGB(255, 235, 187)
    cancelButton.BackgroundColor3 = Color3.fromRGB(80, 48, 125)
    cancelButton.Font = Enum.Font.Garamond
    cancelButton.TextSize = 16
    cancelButton.Parent = gui
    Instance.new("UICorner", cancelButton)
    cancelButton.Activated:Connect(function() cancelled = true end)
    local character = player.Character
    local deathConnection: RBXScriptConnection? = nil
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then deathConnection = humanoid.Died:Connect(function() cancelled = true end) end
    local characterConnection = player.CharacterAdded:Connect(function() cancelled = true end)
    local committed = false
    local function checkCancelled()
        if cancelled then error("Proposal interrupted") end
    end
    local function waitSafely(seconds: number)
        local untilTime = os.clock() + seconds
        while os.clock() < untilTime do checkCancelled(); task.wait(0.05) end
    end
    local function voice(lineId: string, clipId: string)
        local line = ProposalData.VoiceLines[lineId]
        local uri = AudioController.ResolveVoice(clipId)
        if uri then sound.SoundId = uri; sound:Play() end
        local started = os.clock()
        while os.clock() - started < line.Duration do
            checkCancelled()
            local t = os.clock() - started
            caption.Text = ""
            for _, cue in ipairs(line.Subtitles) do
                if t >= cue.Start and t < cue.End then caption.Text = cue.Text; break end
            end
            task.wait(0.05)
        end
        sound:Stop()
    end
    local success, err = xpcall(function()
        Movement.SetControlsEnabled(false)
        AudioController.SetCinematicTrackOverride("Proposal_Overture")
        camera.CameraType = Enum.CameraType.Scriptable
        local center = ProposalData.SanctuaryAnchor
        camera.CFrame = CFrame.lookAt(center + Vector3.new(28, 19, 34), center + Vector3.new(0, 4, 0))
        camera.FieldOfView = 55
        caption.Text = "THE PROMISE BEYOND THE STARS"
        waitSafely(2.5)
        local target = CFrame.lookAt(center + Vector3.new(8, 7, 12), center + Vector3.new(0, 3, 0))
        local tween = TweenService:Create(camera, TweenInfo.new(4, Enum.EasingStyle.Sine), { CFrame = target, FieldOfView = 43 })
        tween:Play(); waitSafely(4)
        voice("ProposalMonologue", "Voice_ProposalMonologue")
        -- A local 3D close-up keeps the keepsake visible even when custom meshes
        -- or audio have not been uploaded by the creator.
        local viewport = Instance.new("ViewportFrame")
        viewport.AnchorPoint = Vector2.new(.5, .5)
        viewport.Position = UDim2.fromScale(.5, .38)
        viewport.Size = UDim2.fromScale(.34, .38)
        viewport.BackgroundTransparency = 1
        viewport.Ambient = Color3.fromRGB(180, 160, 210)
        viewport.LightColor = Color3.fromRGB(255, 233, 186)
        viewport.Parent = gui
        local ringModel = Instance.new("WorldModel")
        ringModel.Parent = viewport
        for i = 1, 24 do
            local a = 2 * math.pi * (i - 1) / 24
            local segment = Instance.new("Part")
            segment.Size = Vector3.new(.18, .3, .3)
            segment.Material = Enum.Material.Metal
            segment.Color = Color3.fromRGB(245, 199, 88)
            segment.Anchored = true
            segment.CFrame = CFrame.new(math.cos(a), math.sin(a), 0) * CFrame.Angles(0, 0, a + math.pi / 2)
            segment.Parent = ringModel
        end
        local gem = Instance.new("Part")
        gem.Shape = Enum.PartType.Ball
        gem.Size = Vector3.new(.75, .75, .55)
        gem.Color = Color3.fromRGB(172, 103, 225)
        gem.Material = Enum.Material.Neon
        gem.Anchored = true
        gem.CFrame = CFrame.new(0, 1.18, 0)
        gem.Parent = ringModel
        local ringCamera = Instance.new("Camera")
        ringCamera.CFrame = CFrame.lookAt(Vector3.new(0, .3, 7), Vector3.new(0, .3, 0))
        ringCamera.FieldOfView = 38
        ringCamera.Parent = viewport
        viewport.CurrentCamera = ringCamera
        voice("ProposalQuestion", "Voice_WillYouMarryMe")
        caption.Text = "Will you marry me?"
        caption.Position = UDim2.fromScale(0.5, 0.72)
        local choice: string? = nil
        for i, opt in ipairs(ProposalData.Choices) do
            local button = Instance.new("TextButton")
            button.AnchorPoint = Vector2.new(0.5, 0.5)
            button.Position = UDim2.fromScale(0.5, 0.84 + (i - 1) * 0.08)
            button.Size = UDim2.fromScale(0.60, 0.065)
            button.BackgroundColor3 = Color3.fromRGB(80, 48, 125)
            button.TextColor3 = Color3.fromRGB(255, 235, 187)
            button.Text = opt.Label
            button.Font = Enum.Font.Garamond
            button.TextScaled = true
            button.Parent = gui
            Instance.new("UICorner", button)
            button.Activated:Connect(function() if not choice then choice = opt.Id end end)
        end
        repeat checkCancelled(); task.wait(0.1) until choice ~= nil
        for _, child in ipairs(gui:GetChildren()) do if child:IsA("TextButton") and child ~= cancelButton then child:Destroy() end end
        local acceptedChoice, reason = remote:InvokeServer(if choice == "YesAlways" then "ChooseYes" else "ChooseHoldMe", nil)
        if not acceptedChoice then error(tostring(reason)) end
        committed = true
        viewport:Destroy()
        caption.Position = UDim2.fromScale(0.5, 0.84)
        if choice == "YesAlways" then voice("ResponseYes", "Voice_ProposalResponse_Yes") else voice("ResponseHoldMe", "Voice_ProposalResponse_HoldMe") end
        caption.Text = ProposalData.EndingCards.ContinuationLine .. "\n" .. ProposalData.EndingCards.FinalDate
        waitSafely(4)
    end, debug.traceback)
    if not committed then
        pcall(function() remote:InvokeServer("CancelProposal", nil) end)
    end
    if not success and not cancelled then warn("[Asteria proposal]", err) end
    if deathConnection then deathConnection:Disconnect() end
    characterConnection:Disconnect()
    sound:Stop()
    gui:Destroy()
    camera.CameraType = savedType
    local currentHumanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    camera.CameraSubject = if currentHumanoid then currentHumanoid else savedSubject
    camera.FieldOfView = savedFov
    camera.CFrame = savedCFrame
    AudioController.SetCinematicTrackOverride(nil)
    Movement.SetControlsEnabled(true)
    Director.IsPlaying = false
end

return Director
