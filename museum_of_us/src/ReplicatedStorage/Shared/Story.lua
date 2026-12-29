--[[
	Story.lua
	Everything the museum says.

	READ THIS BEFORE YOU EDIT
	-------------------------
	I do not know your relationship, so these exhibits refuse to invent one: no
	place names you did not give me, no quotes, no promises, no "remember when we
	..." that might be wrong. Each exhibit is written as a *kind* of moment and
	carries a `needs` field that says exactly what to replace it with.

	Replace the bodies with your real ones — the ones only the two of you know.
	That is the whole point of the empty frames: this building would rather be
	honest than pretty.

	Layout: 8 exhibits per wing (year1, year2, year3) + 4 in the archive = 28.
	Every exhibit must match a frame in the place named Frame_<room>_<index>.
]]

local Story = {}

Story.TotalExhibits = 28

Story.Wings = {
	year1 = {
		Label = "YEAR ONE",
		Years = "2024 — 2025",
		Opening = "Everything was new. We were learning the shape of each other's days.",
	},
	year2 = {
		Label = "YEAR TWO",
		Years = "2025 — 2026",
		Opening = "This is the year we got better at the hard parts. Not perfect. Better.",
	},
	year3 = {
		Label = "YEAR THREE",
		Years = "2026 — 2027",
		Opening = "The year nothing had to be proven anymore. We just kept showing up.",
	},
	archive = {
		Label = "THE LOWER ARCHIVE",
		Years = "the rooms that needed patience",
		Opening = "Not every exhibit is a photograph. These are the months that asked more of us.",
	},
}

Story.Memories = {
	------------------------------------------------------------------ YEAR ONE
	{
		key = "y1_01", room = "year1", index = 1,
		title = "The First Twenty-Fifth",
		date = "February 25, 2024",
		body = "This is where the counting starts. Not because something enormous happened that day, but because we decided it did. A date is only a date until two people agree to keep it, and then it becomes a place you can return to every single year. This exhibit is that place, lit and waiting.",
		needs = "Confirm the date you both count from, and add the earliest photograph of the two of you if one exists.",
	},
	{
		key = "y1_02", room = "year1", index = 2,
		title = "The First Ordinary Day",
		date = "2024 · the days right after",
		body = "The day after a beginning is always strange. Nothing has changed and everything has. You wake up, you send a message, you wait, you get a reply, and something in your chest behaves differently than it did last week. The first ordinary day is the real test of a beginning.",
		needs = "Replace with the actual first ordinary day you remember — a message thread, a photo of nothing in particular.",
	},
	{
		key = "y1_03", room = "year1", index = 3,
		title = "Learning the Sound of You",
		date = "2024 · early",
		body = "There is a period in every relationship where you are still translating. You learn which silences mean tired and which mean thinking. You learn how a joke lands, how a bad day sounds before it is explained. Nobody teaches this. You just pay attention, and one day you notice you have stopped guessing.",
		needs = "Add the thing you actually learned first about her — the specific tell, not a general one.",
	},
	{
		key = "y1_04", room = "year1", index = 4,
		title = "The Walk Without a Destination",
		date = "2024 · some evening",
		body = "Some of the best hours had no plan in them. You leave because you are not finished talking, and the walking is only there to keep the talking going. Nobody remembers the route. What survives is the feeling of not wanting the conversation to end, and slowing down so it does not.",
		needs = "Name the real place you walked, or replace with the actual no-plan evening you both remember.",
	},
	{
		key = "y1_05", room = "year1", index = 5,
		title = "The Message I Rewrote",
		date = "2024",
		body = "You type it, delete it, type it differently. Too much and it is a confession. Too little and it is nothing. Somewhere in the middle is the version you actually send, and then you put the phone face down and pretend you are not waiting. Everyone has done this. It still feels like the first time.",
		needs = "Paste the real message (screenshot), with the date it was sent.",
	},
	{
		key = "y1_06", room = "year1", index = 6,
		title = "Your Name in My Phone",
		date = "2024",
		body = "There was a before, when your name was just your name. Then it became a name that lights up a screen, and a screen that changes the temperature of a room. I do not remember which day it changed. I only know that looking at it stopped being neutral, and never went back to being neutral again.",
		needs = "Optional: the contact name, if it is a small joke you do not mind showing.",
	},
	{
		key = "y1_07", room = "year1", index = 7,
		title = "The Wet Season",
		date = "2024 · the rainy weeks",
		body = "Rain changes the tempo of everything here. Plans get cancelled, traffic gets worse, and people get soaked on the way to places they did not want to go. It is also when you find out who checks whether you got home. That question, asked at the right hour, is worth more than most grand gestures.",
		needs = "Replace with the real rain memory — including the soaked day if that is this one.",
	},
	{
		key = "y1_08", room = "year1", index = 8,
		title = "One Year, Measured Small",
		date = "February 2025",
		body = "A year does not feel like a year from the inside. It feels like a hundred small logistics and a few loud feelings. Then you look back at the date and realise the small things were the year. Nothing dramatic. Just a long, unbroken habit of choosing the same person on ordinary afternoons.",
		needs = "Add the photo from the first anniversary, if there is one.",
	},

	------------------------------------------------------------------ YEAR TWO
	{
		key = "y2_01", room = "year2", index = 1,
		title = "The Second Twenty-Fifth",
		date = "February 25, 2025",
		body = "The second one is different from the first. The first is a promise. The second is evidence. You have now been through a full year of weather together — the good months, the boring weeks, the arguments that resolved and the ones that took longer. The date stops being a hope and starts being a fact.",
		needs = "Add the second-anniversary photo and anything you did that day.",
	},
	{
		key = "y2_02", room = "year2", index = 2,
		title = "Learning to Disagree Gently",
		date = "2025",
		body = "Early on, a disagreement feels like a verdict. Later, if you are lucky and you both work at it, it becomes a conversation with an exit. You learn to say the thing before it becomes a mood, to ask instead of assume, and to come back after leaving the room. It is not romantic. It is the most romantic thing there is.",
		needs = "Replace with the real argument and how it actually resolved, in your own words.",
	},
	{
		key = "y2_03", room = "year2", index = 3,
		title = "The Month I Was Too Busy",
		date = "2025",
		body = "Being busy is real. So is the way it quietly eats the small things: the check-in, the voice note, the interest in a day that was not yours. I am not going to dress this one up. There were weeks when I was present in body only, and you noticed, and you were kind about it, which made it worse.",
		needs = "Name the actual month and what was taking the time.",
	},
	{
		key = "y2_04", room = "year2", index = 4,
		title = "When You Were Tired",
		date = "2025",
		body = "Tiredness is not a small thing that gets cancelled by affection. Some days there is nothing left to give and the honest version of love is not a speech, it is a glass of water, a ride home, and the decision not to take it personally. This exhibit is for that decision, made quietly, more than once.",
		needs = "Replace with the real tired season, from her side as well as yours.",
	},
	{
		key = "y2_05", room = "year2", index = 5,
		title = "The Things We Stopped Explaining",
		date = "2025",
		body = "There is a point where you stop explaining the obvious parts of yourself and simply expect to be understood. It saves enormous energy. It is also dangerous, because the unspoken can calcify. The work of a second year is deciding which things deserve to be said out loud again, on purpose, even when it feels redundant.",
		needs = "Replace with the specific unspoken thing you had to say out loud.",
	},
	{
		key = "y2_06", room = "year2", index = 6,
		title = "The Song on Repeat",
		date = "2025",
		body = "Every pair accumulates a playlist without deciding to. One song gets attached to one week, and now you cannot hear it without knowing exactly how that week felt. I am leaving this exhibit silent on purpose. When you tell me which songs they are, I will put them here in a way you can play.",
		needs = "AUDIO: which songs became ours? They must be licensed files you own or Roblox audio ids.",
	},
	{
		key = "y2_07", room = "year2", index = 7,
		title = "Two Versions of One Day",
		date = "2025",
		body = "You can both be telling the truth about the same afternoon and have completely different accounts of it. One of you remembers the argument. One of you remembers the apology. This is not dishonesty, it is attention. What matters is whether the two versions can sit next to each other without either one having to disappear.",
		needs = "Replace with two of your accounts of the same day, side by side, if you are brave.",
	},
	{
		key = "y2_08", room = "year2", index = 8,
		title = "The Second Year, Honestly",
		date = "2026 · before the twenty-fifth",
		body = "If the first year was discovering, the second was consolidating: fewer surprises, more trust, and a growing suspicion that this was not going to be a short story. I would rather have the ordinary reliability of the second year than the fireworks of the first. The fireworks are easy. The Tuesdays are not.",
		needs = "Add the photograph that best represents year two, not the prettiest one.",
	},

	---------------------------------------------------------------- YEAR THREE
	{
		key = "y3_01", room = "year3", index = 1,
		title = "The Third Twenty-Fifth",
		date = "February 25, 2026",
		body = "By the third one, the date has its own gravity. It does not need to be rescued by dinner or a gift. It just arrives, and both of us know what it is, and there is a small ceremonial quiet around it. Three is enough to be a habit. Not enough to be a guarantee. That is exactly what makes it worth marking.",
		needs = "Add the third-anniversary photo and where you actually were that day.",
	},
	{
		key = "y3_02", room = "year3", index = 2,
		title = "The Year of Small Repairs",
		date = "2026",
		body = "Nothing about the third year was cinematic. It was maintenance: fixing the thing before it broke, saying sorry sooner, noticing when the other person got quiet. A building like this is held up by small repairs nobody photographs. So is everything that lasts longer than it was expected to.",
		needs = "Replace with the real repair — the specific thing you fixed between you.",
	},
	{
		key = "y3_03", room = "year3", index = 3,
		title = "The Habit of Checking In",
		date = "2026",
		body = "Not the scheduled check-in. The other one. The half-sentence in the middle of a busy day that says I am thinking about you and also I am alive. It takes four seconds. Over three years it is probably the single most repeated act of love between us, and almost none of it is saved anywhere.",
		needs = "Optional: a screenshot of a check-in message that made a bad day survivable.",
	},
	{
		key = "y3_04", room = "year3", index = 4,
		title = "The Future Tense",
		date = "2026",
		body = "At some point the sentences changed shape. Less 'if' and more 'when'. Less describing what we want and more describing what we are arranging. I am not going to put words in either of our mouths about what exactly gets promised and when. I only know that the grammar of us got longer.",
		needs = "Only fill this in with plans you are both actually making. Leave it vague if they are not.",
	},
	{
		key = "y3_05", room = "year3", index = 5,
		title = "The Photograph I Keep",
		date = "2026",
		body = "There is one picture I open more than the others. It is not the best one technically. It is not even a special day, as far as the metadata is concerned. It is simply the version of you I was not expecting to get, and getting it made the whole rest of the day easier to carry.",
		needs = "Which photograph is it? This slot should hold that exact one.",
	},
	{
		key = "y3_06", room = "year3", index = 6,
		title = "What Three Years Sounds Like",
		date = "2026 · late",
		body = "It sounds like shorthand. Sentences that begin halfway because the start is understood. It sounds like one person humming and the other finishing it. It sounds less like romance and more like a workshop: two people building a language on purpose, missing each other, and getting better at the words.",
		needs = "Optional: a voice note or video where your shorthand is audible.",
	},
	{
		key = "y3_07", room = "year3", index = 7,
		title = "An Ordinary Day",
		date = "2026 · an ordinary day",
		body = "No event. No occasion. A day you would not think to photograph, which is why I built a room for it. These are the ones that actually make up a relationship, and they are also the first ones to fall out of memory. This exhibit is an attempt to stop one of them from falling out.",
		needs = "Replace with a genuinely ordinary day. The duller, the better.",
	},
	{
		key = "y3_08", room = "year3", index = 8,
		title = "Still Choosing",
		date = "February 2027",
		body = "Three years is not proof that nothing will ever go wrong. It is proof that the wrong things did not end it. Every morning of a long relationship is a small re-choice, made out of habit or affection or stubbornness. The door at the end of this room goes back to the centre. You know what is waiting there.",
		needs = "Add the most recent photograph of the two of you.",
	},

	------------------------------------------------------------------- ARCHIVE
	{
		key = "ar_01", room = "archive", index = 1,
		title = "The Week I Answered Late",
		date = "2025 · a hard week",
		body = "I am not going to pretend this is a memory with a nice ending. There was a week when my replies came late enough that their lateness said something I did not intend. Being unavailable is sometimes legitimate and sometimes a choice. You did not get an explanation until later. That is on the record now.",
		needs = "What actually happened that week? If it is on both sides, write both.",
	},
	{
		key = "ar_02", room = "archive", index = 2,
		title = "The Misunderstanding",
		date = "2025",
		body = "It started small and borrowed weight from things that had nothing to do with it. Both of us walked in with a version of events and both of us left with a different one. The repair took longer than the argument. What I keep from it is not the fight, it is how unremarkable the repair looked from outside.",
		needs = "Name the misunderstanding and what unravelled it.",
	},
	{
		key = "ar_03", room = "archive", index = 3,
		title = "Distance That Was Only a Schedule",
		date = "2026",
		body = "Most distance in a long relationship is not emotional. It is a timetable: shifts, commutes, family, the thirty minutes when neither of you has any capacity left. It feels enormous from inside and looks like nothing from outside. Naming it correctly is half the work of living through it.",
		needs = "Replace with the real logistics — the months when schedule, not feeling, was the problem.",
	},
	{
		key = "ar_04", room = "archive", index = 4,
		title = "What We Learned to Say Instead",
		date = "2027",
		body = "The last wall of the archive is not about what went wrong. It is about the replacement sentences: 'I am not upset with you, I am exhausted.' 'Can we do this tomorrow, properly?' 'I need ten minutes and then I am yours.' These are the phrases that ended more arguments than anything dramatic ever did.",
		needs = "Add the real phrase. The one you both actually use.",
	},
}

-- The three frames that stay empty on purpose. They are not failures: they are
-- the honest acknowledgement that some exhibits are waiting for their artefact.
Story.EmptyFrames = {
	{
		room = "year1", index = 1,
		title = "Awaiting a photograph",
		body = "This frame is empty because I do not have the picture that belongs in it. It is not a placeholder for atmosphere. It is a real slot, held open, waiting for the photograph of us from this year that I have not been given yet.",
		needs = "One photograph from year one.",
	},
	{
		room = "year2", index = 1,
		title = "Awaiting a photograph",
		body = "The second year has a frame but no image. When you send me the one that belongs here — the one that actually looks like that year — the plate under this frame will stop saying this sentence.",
		needs = "One photograph from year two.",
	},
	{
		room = "year3", index = 1,
		title = "Awaiting a photograph",
		body = "Empty on purpose, and the last one. Three years deserves better than an invention, so this frame waits rather than guesses. Send the picture. I will light it the same evening.",
		needs = "One photograph from year three.",
	},
}

-- Wing arrival films. One per room, played once per session per wing.
Story.Cinematics = {
	intro = {
		shots = {
			{ from = "CAM_Intro_A", look = "LOOK_Intro_A", duration = 6.0, fov = 54, ease = "Sine",
				line = "You came. Good. The doors were never locked." },
			{ from = "CAM_Intro_B", look = "LOOK_Intro_B", duration = 5.2, fov = 48, ease = "Quad",
				line = "This building is not a gift. It is a confession, arranged by year." },
		},
	},
	year1 = {
		shots = {
			{ from = "CAM_Year1_A", look = "LOOK_Year1_A", duration = 4.6, fov = 56, ease = "Sine",
				line = "Year one. Everything was new, including the way I was careful with my words." },
			{ from = "CAM_Year1_B", look = "LOOK_Year1_B", duration = 3.6, fov = 50, ease = "Quad",
				line = "Walk it slowly. Some of these frames are still waiting for their photographs." },
		},
	},
	year2 = {
		shots = {
			{ from = "CAM_Year2_A", look = "LOOK_Year2_A", duration = 4.6, fov = 56, ease = "Sine",
				line = "Year two. This is the wing where we learned how to disagree." },
			{ from = "CAM_Year2_B", look = "LOOK_Year2_B", duration = 3.6, fov = 50, ease = "Quad",
				line = "Nothing here is dressed up. That was the rule." },
		},
	},
	year3 = {
		shots = {
			{ from = "CAM_Year3_A", look = "LOOK_Year3_A", duration = 4.6, fov = 56, ease = "Sine",
				line = "Year three. Less proving. More staying." },
			{ from = "CAM_Year3_B", look = "LOOK_Year3_B", duration = 3.6, fov = 50, ease = "Quad",
				line = "The last wall in this wing leads back to the centre." },
		},
	},
	archive = {
		shots = {
			{ from = "CAM_Archive_A", look = "LOOK_Archive_A", duration = 5.2, fov = 52, ease = "Sine",
				line = "You found the stairs. I wondered if you would." },
			{ from = "CAM_Archive_B", look = "LOOK_Archive_B", duration = 4.2, fov = 46, ease = "Quad",
				line = "This room is not here to make you sad. It is here so nothing gets edited out." },
		},
	},
	finale = {
		shots = {
			{ from = "CAM_Finale_A", look = "LOOK_Finale_A", duration = 6.4, fov = 50, ease = "Sine",
				line = "You finished it. Every wing. Even the room underneath." },
			{ from = "CAM_Finale_B", look = "LOOK_Finale_B", duration = 5.6, fov = 42, ease = "Quad",
				line = "There is one thing in this building I did not put on a wall." },
		},
	},
}

Story.Finale = {
	RequiresExhibits = 28,
	Line = "After everything, after every chapter, every misunderstanding, every laugh, and every memory — I would still choose you.",
	Subtitle = "February 25, 2027",
	PromptClosed = "The case is closed. Finish the wings first.",
	PromptOpen = "Read the letter",
	Stages = { "approach", "lid", "letter", "light", "line" },
}

function Story.Exhibit(room, index)
	for _, memory in ipairs(Story.Memories) do
		if memory.room == room and memory.index == index then
			return memory
		end
	end
	return nil
end

function Story.EmptyFrame(room, index)
	for _, frame in ipairs(Story.EmptyFrames) do
		if frame.room == room and frame.index == index then
			return frame
		end
	end
	return nil
end

function Story.ByKey(key)
	for _, memory in ipairs(Story.Memories) do
		if memory.key == key then
			return memory
		end
	end
	return nil
end

function Story.InRoom(room)
	local list = {}
	for _, memory in ipairs(Story.Memories) do
		if memory.room == room then
			table.insert(list, memory)
		end
	end
	table.sort(list, function(a, b)
		return a.index < b.index
	end)
	return list
end

function Story.CountByRoom()
	local counts = {}
	for _, memory in ipairs(Story.Memories) do
		counts[memory.room] = (counts[memory.room] or 0) + 1
	end
	return counts
end

return Story
