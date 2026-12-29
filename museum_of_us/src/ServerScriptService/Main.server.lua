--[[
	Main.server.lua
	One entry point. If this script does not run, nothing in the museum works,
	which is exactly how it should be: one obvious place to look.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumService = require(script.Parent.Services.MuseumService)

local ok, err = pcall(function()
	MuseumService.Start()
end)

if not ok then
	warn("[Museum] failed to start: " .. tostring(err))
end
