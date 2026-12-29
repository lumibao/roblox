--[[
	RoomTracker.lua
	Where the player is, refreshed four times a second with a rectangle test.

	No touch parts, no region volumes: a room change cannot be missed and there is
	nothing to clean up when it happens quickly.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rooms = require(ReplicatedStorage.Shared.Rooms)

local RoomTracker = {}

local current = nil
local listeners = {}
local player = Players.LocalPlayer

function RoomTracker.Current()
	return current
end

function RoomTracker.OnChanged(fn)
	table.insert(listeners, fn)
	return function()
		for index, existing in ipairs(listeners) do
			if existing == fn then
				table.remove(listeners, index)
				return
			end
		end
	end
end

local function broadcast(roomId, previous)
	for _, fn in ipairs(listeners) do
		local ok, err = pcall(fn, roomId, previous)
		if not ok then
			warn("[Museum] room listener failed: " .. tostring(err))
		end
	end
end

function RoomTracker.Start()
	task.spawn(function()
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local roomId = Rooms.WhichAt(root.Position)
				if roomId ~= current then
					local previous = current
					current = roomId
					broadcast(roomId, previous)
				end
			end
			task.wait(Config.Interaction.RoomRefreshSeconds)
		end
	end)
end

return RoomTracker
