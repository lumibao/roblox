# STORYBOARD — scene by scene

Every number below is generated from the same data the game runs on
(`Shared/StoryData.lua`), so the storyboard cannot drift from the build.

Structure per chapter: **Place → Who is in it and what they are doing → Camera →
Words → Light & sound → Memories → Transition.**

Camera shots reference markers that exist in the world
(`Workspace.ThreeYears.World.<Region>.CAM_*` / `LOOK_*`). Drag a marker in Studio
and the shot re-frames itself.

---

## Prologue — The Memory Threshold (`Workspace.ThreeYears.World.Hub`)

- **Place.** A circular marble plaza, 150 studs across, ringed by eight gate
  arches, an inlaid rosace, blossom trees, petal ring, six runs of fairy lights
  and a reading table holding the memory journal. Title arch overhead:
  *THREE YEARS, A THOUSAND MEMORIES*; subtitle beneath it: *In Every Lifetime,
  I Would Still Find You.*
- **Camera (`hub_intro`, first join only).**
  1. 9.0s, fov 56 → dolly `CAM_Hub_A` → `CAM_Hub_B`, look `LOOK_Hub_A` →
     `LOOK_Hub_B`. *"Three years. Countless memories. One person."*
  2. 7.5s, fov 46, hold 1.5s. *"Walk into a chapter whenever you are ready. I
     will be there."*
- **Light.** `Palettes.Hub`: 18:12, warm dusk haze, gentle bloom.
- **Sound.** `Amb_Hub` + `Music_Hub` (empty slots until uploaded).
- **Interaction.** Eight gate prompts (`Gate_School` … `Gate_Garden`), journal
  table (`Journal_Table`). Gates unlock in order; a locked gate explains which
  chapter comes first instead of refusing silently.

---

## Chapter 1 — Before We Became Us · November 2023

- **Place.** A school courtyard at 15:24: a three-storey facade with a corridor
  of columns, west and east classroom wings under a covered walkway, a wooden
  parade stage with a *COSTUME PARADE / GRADE 10* backdrop, bunting, a costume
  rack, a flagpole, notice boards, benches, trees.
- **Cast.** `Rig_Her_School` (long hair, school bag, idle sway) and
  `Rig_Him_School` (short hair, school bag, looking around) standing apart in
  front of the stage — two classmates who are not yet anything.
- **Camera (`ch1_enter`).**
  1. 7.0s fov 58 wide from the courtyard gate: *"November 2023. Grade 10. The
     whole school outside."*
  2. 6.0s fov 52 from the side path, closer on the two of them: *"You were
     somebody else's classmate, and nothing more."*
  3. 6.0s fov 50 low angle up at the stage banner, hold 1.2s: *"For now."*
- **Animation beats.** Her `LookBack` at 3.0s; him `IdleLookAround` at 6.0s.
- **Light.** 15:24, warm haze, low contrast, bloom 0.32 — nostalgic, not
  romantic yet.
- **Memories.** `ch1_parade` (stage), `ch1_dance` (notice board),
  `ch1_ordinary` (courtyard bench). `ch1_noticed` is deliberately **disabled**:
  the first time you noticed her is yours to tell, not mine to invent.
- **Photos.** `ch1_parade_01/02` hang on the photo board beside the stage.
- **Transition out.** Narration: *"Then the year turned, and something small and
  quiet began."*

---

## Chapter 2 — The Beginning of Us · January 2024

- **Place.** A street at 18:42. Shophouses with warm windows and awnings, a
  late-open storefront, a bus shelter, a bench under two strings of fairy
  lights, planters, a phone left glowing on the bench.
- **Cast.** `Rig_Her_Street` and `Rig_Him_Street` standing near the bench,
  turned slightly toward each other.
- **Camera (`ch2_enter`).**
  1. 7.0s fov 56 wide down the street: *"January 2024. A new year, and a
     conversation that would not end."*
  2. 6.5s fov 50 tighter to the bench: *"Nothing was declared. It just got
     later and later."*
- **Animation beats.** Both `LookAtPartner` at 4.0s — the first time either of
  them turns.
- **Light.** Indigo dusk, bloom up, mild depth of field: the world narrowed to a
  conversation.
- **Memories.** `ch2_afternewyear`, `ch2_night`, `ch2_nervous`.
  `ch2_screenshots` stays disabled until you send the real screenshots — the
  game will not paraphrase you.
- **Transition out.** *"And then February came."*

---

## Chapter 3 — February 25, 2024

- **Place.** A rooftop terrace at 19:06. Wooden deck, railing, city skyline with
  lit windows, four catenaries of fairy lights, a round marble table with three
  candles and a cake, a gift box, a bench at the edge facing the city, and a
  large wall calendar showing **FEBRUARY 2024 / 25**.
- **Cast.** Both seated on the edge bench (`SitTogether`), facing the skyline.
- **Camera (`ch3_enter`).**
  1. 7.0s fov 54 from behind the table out to the skyline: *"February 25,
     2024."*
  2. 7.0s fov 48 lowering to the seated pair, hold 1.5s: *"The day our calendar
     started."*
- **Light.** Warm dusk with candlelight pools; bloom 0.7; focus pulled to 42
  studs so the skyline softens.
- **Interaction.** The calendar wall opens `CalendarUI`: a real February 2024
  grid (29 days, February 1 was a Thursday) where only the 25th carries a
  memory; underneath, the tradition strip runs 2024 → 2025 → 2026 → 2027.
- **Memories.** `ch3_the_day`, `ch3_tradition`, `ch3_two_people`.
- **Transition out.** *"Soon after that, there was a museum, and a day I never
  gave back."*

---

## Chapter 4 — Our First Memories Together · The National Museum

- **Place.** A neoclassical museum: 96-stud-wide stair, eight-column portico,
  pediment reading *THE NATIONAL MUSEUM*, 44-stud entrance with glass, and a
  marble hall with a skylight, four pairs of interior columns, six framed
  paintings and two benches.
- **Cast.** Her by the paintings (`IdleLookAround`), him a step behind
  (`IdleGentle`).
- **Camera (`ch4_enter`).**
  1. 8.0s fov 60 from the forecourt up the facade: *"The National Museum. Our
     first date."*
  2. 7.0s fov 52 inside, down the hall: *"Marble, high ceilings, and you."*
  3. 6.0s fov 46 close on the pair: *"I was more interested in you than in
     anything on the walls."*
- **Light.** 13:36, neutral daylight, minimal bloom, wide focus — clean and
  documentary, so your photos look right on the walls.
- **Memories.** `ch4_steps`, `ch4_gallery`, `ch4_photo`, `ch4_walk`.
- **Photos.** `ch4_museum_01` and `ch4_museum_03` hang inside; the day's
  photographs belong here.
- **Accuracy note.** This is the museum *type*, not a measured replica. Real
  references are needed (see gaps) before it can claim to be your museum.

---

## Chapter 5 — The Little Things I Never Forgot

- **Place.** A porch in the rain at 20:24: a house facade with warm windows, an
  awning, a porch lamp, a chair with a towel, a side table with a steaming mug,
  an umbrella leaning in a stand, puddles reflecting the lamp, rain particles
  and ground mist.
- **Cast.** Her under her umbrella (`UmbrellaHold`); him soaked through and
  slumped (`SoakedStand`), then at 5.0s she reaches for him (`ComfortTouch`).
- **Camera (`ch5_enter`).**
  1. 7.0s fov 56 from the street: *"Rain. And the night you took care of me."*
  2. 6.0s fov 48 closer, hold 1.0s, no narration — let the rain do it.
- **Light.** 20:24, cold blue rain against warm window light; saturation -0.04.
- **Memories.** `ch5_rain` (mug), `ch5_messages` (chair), `ch5_noticing`
  (porch). `ch5_hidden` is disabled: one more little thing, for you to write.
- **Photos.** `ch5_rain_01`, `ch5_msg_01`, `ch5_msg_02` on the facade.
- **Transition out.** *"But I would be lying if I said all of it was easy."*

---

## Chapter 6 — The Difficult Chapters

- **Place.** A bus stop at 22:36. Wet asphalt, one lamp post, a shelter with a
  cold light, a bench, seven distant towers, four pines, and a letter left
  folded on the bench.
- **Cast.** Both standing apart — 32 studs between them, facing away from each
  other (`QuietStand`).
- **Camera (`ch6_enter`).**
  1. 8.0s fov 54 from across the road: *"This chapter is quieter. It is allowed
     to be."*
  2. 7.0s fov 46 tight on the empty space between them, hold 1.5s: *"We were
     tired. We were still us."*
- **Light.** 22:36, lowest brightness in the game (1.1), desaturated, fog
  dense. No stingers, no sad piano stab — restraint is the point.
- **Memories.** `ch6_tired`, `ch6_misunderstanding`, `ch6_kept`.
  None of them assign blame; the copy says explicitly what is mine to own.
- **Transition out.** *"And after all of that — look at how much we built."*

---

## Chapter 7 — Three Years of Choosing You

- **Place.** A warm gallery: wooden floor, carpet runner, five chandeliers, a
  **36-frame monthsary wall** (12 × 3, March 2024 → February 2027), a six-frame
  photo wall, a marble plinth with the journal, and a bench.
- **Cast.** Both standing at the monthsary wall, heads lifted
  (`LookAtPhotos`).
- **Camera (`ch7_enter`).**
  1. 8.0s fov 62 from the doors: *"Three years of us, in one room."*
  2. 8.0s fov 50 panning the wall: *"Every frame here is a day we chose each
     other."*
- **Light.** 19:36, warm tungsten pools, bloom 0.62 — the cosiest room in the
  game.
- **Memories.** `ch7_monthsaries`, `ch7_wall`, `ch7_ordinary`.
  `ch7_songs` waits for audio uploads.
- **Photos.** 36 monthsary slots + 6 wall slots, all captioned by date.

---

## Chapter 8 — February 25, 2027: Still You

- **Place.** A night garden at 00:24: grass, a pebble path, a pond with lilies
  and a soft glow, nine blossom trees, a big tree over a stone bench, seven
  lanterns, fireflies, falling petals, a dome of 190 stars, and a marble podium
  holding the letter.
- **Cast.** Both seated on the bench facing the pond (`SitTogether`), turning to
  each other at 6.0s (`LookAtPartner`).
- **Camera (`ch8_enter`).**
  1. 9.0s fov 62 descending from above the garden: *"February 25, 2027."*
  2. 8.0s fov 52 through the trees to the bench: *"Three years. A thousand
     memories."*
  3. 9.0s fov 44 close, hold 2.0s — the central message: *"After everything,
     after every chapter, every misunderstanding, every laugh, and every
     memory — I would still choose you."*
- **Light.** Midnight, moon-blue, bloom 0.8, lanterns as the only warm light.
- **Memories.** `ch8_bench`, `ch8_stars`.
- **The letter.** The podium opens `LetterUI`. Music switches to `Music_Letter`,
  paragraphs fade in one at a time, the close button only appears after the
  letter finishes writing itself, and nothing closes it for her.

## Finale — after the letter

1. Player puts the letter down → client tells the server.
2. `LightingController.SetFinale()`: clock jumps to 05:24, dawn palette, bloom
   breathing up over 7 seconds, `Amb_Finale`.
3. Camera (`StoryData.Cinematics.finale`): 8.0s fov 50 *"In every lifetime, I
   would still find you."* → 10.0s fov 42, hold 3.0s.
4. Both characters turn into the hug (`Hug` / `HugReceive`).
5. Fade to the closing card: *In every lifetime, I would still find you.* —
   dismissible with **keep walking**. The garden stays open afterwards; nothing
   forces an end.
