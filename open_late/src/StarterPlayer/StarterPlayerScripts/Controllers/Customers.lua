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

function Customers.Init()
	local accumulator = 0
	RunService.Heartbeat:Connect(function(delta)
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
