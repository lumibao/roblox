--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Streaming-Compatible World ProximityPrompt & Region Discovery Controller
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldData = require(Shared:WaitForChild("WorldData"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local LandmarkEffectsController = require(script.Parent:WaitForChild("LandmarkEffectsController"))

local InteractionAndPuzzleController = {}

export type PromptCallbacks = {
    OpenDialogue: (npcId: string) -> (),
    OpenGardenPanel: (plotIdx: number) -> (),
    OpenFishingMinigame: (spotRegionId: string) -> (),
    OpenStargazing: (siteId: string) -> (),
    OpenCookingPanel: () -> (),
    OpenHomePanel: () -> (),
    OpenAppearanceStudio: () -> (),
    OpenLoreBookModal: (title: string, body: string) -> (),
    OpenCipherModal: (mode: string) -> (),
    OpenAnniversaryLetter: (letterData: any) -> (),
    ShowToast: (msg: string) -> (),
}

function InteractionAndPuzzleController.Init(remotesFolder: Folder, callbacks: PromptCallbacks)
    local rfInteract = remotesFolder:WaitForChild("InteractAction", 10) :: RemoteFunction?
    local rfProposal = remotesFolder:WaitForChild("ProposalAction", 10) :: RemoteFunction?
    local rfExpedition = remotesFolder:WaitForChild("ExpeditionAction", 10) :: RemoteFunction?
    local rfDiscovery = remotesFolder:WaitForChild("DiscoveryAction", 10) :: RemoteFunction?
    local rfPuzzle = remotesFolder:WaitForChild("PuzzleAction", 10) :: RemoteFunction?
    local rfAnniversary = remotesFolder:WaitForChild("AnniversaryAction", 10) :: RemoteFunction?
    local reHatsuki = remotesFolder:WaitForChild("HatsukiCommand", 10) :: RemoteEvent?

    ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, triggeringPlayer: Player)
        if triggeringPlayer ~= Players.LocalPlayer then
            return
        end

        AudioController.PlayUIConfirm()
        local kind = tostring(prompt:GetAttribute("AsteriaPromptKind") or "")
        local targetId = tostring(prompt:GetAttribute("AsteriaTargetId") or "")
        local indexAttr = prompt:GetAttribute("AsteriaIndex")

        if kind == "NPC" then
            callbacks.OpenDialogue(targetId)

        elseif kind == "Collectible" then
            if rfInteract then
                local ok, msg = rfInteract:InvokeServer("CollectNode", targetId)
                if ok then
                    AudioController.PlayChimeChord({ 0, 4, 7, 12 })
                    local part = prompt.Parent
                    if part and part:IsA("BasePart") then
                        part.Transparency = 1
                        prompt.Enabled = false
                    end
                end
                if type(msg) == "string" then callbacks.ShowToast(msg) end
            end

        elseif kind == "RingKeepsake" then
            if rfProposal then
                local success, ok, message = pcall(function() return rfProposal:InvokeServer("UnlockRingShowcase", nil) end)
                if success and ok then
                    callbacks.OpenLoreBookModal("The Promise Beyond the Stars", "A golden keepsake set with amethyst rests here in remembrance of the promise shared beneath the cherry blossoms. Return to the Chronicle Journal whenever you wish to revisit that moment.")
                elseif success and type(message) == "string" then callbacks.ShowToast(message)
                else callbacks.ShowToast("The keepsake could not be opened.") end
            end

        elseif kind == "Stargazing" then
            callbacks.OpenStargazing(targetId)

        elseif kind == "Expedition" then
            if rfExpedition then
                local success, ok, result = pcall(function() return rfExpedition:InvokeServer(targetId, indexAttr) end)
                if success and ok and type(result) == "table" then
                    local suffix = if result.Reward > 0 then "\n\n✦ Trail complete · " .. tostring(result.Reward) .. " Stardust"
                        elseif result.NextTitle then "\n\nNext stop: " .. result.NextTitle else "\n\nTrail complete."
                    callbacks.OpenLoreBookModal(result.Title, result.Body .. suffix)
                    AudioController.PlayChimeChord({ 0, 4, 7, 12 })
                elseif success and type(result) == "string" then callbacks.ShowToast(result)
                else callbacks.ShowToast("The trail marker could not be opened. Please try again.") end
            end

        elseif kind == "Discovery" then
            if rfDiscovery then
                local success, ok, result = pcall(function() return rfDiscovery:InvokeServer(targetId) end)
                if success and ok and type(result) == "table" then
                    callbacks.OpenLoreBookModal(result.Title, result.Body .. (if result.FirstVisit then "\n\n✦ " .. tostring(result.Reward) .. " Stardust · Added to your discovery journal" else ""))
                    AudioController.PlayChimeChord({ 0, 4, 7, 12 })
                elseif success and type(result) == "string" then callbacks.ShowToast(result)
                else callbacks.ShowToast("Could not open this discovery. Please try again.") end
            end

        elseif kind == "PuzzleNode" then
            if rfPuzzle then
                local ok, msg = rfPuzzle:InvokeServer(targetId, indexAttr)
                if ok then
                    AudioController.PlayChimeChord({ 2, 7, 11 })
                end
                if type(msg) == "string" then callbacks.ShowToast(msg) end
            end

        elseif kind == "CipherPedestal" then
            callbacks.OpenCipherModal("ArchiveCipher")

        elseif kind == "LoreBook" then
            if rfInteract then
                local ok, bookOrMsg = rfInteract:InvokeServer("ReadBook", targetId)
                if ok and type(bookOrMsg) == "table" then
                    callbacks.OpenLoreBookModal(bookOrMsg.Title, bookOrMsg.Body)
                elseif type(bookOrMsg) == "string" then
                    callbacks.ShowToast(bookOrMsg)
                end
            end

        elseif kind == "GardenPlot" then
            callbacks.OpenGardenPanel(tonumber(indexAttr) or 1)

        elseif kind == "FishingSpot" then
            callbacks.OpenFishingMinigame(if targetId ~= "" then targetId else "ForgottenGarden")

        elseif kind == "CookingHearth" then
            callbacks.OpenCookingPanel()

        elseif kind == "HomeTerminal" then
            callbacks.OpenHomePanel()

        elseif kind == "TailorMirror" then
            callbacks.OpenAppearanceStudio()

        elseif kind == "WishingFountain" then
            if rfInteract then
                local _, msg = rfInteract:InvokeServer("WishingFountain", "StarlightPlaza")
                AudioController.PlayChimeChord({ 0, 7, 14 })
                if type(msg) == "string" then callbacks.ShowToast(msg) end
            end

        elseif kind == "BondSpot" then
            if reHatsuki and targetId ~= "" then
                reHatsuki:FireServer("BondInteraction", targetId)
            end

        elseif kind == "RoomOfUsPortal" then
            if rfAnniversary then
                local ok, msg = rfAnniversary:InvokeServer("EnterRoom", "")
                if not ok then
                    callbacks.OpenCipherModal("UnlockRoom")
                end
                if type(msg) == "string" then callbacks.ShowToast(msg) end
            end

        elseif kind == "AnniversaryLetter" then
            if rfAnniversary then
                local ok, _msg, letterData = rfAnniversary:InvokeServer("ReadLetter", "")
                if ok and letterData then
                    callbacks.OpenAnniversaryLetter(letterData)
                end
            end

        elseif kind == "SecretDeskLatch" then
            if rfAnniversary then
                local ok, msg = rfAnniversary:InvokeServer("OpenSecretCompartment", "")
                if not ok then
                    callbacks.OpenCipherModal("DeskLatch")
                else
                    AudioController.PlayChimeChord({ 0, 4, 7, 12, 16 })
                    if type(msg) == "string" then callbacks.ShowToast(msg) end
                end
            end

        elseif kind == "AnniversaryCalendar" then
            callbacks.ShowToast("✦ Calendar of Us: February 25, 2024 — Circled in Stardust Gold ✦")
        end
    end)

    -- Re-check location when the active chapter changes: objectives may be
    -- introduced while the player is already standing at their destination.
    local lastRegion = ""
    local visitedLandmarks: { [string]: boolean } = {}
    local lastChapter: number? = nil
    local stateEvent = remotesFolder:FindFirstChild("StateDelta")
    if stateEvent and stateEvent:IsA("RemoteEvent") then
        stateEvent.OnClientEvent:Connect(function(profile)
            if type(profile) == "table" and type(profile.CurrentChapter) == "number" and profile.CurrentChapter ~= lastChapter then
                lastChapter = profile.CurrentChapter
                lastRegion = ""
                table.clear(visitedLandmarks)
            end
        end)
    end
    -- Automatic Region & Landmark Discovery Tracker as Player Explores the Open World
    task.spawn(function()
        while true do
            local player = Players.LocalPlayer
            local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp and rfInteract then
                local pos = hrp.Position
                local regId = WorldData.GetRegionAtPosition(pos)
                if regId ~= lastRegion then
                    lastRegion = regId
                    pcall(function()
                        rfInteract:InvokeServer("VisitRegion", regId)
                    end)
                end

                local reg = WorldData.Regions[regId]
                if reg then
                    for _, lm in ipairs(reg.Landmarks) do
                        if not visitedLandmarks[lm.Id] and (pos - lm.Position).Magnitude < 68 then
                            visitedLandmarks[lm.Id] = true
                            LandmarkEffectsController.React(lm)
                            pcall(function()
                                rfInteract:InvokeServer("VisitLandmark", lm.Id)
                            end)
                        end
                    end
                end
            end
            task.wait(1.2)
        end
    end)
end

return InteractionAndPuzzleController
