--[[
	Hud.lua
	The screen the player actually plays the game through: shift state, money,
	level, reputation, job, toasts, announcements, and the buttons that open the
	other panels.

	Sized for a phone first: every element is anchored to an edge with scale
	sizes, the text never drops below 11px, and the button column sits above the
	thumb zone rather than under it.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local Hud = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui
local shiftCard, shiftStage, shiftClock, shiftBlurb, shiftBar, shiftRemaining
local cashLabel, levelLabel, xpBar, repLabel, passLabel
local jobChip, jobChipLabel
local toastStack, banner, bannerTitle, bannerBody
local buttonColumn
local hintBar
local modalLayer

local state = {
	shift = nil,
	profile = nil,
	job = "unassigned",
}

local KIND_COLOURS = {
	reward = UiKit.Theme.Amber,
	info = UiKit.Theme.Cyan,
	warning = UiKit.Theme.Danger,
	mystery = UiKit.Theme.Purple,
	shift = UiKit.Theme.Cyan,
}

local function fixedSize(offsetX, offsetY)
	return UDim2.fromOffset(offsetX, offsetY)
end

local function stageProgress(shift)
	local total = 0
	for _, stage in ipairs(Config.Shift.Stages) do
		total = total + stage.seconds
	end
	if total <= 0 then
		return 0
	end
	return math.clamp(1 - (shift.remaining or 0) / total, 0, 1)
end

-- --------------------------------------------------------------- widgets ----

local function buildShiftCard(parent)
	shiftCard = UiKit.frame(parent, {
		name = "ShiftCard",
		size = fixedSize(268, 96),
		position = UDim2.new(0, 14, 0, 14),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.55,
		padding = { 10, 12, 10, 12 },
	})
	shiftStage = UiKit.label(shiftCard, {
		text = "STORE CLOSED",
		size = UDim2.new(1, -70, 0, 18),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Cyan,
	})
	shiftClock = UiKit.label(shiftCard, {
		text = "22:00",
		size = UDim2.new(0, 64, 0, 18),
		position = UDim2.new(1, -64, 0, 0),
		font = UiKit.Theme.FontMono,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Amber,
		align = Enum.TextXAlignment.Right,
	})
	shiftBlurb = UiKit.label(shiftCard, {
		text = "clock in to open the store",
		position = UDim2.new(0, 0, 0, 18),
		size = UDim2.new(1, 0, 0, 26),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
		valign = Enum.TextYAlignment.Top,
	})
	shiftBar = UiKit.bar(shiftCard, {
		position = UDim2.new(0, 0, 0, 50),
		size = UDim2.new(1, 0, 0, 8),
		value = 0,
		colour = UiKit.Theme.Cyan,
	})
	shiftRemaining = UiKit.label(shiftCard, {
		text = "—",
		position = UDim2.new(0, 0, 0, 62),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	return shiftCard
end

local function buildProfileCard(parent)
	local card = UiKit.frame(parent, {
		name = "ProfileCard",
		size = fixedSize(232, 96),
		position = UDim2.new(1, -14, 0, 14),
		anchor = Vector2.new(1, 0),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Amber,
		strokeTransparency = 0.55,
		padding = { 10, 12, 10, 12 },
	})
	cashLabel = UiKit.label(card, {
		text = "$0",
		size = UDim2.new(1, 0, 0, 24),
		font = UiKit.Theme.FontBold,
		textSize = 20,
		colour = UiKit.Theme.Amber,
	})
	levelLabel = UiKit.label(card, {
		text = "LEVEL 1",
		position = UDim2.new(0, 0, 0, 26),
		size = UDim2.new(1, 0, 0, 16),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Cyan,
	})
	xpBar = UiKit.bar(card, {
		position = UDim2.new(0, 0, 0, 44),
		size = UDim2.new(1, 0, 0, 6),
		value = 0,
		colour = UiKit.Theme.Cyan,
	})
	repLabel = UiKit.label(card, {
		text = "reputation 50",
		position = UDim2.new(0, 0, 0, 52),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	passLabel = UiKit.label(card, {
		text = "",
		position = UDim2.new(0, 0, 0, 68),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Purple,
	})
	return card
end

local function buildJobChip(parent)
	jobChip = UiKit.frame(parent, {
		name = "JobChip",
		size = fixedSize(190, 40),
		position = UDim2.new(0, 14, 1, -14),
		anchor = Vector2.new(0, 1),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Purple,
		strokeTransparency = 0.6,
		padding = { 6, 10, 6, 10 },
	})
	jobChipLabel = UiKit.label(jobChip, {
		text = "ON SHIFT · no job yet",
		size = UDim2.fromScale(1, 1),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Purple,
	})
	return jobChip
end

local function buildButtonColumn(parent)
	buttonColumn = UiKit.frame(parent, {
		name = "Actions",
		size = fixedSize(150, 0),
		position = UDim2.new(1, -14, 1, -14),
		anchor = Vector2.new(1, 1),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 6 },
	})
	return buttonColumn
end

local function buildToasts(parent)
	toastStack = UiKit.frame(parent, {
		name = "Toasts",
		size = fixedSize(300, 0),
		position = UDim2.new(1, -14, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 6 },
	})
	return toastStack
end

local function buildBanner(parent)
	banner = UiKit.frame(parent, {
		name = "Banner",
		size = fixedSize(430, 62),
		position = UDim2.new(0.5, 0, 0, 16),
		anchor = Vector2.new(0.5, 0),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.4,
		padding = { 8, 12, 8, 12 },
		visible = false,
		gradient = { UiKit.Theme.Rain, UiKit.Theme.Navy, 90 },
	})
	bannerTitle = UiKit.label(banner, {
		text = "STORE ANNOUNCEMENT",
		size = UDim2.new(1, 0, 0, 16),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Cyan,
	})
	bannerBody = UiKit.label(banner, {
		text = "",
		position = UDim2.new(0, 0, 0, 16),
		size = UDim2.new(1, 0, 0, 38),
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.White,
		valign = Enum.TextYAlignment.Top,
	})
	return banner
end

-- ------------------------------------------------------------------ API ----

function Hud.Toast(text, kind)
	if not toastStack or not text then
		return
	end
	local colour = KIND_COLOURS[kind] or UiKit.Theme.Silver
	local toast = UiKit.frame(toastStack, {
		name = "Toast",
		-- A fixed height with a wrapped label: an AutomaticSize frame inside a
		-- UIListLayout is the classic way to get an invisible toast.
		size = UDim2.new(1, 0, 0, 46),
		colour = UiKit.Theme.Navy,
		stroke = colour,
		strokeTransparency = 0.5,
		padding = { 6, 10, 6, 10 },
	})
	UiKit.label(toast, {
		text = tostring(text),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.White,
		size = UDim2.fromScale(1, 1),
		wrapped = true,
	})
	toast.BackgroundTransparency = 0.1
	task.delay(kind == "mystery" and 6 or 4, function()
		if toast.Parent then
			UiKit.tween(toast, { BackgroundTransparency = 1 }, 0.4)
			task.wait(0.4)
			toast:Destroy()
		end
	end)
	return toast
end

function Hud.Announce(title, body, kind)
	if not banner then
		return
	end
	bannerTitle.Text = tostring(title or "STORE ANNOUNCEMENT")
	bannerBody.Text = tostring(body or "")
	banner.UIStroke.Color = KIND_COLOURS[kind] or UiKit.Theme.Cyan
	banner.Visible = true
	banner.BackgroundTransparency = 0.05
	banner.Position = UDim2.new(0.5, 0, 0, 8)
	UiKit.tween(banner, { Position = UDim2.new(0.5, 0, 0, 16) }, 0.25)
	task.delay(7, function()
		if banner.Visible then
			UiKit.tween(banner, { Position = UDim2.new(0.5, 0, 0, 2), BackgroundTransparency = 1 }, 0.4)
			task.wait(0.4)
			banner.Visible = false
			banner.BackgroundTransparency = 0
		end
	end)
end

function Hud.SetShift(shift)
	if not shift or not shiftStage then
		return
	end
	state.shift = shift
	shiftStage.Text = shift.active and (shift.stageLabel or "SHIFT"):upper()
		or (shift.stageId == "results" and "SHIFT OVER" or "STORE CLOSED")
	shiftStage.TextColor3 = shift.active and UiKit.Theme.Cyan or UiKit.Theme.Silver
	shiftClock.Text = UiKit.formatClock(shift.clock or 22)
	shiftBlurb.Text = shift.blurb or ""
	UiKit.setBar(shiftBar, stageProgress(shift))
	shiftRemaining.Text = shift.active and ("%d:%02d left · %d players · stage %d/%d"):format(
		math.floor((shift.remaining or 0) / 60), (shift.remaining or 0) % 60,
		#Players:GetPlayers(), (shift.stageIndex or 1), #Config.Shift.Stages)
		or "clock in to open the store"
	shiftRemaining.TextColor3 = (shift.paused) and UiKit.Theme.Amber or UiKit.Theme.Silver
end

local profileListeners = {}

-- Panels that need the profile (journal, settings) subscribe here instead of
-- each adding its own HudUpdate listener.
function Hud.OnProfile(fn)
	table.insert(profileListeners, fn)
	if state.profile then
		pcall(fn, state.profile)
	end
end

function Hud.SetProfile(profile)
	if not profile or not cashLabel then
		return
	end
	state.profile = profile
	cashLabel.Text = "$" .. UiKit.formatNumber(profile.cash or 0)
	levelLabel.Text = "LEVEL " .. tostring(profile.level or 1)
	local needed = Config.Economy.LevelCurve(profile.level or 1)
	UiKit.setBar(xpBar, needed > 0 and (profile.xp or 0) / needed or 0)
	repLabel.Text = ("reputation %d"):format(profile.reputation or 50)
	local owned = {}
	for passId, has in pairs(profile.passes or {}) do
		if has then
			table.insert(owned, tostring(passId):upper())
		end
	end
	if profile.cosmetics and profile.cosmetics.tag and profile.cosmetics.tag ~= "" then
		passLabel.Text = "★ " .. profile.cosmetics.tag
	elseif #owned > 0 then
		passLabel.Text = "★ " .. table.concat(owned, " · ")
	else
		passLabel.Text = ""
	end
	for _, fn in ipairs(profileListeners) do
		pcall(fn, profile)
	end
end

function Hud.SetJob(jobId)
	state.job = jobId or "unassigned"
	local label = jobId or "no job yet"
	for _, job in ipairs(Config.Jobs) do
		if job.id == jobId then
			label = job.label
		end
	end
	if jobChipLabel then
		jobChipLabel.Text = "ON SHIFT · " .. label:upper()
	end
end

local actionButtons = {}

-- The label is a function of the current input mode: "Jobs (J)" on a keyboard,
-- "Jobs" plus a face button on a controller, just "Jobs" on a phone.
local function actionLabel(spec)
	if not spec.actionId then
		return spec.text
	end
	local mode = InputMap.Mode()
	if mode == "touch" then
		return spec.text
	end
	return ("%s   %s"):format(spec.text, InputMap.Hint(spec.actionId))
end

local function refreshActionLabels()
	for _, entry in ipairs(actionButtons) do
		if entry.button.Parent then
			entry.button.Text = actionLabel(entry.spec)
		end
	end
end

-- Adds a button to the bottom-right column. `order` keeps the order stable;
-- `actionId` ties its label to the platform's real binding.
function Hud.AddAction(spec)
	local button = UiKit.button(buttonColumn, {
		name = "Action_" .. (spec.id or spec.text),
		text = actionLabel(spec),
		size = UDim2.new(1, 0, 0, spec.tall and 44 or 38),
		textSize = UiKit.Theme.Body,
		colour = spec.colour or UiKit.Theme.Navy,
		textColour = spec.textColour or UiKit.Theme.White,
		strokeColour = spec.strokeColour or UiKit.Theme.Rain,
		order = spec.order or 0,
		onClick = spec.onClick,
	})
	button.LayoutOrder = spec.order or 0
	button.Selectable = true
	button.SelectionOrder = spec.order or 0
	table.insert(actionButtons, { button = button, spec = spec })
	return button
end

-- A modal any panel can borrow. Returns the panel and a close function.
function Hud.Modal(title, width, height)
	if not modalLayer then
		return nil, function() end
	end
	modalLayer.Visible = true
	UiKit.clearLayoutChildren(modalLayer)
	local panel = UiKit.frame(modalLayer, {
		name = "Modal",
		size = fixedSize(width or 520, height or 420),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.DeepNavy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.45,
		padding = 14,
		gradient = { UiKit.Theme.Navy, UiKit.Theme.DeepNavy, 90 },
	})
	UiKit.label(panel, {
		name = "Title",
		text = title,
		size = UDim2.new(1, -44, 0, 24),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Title,
		colour = UiKit.Theme.Cyan,
	})
	local closeButton = UiKit.button(panel, {
		name = "Close",
		text = "✕",
		size = fixedSize(36, 30),
		position = UDim2.new(1, -36, 0, 0),
		colour = UiKit.Theme.Rain,
		textSize = 14,
		radius = UDim.new(0, 8),
		onClick = function()
			modalLayer.Visible = false
			UiKit.clearLayoutChildren(modalLayer)
		end,
	})
	closeButton.AnchorPoint = Vector2.new(1, 0)
	local body = UiKit.scroll(panel, {
		name = "Body",
		size = UDim2.new(1, 0, 1, -32),
		position = UDim2.new(0, 0, 0, 32),
		padding = { 4, 4, 4, 4 },
	})
	return body, function()
		modalLayer.Visible = false
		UiKit.clearLayoutChildren(modalLayer)
	end
end

function Hud.IsModalOpen()
	return modalLayer ~= nil and modalLayer.Visible
end

function Hud.ApplyResponsive()
	if not gui then
		return
	end
	local m = UiKit.Metrics()
	local margin = m.margin
	local scale = m.touch and 1.05 or 1
	if m.compact then
		shiftCard.Size = fixedSize(206 * scale, 86 * scale)
		shiftBlurb.TextSize = 11
		shiftCard.Position = UDim2.new(0, margin, 0, margin)
		buttonColumn.Size = fixedSize(124, 0)
		buttonColumn.Position = UDim2.new(1, -margin, 1, -margin - (m.touch and 26 or 0))
		toastStack.Size = fixedSize(190, 0)
		toastStack.Position = UDim2.new(1, -margin, 0.42, 0)
		banner.Size = UDim2.new(1, -margin * 2, 0, 64)
		banner.Position = UDim2.new(0.5, 0, 0, margin)
		jobChip.Size = fixedSize(148, 36)
		jobChip.Position = UDim2.new(0, margin, 1, -margin)
		hintBar.Visible = false
	else
		shiftCard.Size = fixedSize(m.wide and 292 or 268, 96)
		shiftBlurb.TextSize = UiKit.Theme.Small
		shiftCard.Position = UDim2.new(0, margin, 0, margin)
		buttonColumn.Size = fixedSize(m.wide and 168 or 150, 0)
		buttonColumn.Position = UDim2.new(1, -margin, 1, -margin - 26)
		toastStack.Size = fixedSize(300, 0)
		toastStack.Position = UDim2.new(1, -margin, 0.5, 0)
		banner.Size = fixedSize(m.wide and 520 or 430, 62)
		banner.Position = UDim2.new(0.5, 0, 0, margin)
		jobChip.Size = fixedSize(190, 40)
		jobChip.Position = UDim2.new(0, margin, 1, -margin)
		hintBar.Visible = true
		hintBar.Position = UDim2.new(0.5, 0, 1, -margin)
	end
	UiKit.IsSmallScreen = m.compact
end

function Hud.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "OpenLateHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	UiKit.ApplyScreenGui(gui)
	gui.SelectionImageObject = UiKit.SelectionImage()
	gui.Parent = playerGui

	local root = UiKit.frame(gui, {
		name = "Root",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
	})
	buildShiftCard(root)
	buildProfileCard(root)
	buildJobChip(root)
	buildButtonColumn(root)
	buildToasts(root)
	buildBanner(root)

	modalLayer = UiKit.frame(gui, {
		name = "ModalLayer",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Ink,
		transparency = 0.4,
		corner = false,
		visible = false,
		zindex = 20,
	})

	-- One hint line, built from the real bindings and rebuilt when the player
	-- switches from keyboard to controller to touch.
	hintBar = UiKit.hintBar(root, { "interact", "jobs", "inventory", "shop", "journal", "settings" })
	hintBar.Position = UDim2.new(0.5, 0, 1, -18)
	hintBar.AnchorPoint = Vector2.new(0.5, 1)

	Hud.ApplyResponsive()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Hud.ApplyResponsive)
	InputMap.OnModeChanged(function()
		refreshActionLabels()
		Hud.ApplyResponsive()
	end)

	Net.OnClientEvent("ShiftState", Hud.SetShift)
	Net.OnClientEvent("HudUpdate", function(payload)
		if type(payload) == "table" then
			if payload.profile then
				Hud.SetProfile(payload.profile)
			end
			if payload.shift then
				Hud.SetShift(payload.shift)
			end
		end
	end)
	Net.OnClientEvent("Toast", Hud.Toast)
	Net.OnClientEvent("Announce", Hud.Announce)

	player:GetAttributeChangedSignal("MoJob"):Connect(function()
		Hud.SetJob(player:GetAttribute("MoJob"))
	end)
	return Hud
end

return Hud
