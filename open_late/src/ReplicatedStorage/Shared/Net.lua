--[[
	Net.lua
	Every remote the experience uses, created once, in one place.

	Rules this file enforces by construction:
	  * no RemoteFunction is exposed to clients, so a client cannot call the
	    server synchronously and cannot make it wait;
	  * every channel is named here, and the server keeps a table of which
	    channels are client-to-server. An unknown channel is dropped.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

Net.Channels = {
	-- client -> server
	"AdminAction",        -- (action: string, payload: table)
	"StaffQuery",         -- () : the client asking for its own role
	"ShiftRequest",       -- (action: string)
	"JobSelect",          -- (jobId: string)
	"Interact",           -- (stationId: string, extra: string?)
	"ShopRequest",        -- (kind: string, id: string?)
	"SettingsUpdate",     -- (settings: table)
	"EmoteRequest",       -- (emoteId: string)
	"MissionRequest",     -- (kind: "state"|"claim", id: string?)

	-- server -> client
	"RoleChanged",        -- (role: string, permissions: {string})
	"ShiftState",         -- (state: table)
	"HudUpdate",          -- (state: table)
	"Announce",           -- (title, body, kind)
	"AdminData",          -- (section: string, data: table)
	"AdminResult",        -- (action: string, ok: boolean, message: string)
	"EventChanged",       -- (eventId: string, active: boolean, payload: table)
	"ShopData",           -- (data: table)
	"PurchaseResult",     -- (passId: string, status: string)
	"PowerState",         -- (on: boolean)
	"Toast",              -- (text, kind)
	"Emote",              -- (playerName, emoteId)
	"MissionState",       -- (state: table)
	"AchievementState",   -- (state: table)
}

Net.ClientToServer = {
	AdminAction = true, StaffQuery = true, ShiftRequest = true, JobSelect = true,
	Interact = true, ShopRequest = true, SettingsUpdate = true, EmoteRequest = true,
	MissionRequest = true,
}

local folder
local remotes = {}

local function ensureFolder()
	if folder and folder.Parent then
		return folder
	end
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	return folder
end

function Net.Init()
	local parent = ensureFolder()
	for _, name in ipairs(Net.Channels) do
		local existing = parent:FindFirstChild(name)
		if existing and not existing:IsA("RemoteEvent") then
			existing:Destroy()
			existing = nil
		end
		if not existing then
			existing = Instance.new("RemoteEvent")
			existing.Name = name
			existing.Parent = parent
		end
		remotes[name] = existing
	end
	return remotes
end

function Net.Get(name)
	if RunService:IsServer() then
		ensureFolder()
	end
	if not remotes[name] then
		local parent = ensureFolder()
		remotes[name] = parent:WaitForChild(name, 10)
	end
	return remotes[name]
end

function Net.FireClient(player, name, ...)
	local remote = Net.Get(name)
	if remote then
		remote:FireClient(player, ...)
	end
end

function Net.FireAll(name, ...)
	local remote = Net.Get(name)
	if remote then
		remote:FireAllClients(...)
	end
end

-- Client only: sends to the server on an allowlisted client->server channel.
-- Anything else is refused locally as well as on the server, so a typo shows up
-- immediately instead of failing silently at runtime.
function Net.FireServer(name, ...)
	if RunService:IsServer() then
		warn("[OpenLate] FireServer called on the server for " .. tostring(name))
		return
	end
	if not Net.ClientToServer[name] then
		warn("[OpenLate] " .. tostring(name) .. " is not a client-to-server channel")
		return
	end
	local remote = Net.Get(name)
	if remote then
		remote:FireServer(...)
	end
end

-- Client only: subscribe to a server->client channel.
function Net.OnClientEvent(name, handler)
	assert(not RunService:IsServer(), "Net.OnClientEvent is client-only")
	local remote = Net.Get(name)
	if not remote then
		warn("[OpenLate] no remote named " .. tostring(name))
		return nil
	end
	if Net.ClientToServer[name] then
		warn("[OpenLate] " .. tostring(name) .. " is a client-to-server channel")
	end
	return remote.OnClientEvent:Connect(function(...)
		local ok, err = pcall(handler, ...)
		if not ok then
			warn(("[OpenLate] %s handler failed: %s"):format(name, tostring(err)))
		end
	end)
end

-- Server only: connects a channel and drops anything a client should not send.
function Net.OnServerEvent(name, handler)
	assert(RunService:IsServer(), "Net.OnServerEvent is server-only")
	local remote = Net.Get(name)
	if not remote then
		warn("[OpenLate] no remote named " .. tostring(name))
		return
	end
	remote.OnServerEvent:Connect(function(player, ...)
		if not Net.ClientToServer[name] then
			warn("[OpenLate] dropped a client message on server-only channel " .. name)
			return
		end
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(("[OpenLate] %s handler failed for %s: %s"):format(
				name, player and player.Name or "?", tostring(err)))
		end
	end)
end

return Net
