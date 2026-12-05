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

    -- Automatic Region & Landmark Discovery Tracker as Player Explores the Open World
    task.spawn(function()
        local lastRegion = ""
        local visitedLandmarks: { [string]: boolean } = {}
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
