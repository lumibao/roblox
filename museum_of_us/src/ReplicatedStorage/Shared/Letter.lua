--[[
	Letter.lua
	The letter in the case at the centre of the rotunda.

	Rules I held while writing it: no invented events, no promises about the
	future that are not mine to make, no lines that would work for any couple,
	and nothing that turns the hard months into a performance. It mixes English
	and Filipino the way the two of you actually talk.

	Replace it with your own words. Keep the shape if it helps: what I noticed,
	what I got wrong, what I am doing about it, and the last line.
]]

local Letter = {}

Letter.Title = "A letter, kept at the centre"
Letter.DateLabel = "February 25, 2027"
Letter.Signature = "— Me"

Letter.Paragraphs = {
	"If you are reading this, you walked the whole building. There was no test, but you passed the closest thing I had to one. Sit down for this part. It is not an exhibit.",

	"Three years is a strange thing to hold. It is not a number I can picture. It is a thousand ordinary days that do not look like anything until somebody stacks them — and this is my attempt at stacking.",

	"I could have filled this building with the big days. Anniversaries, the trips, the photographs where both of us look good. But a museum of only the highlights would be dishonest about what we actually did.",

	"So there is a room downstairs, and empty frames in every wing, and one plate that still reads waiting for a photograph. I left them visible on purpose. I would rather you see a missing thing than a wrong one.",

	"Here is what I actually think about when I think about us: the in-between. Waiting. Walking. The ten minutes before you had to go. The way a bad day gets smaller after one message from the right person.",

	"I have not always been good at this. There were weeks when I was present in body and absent in attention, and you absorbed it more politely than I deserved. I know which weeks. So do you. I am sorry for them in a place that keeps records.",

	"There is a version of me that is easier to be with. I am still building him, slowly, mostly from instructions you gave generously even when I asked badly.",

	"Hindi ko sasabihing madali. Maraming linggo na pagod lang kaming dalawa, at maraming araw na hindi kami agad nagkaintindihan. Pero sa lahat ng ganoong araw, wala akong naramdamang kailangan kong umalis. 'Yon ang totoo.",

	"I do not know what the next years look like. I am not going to put a house, or a date, or an outcome I cannot control into writing. What I can tell you is what I am doing: staying, paying attention, and getting better at the words.",

	"I keep things. Screenshots I will never send, receipts that mean nothing to anyone else, the earlier version of events from before I understood them. This building is what happens when that habit grows a roof.",

	"If we are lucky, this will look very small one day. Three years, one dark building, one letter. I hope we are lucky enough to find it funny later — the brass stars, the spotlights, how serious I was being.",

	"But I am serious. Not about the chandeliers. About the record. There were three years of us and nobody was keeping them anywhere. Now there is an inventory. It is not finished and it will never be finished, because we are not.",

	"Happy anniversary. The door of this museum says February 25, 2027, and I wrote all of this months early, because I am bad at waiting and this is what I did instead of pacing.",

	"After everything, after every chapter, every misunderstanding, every laugh, and every memory — I would still choose you.",
}

function Letter.WordCount()
	local words = 0
	for _, paragraph in ipairs(Letter.Paragraphs) do
		for _ in string.gmatch(paragraph, "%S+") do
			words = words + 1
		end
	end
	return words
end

return Letter
