--[[
	WorldService.lua
	The server's copy of the open world: what you have found, where you have
	been, what the sky is doing, and whether anybody has reached the letter.

	Rules it keeps:

	* the client never writes progress — it only asks ("I found this"), and this
	  file decides whether that is true and what it unlocks;
	* the clock and the weather are server state, so two people in the place see
	  the same sky;
	* nothing is invented: a memory that has no photograph is still "found", it
	  just says it is waiting.

	It owns its own DataStore, separate from the museum's, so a broken world save
	can never take the exhibits down with it.
]]

local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local World = require(ReplicatedStorage.Shared.World)

local DataService = require(script.Parent.DataService)

local WorldService = {}

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Saving.StoreName .. "_World_v1")
	end)
	if ok then
		store = result
	else
		warn("[Museum] no world DataStore: " .. tostring(result))
	end
end

local profiles = {}
local events = nil

local clock = {
	hour = World.Clock.StartHour,
	weather = "clear",
	elapsed = 0,
	nextWeather = 240,
}

-- --------------------------------------------------------------- profile ---

local function blankProfile()
	return {
		found = {},
		foundCount = 0,
		districts = {},
		districtCount = 0,
		secrets = {},
		secretCount = 0,
		npcs = {},
		npcCount = 0,
		quests = {},
		gardenRead = false,
		sessionOnly = store == nil,
	}
end

local function decode(stored)
	local profile = blankProfile()
	if type(stored) ~= "table" then
		return profile
	end
	for _, key in ipairs(stored.found or {}) do
		if type(key) == "string" and not profile.found[key] then
			profile.found[key] = true
			profile.foundCount = profile.foundCount + 1
		end
	end
	for _, id in ipairs(stored.districts or {}) do
		if type(id) == "string" and not profile.districts[id] then
			profile.districts[id] = true
			profile.districtCount = profile.districtCount + 1
		end
	end
	for _, id in ipairs(stored.secrets or {}) do
		if type(id) == "string" and not profile.secrets[id] then
			profile.secrets[id] = true
			profile.secretCount = profile.secretCount + 1
		end
	end
	for _, id in ipairs(stored.npcs or {}) do
		if type(id) == "string" and not profile.npcs[id] then
			profile.npcs[id] = true
			profile.npcCount = profile.npcCount + 1
		end
	end
	for _, id in ipairs(stored.quests or {}) do
		if type(id) == "string" then
			profile.quests[id] = true
		end
	end
	profile.gardenRead = stored.gardenRead == true
	return profile
end

local function keysOf(set)
	local list = {}
	for key in pairs(set) do
		table.insert(list, key)
	end
	table.sort(list)
	return list
end

local function encode(profile)
	return {
		found = keysOf(profile.found),
		districts = keysOf(profile.districts),
		secrets = keysOf(profile.secrets),
		npcs = keysOf(profile.npcs),
		quests = keysOf(profile.quests),
		gardenRead = profile.gardenRead,
	}
end

local function load(player)
	local profile = blankProfile()
	if store then
		local ok, stored = pcall(function()
			return store:GetAsync("world_" .. tostring(player.UserId))
		end)
		if ok then
			profile = decode(stored)
		else
			profile.sessionOnly = true
			warn("[Museum] world load failed for " .. player.Name .. ": " .. tostring(stored))
		end
	end
	profiles[player.UserId] = profile
	return profile
end

local function save(player)
	local profile = profiles[player.UserId]
	if not profile or not store or profile.sessionOnly then
		return false
	end
	local ok, err = pcall(function()
		store:SetAsync("world_" .. tostring(player.UserId), encode(profile))
	end)
	if not ok then
		profile.sessionOnly = true
		warn("[Museum] world save failed: " .. tostring(err))
	end
	return ok
end

-- ----------------------------------------------------------------- quests ---

local function museumProgress(player)
	local museum = DataService.Get(player)
	local exhibits = 0
	local stars = 0
	if museum then
		for _ in pairs(museum.visited) do
			exhibits = exhibits + 1
		end
		for _ in pairs(museum.stars) do
			stars = stars + 1
		end
	end
	return exhibits, stars
end

local function progressOf(player, questId)
	local profile = profiles[player.UserId]
	if not profile then
		return 0, 1
	end
	local exhibits, stars = museumProgress(player)
	if questId == "the_long_way" then
		return profile.districtCount, World.TotalDistricts
	elseif questId == "every_frame" then
		return exhibits, 28
	elseif questId == "the_stars" then
		return stars, 12
	elseif questId == "all_memories" then
		return profile.foundCount, World.TotalMemories
	elseif questId == "the_hidden" then
		return profile.secretCount, #World.Secrets
	end
	return 0, 1
end

local function checkQuests(player)
	local profile = profiles[player.UserId]
	if not profile then
		return
	end
	for _, quest in ipairs(World.Quests) do
		if not profile.quests[quest.id] then
			local have, need = progressOf(player, quest.id)
			if have >= need then
				profile.quests[quest.id] = true
				if events then
					events.QuestDone:FireClient(player, quest.id)
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- snapshot --

local function snapshot(player)
	local profile = profiles[player.UserId] or blankProfile()
	local quests = {}
	for _, quest in ipairs(World.Quests) do
		local have, need = progressOf(player, quest.id)
		table.insert(quests, {
			id = quest.id,
			done = profile.quests[quest.id] == true,
			have = have,
			need = need,
		})
	end
	return {
		found = keysOf(profile.found),
		foundCount = profile.foundCount,
		districts = keysOf(profile.districts),
		districtCount = profile.districtCount,
		secrets = keysOf(profile.secrets),
		secretCount = profile.secretCount,
		npcs = keysOf(profile.npcs),
		npcCount = profile.npcCount,
		gardenRead = profile.gardenRead,
		quests = quests,
		totalMemories = World.TotalMemories,
		totalDistricts = World.TotalDistricts,
		sessionOnly = profile.sessionOnly,
	}
end

local function push(player)
	if events then
		events.WorldState:FireClient(player, snapshot(player))
	end
end

-- ------------------------------------------------------------------ clock ---

local function applyClock()
	Lighting.ClockTime = clock.hour % 24.0
end

local function broadcastClock()
	if not events then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		events.WorldClock:FireClient(player, clock.hour % 24.0, clock.weather)
	end
end

local function setWeather(key)
	if not World.Weather.Presets[key] then
		return
	end
	clock.weather = key
	broadcastClock()
	if events then
		for _, player in ipairs(Players:GetPlayers()) do
			events.Toast:FireClient(player, World.WeatherLines[key] or "")
		end
	end
end

local function tick(dt)
	clock.elapsed = clock.elapsed + dt
	clock.hour = (clock.hour + dt / World.Clock.SecondsPerHour) % 24.0
	clock.nextWeather = clock.nextWeather - dt
	if clock.nextWeather <= 0 then
		local low, high = World.Weather.ChangeEverySeconds[1], World.Weather.ChangeEverySeconds[2]
		clock.nextWeather = low + math.random() * (high - low)
		local options = {}
		for _, key in ipairs(World.Weather.Order) do
			if key ~= clock.weather then
				table.insert(options, key)
			end
		end
		if #options > 0 then
			setWeather(options[math.random(#options)])
		end
	end
	-- the clock is cheap to push; twice a minute is plenty
	if clock.elapsed % 30 < dt then
		broadcastClock()
	end
end

-- ------------------------------------------------------------------- boot ---

local function npcLines(npcId)
	local npc = World.Npcs[npcId]
	return npc and npc.Lines or nil
end

function WorldService.Start()
	events = Net.Server()
	applyClock()

	Players.PlayerAdded:Connect(function(player)
		load(player)
		task.delay(2, function()
			if player.Parent then
				push(player)
				if events then
					events.WorldClock:FireClient(player, clock.hour % 24.0, clock.weather)
				end
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player.UserId] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		load(player)
		push(player)
	end

	-- client requests
	events.Discover.OnServerEvent:Connect(function(player, key)
		local profile = profiles[player.UserId]
		local memory = type(key) == "string" and World.Memory(key) or nil
		if not profile or not memory then
			return
		end
		if profile.found[key] then
			push(player)
			return
		end
		profile.found[key] = true
		profile.foundCount = profile.foundCount + 1
		push(player)
		checkQuests(player)
		task.delay(0.4, function()
			if player.Parent then
				push(player)
			end
		end)
	end)

	events.VisitDistrict.OnServerEvent:Connect(function(player, districtId)
		local profile = profiles[player.UserId]
		if not profile or type(districtId) ~= "string" or not World.Districts[districtId] then
			return
		end
		if profile.districts[districtId] then
			return
		end
		profile.districts[districtId] = true
		profile.districtCount = profile.districtCount + 1
		push(player)
		checkQuests(player)
	end)

	events.FindSecret.OnServerEvent:Connect(function(player, secretId)
		local profile = profiles[player.UserId]
		local secret = type(secretId) == "string" and World.Secret(secretId) or nil
		if not profile or not secret or profile.secrets[secretId] then
			return
		end
		profile.secrets[secretId] = true
		profile.secretCount = profile.secretCount + 1
		push(player)
		if events then
			events.Toast:FireClient(player, "A place nobody pointed at: " .. secret.title)
		end
	end)

	events.TalkNpc.OnServerEvent:Connect(function(player, npcId)
		local profile = profiles[player.UserId]
		local lines = type(npcId) == "string" and npcLines(npcId) or nil
		if not profile or not lines or #lines == 0 then
			return
		end
		if not profile.npcs[npcId] then
			profile.npcs[npcId] = true
			profile.npcCount = profile.npcCount + 1
			push(player)
		end
		-- a simple round-robin, held per player per person
		local state = profile.talk or {}
		if not profile.talk then
			profile.talk = state
		end
		local index = (state[npcId] or 0) % #lines + 1
		state[npcId] = index
		if events then
			events.NpcLine:FireClient(player, npcId, lines[index], index, #lines)
		end
	end)

	events.GardenRead.OnServerEvent:Connect(function(player)
		local profile = profiles[player.UserId]
		if not profile then
			return
		end
		profile.gardenRead = true
		push(player)
		save(player)
	end)

	events.RequestState.OnServerEvent:Connect(function(player)
		push(player)
	end)

	RunService.Heartbeat:Connect(tick)
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in ipairs(Players:GetPlayers()) do
				checkQuests(player)
				save(player)
			end
		end
	end)
	return true
end

function WorldService.Snapshot(player)
	return snapshot(player)
end

function WorldService.Weather()
	return clock.weather
end

function WorldService.Hour()
	return clock.hour % 24.0
end

return WorldService
