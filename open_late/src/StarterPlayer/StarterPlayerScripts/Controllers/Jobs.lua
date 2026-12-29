--[[
	Jobs.lua
	Clock in as one of five jobs. The job only decides where you start and what
	the HUD calls you — everyone can work every station — but it is what makes a
	co-op shift feel like a rota rather than a free-for-all.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(ReplicatedStorage.Modules.UiKit)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local InputMap = require(ReplicatedStorage.Modules.InputMap)
local Hud = require(script.Parent.Hud)

local Jobs = {}

function Jobs.Open()
	local body, close = Hud.Modal("CLOCK IN  ·  CHOOSE A JOB", 560, 470)
	if not body then
		return
	end
	UiKit.label(body, {
		text = "You can work any station — the job decides where you start and how the screen introduces you.",
		size = UDim2.new(1, 0, 0, 34),
		textSize = UiKit.Theme.Small,
		colour = UiKit.Theme.Silver,
		valign = Enum.TextYAlignment.Top,
	})
	for index, job in ipairs(Config.Jobs) do
		local card = UiKit.card(body, {
			name = "Job_" .. job.id,
			size = UDim2.new(1, 0, 0, 78),
			stroke = UiKit.Theme.Purple,
			strokeTransparency = 0.6,
		})
		card.LayoutOrder = index
		UiKit.label(card, {
			text = job.label:upper(),
			size = UDim2.new(1, -110, 0, 20),
			font = UiKit.Theme.FontBold,
			textSize = UiKit.Theme.Body,
			colour = UiKit.Theme.White,
		})
		UiKit.label(card, {
			text = job.blurb,
			position = UDim2.new(0, 0, 0, 20),
			size = UDim2.new(1, -110, 0, 36),
			textSize = UiKit.Theme.Small,
			colour = UiKit.Theme.Silver,
			valign = Enum.TextYAlignment.Top,
		})
		UiKit.button(card, {
			text = "Clock in",
			size = UDim2.fromOffset(96, 34),
			position = UDim2.new(1, -96, 0, 0),
			colour = UiKit.Theme.Rain,
			onClick = function()
				Net.FireServer("JobSelect", job.id)
				Hud.SetJob(job.id)
				close()
			end,
		})
	end
end

function Jobs.Init()
	Hud.AddAction({
		id = "Jobs",
		text = "Jobs",
		actionId = "jobs",
		order = 10,
		onClick = Jobs.Open,
	})
	InputMap.OnAction("jobs", function()
		if not Hud.IsModalOpen() then
			Jobs.Open()
		end
	end)
	return Jobs
end

return Jobs
