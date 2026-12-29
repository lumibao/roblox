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

--[[
	The open world's thirty-five object slots. Same rules: empty means empty, and
	the object in the world keeps its engraved plate until you fill it. `voice` is
	an optional voice-recording id played by the memory card; the interior
	screens never had a use for one.
]]
Media.World = {
	-- plaza
	w_plaza_1 = { photo = "", video = "", voice = "", caption = "" },
	w_plaza_2 = { photo = "", video = "", voice = "", caption = "" },
	w_plaza_3 = { photo = "", video = "", voice = "", caption = "" },
	-- school
	w_school_1 = { photo = "", video = "", voice = "", caption = "" },
	w_school_2 = { photo = "", video = "", voice = "", caption = "" },
	w_school_3 = { photo = "", video = "", voice = "", caption = "" },
	w_school_4 = { photo = "", video = "", voice = "", caption = "" },
	-- residential
	w_home_1 = { photo = "", video = "", voice = "", caption = "" },
	w_home_2 = { photo = "", video = "", voice = "", caption = "" },
	w_home_3 = { photo = "", video = "", voice = "", caption = "" },
	w_home_4 = { photo = "", video = "", voice = "", caption = "" },
	-- city
	w_city_1 = { photo = "", video = "", voice = "", caption = "" },
	w_city_2 = { photo = "", video = "", voice = "", caption = "" },
	w_city_3 = { photo = "", video = "", voice = "", caption = "" },
	w_city_4 = { photo = "", video = "", voice = "", caption = "" },
	w_city_5 = { photo = "", video = "", voice = "", caption = "" },
	-- firstdate
	w_date_1 = { photo = "", video = "", voice = "", caption = "" },
	w_date_2 = { photo = "", video = "", voice = "", caption = "" },
	w_date_3 = { photo = "", video = "", voice = "", caption = "" },
	-- rainypark
	w_park_1 = { photo = "", video = "", voice = "", caption = "" },
	w_park_2 = { photo = "", video = "", voice = "", caption = "" },
	w_park_3 = { photo = "", video = "", voice = "", caption = "" },
	w_park_4 = { photo = "", video = "", voice = "", caption = "" },
	-- archive
	w_archive_1 = { photo = "", video = "", voice = "", caption = "" },
	w_archive_2 = { photo = "", video = "", voice = "", caption = "" },
	w_archive_3 = { photo = "", video = "", voice = "", caption = "" },
	w_archive_4 = { photo = "", video = "", voice = "", caption = "" },
	-- fantasy
	w_fantasy_1 = { photo = "", video = "", voice = "", caption = "" },
	w_fantasy_2 = { photo = "", video = "", voice = "", caption = "" },
	w_fantasy_3 = { photo = "", video = "", voice = "", caption = "" },
	w_fantasy_4 = { photo = "", video = "", voice = "", caption = "" },
	w_fantasy_5 = { photo = "", video = "", voice = "", caption = "" },
	-- garden
	w_garden_1 = { photo = "", video = "", voice = "", caption = "" },
	w_garden_2 = { photo = "", video = "", voice = "", caption = "" },
	w_garden_3 = { photo = "", video = "", voice = "", caption = "" },
}

function Media.WorldFor(key)
	return Media.World[key]
end

function Media.WorldPhoto(key)
	local slot = Media.World[key]
	return slot and slot.photo or ""
end

function Media.WorldVoice(key)
	local slot = Media.World[key]
	return slot and slot.voice or ""
end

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
