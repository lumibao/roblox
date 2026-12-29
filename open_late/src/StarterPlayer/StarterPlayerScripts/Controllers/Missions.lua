--[[
	Missions.lua
	The daily and weekly board.

	Every number on this screen came from the server: progress is the server's
	bucket for the period, and the Claim button only exists for a mission the
	server already reports as complete and unclaimed. Pressing it sends a claim
	request; the server re-checks and either pays or refuses.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Net = require(ReplicatedStorage.Shared.Net)
local Hud = require(script.Parent.Hud)

local Missions = {}

local state = { missions = {} }
local render = function() end

local SCOPE_TITLES = {
	daily = "TODAY",
	weekly = "THIS WEEK",
}

local function missionRow(body, mission, order)
	local m = UiKit.Metrics()
	local complete = mission.complete
	local claimed = mission.claimed
	local card = UiKit.card(body, {
		name = "Mission_" .. mission.id,
		size = UDim2.new(1, 0, 0, m.compact and 108 or 96),
		stroke = claimed and UiKit.Theme.Good or (complete and UiKit.Theme.Amber or UiKit.Theme.Rain),
		strokeTransparency = complete and 0.45 or 0.7,
	})
	card.LayoutOrder = order
	UiKit.label(card, {
		text = mission.label:upper(),
		size = UDim2.new(1, -120, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Small,
		colour = complete and UiKit.Theme.Amber or UiKit.Theme.White,
	})
	UiKit.label(card, {
		text = ("%d / %d  ·  %s"):format(mission.progress, mission.target, mission.blurb),
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, -120, 0, 18),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	local bar = UiKit.bar(card, {
		position = UDim2.new(0, 0, 0, 42),
		size = UDim2.new(1, -124, 0, 8),
		value = mission.progress / mission.target,
		colour = complete and UiKit.Theme.Amber or UiKit.Theme.Cyan,
	})
	UiKit.label(card, {
		text = ("$%s  ·  %d XP"):format(UiKit.formatNumber(mission.cash), mission.xp),
		position = UDim2.new(0, 0, 0, 54),
		size = UDim2.new(1, -120, 0, 18),
		textSize = 11,
		colour = UiKit.Theme.Amber,
		font = UiKit.Theme.FontMono,
	})
	local action
	if claimed then
		action = UiKit.badge(card, "CLAIMED", UiKit.Theme.Good, UDim2.fromOffset(104, 26))
		action.Position = UDim2.new(1, -104, 0.5, 0)
		action.AnchorPoint = Vector2.new(0, 0.5)
	elseif complete then
		action = UiKit.button(card, {
			text = "Claim",
			size = UDim2.fromOffset(104, m.targetSize),
			position = UDim2.new(1, -104, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			colour = UiKit.Theme.Amber,
			textColour = UiKit.Theme.Ink,
			onClick = function()
				Net.FireServer("MissionRequest", "claim", mission.id)
			end,
		})
	else
		action = UiKit.label(card, {
			text = ("%d%%"):format(math.floor(mission.progress / mission.target * 100)),
			size = UDim2.fromOffset(104, 20),
			position = UDim2.new(1, -104, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			textSize = UiKit.Theme.Body,
			font = UiKit.Theme.FontMono,
			colour = UiKit.Theme.Silver,
			align = Enum.TextXAlignment.Center,
		})
	end
	return card
end

function Missions.Open()
	local m = UiKit.Metrics()
	local body, close = Hud.Modal("MISSIONS", m.compact and 340 or 560, m.compact and 440 or 500)
	if not body then
		return
	end
	render = function()
		if not body or not body.Parent then
			return
		end
		UiKit.clearLayoutChildren(body)
		for _, scope in ipairs({ "daily", "weekly" }) do
			local header = UiKit.label(body, {
				text = SCOPE_TITLES[scope],
				size = UDim2.new(1, 0, 0, 20),
				font = UiKit.Theme.FontBold,
				textSize = 11,
				colour = scope == "daily" and UiKit.Theme.Cyan or UiKit.Theme.Purple,
			})
			header.LayoutOrder = 0
			for _, mission in ipairs(state.missions) do
				if mission.scope == scope then
					missionRow(body, mission, mission.target)
				end
			end
		end
		if #state.missions == 0 then
			UiKit.label(body, {
				text = "The board is empty. Work a shift — the counters start as soon as you do.",
				size = UDim2.new(1, 0, 0, 40),
				textSize = UiKit.Theme.Small,
				colour = UiKit.Theme.Silver,
			})
		end
	end
	render()
	Net.FireServer("MissionRequest", "state")
end

function Missions.Init()
	Hud.AddAction({ id = "Missions", text = "Missions", actionId = "missions", order = 50,
		onClick = Missions.Open })
	InputMap.OnAction("missions", function()
		if not Hud.IsModalOpen() then
			Missions.Open()
		end
	end)
	Net.OnClientEvent("MissionState", function(payload)
		if type(payload) == "table" and type(payload.missions) == "table" then
			state = payload
			render()
		end
	end)
	return Missions
end

return Missions
