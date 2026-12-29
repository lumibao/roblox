--[[
	DataService.lua
	Persistence for visits, brass stars and the guestbook.

	If DataStores are unavailable (Studio without API access, or a server hiccup)
	the profile becomes session-only and every client is told so. The museum never
	pretends progress was saved when it was not.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Saving.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[Museum] no DataStore available: " .. tostring(result))
	end
end

local profiles = {}

local function blankProfile()
	return {
		visited = {},
		stars = {},
		guestbook = "",
		sessionOnly = store == nil,
		startedAt = os.time(),
	}
end

local function decode(stored)
	local profile = blankProfile()
	if type(stored) ~= "table" then
		return profile
	end
	for _, key in ipairs(stored.visited or {}) do
		if type(key) == "string" then
			profile.visited[key] = true
		end
	end
	for _, index in ipairs(stored.stars or {}) do
		if type(index) == "number" then
			profile.stars[index] = true
		end
	end
	if type(stored.guestbook) == "string" then
		profile.guestbook = stored.guestbook
	end
	return profile
end

local function encode(profile)
	local visited, stars = {}, {}
	for key in pairs(profile.visited) do
		table.insert(visited, key)
	end
	for index in pairs(profile.stars) do
		table.insert(stars, index)
	end
	table.sort(visited)
	table.sort(stars)
	return { visited = visited, stars = stars, guestbook = profile.guestbook }
end

function DataService.Load(player)
	local profile = blankProfile()
	if store then
		local ok, stored = pcall(function()
			return store:GetAsync("visitor_" .. tostring(player.UserId))
		end)
		if ok then
			profile = decode(stored)
		else
			profile.sessionOnly = true
			warn("[Museum] load failed for " .. player.Name .. ": " .. tostring(stored))
		end
	end
	profiles[player.UserId] = profile
	return profile
end

function DataService.Save(player)
	local profile = profiles[player.UserId]
	if not profile or not store or profile.sessionOnly then
		return false
	end
	local payload = encode(profile)
	local ok, err = pcall(function()
		store:SetAsync("visitor_" .. tostring(player.UserId), payload)
	end)
	if not ok then
		profile.sessionOnly = true
		warn("[Museum] save failed: " .. tostring(err))
	end
	return ok
end

function DataService.Get(player)
	return profiles[player.UserId]
end

function DataService.MarkVisited(player, room, index)
	local profile = profiles[player.UserId]
	if not profile or type(room) ~= "string" or type(index) ~= "number" then
		return false, 0
	end
	local key = string.format("%s:%d", room, math.floor(index))
	local isNew = profile.visited[key] == nil
	if isNew then
		profile.visited[key] = true
	end
	return isNew, DataService.CountVisited(profile)
end

function DataService.CountVisited(profile)
	local count = 0
	for _ in pairs(profile.visited) do
		count = count + 1
	end
	return count
end

function DataService.AddStar(player, index)
	local profile = profiles[player.UserId]
	if not profile or type(index) ~= "number" then
		return false
	end
	if profile.stars[index] then
		return false
	end
	profile.stars[index] = true
	return true
end

function DataService.StarCount(profile)
	local count = 0
	for _ in pairs(profile.stars) do
		count = count + 1
	end
	return count
end

function DataService.SetGuestbook(player, text)
	local profile = profiles[player.UserId]
	if not profile or type(text) ~= "string" then
		return false
	end
	text = string.gsub(text, "[\r\n\t]", " ")
	text = string.sub(text, 1, 24)
	if text == "" then
		return false
	end
	profile.guestbook = text
	return true
end

function DataService.Snapshot(player)
	local profile = profiles[player.UserId]
	if not profile then
		return nil
	end
	local visited, stars = {}, {}
	for key in pairs(profile.visited) do
		table.insert(visited, key)
	end
	for index in pairs(profile.stars) do
		table.insert(stars, index)
	end
	table.sort(visited)
	table.sort(stars)
	return {
		visited = visited,
		stars = stars,
		visitedCount = DataService.CountVisited(profile),
		starCount = DataService.StarCount(profile),
		guestbook = profile.guestbook,
		sessionOnly = profile.sessionOnly,
	}
end

function DataService.StartAutosave()
	task.spawn(function()
		while true do
			task.wait(Config.Saving.SaveEverySeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				pcall(function()
					DataService.Save(player)
				end)
			end
		end
	end)
end

function DataService.Drop(player)
	pcall(function()
		DataService.Save(player)
	end)
	profiles[player.UserId] = nil
end

return DataService
