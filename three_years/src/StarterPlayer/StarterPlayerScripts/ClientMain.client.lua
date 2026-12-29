--[[
	ClientMain.client.lua
	THREE YEARS, A THOUSAND MEMORIES — client entry point.

	Owns the presentation state machine and wires every controller together:

		FREE        player has full control, HUD is visible
		CINEMATIC   camera is directed, movement locked, skip available
		MODAL       a memory / journal / calendar / letter screen is open

	Server messages in (all via Shared/Net):
		Bootstrap, ChapterEntered, ShowMemory, ShowMedia, ShowDialogue,
		OpenJournal, JournalData, OpenCalendar, OpenLetter,
		PlayFinaleCinematic, ReturnedToHub, Notice, Fade, StateChanged
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local StoryData = require(ReplicatedStorage.Shared.StoryData)
local Palettes = require(ReplicatedStorage.Shared.Palettes)
local LetterContent = require(ReplicatedStorage.Shared.LetterContent)
local UIUtil = require(ReplicatedStorage.Shared.UIUtil)

local Controllers = script.Parent:WaitForChild("Controllers")
local StageUI = require(Controllers.StageUI)
local HUD = require(Controllers.HUD)
local CinematicDirector = require(Controllers.CinematicDirector)
local MemoryUI = require(Controllers.MemoryUI)
local JournalUI = require(Controllers.JournalUI)
local CalendarUI = require(Controllers.CalendarUI)
local LetterUI = require(Controllers.LetterUI)
local AudioController = require(Controllers.AudioController)
local LightingController = require(Controllers.LightingController)
local WorldMediaController = require(Controllers.WorldMediaController)

local player = Players.LocalPlayer

-- ============================================================
-- STATE
-- ============================================================
local mode = "free"
local chapters = {}
local summary = {}
local currentChapter = nil
local hubIntroPlayed = false
local controls = nil

-- ============================================================
-- INPUT LOCK
-- ============================================================
local function cacheControls()
	local playerScripts = player:WaitForChild("PlayerScripts", 20)
	if not playerScripts then
		return
	end
	local playerModule = playerScripts:FindFirstChild("PlayerModule")
	if not playerModule then
		return
	end
	local ok, result = pcall(function()
		return require(playerModule)
	end)
	if ok and result then
		local controlsOk, controlObject = pcall(function()
			return result:GetControls()
		end)
		if controlsOk then
			controls = controlObject
		end
	end
end

local function lockMovement(locked)
	if controls then
		if locked then
			pcall(function()
				controls:Disable()
			end)
		else
			pcall(function()
				controls:Enable()
			end)
		end
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = locked and 0 or Config.Movement.WalkSpeed
		humanoid.JumpPower = locked and 0 or Config.Movement.JumpPower
	end
end

local function setMode(newMode)
	mode = newMode
	if newMode == "free" then
		lockMovement(false)
		CinematicDirector.Release()
		HUD.SetCinematic(false)
	elseif newMode == "cinematic" then
		lockMovement(true)
		HUD.SetCinematic(true)
	end
end

-- ============================================================
-- HELPERS
-- ============================================================
local function chapterByNumber(number)
	for _, chapter in ipairs(chapters) do
		if chapter.number == number then
			return chapter
		end
	end
	return StoryData.GetChapterByNumber(number)
end

local function updateHud()
	local current = currentChapter
	HUD.SetChapter(current)
	HUD.SetSessionOnly(summary.sessionOnly == true)
end

local function playChapterCinematic(chapter)
	if not chapter or not chapter.cinematic then
		return
	end
	setMode("cinematic")
	StageUI.Fade("in", 0.8)
	StageUI.TitleCard(chapter)
	task.wait(1.4)
	CinematicDirector.Play(chapter.cinematic, {
		onLine = function(line)
			StageUI.SayAsync(line)
		end,
		onDone = function()
			StageUI.HideSubtitles()
		end,
	})
	StageUI.HideSubtitles()
	setMode("free")
	Net.ToServer("CompleteChapter", { id = chapter.id })
end

local function returnToHub()
	JournalUI.Close()
	MemoryUI.Close()
	CalendarUI.Close()
	Net.ToServer("ReturnHub", {})
end

-- ============================================================
-- SCREENS
-- ============================================================
local function openMemory(payload)
	local memoryId = payload.memoryId
	if not memoryId then
		return
	end
	if MemoryUI.IsOpen() then
		return
	end
	setMode("modal")
	lockMovement(true)
	MemoryUI.Show(memoryId, {
		onClose = function()
			setMode("free")
		end,
	})
end

local function openJournal()
	if JournalUI.IsOpen() then
		return
	end
	setMode("modal")
	lockMovement(true)
	JournalUI.Show(chapters, summary, {
		onTravel = function(chapterNumber)
			setMode("free")
			lockMovement(true)
			local chapter = chapterByNumber(chapterNumber)
			if chapter and currentChapter and chapter.number == currentChapter.number then
				StageUI.Fade("in")
				setMode("free")
				return
			end
			-- The server owns teleporting; it also plays the entry cinematic.
			Net.ToServer("Travel", { chapterNumber = chapterNumber })
			task.delay(3.2, function()
				setMode("free")
			end)
		end,
		onClose = function()
			setMode("free")
		end,
	})
end

local function openLetter()
	if LetterUI.IsOpen() then
		return
	end
	setMode("modal")
	lockMovement(true)
	for _, line in ipairs(LetterContent.Intro) do
		StageUI.SayAsync(line)
	end
	task.delay(3.4, function()
		LetterUI.Show({
			onClosed = function()
				setMode("free")
			end,
		})
	end)
end

local function playFinale()
	setMode("cinematic")
	StageUI.Fade("in")
	LightingController.SetFinale()
	LightingController.Breathe(7)
	AudioController.PlayMusic("Music_Finale")
	AudioController.PlayAmbience("Amb_Finale")
	CinematicDirector.Play(StoryData.FinaleSequence.cinematic, {
		onLine = function(line)
			StageUI.SayAsync(line)
		end,
	})
	StageUI.HideSubtitles()
	StageUI.Fade("out", 2.4)

	local closing = UIUtil.frame({
		Name = "ClosingMessage",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 1,
		Parent = StageUI.Layer("Modal"),
	})
	local text = UIUtil.label(LetterContent.ClosingMessage, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.new(0.86, 0, 0, 120),
		Font = Config.Fonts.Handwriting,
		TextSize = 40,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = Config.Palette.GoldSoft,
		TextTransparency = 1,
		Parent = closing,
	})
	UIUtil.new("UITextSizeConstraint", { MaxTextSize = 40, MinTextSize = 20, Parent = text })

	local footer = UIUtil.label(Config.Format(Config.FinalDate), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.63),
		Size = UDim2.new(0.8, 0, 0, 24),
		Font = Config.Fonts.Body,
		TextSize = 15,
		TextColor3 = Config.Palette.Paper,
		TextTransparency = 1,
		Parent = closing,
	})

	UIUtil.tween(text, 3.0, { TextTransparency = 0 })
	UIUtil.tween(footer, 3.0, { TextTransparency = 0.35 })
	setMode("free")
	lockMovement(false)

	task.delay(9, function()
		UIUtil.tween(closing, 2.0, { BackgroundTransparency = 0.55 })
		local dismiss = UIUtil.button("keep walking", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -26),
			Size = UDim2.fromOffset(160, 38),
			BackgroundColor3 = Config.Palette.Ink,
			BackgroundTransparency = 0.4,
			TextColor3 = Config.Palette.Paper,
			Font = Config.Fonts.Body,
			TextSize = 13,
			TextTransparency = 1,
			Parent = closing,
			OnActivated = function()
				UIUtil.fade(closing, 1, 1.4)
				task.delay(1.5, function()
					closing:Destroy()
				end)
			end,
		})
		UIUtil.corner(dismiss, UDim.new(0, 10))
		UIUtil.tween(dismiss, 1.2, { TextTransparency = 0 })
		StageUI.PromptHint("You can stay here as long as you want.", 8)
	end)
end

-- ============================================================
-- SERVER MESSAGES
-- ============================================================
Net.OnClient("Bootstrap", function(payload)
	chapters = payload.chapters or {}
	summary = payload.summary or {}
	updateHud()
	LightingController.SetHub()
	AudioController.PlayAmbience("Amb_Hub")
	AudioController.PlayMusic("Music_Hub")

	if not hubIntroPlayed and (summary.unlocked or 1) <= 1 then
		hubIntroPlayed = true
		task.delay(2.5, function()
			if mode ~= "free" then
				return
			end
			setMode("cinematic")
			CinematicDirector.Play("hub_intro", {
				onLine = function(line)
					StageUI.SayAsync(line)
				end,
			})
			StageUI.HideSubtitles()
			setMode("free")
			StageUI.PlayLines(payload.hubIntro or StoryData.Hub.intro)
		end)
	end
end)

Net.OnClient("ChapterEntered", function(payload)
	currentChapter = chapterByNumber(payload.number)
	local palette = Palettes.ForChapter(payload.number)
	LightingController.SetChapter(payload.number)
	AudioController.SetChapter(payload.number, palette.sound)
	updateHud()
	playChapterCinematic(currentChapter)
end)

Net.OnClient("ShowMemory", function(payload)
	openMemory(payload)
end)

Net.OnClient("ShowMedia", function(payload)
	if payload.mediaId then
		setMode("modal")
		lockMovement(true)
		MemoryUI.ShowMedia(payload.mediaId)
		task.delay(0.2, function()
			setMode("free")
		end)
	end
end)

Net.OnClient("ShowDialogue", function(payload)
	if mode ~= "free" then
		return
	end
	setMode("cinematic")
	task.spawn(function()
		StageUI.PlayLines(payload.lines)
		setMode("free")
	end)
end)

Net.OnClient("OpenJournal", function(payload)
	summary = payload or summary
	openJournal()
end)

Net.OnClient("JournalData", function(payload)
	summary = payload or summary
	updateHud()
end)

Net.OnClient("OpenCalendar", function()
	if CalendarUI.IsOpen() then
		return
	end
	setMode("modal")
	lockMovement(true)
	CalendarUI.Show({})
	task.delay(0.3, function()
		lockMovement(false)
	end)
end)

Net.OnClient("OpenLetter", function()
	openLetter()
end)

Net.OnClient("PlayFinaleCinematic", function()
	playFinale()
end)

Net.OnClient("Notice", function(payload)
	StageUI.Notice(payload)
end)

Net.OnClient("Fade", function(payload)
	StageUI.Fade(payload.direction, payload.duration)
end)

Net.OnClient("ReturnedToHub", function()
	currentChapter = nil
	LightingController.SetHub()
	AudioController.PlayAmbience("Amb_Hub")
	AudioController.PlayMusic("Music_Hub")
	updateHud()
	StageUI.PromptHint("Pick a chapter — take your time.", 5)
end)

Net.OnClient("StateChanged", function()
	if JournalUI.IsOpen() then
		JournalUI.Close()
	end
end)

-- ============================================================
-- HUD CALLBACKS
-- ============================================================
HUD.SetCallbacks({
	onJournal = function()
		if mode == "cinematic" then
			return
		end
		if JournalUI.IsOpen() then
			JournalUI.Close()
			setMode("free")
			return
		end
		openJournal()
	end,
	onHelp = function()
		HUD.ShowHelp()
	end,
	onReturnHub = function()
		if mode == "cinematic" then
			return
		end
		returnToHub()
	end,
	onSkip = function()
		CinematicDirector.Skip()
	end,
})

-- ============================================================
-- BOOT
-- ============================================================
StageUI.Init()
HUD.Init()
AudioController.Init()
LightingController.Init()
LightingController.SetHub()
WorldMediaController.Init()
cacheControls()

local function onCharacter(character)
	CinematicDirector.AttachToSubject(character)
	lockMovement(mode ~= "free")
end

if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)

-- Keyboard / gamepad shortcut for the journal, mobile keeps the button.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.J and mode ~= "cinematic" then
		if JournalUI.IsOpen() then
			JournalUI.Close()
			setMode("free")
		else
			openJournal()
		end
	elseif input.KeyCode == Enum.KeyCode.Space and mode == "cinematic" then
		CinematicDirector.Skip()
	end
end)

-- Wait until the world is actually there before asking the server to place us.
local world = workspace:WaitForChild("ThreeYears", 30)
if not world then
	warn("[ThreeYears] Workspace.ThreeYears is missing — the place file may not be the correct build.")
end

task.delay(1.2, function()
	Net.ToServer("ClientReady", {})
end)

print(string.format("[ThreeYears] %s — client ready.", Config.Title))
