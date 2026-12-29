# MEMORY TIMELINE — what is confirmed, what is assumed, what I still need

This project has one rule that outranks every other rule in the brief:

> If a memory cannot be reproduced accurately because the reference is missing,
> say what is missing instead of inventing it.

So this document separates the three kinds of content in the build.

- **Confirmed** — you told me, or it is unavoidable from the brief.
- **Craft** — authored text/environs that are true of *any* long relationship,
  and are not presented as a specific event.
- **Awaiting you** — disabled in the game until you supply the real material.

---

## 1. The timeline as it currently exists

| Date | Chapter | What the game says | Status |
| --- | --- | --- | --- |
| Nov 2023 | 1 | Grade 10 costume parade; you were a dance representative; ordinary school days before anything started | **Confirmed** (dates/roles from you). Specific visuals **awaiting photos**. |
| Jan 2024 | 2 | After New Year the conversations stopped being small talk; nothing declared, just later and later | **Confirmed** (brief). Chat content **awaiting screenshots**. |
| Feb 25 2024 | 3 | The day the calendar started; the date the tradition is built on | **Confirmed**. Events of the day **awaiting details**. |
| 2024 | 4 | First date at the National Museum; walking the halls; first-date nervousness | **Confirmed** (place + occasion). Architecture/photos **awaiting references**. |
| Various | 5 | The night you got soaked and she took care of you; the small everyday messages; the things she notices | **Confirmed** (soaked night from brief). Details **awaiting you**. |
| Various | 6 | Tired months, misunderstandings, coming back | **Craft** — deliberately general, explicitly non-blaming. Name a specific season if you want one. |
| 2024–2027 | 7 | 36 monthsaries; a photo wall; ordinary frames | **Structure confirmed**. Every photo **awaiting upload**. |
| Feb 25 2027 | 8 | Still you; garden, lanterns, letter | **Craft** (the setting) + **your letter** |

Nothing in the build claims a promise you did not make, a quote you did not say,
or an event you did not describe.

---

## 2. What is in the game but must not be read as a claim

- **Chapter 4's museum interior.** It is a neoclassical museum of the right
  *kind*: marbles, colonnade, skylight hall, framed paintings. It is **not** a
  measured reconstruction of the National Museum's actual galleries. Until you
  send photos of the halls you walked, treat it as a stand-in.
- **Chapter 1's school.** Courtyard, wings, covered walkway and stage are generic
  school architecture arranged for camera coverage, not your school.
- **All environmental copy** in Chapters 1, 2 and 5 is first-person reflection
  written around the facts you gave me. If any line rings false, it is one line
  to edit (`StoryData.lua`).
- **The letter** is written to sound like you, using only confirmed facts plus
  three lines marked `[[ ... ]]` for you to replace or delete.

---

## 3. Awaiting you — in priority order

Send these and the build gets materially more *yours*. Item numbers match the
`needs` fields in `StoryData.lua`, which also surface on the memory card itself.

### Priority A — the ones the game is visibly missing

1. **The letter, in your words.** Even if you keep my draft, replace the
   `[[...]]` lines and the signature.
2. **Photos for the four frames everyone sees first**:
   `ch1_parade_01`, `ch4_museum_03`, `ch7_wall_01`, `ch8_01`.
3. **Her name and yours** → `Shared/Config.lua` (`Names.Her` / `Names.Him`).
   Without them the UI says "You" and "Me", which works but is not personal.

### Priority B — accuracy passes

4. **The National Museum.** Photos of: the facade and steps you arrived at, the
   halls you actually walked, any painting or room you stopped in, the benches,
   the light at that hour. With those I can re-proportion Chapter 4 properly.
5. **The school.** Photos of the courtyard, the stage, your uniforms, the
   corridor. Same treatment for Chapter 1.
6. **November 2023 specifics.** What the costumes were, who else was there, the
   weather, whether it was indoors.

### Priority C — the chapters that are currently honest placeholders (disabled)

7. **`ch1_noticed` — "The First Time I Noticed You."** Where you were, what she
   was doing, why it stuck. When you write it, flip `enabled = false` to `true`
   and the prompt appears in the world (a marker part `Memory_Ch1_Noticed` also
   needs to exist — ask me and I will place it, or drop a Part with that exact
   name near the stage and add a ProximityPrompt).
8. **`ch2_screenshots` — the real conversations.** Send the screenshots; I will
   place them as gallery frames and write *nothing* into them.
9. **`ch5_hidden` — one more little thing.** A private detail: something she
   does, a habit, a small ritual. This becomes a hidden memory.
10. **`ch7_songs` — your songs.** Which tracks, and where each belongs. They
    must be uploaded as Roblox audio under the experience owner's account.

### Priority D — nice to have

11. The monthsary list: for any month you remember specifically (what you did,
    where you ate, what went wrong), I can add a line to that frame's card.
12. What actually happened on February 25, 2024 — the place, the plan, the food,
    the first thing either of you said. Right now Chapter 3 is written around
    the *date*, not the day.

---

## 4. Deliberate design decisions you should know about

- **Disabled, not empty.** A memory with `enabled = false` produces no prompt, no
  frame and no menu row. It cannot disappoint her by opening onto nothing.
- **Gates are gentle.** A locked gate tells her which chapter comes first. It
  never just refuses.
- **No busywork.** There is no collecting, no timer, no fail state, no reward for
  speed. The only "progression" is reading.
- **Chapter 6 does not punish her.** It states plainly that the hard months were
  real, takes ownership of the parts that are yours, and ends on what you kept.
- **The letter never closes itself.** The close button appears only after the
  whole letter has been written on screen, and it stays as long as she wants.
- **The ending keeps breathing.** After the hug and the closing line there is a
  *keep walking* button, and the garden stays open.

---

## 5. Things I will not do without you asking

- Invent a specific date, gift, trip, argument or quote.
- Write words into a screenshot slot.
- Turn Chapter 6 into a guilt narrative or a "look how much I suffered" chapter.
- Make the ending a proposal or a promise you have not made. (The brief says
  *choosing each other*, not marriage — the letter says exactly that.)
