--[[
	Inventory.lua
	What you are carrying, what you have bought, and nothing you have not.

	The panel is a read-only view of the server snapshot that arrives in
	`HudUpdate` — cash, level, upgrades, cosmetics and verified passes. It never
	changes anything: buying an upgrade goes through the shop, and a pass only
	appears as OWNED when the server's MarketplaceService check said so.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local UiKit = require(ReplicatedStorage.Modules.UiKit)

local Hud = require(script.Parent.Hud)

local Inventory = {}

local state = {
	gui = nil,
	body = nil,
	profile = nil,
	open = false,
}

local render = function() end

local function section(title, subtitle)
	local m = UiKit.Metrics()
	local head = UiKit.frame(state.body, {
		name = "Section_" .. title,
		size = UDim2.new(1, 0, 0, 30),
		transparency = 1,
		corner = false,
		zindex = 6,
	})
	UiKit.label(head, {
		text = title,
		size = UDim2.new(1, 0, 0, 16),
		textSize = UiKit.Theme.Small,
		font = UiKit.Theme.FontBold,
		colour = UiKit.Theme.Cyan,
	})
	if subtitle then
		UiKit.label(head, {
			text = subtitle,
			position = UDim2.new(0, 0, 0, 16),
			size = UDim2.new(1, 0, 0, 14),
			textSize = 11,
			colour = UiKit.Theme.Silver,
		})
	end
	return head
end

local function row(name, value, colour, note)
	local m = UiKit.Metrics()
	local card = UiKit.card(state.body, {
		name = "Row_" .. name,
		size = UDim2.new(1, 0, 0, note and (m.compact and 56 or 50) or 40),
		stroke = colour or UiKit.Theme.Rain,
		strokeTransparency = 0.75,
	})
	UiKit.label(card, {
		text = name:upper(),
		size = UDim2.new(0.62, 0, 0, 18),
		textSize = 12,
		font = UiKit.Theme.FontMedium,
		colour = UiKit.Theme.White,
	})
	UiKit.label(card, {
		text = value,
		position = UDim2.new(0.62, 0, 0, 0),
		size = UDim2.new(0.38, 0, 0, 18),
		textSize = 12,
		font = UiKit.Theme.FontCode,
		colour = colour or UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Right,
	})
	if note then
		UiKit.label(card, {
			text = note,
			position = UDim2.new(0, 0, 0, 22),
			size = UDim2.new(1, 0, 0, 14),
			textSize = 11,
			colour = UiKit.Theme.Silver,
		})
	end
	return card
end

render = function()
	if not state.body then
		return
	end
	UiKit.clearLayoutChildren(state.body)
	local profile = state.profile or {}
	local m = UiKit.Metrics()

	local header = UiKit.card(state.body, {
		name = "Header",
		size = UDim2.new(1, 0, 0, m.compact and 92 or 84),
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.5,
	})
	UiKit.label(header, {
		text = ("$%s"):format(UiKit.formatNumber(profile.cash or 0)),
		size = UDim2.new(0.5, 0, 0, 30),
		textSize = m.compact and 24 or 26,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.Amber,
	})
	UiKit.label(header, {
		text = ("LEVEL %d  ·  %d XP  ·  %d SHIFTS"):format(profile.level or 1, profile.xp or 0, profile.shifts or 0),
		position = UDim2.new(0.5, 0, 0, 4),
		size = UDim2.new(0.5, 0, 0, 26),
		textSize = 11,
		colour = UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Right,
	})
	UiKit.label(header, {
		text = ("Reputation %d  ·  %d items scanned  ·  %d sales"):format(
			profile.reputation or 0, profile.itemsScanned or 0, profile.sales or 0),
		position = UDim2.new(0, 0, 0, 38),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Fog or UiKit.Theme.Silver,
	})

	section("STORE UPGRADES", "Bought from the shop with store cash. Permanent, per player.")
	for _, upgrade in ipairs(Config.Economy.Upgrades) do
		local owned = profile.upgrades and profile.upgrades[upgrade.id] == true
		row(upgrade.label, owned and "INSTALLED" or "—", owned and UiKit.Theme.Good or UiKit.Theme.Silver,
			owned and upgrade.blurb or ("$%s · %s"):format(UiKit.formatNumber(upgrade.cost), upgrade.blurb))
	end

	section("UNIFORM & COSMETICS", "Cosmetic only. Nothing here changes how much you earn.")
	local cosmetics = profile.cosmetics or {}
	local anyCosmetic = false
	for _, key in ipairs({ "uniform", "tag", "frame", "title" }) do
		local value = cosmetics[key]
		if type(value) == "string" and value ~= "" then
			anyCosmetic = true
			row(key, value:upper(), UiKit.Theme.Purple)
		end
	end
	if not anyCosmetic then
		row("No cosmetics equipped", "—", UiKit.Theme.Silver,
			"Cosmetics come from Game Passes once the passes are published.")
	end

	section("PASSES", "Verified on the server through MarketplaceService, not by this screen.")
	for _, pass in ipairs(Config.Passes) do
		local configured = pass.passId ~= 0
		local owned = configured and (profile.passes or {})[pass.id] == true
		local value
		local colour
		if owned then
			value, colour = "OWNED", UiKit.Theme.Amber
		elseif configured then
			value, colour = ("%d R$"):format(pass.suggestedPrice), UiKit.Theme.Silver
		else
			value, colour = "NOT PUBLISHED", UiKit.Theme.Silver
		end
		row(pass.name, value, colour, pass.blurb)
	end

	local close = UiKit.button(state.body, {
		name = "Close",
		text = "CLOSE",
		size = UDim2.new(1, 0, 0, m.targetSize),
		colour = UiKit.Theme.Rain,
		order = 99,
		onClick = function()
			Inventory.Close()
		end,
	})
	close.Selectable = true
end

local function build()
	local m = UiKit.Metrics()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoInventory"
	gui.DisplayOrder = 36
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
		size = m.compact and UDim2.new(1, -m.margin * 2, 1, -m.margin * 2) or UDim2.new(0, 560, 1, -m.margin * 2),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Cyan,
		strokeTransparency = 0.6,
		padding = { top = 16, right = 16, bottom = 16, left = 16 },
	})

	UiKit.label(panel, {
		text = "YOUR BAG",
		size = UDim2.new(1, 0, 0, 24),
		textSize = m.compact and 18 or 20,
		font = UiKit.Theme.FontBlack,
		colour = UiKit.Theme.White,
	})
	UiKit.label(panel, {
		text = "Carried items, upgrades, cosmetics and passes.",
		position = UDim2.new(0, 0, 0, 24),
		size = UDim2.new(1, 0, 0, 16),
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})

	local scroll = UiKit.scroll(panel, {
		name = "Scroll",
		size = UDim2.new(1, 0, 1, -56),
		position = UDim2.new(0, 0, 0, 46),
	})
	-- UiKit.scroll already installs a vertical UIListLayout and automatic canvas size.
	scroll.ScrollBarThickness = m.touch and 10 or 6

	state.gui = gui
	state.body = scroll
	UiKit.FocusGroup(scroll)
	render()
end

function Inventory.Layout()
	if state.gui then
		render()
	end
end

function Inventory.Open()
	if not state.gui then
		build()
	end
	state.open = true
	state.gui.Enabled = true
	render()
end

function Inventory.Close()
	state.open = false
	if state.gui then
		state.gui.Enabled = false
	end
end

function Inventory.Toggle()
	if state.open then
		Inventory.Close()
	else
		Inventory.Open()
	end
end

function Inventory.Init()
	build()
	state.gui.Enabled = false

	Hud.OnProfile(function(profile)
		if type(profile) == "table" then
			state.profile = profile
			if state.open then
				render()
			end
		end
	end)

	InputMap.OnAction("inventory", function()
		if Hud.IsModalOpen() and not state.open then
			return
		end
		Inventory.Toggle()
	end)
	InputMap.OnAction("back", function()
		if state.open then
			Inventory.Close()
		end
	end)

	Hud.AddAction({
		id = "Inventory",
		text = "Bag",
		actionId = "inventory",
		order = 14,
		onClick = Inventory.Open,
	})
	return Inventory
end

return Inventory
