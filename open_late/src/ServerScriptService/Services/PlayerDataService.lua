--[[
	PlayerDataService.lua
	Profiles: load, cache, autosave, flush on shutdown.

	Everything a client can spend or earn lives here, and only the server writes
	to it. A client never sends "I have 5000 cash" — it sends "I scanned an item",
	and the server decides what that is worth.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ServerConfig = require(script.Parent.Parent.ServerConfig)

local PlayerDataService = {}

local profiles = {}
local store = nil
local AUTOSAVE_SECONDS = 120

local function dataStore()
	if not store then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(ServerConfig.PlayerStoreName)
		end)
		store = ok and result or nil
		if not ok then
			warn("[OpenLate] player store unavailable: " .. tostring(result))
		end
	end
	return store
end

local function blankProfile()
	return {
		version = 1,
		cash = Config.Economy.StartCash,
		xp = 0,
		level = 1,
		reputation = 50,
		shifts = 0,
		sales = 0,
		itemsScanned = 0,
		secondsWorked = 0,
		passes = {},          -- [passId] = true, only ever from verified ownership
		cosmetics = { tag = "", frame = "", title = "", uniform = "" },
		upgrades = {},        -- [upgradeId] = true
		settings = {
			music = Config.Settings.DefaultMusicVolume,
			sfx = Config.Settings.DefaultSfxVolume,
			ambience = Config.Settings.DefaultAmbienceVolume,
		},
		missions = {},        -- [missionId] = count
		lastSeen = os.time(),
	}
end

local function migrate(profile)
	local base = blankProfile()
	if type(profile) ~= "table" then
		return base
	end
	for key, value in pairs(base) do
		if profile[key] == nil or type(profile[key]) ~= type(value) then
			profile[key] = value
		end
	end
	return profile
end

function PlayerDataService.Load(player)
	if profiles[player.UserId] then
		return profiles[player.UserId]
	end
	local profile = blankProfile()
	local dataStore = dataStore()
	if dataStore then
		local attempts = 0
		while attempts < 3 do
			attempts = attempts + 1
			local ok, result = pcall(function()
				return dataStore:GetAsync("player_" .. tostring(player.UserId))
			end)
			if ok then
				profile = migrate(result)
				break
			end
			warn(("[OpenLate] profile load failed for %s (attempt %d): %s"):format(
				player.Name, attempts, tostring(result)))
			task.wait(1)
		end
	end
	profile.lastSeen = os.time()
	profiles[player.UserId] = profile
	return profile
end

function PlayerDataService.Get(player)
	if not player then
		return nil
	end
	return profiles[player.UserId] or PlayerDataService.Load(player)
end

function PlayerDataService.Save(player, release)
	local profile = profiles[player and player.UserId or 0]
	if not profile then
		return false
	end
	profile.lastSeen = os.time()
	local dataStore = dataStore()
	if not dataStore then
		if release then
			profiles[player.UserId] = nil
		end
		return false
	end
	local ok, err = pcall(function()
		dataStore:SetAsync("player_" .. tostring(player.UserId), profile)
	end)
	if not ok then
		warn("[OpenLate] profile save failed for " .. tostring(player and player.Name) ..
			": " .. tostring(err))
		return false
	end
	if release then
		profiles[player.UserId] = nil
	end
	return true
end

function PlayerDataService.Award(player, cash, xp, reputation)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return
	end
	profile.cash = math.max(0, profile.cash + (cash or 0))
	profile.reputation = math.clamp(profile.reputation + (reputation or 0), 0, 100)
	profile.xp = math.max(0, profile.xp + (xp or 0))
	while profile.xp >= Config.Economy.LevelCurve(profile.level) do
		profile.xp = profile.xp - Config.Economy.LevelCurve(profile.level)
		profile.level = profile.level + 1
	end
	return profile
end

function PlayerDataService.Set(player, key, value)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return false
	end
	profile[key] = value
	return true
end

function PlayerDataService.Snapshot(player)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return {}
	end
	local passes = {}
	for passId, owned in pairs(profile.passes) do
		passes[passId] = owned == true
	end
	return {
		cash = profile.cash,
		xp = profile.xp,
		level = profile.level,
		reputation = profile.reputation,
		shifts = profile.shifts,
		sales = profile.sales,
		itemsScanned = profile.itemsScanned,
		passes = passes,
		cosmetics = profile.cosmetics,
		upgrades = profile.upgrades,
		settings = profile.settings,
		missions = profile.missions,
	}
end

function PlayerDataService.Init()
	local function join(player)
		PlayerDataService.Load(player)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(join, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		PlayerDataService.Save(player, true)
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for _, player in ipairs(Players:GetPlayers()) do
				PlayerDataService.Save(player, false)
			end
		end
	end)
	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerDataService.Save(player, true)
		end
		task.wait(1)
	end)
	return true
end

return PlayerDataService
