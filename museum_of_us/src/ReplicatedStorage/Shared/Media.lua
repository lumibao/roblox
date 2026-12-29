--[[
	Media.lua
	Every photograph and video slot in the building, empty by default.

	HOW TO FILL ONE
	  1. Upload the photo to Roblox (Creator Dashboard -> Development Items ->
	     Decals/Images) or use an image you already own.
	  2. Copy its id, e.g. 1234567890, and write it as "rbxassetid://1234567890".
	  3. Put it in the matching slot below. Rebuild is not required: this module is
	     embedded in the place, so edit it here and run tools/build_place.py, or
	     edit the module directly in Studio.

	An empty string means "no photograph yet": the frame keeps showing the honest
	engraved plate (numeral, catalogue number, AWAITING PHOTOGRAPH) rather
	than a fake image.

	Video: only Roblox-hosted video ids work in-game. Put one in `video` when you
	have an approved clip; otherwise leave it empty and the memory reader shows
	the photographs instead.
]]

local Media = {}

Media.Slots = {
	-- Year One
	y1_01 = { photo = "", video = "", caption = "" },
	y1_02 = { photo = "", video = "", caption = "" },
	y1_03 = { photo = "", video = "", caption = "" },
	y1_04 = { photo = "", video = "", caption = "" },
	y1_05 = { photo = "", video = "", caption = "" },
	y1_06 = { photo = "", video = "", caption = "" },
	y1_07 = { photo = "", video = "", caption = "" },
	y1_08 = { photo = "", video = "", caption = "" },
	-- Year Two
	y2_01 = { photo = "", video = "", caption = "" },
	y2_02 = { photo = "", video = "", caption = "" },
	y2_03 = { photo = "", video = "", caption = "" },
	y2_04 = { photo = "", video = "", caption = "" },
	y2_05 = { photo = "", video = "", caption = "" },
	y2_06 = { photo = "", video = "", caption = "" },
	y2_07 = { photo = "", video = "", caption = "" },
	y2_08 = { photo = "", video = "", caption = "" },
	-- Year Three
	y3_01 = { photo = "", video = "", caption = "" },
	y3_02 = { photo = "", video = "", caption = "" },
	y3_03 = { photo = "", video = "", caption = "" },
	y3_04 = { photo = "", video = "", caption = "" },
	y3_05 = { photo = "", video = "", caption = "" },
	y3_06 = { photo = "", video = "", caption = "" },
	y3_07 = { photo = "", video = "", caption = "" },
	y3_08 = { photo = "", video = "", caption = "" },
	-- Lower Archive
	ar_01 = { photo = "", video = "", caption = "" },
	ar_02 = { photo = "", video = "", caption = "" },
	ar_03 = { photo = "", video = "", caption = "" },
	ar_04 = { photo = "", video = "", caption = "" },
}

function Media.For(key)
	return Media.Slots[key]
end

function Media.Photo(key)
	local slot = Media.Slots[key]
	return slot and slot.photo or ""
end

function Media.Video(key)
	local slot = Media.Slots[key]
	return slot and slot.video or ""
end

function Media.HasPhoto(key)
	return Media.Photo(key) ~= ""
end

function Media.HasVideo(key)
	return Media.Video(key) ~= ""
end

-- Used by the manifest generator and the in-game catalogue header.
function Media.Summary()
	local total, withPhoto, withVideo = 0, 0, 0
	for _, slot in pairs(Media.Slots) do
		total = total + 1
		if slot.photo ~= "" then
			withPhoto = withPhoto + 1
		end
		if slot.video ~= "" then
			withVideo = withVideo + 1
		end
	end
	return { total = total, photos = withPhoto, videos = withVideo }
end

return Media
