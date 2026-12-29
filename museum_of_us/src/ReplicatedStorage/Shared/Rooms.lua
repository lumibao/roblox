--[[
	Rooms.lua
	The six spaces, their moods and their bounds.

	Lighting mood values are the ones LightingController lerps towards; the
	bounds are how RoomTracker knows where you are without a single touch
	event (cheap, and it cannot miss a doorway).
]]

local Rooms = {}

Rooms.Order = { "vestibule", "rotunda", "year1", "year2", "year3", "archive" }

local function mood(ambient, outdoor, clock, brightness, exposure, bloom, tint, saturation, contrast, focus)
	return {
		Ambient = ambient,
		OutdoorAmbient = outdoor,
		ClockTime = clock,
		Brightness = brightness,
		ExposureCompensation = exposure,
		BloomIntensity = bloom,
		TintColor = tint,
		Saturation = saturation,
		Contrast = contrast,
		FocusDistance = focus,
	}
end

Rooms.Definitions = {
	vestibule = {
		Display = "The Entrance Hall",
		Subtitle = "Sign the book. The doors are already open.",
		Folder = "Room_Vestibule",
		Ambience = "amb_vestibule",
		Lighting = mood(
			Color3.fromRGB(38, 34, 31), Color3.fromRGB(44, 40, 38),
			21.0, 1.0, -0.10, 0.45,
			Color3.fromRGB(255, 240, 214), -0.02, 0.10, 30),
		Bounds = { Kind = "rect", MinX = -9, MaxX = 9, MinZ = 44.5, MaxZ = 66 },
	},
	rotunda = {
		Display = "The Rotunda",
		Subtitle = "Three wings, and one room underneath.",
		Folder = "Room_Rotunda",
		Ambience = "amb_rotunda",
		Lighting = mood(
			Color3.fromRGB(30, 28, 28), Color3.fromRGB(36, 34, 36),
			21.0, 0.85, -0.15, 0.60,
			Color3.fromRGB(255, 246, 230), -0.06, 0.12, 36),
		Bounds = { Kind = "circle", Radius = 46 },
	},
	year1 = {
		Display = "Year One",
		Subtitle = "February 2024 — February 2025. Everything was new.",
		Folder = "Room_YearOne",
		Ambience = "amb_year1",
		Cinematic = "year1",
		Lighting = mood(
			Color3.fromRGB(44, 33, 24), Color3.fromRGB(40, 32, 26),
			21.0, 0.9, -0.10, 0.55,
			Color3.fromRGB(255, 226, 194), 0.02, 0.12, 34),
		Bounds = { Kind = "rect", MinX = -146, MaxX = -40, MinZ = -9.5, MaxZ = 9.5 },
	},
	year2 = {
		Display = "Year Two",
		Subtitle = "February 2025 — February 2026. We got better at the hard parts.",
		Folder = "Room_YearTwo",
		Ambience = "amb_year2",
		Cinematic = "year2",
		Lighting = mood(
			Color3.fromRGB(26, 30, 40), Color3.fromRGB(30, 34, 44),
			21.0, 0.85, -0.12, 0.50,
			Color3.fromRGB(226, 236, 255), -0.04, 0.13, 34),
		Bounds = { Kind = "rect", MinX = -9.5, MaxX = 9.5, MinZ = -146, MaxZ = -40 },
	},
	year3 = {
		Display = "Year Three",
		Subtitle = "February 2026 — February 2027. Still here, still choosing.",
		Folder = "Room_YearThree",
		Ambience = "amb_year3",
		Cinematic = "year3",
		Lighting = mood(
			Color3.fromRGB(44, 38, 24), Color3.fromRGB(42, 36, 26),
			21.0, 0.95, -0.08, 0.58,
			Color3.fromRGB(255, 244, 214), 0.01, 0.12, 34),
		Bounds = { Kind = "rect", MinX = 40, MaxX = 146, MinZ = -9.5, MaxZ = 9.5 },
	},
	archive = {
		Display = "The Lower Archive",
		Subtitle = "Not every exhibit is a photograph. These are the rooms that needed patience.",
		Folder = "Room_Archive",
		Ambience = "amb_archive",
		Cinematic = "archive",
		Lighting = mood(
			Color3.fromRGB(18, 16, 15), Color3.fromRGB(22, 20, 18),
			21.0, 0.55, -0.42, 0.30,
			Color3.fromRGB(246, 226, 200), -0.22, 0.16, 22),
		Bounds = { Kind = "rect", MinX = -30, MaxX = 30, MinZ = -196, MaxZ = -144 },
	},
}

-- Tested in order; the first match wins. Vestibule before rotunda because the
-- entry hall overlaps the rotunda circle at its boundary.
Rooms.TestOrder = { "vestibule", "year1", "year2", "year3", "archive", "rotunda" }

function Rooms.WhichAt(position)
	for _, id in ipairs(Rooms.TestOrder) do
		local bounds = Rooms.Definitions[id].Bounds
		if bounds.Kind == "circle" then
			if Vector2.new(position.X, position.Z).Magnitude <= bounds.Radius then
				return id
			end
		elseif position.X >= bounds.MinX and position.X <= bounds.MaxX
			and position.Z >= bounds.MinZ and position.Z <= bounds.MaxZ then
			return id
		end
	end
	-- outside the building: the open world owns the answer, not this module
	return nil
end

function Rooms.IsInside(roomId)
	return roomId ~= nil
end

Rooms.Outdoor = {
	Display = "The Grounds",
	Subtitle = "The map is bigger than the museum.",
}

function Rooms.Get(id)
	return Rooms.Definitions[id]
end

function Rooms.DisplayName(id)
	local definition = Rooms.Definitions[id]
	return definition and definition.Display or id
end

return Rooms
