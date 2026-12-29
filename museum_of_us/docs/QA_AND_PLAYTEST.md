# QA AND PLAYTEST

An honest account of what has been proven, what has not, and the exact walk to
perform in Studio.

---

## 1. What has actually been executed

| Check | Command | Result |
| --- | --- | --- |
| Place builds | `python3 tools/build_place.py` | 15,596 instances, 39 scripts, 12.1 MB |
| Place parses, 10 services present | `python3 tools/verify_place.py` | pass |
| Every `src/` script embedded, right class, non-empty | same | pass |
| All 28 exhibits exist with photo slot, plaque, spotlight, prompt, replay marker | same | pass |
| Prompt attributes match room/index for every exhibit | same | pass (attributes decoded from the place) |
| 3 empty frames, 12 stars, 12 camera markers, finale parts, guestbook, catalogue, spawn | same | pass |
| Night lighting: 500+ tagged lamps, the nearest 72 switched on after dusk and off at dawn | code path in `SkyController.lua`; **not observed** | unverified in Studio |
| Every memory key has a media slot and no slot is orphaned | same | pass |
| Every room's ambience cue exists | same | pass |
| Every static `require()` resolves | same | pass |
| Twenty-one districts, 27 connectors, one connected map | same | pass |
| World bounds in `World.lua` identical to the built geometry | same | pass |
| 72 memory objects inside their own districts, media slot for each | same | pass |
| 23 people present with `MoNpcId`, 12 secrets inside a district | same | pass |
| 28 garden lanterns numbered, 42 district camera markers, a gate arch for all 21 districts | same | pass |
| Streaming on, museum persistent | same | pass |
| Data, chronology, films, letter, gaps, state rules, all 24 hours × 6 weathers, the second ring | `.venv/bin/python tools/test_logic.py` | **2,881 checks, 0 failed** |
| Source library intake validates, rejects decoys (6/6 self-test) | `python3 tools/asset_library.py --selftest` | pass |
| Luau syntax of every source file | `luaparser` (dev-time) | 39/39 parse |

## 2. What has not been proven

- **Nothing has run in Roblox Studio.** No Studio binary exists in this
  environment. Every visual claim in this project is a design intention with a
  number attached, not an observation.
- **The UI has never been seen.** Panel sizes, text wrapping and thumb reach are
  reasoned, not measured.
- **Spotlight strength and room darkness are guesses** with sensible defaults.
- **The films have never been played.** Their durations, framings and pacing are
  designed, not directed.
- **The finale has never fired.** The shelf-lift tween and the timing of the
  reveals are untested.

## 3. The Studio walk (do this once, in order)

Open `MuseumOfUs.rbxlx`, press Play, and work down this list. Write down anything
that is wrong; every item here maps to a tuning value, not to missing code.

**Boot**
1. Black curtain with the title, then a fade into the entrance hall.
2. The intro film plays; `SPACE` skips it cleanly and returns control.
3. The HUD shows `THE MUSEUM OF US`, room name and `0 / 28`.

**Entrance hall**
4. Read the dedication plaque. Sign the guestbook; the plate under it shows your
   name in capitals.
5. Walk into the rotunda. The room label changes; the lighting eases over about a
   second; the oculus is the brightest thing in the room.

**Rotunda**
6. The sculpture reads as two forms, not as people.
7. The catalogue stand opens the catalogue; `TAB` closes it.
8. The stone case in the centre says "sealed" and cannot be opened.

**A wing (start with Year One, west)**
9. On entry: a short film, then free movement.
10. Frames are dim at a distance, brighter within ~30 studs, and their spotlights
    follow you along the wall.
11. `E` on a frame opens the reader: plaque title matches, the plate shows the
    exhibit numeral and `AWAITING PHOTOGRAPH`, text fits without clipping,
    `→`/`←` move through the wing, `ESC` closes.
11a. The frame in the world and the reader show the *same* numeral, and the brass
    tag beside the frame carries the same catalogue number (`I·3`).
12. Read all eight. The HUD counter rises and the frame keeps a warmer light.
13. The empty frame at the end of the wing says what it is missing.

**Year Two and the stairs**
14. The stair down to the archive has no hole at the bottom step, and you cannot
    fall through it.
15. The archive is genuinely dark with one lamp; all four frames are reachable.

**Stars**
16. Find one star: it is a small glowing object with a prompt, it vanishes when
    taken, a toast appears, and the catalogue's star tab ticks over.

**Catalogue and replay**
17. Every tab lists the right exhibits, with read/unread states.
18. `GO` teleports you in front of the right frame and closes the panel.

**Finale**
19. After all 28: the lid moves, the letter rises, the light comes up, and the
    finale film plays.
20. The line appears and holds long enough to read; then the prompt on the letter
    becomes active.
21. The letter reveals paragraph by paragraph. `ESC` does nothing until the end.
    Closing returns the HUD.
22. Reopening the letter works.

**Mobile**
23. Studio → Test → Device → a phone. Prompts are tappable, panels fit, the
    catalogue scrolls, the letter's CONTINUE button is reachable with a thumb.

**Saving**
24. With API access on: read two exhibits, stop, play again — the counter keeps
    its value. With it off: the corner says the visit will not be saved.

## 4. Known tuning risks, ranked

1. **Camera framing.** Marker positions were chosen from geometry, never seen.
   Expect to nudge `CAM_*`/`LOOK_*` parts. Nothing else depends on them.
2. **Room darkness.** If the wings feel unreadable rather than moody, raise
   `DIM` in `SpotlightController.lua` (currently 0.35) or the room brightness in
   `Rooms.lua`.
3. **Reader layout on small screens.** The panel is scale-based; check the body
   scrolls and the buttons do not overlap the footer.
4. **Stair transition.** One-stud steps; check the Humanoid does not catch on the
   lip. If it does, lower the first step or widen it.
5. **Finale timing.** The lid tween and the `revealed` message are 3.4 s apart. If
   the film runs long, the line may arrive late; it is a single `task.delay`.

## 5. Definition of done

The museum is finished when all of these are true, and not before:

- every one of the 28 frames has either a real photograph or an honest pending
  plate (it currently has pending plates);
- the letter is your own words;
- the studio walk above has been performed once end to end;
- the place is published privately, with the privacy setting checked twice.

Until then, the README says so, the checklist says so, and so does the building.
