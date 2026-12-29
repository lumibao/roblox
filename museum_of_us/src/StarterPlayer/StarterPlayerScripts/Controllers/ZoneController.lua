--[[
	ZoneController.lua
	Where you are, outdoors — decided by arithmetic, not by touch volumes.

	The bounds live in World.lua (and the verifier checks them against the built
	geometry), so this costs one rectangle test four times a second and cannot be
	missed by a fast walk or a streamed-in part.

	It also notices the six places nobody points at, which is the only thing in
	the world that is deliberately hidden from the map.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local World = require(ReplicatedStorage.Shared.World)

local ZoneController = {}

local player = Players.LocalPlayer
local currentDistrict = nil
local listeners = {}
local seenSecrets = {}
local lastCheck = 0

function ZoneController.OnEnter(fn)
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

local function broadcast(districtId, previous)
	for _, fn in ipairs(listeners) do
		local ok, err = pcall(fn, districtId, previous)
		if not ok then
			warn("[Museum] zone listener failed: " .. tostring(err))
		end
	end
end

function ZoneController.Current()
	return currentDistrict
end

function ZoneController.MarkSecretSeen(id)
	seenSecrets[id] = true
end

function ZoneController.Start()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastCheck < Config.Interaction.RoomRefreshSeconds then
			return
		end
		lastCheck = now
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local position = root.Position
		local districtId = World.DistrictAt(position.X, position.Z)
		if districtId ~= currentDistrict then
			local previous = currentDistrict
			currentDistrict = districtId
			if districtId then
				Net.Fire("VisitDistrict", districtId)
			end
			broadcast(districtId, previous)
		end
		for _, secret in ipairs(World.Secrets) do
			if not seenSecrets[secret.id] then
				local dx = position.X - secret.X
				local dz = position.Z - secret.Z
				if math.sqrt(dx * dx + dz * dz) <= secret.Radius then
					seenSecrets[secret.id] = true
					Net.Fire("FindSecret", secret.id)
					for _, fn in ipairs(listeners) do
						pcall(fn, districtId, nil, secret)
					end
				end
			end
		end
	end)
end

return ZoneController
