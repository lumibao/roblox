--[[
	Client.client.lua
	Boot order, and nothing else: make the modules, wire them to the server, play
	the opening film, then get out of the way.

	Every controller is independent; this file is the only place that knows they
	exist at the same time.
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

local introPlayed = false
local hintShown = false

local function anyOverlayOpen()
	return FrameUI.IsOpen() or CatalogueUI.IsOpen() or LetterUI.IsOpen() or GuestbookUI.IsOpen()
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
		if CameraRig.IsPlaying() or anyOverlayOpen() then
			return
		end
		AudioController.Play("music_wing")
		HUD.SetCinematic(true)
		CameraRig.Play(film.shots, { onLine = HUD.Subtitle })
		HUD.ClearSubtitle()
		HUD.SetCinematic(false)
		HUD.SetHint("E or tap a lit frame to read it   ·   TAB for the catalogue")
	end)
end

local function wireState()
	Net.On("State", function(payload)
		ClientState.Apply(payload)
		HUD.SetStats(ClientState.Snapshot())
		SpotlightController.RefreshRead()
		hideCollectedStars()
		if ClientState.Snapshot().sessionOnly and not hintShown then
			hintShown = true
			HUD.Toast(Config.Saving.StudioWarning, 6)
		end
	end)
	Net.On("Toast", function(text)
		HUD.Toast(text)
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
			HUD.Toast("Brass star found. " .. tostring(ClientState.StarCount() + 1) .. " of " .. tostring(Keepsakes.Count) .. ".")
		end,
	})
end

local function wireRooms()
	RoomTracker.OnChanged(function(roomId)
		local definition = Rooms.Get(roomId)
		LightingController.SetRoom(roomId)
		AudioController.SetRoom(roomId)
		HUD.SetRoom(definition.Display, definition.Subtitle)
		if not introPlayed then
			return
		end
		playWingFilm(roomId)
	end)
	RoomTracker.Start()
end

local function playIntro()
	introPlayed = true
	HUD.SetCinematic(true)
	AudioController.Play("music_intro")
	CameraRig.Play(Story.Cinematics.intro.shots, { onLine = HUD.Subtitle })
	HUD.ClearSubtitle()
	HUD.SetCinematic(false)
	HUD.SetHint("Walk. Nothing here is locked   ·   TAB for the catalogue")
	task.delay(6, function()
		if not anyOverlayOpen() then
			HUD.Toast("The catalogue keeps your place. The stars are optional.", 5)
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

	wireState()
	wirePrompts()
	wireRooms()

	local startRoom = RoomTracker.Current() or "vestibule"
	local definition = Rooms.Get(startRoom)
	HUD.SetRoom(definition.Display, definition.Subtitle)
	HUD.SetStats({ visitedCount = 0, total = Story.TotalExhibits, starCount = 0 })

	announceReady()
	Net.Fire("RequestState")

	task.wait(1.2)
	playIntro()
end

task.spawn(function()
	local ok, err = pcall(boot)
	if not ok then
		warn("[Museum] client failed to start: " .. tostring(err))
		announceReady()
	end
end)
