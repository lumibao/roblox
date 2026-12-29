--[[
	Customers.lua
	Draws what the server already decided about an NPC.

	`CustomerService` sets MoLabel, MoState and MoMysterious on the model. This
	controller turns those attributes into a readable name tag and hides tags
	that are far away, so a full store does not cost every player a wall of text.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Customers = {}

local player = Players.LocalPlayer

local STATE_TEXT = {
	entering = "coming in",
	browsing = "browsing",
	queue = "in the queue",
	leaving = "leaving",
	served = "served",
}

local function labelFor(model)
	local head = model:FindFirstChild("Head") or model:FindFirstChild("Torso")
	if not head then
		return nil
	end
	local existing = head:FindFirstChild("MoCustomerTag")
	if existing then
		return existing
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "MoCustomerTag"
	billboard.Size = UDim2.fromOffset(150, 40)
	billboard.StudsOffset = Vector3.new(0, 2.6, 0)
	billboard.MaxDistance = 55
	billboard.AlwaysOnTop = false
	billboard.Parent = head
	local tag = Instance.new("TextLabel")
	tag.Name = "Tag"
	tag.BackgroundTransparency = 0.25
	tag.BackgroundColor3 = UiKit.Theme.Navy
	tag.Size = UDim2.fromScale(1, 1)
	tag.Font = UiKit.Theme.FontMedium
	tag.TextScaled = true
	tag.TextColor3 = UiKit.Theme.Silver
	tag.Text = ""
	tag.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = tag
	return billboard
end

--[[
	Per-NPC variation.

	Identical customers reading identical labels is the fastest way to look
	generated. Every rig gets a deterministic phase from its own name, so two
	customers standing side by side sway on different beats and nobody has to be
	randomly redesigned. Mysterious customers get a slower, deeper motion and,
	every so often, turn to look at the player for a few seconds — the only time
	this file moves an NPC on the client.
]]
local motion = {}

local function profileFor(model)
	local entry = motion[model]
	if entry then
		return entry
	end
	local seed = 0
	for index = 1, #model.Name do
		seed = (seed * 31 + string.byte(model.Name, index)) % 971
	end
	local head = model:FindFirstChild("Head")
	entry = {
		head = head and head:IsA("BasePart") and head or nil,
		base = head and head:IsA("BasePart") and head.CFrame or nil,
		phase = (seed % 100) / 100 * math.pi * 2,
		speed = 0.55 + (seed % 7) / 20,
		depth = 1 + (seed % 5) / 10,
		mysterious = model:GetAttribute("MoMysterious") == true,
		nextStare = os.clock() + 8 + (seed % 11),
		staringUntil = 0,
	}
	if entry.mysterious then
		entry.speed = entry.speed * 0.45
		entry.depth = entry.depth * 1.4
	end
	motion[model] = entry
	return entry
end

local function animateCustomers(delta)
	if UiKit.ReducedMotion then
		return
	end
	local root = Workspace:FindFirstChild("OpenLate")
	local folder = root and root:FindFirstChild("StoreLayout")
	local customers = folder and folder:FindFirstChild("Customers")
	if not customers then
		return
	end
	local character = player.Character
	local mine = character and character:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	for _, model in ipairs(customers:GetChildren()) do
		if model:IsA("Model") and model:GetAttribute("MoCustomer") then
			local entry = profileFor(model)
			local head = entry.head
			if head and head.Parent and entry.base then
				entry.phase = entry.phase + delta * entry.speed
				local yaw = math.sin(entry.phase) * math.rad(9) * entry.depth
				local pitch = math.sin(entry.phase * 1.7) * math.rad(3)
				head.CFrame = entry.base * CFrame.Angles(pitch, yaw, 0)
			end

			-- Mysterious customers sometimes stop and face whoever is nearest.
			if entry.mysterious and mine and model.PrimaryPart then
				if now > entry.nextStare and now > entry.staringUntil then
					local position = model.PrimaryPart.Position
					if (position - mine.Position).Magnitude < 40 then
						entry.staringUntil = now + 4
						entry.nextStare = now + 16 + (entry.phase % 7)
						model:PivotTo(CFrame.lookAt(position,
							Vector3.new(mine.Position.X, position.Y, mine.Position.Z)))
					end
				end
			end
		end
	end
	for model in pairs(motion) do
		if not model.Parent then
			motion[model] = nil
		end
	end
end

function Customers.Init()
	local accumulator = 0
	RunService.Heartbeat:Connect(function(delta)
		animateCustomers(delta)
		accumulator = accumulator + delta
		if accumulator < 0.5 then
			return
		end
		accumulator = 0
		local root = Workspace:FindFirstChild("OpenLate")
		local storeLayout = root and root:FindFirstChild("StoreLayout")
		local folder = storeLayout and storeLayout:FindFirstChild("Customers")
		if not folder and root then
			folder = root:FindFirstChild("Customers")
		end
		if not folder then
			folder = root
		end
		if not folder then
			return
		end
		local character = player.Character
		local mine = character and character:FindFirstChild("HumanoidRootPart")
		for _, model in ipairs(folder:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("MoCustomer") then
				local billboard = labelFor(model)
				if billboard then
					local tag = billboard:FindFirstChild("Tag")
					local mysterious = model:GetAttribute("MoMysterious") == true
					local stateText = STATE_TEXT[model:GetAttribute("MoState") or ""] or ""
					local name = tostring(model:GetAttribute("MoLabel") or "Customer")
					tag.Text = mysterious and name or (name .. " · " .. stateText)
					tag.TextColor3 = mysterious and UiKit.Theme.Purple or (
						model:GetAttribute("MoState") == "queue" and UiKit.Theme.Amber or UiKit.Theme.Silver)
					billboard.Enabled = true
					if mine then
						local distance = (mine.Position - model:GetPivot().Position).Magnitude
						billboard.Enabled = distance < 55
					end
				end
			end
		end
	end)
	return Customers
end

return Customers
