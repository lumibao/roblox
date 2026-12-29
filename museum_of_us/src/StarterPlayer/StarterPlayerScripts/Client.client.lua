--[[
	Client.client.lua
	Boot order, and nothing else: make the modules, wire them to the server, play
	the opening film, then get out of the way.

	Every controller is independent; this file is the only place that knows they
	exist at the same time.

	Two worlds live here now. Inside, the museum owns the light, the sound and the
	prompts. Outside, the open world owns them: SkyController writes Lighting when
	you are outdoors, ZoneController decides which district you are standing in,
	and the district films play once each, the first time you walk in.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
if not Shared then
	warn("[Museum] Shared modules missing - place is broken")
	return
end

local Controllers = script.Parent:WaitForChild("Controllers")

local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Rooms = require(Shared.Rooms)
local Story = require(Shared.Story)
local World = require(Shared.World)
local Keepsakes = require(Shared.Keepsakes)

local ClientState = require(Controllers.ClientState)
local CameraRig = require(Controllers.CameraRig)
local RoomTracker = require(Controllers.RoomTracker)
local LightingController = require(Controllers.LightingController)
local AudioController = require(Controllers.AudioController)
local SpotlightController = require(Controllers.SpotlightController)
local HUD = require(Controllers.HUD)
local FrameUI = require(Controllers.FrameUI)
local CatalogueUI = require(Controllers.CatalogueUI)
local LetterUI = require(Controllers.LetterUI)
local GuestbookUI = require(Controllers.GuestbookUI)
local PromptRouter = require(Controllers.PromptRouter)
local FinaleController = require(Controllers.FinaleController)

local WorldStateController = require(Controllers.WorldStateController)
local SkyController = require(Controllers.SkyController)
local ZoneController = require(Controllers.ZoneController)
local DiscoveryController = require(Controllers.DiscoveryController)
local DialogueUI = require(Controllers.DialogueUI)
local JournalUI = require(Controllers.JournalUI)
local PoseController = require(Controllers.PoseController)
local CompanionController = require(Controllers.CompanionController)
local GardenController = require(Controllers.GardenController)

local introPlayed = false
local hintShown = false

local function anyOverlayOpen()
	return FrameUI.IsOpen() or CatalogueUI.IsOpen() or LetterUI.IsOpen()
		or GuestbookUI.IsOpen() or DiscoveryController.IsOpen() or JournalUI.IsOpen()
end

local function hideCollectedStars()
	local museum = Workspace:FindFirstChild("Museum")
	local folder = museum and museum:FindFirstChild("Keepsakes")
	if not folder then
		return
	end
	for index = 1, Keepsakes.Count do
		if ClientState.HasStar(index) then
			PromptRouter.HideStar(folder:FindFirstChild(string.format("Keepsake_%d", index)))
		end
	end
end

local function playFilm(key, shots, hint)
	if not shots or #shots == 0 then
		return
	end
	if CameraRig.IsPlaying() or anyOverlayOpen() then
		return
	end
	HUD.SetCinematic(true)
	AudioController.Play(key == "garden" and "music_garden" or "music_wing")
	CameraRig.Play(shots, { onLine = HUD.Subtitle })
	HUD.ClearSubtitle()
	HUD.SetCinematic(false)
	HUD.SetHint(hint)
end

local function playWingFilm(roomId)
	local definition = Rooms.Get(roomId)
	if not definition or not definition.Cinematic then
		return
	end
	if ClientState.SessionSeen("film_" .. roomId) then
		return
	end
	ClientState.MarkSessionSeen("film_" .. roomId)
	local film = Story.Cinematics[roomId]
	if not film then
		return
	end
	task.spawn(function()
		task.wait(0.8)
		playFilm(roomId, film.shots, "E or tap a lit frame to read it   ·   TAB for the catalogue")
	end)
end

local function playDistrictFilm(districtId)
	if ClientState.SessionSeen("film_" .. districtId) then
		return
	end
	local film = World.Cinematics[districtId]
	if not film then
		return
	end
	ClientState.MarkSessionSeen("film_" .. districtId)
	task.spawn(function()
		task.wait(0.6)
		playFilm(districtId, film.shots, "E reads whatever is in front of you   ·   J for the journal")
	end)
end

local function wireState()
	Net.On("State", function(payload)
		ClientState.Apply(payload)
		HUD.SetStats(ClientState.Snapshot())
		SpotlightController.RefreshRead()
		hideCollectedStars()
		GardenController.RefreshLanterns()
		if ClientState.Snapshot().sessionOnly and not hintShown then
			hintShown = true
			HUD.Toast(Config.Saving.StudioWarning, 6)
		end
	end)
	Net.On("Toast", function(text)
		HUD.Toast(text)
	end)
	Net.On("WorldState", function(payload)
		WorldStateController.Apply(payload)
	end)
	Net.On("WorldClock", function(hour, weather)
		SkyController.SetHour(hour)
		SkyController.SetWeather(weather)
	end)
	Net.On("NpcLine", function(npcId, line, index, total)
		DialogueUI.Open(npcId, line, index, total)
	end)
	Net.On("QuestDone", function(questId)
		local quest = World.Quest(questId)
		if quest then
			HUD.Toast("DONE  ·  " .. quest.title .. "  ·  " .. quest.reward, 7)
			AudioController.Play("sfx_star")
		end
	end)
end

local function wirePrompts()
	PromptRouter.Init({
		onMemory = function(memory)
			AudioController.Play("sfx_frame")
			FrameUI.Open(memory)
			HUD.SetHint("NEXT / PREV move through the wing   ·   ESC closes")
		end,
		onEmpty = function(frame)
			FrameUI.OpenEmpty(frame)
		end,
		onCatalogue = function()
			CatalogueUI.Toggle()
		end,
		onGuestbook = function()
			GuestbookUI.Open()
		end,
		onLetter = function()
			LetterUI.Open()
		end,
		onStar = function(index, promptPart)
			PromptRouter.HideStar(promptPart)
			AudioController.Play("sfx_star")
			HUD.Toast("Brass star found. " .. tostring(ClientState.StarCount() + 1)
				.. " of " .. tostring(Keepsakes.Count) .. ".")
		end,
		onNpc = function(npcId)
			AudioController.Play("sfx_frame")
		end,
		onDiscovery = function(key)
			AudioController.Play("sfx_discover")
			DiscoveryController.Open(key)
			HUD.SetHint("E or ESC closes the memory   ·   J opens the journal")
		end,
		onGardenLetter = function()
			GardenController.ReadLetter(LetterUI, CameraRig, HUD, AudioController)
		end,
	})
end

local function applyDistrict(districtId)
	local district = World.Districts[districtId]
	if not district then
		return
	end
	HUD.SetRoom(district.Label, district.Subtitle)
	AudioController.SetRoom(districtId)
	SkyController.SetIndoor(false)
	if introPlayed then
		playDistrictFilm(districtId)
	end
end

local function wireRooms()
	RoomTracker.OnChanged(function(roomId)
		if roomId then
			local definition = Rooms.Get(roomId)
			LightingController.SetRoom(roomId)
			AudioController.SetRoom(roomId)
			SkyController.SetIndoor(true)
			if definition then
				HUD.SetRoom(definition.Display, definition.Subtitle)
			end
			if not introPlayed then
				return
			end
			playWingFilm(roomId)
		else
			SkyController.SetIndoor(false)
		end
	end)
	RoomTracker.Start()

	ZoneController.OnEnter(function(districtId, previous, secret)
		if secret then
			AudioController.Play("sfx_secret")
			HUD.Toast("A hidden place: " .. secret.title, 6)
			return
		end
		if districtId then
			applyDistrict(districtId)
		elseif previous then
			HUD.SetRoom(Rooms.Outdoor.Display, Rooms.Outdoor.Subtitle)
		end
	end)
	ZoneController.Start()
end

local function playIntro()
	introPlayed = true
	HUD.SetCinematic(true)
	AudioController.Play("music_intro")
	CameraRig.Play(Story.Cinematics.intro.shots, { onLine = HUD.Subtitle })
	HUD.ClearSubtitle()
	HUD.SetCinematic(false)
	HUD.SetHint("Walk. Nothing here is locked   ·   TAB for the catalogue   ·   J for the journal")
	task.delay(6, function()
		if not anyOverlayOpen() then
			HUD.Toast("Walk out the front doors and the map keeps going: nine districts, one garden.", 6)
		end
	end)
	task.delay(16, function()
		if not anyOverlayOpen() then
			HUD.Toast("H calls someone to walk with you. G holds hands. J remembers everything.", 6)
		end
	end)
end

local function announceReady()
	local playerGui = player:FindFirstChild("PlayerGui")
	if playerGui and not playerGui:FindFirstChild("MoReady") then
		local flag = Instance.new("BoolValue")
		flag.Name = "MoReady"
		flag.Parent = playerGui
	end
end

local function boot()
	HUD.Init({
		onCatalogue = function()
			CatalogueUI.Toggle()
		end,
		onSkip = function()
			CameraRig.Skip()
		end,
	})
	LightingController.Init()
	AudioController.Init()
	SpotlightController.Init()
	SpotlightController.Start()
	FrameUI.Init()
	CatalogueUI.Init()
	LetterUI.Init()
	GuestbookUI.Init()
	FinaleController.Init()

	SkyController.Init()
	SkyController.SetHour(World.Clock.StartHour)
	SkyController.SetWeather("clear")
	DiscoveryController.Init()
	DialogueUI.Init()
	JournalUI.Init()
	PoseController.Init()
	CompanionController.Init()
	GardenController.Init()

	wireState()
	wirePrompts()
	wireRooms()

	local startRoom = RoomTracker.Current() or "vestibule"
	local definition = Rooms.Get(startRoom) or Rooms.Get("vestibule")
	HUD.SetRoom(definition.Display, definition.Subtitle)
	HUD.SetStats({ visitedCount = 0, total = Story.TotalExhibits, starCount = 0 })

	announceReady()
end

boot()

task.spawn(function()
	local state = ClientState.Snapshot()
	if state.visitedCount == 0 and not ClientState.SessionSeen("intro") then
		ClientState.MarkSessionSeen("intro")
		playIntro()
	else
		introPlayed = true
	end
end)

Net.Fire("RequestState")
