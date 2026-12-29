--[[
	StaffService.lua
	The trusted staff roster, its storage, and the four operations the Owner is
	allowed to perform on it. Every operation is owner-only, checks that the
	target is not the Owner, and is audited.

	Nothing here is reachable from a client except through AdminService, which
	re-checks the permission before calling in.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local ServerConfig = require(script.Parent.Parent.ServerConfig)
local Roles = require(script.Parent.Roles)
local Security = require(script.Parent.SecurityService)

local StaffService = {}

local roster = {}           -- [userId] = { role = "ADMIN", addedAt = os.time, addedBy = 0 }
local store = nil
local loaded = false

local function dataStore()
	if not store then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(ServerConfig.StaffStoreName)
		end)
		store = ok and result or nil
		if not ok then
			warn("[OpenLate] staff store unavailable: " .. tostring(result))
		end
	end
	return store
end

local function persist()
	local dataStore = dataStore()
	if not dataStore then
		return false, "storage unavailable"
	end
	local payload = {}
	for userId, entry in pairs(roster) do
		payload[tostring(userId)] = entry
	end
	local ok, err = pcall(function()
		dataStore:SetAsync(ServerConfig.StaffStoreKey, payload)
	end)
	if not ok then
		warn("[OpenLate] staff save failed: " .. tostring(err))
		return false, "save failed"
	end
	return true
end

local function applyRoster()
	-- Rebuild the runtime role table from storage, never from client state.
	for userId, role in pairs(Security.StaffRoles()) do
		Security.AssignRole(userId, nil)
	end
	for userId, entry in pairs(roster) do
		if Roles.IsKnown(entry.role) and entry.role ~= "OWNER" then
			Security.AssignRole(userId, entry.role)
		end
	end
end

function StaffService.Load()
	if loaded then
		return true
	end
	local dataStore = dataStore()
	if dataStore then
		local ok, result = pcall(function()
			return dataStore:GetAsync(ServerConfig.StaffStoreKey)
		end)
		if ok and type(result) == "table" then
			for key, entry in pairs(result) do
				local userId = tonumber(key)
				if userId and type(entry) == "table" and Roles.IsKnown(entry.role)
					and entry.role ~= "OWNER" then
					roster[userId] = {
						role = entry.role,
						addedAt = tonumber(entry.addedAt) or os.time(),
						addedBy = tonumber(entry.addedBy) or 0,
					}
				end
			end
		elseif not ok then
			warn("[OpenLate] staff load failed: " .. tostring(result))
		end
	end
	-- Owner-only initial configuration from ServerConfig (empty by default).
	for userId, role in pairs(ServerConfig.InitialStaff) do
		local numeric = tonumber(userId)
		if numeric and numeric ~= ServerConfig.OwnerUserId and Roles.IsAppointable(role) then
			roster[numeric] = { role = role, addedAt = os.time(), addedBy = ServerConfig.OwnerUserId }
		end
	end
	applyRoster()
	loaded = true
	return true
end

function StaffService.IsLoaded()
	return loaded
end

function StaffService.RoleOf(userId)
	if userId == ServerConfig.OwnerUserId then
		return "OWNER"
	end
	local entry = roster[userId]
	return entry and entry.role or nil
end

function StaffService.Count()
	local count = 0
	for _ in pairs(roster) do
		count = count + 1
	end
	return count
end

function StaffService.List()
	local list = {}
	for userId, entry in pairs(roster) do
		local player = Players:GetPlayerByUserId(userId)
		table.insert(list, {
			userId = userId,
			role = entry.role,
			addedAt = entry.addedAt,
			addedBy = entry.addedBy,
			online = player ~= nil,
			name = player and player.Name or ("UserId " .. tostring(userId)),
			permissions = Roles.PermissionsOf(entry.role),
		})
	end
	table.sort(list, function(a, b)
		return (Roles.Rank[a.role] or 0) > (Roles.Rank[b.role] or 0)
	end)
	return list
end

-- ------------------------------------------------------------ operations ----

local function ownerOnly(actor, action)
	local ok = Security.Require(actor, "staff.manage")
	if not ok then
		Security.Audit(actor, action, nil, "denied", "not owner")
		return false, "only the owner manages staff"
	end
	return true
end

function StaffService.Appoint(actor, targetUserId, role)
	local allowed, message = ownerOnly(actor, "staff.appoint")
	if not allowed then
		return false, message
	end
	targetUserId = tonumber(targetUserId)
	if not targetUserId or targetUserId <= 0 then
		return false, "a numerical UserId is required"
	end
	if targetUserId == ServerConfig.OwnerUserId then
		return false, "that account is the owner"
	end
	if targetUserId == actor.UserId then
		return false, "you cannot appoint yourself"
	end
	if not Roles.IsAppointable(role) then
		return false, "that role cannot be appointed"
	end
	if roster[targetUserId] then
		return false, "already on the staff list — change the role instead"
	end
	if StaffService.Count() >= ServerConfig.Limits.MaxStaff then
		return false, "staff limit reached"
	end
	roster[targetUserId] = { role = role, addedAt = os.time(), addedBy = actor.UserId }
	applyRoster()
	local saved, saveError = persist()
	Security.Audit(actor, "staff.appoint", Players:GetPlayerByUserId(targetUserId),
		saved and "ok" or "save-failed",
		("userId=%d role=%s %s"):format(targetUserId, role, saveError or ""))
	if not saved then
		return false, "appointed in memory, but saving failed"
	end
	return true, ("%d is now %s"):format(targetUserId, role)
end

function StaffService.Remove(actor, targetUserId)
	local allowed, message = ownerOnly(actor, "staff.remove")
	if not allowed then
		return false, message
	end
	targetUserId = tonumber(targetUserId)
	if not targetUserId then
		return false, "a numerical UserId is required"
	end
	if targetUserId == ServerConfig.OwnerUserId then
		return false, "the owner cannot be removed"
	end
	if not roster[targetUserId] then
		return false, "that UserId is not on the staff list"
	end
	local previous = roster[targetUserId].role
	roster[targetUserId] = nil
	applyRoster()
	local saved = persist()
	Security.Audit(actor, "staff.remove", Players:GetPlayerByUserId(targetUserId),
		saved and "ok" or "save-failed", ("userId=%d was=%s"):format(targetUserId, previous))
	return saved, saved and "removed" or "removed in memory, saving failed"
end

function StaffService.SetRole(actor, targetUserId, role)
	local allowed, message = ownerOnly(actor, "staff.changeRole")
	if not allowed then
		return false, message
	end
	targetUserId = tonumber(targetUserId)
	if not targetUserId then
		return false, "a numerical UserId is required"
	end
	if targetUserId == ServerConfig.OwnerUserId then
		return false, "the owner's role cannot be changed"
	end
	if not roster[targetUserId] then
		return false, "appoint them first"
	end
	if not Roles.IsAppointable(role) then
		return false, "that role cannot be assigned"
	end
	local previous = roster[targetUserId].role
	roster[targetUserId].role = role
	applyRoster()
	local saved = persist()
	Security.Audit(actor, "staff.setRole", Players:GetPlayerByUserId(targetUserId),
		saved and "ok" or "save-failed",
		("userId=%d from=%s to=%s"):format(targetUserId, previous, role))
	return saved, saved and ("role changed to " .. role) or "changed in memory, saving failed"
end

function StaffService.Init()
	StaffService.Load()
	-- Re-resolve a player's role when they join, in case the panel changed it
	-- while they were away.
	Players.PlayerAdded:Connect(function(player)
		local role = StaffService.RoleOf(player.UserId)
		if role then
			Security.AssignRole(player.UserId, role)
		end
	end)
	return true
end

return StaffService
