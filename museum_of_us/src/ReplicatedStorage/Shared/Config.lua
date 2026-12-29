--[[
	Config.lua
	One place for the things you might want to change without reading code.

	Nothing in this file invents a memory. Names default to neutral second
	person ("You" / "Me") and every date string in Story.lua is deliberately
	unspecific until you replace it with the real one.
]]

local Config = {}

Config.Title = "THE MUSEUM OF US"
Config.Subtitle = "In Every Lifetime, I Would Still Find You."
Config.Version = "1.0.0"

-- Display names. "Her" is who the museum is for; "Him" is who built it.
Config.Names = {
	Her = "You",
	Him = "Me",
}

-- The date the whole thing points at.
Config.Anniversary = {
	Year = 2027,
	Month = 2,
	Day = 25,
	Label = "February 25, 2027",
}

-- Interaction tuning.
Config.Interaction = {
	PromptDistance = 13,
	ReplayDistance = 6,
	StarCollectionDistance = 14,
	RoomRefreshSeconds = 0.25,
}

-- Camera tuning. Cutscenes take control; free play never does.
Config.Camera = {
	CinematicFov = 56,
	DefaultFov = 70,
	SkipHint = "SPACE / tap — skip",
	HoldAfterSequence = 0.4,
	FloatIntensity = 0.0024,
}

Config.Saving = {
	StoreName = "MuseumOfUs_v1",
	SaveEverySeconds = 30,
	StudioWarning = "Studio API access is off, so this visit will not be saved.",
}

-- Shared palette: the UI reads these so the screens match the building.
Config.Colors = {
	Ink = Color3.fromRGB(14, 15, 17),
	Panel = Color3.fromRGB(23, 24, 27),
	PanelLight = Color3.fromRGB(34, 36, 40),
	Paper = Color3.fromRGB(246, 240, 226),
	PaperShade = Color3.fromRGB(232, 224, 206),
	Brass = Color3.fromRGB(201, 162, 39),
	BrassDim = Color3.fromRGB(150, 116, 30),
	Amber = Color3.fromRGB(224, 169, 109),
	Blue = Color3.fromRGB(122, 147, 184),
	Gold = Color3.fromRGB(217, 180, 91),
	Muted = Color3.fromRGB(150, 146, 138),
	Text = Color3.fromRGB(232, 228, 220),
	Good = Color3.fromRGB(151, 190, 148),
}

-- Font *names*, resolved through UI.Font() so an unknown enum can never break
-- the build: the UI falls back to the default font instead of erroring.
Config.Fonts = {
	Display = "GothamMedium",
	Body = "Gotham",
	Detail = "Gotham",
	Signature = "GothamMedium",
}

-- Tween presets used across the UI and the world.
Config.Ease = {
	Out = { Style = Enum.EasingStyle.Quint, Direction = Enum.EasingDirection.Out },
	Soft = { Style = Enum.EasingStyle.Sine, Direction = Enum.EasingDirection.InOut },
	In = { Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.In },
}

return Config
