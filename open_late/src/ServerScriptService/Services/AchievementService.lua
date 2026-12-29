--[[
	AchievementService.lua
	Lifetime milestones, awarded by the server exactly once each.

	The rules:
	  * a metric is read from the profile, never from a client payload;
	  * an achievement is written to the profile only when the metric has actually
	    reached the target;
	  * the unlock and its payout happen in one function, so there is no state in
	    which a badge exists without its reward or the reward exists twice;
	  * the payout goes through PlayerDataService.Award, so levels advance the same
	    way they do everywhere else.

	Achievements are checked after anything that can move a metric (a sale, a
	finished shift, a story discovery, an upgrade, an award). Checking is cheap: a
	handful of integer comparisons per player.
]]

local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local AchievementService = {}

local COUNTERS = { "sales", "itemsScanned", "shifts", "level", "reputation", "secondsWorked" }

local function countTable(value)
	local total = 0
	if type(value) ~= "table" then
		return 0
	end
	for _, entry in pairs(value) do
		if entry then
			total = total + 1
		end
	end
	return total
end

local function storyCount(profile)
	local total = 0
	for key in pairs(profile.missions or {}) do
		if type(key) == "string" and key:sub(1, 6) == "story_" then
			total = total + 1
		end
	end
	return total
end

-- The value an achievement's `metric` refers to, always derived server-side.
function AchievementService.Metric(profile, metric)
	if not profile then
		return 0
	end
	for _, name in ipairs(COUNTERS) do
		if metric == name then
			return tonumber(profile[name]) or 0
		end
	end
	if metric == "story" then
		return storyCount(profile)
	elseif metric == "upgrades" then
		return countTable(profile.upgrades)
	end
	return 0
end

function AchievementService.State(player)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return { rows = {}, unlocked = 0, total = #Config.Achievements }
	end
	local rows = {}
	local unlocked = 0
	for _, entry in ipairs(Config.Achievements) do
		local have = profile.achievements[entry.id] == true
		if have then
			unlocked = unlocked + 1
		end
		table.insert(rows, {
			id = entry.id,
			label = entry.label,
			blurb = entry.blurb,
			cash = entry.cash,
			xp = entry.xp,
			metric = entry.metric,
			progress = math.min(AchievementService.Metric(profile, entry.metric), entry.target),
			target = entry.target,
			unlocked = have,
		})
	end
	return { rows = rows, unlocked = unlocked, total = #Config.Achievements }
end

-- Award anything newly earned. Returns the ids unlocked this call.
function AchievementService.Check(player)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return {}
	end
	local unlocked = {}
	for _, entry in ipairs(Config.Achievements) do
		if profile.achievements[entry.id] ~= true then
			if AchievementService.Metric(profile, entry.metric) >= entry.target then
				profile.achievements[entry.id] = true
				PlayerDataService.Award(player, entry.cash, entry.xp, 0)
				table.insert(unlocked, entry.id)
				Net.FireClient(player, "Toast",
					("Milestone: %s  +$%d  +%d XP"):format(entry.label, entry.cash, entry.xp), "reward")
				Security.Audit(player, "achievement.unlock", nil, "ok",
					("%s (%s %d/%d)"):format(entry.id, entry.metric,
						AchievementService.Metric(profile, entry.metric), entry.target))
			end
		end
	end
	if #unlocked > 0 then
		Net.FireClient(player, "AchievementState", AchievementService.State(player))
	end
	return unlocked
end

function AchievementService.Init()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			task.wait(3)
			AchievementService.Check(player)
		end)
	end
	Players.PlayerAdded:Connect(function(player)
		task.delay(3, function()
			if player.Parent then
				AchievementService.Check(player)
			end
		end)
	end)
	return AchievementService
end

return AchievementService
