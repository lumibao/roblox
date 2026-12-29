--[[
	CustomerService.lua
	One state machine, five ordinary types and five that are not.

	Cost control, because a server runs six of these at once:
	  * the model is cloned from a template in ServerStorage, never rebuilt per head
	  * the tick is 4 Hz, not per frame
	  * movement is a straight PivotTo lerp along named waypoints, not a
	    PathfindingService request per customer. The store is one corridor: the
	    path is the same every time, so it is stored once.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local ShiftService = require(script.Parent.ShiftService)

local CustomerService = {}

local ORDINARY = {
	{ id = "student", label = "Student", items = { 2, 4 }, patience = 1.15, tag = "tired" },
	{ id = "worker", label = "Office Worker", items = { 1, 3 }, patience = 0.85, tag = "late" },
	{ id = "family", label = "Family", items = { 5, 9 }, patience = 1.3, tag = "loud" },
	{ id = "regular", label = "Regular", items = { 2, 5 }, patience = 1.0, tag = "known" },
	{ id = "impatient", label = "Impatient", items = { 1, 2 }, patience = 0.55, tag = "rushing" },
}

local MYSTERIOUS = {
	{ id = "silent", label = "The Silent Customer", items = { 1, 1 }, patience = 4.0,
		line = "They put one item down and do not say anything." },
	{ id = "midnight", label = "The Midnight Shopper", items = { 3, 3 }, patience = 2.5,
		line = "\"You are still open, right?\"" },
	{ id = "forgotten", label = "The Forgotten Customer", items = { 1, 2 }, patience = 5.0,
		line = "Their receipt is dated eleven years ago." },
	{ id = "returning", label = "The Returning Stranger", items = { 2, 2 }, patience = 3.0,
		line = "\"I came back for the thing I forgot.\"" },
	{ id = "wrong", label = "The Wrong Customer", items = { 0, 1 }, patience = 6.0,
		line = "They walk to the counter and wait to be recognised." },
}

local customers = {}
local nextId = 0
local spawnTimer = 0
local templateName = "CustomerTemplate"
local waypointFolderName = "Waypoints"

local function layout()
	local world = Workspace:FindFirstChild("OpenLate")
	return world and world:FindFirstChild("StoreLayout") or nil
end

local function waypoint(name)
	local root = layout()
	local folder = root and root:FindFirstChild(waypointFolderName)
	local part = folder and folder:FindFirstChild(name)
	if part and part:IsA("BasePart") then
		return part.Position
	end
	return nil
end

local function template()
	local serverStorage = ServerStorage
	local folder = serverStorage:FindFirstChild("NPCTemplates")
	local model = folder and folder:FindFirstChild(templateName)
	return model
end

local function withColour(model, colour)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and not part:GetAttribute("MoKeepColour") then
			part.Color = colour
		end
	end
end

local function makeCustomer(kind, mysterious)
	local source = template()
	if not source then
		return nil
	end
	local model = source:Clone()
	nextId = nextId + 1
	model.Name = ("Customer_%s_%03d"):format(kind.id, nextId)
	model:SetAttribute("MoCustomer", true)
	model:SetAttribute("MoCustomerType", kind.id)
	model:SetAttribute("MoMysterious", mysterious)
	model:SetAttribute("MoLabel", kind.label)
	model:SetAttribute("MoLine", kind.line or "")
	withColour(model, mysterious and Config.Palette.MysteryPurple
		or Color3.fromRGB(120 + (nextId * 37) % 90, 118 + (nextId * 23) % 70, 128))

	local spawn = waypoint("WP_Spawn") or Vector3.new(0, 3, 60)
	model:PivotTo(CFrame.new(spawn))
	model.Parent = layout() and layout():FindFirstChild("Customers") or Workspace
	return model
end

local function setState(customer, state)
	customer:SetAttribute("MoState", state)
end

local function moveToward(model, target, dt, speed)
	local pivot = model:GetPivot()
	local flat = Vector3.new(pivot.Position.X, target.Y, pivot.Position.Z)
	local delta = Vector3.new(target.X - flat.X, 0, target.Z - flat.Z)
	local distance = delta.Magnitude
	if distance < 0.6 then
		return true
	end
	local step = math.min(distance, (speed or 12) * dt)
	local nextPosition = flat + delta.Unit * step
	model:PivotTo(CFrame.lookAt(nextPosition, nextPosition + delta.Unit))
	return false
end

local function queuePosition(index)
	local front = waypoint("WP_Queue") or Vector3.new(0, 3, 20)
	return front + Vector3.new(0, 0, (index - 1) * 5.0)
end

local function spawn(kind, mysterious)
	local model = makeCustomer(kind, mysterious)
	if not model then
		return nil
	end
	local entry = {
		id = nextId,
		model = model,
		kind = kind,
		mysterious = mysterious,
		state = "entering",
		timer = 0,
		queueIndex = 0,
		items = math.random(kind.items[1], math.max(kind.items[1], kind.items[2])),
		patience = Config.Difficulty.CustomerPatience * (kind.patience or 1),
	}
	table.insert(customers, entry)
	model:SetAttribute("MoCustomerId", entry.id)
	return entry
end

function CustomerService.Spawn(kindId, mysterious)
	local pool = mysterious and MYSTERIOUS or ORDINARY
	for _, kind in ipairs(pool) do
		if kind.id == kindId then
			return spawn(kind, mysterious == true)
		end
	end
	return nil
end

function CustomerService.SpawnMysterious()
	local kind = MYSTERIOUS[math.random(1, #MYSTERIOUS)]
	return spawn(kind, true)
end

function CustomerService.Count()
	return #customers
end

local function remove(entry, reason)
	if entry.model then
		entry.model:Destroy()
	end
	for index, other in ipairs(customers) do
		if other == entry then
			table.remove(customers, index)
			break
		end
	end
	if reason == "abandoned" then
		ShiftService.AddStat("abandoned", 1)
	end
end

-- Called by EconomyService when the till serves the front of the queue.
function CustomerService.ServeFront(player)
	local best = nil
	for _, entry in ipairs(customers) do
		if entry.state == "queue" and (not best or entry.queueIndex < best.queueIndex) then
			best = entry
		end
	end
	if not best then
		return nil
	end
	best.state = "served"
	best.timer = 0
	if best.mysterious and player then
		Net.FireClient(player, "Toast", best.kind.line, "mystery")
	end
	ShiftService.AddStat("served", 1)
	return best
end

function CustomerService.ClearAll()
	for _, entry in ipairs(customers) do
		if entry.model then
			entry.model:Destroy()
		end
	end
	customers = {}
end

local function tick(dt)
	local running = ShiftService.IsRunning()
	local stageId = ShiftService.StageId()

	if running then
		spawnTimer = spawnTimer + dt
		local interval = math.max(Config.Difficulty.MinCustomerInterval,
			Config.Difficulty.BaseCustomerInterval
				* (ShiftService.Difficulty() or 1.0)
				* (stageId == "strange" and 0.7 or 1.0))
		if spawnTimer >= interval and #customers < 10 then
			spawnTimer = 0
			local mysterious = stageId ~= "normal" and stageId ~= "preparation"
				and math.random() < (stageId == "finale" and 0.5 or 0.18)
			if mysterious then
				spawn(MYSTERIOUS[math.random(1, #MYSTERIOUS)], true)
			else
				spawn(ORDINARY[math.random(1, #ORDINARY)], false)
			end
		end
	end

	for index = #customers, 1, -1 do
		local entry = customers[index]
		local model = entry.model
		if not model or not model.Parent then
			table.remove(customers, index)
		else
		entry.timer = entry.timer + dt

		if entry.state == "entering" then
			local target = waypoint("WP_Aisle") or Vector3.new(0, 3, 0)
			if moveToward(model, target, dt, 11) then
				setState(model, "browsing")
				entry.state = "browsing"
				entry.timer = 0
			end

		elseif entry.state == "browsing" then
			local shelf = waypoint("WP_Shelf" .. tostring((entry.id % 4) + 1))
				or waypoint("WP_Aisle") or Vector3.new(0, 3, 0)
			moveToward(model, shelf, dt, 7)
			if entry.timer > 2.5 + entry.items * 0.8 then
				entry.state = "queueing"
				entry.timer = 0
				-- Join the back of the queue the server owns, not the client's idea
				-- of where the queue is.
				local back = 1
				for _, other in ipairs(customers) do
					if other.state == "queue" then
						back = math.max(back, other.queueIndex + 1)
					end
				end
				entry.queueIndex = back
				setState(model, "queue")
				entry.state = "queue"
			end

		elseif entry.state == "queue" then
			moveToward(model, queuePosition(entry.queueIndex), dt, 8)
			if entry.timer > entry.patience then
				entry.state = "leaving"
				entry.timer = 0
				ShiftService.AddStat("abandoned", 1)
				setState(model, "leaving")
			end

		elseif entry.state == "served" then
			entry.state = "leaving"
			entry.timer = 0
			setState(model, "leaving")

		elseif entry.state == "leaving" then
			local exit = waypoint("WP_Exit") or Vector3.new(0, 3, 70)
			if moveToward(model, exit, dt, 13) or entry.timer > 25 then
				remove(entry, "left")
			end
		end
		end
	end
end

function CustomerService.Init()
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(tick, 0.25)
			if not ok then
				warn("[OpenLate] customer tick failed: " .. tostring(err))
			end
		end
	end)
	ShiftService.OnChange(function(state)
		if not state.active then
			CustomerService.ClearAll()
		end
	end)
	return true
end

return CustomerService
