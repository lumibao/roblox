--[[
	AdminClient.lua
	Decides whether the Control Center button exists, and nothing else.

	It only draws a button after the server has told this client its role over
	RoleChanged. A player who edits their own client can make the button appear;
	they will still be refused by every action, because the button is not the
	door — AdminService is.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Net = require(ReplicatedStorage.Shared.Net)
local AdminPanel = require(ReplicatedStorage.Modules.AdminPanel)
local Hud = require(script.Parent.Hud)

local AdminClient = {}

local button = nil
local role = nil

local function ensureButton()
	if button then
		button.Visible = true
		return button
	end
	button = Hud.AddAction({
		id = "Admin",
		text = "Control Center",
		order = 100,
		colour = UiKit.Theme.Purple,
		strokeColour = UiKit.Theme.Purple,
		onClick = function()
			AdminPanel.Toggle()
		end,
	})
	button:SetAttribute("MoAdmin", true)
	return button
end

function AdminClient.Init()
	AdminPanel.Init()

	Net.OnClientEvent("RoleChanged", function(newRole, permissions)
		role = newRole
		if role then
			ensureButton()
			AdminPanel.SetRole(role, permissions)
			Hud.Toast("Control Center unlocked — " .. tostring(role), "info")
		elseif button then
			button.Visible = false
		end
	end)

	-- Asking is not a privilege; answering with a role is the server's decision.
	Net.FireServer("StaffQuery")

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F2 and role then
			AdminPanel.Toggle()
		end
	end)

	return AdminClient
end

return AdminClient
