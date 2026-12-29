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
		achievements = {},    -- [achievementId] = true, awarded by the server only
		settings = {
			music = Config.Settings.DefaultMusicVolume,
			sfx = Config.Settings.DefaultSfxVolume,
			ambience = Config.Settings.DefaultAmbienceVolume,
			cameraSensitivity = Config.Settings.DefaultCameraSensitivity,
			uiScale = Config.Settings.DefaultUiScale,
			reducedMotion = Config.Settings.DefaultReducedMotion,
			screenShake = Config.Settings.DefaultScreenShake,
		},
		missions = {          -- story discoveries: ["story_<id>"] = 1
			progress = {},    -- [scope] = { stamp, sales, items, tasks, shifts }
			claimed = {},     -- ["<scope>:<missionId>"] = stamp it was claimed in
		},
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
	-- Nested tables need their own pass: a profile saved before the comfort
	-- options existed has a settings table, just without the new keys.
	if type(profile.missions) ~= "table" then
		profile.missions = base.missions
	else
		profile.missions.progress = type(profile.missions.progress) == "table" and profile.missions.progress or {}
		profile.missions.claimed = type(profile.missions.claimed) == "table" and profile.missions.claimed or {}
	end
	if type(profile.achievements) ~= "table" then
		profile.achievements = {}
	end
	if type(profile.settings) == "table" then
		for key, value in pairs(base.settings) do
			if profile.settings[key] == nil or type(profile.settings[key]) ~= type(value) then
				profile.settings[key] = value
			end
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

--[[
	Mission progress.

	Counters live per scope ("daily" / "weekly") and carry the stamp of the
	period they belong to. When the period rolls over the counters start again —
	the server compares stamps, the client never sends one.

	The counters are the ones the game already records: sales, items scanned,
	tasks completed and shifts finished.
]]
local function periodStamp(scope)
	local now = os.time()
	if scope == "weekly" then
		-- ISO-ish week: days since the epoch divided by seven, so the week rolls
		-- over at the same moment for every server.
		return "w" .. tostring(math.floor(now / 604800))
	end
	return "d" .. tostring(math.floor(now / 86400))
end

local function scopeBucket(profile, scope)
	if type(profile.missions) ~= "table" then
		profile.missions = { progress = {}, claimed = {} }
	end
	profile.missions.progress = profile.missions.progress or {}
	local bucket = profile.missions.progress[scope]
	local stamp = periodStamp(scope)
	if type(bucket) ~= "table" or bucket.stamp ~= stamp then
		bucket = { stamp = stamp, sales = 0, items = 0, tasks = 0, shifts = 0 }
		profile.missions.progress[scope] = bucket
	end
	return bucket
end

function PlayerDataService.AddProgress(player, counter, amount)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return
	end
	for _, scope in ipairs({ "daily", "weekly" }) do
		local bucket = scopeBucket(profile, scope)
		bucket[counter] = (bucket[counter] or 0) + (amount or 1)
	end
end

function PlayerDataService.MissionState(player)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return nil
	end
	local rows = {}
	for _, scope in ipairs({ "daily", "weekly" }) do
		local bucket = scopeBucket(profile, scope)
		profile.missions.claimed = profile.missions.claimed or {}
		for _, mission in ipairs(Config.Missions) do
			if mission.scope == scope then
				local progress = math.min(bucket[mission.counter] or 0, mission.target)
				local claimKey = scope .. ":" .. mission.id
				local claimedIn = profile.missions.claimed[claimKey]
				table.insert(rows, {
					id = mission.id,
					scope = scope,
					label = mission.label,
					blurb = mission.blurb,
					progress = progress,
					target = mission.target,
					cash = mission.cash,
					xp = mission.xp,
					complete = progress >= mission.target,
					claimed = claimedIn == bucket.stamp,
					resets = bucket.stamp,
				})
			end
		end
	end
	return { missions = rows }
end

function PlayerDataService.ClaimMission(player, missionId)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return false, "no profile"
	end
	for _, mission in ipairs(Config.Missions) do
		if mission.id == missionId then
			local bucket = scopeBucket(profile, mission.scope)
			profile.missions.claimed = profile.missions.claimed or {}
			local claimKey = mission.scope .. ":" .. mission.id
			if profile.missions.claimed[claimKey] == bucket.stamp then
				return false, "already claimed this period"
			end
			if (bucket[mission.counter] or 0) < mission.target then
				return false, "not finished yet"
			end
			profile.missions.claimed[claimKey] = bucket.stamp
			PlayerDataService.Award(player, mission.cash, mission.xp, 0)
			return true, ("+$%d, +%d XP"):format(mission.cash, mission.xp)
		end
	end
	return false, "unknown mission"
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
		achievements = profile.achievements,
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
