--[[
	World.lua
	The open world: twenty-one districts, seventy-two discoverable memories,
	twenty-three people, eleven hidden places, five optional quests, and the words
	the garden says at the end.

	Same rule as Story.lua: nothing here invents your life. Every memory is
	written as a *kind* of moment and carries `needs`, which says exactly what to
	replace it with. Every photograph, voice note and sound is an empty slot in
	Media.lua / Audio.lua — this file only says where they live.

	Bounds are the same numbers the builder uses (tools/districts.py). The
	verifier compares this table against assets/world_map.json, so a district
	cannot quietly drift away from its geometry.
]]

local World = {}

World.TotalMemories = 72
World.TotalDistricts = 21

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
		Bounds = { MinX = -300, MaxX = 300, MinZ = 562, MaxZ = 980 },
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
		Bounds = { MinX = -212, MaxX = 300, MinZ = -920, MaxZ = -580 },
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

	-- ---------------------------------------------------------- second ring --
	beginning = {
		Label = "The Beginning of Us",
		Subtitle = "A meadow, two chairs, and a wall with nothing written on it yet.",
		Bounds = { MinX = -1060, MaxX = -750, MinZ = 380, MaxZ = 660 },
		Arrival = "Before there was any of this, there was the first time you did not want to leave.",
		Film = "beginning",
		Soundscape = "amb_beginning",
		Colour = Color3.fromRGB(214, 176, 132),
	},
	conversations = {
		Label = "The Conversations",
		Subtitle = "Twelve terminals, twelve blank highlights, one long warm room.",
		Bounds = { MinX = -1450, MaxX = -1120, MinZ = 100, MaxZ = 420 },
		Arrival = "Everything that was ever worked out between you was worked out in words.",
		Film = "conversations",
		Soundscape = "amb_talk",
		Colour = Color3.fromRGB(198, 178, 142),
	},
	atelier = {
		Label = "The Animation Atelier",
		Subtitle = "A rig on a turntable, a timeline of keys, and four easing curves.",
		Bounds = { MinX = -1450, MaxX = -1000, MinZ = -450, MaxZ = -100 },
		Arrival = "Someone had to teach the characters how to walk before they could walk to you.",
		Film = "atelier",
		Soundscape = "amb_atelier",
		Colour = Color3.fromRGB(176, 152, 200),
	},
	sound = {
		Label = "The Sound Garden",
		Subtitle = "An acoustic shell, eight music boxes, and a fountain you can hear think.",
		Bounds = { MinX = -1000, MaxX = -600, MinZ = -750, MaxZ = -350 },
		Arrival = "Some memories are not pictures at all. They are a sound, and you are standing in it.",
		Film = "sound",
		Soundscape = "amb_sound",
		Colour = Color3.fromRGB(150, 206, 196),
	},
	monthsary = {
		Label = "The Monthsary Boulevard",
		Subtitle = "Twelve pavilions, six a side, each one waiting for its own month.",
		Bounds = { MinX = -300, MaxX = 300, MinZ = 1200, MaxZ = 1520 },
		Arrival = "A boulevard is a calendar you can walk down.",
		Film = "monthsary",
		Soundscape = "amb_month",
		Colour = Color3.fromRGB(226, 186, 120),
	},
	theater = {
		Label = "The Memory Theater",
		Subtitle = "A screen, eight rows, one private room upstairs, one long lobby.",
		Bounds = { MinX = -800, MaxX = -380, MinZ = 1200, MaxZ = 1540 },
		Arrival = "Sit anywhere. The film has been waiting a long time to start.",
		Film = "theater",
		Soundscape = "amb_theater",
		Colour = Color3.fromRGB(206, 96, 104),
	},
	festival = {
		Label = "The Festival of Memories",
		Subtitle = "A wheel, a carousel, six stalls, and a thousand lights that only work at night.",
		Bounds = { MinX = 380, MaxX = 980, MinZ = 1180, MaxZ = 1620 },
		Arrival = "Every festival is a small argument that the year deserves a party in the middle of it.",
		Film = "festival",
		Soundscape = "amb_fest",
		Colour = Color3.fromRGB(240, 168, 96),
	},
	distance = {
		Label = "The Distance Between Us",
		Subtitle = "Two platforms, one train that is not leaving, and a bridge with a view.",
		Bounds = { MinX = 820, MaxX = 1400, MinZ = 60, MaxZ = 460 },
		Arrival = "This is not a trip either of you took. It is the shape of the waiting.",
		Film = "distance",
		Soundscape = "amb_distance",
		Colour = Color3.fromRGB(150, 162, 196),
	},
	citylights = {
		Label = "The City of Lights",
		Subtitle = "Six towers, six neon names, one rooftop with a table for two.",
		Bounds = { MinX = 900, MaxX = 1500, MinZ = 560, MaxZ = 1020 },
		Arrival = "The city at night is the only place that looks better the less you can see.",
		Film = "citylights",
		Soundscape = "amb_lights",
		Colour = Color3.fromRGB(255, 150, 200),
	},
	seasons = {
		Label = "The Valley of Seasons",
		Subtitle = "Spring, summer, autumn and winter, one quadrant each, all at once.",
		Bounds = { MinX = 950, MaxX = 1550, MinZ = -520, MaxZ = -60 },
		Arrival = "Time does not pass here. It stands in four corners and lets you choose.",
		Film = "seasons",
		Soundscape = "amb_seasons",
		Colour = Color3.fromRGB(186, 214, 176),
	},
	observatory = {
		Label = "The Observatory of Our Years",
		Subtitle = "Three constellations on the floor, a dome of forty stars, four telescopes.",
		Bounds = { MinX = 1600, MaxX = 2100, MinZ = 620, MaxZ = 1100 },
		Arrival = "Three years, drawn as three shapes in the same sky.",
		Film = "observatory",
		Soundscape = "amb_obs",
		Colour = Color3.fromRGB(176, 190, 236),
	},
	infinite = {
		Label = "The Infinite Archive",
		Subtitle = "Three floors of shelves, a stair between each, one room marked NOT YET.",
		Bounds = { MinX = 600, MaxX = 1150, MinZ = -880, MaxZ = -520 },
		Arrival = "An archive is a promise that the ordinary days will not be thrown away.",
		Film = "infinite",
		Soundscape = "amb_infinite",
		Colour = Color3.fromRGB(206, 190, 156),
	},
}

World.DistrictOrder = { "plaza", "beginning", "conversations", "atelier", "sound",
	"school", "residential", "city", "firstdate", "rainypark",
	"archive", "infinite", "fantasy", "garden", "monthsary",
	"theater", "festival", "distance", "citylights", "seasons",
	"observatory" }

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

	-- ------------------------------------------------------------ second ring --
	-- The beginning
	{ key = "w_begin_1", district = "beginning", title = "Two Chairs", object = "a frame between the chairs",
		body = "Somewhere early, two people sit down facing each other and discover that the conversation is not going to end when the reason for it does.",
		needs = "A photograph from before either of you called it anything." },
	{ key = "w_begin_2", district = "beginning", title = "The First Wall", object = "a frame under the message wall",
		body = "A wall of messages is built the same way a friendship is: one line at a time, until there is no empty space left and you have to start a second wall.",
		needs = "One actual message — the oldest one you still have. Screenshot it and it goes on the wall." },
	{ key = "w_begin_3", district = "beginning", title = "The Long Path", object = "a frame at the last stele",
		body = "A path with markers on it is an argument with time: it says this happened, and then this, and none of it was nothing.",
		needs = "The order of the first four things, in your words." },

	-- The conversations
	{ key = "w_talk_1", district = "conversations", title = "The Reading Room", object = "a frame beside a terminal",
		body = "Every conversation you have ever had is still in a room somewhere, whether or not either of you could find it again.",
		needs = "One conversation you both quote from memory." },
	{ key = "w_talk_2", district = "conversations", title = "The Highlights", object = "a frame under the blank plates",
		body = "Twelve blank plates wait above the shelves. They are not empty because nothing happened; they are empty because a person has to choose.",
		needs = "Twelve messages that mattered, or two, or one. The wall does not judge the number." },
	{ key = "w_talk_3", district = "conversations", title = "The Long One", object = "a frame by the shelves",
		body = "The conversations that changed things were rarely the dramatic ones. They were the ones that went on until somebody fell asleep mid-sentence.",
		needs = "The message that took the longest to write, or the one that took no time at all." },

	-- The atelier
	{ key = "w_atelier_1", district = "atelier", title = "The Turntable", object = "a frame at the rig",
		body = "Before a character can hold a hand, somebody has to decide what a shoulder does when the hand lifts. This room is that decision, made visible.",
		needs = "Nothing personal. This one is about the work, and it is honest about it." },
	{ key = "w_atelier_2", district = "atelier", title = "The Curve", object = "a frame beside the ramps",
		body = "Four curves, four ways of arriving. Linear is a machine. Ease in and out is a person walking into a room where somebody they like is already standing.",
		needs = "A clip that made you rewind it. That is the same idea." },
	{ key = "w_atelier_3", district = "atelier", title = "The Stage", object = "a frame at the stage lip",
		body = "Everything in this world that moves was rehearsed here first, badly, one joint at a time.",
		needs = "A video of the two of you being bad at something together." },

	-- The sound garden
	{ key = "w_sound_1", district = "sound", title = "The Music Box", object = "a frame on a music box",
		body = "A music box is a memory with a handle. Turn it and the same eight seconds happen again, exactly, forever.",
		needs = "The song that is yours. Upload it, and this box plays it." },
	{ key = "w_sound_2", district = "sound", title = "The Shell", object = "a frame at the acoustic shell",
		body = "An acoustic shell exists so one person can be heard by three hundred. Most of what matters is said to one.",
		needs = "A voice note. Yours, or the one you kept." },
	{ key = "w_sound_3", district = "sound", title = "The Fountain", object = "a frame at the water",
		body = "Water is the only instrument that never plays the same thing twice.",
		needs = "A recording of somewhere you were together, with nothing but background in it." },

	-- The monthsary boulevard
	{ key = "w_month_1", district = "monthsary", title = "The First Pavilion", object = "a frame in the first pavilion",
		body = "A month is the smallest unit of staying. Anyone can have a good day; a month has to be chosen.",
		needs = "A photograph from the first month, even a bad one. Especially a bad one." },
	{ key = "w_month_2", district = "monthsary", title = "The Middle", object = "a frame at the fountain",
		body = "The months in the middle are the ones nobody photographs. They are also the ones that made it three years.",
		needs = "One ordinary photograph from an ordinary month." },
	{ key = "w_month_3", district = "monthsary", title = "The Last Plate", object = "a frame at the far pavilion",
		body = "The twelfth pavilion faces back down the boulevard. That is deliberate: you are supposed to see how far you walked.",
		needs = "A photograph from the most recent month you would want on a wall." },

	-- The theater
	{ key = "w_theater_1", district = "theater", title = "The Screen", object = "a frame under the screen",
		body = "The best part of a cinema is the two minutes before the film, when the lights are still half up and nobody has decided anything yet.",
		needs = "A video of the two of you, any length. It plays here." },
	{ key = "w_theater_2", district = "theater", title = "The Back Row", object = "a frame in the last row",
		body = "Nobody sits in the back row to watch the film.",
		needs = "The film you saw on the date this district is named after, if there was one." },
	{ key = "w_theater_3", district = "theater", title = "The Small Room", object = "a frame in the private room",
		body = "A private screening room is a cinema for people who would rather talk about the film than watch it.",
		needs = "A clip only the two of you would find funny." },

	-- The festival
	{ key = "w_fest_1", district = "festival", title = "The Wheel", object = "a frame at the ferris wheel",
		body = "The wheel goes up and comes back down and nothing is different afterwards, and that is exactly what makes it worth doing.",
		needs = "A fairground photograph, or the story of one you almost went to." },
	{ key = "w_fest_2", district = "festival", title = "The Carousel", object = "a frame by the horses",
		body = "A carousel is a machine for being eight years old on purpose.",
		needs = "Something from childhood you would show each other." },
	{ key = "w_fest_3", district = "festival", title = "The Wishing Fountain", object = "a frame at the water",
		body = "Coins in a fountain are wishes that got as far as being made. Nothing more is promised.",
		needs = "One wish you are willing to say out loud now." },

	-- The distance
	{ key = "w_distance_1", district = "distance", title = "The Platform", object = "a frame on the platform",
		body = "Being apart is mostly a building: a platform, a board, a time that will not move quicker because you want it to.",
		needs = "A photograph of a departure you actually had, or a screenshot of the message sent from one." },
	{ key = "w_distance_2", district = "distance", title = "The Window", object = "a frame on the footbridge",
		body = "From a bridge you can see the whole city that is keeping you two apart, and it is not even a villain. It is just lit up.",
		needs = "A photograph of a city at night, taken from far enough away to miss it." },
	{ key = "w_distance_3", district = "distance", title = "The Lounge", object = "a frame in the waiting room",
		body = "The waiting room is where the distance is measured in hours instead of kilometres.",
		needs = "The message you sent while waiting for something." },

	-- The city of lights
	{ key = "w_lights_1", district = "citylights", title = "The Neon", object = "a frame under the signs",
		body = "Neon exists because somebody wanted a street to be readable at two in the morning.",
		needs = "A photograph of a sign, any sign, somewhere you were together." },
	{ key = "w_lights_2", district = "citylights", title = "The Roof", object = "a frame on the rooftop",
		body = "Every city has a roof above the noise, and every couple finds one eventually.",
		needs = "A photograph with a skyline behind you." },
	{ key = "w_lights_3", district = "citylights", title = "The Crossing", object = "a frame at the crossing",
		body = "A crossing is a place where two hundred people briefly agree about something.",
		needs = "A photograph taken mid-street, badly lit, moving." },

	-- The seasons
	{ key = "w_season_1", district = "seasons", title = "Spring", object = "a frame under the blossom",
		body = "Spring is the season that makes promises in public, then has to keep them for the rest of the year.",
		needs = "A photograph from the beginning of something." },
	{ key = "w_season_2", district = "seasons", title = "Summer", object = "a frame by the lake",
		body = "Summer is the only season people describe by what they did not do: no plans, no shoes, no hurry.",
		needs = "A photograph that looks warm." },
	{ key = "w_season_3", district = "seasons", title = "Autumn", object = "a frame on the leaf path",
		body = "Autumn is golden and slightly sad, and everyone agrees to enjoy it anyway.",
		needs = "A photograph where you are wearing a jacket." },
	{ key = "w_season_4", district = "seasons", title = "Winter", object = "a frame in the cabin",
		body = "Winter is the reason people invented doors, lamps, and staying in.",
		needs = "A photograph from the coldest night you remember together." },

	-- The observatory
	{ key = "w_star_1", district = "observatory", title = "The First Year", object = "a frame at the first constellation",
		body = "Seven stars and six lines. Any two people can see any pattern in a sky — that is what a constellation is.",
		needs = "Three things from year one, in order." },
	{ key = "w_star_2", district = "observatory", title = "The Second Year", object = "a frame at the second constellation",
		body = "The second year is the one nobody writes about, because it was mostly fine, and mostly fine is the whole point.",
		needs = "One ordinary week you would happily live again." },
	{ key = "w_star_3", district = "observatory", title = "The Third Year", object = "a frame at the third constellation",
		body = "By the third year the sky is full and you have stopped counting the shapes.",
		needs = "A photograph from this year, the one you would put last in an album." },

	-- The infinite archive
	{ key = "w_infinite_1", district = "infinite", title = "The Shelves", object = "a frame on the ground floor",
		body = "An archive is not for the important things. It is for the things somebody decided not to lose.",
		needs = "A ticket, a receipt, a note. Photograph it." },
	{ key = "w_infinite_2", district = "infinite", title = "The Second Floor", object = "a frame upstairs",
		body = "The second floor is where the things you kept without knowing why end up. They are usually the good ones.",
		needs = "Something you kept for no reason." },
	{ key = "w_infinite_3", district = "infinite", title = "Not Yet", object = "a frame in the dark room",
		body = "One room in this building is deliberately unfinished. It is the only honest way to end an archive.",
		needs = "Nothing yet. This room is for what has not happened." },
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

	-- ---------------------------------------------------------- second ring --
	npc_witness = {
		Title = "The Witness", Where = "the beginning",
		Lines = {
			"A wall like that only stays blank for so long. That is not a warning. It is a fact about walls.",
			"Everyone thinks the start is the easy part. The start is the part nobody was watching.",
			"Two chairs facing each other. That is the whole invention.",
		},
	},
	npc_reader = {
		Title = "The Reader", Where = "the conversations",
		Lines = {
			"Twelve terminals, four shelves, one lamp that is always on. It is enough.",
			"People ask me what is in the archive. I say: everything that was said, and nothing that was not.",
			"If you have a screenshot, I have a frame for it.",
		},
	},
	npc_animator = {
		Title = "The Animator", Where = "the atelier",
		Lines = {
			"The rig is not the trick. The trick is the half-second before the movement, where nothing has happened yet.",
			"Walk cycles are easy. Feet are the hard part. Feet are always the hard part.",
			"That turntable has been spinning since this place was a sketch.",
		},
	},
	npc_composer = {
		Title = "The Composer", Where = "the sound garden",
		Lines = {
			"Eight boxes, eight tunes, none of them supplied yet. I am patient and so are they.",
			"Stand in the shell and hum. The shell will do the rest. It always does.",
			"The fountain is an instrument that plays the weather.",
		},
	},
	npc_planner = {
		Title = "The Planner", Where = "the boulevard",
		Lines = {
			"Twelve pavilions for the months. Not thirty-six. Somebody decided a year is enough at a time.",
			"Every plate out here says MONTH and then a number. You can change the number. That is the point of brass.",
			"The twelfth pavilion faces the way you came. I argued for that.",
		},
	},
	npc_usher = {
		Title = "The Usher", Where = "the theater",
		Lines = {
			"Sit anywhere. The screen does not care and neither do I.",
			"I have not seen the film. I set up the projector and I leave. It is a good job.",
			"Upstairs is private. That means one room, and whoever you brought.",
		},
	},
	npc_vendor = {
		Title = "The Vendor", Where = "the festival",
		Lines = {
			"Lanterns are seven. If you are going to write on one, write something you can defend in the morning.",
			"The wheel stops at midnight. The carousel never stops. No one has explained this to me.",
			"Fireflies are free. The lanterns are not.",
		},
	},
	npc_conductor = {
		Title = "The Conductor", Where = "the platform",
		Lines = {
			"The board is blank because the train is not going anywhere. Do not read it too long.",
			"I announce departures. There have not been any yet. You are here and that is a start.",
			"Stand on the bridge if you want to see the city that is missing you.",
		},
	},
	npc_neon = {
		Title = "The Busker", Where = "the city of lights",
		Lines = {
			"Six towers, six signs, one song. That is the whole economy up here.",
			"Roofs are better than streets. Streets are for going somewhere. Roofs are for staying.",
			"I play until the lights come on. Then I play because the lights are on.",
		},
	},
	npc_herbalist = {
		Title = "The Herbalist", Where = "the valley",
		Lines = {
			"Four quadrants, four ground temperatures, one very confused thermometer.",
			"Spring does not arrive here. It waits in its corner until you want it.",
			"The winter cabin has a fire that has never gone out. That is not a technical achievement, it is a design choice.",
		},
	},
	npc_astronomer = {
		Title = "The Astronomer", Where = "the observatory",
		Lines = {
			"Three constellations. Seven stars each. Go on, count them — everybody does.",
			"I flatten the sky into maps so people can argue about it. That is most of astronomy.",
			"Look up before you look in the telescope. The dome slit is the honest view.",
		},
	},
	npc_librarian = {
		Title = "The Librarian", Where = "the infinite archive",
		Lines = {
			"Three floors. The stairs are the hard part, as in most buildings.",
			"The dark room is not a mistake. It is for what has not happened yet.",
			"Put it on a shelf and it stops being a memory and starts being evidence. That is a promotion.",
		},
	},
}

-- Twelve places with no sign pointing at them.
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

	{ id = "secret_terminals", district = "conversations", X = -1400, Z = 380, Radius = 15,
		title = "Behind the Terminals",
		body = "A service aisle between the last shelf and the wall, warm from the lamps, and entirely silent." },
	{ id = "secret_projection", district = "theater", X = -740, Z = 1490, Radius = 14,
		title = "The Projection Room",
		body = "A hatch above the private room, a stool, and a window the size of a shoebox that shows the whole screen." },
	{ id = "secret_dome", district = "observatory", X = 1850, Z = 860, Radius = 20,
		title = "Inside the Dome",
		body = "The floor of the dome, under the slit, where the sky comes in as a stripe of light." },
	{ id = "secret_carousel", district = "festival", X = 880, Z = 1300, Radius = 16,
		title = "Under the Carousel",
		body = "The machinery, the smell of grease, and the sound of a horse going round above your head." },
	{ id = "secret_roof", district = "citylights", X = 1170, Z = 640, Radius = 18,
		title = "The Roof Nobody Rents",
		body = "Up the service stair, past the café, a flat roof with four bulbs and the whole lit city in front of it." },
	{ id = "secret_turntable", district = "atelier", X = -1430, Z = -430, Radius = 14,
		title = "Behind the Turntable",
		body = "A storage nook of spare limbs, a wall of sticky notes in three colours, and a pot of cold tea." },
}

-- Five things to do that are not on the way to anywhere.
World.Quests = {
	{
		id = "the_long_way", title = "The Long Way", kind = "districts",
		desc = "Walk into all twenty-one districts. No teleporting; the roads are the point.",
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
		desc = "Find all seventy-two memory objects in the open world.",
		reward = "The garden's pool reflects the whole sky.",
	},
	{
		id = "the_hidden", title = "The Hidden", kind = "secrets",
		desc = "Stand in all twelve places that nothing points at.",
		reward = "The hidden places get names, and the journal admits they were always there.",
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

	beginning = { shots = {
		{ from = "CAM_beginning_A", look = "LOOK_beginning_A", duration = 4.6, fov = 56, ease = "Sine",
			line = "Before the museum, before the world, there was a message somebody read twice." },
		{ from = "CAM_beginning_B", look = "LOOK_beginning_B", duration = 3.8, fov = 50, ease = "Quad",
			line = "The wall out here has twelve empty plates. Bring twelve sentences and it becomes the first room." },
	} },
	conversations = { shots = {
		{ from = "CAM_conversations_A", look = "LOOK_conversations_A", duration = 4.6, fov = 56, ease = "Sine",
			line = "Every word either of you ever sent is still standing somewhere. This is where the standing is kept." },
		{ from = "CAM_conversations_B", look = "LOOK_conversations_B", duration = 3.8, fov = 50, ease = "Quad",
			line = "Twelve terminals. Twelve blank highlights. The shelves are already full of the rest." },
	} },
	atelier = { shots = {
		{ from = "CAM_atelier_A", look = "LOOK_atelier_A", duration = 4.4, fov = 58, ease = "Sine",
			line = "Somebody had to build the walking before anybody could walk here." },
		{ from = "CAM_atelier_B", look = "LOOK_atelier_B", duration = 3.8, fov = 48, ease = "Quad",
			line = "Ten joints, four curves, one person holding another person's hand." },
	} },
	sound = { shots = {
		{ from = "CAM_sound_A", look = "LOOK_sound_A", duration = 4.6, fov = 56, ease = "Sine",
			line = "A garden for the memories that are not pictures." },
		{ from = "CAM_sound_B", look = "LOOK_sound_B", duration = 3.8, fov = 50, ease = "Quad",
			line = "Eight boxes are waiting for eight songs. The fountain is already playing something." },
	} },
	monthsary = { shots = {
		{ from = "CAM_monthsary_A", look = "LOOK_monthsary_A", duration = 4.8, fov = 56, ease = "Sine",
			line = "Twelve pavilions, one for each month that got counted." },
		{ from = "CAM_monthsary_B", look = "LOOK_monthsary_B", duration = 4.0, fov = 50, ease = "Quad",
			line = "Every plate is brass, and brass is easy to change when the real dates arrive." },
	} },
	theater = { shots = {
		{ from = "CAM_theater_A", look = "LOOK_theater_A", duration = 4.6, fov = 56, ease = "Sine",
			line = "The film has not been supplied. The room has been ready for a long time." },
		{ from = "CAM_theater_B", look = "LOOK_theater_B", duration = 3.8, fov = 48, ease = "Quad",
			line = "Eight rows. The back one is understood to be for talking." },
	} },
	festival = { shots = {
		{ from = "CAM_festival_A", look = "LOOK_festival_A", duration = 4.8, fov = 56, ease = "Sine",
			line = "A wheel, a carousel, and a thousand bulbs that only work after dark." },
		{ from = "CAM_festival_B", look = "LOOK_festival_B", duration = 4.0, fov = 50, ease = "Quad",
			line = "Write on a lantern. Let it go. That is the entire ritual." },
	} },
	distance = { shots = {
		{ from = "CAM_distance_A", look = "LOOK_distance_A", duration = 4.8, fov = 54, ease = "Sine",
			line = "Not a trip either of you took. The shape of the waiting instead." },
		{ from = "CAM_distance_B", look = "LOOK_distance_B", duration = 4.2, fov = 48, ease = "Quad",
			line = "From the bridge the city that keeps you apart is only lit windows." },
	} },
	citylights = { shots = {
		{ from = "CAM_citylights_A", look = "LOOK_citylights_A", duration = 4.8, fov = 56, ease = "Sine",
			line = "Six towers with their names in neon, and one roof above all of it." },
		{ from = "CAM_citylights_B", look = "LOOK_citylights_B", duration = 4.0, fov = 50, ease = "Quad",
			line = "The city looks best at the exact moment you stop being able to read it." },
	} },
	seasons = { shots = {
		{ from = "CAM_seasons_A", look = "LOOK_seasons_A", duration = 5.0, fov = 58, ease = "Sine",
			line = "Four seasons standing at once, each in its own corner, none of them in a hurry." },
		{ from = "CAM_seasons_B", look = "LOOK_seasons_B", duration = 4.2, fov = 50, ease = "Quad",
			line = "Walk from blossom to snow in under a minute. That is the trick of this valley." },
	} },
	observatory = { shots = {
		{ from = "CAM_observatory_A", look = "LOOK_observatory_A", duration = 5.0, fov = 54, ease = "Sine",
			line = "Three years, three shapes, one sky." },
		{ from = "CAM_observatory_B", look = "LOOK_observatory_B", duration = 4.2, fov = 48, ease = "Quad",
			line = "Forty stars in the planetarium. Seven in each constellation. The rest are yours to name." },
	} },
	infinite = { shots = {
		{ from = "CAM_infinite_A", look = "LOOK_infinite_A", duration = 4.8, fov = 56, ease = "Sine",
			line = "Three floors. Everything ordinary that somebody refused to throw away." },
		{ from = "CAM_infinite_B", look = "LOOK_infinite_B", duration = 4.0, fov = 50, ease = "Quad",
			line = "One room says NOT YET. Leave it empty for a while." },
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
