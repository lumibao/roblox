--[[
	Journal.lua
	THE LAST EMPLOYEE, as the player has seen it so far.

	The server records what has been found (`profile.missions["story_<id>"]`),
	and the journal renders only those entries with their text. Entries that have
	not been found show the area as a hint and nothing else — no spoilers, and no
	pretending a story beat happened that did not.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Hud = require(script.Parent.Hud)

local Journal = {}

local missions = {}

local function found(id)
	return missions["story_" .. id] ~= nil
end

local function countFound()
	local count = 0
	for _, entry in ipairs(Config.Story) do
		if found(entry.id) then
			count = count + 1
		end
	end
	return count
end

function Journal.Open()
	local body, close = Hud.Modal("THE LAST EMPLOYEE", 560, 480)
	if not body then
		return
	end
	local total = #Config.Story
	local foundCount = countFound()
	local header = UiKit.card(body, {
		size = UDim2.new(1, 0, 0, 64),
		stroke = UiKit.Theme.Purple,
	})
	UiKit.label(header, {
		text = ("%d of %d found"):format(foundCount, total),
		size = UDim2.new(1, 0, 0, 22),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Purple,
	})
	UiKit.label(header, {
		text = foundCount == total
			and "You have everything the store kept. Someone has to be the last employee."
			or "Receipts, notes, a photo, a key. The store keeps them where it thinks you will look.",
		position = UDim2.new(0, 0, 0, 22),
		size = UDim2.new(1, 0, 0, 32),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
		valign = Enum.TextYAlignment.Top,
	})
	for index, entry in ipairs(Config.Story) do
		local isFound = found(entry.id)
		local card = UiKit.card(body, {
			name = "Story_" .. entry.id,
			size = UDim2.new(1, 0, 0, isFound and 86 or 62),
			stroke = isFound and UiKit.Theme.Purple or UiKit.Theme.Rain,
			strokeTransparency = isFound and 0.5 or 0.75,
		})
		card.LayoutOrder = index
		UiKit.label(card, {
			text = isFound and entry.title or ("%d · NOT FOUND"):format(index),
			size = UDim2.new(1, 0, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = isFound and UiKit.Theme.White or UiKit.Theme.Silver,
		})
		UiKit.label(card, {
			text = isFound and entry.line or ("Somewhere in the " .. entry.area .. ".")
				.. " Look for something that does not belong.",
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, 0, 0, isFound and 48 or 32),
			textSize = UiKit.Theme.Small,
			colour = isFound and UiKit.Theme.Purple or UiKit.Theme.Silver,
			valign = Enum.TextYAlignment.Top,
		})
	end
	local done = UiKit.button(body, {
		text = "Close",
		size = UDim2.new(1, 0, 0, 40),
		colour = UiKit.Theme.Rain,
		onClick = close,
	})
	done.LayoutOrder = 99
end

function Journal.Init()
	Hud.AddAction({ id = "Journal", text = "Journal", actionId = "journal", order = 40,
		onClick = Journal.Open })
	InputMap.OnAction("journal", function()
		if not Hud.IsModalOpen() then
			Journal.Open()
		end
	end)
	Hud.OnProfile(function(profile)
		if type(profile) == "table" and type(profile.missions) == "table" then
			missions = profile.missions
		end
	end)
	return Journal
end

return Journal
