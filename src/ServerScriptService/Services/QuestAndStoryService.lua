--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Server-Authoritative Story, Side Quests, Puzzles, Collectibles, Achievements, & Anniversary Service
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local WorldData = require(Shared:WaitForChild("WorldData"))
local StoryData = require(Shared:WaitForChild("StoryData"))
local ItemData = require(Shared:WaitForChild("ItemData"))
local AchievementData = require(Shared:WaitForChild("AchievementData"))
local ProposalData = require(Shared:WaitForChild("ProposalData"))
local AnniversaryLetterContent = require(Config:WaitForChild("AnniversaryLetterContent"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local PlayerCharacterService = require(script.Parent:WaitForChild("PlayerCharacterService"))

local QuestAndStoryService = {}
QuestAndStoryService._puzzleInputs = {} :: { [number]: { [string]: { number } } }
QuestAndStoryService._puzzleToggles = {} :: { [number]: { [string]: { [number]: boolean } } }
QuestAndStoryService._remotes = nil :: Folder?
QuestAndStoryService._proposalSessions = {} :: { [number]: boolean }

function QuestAndStoryService.BindRemotes(remotesFolder: Folder)
    QuestAndStoryService._remotes = remotesFolder
end

function QuestAndStoryService.Notify(player: Player, title: string, message: string, category: string?)
    if not QuestAndStoryService._remotes then
        return
    end
    local ev = QuestAndStoryService._remotes:FindFirstChild("Notification") :: RemoteEvent?
    if ev then
        ev:FireClient(player, {
            Title = title,
            Message = message,
            Category = category or "Info",
            Timestamp = os.time(),
        })
    end
end

function QuestAndStoryService.PushState(player: Player)
    if not QuestAndStoryService._remotes then
        return
    end
    local profile = DataService.GetProfile(player)
    if not profile then
        return
    end
    local ev = QuestAndStoryService._remotes:FindFirstChild("StateDelta") :: RemoteEvent?
    if ev then
        ev:FireClient(player, profile)
    end
end

function QuestAndStoryService.TriggerCinematic(player: Player, cinematicId: string)
    local profile = DataService.GetProfile(player)
    if profile then
        profile.UnlockedCinematics[cinematicId] = true
        DataService.MarkDirty(player)
    end
    if QuestAndStoryService._remotes then
        local ev = QuestAndStoryService._remotes:FindFirstChild("PlayCinematic") :: RemoteEvent?
        if ev then
            ev:FireClient(player, cinematicId)
        end
    end
end

function QuestAndStoryService.UnlockAchievement(player: Player, achId: string)
    local profile = DataService.GetProfile(player)
    if not profile or profile.Achievements[achId] then
        return
    end

    for _, ach in ipairs(AchievementData) do
        if ach.Id == achId then
            profile.Achievements[achId] = os.time()
            profile.Stardust = (tonumber(profile.Stardust) or 0) + ach.Stardust
            DataService.MarkDirty(player)
            QuestAndStoryService.Notify(player, "✦ Achievement Unlocked!", ach.Title .. " (+" .. tostring(ach.Stardust) .. " Stardust)", "Achievement")
            break
        end
    end
end

function QuestAndStoryService.EvaluateAchievements(player: Player)
    local profile = DataService.GetProfile(player)
    if not profile then
        return
    end

    if profile.CompletedChapters[1] then QuestAndStoryService.UnlockAchievement(player, "Ach_FirstAwakening") end
    if profile.UnlockedRegions.Lunaria then QuestAndStoryService.UnlockAchievement(player, "Ach_CityOfLanterns") end
    if profile.SolvedPuzzles.MoonveilChimes then QuestAndStoryService.UnlockAchievement(player, "Ach_MoonveilHeart") end
    if profile.SolvedPuzzles.ArchiveSlidingWall then QuestAndStoryService.UnlockAchievement(player, "Ach_ArchiveSecret") end
    if profile.SolvedPuzzles.ObservatoryStarBeam then QuestAndStoryService.UnlockAchievement(player, "Ach_AboveTheClouds") end
    if profile.SolvedPuzzles.StarfallTideRunes and profile.SolvedPuzzles.EverafterAuroraBraziers then
        QuestAndStoryService.UnlockAchievement(player, "Ach_TwinHorizons")
    end
    if profile.EndlessModeUnlocked then QuestAndStoryService.UnlockAchievement(player, "Ach_WorldIBuiltForYou") end

    if profile.Anniversary.RoomUnlocked then QuestAndStoryService.UnlockAchievement(player, "Ach_Feb25_Room") end
    if profile.Anniversary.LetterRead then QuestAndStoryService.UnlockAchievement(player, "Ach_Feb25_Letter") end
    if profile.Anniversary.SecretCompartmentOpened then QuestAndStoryService.UnlockAchievement(player, "Ach_Feb25_Compartment") end

    local storyCount = 0
    for _ in pairs(profile.DiscoveredStories or {}) do storyCount += 1 end
    if storyCount >= 8 then QuestAndStoryService.UnlockAchievement(player, "Ach_RegionalStories") end

    local constellationCount = 0
    for _ in pairs(profile.Constellations or {}) do constellationCount += 1 end
    if constellationCount >= 8 then QuestAndStoryService.UnlockAchievement(player, "Ach_ConstellationAtlas") end

    local collectedCount = 0
    for _ in pairs(profile.CollectedWorldNodes) do collectedCount += 1 end
    if collectedCount >= 20 then QuestAndStoryService.UnlockAchievement(player, "Ach_Collector20") end
    if collectedCount >= 50 then QuestAndStoryService.UnlockAchievement(player, "Ach_Collector50") end

    local puzzleCount = 0
    for _, pid in ipairs({ "SundialConstellation", "MoonveilChimes", "ArchiveSlidingWall", "ObservatoryStarBeam", "StarfallTideRunes", "EverafterAuroraBraziers" }) do
        if profile.SolvedPuzzles[pid] then puzzleCount += 1 end
    end
    if puzzleCount >= 6 then QuestAndStoryService.UnlockAchievement(player, "Ach_PuzzleMaster") end

    local bookCount = 0
    for _ in pairs(profile.ReadLoreBooks) do bookCount += 1 end
    if bookCount >= 6 then QuestAndStoryService.UnlockAchievement(player, "Ach_Loremaster") end

    local totalFish = 0
    for itemId, stats in pairs(profile.CaughtFishSpecies) do
        totalFish += (tonumber(stats.Count) or 0)
        local def = ItemData[itemId]
        if def and def.Rarity == "Mythic" then
            QuestAndStoryService.UnlockAchievement(player, "Ach_MythicCatch")
        end
    end
    if totalFish >= 1 then QuestAndStoryService.UnlockAchievement(player, "Ach_FirstCatch") end
    if totalFish >= 12 then QuestAndStoryService.UnlockAchievement(player, "Ach_MasterAngler") end
    local waters = 0
    for _, count in pairs(profile.CaughtFishRegions or {}) do if type(count) == "number" and count > 0 then waters += 1 end end
    if waters >= 7 then QuestAndStoryService.UnlockAchievement(player, "Ach_SevenWaters") end

    local totalCooked = 0
    for recId, cnt in pairs(profile.CookedRecipeCounts) do
        totalCooked += (tonumber(cnt) or 0)
        if recId == "Recipe_AnniversaryCake" and cnt >= 1 then
            QuestAndStoryService.UnlockAchievement(player, "Ach_AnniversaryBaker")
        end
    end
    if totalCooked >= 1 then QuestAndStoryService.UnlockAchievement(player, "Ach_FirstDish") end
    if totalCooked >= 8 then QuestAndStoryService.UnlockAchievement(player, "Ach_MasterChef") end

    if (tonumber(profile.TotalHarvestedFlowers) or 0) >= 10 then
        QuestAndStoryService.UnlockAchievement(player, "Ach_MasterBotanist")
    end

    if #profile.PhotoAlbum >= 1 then QuestAndStoryService.UnlockAchievement(player, "Ach_FirstPhoto") end
    if #profile.PhotoAlbum >= 8 then QuestAndStoryService.UnlockAchievement(player, "Ach_GalleryCurator") end

    if (tonumber(profile.TotalBondMoments) or 0) >= 1 then QuestAndStoryService.UnlockAchievement(player, "Ach_HandInHand") end
    if (tonumber(profile.TotalBondMoments) or 0) >= 6 then QuestAndStoryService.UnlockAchievement(player, "Ach_Inseparable") end

    -- The Promise Beyond the Stars achievements
    local proposal = profile.Proposal
    if proposal and proposal.ProposalCompleted then
        QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseGarden")
        if proposal.ProposalChoice == "Yes" then
            QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseBeyondStars")
        end
        if proposal.RingKeepsakeUnlocked then
            QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseBeyondStars")
        end
    end
    if profile.UnlockedRegions.PromiseBeyondStars then
        QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseGarden")
    end

    -- Memory Echoes achievement
    if proposal and proposal.VisitedPostProposalMemories then
        local echoCount = 0
        for _ in pairs(proposal.VisitedPostProposalMemories) do echoCount += 1 end
        if echoCount >= 8 then QuestAndStoryService.UnlockAchievement(player, "Ach_MemoryEchoes") end
    end
end

function QuestAndStoryService.RecordProgress(player: Player, eventType: string, targetId: string, amount: number?)
    local profile = DataService.GetProfile(player)
    if not profile then
        return
    end
    local delta = amount or 1

    -- 1. Check Active Main Story Chapter Objectives
    local chNum = tonumber(profile.CurrentChapter) or 1
    local chapterDef = StoryData.MainChapters[chNum]
    if chapterDef then
        local allComplete = true
        for _, obj in ipairs(chapterDef.Objectives) do
            local cur = tonumber(profile.ChapterProgress[obj.Id]) or 0
            if cur < obj.RequiredCount then
                if obj.Type == eventType and (obj.TargetId == targetId or obj.TargetId == "Any") then
                    cur = math.min(obj.RequiredCount, cur + delta)
                    profile.ChapterProgress[obj.Id] = cur
                    DataService.MarkDirty(player)
                    if cur >= obj.RequiredCount then
                        QuestAndStoryService.Notify(player, "Objective Complete", obj.Description, "Quest")
                    end
                end
            end
            if cur < obj.RequiredCount then
                allComplete = false
            end
        end

        if allComplete and not profile.CompletedChapters[chNum] then
            QuestAndStoryService.CompleteChapter(player, chNum)
        end
    end

    -- 2. Check Side, Exploration, Collectible, Hidden & Endless Quests
    for _, sq in ipairs(StoryData.SideQuests) do
        if not profile.CompletedSideQuests[sq.Id] then
            if sq.Category ~= "Endless" or profile.EndlessModeUnlocked then
                local obj = sq.Objective
                if obj.Type == eventType and (obj.TargetId == targetId or obj.TargetId == "Any") then
                    local cur = math.min(obj.RequiredCount, (tonumber(profile.SideQuestProgress[sq.Id]) or 0) + delta)
                    profile.SideQuestProgress[sq.Id] = cur
                    DataService.MarkDirty(player)
                    if cur >= obj.RequiredCount then
                        profile.CompletedSideQuests[sq.Id] = true
                        profile.Stardust = (tonumber(profile.Stardust) or 0) + sq.RewardStardust
                        for _, reward in ipairs(sq.RewardItems) do
                            DataService.AddItem(player, reward.ItemId, reward.Count)
                        end
                        QuestAndStoryService.Notify(
                            player,
                            "✦ Quest Completed: " .. sq.Title,
                            "+" .. tostring(sq.RewardStardust) .. " Stardust",
                            "Quest"
                        )
                    end
                end
            end
        end
    end

    QuestAndStoryService.EvaluateAchievements(player)
    QuestAndStoryService.PushState(player)
end

function QuestAndStoryService.CompleteChapter(player: Player, chNum: number)
    local profile = DataService.GetProfile(player)
    local chapterDef = StoryData.MainChapters[chNum]
    if not profile or not chapterDef or profile.CompletedChapters[chNum] then
        return
    end

    profile.CompletedChapters[chNum] = true
    profile.Stardust = (tonumber(profile.Stardust) or 0) + chapterDef.Rewards.Stardust
    for _, item in ipairs(chapterDef.Rewards.Items) do
        DataService.AddItem(player, item.ItemId, item.Count)
    end
    for _, regId in ipairs(chapterDef.UnlocksRegions) do
        profile.UnlockedRegions[regId] = true
        if regId == "RoomOfUs" then
            profile.Anniversary.RoomUnlocked = true
        end
    end
    if chapterDef.Rewards.UnlocksMount then
        profile.MountUnlocked = true
        QuestAndStoryService.Notify(player, "✦ Mount Unlocked!", "Press [V] or tap Mount to summon your Astral Lumina Stag!", "Success")
    end
    if chapterDef.Rewards.UnlocksEndlessMode then
        profile.EndlessModeUnlocked = true
        profile.Anniversary.RoomUnlocked = true
        profile.UnlockedRegions.RoomOfUs = true
        QuestAndStoryService.Notify(player, "✦ Endless Exploration Unlocked!", "All horizons, post-game expeditions, and The Room of Us are yours forever!", "Achievement")
    end

    if chapterDef.OutroCinematicId then
        QuestAndStoryService.TriggerCinematic(player, chapterDef.OutroCinematicId)
    end

    local nextNum = chNum + 1
    if StoryData.MainChapters[nextNum] then
        profile.CurrentChapter = nextNum
        local nextCh = StoryData.MainChapters[nextNum]
        for _, regId in ipairs(nextCh.UnlocksRegions) do
            -- Pre-unlock next chapter's target travel region when appropriate
            if nextNum <= 3 or chNum >= 2 then
                profile.UnlockedRegions[regId] = true
                if regId == "RoomOfUs" then
                    profile.Anniversary.RoomUnlocked = true
                end
            end
        end
        QuestAndStoryService.Notify(
            player,
            "✦ Chapter " .. tostring(chNum) .. " Complete!",
            "Next: Chapter " .. tostring(nextNum) .. " — " .. nextCh.Title,
            "Quest"
        )
        if nextCh.IntroCinematicId then
            profile.UnlockedCinematics[nextCh.IntroCinematicId] = true
            task.delay(1.2, function()
                if player.Parent then
                    QuestAndStoryService.TriggerCinematic(player, nextCh.IntroCinematicId)
                end
            end)
        end
    else
        profile.CurrentChapter = 11 -- Post-game state
        QuestAndStoryService.Notify(
            player,
            "✦ ASTERIA: THE WORLD I BUILT FOR YOU ✦",
            "Thank you for completing the main story! Endless Exploration continues across all skies.",
            "Achievement"
        )
    end

    DataService.MarkDirty(player)
    DataService.SavePlayer(player)
end

-- Server-validated World Collectible Pickup (strictly prevents duplicate collection)
function QuestAndStoryService.CollectWorldNode(player: Player, nodeId: string): (boolean, string)
    local profile = DataService.GetProfile(player)
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local collectibles = world and world:FindFirstChild("Collectibles")
    local node = collectibles and collectibles:FindFirstChild(nodeId)
    local core = node and node:FindFirstChild("CollectibleCore")
    local itemId = node and node:GetAttribute("ItemId")
    local nodeDef = if core and core:IsA("BasePart") and type(itemId) == "string" and ItemData[itemId]
        then { Position = core.Position, Stardust = 25, ItemId = itemId, Label = itemId } else nil
    if not profile or not nodeDef then
        return false, "Invalid collectible."
    end
    if profile.CollectedWorldNodes[nodeId] then
        return false, "Already gathered."
    end

    -- Distance validation (streaming-tolerant generous server check)
    local char = player.Character
    if not char or not char.PrimaryPart or (char.PrimaryPart.Position - nodeDef.Position).Magnitude > 30 then
        return false, "Move closer to gather this starlight."
    end

    profile.CollectedWorldNodes[nodeId] = true
    profile.Stardust = (tonumber(profile.Stardust) or 0) + nodeDef.Stardust
    DataService.AddItem(player, nodeDef.ItemId, 1)
    QuestAndStoryService.RecordProgress(player, "CollectItem", nodeDef.ItemId, 1)
    return true, "Collected " .. (ItemData[nodeDef.ItemId] and ItemData[nodeDef.ItemId].Name or nodeDef.Label)
end

local function animateWorldPuzzleVisuals(puzzleId: string)
    local worldFolder = Workspace:FindFirstChild("AsteriaWorld")
    if not worldFolder then
        return
    end

    if puzzleId == "ArchiveSlidingWall" then
        local wall = worldFolder:FindFirstChild("SlidingChronicleBookcase", true)
        if wall and wall:IsA("BasePart") and not wall:GetAttribute("Opened") then
            wall:SetAttribute("Opened", true)
            TweenService:Create(
                wall,
                TweenInfo.new(2.6, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut),
                { CFrame = wall.CFrame * CFrame.new(14, 0, 0) }
            ):Play()
        end
    else
        local beacon = worldFolder:FindFirstChild("PuzzleBeacon_" .. puzzleId, true)
        if beacon and beacon:IsA("BasePart") then
            beacon.Color = Color3.fromRGB(251, 191, 36)
            beacon.Transparency = 0.05
        end
    end
end

-- World folder names are distinct from puzzle IDs; resolve only the relevant
-- small subtree rather than scanning the entire generated world per request.
local puzzleFolders = {
    SundialConstellation = "ForgottenGardenRuins", LunariaLanternSequence = "LunariaLanternSequence",
    MoonveilChimes = "MoonveilBlossomHarmony", ObservatoryStarBeam = "OceanAstrolabeAlignment",
    ArchiveSlidingWall = "ArchiveSlidingBookcase", StarfallTideRunes = "StarfallLighthousePrism",
    EverafterAuroraBraziers = "HighlandsIceBrazier",
}
local function isNearPuzzleNode(player: Player, puzzleId: string, nodeIndex: any): boolean
    if type(nodeIndex) ~= "number" or nodeIndex ~= nodeIndex or nodeIndex % 1 ~= 0 then return false end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local world = Workspace:FindFirstChild("AsteriaWorld")
    local puzzles = world and world:FindFirstChild("Puzzles")
    local group = puzzles and puzzles:FindFirstChild(puzzleFolders[puzzleId] or "")
    if not root or not root:IsA("BasePart") or not group then return false end
    for _, object in ipairs(group:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object:GetAttribute("AsteriaTargetId") == puzzleId
            and object:GetAttribute("AsteriaIndex") == nodeIndex then
            local part = object.Parent
            if part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= 24 then return true end
        end
    end
    return false
end

-- Server-Authoritative Environmental Puzzle Handler
function QuestAndStoryService.HandlePuzzleAction(
    player: Player,
    puzzleId: string,
    nodeIndexOrCode: any
): (boolean, string)
    local profile = DataService.GetProfile(player)
    local puz = WorldData.Puzzles[puzzleId]
    if not profile or not puz then
        return false, "Unknown puzzle."
    end

    if not profile.UnlockedRegions[puz.RegionId] then return false, "Unlock this region first." end
    if puzzleFolders[puzzleId] and not isNearPuzzleNode(player, puzzleId, nodeIndexOrCode) then
        return false, "Move closer to the puzzle node."
    end

    if profile.SolvedPuzzles[puzzleId] then
        animateWorldPuzzleVisuals(puzzleId)
        return true, puz.Name .. " already resonates with starlight!"
    end

    local uid = player.UserId
    if puz.Type == "Sequence" then
        local idx = math.floor(tonumber(nodeIndexOrCode) or 0)
        if idx < 1 or idx > 8 then
            return false, "Invalid rune pillar."
        end
        QuestAndStoryService._puzzleInputs[uid] = QuestAndStoryService._puzzleInputs[uid] or {}
        local seq = QuestAndStoryService._puzzleInputs[uid][puzzleId] or {}
        table.insert(seq, idx)

        local expected = puz.RequiredSequence
        for step = 1, #seq do
            if seq[step] ~= expected[step] then
                QuestAndStoryService._puzzleInputs[uid][puzzleId] = {}
                return false, "The harmonic chime fades—try the constellation order again!"
            end
        end

        if #seq < #expected then
            QuestAndStoryService._puzzleInputs[uid][puzzleId] = seq
            return true, string.format("Rune %d/%d resonates!", #seq, #expected)
        end
        QuestAndStoryService._puzzleInputs[uid][puzzleId] = {}
    elseif puz.Type == "ToggleAll" then
        local idx = math.floor(tonumber(nodeIndexOrCode) or 0)
        if idx < 1 or idx > puz.RequiredNodes then
            return false, "Invalid relay."
        end
        QuestAndStoryService._puzzleToggles[uid] = QuestAndStoryService._puzzleToggles[uid] or {}
        local toggles = QuestAndStoryService._puzzleToggles[uid][puzzleId] or {}
        toggles[idx] = true
        QuestAndStoryService._puzzleToggles[uid][puzzleId] = toggles

        local litCount = 0
        for i = 1, puz.RequiredNodes do
            if toggles[i] then litCount += 1 end
        end
        if litCount < puz.RequiredNodes then
            return true, string.format("Starlight Relay %d/%d aligned!", litCount, puz.RequiredNodes)
        end
    elseif puz.Type == "Code" then
        local cleaned = string.gsub(tostring(nodeIndexOrCode or ""), "%D", "")
        if cleaned ~= puz.RequiredCode then
            return false, "The constellation seal remains quiet. Hint: Our cherished date (MMDDYYYY)."
        end
        profile.Anniversary.RoomUnlocked = true
        profile.UnlockedRegions.RoomOfUs = true
    end

    profile.SolvedPuzzles[puzzleId] = true
    profile.Stardust = (tonumber(profile.Stardust) or 0) + puz.RewardStardust
    if puz.RewardItem then
        DataService.AddItem(player, puz.RewardItem, 1)
    end
    animateWorldPuzzleVisuals(puzzleId)

    QuestAndStoryService.Notify(player, "✦ Puzzle Solved!", puz.Name .. " (+" .. tostring(puz.RewardStardust) .. " Stardust)", "Success")
    QuestAndStoryService.RecordProgress(player, "SolvePuzzle", puzzleId, 1)
    return true, puz.Name .. " awakened!"
end

-- Server-Authoritative Fast Travel (strictly blocks locked locations!)
function QuestAndStoryService.TryFastTravel(player: Player, regionId: string): (boolean, string)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile still loading."
    end

    if regionId == "StarlightCottage" then
        if player.Character then
            player.Character:PivotTo(WorldData.StarlightCottageCFrame + Vector3.new(0, 2.5, 0))
        end
        profile.LastRegion = "ForgottenGarden"
        DataService.MarkDirty(player)
        QuestAndStoryService.RecordProgress(player, "VisitLandmark", "StarlightCottage", 1)
        return true, "Arrived at Starlight Cottage."
    end

    local region = WorldData.Regions[regionId]
    if not region then
        return false, "Unknown destination."
    end

    local isUnlocked = profile.UnlockedRegions[regionId] == true
        or (regionId == "RoomOfUs" and profile.Anniversary.RoomUnlocked == true)
    if not isUnlocked then
        return false, region.Name .. " has not been unlocked yet! Progress the story to awaken its beacon."
    end

    PlayerCharacterService.TeleportToRegion(player.Character, regionId, true)
    profile.LastRegion = regionId
    DataService.MarkDirty(player)

    QuestAndStoryService.RecordProgress(player, "VisitRegion", regionId, 1)
    return true, "Traveled to " .. region.Name
end

-- Personal Anniversary Room & Letter Actions (February 25, 2024)
function QuestAndStoryService.HandleAnniversaryAction(player: Player, action: string, codeInput: any): (boolean, string, any)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable.", nil
    end

    if action == "UnlockWithDate" then
        local digits = string.gsub(tostring(codeInput or ""), "%D", "")
        if digits == AnniversaryLetterContent.CipherCode or digits == "20240225" then
            profile.Anniversary.RoomUnlocked = true
            profile.UnlockedRegions.RoomOfUs = true
            DataService.AddItem(player, "KeyToTheRoomOfUs", 1)
            DataService.MarkDirty(player)
            QuestAndStoryService.EvaluateAchievements(player)
            QuestAndStoryService.PushState(player)
            return true, "The constellation seal of February 25, 2024 shines open! You may now enter The Room of Us.", nil
        end
        return false, "Enter our anniversary date (02 / 25 / 2024).", nil
    elseif action == "EnterRoom" then
        if not profile.Anniversary.RoomUnlocked and not profile.UnlockedRegions.RoomOfUs then
            return false, "Unlock The Room of Us via Chapter X or the February 25, 2024 cipher seal!", nil
        end
        PlayerCharacterService.TeleportToRegion(player.Character, "RoomOfUs", true)
        profile.LastRegion = "RoomOfUs"
        DataService.MarkDirty(player)
        QuestAndStoryService.RecordProgress(player, "VisitRegion", "RoomOfUs", 1)
        return true, "Welcome to The Room of Us.", nil
    elseif action == "ReadLetter" then
        if not profile.Anniversary.RoomUnlocked then return false, "Unlock the Room of Us first.", nil end
        profile.Anniversary.LetterRead = true
        DataService.MarkDirty(player)
        QuestAndStoryService.RecordProgress(player, "ReadAnniversaryLetter", "AnniversaryLetter", 1)
        return true, "Opened Anniversary Letter.", AnniversaryLetterContent
    elseif action == "OpenSecretCompartment" then
        local digits = string.gsub(tostring(codeInput or ""), "%D", "")
        if not profile.Anniversary.SecretCompartmentOpened then
            if digits ~= "" and digits ~= AnniversaryLetterContent.CipherCode and digits ~= "20240225" and not profile.Inventory.KeyToTheRoomOfUs then
                return false, "The hidden latch beneath the desk bears eight star-carved digits (02 · 25 · 2024).", nil
            end
            profile.Anniversary.SecretCompartmentOpened = true
            profile.Stardust = (tonumber(profile.Stardust) or 0) + 500
            DataService.AddItem(player, "EternalTulipRing", 1)
            DataService.MarkDirty(player)
            QuestAndStoryService.EvaluateAchievements(player)
            QuestAndStoryService.PushState(player)
            return true, "The hidden desk drawer clicks open—revealing the Eternal Purple Tulip Keepsake (02 · 25 · 2024)!", nil
        end
        return true, "The Eternal Purple Tulip Keepsake rests safely in your collection.", nil
    end

    return false, "Unknown anniversary action.", nil
end

-- =========================================================================
-- THE PROMISE BEYOND THE STARS — Proposal, Memory Echoes & Ring Showcase
-- =========================================================================

--- Server-authoritative proposal action handler.
--- Actions: "BeginProposal" | "ChooseYes" | "ChooseHoldMe" | "ReplayProposal" | "VisitMemoryEcho"
function QuestAndStoryService.HandleProposalAction(player: Player, action: string, arg: any): (boolean, string, any)
    local profile = DataService.GetProfile(player)
    if not profile then
        return false, "Profile unavailable.", nil
    end
    local proposal = profile.Proposal
    if not proposal then
        proposal = { ProposalCompleted = false, ProposalChoice = nil, RingKeepsakeUnlocked = false, VisitedPostProposalMemories = {}, ProposalReplayCount = 0 }
        profile.Proposal = proposal
    end

    if action == "BeginProposal" then
        if not profile.Anniversary.LetterRead then
            return false, "Read the anniversary letter first.", nil
        end
        QuestAndStoryService._proposalSessions[player.UserId] = true
        local sanctuaryCF = CFrame.new(ProposalData.SanctuaryAnchor)
        if player.Character and player.Character.PrimaryPart then
            player.Character:PivotTo(sanctuaryCF + Vector3.new(0, 2.5, 0))
        end
        profile.UnlockedRegions.PromiseBeyondStars = true
        profile.LastRegion = "PromiseBeyondStars"
        DataService.MarkDirty(player)
        return true, "The Promise Garden awaits...", nil

    elseif action == "CancelProposal" then
        if not QuestAndStoryService._proposalSessions[player.UserId] then return false, "No active proposal.", nil end
        QuestAndStoryService._proposalSessions[player.UserId] = nil
        return true, "You can return to this moment whenever you are ready.", nil

    elseif action == "ChooseYes" or action == "ChooseHoldMe" then
        if not QuestAndStoryService._proposalSessions[player.UserId] then
            return false, "Begin the proposal first.", nil
        end
        QuestAndStoryService._proposalSessions[player.UserId] = nil
        local choice = if action == "ChooseYes" then "Yes" else "HoldMe"
        local firstCompletion = not proposal.ProposalCompleted
        proposal.ProposalCompleted = true
        if firstCompletion then proposal.ProposalChoice = choice end
        proposal.RingKeepsakeUnlocked = true
        if firstCompletion then DataService.AddItem(player, "PromiseBeyondStarsRing", 1) end
        DataService.MarkDirty(player)
        QuestAndStoryService.RecordProgress(player, "ExperienceProposal", "PromiseBeyondStars", 1)
        QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseGarden")
        QuestAndStoryService.UnlockAchievement(player, "Ach_PromiseBeyondStars")
        QuestAndStoryService.PushState(player)
        return true, "The Promise Beyond the Stars is sealed forever.", nil

    elseif action == "ReplayProposal" then
        if not proposal.ProposalCompleted then
            return false, "Complete the proposal first to replay it.", nil
        end
        proposal.ProposalReplayCount = (tonumber(proposal.ProposalReplayCount) or 0) + 1
        DataService.MarkDirty(player)
        QuestAndStoryService._proposalSessions[player.UserId] = true
        local sanctuaryCF = CFrame.new(ProposalData.SanctuaryAnchor)
        if player.Character and player.Character.PrimaryPart then
            player.Character:PivotTo(sanctuaryCF + Vector3.new(0, 2.5, 0))
        end
        return true, "Reliving the moment...", nil

    elseif action == "VisitMemoryEcho" and type(arg) == "string" then
        if not proposal.ProposalCompleted then
            return false, "Memory Echoes awaken only after the promise is made.", nil
        end
        local echo = nil
        for _, candidate in ipairs(ProposalData.PostProposalMemories) do
            if candidate.Id == arg then echo = candidate; break end
        end
        if not echo then
            return false, "Unknown memory echo.", nil
        end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not root:IsA("BasePart") or (root.Position - echo.Position).Magnitude > 75 then
            return false, "Move closer to this memory.", nil
        end
        proposal.VisitedPostProposalMemories = proposal.VisitedPostProposalMemories or {}
        local firstVisit = not proposal.VisitedPostProposalMemories[arg]
        proposal.VisitedPostProposalMemories[arg] = true
        if firstVisit then
            profile.Stardust = (tonumber(profile.Stardust) or 0) + 100
        end
        DataService.MarkDirty(player)
        QuestAndStoryService.EvaluateAchievements(player)
        QuestAndStoryService.PushState(player)
        return true, echo.Title .. " — " .. echo.HatsukiLine, echo

    elseif action == "UnlockRingShowcase" then
        if not proposal.ProposalCompleted then
            return false, "The ring showcase awakens after the proposal.", nil
        end
        proposal.RingKeepsakeUnlocked = true
        DataService.MarkDirty(player)
        QuestAndStoryService.PushState(player)
        return true, "The Promise Beyond Stars Ring now rests in its display case in The Room of Us.", nil
    end

    return false, "Unknown proposal action.", nil
end

--- Applies the ring display case visibility in The Room of Us.
function QuestAndStoryService.ApplyRingShowcase(player: Player)
    local profile = DataService.GetProfile(player)
    if not profile or not profile.Proposal or not profile.Proposal.RingKeepsakeUnlocked then
        return
    end
    local world = Workspace:FindFirstChild("AsteriaWorld")
    if not world then
        return
    end
    local room = world:FindFirstChild("RoomOfUs", true)
    if not room then
        return
    end
    local displayCase = room:FindFirstChild("RingDisplayCase", true)
    if displayCase then
        for _, desc in ipairs(displayCase:GetDescendants()) do
            if desc:IsA("BasePart") then
                desc.Transparency = 0
                desc.CanCollide = true
            elseif desc:IsA("PointLight") then
                desc.Enabled = true
            elseif desc:IsA("ParticleEmitter") then
                desc.Enabled = true
            end
        end
    end
end

return QuestAndStoryService
