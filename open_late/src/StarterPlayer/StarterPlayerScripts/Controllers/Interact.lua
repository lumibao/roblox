--[[
	Interact.lua
	Every station in the store is a ProximityPrompt. This controller is the only
	thing that reads them, and all it does is send the prompt's station name:

	    Net.FireServer("Interact", prompt:GetAttribute("MoStationName"))

	The server then finds that part itself, checks the player is within reach of
	it, checks the cooldown, and decides what the work is worth. A client that
	sends a station name it is nowhere near is simply refused.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Hud = require(script.Parent.Hud)
local Props = require(script.Parent.Props)
local Animation = require(script.Parent.Animation)

local Interact = {}

local lastPrompt = nil
local lastAt = 0

function Interact.Init()
	ProximityPromptService.PromptShown:Connect(function(prompt)
		lastPrompt = prompt
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if lastPrompt == prompt then
			lastPrompt = nil
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player ~= Players.LocalPlayer then
			return
		end
		local stationName = prompt:GetAttribute("MoStationName")
		if not stationName then
			return
		end
		-- Cheap local debounce so a held key cannot spam the remote; the real
		-- cooldown is on the server and belongs to the station.
		local now = os.clock()
		if now - lastAt < 0.25 then
			return
		end
		lastAt = now
		Net.FireServer("Interact", stationName)

		-- Local feedback: the station's own object animation and the matching
		-- character action, both cosmetic. The reward still comes from the server.
		local kind = prompt:GetAttribute("MoStationKind")
		if kind then
			Props.Pulse(kind)
			Animation.ForStation(kind)
		end
	end)

	return Interact
end

return Interact
