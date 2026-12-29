--[[
	MissionService.lua
	Daily and weekly missions, and the only place a mission reward is paid.

	The client asks; the server counts. Progress comes from the counters the game
	already keeps (sales, items scanned, tasks, shifts) bucketed per period, and a
	claim is refused unless the target is genuinely met and has not already been
	claimed in this period. The stamp is the server's, never the client's.
]]

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local AchievementService = require(script.Parent.AchievementService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local MissionService = {}

local function sendState(player)
	local state = PlayerDataService.MissionState(player)
	if state then
		Net.FireClient(player, "MissionState", state)
	end
end

MissionService.SendState = sendState

function MissionService.Init()
	Net.OnServerEvent("MissionRequest", function(player, kind, id)
		if type(kind) ~= "string" then
			return
		end
		if not Security.RateLimit(player, "missions", 10, 10) then
			return
		end
		if kind == "state" then
			sendState(player)
			return
		end
		-- The profile panel asks for its milestones through the same channel; the
		-- rows are still built and owned by AchievementService.
		if kind == "achievements" then
			Net.FireClient(player, "AchievementState", AchievementService.State(player))
			return
		end
		if kind ~= "claim" then
			return
		end
		if type(id) ~= "string" or #id > 32 then
			return
		end
		local ok, message = PlayerDataService.ClaimMission(player, id)
		Security.Audit(player, "mission.claim", nil, ok and "ok" or "denied", tostring(id))
		if ok then
			Net.FireClient(player, "Toast", "Mission complete — " .. tostring(message), "reward")
		else
			Net.FireClient(player, "Toast", tostring(message), "warning")
		end
		sendState(player)
	end)

	-- A fresh session gets its mission state without asking, so the panel can be
	-- accurate the first time it is opened.
	local function greet(player)
		task.wait(2)
		if player.Parent then
			sendState(player)
		end
	end
	game:GetService("Players").PlayerAdded:Connect(function(player)
		task.spawn(greet, player)
	end)
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		task.spawn(greet, player)
	end
	return true
end

return MissionService
