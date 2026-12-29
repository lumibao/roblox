# CUSTOMIZATION GUIDE

The fastest path from "this build" to "ours".

---

## 1. Ten-minute personalisation

| Step | File | What to change |
| --- | --- | --- |
| 1 | `Shared/Config.lua` | `Names.Her`, `Names.Him`, `LetterSignature` |
| 2 | `Shared/LetterContent.lua` | the two `[[ ... ]]` lines and `Signature` |
| 3 | `Shared/MediaRegistry.lua` | the four Priority-A photo ids |
| 4 | `Shared/AudioRegistry.lua` | at least `Music_Hub`, `Music_Ch8`, `Music_Letter` |

Rebuild with `python3 tools/build_place.py`, open the place, done.

---

## 2. Writing style and voice

- Every narrative line lives in `StoryData.lua` (chapters/memories) or
  `LetterContent.lua` (the letter). Nothing is hardcoded in a script.
- `{her}` and `{him}` are replaced at runtime from `Config.Names`; `{unknown}`
  tokens are left visible on purpose so mistakes are not silent.
- To add a memory: copy an existing block in the chapter, give it a unique `id`,
  a `prompt` host name, a `title`, a `date` and a `body`. Then place a Part with
  that `prompt` name in that chapter's region (`tools/chapters.py`) plus a
  ProximityPrompt with `TYKind = "Memory"`, `TYTarget = <id>`, `TYChapter = <n>`.
  `tools/verify_place.py` will tell you if you forgot a piece.

---

## 3. Camera work without code

Every shot is a list of marker names. To re-frame a scene:

1. In Studio, expand `Workspace.ThreeYears.World.<Region>`.
2. Move `CAM_*` (camera position) or `LOOK_*` (what it looks at).
3. Play. The cinematic uses the new framing — no rebuild needed while the place
   is open; rebuild later to persist it in the file.

`StoryData.Cinematics` also supports `toPart` (dolly) and `lookToPart`
(look-target interpolation) if you want movement instead of a static frame.

---

## 4. Mood and colour

`Shared/Palettes.lua` holds one table per chapter: clock time, brightness,
ambient colours, atmosphere density/haze, bloom, depth of field, colour grade and
which ambience to loop. Nudge, don't redesign — the palettes are tuned so the
eight chapters read as eight times of day, not eight different games.

The finale palette (`Palettes.Finale`) is what the garden becomes after the
letter: dawn, bloom breathing up. That single moment is the emotional peak; keep
it restrained.

---

## 5. Geometry

`tools/chapters.py` builds all nine regions with helpers from
`tools/world_common.py` (`arch`, `bench`, `lamp_post`, `blossom_tree`,
`string_lights`, `star_dome`, `build_character`, …). You can also just edit parts
in Studio and skip the rebuild — but the next rebuild overwrites the region. If
you plan to hand-edit a lot, keep a copy of the place.

Region centres are 700 studs apart along +X (`CHAPTER_X`). If you move a region,
move its markers and arrivals with it, then re-run the verifier.

---

## 6. Progression and saves

- `DataService` saves `{unlocked, visited, memories, letter}` under
  `Config.SaveKey`. Change that key to reset everyone's progress.
- Reset a single player in-game: `/ty reset`.
- Unlock everything for testing: `/ty unlockall`.
- Gate rules live in `ProgressionService.EnterChapter` / `CompleteChapter`. If you
  want everything open from the start, unlock all chapters on `PlayerAdded`.

---

## 7. Publishing checklist

1. Rebuild, verify, and playtest in Studio (see `QA_AND_TESTING.md`).
2. Upload all media and audio; re-run `generate_manifest` and
   `generate_checklist`; confirm 65/65 and 28/28.
3. Replace the letter placeholders.
4. Publish as **private**, enable API services, test persistence.
5. Publish to friends/family only when you are happy. Consider `Private` with a
   join link so nobody wanders in early.
6. Keep a copy of the `.rbxlx` in the repository — it is the whole gift in one file.
