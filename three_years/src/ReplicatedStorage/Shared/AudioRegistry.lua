--[[
	AudioRegistry.lua
	Every sound the experience uses. Same rules as MediaRegistry: 0 means "not
	supplied yet" and the game stays silent instead of erroring.

	HOW TO ADD MUSIC / SOUND
	------------------------
	1. Upload the audio in Studio (Asset Manager > Audio). Roblox requires the
	   audio to be owned by the account that owns the experience, and audio
	   longer than 6 seconds must be moderated/approved for public use.
	2. Copy the asset id and paste it below.
	3. Restart the game. AudioController crossfades automatically.

	`Loop = true` sounds are ambiences, everything else is a one-shot.
	The `sound` key in Shared/Palettes.lua names which ambience a chapter uses.
]]

local AudioRegistry = {}

AudioRegistry.Sounds = {
	-- Ambience (looped, quiet, per chapter) ---------------------
	Amb_Hub = { id = 0, volume = 0.35, loop = true, note = "Warm evening air, distant birds" },
	Amb_Campus = { id = 0, volume = 0.3, loop = true, note = "School courtyard, crowd murmur" },
	Amb_Street = { id = 0, volume = 0.32, loop = true, note = "Quiet street at dusk, passing cars" },
	Amb_Feb25 = { id = 0, volume = 0.3, loop = true, note = "Soft night, crickets, warm wind" },
	Amb_Museum = { id = 0, volume = 0.28, loop = true, note = "Large hall reverb, footsteps" },
	Amb_Rain = { id = 0, volume = 0.4, loop = true, note = "Steady rain on a roof" },
	Amb_Night = { id = 0, volume = 0.3, loop = true, note = "Late night road, sparse traffic" },
	Amb_Gallery = { id = 0, volume = 0.26, loop = true, note = "Quiet room, soft lamp hum" },
	Amb_Garden = { id = 0, volume = 0.32, loop = true, note = "Night garden, wind in leaves" },
	Amb_Finale = { id = 0, volume = 0.34, loop = true, note = "Dawn, birds, very soft wind" },

	-- Music (one track per chapter, crossfaded) ------------------
	Music_Hub = { id = 0, volume = 0.28, loop = true, note = "Gentle piano theme" },
	Music_Ch1 = { id = 0, volume = 0.26, loop = true, note = "Nostalgic, warm, small" },
	Music_Ch2 = { id = 0, volume = 0.26, loop = true, note = "Soft, curious" },
	Music_Ch3 = { id = 0, volume = 0.28, loop = true, note = "Tender, romantic" },
	Music_Ch4 = { id = 0, volume = 0.26, loop = true, note = "Warm strings, daylight" },
	Music_Ch5 = { id = 0, volume = 0.26, loop = true, note = "Intimate, rain" },
	Music_Ch6 = { id = 0, volume = 0.22, loop = true, note = "Minimal, honest, low" },
	Music_Ch7 = { id = 0, volume = 0.28, loop = true, note = "Reflective, building" },
	Music_Ch8 = { id = 0, volume = 0.3, loop = true, note = "Cinematic, peaceful" },
	Music_Finale = { id = 0, volume = 0.34, loop = true, note = "The one that resolves everything" },
	Music_Letter = { id = 0, volume = 0.3, loop = true, note = "Solo instrument for the letter" },

	-- One-shots -------------------------------------------------
	SFX_UIChime = { id = 0, volume = 0.4, loop = false, note = "Soft UI confirm" },
	SFX_PageTurn = { id = 0, volume = 0.35, loop = false, note = "Paper / page" },
	SFX_Step = { id = 0, volume = 0.22, loop = false, note = "Footstep (procedural optional)" },
	SFX_MemoryOpen = { id = 0, volume = 0.45, loop = false, note = "Memory shimmer" },
	SFX_LetterOpen = { id = 0, volume = 0.45, loop = false, note = "Envelope" },
}

-- Ambient loops baked into the world as Sound instances (wind, rain beds).
AudioRegistry.WorldLoops = {
	rain = { id = 0, volume = 0.5, loop = true, note = "Rain bed for Chapter 5 / 6" },
	fountain = { id = 0, volume = 0.35, loop = true, note = "Garden fountain" },
}

function AudioRegistry.Get(key)
	local sound = AudioRegistry.Sounds[key] or AudioRegistry.WorldLoops[key]
	return sound
end

function AudioRegistry.Url(key)
	local sound = AudioRegistry.Get(key)
	if not sound then
		return nil
	end
	local id = sound.id
	if type(id) == "number" and id > 0 then
		return "rbxassetid://" .. tostring(math.floor(id))
	end
	if type(id) == "string" and #id > 0 then
		if string.match(id, "^rbxassetid://") then
			return id
		end
		return "rbxassetid://" .. id
	end
	return nil
end

function AudioRegistry.MissingCount()
	local total, missing = 0, 0
	for _, group in ipairs({ AudioRegistry.Sounds, AudioRegistry.WorldLoops }) do
		for _, sound in pairs(group) do
			total = total + 1
			if not (type(sound.id) == "number" and sound.id > 0) then
				missing = missing + 1
			end
		end
	end
	return missing, total
end

return AudioRegistry
