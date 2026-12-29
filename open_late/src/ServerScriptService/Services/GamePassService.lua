--[[
	GamePassService.lua
	Purchases, verified on the server, and nothing else.

	The rule this file exists to enforce:
	  a pass is owned only if MarketplaceService says so, checked server-side,
	  after the pass has an id the Owner has actually configured.

	The ids in Config.Passes are 0 until the Owner creates the products in the
	Creator Dashboard. With id 0 the shop reports the product as unavailable,
	the prompt is never opened, and no reward is ever granted.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local ServerConfig = require(script.Parent.Parent.ServerConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)

local GamePassService = {}

local COSMETICS = {
	vip = { tag = "VIP", frame = "gold", title = "Night Shift", uniform = "vip" },
	executive = { tag = "EXEC", frame = "navy", title = "Executive", uniform = "executive" },
	lucky = { tag = "LUCKY", frame = "lime", title = "Lucky", uniform = "lucky" },
}

local function ownershipOf(pass)
	if not Config.IsConfigured(pass) then
		return false, "not-configured"
	end
	return nil, "unknown"
end

-- Server-side check against Roblox. Three attempts, then treat as not owned:
-- a transient failure must never hand out a paid cosmetic.
function GamePassService.Owns(player, pass)
	if not player or not pass then
		return false
	end
	if not Config.IsConfigured(pass) then
		return false
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.passId)
		end)
		if ok then
			return result == true
		end
		warn(("[OpenLate] ownership check failed for %s pass %s (attempt %d): %s"):format(
			player.Name, pass.id, attempt, tostring(result)))
		task.wait(0.6 * attempt)
	end
	return false
end

function GamePassService.Refresh(player)
	local profile = PlayerDataService.Get(player)
	if not profile then
		return
	end
	for _, pass in ipairs(Config.Passes) do
		if Config.IsConfigured(pass) then
			local owned = GamePassService.Owns(player, pass)
			profile.passes[pass.id] = owned
			if owned then
				local cosmetics = COSMETICS[pass.id]
				if cosmetics then
					for key, value in pairs(cosmetics) do
						profile.cosmetics[key] = value
					end
				end
			end
		else
			profile.passes[pass.id] = false
		end
	end
	Net.FireClient(player, "HudUpdate", { profile = PlayerDataService.Snapshot(player) })
end

function GamePassService.ShopData(player)
	local profile = PlayerDataService.Get(player)
	local rows = {}
	for _, pass in ipairs(Config.Passes) do
		local price = pass.suggestedPrice
		local configured = Config.IsConfigured(pass)
		if configured then
			-- Live price from Roblox, not a number typed into a UI file.
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(pass.passId, Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				price = info.PriceInRobux
			end
		end
		table.insert(rows, {
			id = pass.id,
			passId = pass.passId,
			name = pass.name,
			blurb = pass.blurb,
			perks = pass.perks,
			price = price,
			priceKnown = configured,
			purchasable = configured,
			owned = profile and profile.passes[pass.id] == true or false,
		})
	end
	return { passes = rows, currency = "Robux" }
end

function GamePassService.Prompt(player, passId)
	local pass = Config.PassById(passId)
	if not pass then
		return false, "unknown pass"
	end
	if not Config.IsConfigured(pass) then
		Security.Audit(player, "pass.prompt", nil, "denied", "pass not configured")
		return false, "this pass has no id yet — the owner must create it first"
	end
	local profile = PlayerDataService.Get(player)
	if profile and profile.passes[pass.id] then
		return false, "already owned"
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, pass.passId)
	end)
	if not ok then
		warn("[OpenLate] prompt failed: " .. tostring(err))
		return false, "could not open the purchase prompt"
	end
	Security.Audit(player, "pass.prompt", nil, "ok", pass.id)
	return true, "prompt opened"
end

function GamePassService.Init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		local pass = Config.PassByProductId(passId)
		if not pass then
			return
		end
		if not wasPurchased then
			Net.FireClient(player, "PurchaseResult", pass.id, "cancelled")
			Security.Audit(player, "pass.cancelled", nil, "cancelled", pass.id)
			return
		end
		-- The purchase event is a hint, not proof. Ask Roblox.
		local owned = GamePassService.Owns(player, pass)
		if not owned then
			Net.FireClient(player, "PurchaseResult", pass.id, "unverified")
			Security.Audit(player, "pass.unverified", nil, "denied", pass.id)
			return
		end
		local profile = PlayerDataService.Get(player)
		if profile then
			profile.passes[pass.id] = true
			local cosmetics = COSMETICS[pass.id]
			if cosmetics then
				for key, value in pairs(cosmetics) do
					profile.cosmetics[key] = value
				end
			end
			PlayerDataService.Save(player, false)
		end
		Net.FireClient(player, "PurchaseResult", pass.id, "granted")
		Net.FireClient(player, "HudUpdate", { profile = PlayerDataService.Snapshot(player) })
		Security.Audit(player, "pass.granted", nil, "ok", pass.id)
	end)

	Players.PlayerAdded:Connect(function(player)
		task.delay(3, function()
			if player.Parent then
				GamePassService.Refresh(player)
				Net.FireClient(player, "ShopData", GamePassService.ShopData(player))
			end
		end)
	end)

	-- Keep the "Owns" helper honest for anyone reading the code: an unconfigured
	-- pass cannot be owned, whatever the player claims.
	GamePassService._ownershipOf = ownershipOf
	return true
end

return GamePassService
