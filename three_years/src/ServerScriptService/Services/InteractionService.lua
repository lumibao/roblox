--[[
	InteractionService.lua
	The single server-side entry point for everything the player can touch.

	ProximityPrompts in the world carry three attributes written by the place
	generator:

		TYKind     "ChapterGate" | "Memory" | "Journal" | "FinalLetter"
		           | "NpcTalk" | "ReturnHub" | "MediaScreen" | "Calendar"
		TYTarget   memory id / media id / chapter id / marker name
		TYChapter  chapter number the prompt belongs to (gates + memories)

	The server validates, updates progress, then tells the client which screen
	to open. The client never decides that something is unlocked.

	Client -> server messages handled here:
		ClientReady      player finished loading, send bootstrap
		CompleteChapter  chapter cinematic/intro finished
		ReturnHub        player used the return prompt
		OpenLetter       letter podium used
		LetterClosed     player closed the letter, start the finale
		RequestJournal   refresh journal data
		Respawned        character respawned, re-place the player
]]

local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local MediaRegistry = require(ReplicatedStorage.Shared.MediaRegistry)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldRefs = require(ReplicatedStorage.Shared.WorldRefs)

local DataService = require(script.Parent.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RigService = require(script.Parent.RigService)

local InteractionService = {}

local function notice(player, title, body, accent)
	Net.ToClient(player, "Notice", { title = title, body = body, accent = accent })
end

local function chapterOfMemory(memoryId)
	local memory, chapter = StoryData.FindMemory(memoryId)
	return memory, chapter
end

-- ============================================================
-- PROMPT HANDLERS
-- ============================================================
local handlers = {}

handlers.ChapterGate = function(player, prompt)
	local chapterNumber = tonumber(prompt:GetAttribute("TYChapter"))
	if not chapterNumber then
		chapterNumber = tonumber(prompt:GetAttribute("TYTarget"))
	end
	if not chapterNumber then
		return
	end
	ProgressionService.EnterChapter(player, chapterNumber)
end

handlers.Memory = function(player, prompt)
	local memoryId = prompt:GetAttribute("TYTarget")
	local memory, chapter = chapterOfMemory(memoryId)
	if not memory or not chapter then
		warn("[ThreeYears] Prompt points at unknown memory: " .. tostring(memoryId))
		return
	end
	if DataService.Unlocked(player) < chapter.number then
		notice(player, "Not yet", "This memory belongs to " .. chapter.eyebrow .. ". Visit it first.", chapter.accent)
		return
	end
	local isNew = DataService.UnlockMemory(player, memory.id)
	Net.ToClient(player, "ShowMemory", {
		memoryId = memory.id,
		chapterNumber = chapter.number,
		isNew = isNew,
	})
end

handlers.Journal = function(player)
	Net.ToClient(player, "OpenJournal", ProgressionService.ChapterSummary(player))
end

handlers.ReturnHub = function(player)
	ProgressionService.ReturnToHub(player)
end

handlers.NpcTalk = function(player, prompt)
	local chapterId = prompt:GetAttribute("TYTarget")
	local chapter = StoryData.GetChapterById(chapterId)
	if not chapter then
		return
	end
	Net.ToClient(player, "ShowDialogue", {
		lines = chapter.outro,
		chapterNumber = chapter.number,
	})
end

handlers.MediaScreen = function(player, prompt)
	local mediaId = prompt:GetAttribute("TYTarget")
	if not MediaRegistry.IsConfigured(mediaId) then
		notice(player, "Not uploaded yet", "This frame is waiting for " .. (MediaRegistry.Caption(mediaId) ~= "" and MediaRegistry.Caption(mediaId) or "a photo") .. ".", Config.Palette.Gold)
		return
	end
	Net.ToClient(player, "ShowMedia", { mediaId = mediaId })
end

handlers.FinalLetter = function(player)
	if DataService.Unlocked(player) < StoryData.TotalChapters then
		notice(player, "Almost", "The letter is waiting at the end of the story.", Config.Palette.Rose)
		return
	end
	Net.ToClient(player, "OpenLetter", {})
end

handlers.Calendar = function(player, prompt)
	local chapterNumber = tonumber(prompt:GetAttribute("TYChapter")) or 3
	Net.ToClient(player, "OpenCalendar", { chapterNumber = chapterNumber })
end

-- ============================================================
-- WIRING
-- ============================================================
function InteractionService.Init()
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		local kind = prompt:GetAttribute("TYKind")
		if not kind then
			return
		end
		local handler = handlers[kind]
		if not handler then
			warn("[ThreeYears] No handler for prompt kind '" .. tostring(kind) .. "'")
			return
		end
		local ok, err = pcall(handler, player, prompt)
		if not ok then
			warn("[ThreeYears] Prompt handler error (" .. tostring(kind) .. "): " .. tostring(err))
		end
	end)

	Net.OnServer("ClientReady", function(player)
		ProgressionService.PlaceOnArrival(player)
		local summary = ProgressionService.ChapterSummary(player)
		Net.ToClient(player, "Bootstrap", {
			summary = summary,
			hubIntro = StoryData.Hub.intro,
			chapters = InteractionService.ChapterIndex(),
		})
		DataService.Save(player)
	end)

	Net.OnServer("CompleteChapter", function(player, payload)
		if payload and payload.id then
			ProgressionService.CompleteChapter(player, payload.id)
		end
	end)

	Net.OnServer("ReturnHub", function(player)
		ProgressionService.ReturnToHub(player)
	end)

	Net.OnServer("OpenLetter", function(player)
		handlers.FinalLetter(player)
	end)

	Net.OnServer("LetterClosed", function(player)
		DataService.MarkLetterRead(player)
		RigService.PlayCueList(StoryData.FinaleSequence.cues)
		Net.ToClient(player, "PlayFinaleCinematic", {})
	end)

	Net.OnServer("RequestJournal", function(player)
		Net.ToClient(player, "JournalData", ProgressionService.ChapterSummary(player))
	end)

	Net.OnServer("Respawned", function(player)
		task.wait(0.4)
		ProgressionService.PlaceOnArrival(player)
	end)

	Net.OnServer("PreviewClip", function(player, payload)
		if payload and payload.rig and payload.clip then
			RigService.PreviewClip(payload.rig, payload.clip)
		end
	end)

	Net.OnServer("Travel", function(player, payload)
		if payload and payload.chapterNumber then
			ProgressionService.EnterChapter(player, payload.chapterNumber)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.8)
			-- Respawning drops you back at the chapter you were last in.
			ProgressionService.PlaceOnArrival(player)
			Net.ToClient(player, "Fade", { direction = "in", duration = 0.4 })
		end)
	end)
end

-- Small, client-friendly index of the story (no spoilers, no prose).
function InteractionService.ChapterIndex()
	local index = {}
	for _, chapter in ipairs(StoryData.Chapters) do
		local memories = {}
		for _, memory in ipairs(StoryData.GetEnabledMemories(chapter)) do
			table.insert(memories, { id = memory.id, title = memory.title, date = memory.date })
		end
		table.insert(index, {
			number = chapter.number,
			id = chapter.id,
			title = chapter.title,
			date = chapter.date,
			eyebrow = chapter.eyebrow,
			blurb = chapter.blurb,
			memories = memories,
			gateId = chapter.gateId,
		})
	end
	return index
end

return InteractionService
