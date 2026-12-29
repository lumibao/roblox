--[[
	roblox_mock.lua
	A small, honest fake of the Roblox API surface that OPEN LATE's server
	modules actually touch — just enough to load the real files and drive them
	from a test script outside Studio.

	It is deliberately dumb: no scheduler, no rendering, no physics. Signals
	record their handlers and are fired by hand, `task.spawn` queues work, and
	time does not advance by itself. That is the point — a test should decide
	when a heartbeat happens, not the other way round.

	Nothing in here is shipped to Roblox.
]]

local Mock = {}

-- ------------------------------------------------------------- signals ------

local Signal = {}
Signal.__index = Signal

function Signal.new(name)
	return setmetatable({ name = name, handlers = {} }, Signal)
end

function Signal:Connect(fn)
	table.insert(self.handlers, fn)
	return { Disconnect = function() end, Connected = true }
end

function Signal:Once(fn)
	return self:Connect(fn)
end

function Signal:Wait()
	return nil
end

function Signal:Fire(...)
	for _, fn in ipairs(self.handlers) do
		fn(...)
	end
end
Mock.Signal = Signal

-- ------------------------------------------------------------ instances -----

local Instance3 = {}
Instance3.__index = Instance3
local classHierarchy = {
	Folder = { "Instance" },
	Model = { "PVInstance", "Instance" },
	Part = { "BasePart", "PVInstance", "Instance" },
	RemoteEvent = { "Instance" },
	DataStore = { "Instance" },
	Player = { "Instance" },
}

local function isA(self, className)
	if self.ClassName == className then
		return true
	end
	for _, ancestor in ipairs(classHierarchy[self.ClassName] or {}) do
		if ancestor == className then
			return true
		end
	end
	return false
end

local function newInstance(className, name)
	local object = setmetatable({}, Instance3)
	rawset(object, "ClassName", className)
	rawset(object, "Name", name or className)
	rawset(object, "_children", {})
	rawset(object, "_attrs", {})
	-- Parent is stored separately and exposed through the metatable: Lua only
	-- calls __newindex for keys that are absent, so caching "Parent" in the
	-- table itself would silently skip re-parenting.
	rawset(object, "_parent", nil)
	if className == "RemoteEvent" then
		rawset(object, "OnServerEvent", Signal.new("OnServerEvent:" .. tostring(name)))
	end
	return object
end

Instance3.__index = function(self, key)
	if key == "Parent" then
		return rawget(self, "_parent")
	end
	local method = Instance3[key]
	if method then
		return method
	end
	local own = rawget(self, key)
	if own ~= nil then
		return own
	end
	for _, child in ipairs(rawget(self, "_children")) do
		if child.Name == key then
			return child
		end
	end
	return nil
end

Instance3.__newindex = function(self, key, value)
	if key == "Parent" then
		local previous = rawget(self, "_parent")
		if previous then
			local children = rawget(previous, "_children")
			for index, child in ipairs(children) do
				if child == self then
					table.remove(children, index)
					break
				end
			end
		end
		rawset(self, "_parent", value)
		if value then
			table.insert(rawget(value, "_children"), self)
		end
		return
	end
	rawset(self, key, value)
end

function Instance3:FindFirstChild(name)
	for _, child in ipairs(rawget(self, "_children")) do
		if child.Name == name then
			return child
		end
	end
	return nil
end

function Instance3:WaitForChild(name)
	return self:FindFirstChild(name)
end

function Instance3:GetChildren()
	return rawget(self, "_children")
end

function Instance3:GetDescendants()
	local list = {}
	local function walk(node)
		for _, child in ipairs(rawget(node, "_children")) do
			table.insert(list, child)
			walk(child)
		end
	end
	walk(self)
	return list
end

function Instance3:IsA(className)
	return isA(self, className)
end

function Instance3:Destroy()
	self.Parent = nil
	rawset(self, "_children", {})
end

function Instance3:Clone()
	local copy = newInstance(self.ClassName, self.Name)
	for key, value in pairs(rawget(self, "_attrs")) do
		copy:SetAttribute(key, value)
	end
	for _, child in ipairs(rawget(self, "_children")) do
		local clone = child:Clone()
		clone.Parent = copy
	end
	return copy
end

function Instance3:SetAttribute(key, value)
	rawset(rawget(self, "_attrs"), key, value)
end

function Instance3:GetAttribute(key)
	return rawget(self, "_attrs")[key]
end

function Instance3:GetAttributes()
	return rawget(self, "_attrs")
end

function Instance3:PivotTo(cframe)
	rawset(self, "_pivot", cframe)
end

function Instance3:GetPivot()
	return rawget(self, "_pivot") or CFrame.new(Vector3.new(0, 3, 0))
end

function Instance3:FireClient(player, ...)
	table.insert(Mock.sent, { to = player and player.UserId or 0, remote = self.Name, args = { ... } })
end

function Instance3:FireAllClients(...)
	table.insert(Mock.sent, { to = -1, remote = self.Name, args = { ... } })
end

-- --------------------------------------------------------------- maths ------

local Vector3 = {}
local V3 = {}
V3.__index = V3
V3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
	if type(b) == "number" then
		return Vector3.new(a.X * b, a.Y * b, a.Z * b)
	end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__tostring = function(v) return ("(%.2f, %.2f, %.2f)"):format(v.X, v.Y, v.Z) end

function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end

function Vector3.magnitudeOf(v)
	return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
end

function V3.__index(self, key)
	if key == "Magnitude" then
		return Vector3.magnitudeOf(self)
	end
	if key == "Unit" then
		local m = Vector3.magnitudeOf(self)
		if m == 0 then
			return Vector3.new(0, 0, 0)
		end
		return Vector3.new(self.X / m, self.Y / m, self.Z / m)
	end
	return nil
end

Vector3.zero = Vector3.new(0, 0, 0)

local CFrame = {}
local CF = {}
CF.__index = CF
CF.__add = function(cframe, v) return CFrame.new(cframe.Position + v) end
CF.__tostring = function(cframe) return "CFrame" .. tostring(cframe.Position) end

function CFrame.new(position)
	return setmetatable({ Position = position or Vector3.new(0, 0, 0) }, CF)
end

function CFrame.lookAt(from, to)
	return CFrame.new(from)
end

local Color3 = { fromRGB = function(r, g, b) return { R = r, G = g, B = b } end }
Color3.new = Color3.fromRGB

local Random = {}
Random.__index = Random
function Random.new(seed)
	return setmetatable({ seed = seed or 1 }, Random)
end
function Random:NextNumber(minimum, maximum)
	minimum = minimum or 0
	maximum = maximum or 1
	return minimum + math.random() * (maximum - minimum)
end
function Random:NextInteger(minimum, maximum)
	return math.random(minimum, maximum)
end

-- Enum: any lookup answers with a stub, so `Enum.InfoType.GamePass` works.
local Enum = setmetatable({}, {
	__index = function()
		return setmetatable({}, { __index = function() return "EnumItem" end })
	end,
})

-- ----------------------------------------------------------------- game -----

Mock.sent = {}
Mock.pendingTasks = {}
Mock.heartbeats = {}
Mock.storeData = {}
Mock.ownedPasses = {}
Mock.storeShouldFail = false
Mock.ownershipShouldFail = false
Mock.promptFailures = 0

-- A queued task is allowed to wait a handful of times. A task that keeps
-- waiting is an autosave loop or a poller: in a test there is no clock to wait
-- for, so the task is parked (dropped) instead of spinning forever. The count
-- is what stops `while true do task.wait(120) ... end` from hanging the suite.
local SUSPENDED = { suspended = true }
local WAIT_BUDGET = 12

local task_ = {}
function task_.spawn(fn, ...)
	table.insert(Mock.pendingTasks, { fn = fn, args = { ... } })
end
function task_.defer(fn, ...)
	table.insert(Mock.pendingTasks, { fn = fn, args = { ... } })
end
function task_.delay(seconds, fn, ...)
	table.insert(Mock.pendingTasks, { fn = fn, args = { ... }, delay = seconds })
end
function task_.wait(seconds)
	if not Mock._inTask then
		return seconds or 0
	end
	Mock._waits = Mock._waits + 1
	if Mock._waits > WAIT_BUDGET then
		error(SUSPENDED, 0)
	end
	return seconds or 0
end
function task_.cancel() end

local function flushTasks(limit)
	local ran = 0
	while #Mock.pendingTasks > 0 and ran < (limit or 1000) do
		local entry = table.remove(Mock.pendingTasks, 1)
		Mock._inTask = true
		Mock._waits = 0
		local ok, err = pcall(entry.fn, table.unpack(entry.args))
		Mock._inTask = false
		if not ok and err ~= SUSPENDED then
			error("queued task failed: " .. tostring(err), 0)
		end
		ran = ran + 1
	end
	return ran
end
Mock.flushTasks = flushTasks
Mock.suspended = SUSPENDED

local function fireHeartbeats(dt, times)
	for _ = 1, times or 1 do
		for _, fn in ipairs(Mock.heartbeats) do
			fn(dt or 1 / 60)
		end
	end
end
Mock.fireHeartbeats = fireHeartbeats

local Players = newInstance("Folder", "Players")
Players.MaxPlayers = 12
Players._players = {}
Players.PlayerAdded = Signal.new("PlayerAdded")
Players.PlayerRemoving = Signal.new("PlayerRemoving")

function Players:GetPlayers()
	return rawget(self, "_players")
end
function Players:GetPlayerByUserId(userId)
	for _, player in ipairs(rawget(self, "_players")) do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end
function Players:FindFirstChild(name)
	for _, player in ipairs(rawget(self, "_players")) do
		if player.Name == name then
			return player
		end
	end
	return nil
end

local function makePlayer(userId, name)
	local player = newInstance("Player", name)
	player.UserId = userId
	player.DisplayName = name
	player.Kick = function(self, reason)
		rawset(self, "kicked", reason)
	end
	player.Parent = Players
	table.insert(Players._players, player)
	return player
end
Mock.makePlayer = makePlayer

function Mock.joinPlayer(userId, name)
	local player = makePlayer(userId, name)
	Players.PlayerAdded:Fire(player)
	flushTasks()
	return player
end

function Mock.leavePlayer(player)
	for index, other in ipairs(Players._players) do
		if other == player then
			table.remove(Players._players, index)
			break
		end
	end
	Players.PlayerRemoving:Fire(player)
	player.Parent = nil
end

local ReplicatedStorage = newInstance("Folder", "ReplicatedStorage")
local ServerScriptService = newInstance("Folder", "ServerScriptService")
local Workspace = newInstance("Folder", "Workspace")
Workspace.DistributedGameTime = 0
local Lighting = newInstance("Folder", "Lighting")
Lighting.FogEnd = 2000
Lighting.ClockTime = 21
Lighting.Brightness = 2

local RunService = newInstance("Folder", "RunService")
RunService.Heartbeat = Signal.new("Heartbeat")
RunService.Stepped = Signal.new("Stepped")
function RunService:IsServer() return true end
function RunService:IsClient() return false end
RunService.Heartbeat.Connect = function(_, fn)
	table.insert(Mock.heartbeats, fn)
	return { Disconnect = function() end }
end

local DataStoreService = newInstance("Folder", "DataStoreService")
function DataStoreService:GetDataStore(name)
	local store = newInstance("Folder", "DataStore:" .. name)
	store.GetAsync = function(_, key)
		if Mock.storeShouldFail then
			error("DataStore request was throttled", 0)
		end
		return Mock.storeData[name .. "/" .. key]
	end
	store.SetAsync = function(_, key, value)
		if Mock.storeShouldFail then
			error("DataStore request was throttled", 0)
		end
		Mock.storeData[name .. "/" .. key] = value
		return true
	end
	store.UpdateAsync = function(_, key, fn)
		Mock.storeData[name .. "/" .. key] = fn(Mock.storeData[name .. "/" .. key])
		return true
	end
	return store
end

local MarketplaceService = newInstance("Folder", "MarketplaceService")
MarketplaceService.PromptGamePassPurchaseFinished = Signal.new("PromptGamePassPurchaseFinished")
function MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	if Mock.ownershipShouldFail then
		error("MarketplaceService is unavailable", 0)
	end
	return Mock.ownedPasses[userId .. ":" .. passId] == true
end
function MarketplaceService:GetProductInfo(passId)
	return { PriceInRobux = 1000 + passId }
end
function MarketplaceService:PromptGamePassPurchase(player, passId)
	if Mock.promptFailures > 0 then
		Mock.promptFailures = Mock.promptFailures - 1
		error("prompt failed", 0)
	end
	table.insert(Mock.sent, { to = player.UserId, remote = "PromptGamePassPurchase", args = { passId } })
end

local game = newInstance("Folder", "OpenLateGame")
game.Name = "OPEN LATE: AFTER HOURS"
game.PlaceId = 0
game._services = {
	Players = Players,
	ReplicatedStorage = ReplicatedStorage,
	ServerScriptService = ServerScriptService,
	ServerStorage = newInstance("Folder", "ServerStorage"),
	Workspace = Workspace,
	Lighting = Lighting,
	RunService = RunService,
	DataStoreService = DataStoreService,
	MarketplaceService = MarketplaceService,
	SoundService = newInstance("Folder", "SoundService"),
	ReplicatedFirst = newInstance("Folder", "ReplicatedFirst"),
	StarterGui = newInstance("Folder", "StarterGui"),
	StarterPlayer = newInstance("Folder", "StarterPlayer"),
}
function game:GetService(name)
	local service = self._services[name]
	if not service then
		service = newInstance("Folder", name)
		self._services[name] = service
	end
	return service
end
game.BindToClose = function(self, fn)
	rawset(self, "_bindToClose", fn)
end
function game:Shutdown()
	local fn = rawget(self, "_bindToClose")
	if fn then
		fn()
	end
end

Mock.Players = Players
Mock.MarketplaceService = MarketplaceService
Mock.DataStoreService = DataStoreService
Mock.ReplicatedStorage = ReplicatedStorage
Mock.ServerScriptService = ServerScriptService
Mock.Workspace = Workspace
Mock.Lighting = Lighting
Mock.games = game

-- ------------------------------------------------------------- modules ------

local tree = {
	ReplicatedStorage = ReplicatedStorage,
	ServerScriptService = ServerScriptService,
}

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = newInstance("Folder", name)
	created.Parent = parent
	return created
end

local function moduleAt(parent, name, key)
	local node = newInstance("ModuleScript", name)
	rawset(node, "__key", key)
	node.Parent = parent
	return node
end

local Shared = folder(ReplicatedStorage, "Shared")
Mock.nodes = {}
Mock.nodes.Config = moduleAt(Shared, "Config", "ReplicatedStorage/Shared/Config.lua")
Mock.nodes.Net = moduleAt(Shared, "Net", "ReplicatedStorage/Shared/Net.lua")
Mock.nodes.ServerConfig = moduleAt(ServerScriptService, "ServerConfig", "ServerScriptService/ServerConfig.lua")
local ServicesFolder = folder(ServerScriptService, "Services")
for _, name in ipairs({ "Roles", "SecurityService", "StaffService", "PlayerDataService",
	"GamePassService", "ShiftService", "CustomerService", "EconomyService", "EventService",
	"AdminService", "RequestService", "MissionService", "AchievementService",
	"ChatCommands" }) do
	local key = "ServerScriptService/Services/" .. name .. ".lua"
	Mock.nodes[name] = moduleAt(ServicesFolder, name, key)
end
Mock.ServicesFolder = ServicesFolder

-- A stand-in for the place-built NPC body, so the spawn path can be exercised
-- outside Studio. The real template is built by tools/map_core.py.
local ServerStorage = game:GetService("ServerStorage")
local Templates = folder(ServerStorage, "NPCTemplates")
local customerTemplate = newInstance("Model", "CustomerTemplate")
local torso = newInstance("Part", "Torso")
torso.Parent = customerTemplate
local head = newInstance("Part", "Head")
head.Parent = customerTemplate
customerTemplate.Parent = Templates
Mock.customerTemplate = customerTemplate

-- ------------------------------------------------------------- require ------

function Mock.install(sources)
	local loaded = {}

	function require(node)
		if type(node) ~= "table" then
			error("mock require expects a ModuleScript node, got " .. type(node), 2)
		end
		local key = rawget(node, "__key")
		if not key then
			error("mock require: " .. tostring(node.Name) .. " is not a module", 2)
		end
		if loaded[key] then
			return loaded[key]
		end
		local source = sources[key]
		if not source then
			error("mock require: no source for " .. key, 2)
		end
		local environment = setmetatable({ script = node }, { __index = _G })
		local chunk, loadError = load(source, "@" .. key, "t", environment)
		if not chunk then
			error("mock require: " .. key .. " failed to compile: " .. tostring(loadError), 2)
		end
		local ok, result = pcall(chunk)
		if not ok then
			error("mock require: " .. key .. " threw: " .. tostring(result), 2)
		end
		loaded[key] = result
		return result
	end

	_G.game = game
	_G.workspace = Workspace
	_G.Instance = { new = newInstance }
	_G.Vector3 = Vector3
	_G.CFrame = CFrame
	_G.Color3 = Color3
	_G.Random = Random
	_G.Enum = Enum
	_G.task = task_
	math.clamp = function(value, minimum, maximum)
		return math.max(minimum, math.min(maximum, value))
	end
	_G.warn = function(...) end
	_G.tick = os.clock
	_G.settings = function() return {} end
	return Mock
end

return Mock
