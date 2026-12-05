--!strict
-- Client-only markers and keepsake visibility, driven by the player's saved profile.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ProposalData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProposalData"))

local Controller = {}

function Controller.Init(remotes: Folder, initialProfile: any, showToast: (string) -> ())
    local profile = initialProfile
    local folder = Instance.new("Folder")
    folder.Name = "AsteriaPersonalMemories"
    folder.Parent = Workspace
    local remote = remotes:WaitForChild("ProposalAction") :: RemoteFunction
    local markers = {}
    for _, echo in ipairs(ProposalData.PostProposalMemories) do
        local part = Instance.new("Part")
        part.Name = echo.Id
        part.Size = Vector3.new(1.5, 1.5, 1.5)
        part.Shape = Enum.PartType.Ball
        part.Material = Enum.Material.Neon
        part.Color = Color3.fromRGB(196, 145, 255)
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.Position = echo.Position + Vector3.new(0, 3, 0)
        part.Transparency = 1
        part.Parent = folder
        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = "Remember together"
        prompt.ObjectText = echo.Title
        prompt.MaxActivationDistance = 12
        prompt.RequiresLineOfSight = false
        prompt.Enabled = false
        prompt.Parent = part
        prompt.Triggered:Connect(function(player)
            if player ~= Players.LocalPlayer then return end
            prompt.Enabled = false
            local ok, accepted, message = pcall(function()
                return remote:InvokeServer("VisitMemoryEcho", echo.Id)
            end)
            if ok and type(message) == "string" then showToast(message)
            elseif not ok then showToast("This memory could not be opened. Please try again.") end
            if part.Parent then prompt.Enabled = profile and profile.Proposal and profile.Proposal.ProposalCompleted == true end
        end)
        table.insert(markers, { Part = part, Prompt = prompt, Id = echo.Id })
    end
    local function refresh()
        local proposal = profile and profile.Proposal
        local unlocked = proposal and proposal.ProposalCompleted == true
        for _, marker in ipairs(markers) do
            marker.Part.Transparency = if unlocked then 0.15 else 1
            marker.Prompt.Enabled = unlocked == true
            marker.Part.Color = if unlocked and proposal.VisitedPostProposalMemories and proposal.VisitedPostProposalMemories[marker.Id]
                then Color3.fromRGB(255, 217, 130) else Color3.fromRGB(196, 145, 255)
        end
    end
    local event = remotes:WaitForChild("StateDelta") :: RemoteEvent
    event.OnClientEvent:Connect(function(newProfile)
        if type(newProfile) == "table" then profile = newProfile; refresh() end
    end)
    refresh()
    -- The case can stream in later. LocalTransparencyModifier prevents one player's
    -- keepsake state from changing another player's view of the shared world.
    task.spawn(function()
        while folder.Parent do
            local world = Workspace:FindFirstChild("AsteriaWorld")
            local case = world and world:FindFirstChild("RingDisplayCase", true)
            local ring = case and case:FindFirstChild("AmethystKeepsake", true)
            if ring and ring:IsA("BasePart") then
                ring.LocalTransparencyModifier = if profile and profile.Proposal and profile.Proposal.RingKeepsakeUnlocked then 0 else 1
            end
            task.wait(1)
        end
    end)
end

return Controller
