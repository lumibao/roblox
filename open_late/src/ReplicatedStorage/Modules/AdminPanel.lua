--[[
	AdminPanel.lua
	OPEN LATE CONTROL CENTER — the owner's and trusted staff's console.

	This file draws; it does not decide. Every button sends an action name over
	the AdminAction remote and waits for the server's answer. Buttons for
	permissions the player does not hold are never drawn, but that is a courtesy,
	not a security boundary: the server refuses them anyway (see AdminService).

	Layout: header, section rail, content, footer status. On a phone the rail
	becomes a horizontal strip under the header and the window fills the screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local AdminPanel = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local state = {
	role = nil,
	permissions = {},
	visible = false,
	section = "dashboard",
	data = {},
	catalog = {},
	playerQuery = "",
	lastMessage = "",
	lastOk = true,
	pendingSection = nil,
}

local gui, window, rail, content, footer, roleBadge, title
local sectionButtons = {}
local sectionRenderers = {}

local SECTION_ORDER = {
	{ id = "dashboard", label = "Dashboard", permission = "dashboard.view" },
	{ id = "players", label = "Players", permission = "player.view" },
	{ id = "shift", label = "Shift", permission = "shift.manage" },
	{ id = "environment", label = "Environment", permission = "environment.manage" },
	{ id = "events", label = "Events", permission = "event.manage" },
	{ id = "announce", label = "Announce", permission = "announce.send" },
	{ id = "staff", label = "Staff", permission = "staff.manage" },
	{ id = "logs", label = "Logs", permission = "logs.view" },
	{ id = "console", label = "Console", permission = "console.command" },
}

local SECTION_REQUEST = {
	dashboard = { action = "dashboard" },
	players = { action = "players" },
	staff = { action = "staff.list" },
	logs = { action = "logs", payload = { limit = 60 } },
}

-- --------------------------------------------------------------- helpers ----

local function can(permission)
	if state.role == "OWNER" then
		return true
	end
	for _, held in ipairs(state.permissions) do
		if held == permission then
			return true
		end
	end
	return false
end

local function request(action, payload)
	AdminPanel.Request(action, payload)
end

function AdminPanel.Request(action, payload)
	Net.FireServer("AdminAction", action, payload or {})
	if state.visible then
		AdminPanel.SetFooter("sending " .. action .. "…", true)
	end
end

function AdminPanel.SetFooter(message, ok)
	state.lastMessage = message
	state.lastOk = ok ~= false
	if footer then
		footer.Text = message
		footer.TextColor3 = state.lastOk and UiKit.Theme.Silver or UiKit.Theme.Danger
	end
end

local function sectionButton(parent, spec)
	local button = UiKit.button(parent, {
		name = "Nav_" .. spec.id,
		text = spec.label,
		size = UDim2.new(1, 0, 0, 42),
		colour = UiKit.Theme.Navy,
		textColour = UiKit.Theme.Silver,
		textSize = UiKit.Theme.Body,
		radius = UDim.new(0, 10),
		strokeColour = UiKit.Theme.Rain,
		strokeTransparency = 0.7,
		onClick = function()
			AdminPanel.Show(spec.id)
		end,
	})
	button:SetAttribute("MoSection", spec.id)
	return button
end

local function markActiveSection()
	for id, button in pairs(sectionButtons) do
		local active = id == state.section
		button.BackgroundColor3 = active and UiKit.Theme.Rain or UiKit.Theme.Navy
		button.TextColor3 = active and UiKit.Theme.Cyan or UiKit.Theme.Silver
	end
end

-- ---------------------------------------------------------------- header ----

local function buildHeader(root)
	local header = UiKit.frame(root, {
		name = "Header",
		size = UDim2.new(1, 0, 0, 64),
		colour = UiKit.Theme.DeepNavy,
		radius = UDim.new(0, 12),
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.7,
		padding = { 10, 14, 10, 14 },
	})
	title = UiKit.label(header, {
		name = "Title",
		text = "OPEN LATE  ·  CONTROL CENTER",
		size = UDim2.new(1, -200, 0, 24),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Title,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(header, {
		name = "Subtitle",
		text = "everything here is validated on the server and written to the audit log",
		position = UDim2.new(0, 0, 0, 26),
		size = UDim2.new(1, -200, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	roleBadge = UiKit.badge(header, "NO ROLE", UiKit.Theme.Rain, UDim2.fromOffset(120, 24))
	roleBadge.Position = UDim2.new(1, -132, 0, 6)
	roleBadge.AnchorPoint = Vector2.new(1, 0)

	UiKit.button(header, {
		name = "Close",
		text = "✕",
		size = UDim2.fromOffset(40, 40),
		position = UDim2.new(1, 0, 0, 10),
		anchor = Vector2.new(1, 0),
		colour = UiKit.Theme.Rain,
		textColour = UiKit.Theme.White,
		textSize = 18,
		radius = UDim.new(0, 10),
		onClick = function()
			AdminPanel.Close()
		end,
	})
	return header
end

-- --------------------------------------------------------------- widgets ----

local function statCard(parent, labelText, valueText, accent, order)
	local card = UiKit.card(parent, {
		name = "Card_" .. labelText,
		size = UDim2.fromOffset(168, 84),
		stroke = accent,
		strokeTransparency = 0.5,
		colour = UiKit.Theme.Navy,
	})
	card.LayoutOrder = order
	UiKit.label(card, {
		text = labelText:upper(),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = accent,
	})
	UiKit.label(card, {
		text = valueText,
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 32),
		textSize = 22,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.White,
	})
	return card
end

local function row(parent, height)
	return UiKit.frame(parent, {
		name = "Row",
		size = UDim2.new(1, 0, 0, height or 56),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Rain,
		strokeTransparency = 0.65,
		padding = { 8, 12, 8, 12 },
	})
end

local function actionRow(parent, buttons, order)
	local holder = UiKit.frame(parent, {
		name = "Actions",
		size = UDim2.new(1, 0, 0, 40),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 8, direction = Enum.FillDirection.Horizontal },
	})
	holder.LayoutOrder = order or 0
	for _, spec in ipairs(buttons) do
		UiKit.button(holder, spec)
	end
	return holder
end

-- -------------------------------------------------------------- sections ----

sectionRenderers.dashboard = function(parent)
	local data = state.data.dashboard
	if not data then
		UiKit.label(parent, { text = "asking the server…", textSize = UiKit.Theme.Body })
		return
	end
	local stats = UiKit.frame(parent, {
		name = "Stats",
		size = UDim2.new(1, 0, 0, 92),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
	})
	UiKit.grid(stats, UDim2.fromOffset(168, 84), UDim2.fromOffset(8, 8))
	statCard(stats, "Players", tostring(data.server.playerCount), UiKit.Theme.Cyan, 1)
	statCard(stats, "Staff online", tostring(data.server.staffOnline), UiKit.Theme.Purple, 2)
	statCard(stats, "Stage", data.shift.active and data.shift.stageLabel or "Closed", UiKit.Theme.Amber, 3)
	statCard(stats, "Store clock", data.clock, UiKit.Theme.Silver, 4)
	statCard(stats, "Weather", tostring(data.weather), UiKit.Theme.Cyan, 5)
	statCard(stats, "Uptime", ("%dm"):format(math.floor(data.server.uptime / 60)), UiKit.Theme.Silver, 6)

	local shift = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 108), name = "ShiftCard" })
	UiKit.label(shift, {
		text = ("Shift %d · %s"):format(data.shift.shiftNumber or 0,
			data.shift.active and data.shift.stageLabel or "no shift running"),
		size = UDim2.new(1, 0, 0, 20),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(shift, {
		text = data.shift.blurb or "",
		position = UDim2.new(0, 0, 0, 20),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	local bar = UiKit.bar(shift, {
		position = UDim2.new(0, 0, 0, 42),
		size = UDim2.new(1, 0, 0, 8),
		value = 0,
		colour = UiKit.Theme.Cyan,
	})
	local total = 0
	for _, stage in ipairs(Config.Shift.Stages) do
		total = total + stage.seconds
	end
	local remaining = data.shift.remaining or 0
	UiKit.setBar(bar, total > 0 and (1 - remaining / total) or 0, true)
	UiKit.label(shift, {
		text = ("%s left · %s players · difficulty %.2f"):format(
			("%d:%02d"):format(math.floor(remaining / 60), remaining % 60),
			tostring(data.server.playerCount), data.shift.difficulty or 1),
		position = UDim2.new(0, 0, 0, 54),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	actionRow(shift, {
		{ text = data.shift.active and "Running" or "Start shift", colour = UiKit.Theme.Rain,
			onClick = function() request("shift.start") end },
		{ text = "Pause", onClick = function() request("shift.pause") end },
		{ text = "Resume", onClick = function() request("shift.resume") end },
		{ text = "End", colour = UiKit.Theme.Danger, textColour = UiKit.Theme.Ink,
			onClick = function() request("shift.end") end },
	}, 1)
	shift.Size = UDim2.new(1, 0, 0, 156)

	local events = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 96), name = "EventsCard" })
	UiKit.label(events, {
		text = "ACTIVE EVENTS",
		size = UDim2.new(1, 0, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Purple,
	})
	local eventText = #data.events == 0 and "nothing unusual — for now" or ""
	for _, event in ipairs(data.events) do
		eventText = eventText .. ("%s (%ds)  "):format(event.label, event.remaining)
	end
	UiKit.label(events, {
		text = eventText,
		position = UDim2.new(0, 0, 0, 20),
		size = UDim2.new(1, 0, 0, 20),
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Silver,
	})

	local logCard = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 200), name = "RecentCard" })
	UiKit.label(logCard, {
		text = "RECENT ADMIN ACTIVITY",
		size = UDim2.new(1, 0, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Amber,
	})
	local recent = UiKit.scroll(logCard, { size = UDim2.new(1, 0, 1, -22), position = UDim2.new(0, 0, 0, 22) })
	for index, entry in ipairs(data.recent or {}) do
		UiKit.label(recent, {
			text = ("%s  %s  %s → %s (%s)"):format(
				os.date("%H:%M:%S", entry.at), entry.actorName or "server",
				entry.action or "?", entry.result or "?", entry.actorRole or "?"),
			size = UDim2.new(1, 0, 0, 18),
			textSize = UiKit.Theme.Small,
			colour = entry.result == "ok" and UiKit.Theme.Silver or UiKit.Theme.Amber,
			order = index,
		})
	end
end

sectionRenderers.players = function(parent)
	local data = state.data.players
	if not data then
		UiKit.label(parent, { text = "asking the server…" })
		return
	end
	local m = UiKit.Metrics()
	local toolbar = UiKit.frame(parent, {
		name = "PlayerToolbar",
		size = UDim2.new(1, 0, 0, 46),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Rain,
		strokeTransparency = 0.6,
		padding = { 6, 10, 6, 10 },
	})
	toolbar.LayoutOrder = -1
	local search = UiKit.textbox(toolbar, {
		name = "Search",
		placeholder = "Search name or UserId…",
		size = UDim2.new(1, -110, 1, 0),
		text = state.playerQuery or "",
		textSize = UiKit.Theme.Small,
	})
	UiKit.button(toolbar, {
		name = "Refresh",
		text = "Refresh",
		size = UDim2.fromOffset(96, math.max(32, m.targetSize - 6)),
		position = UDim2.new(1, -96, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		textSize = UiKit.Theme.Small,
		onClick = function()
			request("players")
		end,
	})
	-- Filtering toggles the rows that are already on screen. Re-rendering the
	-- section on every keystroke would destroy the textbox the player is typing
	-- into, which is the classic search-field bug.
	local rows = {}
	local emptyLabel = nil
	local function applyFilter()
		local needle = (state.playerQuery or ""):lower()
		local visible = 0
		for _, row in pairs(rows) do
			local matches = needle == "" or row.haystack:find(needle, 1, true) ~= nil
			row.card.Visible = matches
			if matches then
				visible = visible + 1
			end
		end
		if emptyLabel then
			emptyLabel.Visible = visible == 0
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		state.playerQuery = search.Text
		applyFilter()
	end)
	local query = (state.playerQuery or ""):lower()
	local shown = 0
	for index, entry in ipairs(data.players or {}) do
		local matches = query == ""
			or tostring(entry.name):lower():find(query, 1, true) ~= nil
			or tostring(entry.displayName or ""):lower():find(query, 1, true) ~= nil
			or tostring(entry.userId):find(query, 1, true) ~= nil
		if matches then
		shown = shown + 1
		local card = row(parent, 96)
		card.LayoutOrder = index
		UiKit.label(card, {
			text = ("%s  ·  %s"):format(entry.displayName or entry.name, tostring(entry.userId)),
			size = UDim2.new(1, -110, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.White,
		})
		local badge = UiKit.badge(card, entry.role, entry.rank >= 3 and UiKit.Theme.Amber
			or (entry.rank >= 1 and UiKit.Theme.Purple or UiKit.Theme.Rain), UDim2.fromOffset(100, 22))
		badge.Position = UDim2.new(1, -100, 0, 0)
		UiKit.label(card, {
			text = ("Level %d · $%s · rep %d · job %s"):format(
				entry.level or 1, UiKit.formatNumber(entry.cash or 0),
				entry.reputation or 0, tostring(entry.job)),
			position = UDim2.new(0, 0, 0, 22),
			size = UDim2.new(1, 0, 0, 18),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
		})
		rows[entry.userId] = {
			card = card,
			haystack = (tostring(entry.name) .. " " .. tostring(entry.displayName or "")
				.. " " .. tostring(entry.userId)):lower(),
		}
		card.Visible = query == "" or rows[entry.userId].haystack:find(query, 1, true) ~= nil
		local actions = actionRow(card, {
			{ text = "Teleport", size = UDim2.fromOffset(96, 32), textSize = UiKit.Theme.Small,
				onClick = function() request("player.teleport", { userId = entry.userId }) end },
			{ text = "Bring", size = UDim2.fromOffset(84, 32), textSize = UiKit.Theme.Small,
				onClick = function() request("player.bring", { userId = entry.userId }) end },
			{ text = "Kick", size = UDim2.fromOffset(76, 32), textSize = UiKit.Theme.Small,
				colour = UiKit.Theme.Danger, textColour = UiKit.Theme.Ink,
				confirm = { title = "Kick " .. entry.name .. "?",
					body = "They are removed from the server and the action is logged with your UserId.",
					confirmText = "Kick" },
				onClick = function() request("player.kick", { userId = entry.userId, reason = "Kicked by staff" }) end },
		}, 2)
		actions.Position = UDim2.new(0, 0, 0, 44)
		actions.Size = UDim2.new(1, 0, 0, 40)
		if not entry.allowedTarget then
			for _, child in ipairs(actions:GetChildren()) do
				if child:IsA("TextButton") and child.Text ~= "Teleport" then
					child.BackgroundTransparency = 0.6
				end
			end
		end
	end
	end
	emptyLabel = UiKit.label(parent, {
		text = "No player matches that search.",
		size = UDim2.new(1, 0, 0, 32),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	emptyLabel.Visible = shown == 0
end

sectionRenderers.shift = function(parent)
	local data = state.data.dashboard
	local card = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 150), name = "ShiftControls" })
	UiKit.label(card, {
		text = data and ("%s · %s"):format(data.shift.stageLabel, data.clock) or "shift controls",
		size = UDim2.new(1, 0, 0, 24),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Title,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(card, {
		text = "start · pause · resume · end · reset, and the clock the story follows",
		position = UDim2.new(0, 0, 0, 26),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	actionRow(card, {
		{ text = "Start", onClick = function() request("shift.start") end },
		{ text = "Pause", onClick = function() request("shift.pause") end },
		{ text = "Resume", onClick = function() request("shift.resume") end },
		{ text = "End", colour = UiKit.Theme.Danger, textColour = UiKit.Theme.Ink,
			onClick = function() request("shift.end") end },
		{ text = "Reset", onClick = function() request("shift.reset") end },
	}, 1).Position = UDim2.new(0, 0, 0, 56)

	local tune = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 120), name = "ShiftTuning" })
	UiKit.label(tune, {
		text = "DURATION SCALE",
		size = UDim2.new(0.5, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Amber,
	})
	local scaleLabel = UiKit.label(tune, {
		text = "1.00×",
		size = UDim2.new(0.5, 0, 0, 18),
		position = UDim2.new(0.5, 0, 0, 0),
		textSize = 11,
		font = UiKit.Theme.FontMono,
		colour = UiKit.Theme.Silver,
	})
	local scale = 1.0
	actionRow(tune, {
		{ text = "−0.1", size = UDim2.fromOffset(76, 32), onClick = function()
			scale = math.clamp(scale - 0.1, Config.Shift.MinDurationScale, Config.Shift.MaxDurationScale)
			scaleLabel.Text = ("%.2f×"):format(scale)
		end },
		{ text = "Apply", size = UDim2.fromOffset(84, 32), onClick = function()
			request("shift.duration", { scale = scale })
		end },
		{ text = "+0.1", size = UDim2.fromOffset(76, 32), onClick = function()
			scale = math.clamp(scale + 0.1, Config.Shift.MinDurationScale, Config.Shift.MaxDurationScale)
			scaleLabel.Text = ("%.2f×"):format(scale)
		end },
	}, 1).Position = UDim2.new(0, 0, 0, 22)

	local clockRow = actionRow(tune, {},
	2)
	clockRow.Position = UDim2.new(0, 0, 0, 70)
	local hourBox = UiKit.textbox(clockRow, {
		placeholder = "hour 0–23",
		size = UDim2.fromOffset(96, 32),
		textSize = UiKit.Theme.Small,
	})
	UiKit.button(clockRow, {
		text = "Set clock",
		size = UDim2.fromOffset(100, 32),
		textSize = UiKit.Theme.Small,
		onClick = function()
			local hour = tonumber(hourBox.Text)
			if hour then
				request("shift.time", { hour = hour })
			end
		end,
	})
	for _, preset in ipairs({ { "Easy", 0.6 }, { "Normal", 1.0 }, { "Hard", 1.5 } }) do
		local difficulty = preset[2]
		UiKit.button(clockRow, {
			text = preset[1],
			size = UDim2.fromOffset(76, 32),
			textSize = UiKit.Theme.Small,
			onClick = function() request("shift.difficulty", { difficulty = difficulty }) end,
		})
	end
end

sectionRenderers.environment = function(parent)
	local card = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 168), name = "Weather" })
	UiKit.label(card, {
		text = "WEATHER",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(card, {
		text = "Rain dims the lot and thickens the fog. Fog hides the end of the aisles. Night moves the clock.",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	local weatherRow = actionRow(card, {
		{ text = "Clear", onClick = function() request("env.weather", { weather = "clear" }) end },
		{ text = "Rain", onClick = function() request("env.weather", { weather = "rain" }) end },
		{ text = "Fog", onClick = function() request("env.weather", { weather = "fog" }) end },
		{ text = "Night", onClick = function() request("env.weather", { weather = "night" }) end },
	}, 1)
	weatherRow.Position = UDim2.new(0, 0, 0, 46)

	local power = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 132), name = "Power" })
	UiKit.label(power, {
		text = "POWER",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(power, {
		text = "A blackout is the same event the game triggers on its own: fridges stop, the tills dim, customers keep shopping.",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 32),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	actionRow(power, {
		{ text = "Blackout", colour = UiKit.Theme.Danger, textColour = UiKit.Theme.Ink,
			confirm = { title = "Cut the power?", body = "The store goes dark for about a minute. It is logged.", confirmText = "Blackout" },
			onClick = function() request("env.blackout") end },
		{ text = "Restore power", onClick = function() request("env.restore") end },
	}, 1).Position = UDim2.new(0, 0, 0, 58)
end

sectionRenderers.events = function(parent)
	local card = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 60), name = "EventHeader" })
	UiKit.label(card, {
		text = "UNUSUAL EVENTS",
		size = UDim2.new(1, 0, 0, 20),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Purple,
	})
	UiKit.label(card, {
		text = "During Strange Hours and the Finale these happen on their own. From here you can force one.",
		position = UDim2.new(0, 0, 0, 22),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	for index, event in ipairs(state.catalog) do
		local entry = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 84), name = "Event_" .. event.id })
		entry.LayoutOrder = index
		UiKit.label(entry, {
			text = event.label,
			size = UDim2.new(1, -140, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.White,
		})
		UiKit.label(entry, {
			text = event.blurb or "",
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, 0, 0, 32),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
		})
		local start = UiKit.button(entry, {
			text = "Trigger",
			size = UDim2.fromOffset(84, 32),
			position = UDim2.new(1, -180, 0, 0),
			onClick = function() request("event.trigger", { eventId = event.id }) end,
		})
		UiKit.button(entry, {
			text = "Cancel",
			size = UDim2.fromOffset(84, 32),
			position = UDim2.new(1, -88, 0, 0),
			onClick = function() request("event.cancel", { eventId = event.id }) end,
		})
		start:SetAttribute("MoEventId", event.id)
	end
	actionRow(parent, {
		{ text = "Reset all events", onClick = function() request("event.reset") end },
		{ text = "Spawn a customer", onClick = function() request("event.spawncustomer") end },
		{ text = "Spawn a mysterious customer", onClick = function()
			request("event.spawncustomer", { mysterious = true })
		end },
	})
end

sectionRenderers.announce = function(parent)
	local card = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 218), name = "AnnounceCard" })
	UiKit.label(card, {
		text = "ANNOUNCEMENT",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(card, {
		text = "Everyone in the store sees this. Keep it in character — it is part of the shift.",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	local box = UiKit.textbox(card, {
		placeholder = "The store closes in ten minutes. Please finish up.",
		size = UDim2.new(1, 0, 0, 44),
		position = UDim2.new(0, 0, 0, 44),
	})
	local kind = "info"
	local kinds = { { "Info", "info" }, { "Shift", "shift" }, { "Warning", "warning" }, { "Mystery", "mystery" } }
	local kindRow = actionRow(card, {}, 1)
	kindRow.Position = UDim2.new(0, 0, 0, 98)
	local buttons = {}
	for _, entry in ipairs(kinds) do
		local value = entry[2]
		buttons[value] = UiKit.button(kindRow, {
			text = entry[1],
			size = UDim2.fromOffset(84, 32),
			textSize = UiKit.Theme.Small,
			colour = value == "info" and UiKit.Theme.Rain or UiKit.Theme.Navy,
			onClick = function()
				kind = value
				for key, button in pairs(buttons) do
					button.BackgroundColor3 = key == value and UiKit.Theme.Rain or UiKit.Theme.Navy
				end
			end,
		})
	end
	UiKit.button(card, {
		text = "Send announcement",
		size = UDim2.new(1, 0, 0, 42),
		position = UDim2.new(0, 0, 0, 148),
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Ink,
		onClick = function()
			if #box.Text > 0 then
				request("announce", { text = box.Text, kind = kind, title = "STORE ANNOUNCEMENT" })
			end
		end,
	})
end

sectionRenderers.staff = function(parent)
	local data = state.data.staff
	if not data then
		UiKit.label(parent, { text = "asking the server…" })
		return
	end
	local ownerCard = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 96), name = "OwnerCard" })
	UiKit.label(ownerCard, {
		text = "OWNER",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(ownerCard, {
		text = ("UserId %d — the only account that can change this list. Not removable, not demotable."):
			format(data.ownerUserId),
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 32),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})

	local addCard = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 108), name = "AddStaff" })
	UiKit.label(addCard, {
		text = "APPOINT BY NUMERICAL USERID",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})
	local idBox = UiKit.textbox(addCard, {
		placeholder = "e.g. 123456789",
		size = UDim2.fromOffset(200, 34),
		position = UDim2.new(0, 0, 0, 24),
		textSize = UiKit.Theme.Small,
	})
	local chosenRole = "MODERATOR"
	local roleRow = actionRow(addCard, {}, 1)
	roleRow.Position = UDim2.new(0, 0, 0, 64)
	for _, role in ipairs(data.roles) do
		local value = role
		UiKit.button(roleRow, {
			text = Config.RoleLabels[value] or value,
			size = UDim2.fromOffset(104, 32),
			textSize = UiKit.Theme.Small,
			onClick = function()
				chosenRole = value
				AdminPanel.SetFooter("role set to " .. value .. " — press Add", true)
			end,
		})
	end
	UiKit.button(addCard, {
		text = "Add",
		size = UDim2.fromOffset(72, 34),
		position = UDim2.new(1, -72, 0, 24),
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Ink,
		confirm = { title = "Appoint this UserId?", body = "They gain the permissions of the role you picked. It is logged.", confirmText = "Appoint" },
		onClick = function()
			local id = tonumber(idBox.Text)
			if id then
				request("staff.add", { userId = id, role = chosenRole })
			else
				AdminPanel.SetFooter("a numerical UserId is required", false)
			end
		end,
	})

	for index, entry in ipairs(data.staff) do
		local card = row(parent, 92)
		card.LayoutOrder = index
		UiKit.label(card, {
			text = ("%s  ·  %s"):format(entry.name, tostring(entry.userId)),
			size = UDim2.new(1, -110, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.White,
		})
		UiKit.label(card, {
			text = ("%s · %d permissions · %s"):format(entry.role, #(entry.permissions or {}),
				entry.online and "online" or "offline"),
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, 0, 0, 18),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
		})
		local actions = actionRow(card, {}, 2)
		actions.Position = UDim2.new(0, 0, 0, 42)
		for _, role in ipairs(data.roles) do
			local value = role
			UiKit.button(actions, {
				text = (Config.RoleLabels[value] or value):sub(1, 4),
				size = UDim2.fromOffset(64, 30),
				textSize = 11,
				colour = value == entry.role and UiKit.Theme.Rain or UiKit.Theme.Navy,
				onClick = function()
					request("staff.setRole", { userId = entry.userId, role = value })
				end,
			})
		end
		UiKit.button(actions, {
			text = "Remove",
			size = UDim2.fromOffset(80, 30),
			textSize = 11,
			colour = UiKit.Theme.Danger,
			textColour = UiKit.Theme.Ink,
			confirm = { title = "Remove staff access?", body = "They keep playing, without any permissions.", confirmText = "Remove" },
			onClick = function()
				request("staff.remove", { userId = entry.userId })
			end,
		})
	end
end

sectionRenderers.logs = function(parent)
	local data = state.data.logs
	if not data then
		UiKit.label(parent, { text = "asking the server…" })
		return
	end
	local header = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 52), name = "LogHeader" })
	UiKit.label(header, {
		text = ("AUDIT LOG · last %d entries"):format(#(data.entries or {})),
		size = UDim2.new(1, 0, 0, 20),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(header, {
		text = "actor UserId · role · action · result. Staff cannot clear this.",
		position = UDim2.new(0, 0, 0, 22),
		size = UDim2.new(1, 0, 0, 18),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	for index, entry in ipairs(data.entries or {}) do
		local ok = entry.result == "ok"
		local card = UiKit.frame(parent, {
			name = "Log_" .. index,
			size = UDim2.new(1, 0, 0, 40),
			colour = UiKit.Theme.Navy,
			stroke = ok and UiKit.Theme.Rain or UiKit.Theme.Danger,
			strokeTransparency = 0.7,
			padding = { 6, 10, 6, 10 },
		})
		card.LayoutOrder = index
		UiKit.label(card, {
			text = ("%s  %s (%s) → %s"):format(os.date("%H:%M:%S", entry.at or 0),
				entry.actorName or "server", entry.actorRole or "server", entry.action or "?"),
			size = UDim2.new(1, 0, 0, 16),
			textSize = UiKit.Theme.Small,
			font = UiKit.Theme.FontMono,
			colour = ok and UiKit.Theme.Silver or UiKit.Theme.Danger,
		})
		UiKit.label(card, {
			text = ("userId %s · %s · %s"):format(tostring(entry.actorUserId or 0),
				tostring(entry.result or "?"), tostring(entry.detail or "")),
			position = UDim2.new(0, 0, 0, 16),
			size = UDim2.new(1, 0, 0, 16),
			textSize = 11,
			colour = UiKit.Theme.Silver,
		})
	end
end

sectionRenderers.console = function(parent)
	local card = UiKit.card(parent, { size = UDim2.new(1, 0, 0, 132), name = "ConsoleCard" })
	UiKit.label(card, {
		text = "COMMAND CONSOLE",
		size = UDim2.new(1, 0, 0, 18),
		textSize = 11,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})
	UiKit.label(card, {
		text = "/startshift /endshift /pause /resume /resetshift /settime 3 /weather rain /blackout /restore /event power_outage /spawncustomer /announce text /bring 123456 /kick 123456 reason",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 46),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})
	local box = UiKit.textbox(card, {
		placeholder = "/startshift",
		size = UDim2.new(1, -100, 0, 36),
		position = UDim2.new(0, 0, 0, 72),
	})
	local send = function()
		if #box.Text > 0 then
			request("console", { line = box.Text })
			box.Text = ""
		end
	end
	UiKit.button(card, {
		text = "Run",
		size = UDim2.fromOffset(88, 36),
		position = UDim2.new(1, -88, 0, 72),
		colour = UiKit.Theme.Cyan,
		textColour = UiKit.Theme.Ink,
		onClick = send,
	})
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			send()
		end
	end)
end

-- --------------------------------------------------------------- render -----

local function renderSection()
	if not content then
		return
	end
	UiKit.clearLayoutChildren(content)
	local renderer = sectionRenderers[state.section]
	if renderer then
		renderer(content)
	end
	markActiveSection()
end

function AdminPanel.Show(sectionId)
	state.section = sectionId
	renderSection()
	local requestSpec = SECTION_REQUEST[sectionId]
	if requestSpec then
		request(requestSpec.action, requestSpec.payload)
	end
	if sectionId == "shift" or sectionId == "events" then
		request("dashboard")
	end
end

function AdminPanel.Build()
	if gui then
		return gui
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "OpenLateControlCenter"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.Enabled = false
	UiKit.ApplyScreenGui(gui)
	gui.SelectionImageObject = UiKit.SelectionImage()
	gui.Parent = playerGui

	local backdrop = UiKit.frame(gui, {
		name = "Backdrop",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Ink,
		transparency = 0.35,
		corner = false,
	})
	window = UiKit.frame(backdrop, {
		name = "Window",
		size = UDim2.new(0.94, 0, 0.9, 0),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.DeepNavy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.6,
		padding = 12,
		gradient = { UiKit.Theme.Navy, UiKit.Theme.DeepNavy, 90 },
	})
	buildHeader(window)

	rail = UiKit.frame(window, {
		name = "Rail",
		size = UDim2.new(0, 168, 1, -110),
		position = UDim2.new(0, 0, 0, 72),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 6 },
	})
	UiKit.padding(rail, 0, 8, 0, 0)

	content = UiKit.frame(window, {
		name = "Content",
		size = UDim2.new(1, -184, 1, -110),
		position = UDim2.new(0, 176, 0, 72),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
	})
	UiKit.list(content, 8)
	UiKit.padding(content, 0, 4, 0, 4)

	footer = UiKit.label(window, {
		name = "Footer",
		text = "ready",
		size = UDim2.new(1, 0, 0, 24),
		position = UDim2.new(0, 0, 1, -26),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
	})

	AdminPanel.RefreshRail()
	AdminPanel.ApplyResponsive()
	return gui
end

function AdminPanel.RefreshRail()
	if not rail then
		return
	end
	UiKit.clearLayoutChildren(rail)
	sectionButtons = {}
	for index, spec in ipairs(SECTION_ORDER) do
		if can(spec.permission) then
			local button = sectionButton(rail, spec)
			button.LayoutOrder = index
			sectionButtons[spec.id] = button
		end
	end
	markActiveSection()
end

function AdminPanel.ApplyResponsive()
	if not gui or not window then
		return
	end
	local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local compact = viewport.X < 820
	local portrait = viewport.Y > viewport.X
	UiKit.IsSmallScreen = compact

	if compact then
		window.Size = UDim2.fromScale(0.99, 0.96)
		rail.Size = UDim2.new(1, 0, 0, 44)
		rail.Position = UDim2.new(0, 0, 0, 72)
		local railLayout = rail:FindFirstChildOfClass("UIListLayout")
		if railLayout then
			railLayout.FillDirection = Enum.FillDirection.Horizontal
		end
		content.Position = UDim2.new(0, 0, 0, 122)
		content.Size = UDim2.new(1, 0, 1, -160)
	else
		window.Size = portrait and UDim2.fromScale(0.96, 0.94) or UDim2.fromScale(0.92, 0.88)
		rail.Size = UDim2.new(0, 168, 1, -110)
		rail.Position = UDim2.new(0, 0, 0, 72)
		local railLayout = rail:FindFirstChildOfClass("UIListLayout")
		if railLayout then
			railLayout.FillDirection = Enum.FillDirection.Vertical
		end
		content.Position = UDim2.new(0, 176, 0, 72)
		content.Size = UDim2.new(1, -184, 1, -110)
	end
	if roleBadge then
		roleBadge.Visible = viewport.X >= 560
	end
end

-- ---------------------------------------------------------------- public ----

function AdminPanel.Open()
	if not state.role then
		return
	end
	AdminPanel.Build()
	gui.Enabled = true
	state.visible = true
	local first = nil
	for _, spec in ipairs(SECTION_ORDER) do
		if can(spec.permission) then
			first = spec.id
			break
		end
	end
	AdminPanel.Show(first or "dashboard")
end

function AdminPanel.Close()
	if gui then
		gui.Enabled = false
	end
	state.visible = false
end

function AdminPanel.Toggle()
	if state.visible then
		AdminPanel.Close()
	else
		AdminPanel.Open()
	end
end

function AdminPanel.IsOpen()
	return state.visible
end

function AdminPanel.SetRole(role, permissions)
	state.role = role
	state.permissions = permissions or {}
	if state.role then
		AdminPanel.Build()
		AdminPanel.RefreshRail()
		if roleBadge then
			roleBadge:Destroy()
			roleBadge = UiKit.badge(window:FindFirstChild("Header"), Config.RoleLabels[role] or role,
				role == "OWNER" and UiKit.Theme.Amber or UiKit.Theme.Purple, UDim2.fromOffset(120, 24))
			roleBadge.Position = UDim2.new(1, -132, 0, 6)
			roleBadge.AnchorPoint = Vector2.new(1, 0)
		end
		if role == "OWNER" then
			AdminPanel.SetFooter("owner session — every action is attributed to your UserId", true)
		else
			AdminPanel.SetFooter("signed in as " .. (Config.RoleLabels[role] or role), true)
		end
		if state.visible then
			AdminPanel.Show(state.section)
		end
	end
end

function AdminPanel.OnData(section, data)
	state.data[section] = data
	if section == "dashboard" and data.catalog then
		state.catalog = data.catalog
	end
	if state.visible and (state.section == section
		or (section == "dashboard" and (state.section == "shift" or state.section == "events"))) then
		renderSection()
	end
end

function AdminPanel.OnResult(action, ok, message)
	AdminPanel.SetFooter(("%s → %s"):format(action, message or (ok and "ok" or "refused")), ok)
	if ok then
		local refresh = {
			["shift.start"] = "dashboard", ["shift.pause"] = "dashboard",
			["shift.resume"] = "dashboard", ["shift.end"] = "dashboard",
			["shift.reset"] = "dashboard", ["shift.time"] = "dashboard",
			["shift.duration"] = "dashboard", ["shift.difficulty"] = "dashboard",
			["event.trigger"] = "dashboard", ["event.cancel"] = "dashboard",
			["event.reset"] = "dashboard",
			["staff.add"] = "staff.list", ["staff.remove"] = "staff.list",
			["staff.setRole"] = "staff.list",
		}
		local nextRequest = refresh[action]
		if nextRequest then
			request(nextRequest, nextRequest == "staff.list" and nil or nil)
		elseif action == "player.kick" or action == "player.bring" or action == "player.teleport" then
			request("players")
		end
	end
end

function AdminPanel.Init()
	AdminPanel.Build()
	Net.OnClientEvent("RoleChanged", function(role, permissions)
		AdminPanel.SetRole(role, permissions)
	end)
	Net.OnClientEvent("AdminData", function(section, data)
		AdminPanel.OnData(section, data)
	end)
	Net.OnClientEvent("AdminResult", function(action, ok, message)
		AdminPanel.OnResult(action, ok, message)
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		AdminPanel.ApplyResponsive()
	end)
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if state.visible and state.section == "dashboard" then
				request("dashboard")
			end
		end
	end)
	return AdminPanel
end

return AdminPanel
