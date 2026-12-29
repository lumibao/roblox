--[[
	WorldMediaController.lua
	Fills the physical photo frames in the world from Shared/MediaRegistry.

	Every framed photo the generator creates carries a TYMediaId attribute and
	contains a SurfaceGui with an ImageLabel named "Media". This controller walks
	the world once, assigns the image when an asset id exists, and writes an
	honest caption when it does not — so a missing upload looks like an empty
	frame waiting for a picture, never like a broken texture.

	It also prints one line in the output window listing how many frames are
	still waiting, which is the fastest way to see what is left to upload.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MediaRegistry = require(ReplicatedStorage.Shared.MediaRegistry)

local WorldMediaController = {}

local filled = 0
local waiting = 0

function WorldMediaController.Refresh()
	filled = 0
	waiting = 0

	local threeYears = workspace:FindFirstChild("ThreeYears")
	if not threeYears then
		return
	end

	for _, descendant in ipairs(threeYears:GetDescendants()) do
		local mediaId = descendant:GetAttribute("TYMediaId")
		if mediaId then
			local gui = descendant:FindFirstChildOfClass("SurfaceGui")
			if gui then
				local image = gui:FindFirstChild("Media", true)
				local captionLabel = gui:FindFirstChild("Caption", true)
				local url = MediaRegistry.AssetUrl(mediaId)
				local caption = MediaRegistry.Caption(mediaId)

				if image then
					if url then
						image.Image = url
						filled = filled + 1
					else
						image.Image = ""
						waiting = waiting + 1
					end
				end
				if captionLabel and captionLabel.Text == "" then
					captionLabel.Text = caption
				end
			end
		end
	end

	print(string.format("[ThreeYears] Photo frames: %d filled, %d waiting for an upload.", filled, waiting))
end

function WorldMediaController.Init()
	task.defer(WorldMediaController.Refresh)
end

return WorldMediaController
