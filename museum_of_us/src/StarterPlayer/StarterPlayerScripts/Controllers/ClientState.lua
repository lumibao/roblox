--[[
	ClientState.lua
	The client's copy of the profile: which exhibits are seen, which stars are
	found, what the guestbook says. Every UI reads from here; only the server
	writes the truth, so this module is overwritten whenever a new snapshot lands.
]]

local ClientState = {}

local state = {
	visited = {},
	visitedSet = {},
	stars = {},
	starSet = {},
	visitedCount = 0,
	starCount = 0,
	guestbook = "",
	complete = false,
	total = 28,
	sessionOnly = false,
}

local listeners = {}
local sessionSeen = {}

local function notify()
	for _, fn in ipairs(listeners) do
		local ok, err = pcall(fn, state)
		if not ok then
			warn("[Museum] state listener failed: " .. tostring(err))
		end
	end
end

function ClientState.Apply(payload)
	if type(payload) ~= "table" then
		return
	end
	state.visited = payload.visited or {}
	state.stars = payload.stars or {}
	state.visitedSet = {}
	state.starSet = {}
	for _, key in ipairs(state.visited) do
		state.visitedSet[key] = true
	end
	for _, index in ipairs(state.stars) do
		state.starSet[index] = true
	end
	state.visitedCount = payload.visitedCount or #state.visited
	state.starCount = payload.starCount or #state.stars
	state.guestbook = payload.guestbook or ""
	state.sessionOnly = payload.sessionOnly == true
	state.total = payload.total or 28
	state.complete = payload.complete == true
	notify()
end

function ClientState.Changed(fn)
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

function ClientState.IsVisited(room, index)
	return state.visitedSet[string.format("%s:%d", room, math.floor(index))] == true
end

function ClientState.HasStar(index)
	return state.starSet[index] == true
end

function ClientState.Count()
	return state.visitedCount
end

function ClientState.StarCount()
	return state.starCount
end

function ClientState.Total()
	return state.total
end

function ClientState.Complete()
	return state.complete
end

function ClientState.Snapshot()
	return state
end

function ClientState.MarkSessionSeen(key)
	sessionSeen[key] = true
end

function ClientState.SessionSeen(key)
	return sessionSeen[key] == true
end

return ClientState
