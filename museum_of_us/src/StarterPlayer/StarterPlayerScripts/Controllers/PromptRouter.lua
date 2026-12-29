--[[
	PromptRouter.lua
	One listener for every proximity prompt in the building.

	Geometry only names the kind (MoKind) and the room/index; this file decides
	what that means. Prompts are bound on the client through
	ProximityPrompt.PromptTriggered, which fires for the player who triggered it,
	so there is no per-frame scanning and no missed binding when new prompts are
	added at runtime.

	The server has its own listener for the same prompts and remains the only
	thing that writes progress.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local Story = require(ReplicatedStorage.Shared.Story)

local PromptRouter = {}

local player = Players.LocalPlayer
local handlers = {}
local bound = {}

local function handle(prompt)
	local kind = prompt:GetAttribute("MoKind")
	local room = prompt:GetAttribute("MoRoom")
	local index = prompt:GetAttribute("MoIndex")

	if kind == "Memory" then
		local memory = Story.Exhibit(room, index)
		if memory and handlers.onMemory then
			handlers.onMemory(memory)
		end
		Net.Fire("MarkVisited", room, index)
	elseif kind == "Empty" then
		local frame = Story.EmptyFrame(room, index)
		if frame and handlers.onEmpty then
			handlers.onEmpty(frame)
		end
	elseif kind == "Keepsake" then
		if handlers.onStar then
			handlers.onStar(index, prompt.Parent)
		end
		Net.Fire("CollectStar", index)
	elseif kind == "Guestbook" then
		if handlers.onGuestbook then
			handlers.onGuestbook()
		end
	elseif kind == "Catalogue" then
		if handlers.onCatalogue then
			handlers.onCatalogue()
		end
	elseif kind == "Finale" then
		if handlers.onLetter then
			handlers.onLetter()
		end
	elseif kind ~= nil then
		warn("[Museum] unknown prompt kind: " .. tostring(kind))
	end
end

local function bind(prompt)
	if bound[prompt] or not prompt:IsA("ProximityPrompt") then
		return
	end
	bound[prompt] = true
	prompt.PromptTriggered:Connect(function(who)
		if who ~= player then
			return
		end
		local ok, err = pcall(handle, prompt)
		if not ok then
			warn("[Museum] prompt failed: " .. tostring(err))
		end
	end)
end

function PromptRouter.Init(modules)
	handlers = modules or {}

	local root = Workspace:WaitForChild("Museum", 30)
	if not root then
		warn("[Museum] no Museum folder - prompts are not bound")
		return
	end
	for _, descendant in ipairs(root:GetDescendants()) do
		bind(descendant)
	end
	root.DescendantAdded:Connect(bind)
end

-- Taking a star should visibly remove it for this player only.
function PromptRouter.HideStar(promptPart)
	if not promptPart then
		return
	end
	promptPart.Transparency = 1
	local prompt = promptPart:FindFirstChild("Prompt")
	if prompt then
		prompt.Enabled = false
	end
	for _, child in ipairs(promptPart:GetChildren()) do
		if child:IsA("PointLight") then
			child.Enabled = false
		end
	end
end

return PromptRouter
