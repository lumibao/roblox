--[[
	DataService.lua
	Per-player progress: which chapters are unlocked, which memories have been
	read, whether the letter has been opened, and which chapters have been
	visited.

	Persistence
	-----------
	Uses DataStoreService when the place is published and Studio API access is
	enabled. When that is unavailable (this is the normal case in a local
	Studio test), it falls back to an in-memory session and tells the client so
	the player sees an honest "session only" note instead of a lie.

	Public reads for the client happen through player attributes, so the UI can
	stay reactive without extra remotes:
		TYUnlocked      number  highest unlocked chapter (1..8)
		TYLetterRead    boolean
		TYMemory_<id>   boolean per unlocked memory
		TYSessionOnly   boolean persistence unavailable
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local StoryData = require(game:GetService("ReplicatedStorage").Shared.StoryData)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)

local DataService = {}

local states = {}

local store = nil
local storeError = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveKey)
	end)
	if ok then
		store = result
	else
		storeError = tostring(result)
		warn("[ThreeYears] DataStore unavailable, running session-only: " .. storeError)
	end
end

local function defaultState()
	return {
		unlocked = 1,
		visited = {},
		memories = {},
		letter = false,
	}
end

local function keyFor(player)
	return "player_" .. tostring(player.UserId)
end

local function pushAttributes(player, state)
	player:SetAttribute("TYUnlocked", state.unlocked)
	player:SetAttribute("TYLetterRead", state.letter)
	player:SetAttribute("TYSessionOnly", store == nil)
	for _, chapter in ipairs(StoryData.Chapters) do
		for _, memory in ipairs(chapter.memories) do
			if memory.enabled ~= false then
				player:SetAttribute("TYMemory_" .. memory.id, state.memories[memory.id] == true)
			end
		end
	end
	for _, chapter in ipairs(StoryData.Chapters) do
		player:SetAttribute("TYVisited_" .. chapter.id, state.visited[chapter.id] == true)
	end
end

function DataService.Init()
	Players.PlayerAdded:Connect(function(player)
		DataService.Load(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		DataService.Save(player)
		states[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		DataService.Load(player)
	end
end

function DataService.Load(player)
	local state = defaultState()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		if ok and type(saved) == "table" then
			state.unlocked = math.clamp(tonumber(saved.unlocked) or 1, 1, StoryData.TotalChapters)
			state.letter = saved.letter == true
			state.memories = type(saved.memories) == "table" and saved.memories or {}
			state.visited = type(saved.visited) == "table" and saved.visited or {}
		elseif not ok then
			warn("[ThreeYears] Could not load save for " .. player.Name .. ": " .. tostring(saved))
			player:SetAttribute("TYSessionOnly", true)
		end
	end
	states[player] = state
	pushAttributes(player, state)
	return state
end

function DataService.GetState(player)
	local state = states[player]
	if not state then
		state = DataService.Load(player)
	end
	return state
end

function DataService.Save(player)
	local state = states[player]
	if not state or not store then
		return false
	end
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), {
			unlocked = state.unlocked,
			visited = state.visited,
			memories = state.memories,
			letter = state.letter,
		})
	end)
	if not ok then
		warn("[ThreeYears] Could not save " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

function DataService.Unlocked(player)
	return DataService.GetState(player).unlocked
end

function DataService.Unlock(player, chapterNumber)
	local state = DataService.GetState(player)
	if chapterNumber <= state.unlocked then
		return false
	end
	state.unlocked = math.clamp(chapterNumber, 1, StoryData.TotalChapters)
	pushAttributes(player, state)
	DataService.Save(player)
	return true
end

function DataService.MarkVisited(player, chapter)
	local state = DataService.GetState(player)
	if state.visited[chapter.id] then
		return false
	end
	state.visited[chapter.id] = true
	pushAttributes(player, state)
	DataService.Save(player)
	return true
end

function DataService.HasMemory(player, memoryId)
	return DataService.GetState(player).memories[memoryId] == true
end

function DataService.UnlockMemory(player, memoryId)
	local state = DataService.GetState(player)
	if state.memories[memoryId] then
		return false
	end
	state.memories[memoryId] = true
	pushAttributes(player, state)
	DataService.Save(player)
	return true
end

function DataService.MarkLetterRead(player)
	local state = DataService.GetState(player)
	if state.letter then
		return false
	end
	state.letter = true
	pushAttributes(player, state)
	DataService.Save(player)
	return true
end

function DataService.LettersRead(player)
	return DataService.GetState(player).letter
end

function DataService.MemoryCount(player)
	local state = DataService.GetState(player)
	local count, total = 0, 0
	for _, chapter in ipairs(StoryData.Chapters) do
		for _, memory in ipairs(chapter.memories) do
			if memory.enabled ~= false then
				total = total + 1
				if state.memories[memory.id] then
					count = count + 1
				end
			end
		end
	end
	return count, total
end

function DataService.Reset(player)
	states[player] = defaultState()
	pushAttributes(player, states[player])
	DataService.Save(player)
	Net.ToClient(player, "StateChanged", {})
	return states[player]
end

return DataService
