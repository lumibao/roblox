--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Master Client Orchestrator
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteProtocol = require(Shared:WaitForChild("RemoteProtocol"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteProtocol.FolderName, 30) :: Folder
if not remotesFolder then
    warn("[Asteria Client] Remotes folder timed out.")
    return
end

local Controllers = script.Parent:WaitForChild("Controllers")
local UI = script.Parent:WaitForChild("UI")

local AudioController = require(Controllers:WaitForChild("AudioController"))
local AnimationController = require(Controllers:WaitForChild("AnimationController"))
local PlayerMovementController = require(Controllers:WaitForChild("PlayerMovementController"))
local WeatherVisualController = require(Controllers:WaitForChild("WeatherVisualController"))
local CinematicController = require(Controllers:WaitForChild("CinematicController"))
local PhotographyController = require(Controllers:WaitForChild("PhotographyController"))
local InteractionAndPuzzleController = require(Controllers:WaitForChild("InteractionAndPuzzleController"))
local MasterUIController = require(UI:WaitForChild("MasterUIController"))
local PromiseMemoriesController = require(Controllers:WaitForChild("PromiseMemoriesController"))

AudioController.Init()
AnimationController.Init(remotesFolder)
PlayerMovementController.Init()
WeatherVisualController.Init(remotesFolder)
CinematicController.Init(remotesFolder)

local uiPromptCallbacks = MasterUIController.Init(remotesFolder)
PromiseMemoriesController.Init(remotesFolder, MasterUIController.Profile, uiPromptCallbacks.ShowToast)
PhotographyController.Init(remotesFolder, uiPromptCallbacks.ShowToast)
InteractionAndPuzzleController.Init(remotesFolder, uiPromptCallbacks)
