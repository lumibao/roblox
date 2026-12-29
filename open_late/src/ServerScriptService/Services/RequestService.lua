--[[
	RequestService.lua
	The gameplay remotes. Everything a normal player can ask the server for is
	routed from here, with the same rules as the admin panel:

	  * the payload must be the shape we expect;
	  * the player must be rate-limited in their own bucket;
	  * the request must be in a fixed list;
	  * the answer is always the server's, never an echo of what was asked.

	Starting a shift is intentionally public (it is a co-op game and a solo
	player must be able to open the store). Pausing, ending and resetting it are
	not: those are `shift.manage` and they go through AdminService instead.
]]

local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local ShiftService = require(script.Parent.ShiftService)
local EconomyService = require(script.Parent.EconomyService)
local GamePassService = require(script.Parent.GamePassService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local RequestService = {}

local function hud(player)
	Net.FireClient(player, "HudUpdate", {
		profile = PlayerDataService.Snapshot(player),
		shift = ShiftService.State(),
	})
end

local function fail(player, channel, message)
	Net.FireClient(player, channel, { ok = false, message = message })
end

local SHIFT_REQUESTS = {
	start = function(player)
		if ShiftService.IsRunning() then
			return false, "a shift is already running"
		end
		return ShiftService.Start(player)
	end,
	state = function(player)
		Net.FireClient(player, "ShiftState", ShiftService.State())
		return true, "state"
	end,
}

function RequestService.Init()
	Net.OnServerEvent("ShiftRequest", function(player, action)
		if type(action) ~= "string" then
			return
		end
		if not Security.RateLimit(player, "shift", 6, 10) then
			return
		end
		local handler = SHIFT_REQUESTS[action]
		if not handler then
			return
		end
		local ok, message = handler(player)
		if ok == false then
			Net.FireClient(player, "Toast", message, "warning")
		end
	end)

	Net.OnServerEvent("JobSelect", function(player, jobId)
		if type(jobId) ~= "string" or #jobId > 24 then
			return
		end
		if not Security.RateLimit(player, "job", 6, 10) then
			return
		end
		local job = nil
		for _, candidate in ipairs(Config.Jobs) do
			if candidate.id == jobId then
				job = candidate
				break
			end
		end
		if not job then
			Net.FireClient(player, "Toast", "That job does not exist.", "warning")
			return
		end
		player:SetAttribute("MoJob", job.id)
		Net.FireClient(player, "Toast", "You clocked in as " .. job.label .. ".", "info")
		hud(player)
	end)

	Net.OnServerEvent("Interact", function(player, stationId)
		if type(stationId) ~= "string" or #stationId > 64 then
			return
		end
		if not ShiftService.IsRunning() then
			Net.FireClient(player, "Toast", "The store is closed. Start a shift first.", "warning")
			return
		end
		local ok, message = EconomyService.Interact(player, stationId)
		if not ok then
			Net.FireClient(player, "Toast", message, "warning")
		end
	end)

	Net.OnServerEvent("ShopRequest", function(player, kind, id)
		if type(kind) ~= "string" or #kind > 24 then
			return
		end
		if not Security.RateLimit(player, "shop", 10, 10) then
			return
		end
		if id ~= nil and (type(id) ~= "string" or #id > 32) then
			return
		end
		if kind == "passes" then
			Net.FireClient(player, "ShopData", { passes = GamePassService.ShopData(player).passes })
		elseif kind == "upgrades" or kind == "shop" then
			Net.FireClient(player, "ShopData", EconomyService.ShopData(player))
		elseif kind == "buyUpgrade" then
			local ok, message = EconomyService.BuyUpgrade(player, id)
			Net.FireClient(player, "PurchaseResult", id or "", ok and "granted" or message)
		elseif kind == "prompt" then
			local ok, message = GamePassService.Prompt(player, id)
			if not ok then
				Net.FireClient(player, "PurchaseResult", id or "", message)
			end
		end
	end)

	Net.OnServerEvent("SettingsUpdate", function(player, settings)
		if type(settings) ~= "table" then
			return
		end
		if not Security.RateLimit(player, "settings", 20, 10) then
			return
		end
		local profile = PlayerDataService.Get(player)
		if not profile then
			return
		end
		-- Numbers are clamped to the range the interface offers; booleans are only
		-- accepted as booleans. Nothing here can be used to send a huge value or a
		-- string into the profile.
		local ranges = {
			music = { 0, 1 },
			sfx = { 0, 1 },
			ambience = { 0, 1 },
			cameraSensitivity = { Config.Settings.SensitivityRange[1], Config.Settings.SensitivityRange[2] },
			uiScale = { Config.Settings.UiScaleRange[1], Config.Settings.UiScaleRange[2] },
		}
		for key, range in pairs(ranges) do
			local value = settings[key]
			if type(value) == "number" and value == value then
				profile.settings[key] = math.clamp(value, range[1], range[2])
			end
		end
		for _, key in ipairs({ "reducedMotion", "screenShake" }) do
			if type(settings[key]) == "boolean" then
				profile.settings[key] = settings[key]
			end
		end
		hud(player)
	end)

	Net.OnServerEvent("EmoteRequest", function(player, emoteId)
		if type(emoteId) ~= "string" then
			return
		end
		if not Security.RateLimit(player, "emote", 5, 10) then
			return
		end
		local emote = Config.EmoteById[emoteId]
		if not emote then
			return
		end
		for _, other in ipairs(Players:GetPlayers()) do
			Net.FireClient(other, "Emote", player.Name, emote.id)
		end
	end)

	-- New arrivals get their HUD immediately, then again once their profile has
	-- had time to load. A tiny delay avoids sending a blank profile first.
	Players.PlayerAdded:Connect(function(player)
		task.delay(1, function()
			if player.Parent then
				hud(player)
			end
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.delay(1, function()
			if player.Parent then
				hud(player)
			end
		end)
	end
	return true
end

return RequestService
