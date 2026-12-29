--[[
	ShopPanel.lua
	Game Passes and store upgrades.

	Prices are whatever Roblox says they are: the server reads `GetProductInfo`
	and sends the number it got. A pass the Owner has not created yet is shown as
	unavailable rather than sold for a made-up price.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Hud = require(script.Parent.Hud)

local ShopPanel = {}

local body
local closeModal
local tab = "passes"
local lastData = { passes = nil, upgrades = nil }

local function renderPasses(data)
	for index, pass in ipairs(data.passes or {}) do
		local card = UiKit.card(body, {
			name = "Pass_" .. pass.id,
			size = UDim2.new(1, 0, 0, 118),
			stroke = UiKit.Theme.Amber,
			strokeTransparency = 0.55,
		})
		card.LayoutOrder = index
		UiKit.label(card, {
			text = pass.name:upper(),
			size = UDim2.new(1, -120, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.Amber,
		})
		UiKit.badge(card, pass.owned and "OWNED" or (pass.purchasable and "AVAILABLE" or "NOT CREATED"),
			pass.owned and UiKit.Theme.Good or (pass.purchasable and UiKit.Theme.Cyan or UiKit.Theme.Rain),
			UDim2.fromOffset(104, 20)).Position = UDim2.new(1, -104, 0, 0)
		UiKit.label(card, {
			text = pass.blurb,
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, -120, 0, 20),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
		})
		UiKit.label(card, {
			text = table.concat(pass.perks or {}, "  ·  "),
			position = UDim2.new(0, 0, 0, 40),
			size = UDim2.new(1, -120, 0, 36),
			textSize = 11,
			colour = UiKit.Theme.Silver,
			valign = Enum.TextYAlignment.Top,
		})
		local priceText = pass.purchasable and ("R$ " .. tostring(pass.price)) or "unavailable"
		local buy = UiKit.button(card, {
			text = pass.owned and "Owned" or priceText,
			size = UDim2.new(0, 110, 0, 34),
			position = UDim2.new(1, -110, 0, 60),
			colour = pass.owned and UiKit.Theme.Rain or UiKit.Theme.Cyan,
			textColour = pass.owned and UiKit.Theme.Silver or UiKit.Theme.Ink,
			onClick = function()
				if not pass.owned and pass.purchasable then
					Net.FireServer("ShopRequest", "prompt", pass.id)
				end
			end,
		})
		if not pass.purchasable then
			buy.BackgroundTransparency = 0.6
		end
	end
	local footer = UiKit.label(body, {
		size = UDim2.new(1, 0, 0, 40),
		text = "Passes are created by the owner in the Creator Dashboard; until then this list is honest about it.",
		textSize = 11,
		colour = UiKit.Theme.Silver,
	})
	footer.LayoutOrder = 99
end

local function renderUpgrades(data)
	UiKit.label(body, {
		text = ("STORE CASH  $%s"):format(UiKit.formatNumber(data.cash or 0)),
		size = UDim2.new(1, 0, 0, 22),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Body,
		colour = UiKit.Theme.Amber,
	})
	for index, upgrade in ipairs(data.upgrades or {}) do
		local card = UiKit.card(body, {
			name = "Upgrade_" .. upgrade.id,
			size = UDim2.new(1, 0, 0, 84),
			stroke = UiKit.Theme.Cyan,
			strokeTransparency = 0.6,
		})
		card.LayoutOrder = index + 1
		UiKit.label(card, {
			text = upgrade.label:upper(),
			size = UDim2.new(1, -120, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.White,
		})
		UiKit.label(card, {
			text = upgrade.blurb or "",
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, -120, 0, 20),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
		})
		UiKit.button(card, {
			text = upgrade.owned and "Installed" or ("$" .. UiKit.formatNumber(upgrade.cost)),
			size = UDim2.new(0, 110, 0, 34),
			position = UDim2.new(1, -110, 0, 20),
			colour = upgrade.owned and UiKit.Theme.Rain or UiKit.Theme.Cyan,
			textColour = upgrade.owned and UiKit.Theme.Silver or UiKit.Theme.Ink,
			onClick = function()
				if not upgrade.owned then
					Net.FireServer("ShopRequest", "buyUpgrade", upgrade.id)
				end
			end,
		})
	end
end

local function render()
	if not body then
		return
	end
	local tabRow = body:FindFirstChild("Tabs")
	if tabRow then
		tabRow:Destroy()
	end
	UiKit.clearLayoutChildren(body)
	local tabs = UiKit.frame(body, {
		name = "Tabs",
		size = UDim2.new(1, 0, 0, 40),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 8, direction = Enum.FillDirection.Horizontal },
	})
	tabs.LayoutOrder = -1
	for _, spec in ipairs({ { "GAME PASSES", "passes" }, { "STORE UPGRADES", "upgrades" } }) do
		local id = spec[2]
		UiKit.button(tabs, {
			text = spec[1],
			size = UDim2.fromOffset(150, 34),
			textSize = UiKit.Theme.Small,
			colour = tab == id and UiKit.Theme.Rain or UiKit.Theme.Navy,
			textColour = tab == id and UiKit.Theme.Cyan or UiKit.Theme.Silver,
			onClick = function()
				tab = id
				Net.FireServer("ShopRequest", id)
				render()
			end,
		})
	end
	if tab == "passes" then
		if lastData.passes then
			renderPasses(lastData.passes)
		else
			UiKit.label(body, { text = "asking Roblox for prices…", textSize = UiKit.Theme.Small })
		end
	else
		if lastData.upgrades then
			renderUpgrades(lastData.upgrades)
		else
			UiKit.label(body, { text = "asking the server for the store's upgrades…", textSize = UiKit.Theme.Small })
		end
	end
end

function ShopPanel.Open()
	tab = "passes"
	body, closeModal = Hud.Modal("STORE  ·  PASSES & UPGRADES", 600, 520)
	if not body then
		return
	end
	render()
	Net.FireServer("ShopRequest", "passes")
end

function ShopPanel.Init()
	Hud.AddAction({ id = "Shop", text = "Shop (B)", order = 20, onClick = ShopPanel.Open })
	Net.OnClientEvent("ShopData", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.passes then
			lastData.passes = data
			if tab == "passes" then
				render()
			end
		elseif data.upgrades then
			lastData.upgrades = data
			if tab == "upgrades" then
				render()
			end
		end
	end)
	Net.OnClientEvent("PurchaseResult", function(id, status)
		if status == "granted" then
			Hud.Toast("Granted.", "reward")
		elseif status == "cancelled" then
			Hud.Toast("Purchase cancelled.", "warning")
		else
			Hud.Toast(tostring(status), "warning")
		end
		Net.FireServer("ShopRequest", tab)
	end)
	return ShopPanel
end

return ShopPanel
