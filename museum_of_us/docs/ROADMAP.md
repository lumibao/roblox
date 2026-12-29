# ROADMAP

The brief is large enough that pretending it is finished would be dishonest. This
is the work as a sequence, with the honest state of each phase.

Status key: **done** = built and structurally proven; **partial** = a real
framework exists, content or polish missing; **blocked** = needs material only you
have; **open** = buildable next, no material needed.

---

## Phase 0 — audit and foundation *(done)*

- inspect the existing museum + nine districts, write `docs/AUDIT.md`
- make the verifier data-driven so it can grow with the map
- fix what the audit found: night lighting had no consumer, district graph was
  hardcoded, district corner overlaps, missing gates

## Phase 1 — twenty-one districts *(done, this pass)*

Twelve new districts, each with a landmark, an interior where a building exists,
a gate, a two-shot arrival film, three or four memory objects, a person, a sound
bed, and dressed edges:

| New district | Interior | Landmark |
| --- | --- | --- |
| beginning | two-seat shelter | message wall, twelve date steles |
| conversations | reading hall, 12 terminals | twelve blank highlight plates |
| atelier | lab | rig on a turntable, keyframe timeline, easing ramps |
| sound | acoustic shell | eight music boxes, sound fountain, chimes |
| monthsary | — | twelve pavilions with brass month plates |
| theater | house + private room + lobby | screen, eight rows, marquee |
| festival | photo booth | ferris wheel, carousel, six stalls, stage |
| distance | waiting lounge | two platforms, a train, footbridge, lit skyline |
| citylights | six towers, rooftop café | neon signs, cars, ad boards |
| seasons | winter cabin | four quadrants: spring, summer, autumn, winter |
| observatory | planetarium | dome, forty stars, three constellations, telescopes |
| infinite | three floors | shelves, stair, the room marked NOT YET |

Also in this phase: 37 new memory slots with `needs` lines, 12 new people, 6 new
hidden places, a fifth quest, 37 media slots, 16 sound cues, 7 story props.

## Phase 2 — the transport layer *(open)*

Walking is not enough for a map this size. Next, in this order:

1. **Bicycle** — a `Tool` at three racks; mounts the rig to a seat pose, raises
   `WalkSpeed` to 26, dismounts on jump. No physics vehicle, no fling bugs.
2. **Tram** — a scripted rail runner on the boulevard and the city line, stops at
   four named halts, seats three, client-side smoothing.
3. **Bus** — the residential loop, slower, with the shelter animations already in
   the world.
4. **Train** — the `distance` platform gets its departure: a one-way ride along
   the existing rails to a terminus, which is a cinematic, not a teleport.
5. **Boat** — the pier at `firstdate` and the garden lake.

Each vehicle needs: seat detection, an exit that cannot strand you inside
geometry, a speed cap, and a `MoVehicle` attribute so the camera and the audio can
follow it.

## Phase 3 — activities and collectibles *(partial)*

Already there: memory objects, hidden places, quests, the journal, the museum's
twelve stars.

Open:

- **six collectible families** with different discovery mechanics: photograph
  fragments (found by standing where a photograph was taken), constellation
  pieces (observatory), garden seeds (planted, grow over a session), sound
  memories (sound garden), anniversary tokens (festival games), keepsakes (the
  museum's existing brass stars).
- **photo mode** — freeze the camera, hide the UI, save to the player's album
  panel. No data leaves the client.
- **garden restoration** — spend seeds to add beds, which persist in the profile.
- **lighthouse / beacon activation** — a night-only event at the observatory.

Every one of these needs a reward that is a *place changing*, not a counter.

## Phase 4 — character animation *(partial, partially blocked)*

Done: procedural walk, idle, run, sit, hold hands, hug, look-at, blend easing, a
companion with six joints, camera choreography.

Open, in order:

1. **Third-person→first-person look-at**: the neck already tracks; add a shoulder
   check so she does not twist through a wall.
2. **Give flowers / give letter / take a photograph**: three more procedurally
   posed beats, each with a prop that swaps into the hand.
3. **Dance**: two poses, four bars, synced by a shared clock — no animation asset
   needed, it is a pose loop.
4. **Facial expression**: blocked on decal uploads. The slot design is in
   `docs/ANIMATION.md`.
5. **Hand-keyframed clips**: blocked on you animating and uploading them. The
   replacement path is documented; nothing else in the project needs to change.

## Phase 5 — cinematics *(partial)*

Done: 21 district films, the museum's intro/wing/finale films, the garden finale,
skip controls, camera float.

Open: an opening title sequence, quiet scenes between districts (the brief asks
specifically for ordinary moments), and the ending montage — which needs the video
clips.

## Phase 6 — audio *(partial)*

Done: 45 cues wired to 21 districts, 6 interiors, weather and events; crossfade
controller; empty ids stay silent by design.

Open: footsteps by surface, interaction sounds per prop family, and a music cue per
major district — all of it needs uploaded audio, which only the experience owner
can do.

## Phase 7 — UI / UX *(partial)*

Done: HUD, reader, catalogue, journal, guestbook, discovery card, dialogue, letter.

Open: a real main menu, an interactive world map (the generated
`docs/world_map.png` is the design reference), a photo album panel, a settings and
accessibility panel, and touch controls for the companion.

## Phase 8 — interiors for the first nine districts *(open)*

`school` classrooms, `city` mall and cinema interiors, `residential` house
interiors, `rainypark` pavilion. The second-ring districts already have interiors;
the first nine were built before that rule existed.

## Phase 9 — performance pass *(blocked on a real client)*

Every performance number in `docs/OPTIMIZATION.md` is reasoned. This phase is the
one that has to happen on a device: microprofiler captures, a mobile session, a
streaming observation, then the fixes in the documented order.

---

## What cannot be delivered from here

| Item | Why |
| --- | --- |
| a `1 GB` source library | the project is 13 MB. `assets/library/` and `tools/asset_library.py` are the intake for it: they measure, validate and map real material, and refuse padding. A gigabyte arrives when a few hundred photographs, a handful of videos and the voice notes do — see `docs/ASSET_LIBRARY.md` for the arithmetic |
| uploaded animation / audio / image ids | asset uploads belong to the experience owner's account |
| a tested build | no Roblox Studio in this environment |
| "recreated from your references" | no references have been supplied yet |
| `.rbxl` binary | Studio's *Save to File* is the only honest way to produce one |
