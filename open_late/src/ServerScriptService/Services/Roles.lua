--[[
	Roles.lua
	One table of permissions, one table of roles, one function that answers
	"may this role do this". Nothing else in the experience decides access.
]]

local Roles = {}

-- Canonical permissions. A permission is a string; an action declares the one it
-- needs and the server asks this module. There is no other path.
Roles.Permissions = {
	"dashboard.view",
	"player.view",
	"player.teleport",
	"player.bring",
	"player.kick",
	"shift.manage",
	"environment.manage",
	"event.manage",
	"announce.send",
	"staff.manage",
	"logs.view",
	"logs.clear",
	"console.command",
}

local ALL = {}
for _, permission in ipairs(Roles.Permissions) do
	ALL[permission] = true
end

-- Role -> permission set. Order matters only for display.
Roles.Sets = {
	OWNER = ALL,

	HEAD_ADMIN = {
		["dashboard.view"] = true,
		["player.view"] = true,
		["player.teleport"] = true,
		["player.bring"] = true,
		["player.kick"] = true,
		["shift.manage"] = true,
		["environment.manage"] = true,
		["event.manage"] = true,
		["announce.send"] = true,
		["logs.view"] = true,
		["console.command"] = true,
	},

	ADMIN = {
		["dashboard.view"] = true,
		["player.view"] = true,
		["player.bring"] = true,
		["event.manage"] = true,
		["announce.send"] = true,
		["console.command"] = true,
	},

	MODERATOR = {
		["dashboard.view"] = true,
		["player.view"] = true,
		["player.kick"] = true,
	},
}

-- Org chart, highest first. A role may never manage a role at or above itself,
-- and the Owner is above everything, including itself (the Owner is immutable).
Roles.Rank = {
	OWNER = 4,
	HEAD_ADMIN = 3,
	ADMIN = 2,
	MODERATOR = 1,
}

-- Which roles the Owner may appoint. Nobody may appoint OWNER: the Owner is the
-- account, not a role, and there is no second one.
Roles.Appointable = { "HEAD_ADMIN", "ADMIN", "MODERATOR" }

function Roles.IsKnown(role)
	return type(role) == "string" and Roles.Sets[role] ~= nil
end

function Roles.IsAppointable(role)
	for _, candidate in ipairs(Roles.Appointable) do
		if candidate == role then
			return true
		end
	end
	return false
end

function Roles.Has(role, permission)
	if not Roles.IsKnown(role) or type(permission) ~= "string" then
		return false
	end
	local set = Roles.Sets[role]
	if set == ALL then
		return ALL[permission] == true
	end
	return set[permission] == true
end

function Roles.PermissionsOf(role)
	local list = {}
	if not Roles.IsKnown(role) then
		return list
	end
	for _, permission in ipairs(Roles.Permissions) do
		if Roles.Has(role, permission) then
			table.insert(list, permission)
		end
	end
	return list
end

-- May `actorRole` perform staff management on `targetRole`?
-- Only the Owner manages staff, and the Owner is never a target.
function Roles.CanManage(actorRole, targetRole)
	if actorRole ~= "OWNER" then
		return false
	end
	if targetRole == "OWNER" then
		return false
	end
	return true
end

function Roles.CanModerate(actorRole, targetRole)
	if not Roles.IsKnown(actorRole) then
		return false
	end
	-- Nobody moderates the Owner. Nobody moderates their own rank or above.
	if targetRole == "OWNER" then
		return false
	end
	local actor = Roles.Rank[actorRole] or 0
	local target = Roles.Rank[targetRole] or 0
	return actor > target
end

return Roles
