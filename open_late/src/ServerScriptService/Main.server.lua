--[[
	Main.server.lua
	Boot order matters here, and it is the order the systems depend on:

	  Net            every remote exists before anything might fire one
	  Security       roles and the audit trail, before anyone can act
	  Staff          the roster, so the Owner's staff are known on join
	  PlayerData     profiles, so later services can read them
	  GamePass       verified ownership, once profiles exist
	  Shift          the clock the rest of the night hangs from
	  Economy        stations and rewards
	  Events         world state and random nights
	  Customers      spawned against the shift and the difficulty
	  Admin          the Control Center, last, because it drives everything above

	Every service is started inside a pcall: one broken subsystem must not take
	the store offline, and the failure is written to the audit log rather than
	swallowed.
]]

local ServerScriptService = game:GetService("ServerScriptService")

local Services = script.Parent.Services
local Security = require(Services.SecurityService)

local function step(name, module)
	local ok, result = pcall(function()
		local loaded = require(module)
		if type(loaded.Init) == "function" then
			return loaded.Init()
		end
		return true
	end)
	if not ok then
		warn(("[OpenLate] %s failed to start: %s"):format(name, tostring(result)))
		pcall(function()
			Security.Audit(nil, "boot." .. name, nil, "error", tostring(result))
		end)
		return false
	end
	return true
end

local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
Net.Init()

local order = {
	{ "Security", Services.SecurityService },
	{ "Staff", Services.StaffService },
	{ "PlayerData", Services.PlayerDataService },
	{ "GamePass", Services.GamePassService },
	{ "Shift", Services.ShiftService },
	{ "Economy", Services.EconomyService },
	{ "Missions", Services.MissionService },
	{ "Achievements", Services.AchievementService },
	{ "Events", Services.EventService },
	{ "Customers", Services.CustomerService },
	{ "Admin", Services.AdminService },
	{ "Commands", Services.ChatCommands },
	{ "Requests", Services.RequestService },
}

local started = 0
for _, entry in ipairs(order) do
	if step(entry[1], entry[2]) then
		started = started + 1
	end
end

print(("[OpenLate] %d/%d services online — %s"):format(started, #order, game.Name))
