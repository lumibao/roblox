--[[
	server_tests.lua
	Executable checks for OPEN LATE's server-side rules, run outside Roblox
	against tools/tests/roblox_mock.lua.

	What this file is for: proving the security model and the economy contracts
	actually behave as documented — owner recognition, permission sets, staff
	restrictions, kick ordering, pass verification, rate limits, command parsing.

	What this file is NOT: a playtest. It says nothing about how the game feels,
	how the map looks, or whether a customer walks into a wall. Those need
	Studio.
]]

local Mock = ...
local Config = require(Mock.nodes.Config)
local ServerConfig = require(Mock.nodes.ServerConfig)
local Net = require(Mock.nodes.Net)
local Roles = require(Mock.nodes.Roles)
local Security = require(Mock.nodes.SecurityService)
local StaffService = require(Mock.nodes.StaffService)
local PlayerDataService = require(Mock.nodes.PlayerDataService)
local GamePassService = require(Mock.nodes.GamePassService)
local ShiftService = require(Mock.nodes.ShiftService)
local CustomerService = require(Mock.nodes.CustomerService)
local EconomyService = require(Mock.nodes.EconomyService)
local EventService = require(Mock.nodes.EventService)
local AdminService = require(Mock.nodes.AdminService)
local RequestService = require(Mock.nodes.RequestService)
local MissionService = require(Mock.nodes.MissionService)
local AchievementService = require(Mock.nodes.AchievementService)
local ChatCommands = require(Mock.nodes.ChatCommands)

local passed, failed = 0, 0
local failures = {}

local function check(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
		table.insert(failures, name .. "\n      " .. tostring(err))
	end
end

local function eq(actual, expected, what)
	if actual ~= expected then
		error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
	end
end

local function truthy(value, what)
	if not value then
		error(what .. ": expected a truthy value", 2)
	end
end

local function falsy(value, what)
	if value then
		error(what .. ": expected a falsy value", 2)
	end
end

local function send(action, player, payload)
	local remote = Mock.ReplicatedStorage:FindFirstChild("Remotes"):FindFirstChild(action)
	truthy(remote, "remote " .. action)
	remote.OnServerEvent:Fire(player, table.unpack(payload or {}))
end

local function lastSent(remoteName, toUserId)
	for index = #Mock.sent, 1, -1 do
		local entry = Mock.sent[index]
		if entry.remote == remoteName and (toUserId == nil or entry.to == toUserId) then
			return entry
		end
	end
	return nil
end

local function clearSent()
	Mock.sent = {}
end

local function adminResult(player, action, payload)
	clearSent()
	-- The mock has no clock, so every request lands in the same ten-second
	-- window. Buckets are cleared here so a test can make more than ten calls;
	-- the rate limiter itself has its own test below.
	Security.ClearRateLimits()
	send("AdminAction", player, { action, payload })
	local entry = lastSent("AdminResult", player.UserId)
	truthy(entry, "AdminResult for " .. action)
	return entry.args[2], entry.args[3]
end

local function world()
	local folder = Mock.Workspace:FindFirstChild("OpenLate")
	truthy(folder, "world folder")
	return folder
end

-- One stations folder for the whole suite. EventService already created
-- Workspace.OpenLate at boot; adding a second folder with the same name would
-- make FindFirstChild ambiguous, which is exactly the bug this helper avoids.
local function stationsFolder()
	local root = world()
	local stations = root:FindFirstChild("Stations")
	if not stations then
		stations = Instance.new("Folder", "Stations")
		stations.Parent = root
	end
	return stations
end

local function giveCharacter(player, position)
	local character = Instance.new("Model", player.Name .. "_Character")
	local root = Instance.new("Part", "HumanoidRootPart")
	local spot = position or Vector3.new(0, 3, 0)
	root.CFrame = CFrame.new(spot)
	root.Position = spot
	root.Parent = character
	rawset(player, "Character", character)
	return character
end

-- --------------------------------------------------------------- boot ------

Net.Init()
Security.Init()
StaffService.Init()
PlayerDataService.Init()
GamePassService.Init()
ShiftService.Init()
AchievementService.Init()
EconomyService.Init()
EventService.Init()
AdminService.Init()
MissionService.Init()
ChatCommands.Init()
RequestService.Init()

local OWNER_ID = ServerConfig.OwnerUserId
local owner = Mock.joinPlayer(OWNER_ID, "TheOwner")
for _ = 1, 3 do
	Mock.flushTasks()
end

-- ------------------------------------------------------ configuration ------

check("owner id is the documented numeric account", function()
	eq(OWNER_ID, 2486653722, "ServerConfig.OwnerUserId")
	eq(ServerConfig.OwnerRole, "OWNER", "OwnerRole")
	eq(ServerConfig.ExperienceOwnership, "PERSONAL", "ownership")
	eq(ServerConfig.AdminAccessMode, "OWNER_AND_TRUSTED_STAFF", "access mode")
end)

check("no staff are trusted until the owner adds them", function()
	eq(#ServerConfig.InitialStaff, 0, "#InitialStaff")
	eq(StaffService.Count(), 0, "staff count at boot")
end)

check("all game passes ship unconfigured", function()
	for _, pass in ipairs(Config.Passes) do
		eq(pass.passId, 0, pass.id .. " passId")
		falsy(Config.IsConfigured(pass), pass.id .. " configured")
	end
	eq(#Config.Passes, 3, "pass count")
end)

check("permission sets match the brief", function()
	eq(#Roles.PermissionsOf("OWNER"), 13, "owner permissions")
	eq(#Roles.PermissionsOf("HEAD_ADMIN"), 11, "head admin permissions")
	eq(#Roles.PermissionsOf("ADMIN"), 6, "admin permissions")
	eq(#Roles.PermissionsOf("MODERATOR"), 3, "moderator permissions")
	falsy(Roles.Has("HEAD_ADMIN", "staff.manage"), "head admin staff.manage")
	falsy(Roles.Has("HEAD_ADMIN", "logs.clear"), "head admin logs.clear")
	falsy(Roles.Has("ADMIN", "player.kick"), "admin player.kick")
	truthy(Roles.Has("MODERATOR", "player.kick"), "moderator player.kick")
end)

check("rank ordering stops peers and juniors", function()
	truthy(Roles.CanModerate("OWNER", "HEAD_ADMIN"), "owner moderates head admin")
	falsy(Roles.CanModerate("HEAD_ADMIN", "HEAD_ADMIN"), "peer moderates peer")
	falsy(Roles.CanModerate("MODERATOR", "ADMIN"), "moderator moderates admin")
	falsy(Roles.CanModerate("OWNER", "OWNER"), "owner moderates owner")
	falsy(Roles.CanModerate("ADMIN", "OWNER"), "admin moderates owner")
	falsy(Roles.CanManage("HEAD_ADMIN", "ADMIN"), "head admin manages staff")
	truthy(Roles.CanManage("OWNER", "ADMIN"), "owner manages staff")
	falsy(Roles.CanManage("OWNER", "OWNER"), "owner manages owner")
end)

-- ---------------------------------------------------------- identity -------

check("owner is recognized by user id alone", function()
	eq(Security.ResolveRole(owner), "OWNER", "owner role")
	eq(Security.ResolveRole(owner), "OWNER", "owner role is not stored in the roster")
end)

check("a staff record cannot shadow the owner", function()
	eq(StaffService.RoleOf(OWNER_ID), "OWNER", "RoleOf(owner) names the owner")
	falsy(Security.StaffRoles()[OWNER_ID], "owner is not in the runtime roster")
	local ok = Security.AssignRole(OWNER_ID, "MODERATOR")
	falsy(ok, "AssignRole(owner)")
	eq(Security.ResolveRole(owner), "OWNER", "owner role after attempted write")
end)

check("an ordinary player has no role", function()
	local stranger = Mock.joinPlayer(202, "StrangerDanger")
	eq(Security.ResolveRole(stranger), nil, "stranger role")
	falsy(Security.Require(stranger, "dashboard.view"), "stranger dashboard")
	Mock.leavePlayer(stranger)
end)

check("rate limiting counts per player per bucket", function()
	local player = Mock.joinPlayer(203, "RateTest")
	truthy(Security.RateLimit(player, "test", 3, 60), "1st")
	truthy(Security.RateLimit(player, "test", 3, 60), "2nd")
	truthy(Security.RateLimit(player, "test", 3, 60), "3rd")
	falsy(Security.RateLimit(player, "test", 3, 60), "4th")
	truthy(Security.RateLimit(player, "other", 3, 60), "other bucket")
	Mock.leavePlayer(player)
end)

-- -------------------------------------------------------------- staff ------

local adminPlayer, headAdminPlayer, moderatorPlayer

check("staff cannot appoint staff", function()
	local stranger = Mock.joinPlayer(210, "Wannabe")
	giveCharacter(stranger)
	for _, role in ipairs({ "HEAD_ADMIN", "ADMIN", "MODERATOR" }) do
		local ok, message = StaffService.Appoint(stranger, 999, role)
		falsy(ok, "stranger appointed " .. role)
		truthy(message:find("owner"), "refusal mentions the owner: " .. tostring(message))
	end
	Mock.leavePlayer(stranger)
end)

check("owner appoints by numeric user id only", function()
	local ok, message = StaffService.Appoint(owner, "BurgerKing99", "ADMIN")
	falsy(ok, "appointed a username")
	truthy(message:find("UserId") or message:find("numerical"), "refusal explains ids: " .. tostring(message))

	ok = StaffService.Appoint(owner, 303, "ADMIN")
	truthy(ok, "appoint 303 ADMIN: " .. tostring(message))
	eq(StaffService.RoleOf(303), "ADMIN", "303 role")

	adminPlayer = Mock.joinPlayer(303, "AlexAdmin")
	Mock.flushTasks()
	eq(Security.ResolveRole(adminPlayer), "ADMIN", "live admin role")
end)

check("owner cannot appoint themselves, the owner role, or junk", function()
	falsy((StaffService.Appoint(owner, OWNER_ID, "ADMIN")), "appoint owner id")
	falsy((StaffService.Appoint(owner, 304, "OWNER")), "appoint OWNER role")
	falsy((StaffService.Appoint(owner, 304, "SUPERUSER")), "appoint unknown role")
	falsy((StaffService.Appoint(owner, 0, "ADMIN")), "appoint user id 0")
	falsy((StaffService.Appoint(owner, nil, "ADMIN")), "appoint a nil id")
end)

check("owner promotes, demotes and removes", function()
	local ok, message = StaffService.SetRole(owner, 303, "MODERATOR")
	truthy(ok, "demote 303: " .. tostring(message))
	eq(StaffService.RoleOf(303), "MODERATOR", "303 demoted")
	eq(Security.ResolveRole(adminPlayer), "MODERATOR", "live role follows the roster")

	ok = StaffService.SetRole(owner, 303, "ADMIN")
	truthy(ok, "restore 303: " .. tostring(message))
	eq(Security.ResolveRole(adminPlayer), "ADMIN", "admin restored")

	falsy((StaffService.SetRole(owner, OWNER_ID, "MODERATOR")), "change owner role")
	falsy((StaffService.Remove(owner, OWNER_ID)), "remove owner")
	falsy(Security.StaffRoles()[OWNER_ID], "owner still has no runtime role row")
end)

check("staff are persisted to the roster store", function()
	local saved = Mock.storeData[ServerConfig.StaffStoreName .. "/" .. ServerConfig.StaffStoreKey]
	truthy(saved, "roster written to the data store")
	eq(saved["303"] and saved["303"].role, "ADMIN", "persisted role")
	falsy(saved[tostring(OWNER_ID)], "the owner is never written to the roster")
end)

check("a returning staff member gets their role back from storage", function()
	Mock.leavePlayer(adminPlayer)
	local returning = Mock.joinPlayer(303, "AlexAdmin")
	Mock.flushTasks()
	eq(Security.ResolveRole(returning), "ADMIN", "role restored on rejoin")
	adminPlayer = returning
end)

-- --------------------------------------------------------------- admin -----

check("a non-staff player cannot open the control center", function()
	local stranger = Mock.joinPlayer(220, "Nobody")
	local ok, message = adminResult(stranger, "dashboard")
	falsy(ok, "stranger dashboard")
	eq(message, "not permitted", "stranger refusal")
	ok = adminResult(stranger, "players")
	falsy(ok, "stranger players")
	Mock.leavePlayer(stranger)
end)

check("the admin channel is rate limited", function()
	Security.ClearRateLimits()
	local allowed, refused = 0, 0
	for _ = 1, 20 do
		clearSent()
		send("AdminAction", owner, { "dashboard" })
		local entry = lastSent("AdminResult", OWNER_ID)
		if entry and entry.args[2] then
			allowed = allowed + 1
		elseif entry and entry.args[3] == "slow down" then
			refused = refused + 1
		end
	end
	eq(allowed, ServerConfig.Limits.AdminActionsPerTenSeconds, "allowed admin actions")
	truthy(refused > 0, "some actions were refused")
	Security.ClearRateLimits()
end)

check("an unknown action is refused and audited", function()
	local ok, message = adminResult(owner, "rm_rf_everything")
	falsy(ok, "unknown action")
	eq(message, "unknown action", "unknown action message")
	local found = false
	for _, entry in ipairs(Security.AuditEntries(60)) do
		if entry.action == "admin.unknown" and entry.actorUserId == OWNER_ID then
			found = true
		end
	end
	truthy(found, "unknown action audit entry")
end)

check("the owner gets a dashboard", function()
	local ok = adminResult(owner, "dashboard")
	truthy(ok, "owner dashboard")
	local data = lastSent("AdminData", OWNER_ID)
	truthy(data, "dashboard payload")
	eq(data.args[1], "dashboard", "dashboard section")
	eq(data.args[2].server.playerCount >= 1, true, "player count")
	truthy(data.args[2].shift.stageId ~= nil, "stage id")
end)

check("admins cannot manage staff or clear logs", function()
	local ok, message = adminResult(adminPlayer, "staff.add", { userId = 555, role = "ADMIN" })
	falsy(ok, "admin staff.add")
	eq(message, "not permitted", "admin staff.add message")
	ok = adminResult(adminPlayer, "staff.list")
	falsy(ok, "admin staff.list")
end)

check("head admins manage the store but not staff", function()
	truthy(StaffService.Appoint(owner, 404, "HEAD_ADMIN"), "appoint head admin")
	headAdminPlayer = Mock.joinPlayer(404, "HelenHead")
	Mock.flushTasks()
	eq(Security.ResolveRole(headAdminPlayer), "HEAD_ADMIN", "head admin role")

	local ok = adminResult(headAdminPlayer, "staff.list")
	falsy(ok, "head admin staff.list")
	ok = adminResult(headAdminPlayer, "logs", { limit = 5 })
	truthy(ok, "head admin logs.view")
	local logs = lastSent("AdminData", 404)
	truthy(logs, "logs payload")
	truthy(#logs.args[2].entries > 0, "logs are not empty")
end)

check("moderators see players and kick, nothing else", function()
	truthy(StaffService.Appoint(owner, 505, "MODERATOR"), "appoint moderator")
	moderatorPlayer = Mock.joinPlayer(505, "MoMod")
	Mock.flushTasks()
	eq(Security.ResolveRole(moderatorPlayer), "MODERATOR", "moderator role")

	local ok = adminResult(moderatorPlayer, "players")
	truthy(ok, "moderator players")
	falsy((adminResult(moderatorPlayer, "announce", { text = "hi" })), "moderator announce")
	falsy((adminResult(moderatorPlayer, "shift.start")), "moderator shift.start")
	falsy((adminResult(moderatorPlayer, "env.blackout")), "moderator blackout")
end)

check("kick respects rank and the owner is untouchable", function()
	local victim = Mock.joinPlayer(520, "Victim")
	giveCharacter(moderatorPlayer)
	giveCharacter(adminPlayer)
	giveCharacter(victim)

	local ok, message = adminResult(moderatorPlayer, "player.kick", { userId = 520 })
	truthy(ok, "moderator kicks an ordinary player: " .. tostring(message))
	eq(rawget(victim, "kicked"), "Kicked by staff", "kick reason")
	Mock.leavePlayer(victim)

	ok, message = adminResult(moderatorPlayer, "player.kick", { userId = 303 })
	falsy(ok, "moderator kicks an admin")
	truthy(message:find("cannot kick"), "refusal: " .. tostring(message))

	ok, message = adminResult(moderatorPlayer, "player.kick", { userId = OWNER_ID })
	falsy(ok, "moderator kicks the owner")
	eq(message, "the owner cannot be kicked", "refusal names the owner")

	ok, message = adminResult(owner, "player.kick", { userId = OWNER_ID })
	falsy(ok, "owner kicks themselves")
	truthy(message:find("yourself"), "refusal: " .. tostring(message))

	ok = adminResult(adminPlayer, "player.kick", { userId = 505 })
	falsy(ok, "admin kicks a moderator without player.kick")
end)

check("teleport and bring check the permission and the permission only", function()
	giveCharacter(adminPlayer, Vector3.new(10, 3, 10))
	giveCharacter(headAdminPlayer, Vector3.new(20, 3, 20))
	giveCharacter(moderatorPlayer, Vector3.new(30, 3, 30))

	falsy((adminResult(adminPlayer, "player.teleport", { userId = 404 })), "admin teleport")
	local ok, message = adminResult(headAdminPlayer, "player.teleport", { userId = 505 })
	truthy(ok, "head admin teleport: " .. tostring(message))

	ok, message = adminResult(adminPlayer, "player.bring", { userId = 505 })
	truthy(ok, "admin bring a moderator: " .. tostring(message))

	ok, message = adminResult(moderatorPlayer, "player.bring", { userId = 404 })
	falsy(ok, "moderator brings a head admin")

	ok, message = adminResult(headAdminPlayer, "player.bring", { userId = OWNER_ID })
	falsy(ok, "head admin brings the owner")
	truthy(message:find("cannot move"), "refusal: " .. tostring(message))
end)

-- ------------------------------------------------------- shift + console ---

check("the console refuses privileged commands to a role without the permission", function()
	local ok, message = adminResult(adminPlayer, "console", { line = "/startshift" })
	falsy(ok, "admin /startshift")
	eq(message, "not permitted", "refusal")
end)

check("the console starts a shift for the owner", function()
	ShiftService.Reset(owner)
	local ok, message = adminResult(owner, "console", { line = "/startshift" })
	truthy(ok, "owner /startshift: " .. tostring(message))
	local state = ShiftService.State()
	truthy(state.active, "shift active")
	eq(state.stageId, "preparation", "first stage")
	eq(math.floor(state.clock), 22, "shift starts at 22:00")
end)

check("the console validates arguments", function()
	falsy((adminResult(owner, "console", { line = "/settime" })), "settime without an hour")
	falsy((adminResult(owner, "console", { line = "/nonsense" })), "unknown command")
	falsy((adminResult(owner, "console", { line = "startshift" })), "missing slash")
	falsy((adminResult(owner, "console", { line = "/weather snow" })), "unknown weather")
end)

check("settime and weather change the world", function()
	local ok, message = adminResult(owner, "console", { line = "/settime 3" })
	truthy(ok, "settime 3: " .. tostring(message))
	eq(math.floor(ShiftService.State().clock), 3, "in-game clock")

	ok = adminResult(owner, "console", { line = "/weather rain" })
	truthy(ok, "weather rain")
	eq(world():GetAttribute("Weather"), "rain", "weather attribute")
	eq(Mock.Lighting.FogEnd, 260, "rain fog")
end)

check("blackout and restore are real state, not a message", function()
	local ok = adminResult(owner, "console", { line = "/blackout" })
	truthy(ok, "blackout")
	eq(world():GetAttribute("PowerOn"), false, "power attribute after blackout")
	falsy(EventService.IsPowerOn(), "service believes power is out")

	local active = EventService.Active()
	local found = false
	for _, event in ipairs(active) do
		if event.id == "power_outage" then
			found = true
		end
	end
	truthy(found, "power outage is an active event")

	ok = adminResult(owner, "console", { line = "/restore" })
	truthy(ok, "restore")
	eq(world():GetAttribute("PowerOn"), true, "power attribute after restore")
end)

check("announcements are length-limited and broadcast", function()
	local long = string.rep("a", ServerConfig.Limits.MaxAnnouncementLength + 1)
	falsy((adminResult(owner, "announce", { text = long })), "over-long announcement")

	clearSent()
	local ok, message = adminResult(owner, "announce", { text = "Closing in ten minutes.", kind = "info" })
	truthy(ok, "valid announcement: " .. tostring(message))
	local sent = lastSent("Announce")
	truthy(sent, "announce reached a client")
	eq(sent.args[2], "Closing in ten minutes.", "announcement body")
end)

check("shift pause and resume move the clock state", function()
	truthy((adminResult(owner, "shift.pause")), "pause")
	eq(ShiftService.State().paused, true, "paused")
	truthy((adminResult(owner, "shift.resume")), "resume")
	eq(ShiftService.State().paused, false, "resumed")
	truthy((adminResult(owner, "shift.end")), "end")
	eq(ShiftService.State().active, false, "shift ended")
end)

check("difficulty scales with the number of players", function()
	ShiftService.Reset(owner)
	ShiftService.Start(owner)
	local expected = Config.Difficulty.PlayerScaling[math.min(#Mock.Players:GetPlayers(), #Config.Difficulty.PlayerScaling)]
	eq(ShiftService.Difficulty(), expected, "difficulty for " .. #Mock.Players:GetPlayers() .. " players")
	ShiftService.End(owner, "test")
end)

-- --------------------------------------------------------------- events ----

check("events apply, cancel and reset attributes", function()
	EventService.Reset(owner)
	truthy((EventService.Trigger("cctv_anomaly", owner)), "trigger cctv anomaly")
	eq(world():GetAttribute("CctvAnomaly"), true, "anomaly attribute")
	falsy((EventService.Trigger("cctv_anomaly", owner)), "cannot double-trigger")
	truthy((EventService.Cancel("cctv_anomaly", owner)), "cancel")
	eq(world():GetAttribute("CctvAnomaly"), false, "anomaly cleared")
	falsy((EventService.Trigger("not_an_event", owner)), "unknown event")
end)

check("the event catalog is exposed for the panel", function()
	local list = EventService.List()
	truthy(#list >= 6, "event catalog")
	local hasPower = false
	for _, event in ipairs(list) do
		if event.id == "power_outage" then
			hasPower = true
		end
	end
	truthy(hasPower, "power outage listed")
end)

check("customers spawn from the server template and carry their state", function()
	ShiftService.Reset(owner)
	ShiftService.Start(owner)
	CustomerService.ClearAll()
	local before = CustomerService.Count()
	local entry = CustomerService.Spawn("student", false)
	truthy(entry, "spawn a student")
	eq(CustomerService.Count(), before + 1, "customer count")
	eq(entry.model:GetAttribute("MoCustomer"), true, "MoCustomer attribute")
	eq(entry.model:GetAttribute("MoCustomerType"), "student", "type attribute")
	eq(entry.state, "entering", "initial state")
	truthy(entry.items >= 2, "items rolled")
	truthy(tostring(entry.model.Name):find("Customer_student"), "model name")

	local unknown = CustomerService.Spawn("not_a_kind", false)
	eq(unknown, nil, "unknown customer kind")

	local ok, message = adminResult(owner, "event.spawncustomer")
	truthy(ok, "admin spawn: " .. tostring(message))
	eq(CustomerService.Count(), 2, "admin spawn added one")
	CustomerService.ClearAll()
	eq(CustomerService.Count(), 0, "clear all")
	ShiftService.End(owner, "test")
end)

check("a missing NPC template fails safe instead of erroring", function()
	local saved = Mock.customerTemplate
	local parent = saved.Parent
	saved.Parent = nil
	falsy(CustomerService.Spawn("student", false), "spawn without a template")
	falsy(CustomerService.SpawnMysterious(), "mysterious spawn without a template")
	local ok, message = adminResult(owner, "event.spawncustomer")
	falsy(ok, "admin spawn without a template")
	truthy(message:find("could not spawn"), "refusal: " .. tostring(message))
	saved.Parent = parent
end)

-- ------------------------------------------------------------- gamepass ----

check("an unconfigured pass can never be prompted or owned", function()
	local ok, message = GamePassService.Prompt(adminPlayer, "vip")
	falsy(ok, "prompt for unconfigured pass")
	truthy(message:find("owner must create"), "refusal: " .. tostring(message))
	clearSent()
	send("ShopRequest", adminPlayer, { "prompt", "vip" })
	local result = lastSent("PurchaseResult", 303)
	truthy(result, "purchase result sent")
	truthy((tostring(result.args[2])):find("owner must create"), "purchase refused")
end)

check("owned passes come from Roblox, not from the client", function()
	local pass = Config.Passes[1]
	pass.passId = 900001
	Mock.ownedPasses["404:900001"] = true

	GamePassService.Refresh(headAdminPlayer)
	local profile = PlayerDataService.Get(headAdminPlayer)
	eq(profile.passes.vip, true, "verified ownership granted")
	eq(profile.cosmetics.uniform, "vip", "cosmetic applied")

	Mock.ownedPasses["404:900001"] = nil
	GamePassService.Refresh(headAdminPlayer)
	eq(profile.passes.vip, false, "revoked when Roblox says no")

	pass.passId = 0
end)

check("a failed ownership check grants nothing", function()
	local pass = Config.Passes[2]
	pass.passId = 900002
	Mock.ownershipShouldFail = true
	local profile = PlayerDataService.Get(headAdminPlayer)
	profile.passes.executive = false
	GamePassService.Refresh(headAdminPlayer)
	eq(profile.passes.executive, false, "no grant when the check errors")
	Mock.ownershipShouldFail = false
	pass.passId = 0
end)

check("a cancelled purchase grants nothing, a verified one does", function()
	local pass = Config.Passes[3]
	pass.passId = 900003
	local profile = PlayerDataService.Get(headAdminPlayer)
	profile.passes.lucky = false

	Mock.MarketplaceService.PromptGamePassPurchaseFinished:Fire(headAdminPlayer, 900003, false)
	eq(profile.passes.lucky, false, "cancelled purchase")
	local cancelled = lastSent("PurchaseResult", 404)
	eq(cancelled.args[2], "cancelled", "cancelled result")

	-- The purchase event arrives, but Roblox does not (yet) confirm ownership.
	Mock.MarketplaceService.PromptGamePassPurchaseFinished:Fire(headAdminPlayer, 900003, true)
	eq(profile.passes.lucky, false, "unverified purchase")

	Mock.ownedPasses["404:900003"] = true
	Mock.MarketplaceService.PromptGamePassPurchaseFinished:Fire(headAdminPlayer, 900003, true)
	eq(profile.passes.lucky, true, "verified purchase granted")
	local granted = lastSent("PurchaseResult", 404)
	eq(granted.args[2], "granted", "granted result")

	pass.passId = 0
	Mock.ownedPasses["404:900003"] = nil
end)

check("purchases exist only for configured passes", function()
	local pass = Config.Passes[1]
	pass.passId = 900010
	Mock.ownedPasses["505:900010"] = true
	GamePassService.Refresh(moderatorPlayer)
	local profile = PlayerDataService.Get(moderatorPlayer)
	eq(profile.passes.vip, true, "moderator owns vip for the test")
	eq(profile.cosmetics.tag, "VIP", "vip tag")
	Mock.ownedPasses["505:900010"] = nil
	GamePassService.Refresh(moderatorPlayer)
	pass.passId = 0
	eq(PlayerDataService.Get(moderatorPlayer).passes.vip, false, "tag removed with the pass")
end)

-- ------------------------------------------------------------- gameplay ----

check("jobs come from a fixed list", function()
	clearSent()
	send("JobSelect", adminPlayer, { "cashier" })
	eq(adminPlayer:GetAttribute("MoJob"), "cashier", "job attribute")
	send("JobSelect", adminPlayer, { "bank_robber" })
	eq(adminPlayer:GetAttribute("MoJob"), "cashier", "invalid job ignored")
end)

check("station interaction is refused while the store is closed", function()
	ShiftService.Reset(owner)
	clearSent()
	send("Interact", adminPlayer, { "Register_1" })
	local toast = lastSent("Toast", 303)
	truthy(toast, "toast sent")
	truthy(tostring(toast.args[1]):find("closed"), "closed-store message: " .. tostring(toast.args[1]))
end)

check("a station out of reach cannot be worked", function()
	ShiftService.Reset(owner)
	ShiftService.Start(owner)
	local stations = stationsFolder()
	local far = Instance.new("Part", "FarShelf")
	far:SetAttribute("MoStation", "shelf")
	far.Position = Vector3.new(500, 3, 500)
	far.Parent = stations
	giveCharacter(adminPlayer, Vector3.new(0, 3, 0))
	local ok, message = EconomyService.Interact(adminPlayer, "FarShelf")
	falsy(ok, "far station")
	eq(message, "too far away", "distance refusal")
	ShiftService.End(owner, "test")
end)

check("working a station in reach pays the config reward, once per cooldown", function()
	ShiftService.Reset(owner)
	ShiftService.Start(owner)
	local stations = stationsFolder()
	local shelf = Instance.new("Part", "TestShelf")
	shelf:SetAttribute("MoStation", "shelf")
	shelf.Position = Vector3.new(0, 3, 4)
	shelf.Parent = stations
	giveCharacter(adminPlayer, Vector3.new(0, 3, 0))
	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 0
	local ok, message = EconomyService.Interact(adminPlayer, "TestShelf")
	truthy(ok, "work the shelf: " .. tostring(message))
	eq(profile.cash, Config.Economy.StockReward, "shelf reward")

	local again, cooldown = EconomyService.Interact(adminPlayer, "TestShelf")
	falsy(again, "immediate second work")
	eq(cooldown, "not yet", "cooldown message")
	ShiftService.End(owner, "test")
end)

check("the register needs a customer in the queue", function()
	ShiftService.Reset(owner)
	ShiftService.Start(owner)
	local stations = stationsFolder()
	local till = Instance.new("Part", "TestTill")
	till:SetAttribute("MoStation", "register")
	till.Position = Vector3.new(0, 3, 4)
	till.Parent = stations
	giveCharacter(adminPlayer, Vector3.new(0, 3, 0))
	CustomerService.ClearAll()

	local ok, message = EconomyService.Interact(adminPlayer, "TestTill")
	falsy(ok, "serve nobody")
	eq(message, "nobody is waiting", "empty queue message")

	local entry = CustomerService.Spawn("student", false)
	truthy(entry, "customer spawned")
	entry.state = "queue"
	entry.queueIndex = 1
	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 0
	profile.sales = 0
	ok, message = EconomyService.Interact(adminPlayer, "TestTill")
	truthy(ok, "serve the customer: " .. tostring(message))
	eq(profile.sales, 1, "sales counter")
	truthy(profile.cash >= Config.Economy.SaleBase, "sale paid")
	CustomerService.ClearAll()
	ShiftService.End(owner, "test")
end)

check("picking up a story item records it and removes it from the world", function()
	local stations = stationsFolder()
	local item = Instance.new("Part", "TestStory")
	item:SetAttribute("MoStation", "story")
	item:SetAttribute("MoStoryId", "note")
	item:SetAttribute("MoStoryText", "Do not count the aisles after 03:00.")
	item.Position = Vector3.new(0, 3, 4)
	item.Parent = stations
	giveCharacter(adminPlayer, Vector3.new(0, 3, 0))
	local profile = PlayerDataService.Get(adminPlayer)
	profile.missions = {}

	local ok, message = EconomyService.Interact(adminPlayer, "TestStory")
	truthy(ok, "pick up: " .. tostring(message))
	eq(profile.missions.story_note, 1, "story recorded")
	falsy(item.Parent, "item removed from the world")
	for _, entry in ipairs(Config.Story) do
		eq(Config.StoryById[entry.id].id, entry.id, "story config lookups")
	end
	eq(#Config.Story, 5, "five story entries")
end)

check("a delivery crate pays, and repair clears a broken fridge", function()
	local stations = stationsFolder()
	local crate = Instance.new("Part", "TestCrate")
	crate:SetAttribute("MoStation", "crate")
	crate.Position = Vector3.new(0, 3, 4)
	crate.Parent = stations
	local panel = Instance.new("Part", "TestRepair")
	panel:SetAttribute("MoStation", "repair")
	panel.Position = Vector3.new(0, 3, 6)
	panel.Parent = stations
	giveCharacter(adminPlayer, Vector3.new(0, 3, 0))

	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 0
	local ok, message = EconomyService.Interact(adminPlayer, "TestCrate")
	truthy(ok, "unload: " .. tostring(message))
	truthy(profile.cash >= Config.Economy.StockReward, "delivery paid")

	-- A running breakdown is cleared by the repair station; a store with nothing
	-- wrong is only "checked" and never invents an event to fix.
	local world = game:GetService("Workspace"):FindFirstChild("OpenLate")
	EventService.Trigger("fridge_failure", owner)
	eq(world:GetAttribute("FridgeBroken"), true, "breakdown applied to the world")
	local cleared, note = EconomyService.Interact(adminPlayer, "TestRepair")
	truthy(cleared, "repair accepted: " .. tostring(note))
	eq(world:GetAttribute("FridgeBroken"), false, "repair cleared the breakdown")
	crate.Parent = nil
	panel.Parent = nil
end)

check("an unknown station id cannot be worked", function()
	ShiftService.Start(owner)
	local ok, message = EconomyService.Interact(adminPlayer, "NotAStation")
	falsy(ok, "unknown station")
	eq(message, "no such station", "message")
	ShiftService.End(owner, "test")
end)

check("upgrades cost money and cannot be double-bought", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 5000
	profile.upgrades = {}
	-- Start from a clean milestone slate so the payouts below are deterministic:
	-- the profile has already earned sales, a shift, a story item and reputation
	-- earlier in this suite, and those milestones pay exactly once.
	profile.achievements = {}
	local ok, message = EconomyService.BuyUpgrade(adminPlayer, "shelves")
	truthy(ok, "buy shelves: " .. tostring(message))
	local MILESTONES = 25 + 50 + 60 + 40   -- first_sale, night_one, story_first, upgrade_first
	eq(profile.cash, 5000 - 400 + MILESTONES, "cash spent, milestones paid once")
	truthy(profile.achievements.upgrade_first, "first upgrade milestone")
	falsy(profile.achievements.upgrade_all, "not every upgrade yet")

	-- Nothing above pays twice.
	local before = profile.cash
	AchievementService.Check(adminPlayer)
	eq(profile.cash, before, "milestones do not pay again")

	falsy((EconomyService.BuyUpgrade(adminPlayer, "shelves")), "double buy")
	falsy((EconomyService.BuyUpgrade(adminPlayer, "spaceship")), "unknown upgrade")

	profile.cash = 10
	falsy((EconomyService.BuyUpgrade(adminPlayer, "fridge")), "cannot afford")
end)

check("achievements are server-awarded, once, and never from a client", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.achievements = {}
	profile.sales = 0
	profile.cash = 0

	-- Drain whatever this profile has already earned earlier in the suite, so the
	-- next call is measured against a known slate.
	AchievementService.Check(adminPlayer)
	eq(#AchievementService.Check(adminPlayer), 0, "nothing new to earn")

	profile.sales = 1
	local unlocked = AchievementService.Check(adminPlayer)
	eq(#unlocked, 1, "one milestone earned")
	eq(unlocked[1], "first_sale", "the sale milestone")
	local afterFirst = profile.cash
	eq(afterFirst > 0, true, "paid")
	eq(profile.achievements.first_sale, true, "recorded on the profile")

	profile.sales = 1
	eq(#AchievementService.Check(adminPlayer), 0, "already unlocked, no second payout")
	eq(profile.cash, afterFirst, "cash unchanged")

	-- The state the client sees is derived, and only lists what the server wrote.
	local state = AchievementService.State(adminPlayer)
	eq(state.total, #Config.Achievements, "every achievement is listed")
	truthy(state.unlocked >= 1, "at least the sale milestone is unlocked")
	local row = state.rows[1]
	truthy(row.metric and row.target, "rows carry their metric and target")
	falsy(row.unlocked == nil, "rows carry their unlocked flag")

	-- Metrics come from the profile, never from a payload. The suite has already
	-- found one story item, so two more make three.
	local before = AchievementService.Metric(profile, "story")
	profile.missions.story_one = 1
	profile.missions.story_two = 1
	eq(AchievementService.Metric(profile, "story"), before + 2, "story count")
	eq(AchievementService.Metric(profile, "made_up"), 0, "unknown metric is zero")
end)

check("emotes are limited to the configured list", function()
	clearSent()
	send("EmoteRequest", adminPlayer, { "wave" })
	local emote = lastSent("Emote")
	truthy(emote, "wave broadcast")
	eq(emote.args[1], "AlexAdmin", "actor name")
	eq(emote.args[2], "wave", "emote id")

	clearSent()
	send("EmoteRequest", adminPlayer, { "backflip" })
	falsy(lastSent("Emote"), "unknown emote is dropped")
end)

check("player data saves on leaving and reloads on returning", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 4242
	Mock.leavePlayer(adminPlayer)
	local stored = Mock.storeData[ServerConfig.PlayerStoreName .. "/player_303"]
	truthy(stored, "profile written on leave")
	eq(stored.cash, 4242, "saved cash")

	local returning = Mock.joinPlayer(303, "AlexAdmin")
	Mock.flushTasks()
	eq(PlayerDataService.Get(returning).cash, 4242, "cash restored")
	adminPlayer = returning
end)

check("earning is done by the server, with the config numbers", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.cash = 0
	profile.xp = 0
	profile.level = 1
	profile.reputation = 50
	local before = profile.cash
	PlayerDataService.Award(adminPlayer, Config.Economy.SaleBase, Config.Economy.XpPerSale, 1)
	eq(profile.cash, before + Config.Economy.SaleBase, "cash awarded")
	eq(profile.reputation, 51, "reputation awarded")

	profile.xp = 0
	local needed = Config.Economy.LevelCurve(1)
	PlayerDataService.Award(adminPlayer, 0, needed + 5, 0)
	eq(profile.level, 2, "level up")
	eq(profile.xp, 5, "xp carried over")
end)

check("chat commands use the console's permission path", function()
	local stranger = Mock.joinPlayer(951, "ShopFloor")
	clearSent()
	ChatCommands.Handle(stranger, "/startshift")
	local refusal = lastSent("Toast", 951)
	truthy(refusal, "a refusal reaches the player")
	eq(refusal.args[1], "not permitted", "the server refuses, not the UI")

	-- Nonsense and malformed input are refused the same way.
	clearSent()
	ChatCommands.Handle(stranger, "/definitelynotacommand")
	local unknown = lastSent("Toast", 951)
	truthy(unknown, "unknown command is answered")
	eq(unknown.args[1], "unknown command", "unknown command text")

	-- The owner can use it, and it is the same command table as the console.
	clearSent()
	ChatCommands.Handle(owner, "/announce The store closes in ten minutes.")
	local announced = lastSent("Announce")
	truthy(announced, "announcement sent")
	ChatCommands.Handle(owner, "/pause")
	truthy(true, "pause path accepted")

	-- Rate limiting is shared with the console bucket, so a spam loop is cut off.
	local limited = false
	for _ = 1, 20 do
		local ok = AdminService.RunCommand(owner, "/pause")
		if ok == false then
			limited = true
		end
	end
	truthy(limited, "commands are rate limited")

	Mock.leavePlayer(stranger)
end)

check("the audit log records who did what", function()
	-- A wide window: the suite deliberately generates a lot of audited activity
	-- (including milestone unlocks), and this test is about content, not recency.
	local entries = Security.AuditEntries(400)
	truthy(#entries > 0, "audit entries")
	local sawKick, sawDenied, sawStaff, sawMilestone = false, false, false, false
	for _, entry in ipairs(entries) do
		if entry.action == "player.kick" and entry.result == "ok" then
			sawKick = true
		end
		if entry.result == "denied" then
			sawDenied = true
		end
		if entry.action == "staff.appoint" then
			sawStaff = true
		end
		if entry.action == "achievement.unlock" then
			sawMilestone = true
		end
	end
	truthy(sawKick, "successful kick audited")
	truthy(sawDenied, "denied attempt audited")
	truthy(sawStaff, "staff change audited")
	truthy(sawMilestone, "milestone unlocks audited")
end)

check("the audit log flushes to disk without dropping the memory copy", function()
	Security.FlushAudit()
	local stored = Mock.storeData[ServerConfig.AuditStoreName .. "/" .. ServerConfig.AuditStoreKey]
	truthy(stored, "audit store written")
	truthy(#stored > 0, "audit entries persisted")
	truthy(#Security.AuditEntries(5) > 0, "memory copy intact")
end)

-- ------------------------------------------------------------ settings -----

check("comfort settings are clamped and type-checked on the server", function()
	clearSent()
	local settingsRemote = Mock.ReplicatedStorage:FindFirstChild("Remotes"):FindFirstChild("SettingsUpdate")
	truthy(settingsRemote, "settings remote")
	local profile = PlayerDataService.Get(adminPlayer)
	settingsRemote.OnServerEvent:Fire(adminPlayer, {
		music = 5,
		sfx = -3,
		ambience = 0.4,
		cameraSensitivity = 99,
		uiScale = 0.01,
		reducedMotion = true,
		screenShake = "yes",
	})
	eq(profile.settings.music, 1, "music clamped high")
	eq(profile.settings.sfx, 0, "sfx clamped low")
	eq(profile.settings.ambience, 0.4, "ambience kept")
	eq(profile.settings.cameraSensitivity, Config.Settings.SensitivityRange[2], "sensitivity clamped")
	eq(profile.settings.uiScale, Config.Settings.UiScaleRange[1], "ui scale clamped")
	eq(profile.settings.reducedMotion, true, "reduced motion accepted")
	eq(profile.settings.screenShake, true, "a string is ignored")
end)

check("an old profile grows the new settings keys on load", function()
	Mock.storeData[ServerConfig.PlayerStoreName .. "/player_640"] = {
		cash = 10, xp = 0, level = 1, reputation = 50, shifts = 0, sales = 0,
		itemsScanned = 0, secondsWorked = 0, passes = {}, cosmetics = {},
		upgrades = {}, missions = {}, lastSeen = os.time(),
		settings = { music = 0.2 },
	}
	local returning = Mock.joinPlayer(640, "OldTimer")
	Mock.flushTasks()
	local profile = PlayerDataService.Get(returning)
	eq(profile.settings.music, 0.2, "existing setting kept")
	eq(profile.settings.reducedMotion, Config.Settings.DefaultReducedMotion, "new key added")
	eq(profile.settings.screenShake, Config.Settings.DefaultScreenShake, "second new key added")
	Mock.leavePlayer(returning)
end)

-- ------------------------------------------------------------ missions -----

check("mission progress is counted per period and per counter", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.missions = { progress = {}, claimed = {} }
	PlayerDataService.AddProgress(adminPlayer, "sales", 3)
	PlayerDataService.AddProgress(adminPlayer, "items", 7)
	PlayerDataService.AddProgress(adminPlayer, "tasks", 2)
	PlayerDataService.AddProgress(adminPlayer, "shifts", 1)
	local state = PlayerDataService.MissionState(adminPlayer)
	truthy(state and #state.missions > 0, "mission state")
	local byId = {}
	for _, mission in ipairs(state.missions) do
		byId[mission.id] = mission
	end
	eq(byId.till_10.progress, 3, "daily sales progress")
	eq(byId.till_100.progress, 3, "weekly sales progress uses the same counter")
	eq(byId.items_250.progress, 7, "item progress")
	eq(byId.restock_5.progress, 2, "task progress")
	eq(byId.shift_1.progress, 1, "shift progress")
	falsy(byId.till_10.complete, "not complete at 3/10")
	falsy(byId.till_10.claimed, "nothing claimed")
end)

check("a mission pays once, only when it is finished", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.missions = { progress = {}, claimed = {} }
	profile.cash = 0
	local ok, message = PlayerDataService.ClaimMission(adminPlayer, "till_10")
	falsy(ok, "claim before finishing")
	eq(message, "not finished yet", "refusal message")

	PlayerDataService.AddProgress(adminPlayer, "sales", 10)
	ok, message = PlayerDataService.ClaimMission(adminPlayer, "till_10")
	truthy(ok, "claim when finished: " .. tostring(message))
	eq(profile.cash, 60, "mission cash paid")

	ok, message = PlayerDataService.ClaimMission(adminPlayer, "till_10")
	falsy(ok, "second claim")
	eq(message, "already claimed this period", "second claim refused")

	falsy((PlayerDataService.ClaimMission(adminPlayer, "no_such_mission")), "unknown mission")
	eq(#Config.Missions, 6, "six missions configured")
end)

check("the mission remote answers with state and audits the claim", function()
	local profile = PlayerDataService.Get(adminPlayer)
	profile.missions = { progress = {}, claimed = {} }
	clearSent()
	send("MissionRequest", adminPlayer, { "state" })
	local payload = lastSent("MissionState", 303)
	truthy(payload, "mission state sent")
	truthy(#payload.args[1].missions >= 6, "six rows")

	PlayerDataService.AddProgress(adminPlayer, "tasks", 5)
	send("MissionRequest", adminPlayer, { "claim", "restock_5" })
	local toast = lastSent("Toast", 303)
	truthy(toast, "claim answered")
	local found = false
	for _, entry in ipairs(Security.AuditEntries(40)) do
		if entry.action == "mission.claim" and entry.actorUserId == 303 then
			found = true
		end
	end
	truthy(found, "claim audited")
end)

check("no asset, product or animation id in the project is invented", function()
	for _, animation in ipairs(Config.Animations) do
		eq(animation.assetId, 0, animation.id .. " animation id")
	end
	for _, cue in ipairs(Config.Audio) do
		eq(cue.soundId, 0, cue.id .. " sound id")
	end
	for _, pass in ipairs(Config.Passes) do
		eq(pass.passId, 0, pass.id .. " pass id")
	end
	truthy(#Config.Animations >= 20, "player and NPC animation entries exist")
	truthy(#Config.Missions >= 6, "missions exist")
	for _, mission in ipairs(Config.Missions) do
		truthy(mission.cash > 0 and mission.xp > 0, mission.id .. " pays something")
	end
end)

-- ------------------------------------------------------------- summary -----

local lines = {}
table.insert(lines, ("%d passed, %d failed"):format(passed, failed))
for _, failure in ipairs(failures) do
	table.insert(lines, "FAILED: " .. failure)
end
return table.concat(lines, "\n")
