--[[
	EventService.lua
	Random events, and the same events on demand from the Control Center.

	An event is a name, a duration, and a set of world attributes the client reads
	to draw it. The server owns the state; the client only reacts. That means a
	modified client can make the lights look wrong, but it cannot make the store
	believe it is dark.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local ShiftService = require(script.Parent.ShiftService)

local EventService = {}

local EVENTS = {
	power_outage = { label = "Power Outage", duration = 55, weight = 3,
		applies = { PowerOn = false }, blurb = "The fridge stops humming." },
	fridge_failure = { label = "Broken Refrigerator", duration = 80, weight = 3,
		applies = { FridgeBroken = true }, blurb = "Something in aisle two starts dripping." },
	cctv_anomaly = { label = "CCTV Anomaly", duration = 45, weight = 2,
		applies = { CctvAnomaly = true }, blurb = "Camera three shows the aisle, then doesn't." },
	phone_call = { label = "Mysterious Phone Call", duration = 30, weight = 2,
		applies = { PhoneRinging = true }, blurb = "The store phone rings. The line was cut in 2009." },
	inspection = { label = "Unexpected Inspection", duration = 70, weight = 1,
		applies = { Inspection = true }, blurb = "Someone official is at the door with a clipboard." },
	missing_delivery = { label = "Missing Delivery", duration = 60, weight = 2,
		applies = { DeliveryMissing = true }, blurb = "The crates never arrived." },
	strange_customer = { label = "Strange Customer", duration = 40, weight = 3,
		applies = { StrangeCustomer = true }, blurb = "Somebody is standing very still by the door." },
}

local active = {}           -- [id] = timeRemaining
local sinceLastEvent = 0
local nextEventIn = 45
local rng = Random.new()

local function worldRoot()
	local world = Workspace:FindFirstChild("OpenLate")
	if not world then
		world = Instance.new("Folder")
		world.Name = "OpenLate"
		world.Parent = Workspace
	end
	return world
end

local function applyAttributes()
	local root = worldRoot()
	for id in pairs(active) do
		local spec = EVENTS[id]
		for attribute, value in pairs(spec.applies) do
			root:SetAttribute(attribute, value)
		end
	end
	-- anything not active is cleared, so a cancelled event really ends
	for id, spec in pairs(EVENTS) do
		if not active[id] then
			for attribute in pairs(spec.applies) do
				root:SetAttribute(attribute, false)
			end
		end
	end
	root:SetAttribute("PowerOn", active.power_outage == nil)
end

local function broadcast(id, on)
	local payload = { label = EVENTS[id] and EVENTS[id].label or id,
		blurb = EVENTS[id] and EVENTS[id].blurb or "" }
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		Net.FireClient(player, "EventChanged", id, on, payload)
	end
end

function EventService.Trigger(id, actor)
	local spec = EVENTS[id]
	if not spec then
		return false, "unknown event"
	end
	if active[id] then
		return false, "already running"
	end
	active[id] = spec.duration
	applyAttributes()
	broadcast(id, true)
	Security.Audit(actor, "event.trigger", nil, "ok", id)
	return true, spec.label .. " started"
end

function EventService.Cancel(id, actor)
	if not active[id] then
		return false, "not running"
	end
	active[id] = nil
	applyAttributes()
	broadcast(id, false)
	Security.Audit(actor, "event.cancel", nil, "ok", id)
	return true, "cancelled"
end

function EventService.Reset(actor)
	for id in pairs(active) do
		broadcast(id, false)
	end
	active = {}
	applyAttributes()
	Security.Audit(actor, "event.reset", nil, "ok", "")
	return true, "all events cleared"
end

function EventService.Active()
	local list = {}
	for id, remaining in pairs(active) do
		table.insert(list, { id = id, label = EVENTS[id].label, remaining = math.floor(remaining) })
	end
	return list
end

function EventService.List()
	local list = {}
	for id, spec in pairs(EVENTS) do
		table.insert(list, { id = id, label = spec.label, blurb = spec.blurb,
			duration = spec.duration })
	end
	table.sort(list, function(a, b) return a.label < b.label end)
	return list
end

function EventService.IsPowerOn()
	return active.power_outage == nil
end

local function pickRandom()
	local total = 0
	for _, spec in pairs(EVENTS) do
		total = total + spec.weight
	end
	local roll = rng:NextNumber() * total
	for id, spec in pairs(EVENTS) do
		roll = roll - spec.weight
		if roll <= 0 then
			return id
		end
	end
	return "power_outage"
end

function EventService.Init()
	applyAttributes()
	RunService.Heartbeat:Connect(function(dt)
		for id, remaining in pairs(active) do
			remaining = remaining - dt
			if remaining <= 0 then
				active[id] = nil
				applyAttributes()
				broadcast(id, false)
			else
				active[id] = remaining
			end
		end
		local stage = ShiftService.StageId()
		if stage == "strange" or stage == "finale" then
			sinceLastEvent = sinceLastEvent + dt
			if sinceLastEvent >= nextEventIn then
				sinceLastEvent = 0
				nextEventIn = rng:NextNumber(50, 95)
				EventService.Trigger(pickRandom(), nil)
			end
		end
	end)
	return true
end

return EventService
