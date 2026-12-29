--[[
	ServerConfig.lua
	The authoritative half of the configuration. This module lives in
	ServerScriptService, which is never replicated, so a client cannot read it,
	copy it, or edit it.

	THE OWNER IS AN ID. Not a name, not a display name, not a chat tag, not an
	attribute. Every privileged check in the experience resolves to
	`player.UserId == ServerConfig.OwnerUserId`.
]]

local ServerConfig = {}

-- The only account with unrestricted access. Change this line and nothing else
-- to hand the experience to a different personal account.
ServerConfig.OwnerUserId = 2486653722
ServerConfig.OwnerRole = "OWNER"
ServerConfig.ExperienceOwnership = "PERSONAL"
ServerConfig.AdminAccessMode = "OWNER_AND_TRUSTED_STAFF"

-- No staff are trusted on day one. The Owner adds UserIds from the panel, and
-- those appointments are stored in a server-only DataStore.
ServerConfig.InitialStaff = {}      -- { [userId] = "ROLE" } — intentionally empty

-- Where the staff roster and the audit log live.
ServerConfig.StaffStoreName = "OpenLate_Staff_v1"
ServerConfig.StaffStoreKey = "roster"
ServerConfig.AuditStoreName = "OpenLate_Audit_v1"
ServerConfig.AuditStoreKey = "log"
ServerConfig.PlayerStoreName = "OpenLate_Players_v1"

-- A short audit trail is kept in memory for the dashboard, a longer one on disk.
ServerConfig.AuditMemoryLimit = 120
ServerConfig.AuditDiskLimit = 400

-- Guard rails. Every one of these is a server-side number a client cannot change.
ServerConfig.Limits = {
	AdminActionsPerTenSeconds = 10,
	CommandsPerTenSeconds = 5,
	KicksPerFiveMinutes = 8,
	AnnounceCooldownSeconds = 20,
	EventCooldownSeconds = 45,
	MaxStaff = 40,
	MaxAnnouncementLength = 180,
	MaxConsoleLength = 120,
}

-- Pass ids live in the shared Config because clients need to read prices and
-- ownership. The *verification* is here, and it is the only place that grants.
ServerConfig.GrantOnVerifiedOwnershipOnly = true

return ServerConfig
