--[[
	World.lua
	The open world: nine districts, thirty-five discoverable memories, eleven
	people, six hidden places, four optional quests, and the words the garden says
	at the end.

	Same rule as Story.lua: nothing here invents your life. Every memory is
	written as a *kind* of moment and carries `needs`, which says exactly what to
	replace it with. Every photograph, voice note and sound is an empty slot in
	Media.lua / Audio.lua — this file only says where they live.

	Bounds are the same numbers the builder uses (tools/districts.py). The
	verifier compares this table against assets/world_map.json, so a district
	cannot quietly drift away from its geometry.
]]

local World = {}

World.TotalMemories = 35
World.TotalDistricts = 9

-- One in-game day is 40 real minutes: long enough to watch a sunset, short
-- enough that you are not waiting for one.
World.Clock = {
	StartHour = 9.0,
	SecondsPerHour = 100.0,
	NightFrom = 19.0,
	NightTo = 6.0,
}

World.Districts = {
	plaza = {
		Label = "Museum Grounds",
		Subtitle = "The forecourt, the fountains, and the way in.",
		Bounds = { MinX = -200, MaxX = 200, MinZ = 66, MaxZ = 300 },
		Arrival = "Everything in this place was built to be walked toward.",
		Film = "plaza",
		Soundscape = "amb_plaza",
		Colour = Color3.fromRGB(201, 162, 39),
	},
	school = {
		Label = "The School District",
		Subtitle = "Corridors, a yard, and a bell nobody rings any more.",
		Bounds = { MinX = -680, MaxX = -260, MinZ = 100, MaxZ = 560 },
		Arrival = "Some rooms you only remember by the sound of the bell leaving them.",
		Film = "school",
		Soundscape = "amb_school",
		Colour = Color3.fromRGB(122, 147, 184),
	},
	residential = {
		Label = "The Neighbourhood",
		Subtitle = "Porch lights, hedges, and a street that knows your footsteps.",
		Bounds = { MinX = 260, MaxX = 680, MinZ = 100, MaxZ = 560 },
		Arrival = "Ordinary streets are where most of a life actually happens.",
		Film = "residential",
		Soundscape = "amb_home",
		Colour = Color3.fromRGB(151, 190, 148),
	},
	city = {
		Label = "The City",
		Subtitle = "Trams, neon, and one table that is always free.",
		Bounds = { MinX = -300, MaxX = 300, MinZ = 540, MaxZ = 980 },
		Arrival = "Cities are loud so that the quiet between two people can be louder.",
		Film = "city",
		Soundscape = "amb_city",
		Colour = Color3.fromRGB(232, 120, 166),
	},
	firstdate = {
		Label = "Where It Started",
		Subtitle = "One restaurant, one bench, one pier, one evening.",
		Bounds = { MinX = -1100, MaxX = -380, MinZ = 700, MaxZ = 1100 },
		Arrival = "You do not remember the food. You remember being careful with your hands.",
		Film = "firstdate",
		Soundscape = "amb_date",
		Colour = Color3.fromRGB(224, 169, 109),
	},
	rainypark = {
		Label = "The Rainy Park",
		Subtitle = "Puddles, a pond, and a shelter that has heard everything.",
		Bounds = { MinX = 380, MaxX = 820, MinZ = 720, MaxZ = 1140 },
		Arrival = "It rains here more than it should. Nobody has ever complained.",
		Film = "rainypark",
		Soundscape = "amb_park",
		Colour = Color3.fromRGB(120, 214, 224),
	},
	archive = {
		Label = "The Long Archive",
		Subtitle = "A colonnade of years, kept cool and quiet.",
		Bounds = { MinX = -380, MaxX = -220, MinZ = -640, MaxZ = -280 },
		Arrival = "Not every year gets a room. These got a corridor.",
		Film = "archive",
		Soundscape = "amb_longarchive",
		Colour = Color3.fromRGB(188, 182, 170),
	},
	fantasy = {
		Label = "The Other World",
		Subtitle = "Crystal, a wishing well, and a terrace above the fog.",
		Bounds = { MinX = -300, MaxX = 300, MinZ = -920, MaxZ = -580 },
		Arrival = "Every love story keeps one room that is not for anybody else.",
		Film = "fantasy",
		Soundscape = "amb_otherworld",
		Colour = Color3.fromRGB(150, 190, 255),
	},
	garden = {
		Label = "The Final Garden",
		Subtitle = "Twenty-eight lanterns, one letter, and a night sky that waits.",
		Bounds = { MinX = -460, MaxX = 460, MinZ = -1400, MaxZ = -1000 },
		Arrival = "Everything you read is out here, lit.",
		Film = "garden",
		Soundscape = "amb_garden",
		Colour = Color3.fromRGB(255, 236, 198),
	},
}

World.DistrictOrder = { "plaza", "school", "residential", "city", "firstdate",
	"rainypark", "archive", "fantasy", "garden" }

--[[
	Discoverable memories. `key` is the name of the object in the world
	(Memory_<key>); `object` says what the thing looks like, so you know which
	photograph belongs on it.
]]
World.Memories = {
	-- Museum grounds
	{ key = "w_plaza_1", district = "plaza", title = "The Way In", object = "a small frame on a plinth",
		body = "The last few metres before a door are the longest ones. Every museum has a forecourt for exactly this reason: somewhere to slow down before you decide to feel something.",
		needs = "A photograph of the two of you arriving somewhere — any doorway will do." },
	{ key = "w_plaza_2", district = "plaza", title = "The Fountain", object = "a frame beside the fountain",
		body = "Water is the cheapest magic there is. It makes a courtyard sound inhabited even when nobody is talking, which is why every city in the world puts one in its square.",
		needs = "A photograph taken next to running water, or the story of one you both remember." },
	{ key = "w_plaza_3", district = "plaza", title = "The Long Approach", object = "a frame on the axis",
		body = "A building you walk toward is a promise being kept slowly. This whole approach exists so the first room does not arrive too early.",
		needs = "Whatever the two of you were doing the first time you went somewhere together on purpose." },

	-- School
	{ key = "w_school_1", district = "school", title = "The Gate", object = "a frame by the school gate",
		body = "School gates are the first place most people learn that a day can be long in two directions at once: too slow inside, too fast after.",
		needs = "A school photograph, a uniform, an ID, or a memory of a corridor." },
	{ key = "w_school_2", district = "school", title = "The Lockers", object = "a frame under the covered walkway",
		body = "Lockers are little doors you open in front of other people. Most of what happens at school happens in the two seconds after one closes.",
		needs = "Something from that era you are willing to show: a notebook, a note, a photograph." },
	{ key = "w_school_3", district = "school", title = "The Court", object = "a frame by the basketball court",
		body = "Every school has one rectangle where people are allowed to be loud. The rules were never the point; the audience was.",
		needs = "A photograph of a game, a practice, or a day you were made to run." },
	{ key = "w_school_4", district = "school", title = "The Bleachers", object = "a frame below the bleachers",
		body = "The best seats were always the worst ones. Nobody sat on the bleachers to watch the game.",
		needs = "The story of who you sat with, and what you were actually watching." },

	-- Neighbourhood
	{ key = "w_home_1", district = "residential", title = "The Porch Light", object = "a frame on the first porch",
		body = "A porch light is a sentence: someone expects you, and they expect you specifically.",
		needs = "A photograph of a house, a street, or a window at night." },
	{ key = "w_home_2", district = "residential", title = "The Playground", object = "a frame by the swings",
		body = "Swings are the only piece of playground equipment that adults still use without explaining themselves.",
		needs = "A photograph from any playground, at any age." },
	{ key = "w_home_3", district = "residential", title = "The Community Garden", object = "a frame between the beds",
		body = "People who plant things together are making a very quiet kind of promise: that they will still be here when it grows.",
		needs = "Something grown, given, or carried home in a pot." },
	{ key = "w_home_4", district = "residential", title = "The Street", object = "a frame on the pavement",
		body = "Nobody photographs the walk between two places, and that is where most of the talking happens.",
		needs = "The route you know by heart, and one photograph taken on it." },

	-- City
	{ key = "w_city_1", district = "city", title = "The Square", object = "a frame at the fountain",
		body = "A city square is a room with no ceiling where everyone is briefly allowed to do nothing.",
		needs = "A photograph of a city, a trip, a day that ran later than planned." },
	{ key = "w_city_2", district = "city", title = "The Corner Table", object = "a frame outside the cafe",
		body = "Some tables become yours. You sit at them once, and after that the whole street organises itself around them.",
		needs = "A photograph at a table, or the receipt you both remember." },
	{ key = "w_city_3", district = "city", title = "The Cinema", object = "a frame under the marquee",
		body = "A dark room with strangers in it, and you spent the whole film aware of one elbow.",
		needs = "The film you saw, or the ticket, or the argument about the ending." },
	{ key = "w_city_4", district = "city", title = "The Trams", object = "a frame by the rails",
		body = "Public transport is the only place the city lets you be still next to a stranger.",
		needs = "A ride you both remember, and where it was going." },
	{ key = "w_city_5", district = "city", title = "The Flowers", object = "a frame at the stall",
		body = "Flowers are bought in a hurry and remembered for years. Nobody has ever worked out why that is.",
		needs = "The photograph of the flowers, or the reason for them." },

	-- First date
	{ key = "w_date_1", district = "firstdate", title = "The Table", object = "a frame in the courtyard",
		body = "This is the table where the evening decided. It was not a big gesture that did it. It was somebody choosing what to say next.",
		needs = "Any photograph of that evening, or the shape of the place you actually went." },
	{ key = "w_date_2", district = "firstdate", title = "The Bench", object = "a frame facing the water",
		body = "The conversation after the meal is the real first date. Everything before it was an interview.",
		needs = "What you talked about when nobody was performing any more." },
	{ key = "w_date_3", district = "firstdate", title = "The End of the Pier", object = "a frame at the pier's end",
		body = "You walked to the end of the pier because the end of a pier is an honest place: there is nothing to look at but each other and the water.",
		needs = "A photograph of the water, the sky, or the two of you not looking at the camera." },

	-- Rainy park
	{ key = "w_park_1", district = "rainypark", title = "The Shelter", object = "a frame under the shelter",
		body = "Weather is the only thing that can make two people stand closer without either of them deciding to.",
		needs = "A photograph taken during rain, or the story of one you got caught in." },
	{ key = "w_park_2", district = "rainypark", title = "The Pond", object = "a frame at the pond edge",
		body = "A pond is a puddle that got taken seriously. You can sit here long enough for a whole afternoon to be used up well.",
		needs = "A quiet afternoon, and what you did with it." },
	{ key = "w_park_3", district = "rainypark", title = "The Gazebo", object = "a frame inside the gazebo",
		body = "Every park gazebo is somebody's indoor place, borrowed.",
		needs = "A photograph from under a roof that was not yours." },
	{ key = "w_park_4", district = "rainypark", title = "The Swings", object = "a frame by the playground",
		body = "There is a particular conversation that can only happen while swinging. Nobody knows why. Everybody knows it.",
		needs = "Who was there, and what was said when one of you went higher than the other." },

	-- Long archive
	{ key = "w_archive_1", district = "archive", title = "The First Year", object = "a frame in the colonnade",
		body = "The years got their own corridor because they deserve walking slowly, not scrolling.",
		needs = "The photograph from year one that you would put on a wall." },
	{ key = "w_archive_2", district = "archive", title = "The Second Year", object = "a frame in the colonnade",
		body = "Year two is where the ordinary weeks live. Nobody takes photographs of ordinary weeks. That is the whole trouble.",
		needs = "One ordinary-week photograph: a room, a meal, a bad haircut, anything real." },
	{ key = "w_archive_3", district = "archive", title = "The Third Year", object = "a frame in the colonnade",
		body = "By year three you know the corridor. Knowing it is not the same as being bored of it.",
		needs = "The most recent photograph you both like, imperfect included." },
	{ key = "w_archive_4", district = "archive", title = "The Months That Waited", object = "a frame at the far end",
		body = "Some months are not for photographs. They are for holding on, and then for being glad they are over.",
		needs = "The thing you are proudest of getting through, said plainly." },

	-- Other world
	{ key = "w_fantasy_1", district = "fantasy", title = "The Gate of Years", object = "a frame at the gate",
		body = "Every long story needs one place where the rules are allowed to be different, or nobody would ever get to say the real thing.",
		needs = "The private joke, the nickname, the universe only the two of you built." },
	{ key = "w_fantasy_2", district = "fantasy", title = "The Wishing Well", object = "a frame at the well",
		body = "You both threw something in and neither of you said what you wished for. That is how it works.",
		needs = "The wish, or the promise of one." },
	{ key = "w_fantasy_3", district = "fantasy", title = "The Crystal Grove", object = "a frame among the crystals",
		body = "Anything that glows in a dark field is a small argument that the dark is not the whole story.",
		needs = "Whatever your version of this place is: a game, a book, a film, a night that felt invented." },
	{ key = "w_fantasy_4", district = "fantasy", title = "The Terrace", object = "a frame on the terrace",
		body = "Standing above everything, with the whole map visible below, is the closest a person gets to feeling omniscient about their own life.",
		needs = "A view you shared, and who pointed at what first." },
	{ key = "w_fantasy_5", district = "fantasy", title = "The Maze", object = "a frame in the hedge maze",
		body = "The maze has an ending. It also has about forty wrong turns, and those were the good part.",
		needs = "A time you were lost together and did not mind." },

	-- Garden
	{ key = "w_garden_1", district = "garden", title = "The Lanterns", object = "a frame among the lanterns",
		body = "Twenty-eight lanterns, one for every exhibit inside. Nothing out here is decorative; everything out here corresponds to something you read.",
		needs = "Nothing. This one is complete when the lanterns are lit." },
	{ key = "w_garden_2", district = "garden", title = "The Reflecting Pool", object = "a frame at the pool",
		body = "The pool is here so the sky has somewhere to be. So is the rest of this place.",
		needs = "The photograph you would want reflected back at you." },
	{ key = "w_garden_3", district = "garden", title = "The Letter", object = "a frame at the lectern",
		body = "The letter is the only thing in the world that was written before the world was built.",
		needs = "Nothing. The letter is in Letter.lua, waiting for your real words." },
}

-- Eleven people. They are all welcoming and none of them knows your history:
-- they point at places, they do not tell you what happened in them.
World.Npcs = {
	npc_guide = {
		Title = "The Guide", Where = "the museum door",
		Lines = {
			"Everything past this door is open. Nothing here is locked, and nothing here is timed.",
			"The wings go left, ahead, and right. The stairs go down. The garden is at the far north, past the other world.",
			"If a frame is dark, walk closer. If a frame is empty, it is telling you the truth.",
			"Take your time. The building is not going anywhere.",
		},
	},
	npc_caretaker = {
		Title = "The Caretaker", Where = "the school walkway",
		Lines = {
			"Mind the lockers. Some of them still stick, forty years after they should have been replaced.",
			"I keep the yard swept and the notice board honest. That is the whole job.",
			"Bleachers at the far end are the best seat in the district. Always were.",
		},
	},
	npc_student = {
		Title = "A Student", Where = "the yard",
		Lines = {
			"I am not skipping. I am between things.",
			"The court is free if you want it. Nobody plays after four.",
			"You are not from here. That is fine. Nobody is, eventually.",
		},
	},
	npc_neighbour = {
		Title = "The Neighbour", Where = "the street",
		Lines = {
			"Third house down has the porch light on all night. Has for years.",
			"I water the community beds on Tuesdays. Help yourself to the hedge trimmings.",
			"Everyone on this street is either leaving or coming back. Mostly coming back.",
		},
	},
	npc_postman = {
		Title = "The Postman", Where = "the street",
		Lines = {
			"Letters still matter. Ask anyone who has waited for one.",
			"Fourteen mailboxes, three barking dogs, one very good cat.",
			"If you are looking for the garden, keep going north. You will know it.",
		},
	},
	npc_florist = {
		Title = "The Florist", Where = "the flower stall",
		Lines = {
			"Take a flower. No, really. First one is always free.",
			"People buy flowers for apologies and anniversaries. I never ask which.",
			"The cinema across the road shows one film at a time. It is always the same film.",
		},
	},
	npc_busker = {
		Title = "The Busker", Where = "the square",
		Lines = {
			"I only play songs nobody requests. Keeps the crowd honest.",
			"The tram comes every four minutes. It has never once been on time.",
			"Toss a coin in the fountain. It is cheaper than therapy.",
		},
	},
	npc_waiter = {
		Title = "The Waiter", Where = "the first table",
		Lines = {
			"Table by the water is free. It is always free. Nobody sits anywhere else.",
			"We keep the string lights on all night. It is not efficient. It is correct.",
			"Whatever you order, take your time. The evening is the point.",
		},
	},
	npc_groundskeeper = {
		Title = "The Groundskeeper", Where = "the park",
		Lines = {
			"It rains here more than it should. I have stopped arguing with the sky.",
			"The pond has three fish, two frogs and one very determined paper boat.",
			"Gazebo is dry. The shelter is drier. Both are yours.",
		},
	},
	npc_archivist = {
		Title = "The Archivist", Where = "the long archive",
		Lines = {
			"Nine bays. Each one a year, or a season, or a month that needed patience.",
			"Nothing in here is dramatised. That is what makes it worth reading.",
			"The far end is the quietest. It is also where people stop.",
		},
	},
	npc_keeper = {
		Title = "The Keeper", Where = "the other world",
		Lines = {
			"You found the terrace. Few people climb. Fewer stay.",
			"Throw a coin in the well. Do not tell me the wish.",
			"Past the bridge is the garden. It is night there all the time, on purpose.",
		},
	},
}

-- Six places with no sign pointing at them.
World.Secrets = {
	{ id = "secret_bleachers", district = "school", X = -470, Z = 528, Radius = 18,
		title = "Behind the Bleachers",
		body = "A gap of about a metre, and a whole other school inside it." },
	{ id = "secret_pier", district = "firstdate", X = -1010, Z = 960, Radius = 16,
		title = "Under the Pier",
		body = "The water sounds completely different from underneath." },
	{ id = "secret_maze", district = "fantasy", X = 170, Z = -900, Radius = 15,
		title = "The End of the Maze",
		body = "The hedge opens on nothing at all, which is the reward." },
	{ id = "secret_archive", district = "archive", X = -344, Z = -612, Radius = 14,
		title = "Behind the Colonnade",
		body = "A service gap between the piers. Cool air, and the sound of your own steps." },
	{ id = "secret_willows", district = "rainypark", X = 520, Z = 1096, Radius = 16,
		title = "Under the Willows",
		body = "The branches hang low enough to make a room, and the ground is dry underneath." },
	{ id = "secret_garden", district = "garden", X = 0, Z = -1350, Radius = 20,
		title = "Beyond the Arches",
		body = "Past the last arch the lanterns stop, and the sky does the lighting." },
}

-- Four things to do that are not on the way to anywhere.
World.Quests = {
	{
		id = "the_long_way", title = "The Long Way", kind = "districts",
		desc = "Walk into all nine districts. No teleporting; the roads are the point.",
		reward = "The map stops being a list and becomes a place.",
	},
	{
		id = "every_frame", title = "Every Frame", kind = "exhibits",
		desc = "Read all twenty-eight exhibits in the museum.",
		reward = "The lanterns in the garden light, and the case in the rotunda opens.",
	},
	{
		id = "the_stars", title = "The Twelve", kind = "stars",
		desc = "Find all twelve brass stars hidden in the museum.",
		reward = "A line in the letter that only appears if you found them.",
	},
	{
		id = "all_memories", title = "Every Object", kind = "memories",
		desc = "Find all thirty-five memory objects in the open world.",
		reward = "The garden's pool reflects the whole sky.",
	},
}

-- District films. Same shot format as Story.Cinematics; the markers exist in the
-- place as CAM_<district>_A / LOOK_<district>_A and _B.
World.Cinematics = {
	plaza = { shots = {
		{ from = "CAM_plaza_A", look = "LOOK_plaza_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "The museum is one building. Everything else out here is the rest of a life." },
		{ from = "CAM_plaza_B", look = "LOOK_plaza_B", duration = 3.4, fov = 52, ease = "Quad",
			line = "Walk toward it or walk past it. Both are allowed." },
	} },
	school = { shots = {
		{ from = "CAM_school_A", look = "LOOK_school_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "School: the first place that made you stand in a line and wait." },
		{ from = "CAM_school_B", look = "LOOK_school_B", duration = 3.4, fov = 52, ease = "Quad",
			line = "The lockers still stick. Some things are load-bearing." },
	} },
	residential = { shots = {
		{ from = "CAM_residential_A", look = "LOOK_residential_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "A neighbourhood is a hundred small decisions to stay." },
		{ from = "CAM_residential_B", look = "LOOK_residential_B", duration = 3.4, fov = 52, ease = "Quad",
			line = "Every porch light out here is somebody expecting somebody." },
	} },
	city = { shots = {
		{ from = "CAM_city_A", look = "LOOK_city_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "The city is loud on purpose, so you have to lean in." },
		{ from = "CAM_city_B", look = "LOOK_city_B", duration = 3.4, fov = 52, ease = "Quad",
			line = "Neon, trams, one corner table. That is the whole district." },
	} },
	firstdate = { shots = {
		{ from = "CAM_firstdate_A", look = "LOOK_firstdate_A", duration = 5.0, fov = 56, ease = "Sine",
			line = "This is the part of the world built from one evening." },
		{ from = "CAM_firstdate_B", look = "LOOK_firstdate_B", duration = 4.0, fov = 50, ease = "Quad",
			line = "The pier is honest. There is nothing out there but each other and the water." },
	} },
	rainypark = { shots = {
		{ from = "CAM_rainypark_A", look = "LOOK_rainypark_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "It rains here more than anywhere else. That is not a bug." },
		{ from = "CAM_rainypark_B", look = "LOOK_rainypark_B", duration = 3.4, fov = 52, ease = "Quad",
			line = "The pond, the gazebo, the swings. Sit down. Nobody is counting." },
	} },
	archive = { shots = {
		{ from = "CAM_archive_A", look = "LOOK_archive_A", duration = 4.4, fov = 56, ease = "Sine",
			line = "Nine bays of years, out in the open air where you can walk them." },
		{ from = "CAM_archive_B", look = "LOOK_archive_B", duration = 3.8, fov = 50, ease = "Quad",
			line = "Nothing in here is dramatised. Read it plainly." },
	} },
	fantasy = { shots = {
		{ from = "CAM_fantasy_A", look = "LOOK_fantasy_A", duration = 4.6, fov = 58, ease = "Sine",
			line = "Every long story keeps one room that is not for anybody else." },
		{ from = "CAM_fantasy_B", look = "LOOK_fantasy_B", duration = 3.6, fov = 52, ease = "Quad",
			line = "The terrace is the highest ground in the world. Look back at everything." },
	} },
	garden = { shots = {
		{ from = "CAM_garden_A", look = "LOOK_garden_A", duration = 5.4, fov = 58, ease = "Sine",
			line = "The last place. It is night here on purpose." },
		{ from = "CAM_garden_B", look = "LOOK_garden_B", duration = 4.6, fov = 50, ease = "Quad",
			line = "Twenty-eight lanterns. Count them if you like. They are all yours." },
	} },
}

-- The ending. Shown once, at the lectern, and replayable from the journal.
World.GardenFinale = {
	RequiresMemories = 20,
	Shots = {
		{ from = "CAM_garden_A", look = "LOOK_garden_A", duration = 5.0, fov = 58, ease = "Sine",
			line = "You walked the whole map. The map walked you back." },
		{ from = "CAM_garden_B", look = "LOOK_garden_B", duration = 5.0, fov = 50, ease = "Quad",
			line = "Every lantern here is a thing you chose to remember." },
		{ from = "CAM_garden_A", look = "LOOK_garden_B", duration = 5.4, fov = 46, ease = "Sine",
			line = "And the letter was always going to be at the end of it." },
	},
	Letter = {
		Title = "THE LETTER AT THE END",
		Body = "The letter in your hands is the one from the museum's final case, in full, in the open, under the sky. Read it slowly. It was written for exactly this moment.",
	},
}

World.Weather = {
	Order = { "clear", "cloudy", "rain", "storm", "fog", "clear_night" },
	ChangeEverySeconds = { 180, 320 },
	Presets = {
		clear = { Rain = 0, FogStart = 900, FogEnd = 4000, FogColour = Color3.fromRGB(198, 208, 220),
			Clouds = 0.25, Wind = 1.0, Brightness = 2.0 },
		cloudy = { Rain = 0, FogStart = 700, FogEnd = 3200, FogColour = Color3.fromRGB(186, 190, 196),
			Clouds = 0.65, Wind = 1.4, Brightness = 1.4 },
		rain = { Rain = 0.55, FogStart = 420, FogEnd = 2200, FogColour = Color3.fromRGB(166, 176, 186),
			Clouds = 0.85, Wind = 2.0, Brightness = 0.9 },
		storm = { Rain = 1.0, FogStart = 260, FogEnd = 1500, FogColour = Color3.fromRGB(140, 148, 160),
			Clouds = 1.0, Wind = 3.2, Brightness = 0.7 },
		fog = { Rain = 0.0, FogStart = 40, FogEnd = 620, FogColour = Color3.fromRGB(198, 202, 208),
			Clouds = 0.7, Wind = 0.6, Brightness = 1.2 },
		clear_night = { Rain = 0, FogStart = 800, FogEnd = 3600, FogColour = Color3.fromRGB(46, 54, 78),
			Clouds = 0.2, Wind = 0.8, Brightness = 0.6 },
	},
}

-- One line per district when the weather changes, so the sky has a voice.
World.WeatherLines = {
	clear = "The sky opens up.",
	cloudy = "Clouds come in from the west.",
	rain = "It starts to rain.",
	storm = "The rain gets serious.",
	fog = "Fog settles over everything.",
	clear_night = "The sky clears, and it is night.",
}

function World.Memory(key)
	for _, entry in ipairs(World.Memories) do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

function World.DistrictAt(x, z)
	for _, id in ipairs(World.DistrictOrder) do
		local bounds = World.Districts[id].Bounds
		if x >= bounds.MinX and x <= bounds.MaxX and z >= bounds.MinZ and z <= bounds.MaxZ then
			return id
		end
	end
	return nil
end

function World.Secret(id)
	for _, entry in ipairs(World.Secrets) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function World.Quest(id)
	for _, entry in ipairs(World.Quests) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function World.MemoriesIn(districtId)
	local list = {}
	for _, entry in ipairs(World.Memories) do
		if entry.district == districtId then
			table.insert(list, entry)
		end
	end
	return list
end

return World
