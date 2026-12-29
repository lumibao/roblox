--[[
	Net.lua
	Single transport for the whole experience.

	Server: Net.Init() creates the remote folder + event.
	Client: Net.Get() yields until the folder exists.

	Every message is (kind, payload) where kind is a string and payload a
	table. Client->server also carries the player automatically.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local FOLDER_NAME = "ThreeYearsNet"
local EVENT_NAME = "Message"

local cachedEvent = nil

local function createIfServer()
	if not RunService:IsServer() then
		return nil
	end
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	local event = folder:FindFirstChild(EVENT_NAME)
	if not event then
		event = Instance.new("RemoteEvent")
		event.Name = EVENT_NAME
		event.Parent = folder
	end
	return event
end

function Net.Init()
	return createIfServer()
end

function Net.Get()
	if cachedEvent then
		return cachedEvent
	end
	if RunService:IsServer() then
		cachedEvent = createIfServer()
		return cachedEvent
	end
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, 30)
	if not folder then
		return nil
	end
	cachedEvent = folder:WaitForChild(EVENT_NAME, 30)
	return cachedEvent
end

-- Server -> one client
function Net.ToClient(player, kind, payload)
	local event = Net.Get()
	if event and player and player.Parent then
		event:FireClient(player, kind, payload or {})
	end
end

-- Server -> all clients
function Net.ToAll(kind, payload)
	local event = Net.Get()
	if event then
		event:FireAllClients(kind, payload or {})
	end
end

-- Client -> server
function Net.ToServer(kind, payload)
	local event = Net.Get()
	if event then
		event:FireServer(kind, payload or {})
	end
end

-- Returns a connect function bound to one kind, for both directions.
function Net.OnServer(kind, handler)
	local event = Net.Init()
	return event.OnServerEvent:Connect(function(player, incomingKind, payload)
		if incomingKind == kind then
			local ok, err = pcall(handler, player, payload or {})
			if not ok then
				warn("[ThreeYears] server handler error for " .. tostring(kind) .. ": " .. tostring(err))
			end
		end
	end)
end

function Net.OnClient(kind, handler)
	local event = Net.Get()
	if not event then
		return nil
	end
	return event.OnClientEvent:Connect(function(incomingKind, payload)
		if incomingKind == kind then
			local ok, err = pcall(handler, payload or {})
			if not ok then
				warn("[ThreeYears] client handler error for " .. tostring(kind) .. ": " .. tostring(err))
			end
		end
	end)
end

return Net
