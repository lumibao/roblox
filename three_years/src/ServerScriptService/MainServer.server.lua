--[[
	MainServer.server.lua
	Boot order for THREE YEARS, A THOUSAND MEMORIES.

	1. Transport
	2. Data      (save / load)
	3. Rigs      (character animation on the server, replicated)
	4. Interaction (prompts + client messages, owns ProgressionService)

	Optional developer commands (chat) are registered last and are only
	available to the place owner or when Config.DevCommands is true.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local MediaRegistry = require(ReplicatedStorage.Shared.MediaRegistry)
local WorldRefs = require(ReplicatedStorage.Shared.WorldRefs)

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services.DataService)
local RigService = require(Services.RigService)
local ProgressionService = require(Services.ProgressionService)
local InteractionService = require(Services.InteractionService)

-- ============================================================
-- 0. WORLD / PLAYER BASELINE
-- ============================================================
Workspace.Gravity = 196.2
Workspace.StreamingEnabled = false -- the whole world is ~watertight and small; stable refs beat streaming here

local function configureCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.WalkSpeed = Config.Movement.WalkSpeed
	humanoid.JumpPower = Config.Movement.JumpPower
	humanoid.UseJumpPower = true
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- we use our own nameplates
	humanoid.BreakJointsOnDeath = false
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(configureCharacter)
	if player.Character then
		configureCharacter(player.Character)
	end
end)

-- ============================================================
-- 1-4. SERVICES
-- ============================================================
Net.Init()
DataService.Init()
RigService.Init()
InteractionService.Init()

-- ============================================================
-- STARTUP SELF-CHECK
-- Prints exactly what is still missing so nobody has to guess.
-- ============================================================
local function startupReport()
	local missingMarkers = {}
	for _, chapter in ipairs(StoryData.Chapters) do
		if not WorldRefs.Find(chapter.arrival) then
			table.insert(missingMarkers, chapter.arrival)
		end
		for _, shot in ipairs(StoryData.Cinematics[chapter.cinematic] or {}) do
			for _, key in ipairs({ "fromPart", "toPart", "lookPart", "lookToPart" }) do
				local name = shot[key]
				if name and not WorldRefs.Find(name) then
					table.insert(missingMarkers, name)
				end
			end
		end
	end
	for _, chapter in ipairs(StoryData.Chapters) do
		for _, memory in ipairs(StoryData.GetEnabledMemories(chapter)) do
			if memory.prompt and not WorldRefs.Find(memory.prompt) then
				table.insert(missingMarkers, memory.prompt)
			end
		end
	end

	local missingMedia, totalMedia = MediaRegistry.MissingCount()
	print("================================================================")
	print(" " .. Config.Title)
	print(" " .. Config.Subtitle)
	print("================================================================")
	print(string.format(" Chapters: %d | Rig cues: %d | Scripts loaded", StoryData.TotalChapters, #(StoryData.RigCues.ch8 or {})))
	print(string.format(" Media assets configured: %d/%d (see docs/ASSET_CHECKLIST.md)", totalMedia - missingMedia, totalMedia))
	if #missingMarkers > 0 then
		warn(string.format(" %d world markers referenced by StoryData are missing from the place file:", #missingMarkers))
		for index = 1, math.min(#missingMarkers, 12) do
			warn("   - " .. missingMarkers[index])
		end
	else
		print(" All world markers referenced by StoryData are present.")
	end
	print("================================================================")
end

task.defer(startupReport)

-- ============================================================
-- DEVELOPER COMMANDS (chat)
-- Owner-only unless Config.DevCommands is explicitly true.
-- ============================================================
local function canUseDevCommands(player)
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId then
		return true
	end
	return Config.DevCommands == true
end

local function handleCommand(player, message)
	local command = string.lower(string.gsub(message, "^%s+", ""))
	if command == "/ty unlockall" then
		for chapterNumber = 1, StoryData.TotalChapters do
			DataService.Unlock(player, chapterNumber)
		end
		Net.ToClient(player, "Notice", { title = "Dev", body = "All chapters unlocked.", accent = Config.Palette.Gold })
	elseif command == "/ty reset" then
		DataService.Reset(player)
		Net.ToClient(player, "Notice", { title = "Dev", body = "Progress reset.", accent = Config.Palette.Rose })
	elseif command == "/ty media" then
		local missing, total = MediaRegistry.MissingCount()
		Net.ToClient(player, "Notice", {
			title = "Media",
			body = string.format("%d of %d media slots are still empty.", missing, total),
			accent = Config.Palette.Lavender,
		})
	elseif command == "/ty hub" then
		ProgressionService.ReturnToHub(player)
	elseif string.find(command, "^/ty%s+clip%s+") then
		local rigName, clipName = string.match(message, "^%s*/ty%s+clip%s+([%w_]+)%s+([%w_]+)")
		if rigName and clipName then
			RigService.PreviewClip(rigName, clipName)
		end
	elseif command == "/ty rigs" then
		Net.ToClient(player, "Notice", {
			title = "Rigs in the world",
			body = table.concat(RigService.RigNames(), ", "),
			accent = Config.Palette.Mist,
		})
	elseif command == "/ty help" then
		Net.ToClient(player, "Notice", {
			title = "Developer commands",
			body = "/ty unlockall · /ty reset · /ty media · /ty hub · /ty rigs · /ty clip <rig> <clip>",
			accent = Config.Palette.Gold,
		})
	end
end

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(message)
		if string.sub(message, 1, 4) == "/ty " or message == "/ty" then
			if canUseDevCommands(player) then
				handleCommand(player, message)
			else
				Net.ToClient(player, "Notice", { title = "Dev", body = "Developer commands are owner-only.", accent = Config.Palette.Mist })
			end
		end
	end)
end)

if RunService:IsStudio() then
	print("[ThreeYears] Studio session — remember to enable API access for durable saves.")
end
