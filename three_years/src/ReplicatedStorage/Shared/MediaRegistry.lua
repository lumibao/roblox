--[[
	MediaRegistry.lua
	ONE PLACE for every photograph, screenshot and video in the experience.

	HOW TO ADD YOUR MEDIA
	---------------------
	1. In Studio: View > Asset Manager > Images (or Bulk Import) and upload
	   your file. Wait for moderation to finish.
	2. Right-click the uploaded asset > Copy Asset ID.
	3. Paste the number into the matching entry below.
	   Example:  ["ch1_parade_01"] = { kind = "Image", id = 1234567890, ... }
	4. Run the game. Every frame, screen and photo viewer reads from here.

	Entries whose `id` is 0 are treated as "not supplied yet": the game shows
	a tasteful empty frame with the caption instead of a broken image, and
	the memory that owns it stays closed with an honest notice.

	VIDEO: Roblox VideoFrame requires a video uploaded to the same account
	that owns the experience (max 30s per video, moderated). Put the video
	asset id in `id` with kind = "Video".
]]

local MediaRegistry = {}

local MONTH_NAMES = {
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
}

-- ============================================================
-- MAIN TABLE
-- ============================================================
MediaRegistry.Assets = {
	-- Chapter 1: Before We Became Us ------------------------------
	["ch1_parade_01"] = { kind = "Image", id = 0, caption = "Costume parade · November 2023", chapter = 1 },
	["ch1_parade_02"] = { kind = "Image", id = 0, caption = "Costume parade · November 2023", chapter = 1 },
	["ch1_dance_01"] = { kind = "Video", id = 0, caption = "Dance representative number", chapter = 1 },
	["ch1_dance_02"] = { kind = "Image", id = 0, caption = "Dance representative", chapter = 1 },
	["ch1_school_01"] = { kind = "Image", id = 0, caption = "School days", chapter = 1 },

	-- Chapter 2: The Beginning of Us ------------------------------
	["ch2_chat_01"] = { kind = "Image", id = 0, caption = "After New Year", chapter = 2 },
	["ch2_chat_02"] = { kind = "Image", id = 0, caption = "After New Year", chapter = 2 },
	["ch2_chat_03"] = { kind = "Image", id = 0, caption = "Late night conversation", chapter = 2 },

	-- Chapter 3: February 25, 2024 --------------------------------
	["ch3_day_01"] = { kind = "Image", id = 0, caption = "February 25, 2024", chapter = 3 },
	["ch3_day_02"] = { kind = "Image", id = 0, caption = "February 25, 2025", chapter = 3 },
	["ch3_day_03"] = { kind = "Image", id = 0, caption = "February 25, 2026", chapter = 3 },

	-- Chapter 4: The National Museum ------------------------------
	["ch4_museum_01"] = { kind = "Image", id = 0, caption = "The National Museum", chapter = 4 },
	["ch4_museum_02"] = { kind = "Image", id = 0, caption = "Inside the museum", chapter = 4 },
	["ch4_museum_03"] = { kind = "Image", id = 0, caption = "Us, that day", chapter = 4 },
	["ch4_museum_04"] = { kind = "Video", id = 0, caption = "Museum clip (optional)", chapter = 4 },

	-- Chapter 5: The Little Things --------------------------------
	["ch5_rain_01"] = { kind = "Image", id = 0, caption = "The night I got soaked", chapter = 5 },
	["ch5_msg_01"] = { kind = "Image", id = 0, caption = "Ingat ka", chapter = 5 },
	["ch5_msg_02"] = { kind = "Image", id = 0, caption = "Have you eaten?", chapter = 5 },
	["ch5_hidden_01"] = { kind = "Image", id = 0, caption = "Hidden memory", chapter = 5 },

	-- Chapter 6: The Difficult Chapters ---------------------------
	["ch6_01"] = { kind = "Image", id = 0, caption = "A hard month", chapter = 6 },
	["ch6_02"] = { kind = "Image", id = 0, caption = "After the storm", chapter = 6 },

	-- Chapter 7: Three Years of Choosing You ----------------------
	["ch7_wall_01"] = { kind = "Image", id = 0, caption = "The first picture", chapter = 7 },
	["ch7_wall_02"] = { kind = "Image", id = 0, caption = "Somewhere in 2024", chapter = 7 },
	["ch7_wall_03"] = { kind = "Image", id = 0, caption = "Somewhere in 2025", chapter = 7 },
	["ch7_wall_04"] = { kind = "Image", id = 0, caption = "Somewhere in 2026", chapter = 7 },
	["ch7_wall_05"] = { kind = "Image", id = 0, caption = "Somewhere in 2026", chapter = 7 },
	["ch7_wall_06"] = { kind = "Image", id = 0, caption = "The recent one", chapter = 7 },
	["ch7_song_01"] = { kind = "Video", id = 0, caption = "Our song (optional audio-visual slot)", chapter = 7 },

	-- Chapter 8: Still You ---------------------------------------
	["ch8_01"] = { kind = "Image", id = 0, caption = "February 25, 2027", chapter = 8 },
}

-- 36 monthsary frames.
-- Slot 1 is March 2024 (one month after February 25, 2024) and slot 36 is
-- February 2027 — the third anniversary itself. If you count monthsaries from
-- a different day, change startMonth below and every caption updates.
-- Edit any `id` here, or leave it at 0 and the frame shows the date only.
MediaRegistry.Monthsary = {}
do
	local startYear, startMonth = 2024, 3
	for index = 1, 36 do
		local monthIndex = startMonth - 1 + (index - 1)
		local year = startYear + math.floor(monthIndex / 12)
		local month = (monthIndex % 12) + 1
		MediaRegistry.Monthsary[index] = {
			kind = "Image",
			id = 0,
			caption = MONTH_NAMES[month] .. " " .. tostring(year),
			chapter = 7,
			slotName = string.format("MonthFrame_%02d", index),
		}
	end
end

-- ============================================================
-- HELPERS
-- ============================================================
function MediaRegistry.Get(mediaId)
	if mediaId == nil then
		return nil
	end
	local entry = MediaRegistry.Assets[mediaId]
	if entry then
		return entry
	end
	local monthNumber = tonumber(string.match(tostring(mediaId), "^monthsary_(%d+)$"))
	if monthNumber and MediaRegistry.Monthsary[monthNumber] then
		return MediaRegistry.Monthsary[monthNumber]
	end
	return nil
end

function MediaRegistry.IsConfigured(mediaId)
	local entry = MediaRegistry.Get(mediaId)
	if not entry then
		return false
	end
	local id = entry.id
	return type(id) == "number" and id > 0 or (type(id) == "string" and #id > 0)
end

function MediaRegistry.AssetUrl(mediaId)
	local entry = MediaRegistry.Get(mediaId)
	if not entry then
		return nil
	end
	if not MediaRegistry.IsConfigured(mediaId) then
		return nil
	end
	if type(entry.id) == "string" then
		if entry.id:match("^rbxassetid://") then
			return entry.id
		end
		return "rbxassetid://" .. entry.id
	end
	return "rbxassetid://" .. tostring(math.floor(entry.id))
end

function MediaRegistry.Caption(mediaId)
	local entry = MediaRegistry.Get(mediaId)
	if entry then
		return entry.caption or ""
	end
	return ""
end

-- Flat list used by the journal's "photos" page and by the validation tool.
function MediaRegistry.All()
	local list = {}
	for key, entry in pairs(MediaRegistry.Assets) do
		list[#list + 1] = { key = key, entry = entry }
	end
	for index = 1, 36 do
		list[#list + 1] = { key = string.format("monthsary_%02d", index), entry = MediaRegistry.Monthsary[index] }
	end
	table.sort(list, function(a, b)
		return a.key < b.key
	end)
	return list
end

function MediaRegistry.MissingCount()
	local total, missing = 0, 0
	for _, pair in ipairs(MediaRegistry.All()) do
		total = total + 1
		if not MediaRegistry.IsConfigured(pair.key) then
			missing = missing + 1
		end
	end
	return missing, total
end

return MediaRegistry
