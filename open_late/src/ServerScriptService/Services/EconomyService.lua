--[[
	EconomyService.lua
	Every station a player can touch, and what the server decides it is worth.

	A client sends `Interact(stationId)`. The server then:
	  1. finds the station part in Workspace (never trusting a position the client gave)
	  2. checks the player is actually within reach of it
	  3. checks the station is not on cooldown for that player
	  4. applies the effect, and awards cash/xp from Config, not from the client

	Nothing here pays out because a client asked nicely.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ShiftService = require(script.Parent.ShiftService)
local CustomerService = require(script.Parent.CustomerService)
local AchievementService = require(script.Parent.AchievementService)

local EconomyService = {}

local REACH = 16.0
local cooldowns = {}        -- [userId] = { [stationId] = clock }

local function stationById(id)
	local world = Workspace:FindFirstChild("OpenLate")
	local root = world and world:FindFirstChild("Stations")
	if not root or type(id) ~= "string" or #id > 64 then
		return nil
	end
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == id and descendant:GetAttribute("MoStation") then
			return descendant
		end
	end
	return nil
end

local function inReach(player, part)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	return (root.Position - part.Position).Magnitude <= REACH
end

-- A station is checked and then, only if the work actually happened, marked.
-- Recording the timestamp before the work would let a failed attempt ("nobody
-- is waiting") put a working till on cooldown, which is not what the player did.
local function onCooldown(player, station, seconds)
	cooldowns[player.UserId] = cooldowns[player.UserId] or {}
	local last = cooldowns[player.UserId][station]
	if last and os.clock() - last < seconds then
		return true
	end
	return false
end

local function markWorked(player, station)
	cooldowns[player.UserId] = cooldowns[player.UserId] or {}
	cooldowns[player.UserId][station] = os.clock()
end

local function pushProfile(player)
	Net.FireClient(player, "HudUpdate", { profile = PlayerDataService.Snapshot(player) })
end

local function award(player, cash, xp, reputation, label)
	PlayerDataService.Award(player, cash, xp, reputation)
	pushProfile(player)
	if label then
		Net.FireClient(player, "Toast", label, "reward")
	end
end

-- ------------------------------------------------------------- registers ----

local function serve(player)
	local served = CustomerService.ServeFront(player)
	if not served then
		return false, "nobody is waiting"
	end
	local profile = PlayerDataService.Get(player)
	local upgrades = profile and profile.upgrades or {}
	local perItem = Config.Economy.SalePerItem + ((upgrades.till and 2) or 0)
	local cash = Config.Economy.SaleBase + perItem * served.items + Config.Economy.BagBonus
	ShiftService.AddStat("sales", 1)
	if profile then
		profile.sales = profile.sales + 1
		profile.itemsScanned = profile.itemsScanned + served.items
	end
	PlayerDataService.AddProgress(player, "sales", 1)
	PlayerDataService.AddProgress(player, "items", served.items)
	award(player, cash, Config.Economy.XpPerSale * math.max(1, served.items), 1,
		("$%d · %d items"):format(cash, served.items))
	return true, "served"
end

-- ---------------------------------------------------------------- stations ----

local STATIONS = {
	register = { permission = nil, cooldown = 0.8, run = serve },
	shelf = { cooldown = 6.0, cash = Config.Economy.StockReward, xp = Config.Economy.XpPerTask,
		label = "Shelves filled" },
	fridge = { cooldown = 6.0, cash = Config.Economy.StockReward, xp = Config.Economy.XpPerTask,
		label = "Fridges restocked" },
	mop = { cooldown = 5.0, cash = Config.Economy.CleanReward, xp = Config.Economy.XpPerTask,
		label = "Floor cleaned" },
	cook = { cooldown = 7.0, cash = Config.Economy.FoodReward, xp = Config.Economy.XpPerTask,
		label = "Coffee made" },
	trash = { cooldown = 5.0, cash = math.floor(Config.Economy.CleanReward * 0.6),
		xp = Config.Economy.XpPerTask, label = "Bins emptied" },
	cctv = { cooldown = 8.0, cash = Config.Economy.CctvCheckReward, xp = Config.Economy.XpPerTask,
		label = "Cameras checked" },
	door = { cooldown = 2.0, label = "Door" },
	phone = { cooldown = 12.0, label = "Phone" },
	repair = { cooldown = 9.0, cash = 90, xp = Config.Economy.XpPerTask, label = "Fridge repaired" },
	crate = { cooldown = 8.0, cash = Config.Economy.StockReward + 10, xp = Config.Economy.XpPerTask,
		label = "Delivery unloaded" },
	story = { cooldown = 3.0, label = "Something left behind" },
}

function EconomyService.Interact(player, stationId)
	if not Security.RateLimit(player, "interact", 12, 10) then
		return false, "slow down"
	end
	local part = stationById(stationId)
	if not part then
		return false, "no such station"
	end
	if not inReach(player, part) then
		return false, "too far away"
	end
	local kind = part:GetAttribute("MoStation")
	local spec = STATIONS[kind]
	if not spec then
		return false, "nothing to do here"
	end
	if onCooldown(player, stationId, spec.cooldown or 1.0) then
		return false, "not yet"
	end

	if kind == "register" then
		local served, message = serve(player)
		if served then
			markWorked(player, stationId)
			-- Anything that could have moved a lifetime metric is followed by a
			-- check; it costs a few integer comparisons and never pays twice.
			AchievementService.Check(player)
		end
		return served, message
	end

	if kind == "cctv" then
		-- Looking at the cameras is a real action: it can reveal an anomaly.
		local anomaly = part:GetAttribute("MoAnomaly")
		part:SetAttribute("MoAnomaly", false)
		markWorked(player, stationId)
		award(player, spec.cash, spec.xp, 0, anomaly and "There was someone in aisle four." or spec.label)
		AchievementService.Check(player)
		return true, "checked"
	end

	if kind == "story" then
		local storyId = part:GetAttribute("MoStoryId")
		local profile = PlayerDataService.Get(player)
		if profile and storyId then
			profile.missions["story_" .. tostring(storyId)] = 1
			Net.FireClient(player, "Toast", part:GetAttribute("MoStoryText") or "You found something.", "mystery")
			Security.Audit(player, "story.found", nil, "ok", tostring(storyId))
		end
		markWorked(player, stationId)
		part.Parent = nil
		AchievementService.Check(player)
		return true, "found"
	end

	if kind == "repair" then
		-- Repairing is the only station that changes an event: a working fridge
		-- cancels a breakdown, and the event service is the one that owns that
		-- state, so it is asked rather than overruled.
		markWorked(player, stationId)
		local cleared = false
		local ok, EventService = pcall(require, script.Parent.EventService)
		if ok and EventService then
			local cancelled = EventService.Cancel("fridge_failure", player)
			cleared = cancelled == true
		end
		award(player, spec.cash or 90, spec.xp or 12, 0,
			cleared and "Fridge repaired" or "Nothing to repair")
		AchievementService.Check(player)
		return true, cleared and "repaired" or "checked"
	end

	if kind == "phone" then
		markWorked(player, stationId)
		Net.FireClient(player, "Toast", "The line is open. Nobody is breathing.", "mystery")
		return true, "answered"
	end

	markWorked(player, stationId)
	PlayerDataService.AddProgress(player, "tasks", 1)
	award(player, spec.cash or 0, spec.xp or 0, 0, spec.label)
	AchievementService.Check(player)
	return true, "done"
end

function EconomyService.BuyUpgrade(player, upgradeId)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return false, "no profile"
	end
	for _, upgrade in ipairs(Config.Economy.Upgrades) do
		if upgrade.id == upgradeId then
			if profile.upgrades[upgradeId] then
				return false, "already owned"
			end
			if profile.cash < upgrade.cost then
				return false, "not enough cash"
			end
			profile.cash = profile.cash - upgrade.cost
			profile.upgrades[upgradeId] = true
			pushProfile(player)
			Net.FireClient(player, "Toast", upgrade.label .. " installed.", "reward")
			Security.Audit(player, "upgrade.buy", nil, "ok",
				("%s for %d"):format(upgradeId, upgrade.cost))
			AchievementService.Check(player)
			return true, "bought"
		end
	end
	return false, "unknown upgrade"
end

function EconomyService.ShopData(player)
	local profile = PlayerDataService.Get(player)
	local list = {}
	for _, upgrade in ipairs(Config.Economy.Upgrades) do
		table.insert(list, {
			id = upgrade.id,
			label = upgrade.label,
			blurb = upgrade.blurb,
			cost = upgrade.cost,
			owned = profile and profile.upgrades[upgrade.id] == true or false,
		})
	end
	return { upgrades = list, cash = profile and profile.cash or 0, jobs = Config.Jobs }
end

function EconomyService.Init()
	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player.UserId] = nil
	end)
	return true
end

return EconomyService
