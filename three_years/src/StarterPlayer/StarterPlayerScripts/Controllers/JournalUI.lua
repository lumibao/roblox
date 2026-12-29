--[[
	JournalUI.lua
	The memory journal.

	It records what the player has actually experienced:
		* chapters visited / unlocked
		* every memory, with read state (from player attributes)
		* the letter state
		* an honest persistence notice when Studio API access is off

	It is also the only place where a chapter is revisited, so the player can
	wander back to any moment they have already lived through. Nothing here is
	a fake button: "Revisit" teleports, memory rows open the real reader.

	Server-sent shape:
		chapters = { { number, id, title, date, eyebrow, blurb, memories = {...} } }
		summary  = { unlocked, memoriesRead, memoriesTotal, letterRead, sessionOnly }
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)
local Net = require(ReplicatedStorage.Shared.Net)

local StageUI = require(script.Parent.StageUI)
local MemoryUI = require(script.Parent.MemoryUI)
local AudioController = require(script.Parent.AudioController)

local JournalUI = {}

local openRoot = nil

local function readState(player, memoryId)
	return player:GetAttribute("TYMemory_" .. memoryId) == true
end

local function chapterVisited(player, chapterId)
	return player:GetAttribute("TYVisited_" .. chapterId) == true
end

function JournalUI.Close()
	if openRoot then
		local root = openRoot
		openRoot = nil
		UIUtil.fade(root, 1, 0.2)
		task.delay(0.25, function()
			root:Destroy()
		end)
	end
end

function JournalUI.IsOpen()
	return openRoot ~= nil
end

-- options: { onTravel = function(chapterNumber), onClose = function() }
function JournalUI.Show(chapters, summary, options)
	options = options or {}
	if openRoot then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	AudioController.Play("SFX_PageTurn")

	local root = UIUtil.frame({
		Name = "JournalModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Palette.Ink,
		BackgroundTransparency = 1,
		Active = true,
		Parent = StageUI.Layer("Modal"),
	})
	openRoot = root

	local panel = UIUtil.frame({
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0.92, 0),
		BackgroundColor3 = Config.Palette.Ink,
		Parent = root,
	})
	UIUtil.corner(panel, UDim.new(0, 14))
	UIUtil.stroke(panel, Config.Palette.Gold, 1, 0.55)
	UIUtil.new("UISizeConstraint", { MaxSize = Vector2.new(880, 660), Parent = panel })

	UIUtil.label("OUR MEMORY JOURNAL", {
		Position = UDim2.new(0, 22, 0, 16),
		Size = UDim2.new(1, -100, 0, 18),
		Font = Config.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Config.Palette.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	UIUtil.label(Config.Format(Config.Title), {
		Position = UDim2.new(0, 22, 0, 34),
		Size = UDim2.new(1, -100, 0, 30),
		Font = Config.Fonts.Display,
		TextSize = 22,
		TextScaled = true,
		TextColor3 = Config.Palette.Paper,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	local progressText = string.format("Memories read: %d / %d", summary.memoriesRead or 0, summary.memoriesTotal or 0)
	if summary.letterRead then
		progressText = progressText .. "   ·   Letter opened"
	end
	if summary.sessionOnly then
		progressText = progressText .. "\nSession only — enable Studio API access to save progress."
	end

	UIUtil.label(progressText, {
		Position = UDim2.new(0, 22, 0, 66),
		Size = UDim2.new(1, -100, 0, 34),
		Font = Config.Fonts.Body,
		TextSize = 12,
		TextColor3 = Config.Palette.Mist,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextTransparency = 0.2,
		Parent = panel,
	})

	local closeButton = UIUtil.button("✕", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 14),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = Config.Palette.Paper,
		BackgroundTransparency = 0.85,
		TextColor3 = Config.Palette.Paper,
		Font = Config.Fonts.Heading,
		TextSize = 16,
		Parent = panel,
		OnActivated = function()
			JournalUI.Close()
			if options.onClose then
				options.onClose()
			end
		end,
	})
	UIUtil.corner(closeButton, UDim.new(0, 19))

	local list = UIUtil.new("ScrollingFrame", {
		Name = "Chapters",
		Position = UDim2.new(0, 16, 0, 106),
		Size = UDim2.new(1, -32, 1, -126),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Config.Palette.Gold,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	})
	UIUtil.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
		Parent = list,
	})

	for _, chapter in ipairs(chapters or {}) do
		local unlocked = chapter.number <= (summary.unlocked or 1)
		local visited = chapterVisited(player, chapter.id)
		local accent = Config.Palette.Gold

		local card = UIUtil.frame({
			Name = chapter.id,
			LayoutOrder = chapter.number,
			Size = UDim2.new(1, -14, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Config.Palette.Paper,
			BackgroundTransparency = unlocked and 0.92 or 0.97,
			Parent = list,
		})
		UIUtil.corner(card, UDim.new(0, 10))
		UIUtil.stroke(card, accent, 1, unlocked and 0.6 or 0.9)
		UIUtil.padding(card, 12)

		UIUtil.new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
			Parent = card,
		})

		local header = UIUtil.frame({
			LayoutOrder = 1,
			Size = UDim2.new(1, -10, 0, 46),
			BackgroundTransparency = 1,
			Parent = card,
		})

		UIUtil.label(string.upper(chapter.eyebrow) .. "  ·  " .. chapter.date, {
			Size = UDim2.new(1, -120, 0, 16),
			Font = Config.Fonts.Heading,
			TextSize = 10,
			TextColor3 = Config.Palette.Gold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = unlocked and 0.1 or 0.5,
			Parent = header,
		})

		UIUtil.label(Config.Format(chapter.title), {
			Position = UDim2.new(0, 0, 0, 16),
			Size = UDim2.new(1, -120, 0, 24),
			Font = Config.Fonts.Heading,
			TextSize = 17,
			TextScaled = true,
			TextColor3 = Config.Palette.Paper,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = unlocked and 0 or 0.55,
			Parent = header,
		})

		if unlocked then
			local revisit = UIUtil.button(visited and "Revisit" or "Enter", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(96, 32),
				BackgroundColor3 = Config.Palette.Ink,
				BackgroundTransparency = 0.2,
				TextColor3 = Config.Palette.Paper,
				Font = Config.Fonts.Body,
				TextSize = 13,
				Parent = header,
				OnActivated = function()
					JournalUI.Close()
					if options.onTravel then
						options.onTravel(chapter.number)
					end
				end,
			})
			UIUtil.corner(revisit, UDim.new(0, 8))
			UIUtil.stroke(revisit, Config.Palette.Gold, 1, 0.5)
		else
			UIUtil.label("locked", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(80, 20),
				Font = Config.Fonts.Body,
				TextSize = 12,
				TextColor3 = Config.Palette.Mist,
				TextTransparency = 0.5,
				Parent = header,
			})
		end

		for memoryIndex, memory in ipairs(chapter.memories) do
			local read = readState(player, memory.id)
			local row = UIUtil.frame({
				LayoutOrder = 10 + memoryIndex,
				Size = UDim2.new(1, -10, 0, 26),
				BackgroundTransparency = 1,
				Parent = card,
			})

			UIUtil.label(read and "◆" or "◇", {
				Size = UDim2.fromOffset(18, 26),
				Font = Config.Fonts.Body,
				TextSize = 12,
				TextColor3 = read and Config.Palette.Gold or Config.Palette.Mist,
				TextTransparency = unlocked and (read and 0 or 0.4) or 0.6,
				Parent = row,
			})

			local memoryButton = UIUtil.button(Config.Format(memory.title), {
				Position = UDim2.new(0, 18, 0, 0),
				Size = UDim2.new(1, -110, 0, 26),
				BackgroundTransparency = 1,
				Font = Config.Fonts.Body,
				TextSize = 14,
				TextColor3 = Config.Palette.Paper,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTransparency = unlocked and (read and 0.15 or 0) or 0.6,
				Parent = row,
				OnActivated = function()
					if not unlocked then
						StageUI.Notice({
							title = "Not yet",
							body = chapter.eyebrow .. " — " .. chapter.title .. " comes first.",
							accent = Config.Palette.Mist,
						})
						return
					end
					MemoryUI.Show(memory.id)
				end,
			})
			memoryButton:SetAttribute("FadeIgnore", true)

			UIUtil.label(memory.date or "", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.fromOffset(104, 26),
				Font = Config.Fonts.Body,
				TextSize = 10,
				TextColor3 = Config.Palette.Mist,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTransparency = 0.5,
				Parent = row,
			})
		end
	end

	UIUtil.fade(root, 0, 0.3)

	local function onInput(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			JournalUI.Close()
		end
	end
	local connection
	connection = game:GetService("UserInputService").InputBegan:Connect(onInput)
	root.Destroying:Connect(function()
		if connection then
			connection:Disconnect()
		end
	end)
end

return JournalUI
