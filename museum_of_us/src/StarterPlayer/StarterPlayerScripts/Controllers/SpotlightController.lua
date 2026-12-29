--[[
	SpotlightController.lua
	The reason the building is dark.

	Every exhibit owns a spotlight that is almost off until you are near it, and
	brighter still once you have read it. Walking a wing is therefore a sequence
	of frames choosing to reveal themselves, which is cheaper and quieter than
	lighting every wall at once.

	This module also fills every plaque and photograph slot from the content
	modules, so the building can be rebuilt from geometry alone.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(script.Parent.ClientState)
local Media = require(ReplicatedStorage.Shared.Media)
local Story = require(ReplicatedStorage.Shared.Story)

local SpotlightController = {}

local player = Players.LocalPlayer
local exhibits = {}
local ready = false

local ROOM_COUNTS = { year1 = 8, year2 = 8, year3 = 8, archive = 4 }
local DIM, NEAR, READ = 0.35, 2.9, 1.6

local WING_NUMERAL = { year1 = "I", year2 = "II", year3 = "III", archive = "IV" }
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }

local function roman(number)
	return ROMAN[number] or tostring(number)
end

local function describe(frame, roomId, index, empty)
	local spotPart = frame:FindFirstChild(frame.Name .. "_Spot")
	local photoPart = frame:FindFirstChild(frame.Name .. "_Photo")
	local plaquePart = frame:FindFirstChild(frame.Name .. "_Plaque")
	local light = spotPart and spotPart:FindFirstChild("FrameSpot")
	local photoGui = photoPart and photoPart:FindFirstChild("PhotoGui")
	local plaqueGui = plaquePart and plaquePart:FindFirstChild("PlaqueGui")
	local numPart = frame:FindFirstChild(frame.Name .. "_Num")
	local numGui = numPart and numPart:FindFirstChild("NumGui")
	local plateArt = photoGui and photoGui:FindFirstChild("PlateArt")
	return {
		frame = frame,
		light = light,
		room = roomId,
		index = index,
		empty = empty,
		photo = photoGui and photoGui:FindFirstChild("Photo"),
		plateArt = plateArt,
		plateNumber = plateArt and plateArt:FindFirstChild("PlateNumber", true),
		plateIndex = plateArt and plateArt:FindFirstChild("PlateIndex", true),
		plateCaption = plateArt and plateArt:FindFirstChild("PlateCaption", true),
		plaque = plaqueGui and plaqueGui:FindFirstChild("TitleText"),
		num = numGui and numGui:FindFirstChild("NumText"),
		current = light and light.Brightness or DIM,
		target = DIM,
	}
end

-- Catalogue numbers, in the style every real museum uses: wing numeral, exhibit
-- numeral, and the same number on the plate inside the empty frame.
local function numberLabel(roomId, index)
	return string.format("%s·%d", WING_NUMERAL[roomId] or "?", index)
end

local function paint(entry)
	local label = numberLabel(entry.room, entry.index)
	if entry.num then
		entry.num.Text = label
	end
	if entry.plateNumber then
		entry.plateNumber.Text = roman(entry.index)
	end
	if entry.plateIndex then
		entry.plateIndex.Text = "CAT. " .. label .. "   ·   NO PHOTOGRAPH"
	end

	if entry.empty then
		if entry.plaque then
			entry.plaque.Text = "AWAITING A PHOTOGRAPH"
		end
		if entry.plateCaption then
			entry.plateCaption.Text = "THIS FRAME IS WAITING FOR YOU"
		end
		if entry.plateArt then
			entry.plateArt.Visible = true
		end
		return
	end

	local memory = Story.Exhibit(entry.room, entry.index)
	if memory then
		if entry.plaque then
			entry.plaque.Text = string.upper(memory.title)
		end
	end
	local photoId = Media.Photo(memory and memory.key or "")
	if entry.photo then
		if photoId ~= "" then
			entry.photo.Image = photoId
			entry.photo.ImageTransparency = 0
		else
			entry.photo.Image = ""
		end
	end
	-- the plate is only visible while there is no photograph to stand in for
	if entry.plateArt then
		entry.plateArt.Visible = photoId == ""
	end
end

function SpotlightController.Init()
	local root = Workspace:WaitForChild("Museum", 30)
	if not root then
		warn("[Museum] no Museum folder - spotlights disabled")
		return
	end

	for roomId, count in pairs(ROOM_COUNTS) do
		for index = 1, count do
			local name = string.format("Frame_%s_%d", roomId, index)
			local frame = root:FindFirstChild(name, true)
			if frame then
				local entry = describe(frame, roomId, index, false)
				paint(entry)
				table.insert(exhibits, entry)
			else
				warn("[Museum] missing exhibit part " .. name)
			end
		end
		local emptyName = string.format("Empty_%s_1", roomId)
		local emptyFrame = root:FindFirstChild(emptyName, true)
		if emptyFrame then
			local entry = describe(emptyFrame, roomId, 1, true)
			paint(entry)
			table.insert(exhibits, entry)
		end
	end

	SpotlightController.PaintPanels()
	ready = true
	for _, entry in ipairs(exhibits) do
		if entry.light then
			entry.light.Brightness = entry.current
		end
	end
	SpotlightController.RefreshRead()
end

-- Called when the profile changes: read exhibits get a warmer, steadier light.
function SpotlightController.RefreshRead()
	for _, entry in ipairs(exhibits) do
		if not entry.empty then
			entry.read = ClientState.IsVisited(entry.room, entry.index)
		end
	end
end

-- Wing introduction panels carry the wing's opening line, read from Story so the
-- paragraph exists in exactly one place.
function SpotlightController.PaintPanels()
	local root = Workspace:FindFirstChild("Museum")
	if not root then
		return
	end
	for _, roomId in ipairs({ "year1", "year2", "year3", "archive" }) do
		local panel = root:FindFirstChild("Panel_" .. roomId, true)
		local wing = Story.Wings[roomId]
		if panel and wing then
			local body = panel:FindFirstChild("PanelBodyGui")
			local label = body and body:FindFirstChild("PanelText")
			if label then
				label.Text = wing.Opening
			end
		end
	end
end

function SpotlightController.Start()
	RunService.Heartbeat:Connect(function(dt)
		if not ready then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local position = root.Position
		for _, entry in ipairs(exhibits) do
			if entry.light and entry.frame then
				local distance = (entry.frame.Position - position).Magnitude
				if entry.read then
					entry.target = READ
				elseif distance < 30 then
					entry.target = NEAR
				else
					entry.target = DIM
				end
				entry.current = entry.current + (entry.target - entry.current) * math.min(1, dt * 2.4)
				entry.light.Brightness = entry.current
			end
		end
	end)
end

return SpotlightController
