--[[
	GardenController.lua
	The final garden: twenty-eight lanterns that remember what you read, and the
	letter at the end.

	The lanterns are geometry with a number on them (MoLanternIndex 1..28, in the
	same order as Story.Memories). This controller lights one for every exhibit
	you have read and keeps the rest dark — so the garden is a picture of your
	progress, not a decoration.

	The ending is not forced. You can walk the garden with three lanterns lit and
	leave. Reading the letter is the only thing that ends anything, and it can be
	read again on any later visit.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local Story = require(ReplicatedStorage.Shared.Story)
local World = require(ReplicatedStorage.Shared.World)

local ClientState = require(script.Parent.ClientState)
local WorldStateController = require(script.Parent.WorldStateController)

local GardenController = {}

local lanterns = {}
local pool = nil

local function collectLanterns()
	lanterns = {}
	local world = Workspace:FindFirstChild("World")
	local district = world and world:FindFirstChild("District_garden")
	if not district then
		return
	end
	for _, descendant in ipairs(district:GetDescendants()) do
		local index = descendant:GetAttribute("MoLanternIndex")
		if index and descendant:IsA("BasePart") then
			table.insert(lanterns, { part = descendant, index = index })
		end
	end
	if #lanterns == 0 then
		-- streaming may not have delivered the garden yet; try again shortly
		task.delay(4, collectLanterns)
	end
	local worldDistrict = world and world:FindFirstChild("District_garden")
	if worldDistrict then
		pool = worldDistrict:FindFirstChild("Garden_Pool_Surface", true)
	end
end

local function exhibitRead(index)
	local memory = Story.Memories[index]
	if not memory then
		return false
	end
	return ClientState.IsVisited(memory.room, memory.index)
end

function GardenController.RefreshLanterns()
	local lit = 0
	for _, entry in ipairs(lanterns) do
		local part = entry.part
		if part.Parent then
			local on = exhibitRead(entry.index)
			if on then
				lit = lit + 1
			end
			part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			part.Color = on and Color3.fromRGB(255, 232, 186) or Color3.fromRGB(84, 76, 66)
			part.Transparency = on and 0.05 or 0.45
			for _, child in ipairs(part:GetChildren()) do
				if child:IsA("PointLight") then
					child.Enabled = on
					child.Brightness = on and 1.6 or 0.0
				end
			end
		end
	end
	return lit
end

function GardenController.LitCount()
	local count = 0
	for _, entry in ipairs(lanterns) do
		if exhibitRead(entry.index) then
			count = count + 1
		end
	end
	return count
end

-- Called by the prompt for the letter at the lectern.
function GardenController.ReadLetter(LetterUI, CameraRig, HUD, AudioController, onDone)
	local CameraRigModule = CameraRig
	local first = not WorldStateController.GardenRead()
	Net.Fire("GardenRead")
	if first and CameraRigModule and not CameraRigModule.IsPlaying() then
		HUD.SetCinematic(true)
		if AudioController then
			AudioController.Play("music_garden")
		end
		CameraRigModule.Play(World.GardenFinale.Shots, { onLine = HUD.Subtitle })
		HUD.ClearSubtitle()
		HUD.SetCinematic(false)
	end
	if LetterUI then
		LetterUI.Open()
	end
	if onDone then
		onDone()
	end
end

function GardenController.Init()
	collectLanterns()
	task.spawn(function()
		while true do
			task.wait(2)
			if #lanterns > 0 then
				local ok, err = pcall(GardenController.RefreshLanterns)
				if not ok then
					warn("[Museum] garden refresh failed: " .. tostring(err))
				end
			else
				collectLanterns()
			end
		end
	end)
	ClientState.Changed(function()
		GardenController.RefreshLanterns()
	end)
end

return GardenController
