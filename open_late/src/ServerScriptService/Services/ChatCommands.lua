--[[
	ChatCommands.lua
	The slash commands from the brief, available in chat as well as in the
	Control Center console.

	Two rules make this safe:

	  * there is no second permission path. A chat command is handed to
	    `AdminService.RunCommand`, which uses the same `Roles.Sets` table, the same
	    rate limit and the same audit log as the console. If the console would
	    refuse it, chat refuses it.
	  * nothing is read from the client except the text the player typed. A
	    client cannot mark a command as pre-authorised, and a non-staff player
	    typing `/startshift` gets a "not permitted" reply and an audit entry.

	Commands are registered with `TextChatService` (the current chat system) when it
	is available, and `Player.Chatted` is wired as the legacy path so an older or
	custom chat setup still works. Both routes end in the same function.
]]

local Players = game:GetService("Players")

local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)
local AdminService = require(script.Parent.AdminService)

local ChatCommands = {}

-- The aliases the brief asks for. Each maps to the console's own command line.
local ALIASES = {
	"/startshift", "/endshift", "/pause", "/resume", "/resetshift",
	"/settime", "/weather", "/blackout", "/restore", "/event",
	"/spawncustomer", "/announce", "/bring", "/kick",
}

local registered = false

-- Resolved lazily: a headless test harness has no TextChatService, and this
-- module must still load there so the command path can be exercised.
local function chatService()
	local ok, service = pcall(function()
		return game:GetService("TextChatService")
	end)
	return ok and service or nil
end

local function reply(player, text, kind)
	Net.FireClient(player, "Toast", text, kind or "warning")
end

local function handle(player, message)
	if type(message) ~= "string" or message:sub(1, 1) ~= "/" then
		return
	end
	-- Everything after the first word is the argument, exactly as the console
	-- expects it. `/announce text` and `/kick id reason` rely on that.
	local line = message
	local ok, err = AdminService.RunCommand(player, line)
	if ok == false then
		reply(player, err or "command refused")
	end
end

function ChatCommands.Init()
	if registered then
		return ChatCommands
	end
	registered = true

	-- Modern chat: a TextChatCommand per alias, owned by the server.
	local service = chatService()
	pcall(function()
		if not service then
			return
		end
		for _, alias in ipairs(ALIASES) do
			local command = Instance.new("TextChatCommand")
			command.Name = "OL_" .. alias:gsub("^/", "")
			command.PrimaryAlias = alias
			command.SecondaryAlias = ""
			command.Enabled = true
			command.AutocompleteVisible = false
			command.Parent = service:FindFirstChild("TextChatCommands") or service
			command.Triggered:Connect(function(source, text)
				local speaker = source and source.TextSource and source.TextSource.UserId
				local player = speaker and Players:GetPlayerByUserId(speaker)
				if player then
					handle(player, text)
				end
			end)
		end
	end)

	-- Legacy path: works with the old chat system and with custom chat that still
	-- fires Player.Chatted.
	Players.PlayerAdded:Connect(function(player)
		pcall(function()
			player.Chatted:Connect(function(message)
				handle(player, message)
			end)
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		pcall(function()
			player.Chatted:Connect(function(message)
				handle(player, message)
			end)
		end)
	end

	return ChatCommands
end

ChatCommands.Handle = handle
ChatCommands.Aliases = ALIASES

return ChatCommands
