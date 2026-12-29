--[[
	ProgressionService.lua
	Moving between chapters, unlocking them, and enforcing the (gentle) order.

	Design intent: this is a gift, not a grind. A gate never punishes the
	player. If a chapter is not unlocked yet, the gate says which chapter comes
	first instead of silently refusing. Once a chapter has been entered and
	finished, the next one opens forever.
]]

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldRefs = require(ReplicatedStorage.Shared.WorldRefs)

local DataService = require(script.Parent.DataService)
local RigService = require(script.Parent.RigService)

local ProgressionService = {}

local HUB_ARRIVAL = "Arrive_Hub"

local function fade(player, direction)
	Net.ToClient(player, "Fade", { direction = direction, duration = 0.45 })
end

function ProgressionService.TeleportToMarker(player, markerName, faceMarker)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local targetCFrame = WorldRefs.CFrame(markerName)
	if not targetCFrame then
		warn("[ThreeYears] Missing arrival marker '" .. tostring(markerName) .. "'")
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.Movement.WalkSpeed
	end
	root.CFrame = targetCFrame + Vector3.new(0, 3.4, 0)
	if faceMarker then
		local lookCFrame = WorldRefs.CFrame(faceMarker)
		if lookCFrame then
			local flat = Vector3.new(lookCFrame.Position.X, root.Position.Y, lookCFrame.Position.Z)
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
	return true
end

-- Moves the player into a chapter with a soft fade, then tells the client to
-- play that chapter's opening cinematic.
function ProgressionService.EnterChapter(player, chapterNumber, options)
	options = options or {}
	local chapter = StoryData.GetChapterByNumber(chapterNumber)
	if not chapter then
		return false, "That chapter does not exist."
	end

	local unlocked = DataService.Unlocked(player)
	if chapterNumber > unlocked and not options.force then
		local blocker = StoryData.GetChapterByNumber(unlocked)
		local hint = blocker and ("Chapter " .. blocker.number .. " — " .. blocker.title .. " comes first in our story.")
			or "Finish the chapter before this one first."
		Net.ToClient(player, "Notice", {
			title = "Not yet",
			body = hint,
			accent = chapter.accent,
		})
		return false, hint
	end

	fade(player, "out")
	task.wait(0.5)
	local ok = ProgressionService.TeleportToMarker(player, chapter.arrival)
	task.wait(0.25)
	fade(player, "in")

	if not ok then
		return false, "Arrival point missing from the world."
	end

	DataService.MarkVisited(player, chapter)
	-- Animate the two characters for this chapter (blended clips, see StoryData.RigCues).
	RigService.PlayChapterCues(chapter.id)
	Net.ToClient(player, "ChapterEntered", {
		number = chapter.number,
		id = chapter.id,
		cinematic = chapter.cinematic,
	})
	if chapter.number >= DataService.Unlocked(player) and chapter.number < StoryData.TotalChapters then
		-- Opening a chapter makes the next gate a valid destination, so the
		-- player can never get stranded behind a locked gate.
		DataService.Unlock(player, chapter.number)
	end
	return true
end

-- Called by the client when a chapter's opening cinematic and intro have been
-- seen, or when the player returns to the hub from it.
function ProgressionService.CompleteChapter(player, chapterId)
	local chapter = StoryData.GetChapterById(chapterId)
	if not chapter then
		return false
	end
	local nextChapter = StoryData.GetChapterByNumber(chapter.number + 1)
	if nextChapter then
		local unlocked = DataService.Unlock(player, nextChapter.number)
		if unlocked then
			Net.ToClient(player, "Notice", {
				title = "Chapter unlocked",
				body = nextChapter.eyebrow .. " — " .. nextChapter.title,
				accent = nextChapter.accent,
			})
		end
	end
	return true
end

function ProgressionService.ReturnToHub(player)
	fade(player, "out")
	task.wait(0.5)
	ProgressionService.TeleportToMarker(player, HUB_ARRIVAL)
	task.wait(0.2)
	fade(player, "in")
	Net.ToClient(player, "ReturnedToHub", {})
	return true
end

-- Where the player should start: the hub, or the chapter they were last in.
function ProgressionService.PlaceOnArrival(player)
	local unlocked = DataService.Unlocked(player)
	local chapter = StoryData.GetChapterByNumber(unlocked)
	if chapter and unlocked > 1 then
		ProgressionService.TeleportToMarker(player, chapter.arrival)
		return
	end
	ProgressionService.TeleportToMarker(player, HUB_ARRIVAL)
end

function ProgressionService.ChapterSummary(player)
	local unlocked = DataService.Unlocked(player)
	local read, total = DataService.MemoryCount(player)
	return {
		unlocked = unlocked,
		memoriesRead = read,
		memoriesTotal = total,
		letterRead = DataService.LettersRead(player),
		sessionOnly = player:GetAttribute("TYSessionOnly") == true,
	}
end

Players.PlayerRemoving:Connect(function()
	-- nothing to clean up here; DataService owns the save on removal
end)

return ProgressionService
