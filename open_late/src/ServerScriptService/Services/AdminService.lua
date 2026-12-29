--[[
	AdminService.lua
	The Control Center's only door.

	A single remote, `AdminAction(action, payload)`. Every action in the dispatch
	table below declares the permission it needs, and every request goes through
	the same five steps:

	  1. is the payload the shape we expect (a table, bounded strings)?
	  2. is this player within their action rate limit?
	  3. is the action known?
	  4. does the player's *server-resolved* role hold the permission?
	  5. run it, answer the caller, and write an audit line.

	The client is never asked what role it has. It is told, for the purpose of
	drawing buttons, and that is all the reply is good for.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local ServerConfig = require(script.Parent.Parent.ServerConfig)
local Roles = require(script.Parent.Roles)
local Security = require(script.Parent.SecurityService)
local StaffService = require(script.Parent.StaffService)
local ShiftService = require(script.Parent.ShiftService)
local EventService = require(script.Parent.EventService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local AdminService = {}

local lastAnnounceAt = 0
local lastEventAt = 0

local function reply(player, action, ok, message)
	Net.FireClient(player, "AdminResult", action, ok == true, tostring(message or ""))
end

local function sendSection(player, section, data)
	Net.FireClient(player, "AdminData", section, data)
end

local function validText(value, maxLength)
	return type(value) == "string" and #value > 0 and #value <= (maxLength or 64)
end

local function resolveTarget(token)
	if type(token) == "number" then
		return Players:GetPlayerByUserId(token)
	end
	if type(token) ~= "string" then
		return nil
	end
	local asNumber = tonumber(token)
	if asNumber then
		return Players:GetPlayerByUserId(asNumber)
	end
	return Players:FindFirstChild(token)
end

-- World state (weather, power, event flags) lives on one folder so the client
-- has a single place to read, and so an event and a weather change cannot
-- disagree about where the truth is kept.
local function worldRoot()
	local world = Workspace:FindFirstChild("OpenLate")
	if not world then
		world = Instance.new("Folder")
		world.Name = "OpenLate"
		world.Parent = Workspace
	end
	return world
end

local function targetRoleOf(player)
	if not player then
		return nil
	end
	if player.UserId == ServerConfig.OwnerUserId then
		return "OWNER"
	end
	return StaffService.RoleOf(player.UserId)
end

-- ------------------------------------------------------------- data views ----

local function dashboard(actor)
	local hour = math.floor(ShiftService.State().clock or 0)
	local active = EventService.Active()
	return {
		server = {
			name = game.Name,
			playerCount = #Players:GetPlayers(),
			maxPlayers = Players.MaxPlayers,
			uptime = math.floor(workspace.DistributedGameTime),
			staffOnline = (function()
				local count = 0
				for _, other in ipairs(Players:GetPlayers()) do
					if Security.ResolveRole(other) then
						count = count + 1
					end
				end
				return count
			end)(),
		},
		shift = ShiftService.State(),
		clock = ("%02d:%02d"):format(hour, math.floor(((ShiftService.State().clock or 0) % 1) * 60)),
		weather = worldRoot():GetAttribute("Weather") or "clear",
		events = active,
		recent = Security.AuditEntries(8),
		ownerOnline = Players:GetPlayerByUserId(ServerConfig.OwnerUserId) ~= nil,
	}
end

local function playerList(actor)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local role = Security.ResolveRole(player)
		local profile = PlayerDataService.Get(player)
		table.insert(list, {
			userId = player.UserId,
			name = player.Name,
			displayName = player.DisplayName,
			role = role or "player",
			rank = Roles.Rank[role] or 0,
			level = profile and profile.level or 1,
			cash = profile and profile.cash or 0,
			reputation = profile and profile.reputation or 0,
			job = player:GetAttribute("MoJob") or "unassigned",
			shift = ShiftService.StageId(),
			allowedTarget = Roles.CanModerate(Security.ResolveRole(actor), role or "player"),
		})
	end
	table.sort(list, function(a, b)
		return a.rank > b.rank
	end)
	return { players = list }
end

-- --------------------------------------------------------------- actions ----

local ACTIONS = {}

local function action(name, permission, run)
	ACTIONS[name] = { permission = permission, run = run }
end

-- Dashboard and lists
action("dashboard", "dashboard.view", function(actor)
	sendSection(actor, "dashboard", dashboard(actor))
	return true, "dashboard"
end)

action("players", "player.view", function(actor)
	sendSection(actor, "players", playerList(actor))
	return true, "players"
end)

action("logs", "logs.view", function(actor, payload)
	local limit = math.clamp(tonumber(payload.limit) or 40, 1, ServerConfig.AuditMemoryLimit)
	sendSection(actor, "logs", { entries = Security.AuditEntries(limit) })
	return true, "logs"
end)

action("staff.list", "staff.manage", function(actor)
	sendSection(actor, "staff", {
		staff = StaffService.List(),
		roles = { "HEAD_ADMIN", "ADMIN", "MODERATOR" },
		ownerUserId = ServerConfig.OwnerUserId,
		permissions = Roles.Permissions,
		sets = Roles.Sets,
	})
	return true, "staff"
end)

-- Player moderation
action("player.teleport", "player.teleport", function(actor, payload)
	local target = resolveTarget(payload.userId)
	if not target then
		return false, "player not found"
	end
	local actorCharacter = actor.Character
	local targetCharacter = target.Character
	local actorRoot = actorCharacter and actorCharacter:FindFirstChild("HumanoidRootPart")
	local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
	if not (actorRoot and targetRoot) then
		return false, "one of you has no character"
	end
	actorRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 0, 4)
	return true, "teleported to " .. target.Name
end)

action("player.bring", "player.bring", function(actor, payload)
	local target = resolveTarget(payload.userId)
	if not target then
		return false, "player not found"
	end
	if not Roles.CanModerate(Security.ResolveRole(actor), targetRoleOf(target) or "player") then
		return false, "you cannot move that player"
	end
	local actorRoot = actor.Character and actor.Character:FindFirstChild("HumanoidRootPart")
	local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not (actorRoot and targetRoot) then
		return false, "one of you has no character"
	end
	targetRoot.CFrame = actorRoot.CFrame + Vector3.new(0, 0, 4)
	return true, target.Name .. " brought to you"
end)

action("player.kick", "player.kick", function(actor, payload)
	local target = resolveTarget(payload.userId)
	if not target then
		return false, "player not found"
	end
	if target.UserId == actor.UserId then
		return false, "you cannot kick yourself"
	end
	if target.UserId == ServerConfig.OwnerUserId then
		return false, "the owner cannot be kicked"
	end
	if not Roles.CanModerate(Security.ResolveRole(actor), targetRoleOf(target) or "player") then
		return false, "you cannot kick that player"
	end
	if not Security.RateLimit(actor, "kick", ServerConfig.Limits.KicksPerFiveMinutes, 300) then
		return false, "kick limit reached, wait a few minutes"
	end
	local reason = validText(payload.reason, 120) and payload.reason or "Kicked by staff"
	local name = target.Name
	target:Kick(reason)
	return true, name .. " kicked"
end)

-- Shift
action("shift.start", "shift.manage", function(actor)
	return ShiftService.Start(actor)
end)
action("shift.pause", "shift.manage", function(actor)
	return ShiftService.Pause(actor)
end)
action("shift.resume", "shift.manage", function(actor)
	return ShiftService.Resume(actor)
end)
action("shift.end", "shift.manage", function(actor)
	return ShiftService.End(actor, "ended by staff")
end)
action("shift.reset", "shift.manage", function(actor)
	return ShiftService.Reset(actor)
end)
action("shift.duration", "shift.manage", function(actor, payload)
	return ShiftService.SetDurationScale(actor, payload.scale)
end)
action("shift.time", "shift.manage", function(actor, payload)
	return ShiftService.SetClock(actor, payload.hour)
end)
action("shift.difficulty", "shift.manage", function(actor, payload)
	return ShiftService.SetDifficulty(actor, payload.difficulty)
end)

-- Environment
action("env.weather", "environment.manage", function(actor, payload)
	local kind = payload.weather
	local presets = {
		clear = { fog = 2000, clock = 22, brightness = 2.0 },
		rain = { fog = 260, clock = 22, brightness = 1.2 },
		fog = { fog = 90, clock = 23, brightness = 1.0 },
		night = { fog = 700, clock = 1, brightness = 0.8 },
	}
	local preset = presets[kind]
	if not preset then
		return false, "weather must be clear, rain, fog or night"
	end
	Lighting.FogEnd = preset.fog
	Lighting.ClockTime = preset.clock
	Lighting.Brightness = preset.brightness
	worldRoot():SetAttribute("Weather", kind)
	return true, "weather: " .. kind
end)

action("env.blackout", "environment.manage", function(actor)
	local ok, message = EventService.Trigger("power_outage", actor)
	return ok, ok and "blackout" or message
end)
action("env.restore", "environment.manage", function(actor)
	local ok, message = EventService.Cancel("power_outage", actor)
	worldRoot():SetAttribute("PowerOn", true)
	return true, ok and "power restored" or "power was already on"
end)

-- Events
action("event.trigger", "event.manage", function(actor, payload)
	if os.clock() - lastEventAt < ServerConfig.Limits.EventCooldownSeconds and not Security.IsOwner(actor) then
		return false, "event cooldown"
	end
	local ok, message = EventService.Trigger(payload.eventId, actor)
	if ok then
		lastEventAt = os.clock()
	end
	return ok, message
end)
action("event.cancel", "event.manage", function(actor, payload)
	return EventService.Cancel(payload.eventId, actor)
end)
action("event.reset", "event.manage", function(actor)
	return EventService.Reset(actor)
end)
action("event.spawncustomer", "event.manage", function(actor, payload)
	local CustomerService = require(script.Parent.CustomerService)
	local entry = nil
	if payload and payload.mysterious then
		entry = CustomerService.SpawnMysterious()
	else
		entry = CustomerService.Spawn(payload and payload.kindId or "student", false)
	end
	if not entry then
		return false, "could not spawn a customer"
	end
	return true, "customer spawned: " .. tostring(entry.kind.label)
end)

-- Announcements
action("announce", "announce.send", function(actor, payload)
	if not validText(payload.text, ServerConfig.Limits.MaxAnnouncementLength) then
		return false, "announcement must be 1–" .. ServerConfig.Limits.MaxAnnouncementLength .. " characters"
	end
	if os.clock() - lastAnnounceAt < ServerConfig.Limits.AnnounceCooldownSeconds
		and not Security.IsOwner(actor) then
		return false, "announcement cooldown"
	end
	lastAnnounceAt = os.clock()
	local kind = payload.kind or "info"
	local title = payload.title
	if not validText(title, 48) then
		title = "STORE ANNOUNCEMENT"
	end
	for _, player in ipairs(Players:GetPlayers()) do
		Net.FireClient(player, "Announce", title, payload.text, kind)
	end
	return true, "announced"
end)

-- Staff (owner only, enforced twice: here and in StaffService)
action("staff.add", "staff.manage", function(actor, payload)
	return StaffService.Appoint(actor, payload.userId, payload.role)
end)
action("staff.remove", "staff.manage", function(actor, payload)
	return StaffService.Remove(actor, payload.userId)
end)
action("staff.setRole", "staff.manage", function(actor, payload)
	return StaffService.SetRole(actor, payload.userId, payload.role)
end)

-- -------------------------------------------------------------- console ----

local COMMANDS = {
	startshift = { action = "shift.start", args = 0 },
	endshift = { action = "shift.end", args = 0 },
	pause = { action = "shift.pause", args = 0 },
	resume = { action = "shift.resume", args = 0 },
	resetshift = { action = "shift.reset", args = 0 },
	settime = { action = "shift.time", args = 1, map = function(arg) return { hour = tonumber(arg) } end },
	weather = { action = "env.weather", args = 1, map = function(arg) return { weather = arg } end },
	blackout = { action = "env.blackout", args = 0 },
	restore = { action = "env.restore", args = 0 },
	event = { action = "event.trigger", args = 1, map = function(arg) return { eventId = arg } end },
	spawncustomer = { action = "event.spawncustomer", args = 0, map = function() return { kindId = "student" } end },
	announce = { action = "announce", args = "*", map = function(text) return { text = text, kind = "staff" } end },
	bring = { action = "player.bring", args = 1, map = function(arg) return { userId = arg } end },
	kick = { action = "player.kick", args = "*", map = function(arg)
		local id, reason = tostring(arg or ""):match("^(%S+)%s*(.*)$")
		return { userId = id, reason = reason }
	end },
}

local function runCommand(actor, line)
	if not validText(line, ServerConfig.Limits.MaxConsoleLength) then
		return false, "empty command"
	end
	if not Security.RateLimit(actor, "console", ServerConfig.Limits.CommandsPerTenSeconds, 10) then
		return false, "too many commands"
	end
	if line:sub(1, 1) ~= "/" then
		return false, "commands start with /"
	end
	local name, rest = line:sub(2):match("^(%S+)%s*(.-)%s*$")
	local spec = name and COMMANDS[name:lower()]
	if not spec then
		return false, "unknown command"
	end
	local payload = {}
	if spec.args == 1 then
		if not rest or rest == "" then
			return false, "/" .. name .. " needs an argument"
		end
		payload = spec.map and spec.map(rest) or {}
	elseif spec.args == "*" then
		payload = spec.map and spec.map(rest) or {}
	end
	local entry = ACTIONS[spec.action]
	if not entry then
		return false, "command is not wired"
	end
	-- The command path uses the same permission table as the panels: there is no
	-- second, softer route into a privileged action.
	local ok = Security.Require(actor, entry.permission)
	if not ok then
		return false, "not permitted"
	end
	return entry.run(actor, payload)
end

action("console", "console.command", function(actor, payload)
	return runCommand(actor, payload.line)
end)

-- The chat bridge uses this exact function, so there is one permission path for
-- commands on both surfaces. `Security.Require` inside `runCommand` is what
-- decides, never the caller.
function AdminService.RunCommand(actor, line)
	return runCommand(actor, line)
end

-- ------------------------------------------------------------- dispatch ----

function AdminService.StateFor(player)
	local role = Security.ResolveRole(player)
	if not role then
		return nil
	end
	return {
		role = role,
		label = Config.RoleLabels[role] or role,
		permissions = Roles.PermissionsOf(role),
		modules = Config.AdminModules,
		owner = Security.IsOwner(player),
	}
end

function AdminService.Init()
	Net.OnServerEvent("AdminAction", function(player, actionName, payload)
		if type(actionName) ~= "string" or #actionName > 48 then
			return
		end
		payload = type(payload) == "table" and payload or {}
		if not Security.RateLimit(player, "admin", ServerConfig.Limits.AdminActionsPerTenSeconds, 10) then
			reply(player, actionName, false, "slow down")
			return
		end
		local entry = ACTIONS[actionName]
		if not entry then
			Security.Audit(player, "admin.unknown", nil, "denied", actionName)
			reply(player, actionName, false, "unknown action")
			return
		end
		local allowed = Security.Require(player, entry.permission)
		if not allowed then
			reply(player, actionName, false, "not permitted")
			return
		end
		local ok, result, message = pcall(entry.run, player, payload)
		if not ok then
			Security.Audit(player, "admin.error", nil, "error", tostring(result))
			reply(player, actionName, false, "the action failed")
			return
		end
		-- handlers return (ok, message); pcall adds nothing, so unpack carefully
		if type(result) == "boolean" then
			Security.Audit(player, actionName, nil, result and "ok" or "failed", tostring(message or ""))
			reply(player, actionName, result, message)
		else
			reply(player, actionName, true, "done")
		end
	end)

	Net.OnServerEvent("StaffQuery", function(player)
		local state = AdminService.StateFor(player)
		if state then
			Net.FireClient(player, "RoleChanged", state.role, state.permissions)
		end
	end)

	-- Tell a player their role on join, so the button can be drawn. The server
	-- does not trust anything the client does with this.
	local function announceRole(player)
		task.wait(1)
		if not player.Parent then
			return
		end
		local state = AdminService.StateFor(player)
		if state then
			Net.FireClient(player, "RoleChanged", state.role, state.permissions)
		end
	end
	Players.PlayerAdded:Connect(function(player)
		task.spawn(announceRole, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(announceRole, player)
	end
	return true
end

AdminService._actions = ACTIONS
AdminService._commands = COMMANDS
AdminService._runCommand = runCommand

return AdminService
