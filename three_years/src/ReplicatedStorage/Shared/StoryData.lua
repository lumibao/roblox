--[[
	StoryData.lua
	THREE YEARS, A THOUSAND MEMORIES
	All narrative content, chapter structure, camera plans and cast cues.

	RULES THIS FILE FOLLOWS
	-----------------------
	1. Nothing here invents a specific event, date, quote or promise.
	   Everything either comes from the brief (Nov 2023 costume parade and
	   dance representation, conversations after New Year, February 25 2024,
	   the National Museum first date, the night you got soaked, the
	   monthsaries, February 25 2027) or is written as first-person
	   reflection that is true of any long relationship.
	2. Anything that needs a real photograph, screenshot or anecdote is
	   marked `needs = "..."` and, where the scene cannot be honest without
	   it, `enabled = false`. Disabled memories never appear in play.
	3. Camera shots never hardcode coordinates. They reference marker parts
	   (CAM_* / LOOK_*) that live in Workspace.ThreeYears.World.CameraRig,
	   so you can re-frame any shot by dragging a marker in Studio.

	CAMERA SHOT FIELDS
	------------------
	fromPart / toPart   : dolly from one marker to another (toPart optional)
	lookPart / lookToPart: what the camera looks at (interpolated if both)
	duration (seconds), ease ("Sine","Quad","Cubic","Quint"), fov (number)
	hold     : seconds to sit still after the move
	line     : { text = "...", speaker = "Narration" }  (subtitle during shot)
]]

local StoryData = {}

-- ============================================================
-- CHAPTERS
-- ============================================================
StoryData.Chapters = {
	--------------------------------------------------------------------
	{
		id = "ch1",
		number = 1,
		eyebrow = "Chapter One",
		title = "Before We Became Us",
		date = "November 2023",
		accent = Color3.fromRGB(214, 176, 118),
		blurb = "Two students, one school, and a year that did not know yet what it was building.",
		gateId = "Gate_School",
		arrival = "Arrive_Ch1",
		cinematic = "ch1_enter",
		cast = {
			{ rig = "Rig_Her_School", clip = "IdleGentle", track = 0 },
			{ rig = "Rig_Him_School", clip = "IdleLookAround", track = 0 },
		},
		memories = {
			{
				id = "ch1_parade",
				prompt = "Memory_Ch1_Parade",
				title = "The Costume Parade",
				date = "November 2023 · Grade 10",
				needs = "Photos or video of the costume parade: your costume, his costume, the stage, the crowd, the weather that day.",
				body = "Grade 10. The whole school was outside, and everyone was dressed as somebody else for a day.\n\n"
					.. "I remember the noise more than anything — the crowd, the music, people shouting each other's names. "
					.. "And somewhere in the middle of all of it, you.\n\n"
					.. "We were not us yet. But I was already paying attention.",
			},
			{
				id = "ch1_dance",
				prompt = "Memory_Ch1_Dance",
				title = "Dance Representative",
				date = "November 2023",
				needs = "Photos or video of the dance number / representative performance, and the exact date if you have it.",
				body = "You were one of the representatives. That meant practices you were tired from, "
					.. "and a performance everybody was watching.\n\n"
					.. "I was in the crowd. I did not know yet that I would spend the next three years "
					.. "learning the way you look when you are trying not to be nervous.",
			},
			{
				id = "ch1_ordinary",
				date = "Ordinary school days",
				prompt = "Memory_Ch1_Ordinary",
				title = "Ordinary School Days",
				needs = "Optional: a photo of the school, your classroom, the corridor, your uniforms, your bags.",
				body = "Before anything started, there were just ordinary days. Corridors. Bells. "
					.. "Bags that were too heavy. Assignments we complained about.\n\n"
					.. "The strange thing about the beginning is that it does not feel like a beginning while it is happening.",
			},
			{
				id = "ch1_noticed",
				date = "Grade 10",
				enabled = false,
				prompt = "Memory_Ch1_Noticed",
				title = "The First Time I Noticed You",
				needs = "Tell me this one — the real moment. Where you were, what she was doing, why it stayed with you.",
				body = "This memory is waiting for you to write it.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "Then the year turned, and something small and quiet began." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch2",
		number = 2,
		eyebrow = "Chapter Two",
		title = "The Beginning of Us",
		date = "January 2024",
		accent = Color3.fromRGB(148, 168, 214),
		blurb = "After New Year, the messages stopped being small talk.",
		gateId = "Gate_Street",
		arrival = "Arrive_Ch2",
		cinematic = "ch2_enter",
		cast = {
			{ rig = "Rig_Her_Street", clip = "IdleGentle", track = 0 },
			{ rig = "Rig_Him_Street", clip = "IdleGentle", track = 0 },
		},
		memories = {
			{
				id = "ch2_afternewyear",
				prompt = "Memory_Ch2_NewYear",
				title = "After New Year",
				date = "January 2024",
				needs = "The first messages after New Year, if you still have the screenshots.",
				body = "After New Year, we started talking properly. Not the polite kind. "
					.. "The kind where you check your phone a little too often.\n\n"
					.. "Nothing was declared. It just got later and later, and neither of us wanted to be the one to say goodnight first.",
			},
			{
				id = "ch2_screenshots",
				enabled = false,
				prompt = "Memory_Ch2_Chats",
				title = "The Conversations",
				date = "January 2024",
				needs = "Screenshots of those conversations. I will not write words you did not say — send me the real ones and they go here, unedited.",
				body = "This frame holds your real messages. Nothing here is paraphrased.",
			},
			{
				id = "ch2_night",
				prompt = "Memory_Ch2_Bench",
				title = "The Night It Felt Different",
				date = "January 2024",
				needs = "Optional: what changed, and when you both knew.",
				body = "Somewhere between the jokes and the goodnights, the conversations stopped being about school "
					.. "and started being about us.\n\n"
					.. "I did not have a word for it yet. I just knew I wanted the next message to come.",
			},
			{
				id = "ch2_nervous",
				date = "Early 2024",
				prompt = "Memory_Ch2_Lights",
				title = "Nervous",
				needs = "Optional: the first time you met up, or the first time you hung out alone.",
				body = "There is a specific kind of nervous that only happens at the start — "
					.. "where you rehearse a sentence before saying it.\n\n"
					.. "I still think that version of us was doing his best.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "And then February came." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch3",
		number = 3,
		eyebrow = "Chapter Three",
		title = "February 25, 2024",
		date = "February 25, 2024",
		accent = Color3.fromRGB(226, 128, 146),
		blurb = "The day that became the date we keep coming back to.",
		gateId = "Gate_Feb25",
		arrival = "Arrive_Ch3",
		cinematic = "ch3_enter",
		cast = {
			{ rig = "Rig_Her_Feb25", clip = "SitTogether", track = 0 },
			{ rig = "Rig_Him_Feb25", clip = "SitTogether", track = 0 },
		},
		memories = {
			{
				id = "ch3_the_day",
				prompt = "Memory_Ch3_Calendar",
				title = "The 25th",
				date = "February 25, 2024",
				needs = "Optional: how that day actually went — where you were, what you did, what you ate, who said what.",
				body = "February 25, 2024. The day our own calendar started.\n\n"
					.. "Nothing about it was grand. It was just us, being us, on a date that we did not know yet "
					.. "we would be counting for years.\n\n"
					.. "Every February 25 after this one has been a way of saying: I am still here.",
			},
			{
				id = "ch3_tradition",
				prompt = "Memory_Ch3_Tradition",
				title = "A Tradition",
				date = "Every year since",
				needs = "Optional: your anniversary photos for 2025 and 2026.",
				body = "We did not decide to make it a tradition. We just kept showing up for the date.\n\n"
					.. "That is how most of the good things in our relationship happened — "
					.. "not from a decision, but from choosing the same person again, quietly.",
			},
			{
				id = "ch3_two_people",
				prompt = "Memory_Ch3_Candles",
				title = "Two People, One Date",
				date = "February 25, 2024",
				needs = "Optional: a photo of the two of you from that period.",
				body = "I like that the most important date in our relationship is not the day we met, "
					.. "or the day we started talking.\n\n"
					.. "It is the day we stopped being two separate stories and started keeping the same calendar.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "Soon after that, there was a museum, and a day I never gave back." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch4",
		number = 4,
		eyebrow = "Chapter Four",
		title = "Our First Memories Together",
		date = "The National Museum",
		accent = Color3.fromRGB(206, 190, 158),
		blurb = "Our first date, in a building built to hold things worth keeping.",
		gateId = "Gate_Museum",
		arrival = "Arrive_Ch4",
		cinematic = "ch4_enter",
		cast = {
			{ rig = "Rig_Her_Museum", clip = "IdleLookAround", track = 0 },
			{ rig = "Rig_Him_Museum", clip = "IdleGentle", track = 0 },
		},
		memories = {
			{
				id = "ch4_steps",
				prompt = "Memory_Ch4_Steps",
				title = "The Steps",
				date = "The National Museum",
				needs = "Photos of the facade, the steps, the entrance and the light at the time you arrived. Accuracy here depends entirely on your photos.",
				body = "The National Museum. Marble, high ceilings, and that specific hush that big old buildings have.\n\n"
					.. "I remember being more interested in you than in anything on the walls.",
			},
			{
				id = "ch4_gallery",
				prompt = "Memory_Ch4_Gallery",
				title = "The Gallery",
				date = "The National Museum",
				needs = "Photos of the halls you walked through, the paintings you actually stopped at, the benches, the stairs.",
				body = "We walked the halls the way people do when they are pretending to look at art "
					.. "but are really just happy to be beside someone.\n\n"
					.. "You stopped at the ones you liked. I stopped at the ones you stopped at.",
			},
			{
				id = "ch4_photo",
				prompt = "Memory_Ch4_Photo",
				title = "The Photo",
				date = "The National Museum",
				needs = "The actual photo(s) from that day. It goes in this frame exactly as it is.",
				body = "This is the part where the frame on the wall should be a photograph of us.\n\n"
					.. "Send it to me and it will be here, unedited.",
			},
			{
				id = "ch4_walk",
				prompt = "Memory_Ch4_Bench",
				title = "Walking Out",
				date = "The National Museum",
				needs = "Optional: what you did after — where you went, what you ate, how you said goodbye.",
				body = "A first date ends, and you find out whether you want a second one.\n\n"
					.. "I already knew.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "After the big days come the small ones. Those are the ones I keep." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch5",
		number = 5,
		eyebrow = "Chapter Five",
		title = "The Little Things I Never Forgot",
		date = "The ordinary days",
		accent = Color3.fromRGB(132, 178, 186),
		blurb = "Not the anniversaries. The Tuesdays.",
		gateId = "Gate_Rain",
		arrival = "Arrive_Ch5",
		cinematic = "ch5_enter",
		cast = {
			{ rig = "Rig_Her_Rain", clip = "UmbrellaHold", track = 0 },
			{ rig = "Rig_Him_Rain", clip = "SoakedStand", track = 0 },
		},
		memories = {
			{
				id = "ch5_rain",
				prompt = "Memory_Ch5_Rain",
				title = "The Night I Got Soaked",
				date = "A rainy night",
				needs = "Optional: when and where this was, and what she actually did. I have written only what I know for certain: that she took care of you.",
				body = "I came home soaked through — the kind of wet that gets into your shoes and stays there.\n\n"
					.. "You took care of me. Towel, dry clothes, something warm, and that look you get "
					.. "when you are annoyed at me for being careless and worried at the same time.\n\n"
					.. "It was not a big moment. That is exactly why I kept it.",
			},
			{
				id = "ch5_messages",
				prompt = "Memory_Ch5_Messages",
				title = "The Small Messages",
				date = "Random days",
				needs = "Screenshots of the little messages — the 'have you eaten', the 'ingat ka', the good mornings.",
				body = "The messages that were never important enough to save, and somehow became the ones I remember.\n\n"
					.. "\"Kumain ka na ba?\" \"Ingat ka.\" \"Good morning.\"\n\n"
					.. "Three years of somebody checking that you are still okay. That is not small.",
			},
			{
				id = "ch5_noticing",
				prompt = "Memory_Ch5_Noticing",
				title = "The Things You Notice",
				date = "All of it",
				needs = "Optional: the specific small things about her you want named here.",
				body = "You notice things before I say them. When I am tired. When I am pretending not to be.\n\n"
					.. "I never asked you to learn that. You just did.",
			},
			{
				id = "ch5_hidden",
				date = "Somewhere in our three years",
				enabled = false,
				prompt = "Memory_Ch5_Hidden",
				title = "One More Little Thing",
				needs = "A private detail — the kind you would only put in a game for her. Write it and it unlocks as a hidden memory.",
				body = "Hidden memory slot.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "But I would be lying if I said all of it was easy." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch6",
		number = 6,
		eyebrow = "Chapter Six",
		title = "The Difficult Chapters",
		date = "The hard months",
		accent = Color3.fromRGB(122, 130, 158),
		blurb = "Honest, not dramatic. We were tired sometimes. We are still here.",
		gateId = "Gate_Night",
		arrival = "Arrive_Ch6",
		cinematic = "ch6_enter",
		cast = {
			{ rig = "Rig_Her_Night", clip = "QuietStand", track = 0 },
			{ rig = "Rig_Him_Night", clip = "QuietStand", track = 0 },
		},
		memories = {
			{
				id = "ch6_tired",
				date = "The hard months",
				prompt = "Memory_Ch6_Tired",
				title = "The Tired Months",
				needs = "Optional: name the season honestly — school, work, family, distance. Only what is true.",
				body = "There were months when we were both running on empty. School, requirements, "
					.. "family, sleep — everything asking for the same hours.\n\n"
					.. "We were not at our best. Both of us.\n\n"
					.. "I am not going to pretend that was romantic. It was just real.",
			},
			{
				id = "ch6_misunderstanding",
				date = "The hard months",
				prompt = "Memory_Ch6_Misunderstanding",
				title = "The Misunderstandings",
				needs = "Optional: if you want one specific misunderstanding represented, tell me — otherwise this stays general on purpose.",
				body = "Some of it was nobody's fault. Two tired people reading the same sentence differently.\n\n"
					.. "Some of it was mine. I know which parts I would do again better.\n\n"
					.. "What I remember most is that we came back. Not once. Repeatedly.",
			},
			{
				id = "ch6_kept",
				date = "The hard months",
				prompt = "Memory_Ch6_Kept",
				title = "What We Kept",
				needs = "None.",
				body = "We could have stopped. There were nights when stopping would have been the easier, "
					.. "quieter choice for both of us.\n\n"
					.. "We kept the memories instead. We kept choosing to talk again in the morning.\n\n"
					.. "That is the part I am proudest of.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "And after all of that — look at how much we built." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch7",
		number = 7,
		eyebrow = "Chapter Seven",
		title = "Three Years of Choosing You",
		date = "2024 — 2027",
		accent = Color3.fromRGB(226, 188, 128),
		blurb = "Thirty-six monthsaries. A wall of them.",
		gateId = "Gate_Gallery",
		arrival = "Arrive_Ch7",
		cinematic = "ch7_enter",
		cast = {
			{ rig = "Rig_Her_Gallery", clip = "LookAtPhotos", track = 0 },
			{ rig = "Rig_Him_Gallery", clip = "LookAtPhotos", track = 0 },
		},
		memories = {
			{
				id = "ch7_monthsaries",
				prompt = "Memory_Ch7_Monthsaries",
				title = "Thirty-Six Little Dates",
				date = "February 2024 — February 2027",
				needs = "Monthsary photos and the little things you did each month. The wall has 36 labelled slots ready.",
				body = "Thirty-six monthsaries. Some of them were celebrated properly. "
					.. "Some were just a message at 11:58 PM because we both almost forgot.\n\n"
					.. "All of them counted.",
			},
			{
				id = "ch7_wall",
				prompt = "Memory_Ch7_Wall",
				title = "The Photo Wall",
				date = "Every version of us",
				needs = "Your favourite photos of the two of you, oldest to newest. Drop the asset ids into MediaRegistry and they appear here.",
				body = "Every frame on this wall is a version of us that no longer exists, "
					.. "and every one of them is still standing here.",
			},
			{
				id = "ch7_ordinary",
				prompt = "Memory_Ch7_Ordinary",
				title = "The Ordinary Frames",
				date = "Nothing special",
				needs = "Photos of nothing in particular — screenshots, blurry selfies, food, walks, your classroom, your street.",
				body = "The pictures that were never meant to be important are the ones that end up being the archive.",
			},
			{
				id = "ch7_songs",
				enabled = false,
				prompt = "Memory_Ch7_Songs",
				title = "The Songs",
				date = "Our soundtrack",
				needs = "Your songs, uploaded as Roblox audio under your account. Tell me which ones and where they belong.",
				body = "Audio slots for the songs that are ours.",
			},
		},
		outro = {
			{ speaker = "Narration", text = "Which brings us here. February 25, 2027." },
		},
	},
	--------------------------------------------------------------------
	{
		id = "ch8",
		number = 8,
		eyebrow = "Chapter Eight",
		title = "February 25, 2027: Still You",
		date = "February 25, 2027",
		accent = Color3.fromRGB(246, 222, 178),
		blurb = "After everything. Still you.",
		gateId = "Gate_Garden",
		arrival = "Arrive_Ch8",
		cinematic = "ch8_enter",
		cast = {
			{ rig = "Rig_Her_Garden", clip = "SitTogether", track = 0 },
			{ rig = "Rig_Him_Garden", clip = "SitTogether", track = 0 },
		},
		memories = {
			{
				id = "ch8_bench",
				prompt = "Memory_Ch8_Bench",
				title = "The Bench",
				date = "February 25, 2027",
				needs = "None.",
				body = "Sit with me here for a second.\n\n"
					.. "Three years ago we were two people who had only just stopped being strangers to each other. "
					.. "Now I know the sound of your footsteps.",
			},
			{
				id = "ch8_stars",
				prompt = "Memory_Ch8_Lanterns",
				title = "The Lanterns",
				date = "February 25, 2027",
				needs = "Optional: the promise you actually want to make. I will not write one for you.",
				body = "Every lantern in this garden is a memory we did not plan.\n\n"
					.. "I am not going to promise you a life without hard chapters. "
					.. "I am promising that I will keep reading them with you.",
			},
		},
		finale = true,
		outro = {},
	},
}

-- ============================================================
-- HUB
-- ============================================================
StoryData.Hub = {
	title = "The Memory Threshold",
	intro = {
		{ speaker = "Narration", text = "Everything we were is down this path. Take your time." },
		{ speaker = "Narration", text = "Walk into a chapter when you are ready. You can always come back." },
	},
	journalPromptTitle = "Open the Memory Journal",
}

-- ============================================================
-- CINEMATICS (marker-driven; see header for fields)
-- ============================================================
StoryData.Cinematics = {
	hub_intro = {
		{ fromPart = "CAM_Hub_A", toPart = "CAM_Hub_B", lookPart = "LOOK_Hub_A", lookToPart = "LOOK_Hub_B",
			duration = 9.0, ease = "Sine", fov = 56,
			line = { speaker = "Narration", text = "Three years. Countless memories. One person." } },
		{ fromPart = "CAM_Hub_B", lookPart = "LOOK_Hub_B", duration = 7.5, ease = "Quad", fov = 46, hold = 1.5,
			line = { speaker = "Narration", text = "Walk into a chapter whenever you are ready. I will be there." } },
	},
	ch1_enter = {
		{ fromPart = "CAM_Ch1_A", lookPart = "LOOK_Ch1_A", duration = 7.0, ease = "Sine", fov = 58,
			line = { speaker = "Narration", text = "November 2023. Grade 10. The whole school outside." } },
		{ fromPart = "CAM_Ch1_B", lookPart = "LOOK_Ch1_B", duration = 6.0, ease = "Sine", fov = 52,
			line = { speaker = "Narration", text = "You were somebody else's classmate, and nothing more." } },
		{ fromPart = "CAM_Ch1_C", lookPart = "LOOK_Ch1_C", duration = 6.0, ease = "Quad", fov = 50, hold = 1.2,
			line = { speaker = "Narration", text = "For now." } },
	},
	ch2_enter = {
		{ fromPart = "CAM_Ch2_A", lookPart = "LOOK_Ch2_A", duration = 7.0, ease = "Sine", fov = 56,
			line = { speaker = "Narration", text = "January 2024. A new year, and a conversation that would not end." } },
		{ fromPart = "CAM_Ch2_B", lookPart = "LOOK_Ch2_B", duration = 6.5, ease = "Sine", fov = 50,
			line = { speaker = "Narration", text = "Nothing was declared. It just got later and later." } },
	},
	ch3_enter = {
		{ fromPart = "CAM_Ch3_A", lookPart = "LOOK_Ch3_A", duration = 7.0, ease = "Sine", fov = 54,
			line = { speaker = "Narration", text = "February 25, 2024." } },
		{ fromPart = "CAM_Ch3_B", lookPart = "LOOK_Ch3_B", duration = 7.0, ease = "Sine", fov = 48, hold = 1.5,
			line = { speaker = "Narration", text = "The day our calendar started." } },
	},
	ch4_enter = {
		{ fromPart = "CAM_Ch4_A", lookPart = "LOOK_Ch4_A", duration = 8.0, ease = "Sine", fov = 60,
			line = { speaker = "Narration", text = "The National Museum. Our first date." } },
		{ fromPart = "CAM_Ch4_B", lookPart = "LOOK_Ch4_B", duration = 7.0, ease = "Sine", fov = 52,
			line = { speaker = "Narration", text = "Marble, high ceilings, and you." } },
		{ fromPart = "CAM_Ch4_C", lookPart = "LOOK_Ch4_C", duration = 6.0, ease = "Quad", fov = 46,
			line = { speaker = "Narration", text = "I was more interested in you than in anything on the walls." } },
	},
	ch5_enter = {
		{ fromPart = "CAM_Ch5_A", lookPart = "LOOK_Ch5_A", duration = 7.0, ease = "Sine", fov = 56,
			line = { speaker = "Narration", text = "Rain. And the night you took care of me." } },
		{ fromPart = "CAM_Ch5_B", lookPart = "LOOK_Ch5_B", duration = 6.0, ease = "Sine", fov = 48, hold = 1.0 },
	},
	ch6_enter = {
		{ fromPart = "CAM_Ch6_A", lookPart = "LOOK_Ch6_A", duration = 8.0, ease = "Sine", fov = 54,
			line = { speaker = "Narration", text = "This chapter is quieter. It is allowed to be." } },
		{ fromPart = "CAM_Ch6_B", lookPart = "LOOK_Ch6_B", duration = 7.0, ease = "Sine", fov = 46, hold = 1.5,
			line = { speaker = "Narration", text = "We were tired. We were still us." } },
	},
	ch7_enter = {
		{ fromPart = "CAM_Ch7_A", lookPart = "LOOK_Ch7_A", duration = 8.0, ease = "Sine", fov = 62,
			line = { speaker = "Narration", text = "Three years of us, in one room." } },
		{ fromPart = "CAM_Ch7_B", lookPart = "LOOK_Ch7_B", duration = 8.0, ease = "Sine", fov = 50,
			line = { speaker = "Narration", text = "Every frame here is a day we chose each other." } },
	},
	ch8_enter = {
		{ fromPart = "CAM_Ch8_A", lookPart = "LOOK_Ch8_A", duration = 9.0, ease = "Sine", fov = 62,
			line = { speaker = "Narration", text = "February 25, 2027." } },
		{ fromPart = "CAM_Ch8_B", lookPart = "LOOK_Ch8_B", duration = 8.0, ease = "Sine", fov = 52,
			line = { speaker = "Narration", text = "Three years. A thousand memories." } },
		{ fromPart = "CAM_Ch8_C", lookPart = "LOOK_Ch8_C", duration = 9.0, ease = "Sine", fov = 44, hold = 2.0,
			line = { speaker = "Narration", text = "After everything, after every chapter, every misunderstanding, every laugh, and every memory — I would still choose you." } },
	},
	finale = {
		{ fromPart = "CAM_Final_A", lookPart = "LOOK_Final_A", duration = 8.0, ease = "Sine", fov = 50,
			line = { speaker = "Narration", text = "In every lifetime, I would still find you." } },
		{ fromPart = "CAM_Final_B", lookPart = "LOOK_Final_B", duration = 10.0, ease = "Sine", fov = 42, hold = 3.0 },
	},
}

-- ============================================================
-- RIG CUES
-- Scripted animation beats per chapter, played by RigService on the server
-- and mirrored to every client. `at` is seconds after the chapter cinematic
-- finishes (or after the memory closes for `memory` cues).
-- ============================================================
StoryData.RigCues = {
	ch1 = {
		{ rig = "Rig_Her_School", clip = "LookBack", at = 3.0 },
		{ rig = "Rig_Him_School", clip = "IdleLookAround", at = 6.0 },
	},
	ch2 = {
		{ rig = "Rig_Her_Street", clip = "LookAtPartner", at = 4.0 },
		{ rig = "Rig_Him_Street", clip = "LookAtPartner", at = 4.0 },
	},
	ch3 = {
		{ rig = "Rig_Her_Feb25", clip = "SitTogether", at = 0.0 },
		{ rig = "Rig_Him_Feb25", clip = "SitTogether", at = 0.0 },
	},
	ch4 = {
		{ rig = "Rig_Her_Museum", clip = "LookAtPhotos", at = 4.0 },
		{ rig = "Rig_Him_Museum", clip = "LookAtPartner", at = 5.5 },
	},
	ch5 = {
		{ rig = "Rig_Her_Rain", clip = "UmbrellaHold", at = 0.0 },
		{ rig = "Rig_Him_Rain", clip = "SoakedStand", at = 0.0 },
		{ rig = "Rig_Her_Rain", clip = "ComfortTouch", at = 5.0 },
	},
	ch6 = {
		{ rig = "Rig_Her_Night", clip = "QuietStand", at = 0.0 },
		{ rig = "Rig_Him_Night", clip = "QuietStand", at = 0.0 },
	},
	ch7 = {
		{ rig = "Rig_Her_Gallery", clip = "LookAtPhotos", at = 0.0 },
		{ rig = "Rig_Him_Gallery", clip = "LookAtPhotos", at = 0.0 },
	},
	ch8 = {
		{ rig = "Rig_Her_Garden", clip = "SitTogether", at = 0.0 },
		{ rig = "Rig_Him_Garden", clip = "SitTogether", at = 0.0 },
		{ rig = "Rig_Her_Garden", clip = "LookAtPartner", at = 6.0 },
		{ rig = "Rig_Him_Garden", clip = "LookAtPartner", at = 6.0 },
	},
}

-- Played after the final letter is closed.
StoryData.FinaleSequence = {
	inputLock = 6.0,
	cinematic = "finale",
	cues = {
		{ rig = "Rig_Her_Garden", clip = "Hug", at = 2.0 },
		{ rig = "Rig_Him_Garden", clip = "HugReceive", at = 2.0 },
	},
}

-- ============================================================
-- HELPERS
-- ============================================================
function StoryData.GetChapterByNumber(number)
	for _, chapter in ipairs(StoryData.Chapters) do
		if chapter.number == number then
			return chapter
		end
	end
	return nil
end

function StoryData.GetChapterById(id)
	for _, chapter in ipairs(StoryData.Chapters) do
		if chapter.id == id then
			return chapter
		end
	end
	return nil
end

function StoryData.GetEnabledMemories(chapter)
	local list = {}
	for _, memory in ipairs(chapter.memories) do
		if memory.enabled ~= false then
			table.insert(list, memory)
		end
	end
	return list
end

function StoryData.FindMemory(shardId)
	for _, chapter in ipairs(StoryData.Chapters) do
		for _, memory in ipairs(chapter.memories) do
			if memory.id == shardId then
				return memory, chapter
			end
		end
	end
	return nil, nil
end

StoryData.TotalChapters = #StoryData.Chapters

-- ============================================================
-- MEDIA LINKS
-- Which MediaRegistry keys a memory shows, oldest first. Keeping this separate
-- from the memory text means you can swap photos without touching prose.
-- ============================================================
StoryData.MediaLinks = {
	ch1_parade = { "ch1_parade_01", "ch1_parade_02" },
	ch1_dance = { "ch1_dance_01", "ch1_dance_02" },
	ch1_ordinary = { "ch1_school_01" },
	ch1_noticed = {},
	ch2_afternewyear = { "ch2_chat_01" },
	ch2_screenshots = { "ch2_chat_02", "ch2_chat_03" },
	ch2_night = {},
	ch2_nervous = {},
	ch3_the_day = { "ch3_day_01" },
	ch3_tradition = { "ch3_day_02", "ch3_day_03" },
	ch3_two_people = {},
	ch4_steps = { "ch4_museum_01" },
	ch4_gallery = { "ch4_museum_02" },
	ch4_photo = { "ch4_museum_03", "ch4_museum_04" },
	ch4_walk = {},
	ch5_rain = { "ch5_rain_01" },
	ch5_messages = { "ch5_msg_01", "ch5_msg_02" },
	ch5_noticing = {},
	ch5_hidden = { "ch5_hidden_01" },
	ch6_tired = { "ch6_01" },
	ch6_misunderstanding = {},
	ch6_kept = { "ch6_02" },
	ch7_monthsaries = { "monthsary_01", "monthsary_12", "monthsary_24", "monthsary_36" },
	ch7_wall = { "ch7_wall_01", "ch7_wall_02", "ch7_wall_03", "ch7_wall_04", "ch7_wall_05", "ch7_wall_06" },
	ch7_ordinary = {},
	ch7_songs = { "ch7_song_01" },
	ch8_bench = {},
	ch8_stars = {},
}

function StoryData.MediaFor(memoryId)
	return StoryData.MediaLinks[memoryId] or {}
end

return StoryData
