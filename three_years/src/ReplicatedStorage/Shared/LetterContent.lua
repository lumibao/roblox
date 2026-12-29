--[[
	LetterContent.lua
	THE FINAL LETTER.

	This is written in your voice, but it is deliberately built only from
	things that are certainly true: three years, February 25, the museum,
	the night you were soaked, the monthsaries, the hard months, and the
	fact that you keep choosing her. It does not invent dates, quotes or
	promises.

	Lines wrapped in double square brackets are YOURS to fill in. They read
	fine if you leave them alone, but they become yours the moment you
	replace them. Nothing breaks either way.
]]

local LetterContent = {}

LetterContent.Title = "For You"
LetterContent.Overline = "February 25, 2027"
LetterContent.Opening = "Mahal,"

LetterContent.Paragraphs = {
	"Three years is not just a number. I know that now.",
	"Three years is the sound of your voice when you are excited about something small. "
		.. "It is the messages that were never important enough to save. It is the nights "
		.. "we stayed up too late, and the mornings we paid for it. It is every ordinary "
		.. "day that did not feel like it was becoming a memory while it happened.",

	"When this all started, I did not know what I was looking at. Grade 10, a costume "
		.. "parade, a school full of noise — and you, somewhere in the middle of it, "
		.. "already mattering more than I had words for.",
	"Then January came, and the conversations stopped being small talk. Nothing was "
		.. "declared. It just got later and later, and neither of us wanted to say "
		.. "goodnight first.",
	"February 25, 2024. That was the day our calendar started. Every February 25 after "
		.. "that has been the same sentence said in a different way: I am still here, "
		.. "and I still choose you.",

	"Then the museum. Our first date. I remember walking those halls and being "
		.. "distracted the entire time, because everything worth looking at was walking "
		.. "next to me.",
	"And I remember the night I came home soaked. You took care of me — annoyed at me "
		.. "for being careless and worried about me at the same time. That is such a "
		.. "specific kind of love. I never forgot it.",

	"I am not going to give you a letter that pretends we were perfect. There were "
		.. "months when we were both tired. There were misunderstandings. There were "
		.. "nights I handled badly, and nights you were carrying more than I noticed.",
	"[[Write the one thing you would apologize for, if you wanted to. Or delete this line.]]",
	"But we always came back. Not once — repeatedly. We kept the memories instead of "
		.. "the argument. That is the part of us I am proudest of.",

	"Thirty-six monthsaries later, I still have not gotten tired of you. That is the "
		.. "honest version of the romantic sentence everyone else would write here. "
		.. "You are the person I want to tell things to first.",

	"So here is what I can actually promise. Not a life without hard chapters. Not "
		.. "perfection. Just this: I will keep paying attention. I will keep apologizing "
		.. "when I am wrong. I will keep choosing you on the days it is easy, and "
		.. "especially on the days it is not.",
	"Three years. A thousand memories. And after every single one of them —",
	"still you.",
}

LetterContent.Signoff = "Always yours,"
LetterContent.Signature = "[[your name]]"

LetterContent.Postscript = "P.S. If you ever forget any of this, come back here. I built it so you could."
LetterContent.ClosingMessage = "In every lifetime, I would still find you."

-- Shown as a soft subtitle while the letter screen opens.
LetterContent.Intro = {
	{ speaker = "Narration", text = "There is one more thing I wanted to give you." },
	{ speaker = "Narration", text = "Read it slowly. There is no timer here." },
}

return LetterContent
