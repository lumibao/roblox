# QA AND TESTING

Honest account of what was checked, how, and what is still unknown.

---

## 0. Layout map (do this first)

Open `docs/world_plan.png` (or run `python3 tools/render_plan.py` after a
rebuild) next to Studio. Each panel is one region drawn to scale from the
actual place file, with rigs (`o`) and markers/prompts (`x`) labelled. If a
prop or a camera marker is somewhere silly, it shows here in seconds — and
`tools/render_plan.py --region Chapter4_Museum` gives one region large.

## 1. What was executed

| Check | Command | Result |
| --- | --- | --- |
| Place builds | `python3 tools/build_place.py` | 2,710 instances, 2.03 MB |
| Place is valid XML with all 10 services | `python3 tools/verify_place.py` | pass |
| Every `src/` script embedded, none empty | same | pass (28 source files → 29 instances) |
| Every marker, prompt host, rig and arrival referenced by StoryData exists | same | pass |
| Every prompt has valid `TYKind`/`TYTarget`/`TYChapter`, targets a real memory | same | pass (43 prompts) |
| Every `require()` resolves to an embedded ModuleScript | same | pass (1 dynamic require reported as a warning by design) |
| Every media id in `MediaLinks` exists in the registry | same | pass (65 slots) |
| All 36 monthsary frames exist by name | same | pass |
| Every animation clip named anywhere exists in `Poses.lua` | same | pass |
| Data + animation maths in a real Lua VM | `.venv/bin/python tools/test_shared_logic.py` | **5,069 assertions, 0 failures** |
| Luau syntax of every source file | `luaparser` (dev-time) | 29/29 files parse |

The Lua VM tests are the interesting ones. They load the actual shipped modules
with stubbed `Color3` / `Enum` / `Vector3` / `CFrame`, then assert:

- 8 chapters, correct numbering, unique ids, every cinematic/arrival/gate/cast
  present, every enabled memory has a prompt, a date and real body copy
- 4 placeholder memories are properly disabled and explain what they need
- every cinematic shot has a from-marker, a duration, a known ease and a look
  target (23 shots)
- every rig cue names a rig that is actually cast in that chapter, and a clip
  that exists
- every pose clip: ascending keys, starts at 0, length matches the last key, only
  canonical R15 joints, sane magnitudes, samples cleanly at 13 points with no
  NaN, and loops seamlessly (first key == last key, and periodic a cycle later)
- blend maths and easing endpoints
- media coverage, monthsary caption maths (March 2024 → February 2027)
- the letter contains the required beats and avoids absolute promises
- every chapter has a complete lighting palette with a valid ambience key

## 2. What was NOT executed

**There is no Roblox Studio in this environment, so the game has never been
played.** Concretely, these are unverified:

- Visual composition: whether each camera shot frames what it should (markers
  are placed by geometry maths, not by eye).
- Whether props intersect, float, or block a path.
- Prompt reach: `MaxActivationDistance` is 11–16 studs; some may need tuning.
- How the procedural poses read on screen (angles are correct in the maths; taste
  is not testable).
- UI on a real phone: sizes are touch-safe (44px targets, `UISizeConstraint`
  caps) but have not been eyeballed on a 375pt-wide screen.
- DataStore behaviour on a published place (session fallback is what runs in
  Studio without API access).
- Performance under real streaming/rendering. The world is 1,888 parts with
  streaming disabled on purpose (the whole thing is smaller than one Roblox
  region); the expensive parts are 136 point lights and 104 SurfaceGuis.

## 3. Studio test plan (please run this in order)

1. **Boot.** Play. Title card, then the hub cinematic, then the intro lines.
   No red errors in Output except the 1 expected audio/media note.
2. **Hub.** Walk a full circle. All eight gates have signs and prompts. Approach
   `Gate_Garden` (locked) → should say Chapter 1 comes first.
3. **Chapter 1.** Enter. Camera should sweep the courtyard, then the two
   characters. Cut scene skips with the button or Space. After it, walk: press
   each of the three memory prompts, read, close. Check the parade photos frame.
4. **Journal.** Open it. Chapter 1 shows three read memories. Press Revisit → back
   in Chapter 1. Press ↩ (return) → hub.
5. **Chapter 3.** Open the calendar from the wall prompt. Tap day 25 and day 7.
   Only the 25th should say anything.
6. **Chapters 4–7 in order.** Confirm each chapter unlocks the next and that a
   locked gate explains itself.
7. **Chapter 8.** Sit prompt, lantern prompt, then the letter podium. Letter
   should reveal paragraph by paragraph, never auto-close, and only then offer
   *Put the letter down*.
8. **Finale.** Camera, dawn light, hug, closing card, *keep walking*. Make sure
   movement is returned and the garden is still explorable.
9. **Mobile.** Studio → Test → Device → iPhone/Android. Buttons ≥44px, prompts
   usable with one thumb, letter scrollable, no overlapping UI.
10. **Persistence.** Publish privately, enable API access, reload, confirm
    progress returns. Then un-enable and confirm the HUD shows
    "session only — progress will not save".

## 4. Known rough edges (documented, not hidden)

- **Dynamic require warning.** `ClientMain` does
  `require(playerModule)` on Roblox's `PlayerModule` returned by a `pcall`. The
  verifier cannot resolve that statically and says so. It is intentional and
  guarded.
- **`Motor6D` transform replication.** The server writes transforms each frame
  for nearby rigs; on a very laggy connection you may see slight stepping. If it
  bothers you, move `RigService.Update` to a client controller and render locally
  (the pose data is already shared).
- **Sitting height.** `SitTogether` lowers the body 1.05 studs. If a specific
  bench looks wrong, adjust `Root.py` in that clip or lower the bench.
- **Museum/school accuracy** is a content gap, not a bug. See
  `MEMORY_TIMELINE_AND_GAPS.md`.
