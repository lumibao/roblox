--[[
	Net.lua
	Remote plumbing. The server creates the folder and every event; the client
	waits for them with a timeout so a broken place fails loudly instead of
	silently doing nothing.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

Net.FolderName = "MoNet"
Net.Channels = {
	"State",          -- server -> client : full profile
	"MarkVisited",    -- client -> server : room, index
	"CollectStar",    -- client -> server : index
	"SetGuestbook",   -- client -> server : name
	"TeleportTo",     -- client -> server : room, index
	"FinaleStage",    -- server -> client : stage name
	"Toast",          -- server -> client : text
	"RequestState",   -- client -> server : (refresh)

	-- the open world
	"WorldState",     -- server -> client : discoveries, districts, secrets, quests
	"Discover",       -- client -> server : memory key
	"VisitDistrict",  -- client -> server : district id
	"FindSecret",     -- client -> server : secret id
	"TalkNpc",        -- client -> server : npc id (asks for the next line)
	"NpcLine",        -- server -> client : npc id, line, index, total
	"WorldClock",     -- server -> client : hour, weather key
	"QuestDone",      -- server -> client : quest id
	"GardenRead",     -- client -> server : the garden letter was read
}

function Net.Server()
	local folder = ReplicatedStorage:FindFirstChild(Net.FolderName)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Net.FolderName
		folder.Parent = ReplicatedStorage
	end
	local events = {}
	for _, channel in ipairs(Net.Channels) do
		local event = folder:FindFirstChild(channel)
		if not event then
			event = Instance.new("RemoteEvent")
			event.Name = channel
			event.Parent = folder
		end
		events[channel] = event
	end
	return events
end

local cachedFolder

function Net.ClientFolder()
	if cachedFolder and cachedFolder.Parent then
		return cachedFolder
	end
	cachedFolder = ReplicatedStorage:WaitForChild(Net.FolderName, 20)
	if not cachedFolder then
		warn("[Museum] remotes never arrived - server script did not start")
	end
	return cachedFolder
end

function Net.Get(channel)
	local folder = Net.ClientFolder()
	if not folder then
		return nil
	end
	return folder:WaitForChild(channel, 10)
end

function Net.Fire(channel, ...)
	local event = Net.Get(channel)
	if event then
		event:FireServer(...)
	end
end

function Net.On(channel, handler)
	local event = Net.Get(channel)
	if event then
		return event.OnClientEvent:Connect(handler)
	end
	return nil
end

return Net
