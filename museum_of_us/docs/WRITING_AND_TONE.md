# WRITING AND TONE

The museum's text is the part that can actually hurt someone if it is wrong, so
the rules are written down here rather than buried in the code.

---

## The five rules the text obeys

1. **No invented specifics.** No place names, no quotes, no dates, no "remember
   when" that I cannot know. Every exhibit is written as a *kind* of moment and
   says what should replace it.
2. **No clichés.** "My everything", "you complete me", "forever and always" and
   their cousins are banned, and `tools/tests/logic_tests.lua` actually fails the
   build if they appear in the letter.
3. **No promises the author cannot keep.** The letter says what he is doing, not
   what the future will be.
4. **The hard months stay in.** The lower archive exists so that nothing has to be
   edited out of three years. It is written plainly, without drama and without
   turning difficulty into a performance.
5. **Missing is stated, not faked.** Empty frames, pending photographs, and the
   "not saving" warning are all deliberate honesty.

## Where each piece of text lives

| Text | File | Rule |
| --- | --- | --- |
| Exhibit titles, dates, bodies, notes | `Shared/Story.lua` | keep bodies 45–110 words |
| Empty-frame explanations | `Shared/Story.lua` (`EmptyFrames`) | say what is missing, plainly |
| Wing headers | `Shared/Story.lua` (`Wings`) | one sentence, no poetry |
| Film subtitles | `Shared/Story.lua` (`Cinematics`) | one line per shot |
| The closing line | `Shared/Story.lua` (`Finale.Line`) | the one thing that must not change |
| The letter | `Shared/Letter.lua` | 12–16 paragraphs, ends on the closing line |
| Star names and hints | `Shared/Keepsakes.lua` | hints, not answers |
| Room names and subtitles | `Shared/Rooms.lua` | orientation, not mood-setting |
| Plaques and door labels | `tools/building.py` | structural labels only |

## Replacing an exhibit well

The template body is doing two jobs: it holds the slot, and it tells you what
belongs there. When you replace it:

1. **Start with one concrete thing.** An object, a place, a sentence someone
   actually said. Concreteness is what makes it yours.
2. **Keep it to one moment.** If it needs "and then", it is two exhibits.
3. **Do not explain the feeling.** Show the moment; the reader supplies the
   feeling.
4. **Leave the date honest.** "Sometime in 2024" is better than a date you are not
   sure of.
5. **Put the photograph in `Media.lua`** for the same key, or leave it pending on
   purpose.

## The letter

The letter is the only long piece of writing in the building, and the only place
where the two of you are addressed directly. The template holds a shape that
works: what I noticed, what I got wrong, what I am doing about it, and the last
line. Replace the paragraphs, keep the shape if it helps.

Two things to protect:

- It ends with the closing line. The finale shows the same line on screen, so the
  letter and the building finish together.
- The second-to-last paragraph is the apology. Do not soften it into a compliment.

## Filipino and English

The building mixes them the way the two of you talk. The letter has one paragraph
in Filipino, which is where the plainest true thing is said. If you rewrite it,
keep at least one sentence in the language you argue and apologise in — that is
where the honesty lives.
