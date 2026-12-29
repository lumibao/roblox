--[[
	MuseumService.lua
	The only script that changes the building.

	It owns: remote events, progress validation, brass stars, the guestbook, the
	finale (lid, letter, light, prompt) and a safety net that puts a fallen player
	back on the floor. Everything visual on the client reacts to state; nothing
	here trusts a client for anything that matters.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Story = require(ReplicatedStorage.Shared.Story)
local Keepsakes = require(ReplicatedStorage.Shared.Keepsakes)
local DataService = require(script.Parent.DataService)

local MuseumService = {}

local remotes = Net.Server()
local finaleUnlockedFor = {}

local function museumRoot()
	return Workspace:WaitForChild("Museum", 30)
end

local function findPart(name)
	local root = museumRoot()
	if not root then
		return nil
	end
	return root:FindFirstChild(name, true)
end

------------------------------------------------------------------------- state

local function pushState(player, toast)
	local snapshot = DataService.Snapshot(player)
	if not snapshot then
		return
	end
	local complete = snapshot.visitedCount >= Story.TotalExhibits
	snapshot.complete = complete
	snapshot.total = Story.TotalExhibits
	remotes.State:FireClient(player, snapshot)
	if complete and not finaleUnlockedFor[player.UserId] then
		MuseumService.UnlockFinale(player, snapshot)
	end
	if toast then
		remotes.Toast:FireClient(player, toast)
	end
end

MuseumService.PushState = pushState

------------------------------------------------------------------------- finale

function MuseumService.UnlockFinale(player, snapshot)
	if finaleUnlockedFor[player.UserId] then
		return
	end
	finaleUnlockedFor[player.UserId] = true

	local lid = findPart("Finale_Lid")
	local letter = findPart("Finale_Letter")
	local spot = findPart("Finale_Spot")
	local prompt = findPart("FinalePrompt")
	local spotLight = spot and spot:FindFirstChild("FinaleSpot")

	remotes.FinaleStage:FireClient(player, "unlocked")

	if lid then
		TweenService:Create(lid, TweenInfo.new(3.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			CFrame = lid.CFrame * CFrame.new(0, 5.5, -6.0),
		}):Play()
	end
	if letter then
		task.delay(1.1, function()
			TweenService:Create(letter, TweenInfo.new(3.0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(0, 3.6, 0),
			}):Play()
		end)
	end
	if spotLight then
		task.delay(1.6, function()
			TweenService:Create(spotLight, TweenInfo.new(2.4), { Brightness = 2.6 }):Play()
		end)
	end
	if prompt then
		-- the finale film runs about twelve seconds; the letter unlocks after it
		task.delay(13.0, function()
			prompt.Enabled = true
		end)
	end
	task.delay(13.4, function()
		if player.Parent then
			remotes.FinaleStage:FireClient(player, "revealed")
		end
	end)
end

------------------------------------------------------------------------- prompts

local function withinStuds(player, part, studs)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not part then
		return false
	end
	return (root.Position - part.Position).Magnitude <= studs
end

local function handlePrompt(prompt, player)
	local kind = prompt:GetAttribute("MoKind")
	local room = prompt:GetAttribute("MoRoom")
	local index = prompt:GetAttribute("MoIndex")

	if kind == "Memory" or kind == "Empty" then
		if not withinStuds(player, prompt.Parent, 22) then
			return
		end
		if kind == "Memory" then
			local isNew = DataService.MarkVisited(player, room, index)
			pushState(player, isNew and "Exhibit recorded." or nil)
		end
	elseif kind == "Keepsake" then
		local star = Keepsakes.Get(index)
		if not star then
			return
		end
		if not withinStuds(player, prompt.Parent, 26) then
			return
		end
		if DataService.AddStar(player, index) then
			pushState(player, "Brass star " .. tostring(index) .. " of " .. tostring(Keepsakes.Count) .. " found.")
		end
	elseif kind == "Guestbook" then
		pushState(player)
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	local ok, err = pcall(handlePrompt, prompt, player)
	if not ok then
		warn("[Museum] prompt error: " .. tostring(err))
	end
end)

------------------------------------------------------------------------ remotes

remotes.MarkVisited.OnServerEvent:Connect(function(player, room, index)
	if type(room) ~= "string" or type(index) ~= "number" then
		return
	end
	if not Story.Exhibit(room, index) then
		return
	end
	if not withinStuds(player, findPart(string.format("Frame_%s_%d", room, math.floor(index))), 26) then
		return
	end
	DataService.MarkVisited(player, room, index)
	pushState(player)
end)

remotes.CollectStar.OnServerEvent:Connect(function(player, index)
	if type(index) ~= "number" then
		return
	end
	if not withinStuds(player, findPart(string.format("Keepsake_%d", math.floor(index))), 30) then
		return
	end
	if DataService.AddStar(player, index) then
		pushState(player)
	end
end)

remotes.SetGuestbook.OnServerEvent:Connect(function(player, text)
	if not DataService.SetGuestbook(player, text) then
		return
	end
	DataService.Save(player)
	local nameplate = findPart("Guestbook_Nameplate")
	local gui = nameplate and nameplate:FindFirstChild("NameplateGui")
	local label = gui and gui:FindFirstChild("GuestName")
	if label then
		label.Text = string.upper(text)
	end
	pushState(player, "Signed. The museum will remember you.")
end)

remotes.TeleportTo.OnServerEvent:Connect(function(player, room, index)
	if type(room) ~= "string" or type(index) ~= "number" then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local marker = findPart(string.format("View_%s_%d", room, math.floor(index)))
	if not root or not marker then
		return
	end
	character:PivotTo(marker.CFrame + Vector3.new(0, 3.0, 0))
end)

remotes.RequestState.OnServerEvent:Connect(function(player)
	pushState(player)
end)

------------------------------------------------------------------------- boot

function MuseumService.Start()
	Players.PlayerAdded:Connect(function(player)
		local profile = DataService.Load(player)
		task.delay(1.5, function()
			pushState(player, profile.sessionOnly and Config.Saving.StudioWarning or nil)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		DataService.Drop(player)
		finaleUnlockedFor[player.UserId] = nil
	end)

	DataService.StartAutosave()

	-- walk speed: a museum is walked, not sprinted
	local function fitCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.WalkSpeed = 14
			humanoid.JumpPower = 42
		end
	end
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(fitCharacter)
		if player.Character then
			fitCharacter(player.Character)
		end
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		player.CharacterAdded:Connect(fitCharacter)
		if player.Character then
			fitCharacter(player.Character)
		end
	end

	-- safety net: nothing should fall out of a museum, but if it happens, put
	-- the player back on the entrance floor instead of letting them drop forever
	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root and root.Position.Y < -18 then
					local spawn = findPart("Spawn_Museum")
					if spawn then
						character:PivotTo(spawn.CFrame + Vector3.new(0, 4.0, 0))
					end
				end
			end
		end
	end)

	print("[Museum] service running: " .. tostring(Story.TotalExhibits) .. " exhibits, "
		.. tostring(Keepsakes.Count) .. " keepsakes")
end

return MuseumService
