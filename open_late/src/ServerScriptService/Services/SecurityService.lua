--[[
	SecurityService.lua
	The only place that answers "who is this and what may they do".

	Three rules, enforced here and nowhere else:

	  1. A role is resolved on the server, from the Owner UserId or from the
	     server-side staff roster. A client is never asked.
	  2. Every privileged action names a permission. If the permission is not in
	     the role's set, the action does not happen.
	  3. Every action that changes something is written to the audit log with the
	     actor's UserId, their role at the time, and the result.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ServerConfig = require(script.Parent.Parent.ServerConfig)
local Roles = require(script.Parent.Roles)

local Security = {}

local roleByUserId = {}
local buckets = {}          -- [userId] = { [bucketName] = { times } }
local auditMemory = {}
local auditDirty = 0
local auditStore = nil

local function now()
	return os.time()
end

local function store()
	if not auditStore then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(ServerConfig.AuditStoreName)
		end)
		auditStore = ok and result or nil
	end
	return auditStore
end

-- ---------------------------------------------------------------- roles ----

function Security.ResolveRole(player)
	if not player or not player.Parent then
		return nil
	end
	if player.UserId == ServerConfig.OwnerUserId then
		return "OWNER"
	end
	local role = roleByUserId[player.UserId]
	if Roles.IsKnown(role) and role ~= "OWNER" then
		return role
	end
	return nil
end

-- Called by StaffService when the roster loads or changes. It refuses to write
-- OWNER: ownership is the account, not a record.
function Security.AssignRole(userId, role)
	if type(userId) ~= "number" then
		return false, "user id must be numeric"
	end
	if userId == ServerConfig.OwnerUserId then
		return false, "the owner's role cannot be assigned"
	end
	if role == nil then
		roleByUserId[userId] = nil
		return true
	end
	if not Roles.IsKnown(role) or role == "OWNER" then
		return false, "unknown role"
	end
	roleByUserId[userId] = role
	return true
end

function Security.StaffRoles()
	local copy = {}
	for userId, role in pairs(roleByUserId) do
		copy[userId] = role
	end
	return copy
end

function Security.IsOwner(player)
	return player ~= nil and player.UserId == ServerConfig.OwnerUserId
end

function Security.Can(player, permission)
	local role = Security.ResolveRole(player)
	return Roles.Has(role, permission), role
end

-- The single gate every server handler goes through.
function Security.Require(player, permission)
	if not player or not player.Parent then
		return false, "not in game"
	end
	local allowed, role = Security.Can(player, permission)
	if not allowed then
		Security.Audit(player, "denied:" .. tostring(permission), nil, "denied",
			"role=" .. tostring(role))
		return false, "not permitted"
	end
	return true, role
end

-- ------------------------------------------------------------------ rate ----

function Security.RateLimit(player, bucket, limit, windowSeconds)
	if not player then
		return false
	end
	local userId = player.UserId
	buckets[userId] = buckets[userId] or {}
	local entries = buckets[userId][bucket]
	if not entries then
		entries = {}
		buckets[userId][bucket] = entries
	end
	local cutoff = now() - (windowSeconds or 10)
	local kept = {}
	for _, stamp in ipairs(entries) do
		if stamp > cutoff then
			table.insert(kept, stamp)
		end
	end
	if #kept >= (limit or 10) then
		buckets[userId][bucket] = kept
		return false
	end
	table.insert(kept, now())
	buckets[userId][bucket] = kept
	return true
end

-- Operations helper: forget every rate-limit bucket. Nothing in the game calls
-- this, and it is not reachable from a client — it exists so the test suite can
-- exercise more than ten privileged actions without waiting out a window.
function Security.ClearRateLimits()
	buckets = {}
end

-- ----------------------------------------------------------------- audit ----

function Security.Audit(actor, action, target, result, detail)
	local entry = {
		at = now(),
		actorUserId = actor and actor.UserId or 0,
		actorName = actor and actor.Name or "server",
		actorRole = actor and (Security.ResolveRole(actor) or "player") or "server",
		action = tostring(action),
		targetUserId = target and target.UserId or 0,
		targetName = target and target.Name or "",
		result = tostring(result or "ok"),
		detail = detail and tostring(detail) or "",
	}
	table.insert(auditMemory, entry)
	while #auditMemory > ServerConfig.AuditMemoryLimit do
		table.remove(auditMemory, 1)
	end
	auditDirty = auditDirty + 1
	return entry
end

function Security.AuditEntries(limit)
	local list = {}
	local count = 0
	for index = #auditMemory, 1, -1 do
		table.insert(list, auditMemory[index])
		count = count + 1
		if limit and count >= limit then
			break
		end
	end
	return list
end

function Security.FlushAudit()
	local dataStore = store()
	if not dataStore or auditDirty == 0 then
		return
	end
	local ok, err = pcall(function()
		local existing = dataStore:GetAsync(ServerConfig.AuditStoreKey)
		local log = type(existing) == "table" and existing or {}
		for _, entry in ipairs(auditMemory) do
			table.insert(log, entry)
		end
		while #log > ServerConfig.AuditDiskLimit do
			table.remove(log, 1)
		end
		dataStore:SetAsync(ServerConfig.AuditStoreKey, log)
	end)
	if ok then
		auditDirty = 0
	else
		warn("[OpenLate] audit flush failed: " .. tostring(err))
	end
end

-- ---------------------------------------------------------------- wiring ----

function Security.Init()
	-- The Owner is recognized from the numeric UserId on every join, before any
	-- other system runs, so a staff record can never shadow them.
	Players.PlayerAdded:Connect(function(player)
		if player.UserId == ServerConfig.OwnerUserId then
			Security.Audit(player, "owner.session", nil, "ok", "recognized by UserId")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		buckets[player.UserId] = nil
	end)
	RunService.Heartbeat:Connect(function()
		if auditDirty >= 20 then
			task.spawn(Security.FlushAudit)
		end
	end)
	game:BindToClose(function()
		Security.FlushAudit()
	end)
	return true
end

return Security
