--[[
	WorldStateController.lua
	The client's copy of the open-world profile: which memories are found, which
	districts have been walked into, which secrets were noticed, and how far each
	optional quest has got.

	Everything reads from here; only WorldService writes the truth.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)

local WorldStateController = {}

local state = {
	found = {},
	foundCount = 0,
	districts = {},
	districtCount = 0,
	secrets = {},
	secretCount = 0,
	npcs = {},
	npcCount = 0,
	quests = {},
	gardenRead = false,
	totalMemories = World.TotalMemories,
	totalDistricts = World.TotalDistricts,
	sessionOnly = false,
}

local listeners = {}

local function notify()
	for _, fn in ipairs(listeners) do
		local ok, err = pcall(fn, state)
		if not ok then
			warn("[Museum] world state listener failed: " .. tostring(err))
		end
	end
end

function WorldStateController.Apply(payload)
	if type(payload) ~= "table" then
		return
	end
	state.found = {}
	state.districts = {}
	state.secrets = {}
	state.npcs = {}
	for _, key in ipairs(payload.found or {}) do
		state.found[key] = true
	end
	for _, id in ipairs(payload.districts or {}) do
		state.districts[id] = true
	end
	for _, id in ipairs(payload.secrets or {}) do
		state.secrets[id] = true
	end
	for _, id in ipairs(payload.npcs or {}) do
		state.npcs[id] = true
	end
	state.foundCount = payload.foundCount or 0
	state.districtCount = payload.districtCount or 0
	state.secretCount = payload.secretCount or 0
	state.npcCount = payload.npcCount or 0
	state.quests = payload.quests or {}
	state.gardenRead = payload.gardenRead == true
	state.sessionOnly = payload.sessionOnly == true
	state.totalMemories = payload.totalMemories or World.TotalMemories
	state.totalDistricts = payload.totalDistricts or World.TotalDistricts
	notify()
end

function WorldStateController.Changed(fn)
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

function WorldStateController.HasMemory(key)
	return state.found[key] == true
end

function WorldStateController.VisitedDistrict(id)
	return state.districts[id] == true
end

function WorldStateController.HasSecret(id)
	return state.secrets[id] == true
end

function WorldStateController.TalkedTo(id)
	return state.npcs[id] == true
end

function WorldStateController.Count()
	return state.foundCount
end

function WorldStateController.DistrictCount()
	return state.districtCount
end

function WorldStateController.SecretCount()
	return state.secretCount
end

function WorldStateController.GardenRead()
	return state.gardenRead
end

function WorldStateController.Quests()
	return state.quests
end

function WorldStateController.Quest(id)
	for _, quest in ipairs(state.quests) do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

function WorldStateController.Snapshot()
	return state
end

return WorldStateController
