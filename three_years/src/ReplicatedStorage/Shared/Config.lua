--[[
	Config.lua
	THREE YEARS, A THOUSAND MEMORIES
	Global experience configuration.

	Everything a human should personalise lives here (names, dates, camera
	feel, save key). Story text lives in StoryData / LetterContent, media
	asset ids live in MediaRegistry.
]]

local Config = {}

-- ============================================================
-- IDENTITY
-- ============================================================
Config.Title = "THREE YEARS, A THOUSAND MEMORIES"
Config.Subtitle = "In Every Lifetime, I Would Still Find You."
Config.FinalDate = "February 25, 2027"
Config.AnniversaryStart = "February 25, 2024"

-- Written into dialogue, the journal and the letter.
-- Replace these with your real names before publishing. The game works
-- with these neutral defaults, so nothing breaks if you never do.
Config.Names = {
	Her = "You",
	Him = "Me",
}

-- Shown on the letter signature line.
Config.LetterSignature = "Always yours"

-- ============================================================
-- TUNING
-- ============================================================
Config.SaveKey = "ThreeYearsAThousandMemories_v1"

Config.Camera = {
	DefaultFov = 70,
	CinematicFov = 55,
	BlendTime = 1.1,
}

-- Developer chat commands (/ty help). Owner-only regardless of this flag.
Config.DevCommands = true

Config.Movement = {
	WalkSpeed = 15,
	JumpPower = 42,
}

-- How close (studs) the player must be before a memory prompt lights up.
Config.PromptDistance = 12

-- Typewriter speed for subtitles, characters per second.
Config.SubtitleCps = 38

-- ============================================================
-- PALETTE (matches the Lighting palettes baked into the place file)
-- ============================================================
Config.Palette = {
	Ink = Color3.fromRGB(16, 18, 28),
	Paper = Color3.fromRGB(248, 242, 231),
	Rose = Color3.fromRGB(233, 143, 156),
	RoseDeep = Color3.fromRGB(168, 74, 92),
	Gold = Color3.fromRGB(226, 188, 128),
	GoldSoft = Color3.fromRGB(246, 222, 178),
	Lavender = Color3.fromRGB(176, 160, 214),
	Mist = Color3.fromRGB(206, 214, 226),
	Night = Color3.fromRGB(11, 14, 26),
	Amber = Color3.fromRGB(255, 196, 120),
}

Config.Fonts = {
	Display = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
	Quote = Enum.Font.Gotham,
	Handwriting = Enum.Font.Kalam,
	Letter = Enum.Font.Gotham,
	Mono = Enum.Font.Code,
}

-- ============================================================
-- TEXT TOKEN SUBSTITUTION
-- ============================================================
-- Story text may contain {her}, {him}, {title}, {final_date}.
-- Unknown tokens are left untouched so mistakes are visible, not silent.
function Config.Format(text)
	if type(text) ~= "string" then
		return text
	end
	local tokens = {
		her = Config.Names.Her,
		him = Config.Names.Him,
		title = Config.Title,
		final_date = Config.FinalDate,
		anniversary = Config.AnniversaryStart,
	}
	return (text:gsub("{(%w+)}", function(key)
		local value = tokens[key]
		if value == nil then
			return "{" .. key .. "}"
		end
		return value
	end))
end

return Config
