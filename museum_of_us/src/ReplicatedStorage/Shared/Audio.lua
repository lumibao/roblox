--[[
	Audio.lua
	Every sound cue, silent until you supply an id.

	Ambience is per room and crossfades as you walk. Music is used only at the
	doors and at the finale, so it never fights the quiet. Nothing here is a
	placeholder file: an empty id means AudioController stays silent rather than
	playing something wrong.

	Fill ids exactly like Media.lua: "rbxassetid://0000000000".
]]

local Audio = {}

Audio.Cues = {
	-- room ambience (looped)
	amb_vestibule = { id = "", volume = 0.22, looped = true, label = "Entrance hall air" },
	amb_rotunda = { id = "", volume = 0.26, looped = true, label = "Rotunda room tone" },
	amb_year1 = { id = "", volume = 0.26, looped = true, label = "Year One room tone" },
	amb_year2 = { id = "", volume = 0.26, looped = true, label = "Year Two room tone" },
	amb_year3 = { id = "", volume = 0.26, looped = true, label = "Year Three room tone" },
	amb_archive = { id = "", volume = 0.30, looped = true, label = "Lower archive room tone" },

	-- music (one shot)
	music_intro = { id = "", volume = 0.45, looped = false, label = "Opening theme" },
	music_wing = { id = "", volume = 0.35, looped = false, label = "Wing arrival theme" },
	music_finale = { id = "", volume = 0.55, looped = false, label = "Finale theme" },

	-- small sounds
	sfx_frame = { id = "", volume = 0.50, looped = false, label = "Frame opening" },
	sfx_star = { id = "", volume = 0.45, looped = false, label = "Brass star collected" },
	sfx_lid = { id = "", volume = 0.60, looped = false, label = "Stone lid" },
	sfx_letter = { id = "", volume = 0.45, looped = false, label = "Letter unfolding" },
}

-- The open world's ambience: one bed per district, plus weather and the garden.
Audio.Cues.amb_plaza = { id = "", volume = 0.26, looped = true, label = "Grounds air, fountains, footsteps" }
Audio.Cues.amb_school = { id = "", volume = 0.26, looped = true, label = "Corridor air, a bell far away" }
Audio.Cues.amb_home = { id = "", volume = 0.24, looped = true, label = "A street with a lawnmower somewhere" }
Audio.Cues.amb_city = { id = "", volume = 0.30, looped = true, label = "City air, a tram, three conversations" }
Audio.Cues.amb_date = { id = "", volume = 0.28, looped = true, label = "Water under a pier, string lights humming" }
Audio.Cues.amb_park = { id = "", volume = 0.30, looped = true, label = "Rain on leaves, a pond" }
Audio.Cues.amb_longarchive = { id = "", volume = 0.30, looped = true, label = "Stone air, one pair of shoes" }
Audio.Cues.amb_otherworld = { id = "", volume = 0.28, looped = true, label = "A room tone that has never existed" }
Audio.Cues.amb_garden = { id = "", volume = 0.30, looped = true, label = "Night air, water, three hundred insects" }
Audio.Cues.amb_rain = { id = "", volume = 0.24, looped = true, label = "Rain falling on everything" }
Audio.Cues.amb_storm = { id = "", volume = 0.34, looped = true, label = "Heavy rain and a distant rumble" }
Audio.Cues.amb_fog = { id = "", volume = 0.18, looped = true, label = "Fog: almost nothing, which is the point" }
Audio.Cues.music_garden = { id = "", volume = 0.45, looped = false, label = "The garden theme" }
Audio.Cues.sfx_discover = { id = "", volume = 0.50, looped = false, label = "A memory object answering" }
Audio.Cues.sfx_secret = { id = "", volume = 0.45, looped = false, label = "A hidden place noticing you" }
Audio.Cues.sfx_weather = { id = "", volume = 0.35, looped = false, label = "Weather turning over" }

Audio.WeatherCues = {
	rain = "amb_rain",
	storm = "amb_storm",
	fog = "amb_fog",
}


-- The second ring's beds: one per district, plus the two set pieces.
Audio.Cues.amb_beginning = { id = "", volume = 0.26, looped = true, label = "A meadow, two chairs, birds at a distance" }
Audio.Cues.amb_talk = { id = "", volume = 0.26, looped = true, label = "A warm room, terminal fans, one lamp humming" }
Audio.Cues.amb_atelier = { id = "", volume = 0.26, looped = true, label = "A workshop, a turntable, a pencil on paper" }
Audio.Cues.amb_sound = { id = "", volume = 0.26, looped = true, label = "Chimes, water, and a shell holding a note" }
Audio.Cues.amb_month = { id = "", volume = 0.26, looped = true, label = "A boulevard of lamps and brass plates" }
Audio.Cues.amb_theater = { id = "", volume = 0.26, looped = true, label = "A cinema house before the film, seats folding" }
Audio.Cues.amb_fest = { id = "", volume = 0.26, looped = true, label = "A fairground at dusk, a generator, laughter" }
Audio.Cues.amb_distance = { id = "", volume = 0.26, looped = true, label = "A platform, rails cooling, a board clicking" }
Audio.Cues.amb_lights = { id = "", volume = 0.26, looped = true, label = "Neon, traffic, a busker two streets over" }
Audio.Cues.amb_seasons = { id = "", volume = 0.26, looped = true, label = "Four winds arguing in four directions" }
Audio.Cues.amb_obs = { id = "", volume = 0.26, looped = true, label = "A dome, wind at the slit, forty quiet stars" }
Audio.Cues.amb_infinite = { id = "", volume = 0.26, looped = true, label = "Three floors of paper and careful footsteps" }
Audio.Cues.music_theater = { id = "", volume = 0.26, looped = false, label = "The projection room theme" }
Audio.Cues.music_festival = { id = "", volume = 0.26, looped = false, label = "The festival theme" }
Audio.Cues.sfx_chime = { id = "", volume = 0.26, looped = false, label = "A chime answering a hand" }
Audio.Cues.sfx_tram = { id = "", volume = 0.26, looped = false, label = "A tram pulling away" }

Audio.RoomAmbience = {
	vestibule = "amb_vestibule",
	rotunda = "amb_rotunda",
	year1 = "amb_year1",
	year2 = "amb_year2",
	year3 = "amb_year3",
	archive = "amb_archive",
	plaza = "amb_plaza",
	school = "amb_school",
	residential = "amb_home",
	city = "amb_city",
	firstdate = "amb_date",
	rainypark = "amb_park",
	garden = "amb_garden",
	longarchive = "amb_longarchive",
	beginning = "amb_beginning",
	conversations = "amb_talk",
	atelier = "amb_atelier",
	sound = "amb_sound",
	monthsary = "amb_month",
	theater = "amb_theater",
	festival = "amb_fest",
	distance = "amb_distance",
	citylights = "amb_lights",
	seasons = "amb_seasons",
	observatory = "amb_obs",
	infinite = "amb_infinite",
	fantasy = "amb_otherworld",
}

function Audio.Get(key)
	return Audio.Cues[key]
end

function Audio.Id(key)
	local cue = Audio.Cues[key]
	return cue and cue.id or ""
end

function Audio.Summary()
	local total, filled = 0, 0
	for _, cue in pairs(Audio.Cues) do
		total = total + 1
		if cue.id ~= "" then
			filled = filled + 1
		end
	end
	return { total = total, filled = filled }
end

return Audio
