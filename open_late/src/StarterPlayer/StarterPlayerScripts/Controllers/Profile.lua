--[[
	Profile.lua
	The employee file: level, reputation, what you have done, and every milestone.

	Everything on this screen is server data. The achievement rows arrive over
	`AchievementState` (written only by AchievementService) and the lifetime
	numbers arrive with the profile snapshot. The panel has no buttons that change
	anything — the only action is closing it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Net = require(ReplicatedStorage.Shared.Net)
local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Hud = require(script.Parent.Hud)

local Profile = {}

local state = {
	gui = nil,
	body = nil,
	profile = nil,
	achievements = { rows = {}, unlocked = 0, total = #Config.Achievements },
	story = 0,
	open = false,
}

local render = function() end

local function hours(seconds)
	local total = tonumber(seconds) or 0
	if total < 3600 then
		return ("%dm"):format(math.floor(total / 60))
	end
	return ("%.1fh"):format(total / 3600)
end

local function statRow(label, value, colour)
	local card = UiKit.card(state.body, {
		name = "Stat_" .. label,
		size = UDim2.new(1, 0, 0, 34),
		stroke = UiKit.Theme.Rain,
		strokeTransparency = 0.8,
	})
	UiKit.label(card, {
		text = label,
		size = UDim2.new(0.62, 0, 0, 18),
		textSize = 12,
		colour = UiKit.Theme.Silver,
	})
	UiKit.label(card, {
		text = value,
		position = UDim2.new(0.62, 0, 0, 0),
		size = UDim2.new(0.38, 0, 0, 18),
		textSize = 12,
		font = UiKit.Theme.FontCode,
		colour = colour or UiKit.Theme.White,
		align = Enum.TextXAlignment.Right,
	})
end

local function achievementRow(row, order)
	local unlocked = row.unlocked == true
	local card = UiKit.card(state.body, {
		name = "Ach_" .. row.id,
		size = UDim2.new(1, 0, 0, 52),
		stroke = unlocked and UiKit.Theme.Amber or UiKit.Theme.Rain,
		strokeTransparency = unlocked and 0.5 or 0.8,
	})
	card.LayoutOrder = order
	UiKit.label(card, {
		text = unlocked and row.label:upper() or ("· " .. row.label),
		size = UDim2.new(1, -70, 0, 18),
		textSize = 12,
		font = UiKit.Theme.FontMedium,
		colour = unlocked and UiKit.Theme.Amber or UiKit.Theme.Silver,
	})
	UiKit.label(card, {
		text = row.blurb,
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, -70, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Fog,
	})
	UiKit.label(card, {
		text = unlocked and "EARNED" or ("%d/%d"):format(row.progress, row.target),
		position = UDim2.new(1, -64, 0, 2),
		size = UDim2.new(0, 56, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontCode,
		colour = unlocked and UiKit.Theme.Good or UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Right,
	})
end

render = function()
	if not state.body then
		return
	end
	UiKit.clearLayoutChildren(state.body)
	local m = UiKit.Metrics()
	local profile = state.profile or {}

	local header = UiKit.card(state.body, {
		name = "Header",
		size = UDim2.new(1, 0, 0, 96),
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.55,
	})
	UiKit.label(header, {
		text = ("LEVEL %d"):format(profile.level or 1),
		size = UDim2.new(0.5, 0, 0, 26),
		textSize = m.compact and 20 or 22,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.White,
	})
	UiKit.label(header, {
		text = ("$%s"):format(UiKit.formatNumber(profile.cash or 0)),
		position = UDim2.new(0.5, 0, 0, 2),
		size = UDim2.new(0.5, 0, 0, 26),
		textSize = 18,
		font = UiKit.Theme.FontCode,
		colour = UiKit.Theme.Amber,
		align = Enum.TextXAlignment.Right,
	})
	local needed = Config.Economy.LevelCurve(profile.level or 1)
	UiKit.bar(header, {
		position = UDim2.new(0, 0, 0, 34),
		size = UDim2.new(1, 0, 0, 6),
		value = needed > 0 and (profile.xp or 0) / needed or 0,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(header, {
		text = ("%d / %d XP to level %d   ·   reputation %d"):format(
			profile.xp or 0, needed, (profile.level or 1) + 1, profile.reputation or 0),
		position = UDim2.new(0, 0, 0, 46),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	UiKit.label(header, {
		text = ("Milestones %d/%d   ·   story %d/5"):format(
			state.achievements.unlocked or 0, state.achievements.total or #Config.Achievements,
			state.story),
		position = UDim2.new(0, 0, 0, 64),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Purple,
	})

	statRow("Shifts worked", tostring(profile.shifts or 0))
	statRow("Customers served", tostring(profile.sales or 0))
	statRow("Items scanned", tostring(profile.itemsScanned or 0))
	statRow("Hours on the floor", hours(profile.secondsWorked or 0))

	local title = UiKit.frame(state.body, {
		name = "AchTitle",
		size = UDim2.new(1, 0, 0, 22),
		transparency = 1,
		corner = false,
	})
	UiKit.label(title, {
		text = "MILESTONES",
		size = UDim2.new(1, 0, 0, 16),
		textSize = UiKit.Theme.Small,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})

	for index, row in ipairs(state.achievements.rows or {}) do
		achievementRow(row, index)
	end

	UiKit.button(state.body, {
		name = "Close",
		text = "CLOSE",
		size = UDim2.new(1, 0, 0, m.targetSize),
		colour = UiKit.Theme.Rain,
		order = 999,
		onClick = function()
			Profile.Close()
		end,
	})
end

local function build()
	local m = UiKit.Metrics()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoProfile"
	gui.DisplayOrder = 37
	gui.ResetOnSpawn = false
	UiKit.ApplyScreenGui(gui)

	local scrim = UiKit.frame(gui, {
		name = "Scrim",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Navy,
		transparency = 0.3,
		corner = false,
	})
	scrim.Active = false

	local panel = UiKit.frame(gui, {
		name = "Panel",
		size = m.compact and UDim2.new(1, -m.margin * 2, 1, -m.margin * 2) or UDim2.new(0, 540, 1, -m.margin * 2),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.6,
		padding = { top = 16, right = 16, bottom = 16, left = 16 },
	})
	UiKit.label(panel, {
		text = "EMPLOYEE FILE",
		size = UDim2.new(1, 0, 0, 24),
		textSize = m.compact and 18 or 20,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.White,
	})
	UiKit.label(panel, {
		text = "Everything here was written by the server.",
		position = UDim2.new(0, 0, 0, 24),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})

	local scroll = UiKit.scroll(panel, {
		name = "Scroll",
		size = UDim2.new(1, 0, 1, -50),
		position = UDim2.new(0, 0, 0, 42),
	})
	state.gui = gui
	state.body = scroll
	UiKit.FocusGroup(scroll)
end

function Profile.Open()
	if not state.gui then
		build()
	end
	state.open = true
	state.gui.Enabled = true
	Net.FireServer("MissionRequest", "achievements")
	render()
end

function Profile.Close()
	state.open = false
	if state.gui then
		state.gui.Enabled = false
	end
end

function Profile.Toggle()
	if state.open then
		Profile.Close()
	else
		Profile.Open()
	end
end

function Profile.Init()
	build()
	state.gui.Enabled = false

	Hud.OnProfile(function(profile)
		if type(profile) == "table" then
			state.profile = profile
			state.story = 0
			for key in pairs(profile.missions or {}) do
				if type(key) == "string" and key:sub(1, 6) == "story_" then
					state.story = state.story + 1
				end
			end
			if state.open then
				render()
			end
		end
	end)

	Net.OnClientEvent("AchievementState", function(snapshot)
		if type(snapshot) == "table" then
			state.achievements = snapshot
			if state.open then
				render()
			end
		end
	end)

	InputMap.OnAction("profile", function()
		if Hud.IsModalOpen() and not state.open then
			return
		end
		Profile.Toggle()
	end)
	InputMap.OnAction("back", function()
		if state.open then
			Profile.Close()
		end
	end)

	Hud.AddAction({
		id = "Profile",
		text = "Profile",
		actionId = "profile",
		order = 12,
		onClick = Profile.Open,
	})
	return Profile
end

return Profile
