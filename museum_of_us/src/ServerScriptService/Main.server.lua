--[[
	Main.server.lua
	One entry point. If this script does not run, nothing in the museum works,
	which is exactly how it should be: one obvious place to look.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumService = require(script.Parent.Services.MuseumService)
local WorldService = require(script.Parent.Services.WorldService)

local ok, err = pcall(function()
	MuseumService.Start()
end)

if not ok then
	warn("[Museum] museum failed to start: " .. tostring(err))
end

-- The world is a second, independent system: if it fails the building still
-- works, which is the whole reason it is a separate service and DataStore.
local worldOk, worldErr = pcall(function()
	WorldService.Start()
end)

if not worldOk then
	warn("[Museum] world failed to start: " .. tostring(worldErr))
end
