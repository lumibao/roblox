# THREE YEARS, A THOUSAND MEMORIES

**A Cinematic Roblox Anniversary Experience — February 25, 2027**
*"In Every Lifetime, I Would Still Find You."*

This folder is the complete, self-contained project: Luau source, the generated
Roblox Studio place, the world generator, verification tools and the docs.

- **Place file:** [`ThreeYears_A_Thousand_Memories.rbxlx`](ThreeYears_A_Thousand_Memories.rbxlx) — open it in Roblox Studio, press Play.
- **Asset manifest:** [`assets/ASSET_MANIFEST.json`](assets/ASSET_MANIFEST.json) — every media/audio/animation slot and whether it is filled.
- **Source package:** [`ThreeYears_Source_Package.zip`](ThreeYears_Source_Package.zip) — the place, all of `src/`, the generators, tests and docs in one file.
- **Layout map:** [`docs/world_plan.png`](docs/world_plan.png) — every region from above, with rigs and markers labelled.
- **What is still missing:** [`docs/MEMORY_TIMELINE_AND_GAPS.md`](docs/MEMORY_TIMELINE_AND_GAPS.md).

---

## 1. Open it

1. Roblox Studio → **File → Open from File** → `ThreeYears_A_Thousand_Memories.rbxlx`.
2. Press **Play** (F5). You spawn at *The Memory Threshold*.
3. Walk into any gate, or open the **Journal** (top right) to travel.

Studio notes:

- To keep progress between sessions: **Game Settings → Security → Enable Studio
  Access to API Services**. Without it the game runs and saves nothing, and the
  HUD says so instead of pretending.
- Developer chat commands (owner only): `/ty help`, `/ty unlockall`,
  `/ty reset`, `/ty media`, `/ty hub`, `/ty rigs`, `/ty clip <rig> <clip>`.

## 2. Rebuild from source

Everything in the place is generated from `src/` and `tools/`, so you can edit
either in Studio or here and rebuild.

```bash
cd three_years
python3 tools/build_place.py        # writes ThreeYears_A_Thousand_Memories.rbxlx
python3 tools/verify_place.py       # static QA: markers, prompts, requires, assets
```

Optional, for the source-level tests and the asset manifest (needs two pip
packages):

```bash
python3 -m venv .venv && .venv/bin/pip install lupa luaparser matplotlib
.venv/bin/python tools/test_shared_logic.py     # 5,000+ assertions in a real Lua VM
.venv/bin/python tools/generate_manifest.py     # refreshes assets/ASSET_MANIFEST.json
.venv/bin/python tools/render_plan.py           # refreshes docs/world_plan.png (matplotlib)
```

A `default.project.json` is included if you prefer Rojo instead.

## 3. What the experience actually does

| System | Where | Notes |
| --- | --- | --- |
| 8 chapters + hub | `src/ReplicatedStorage/Shared/StoryData.lua` | Chronological, gate-locked, revisitable |
| 24 playable memories, 4 honest placeholders | same | Placeholders stay disabled until you supply the real memory |
| Cinematic camera (23 shots) | `StoryData.Cinematics` + `Controllers/CinematicDirector.lua` | Marker-driven (`CAM_*`/`LOOK_*`), skippable, mobile-safe |
| Custom character animation (20 clips) | `Shared/Poses.lua` + `Shared/PoseEngine.lua` + `ServerScriptService/Services/RigService.lua` | Real skeletal animation on R15 rigs, no uploads needed |
| Memory journal | `Controllers/JournalUI.lua` | Read state, revisits, progress, session-only warning |
| Memory reader (text + photo/video) | `Controllers/MemoryUI.lua` | Honest empty-frame states, keyboard + touch |
| Interactive calendar | `Controllers/CalendarUI.lua` | Real February 2024 grid; only the 25th holds a memory |
| Final letter | `Shared/LetterContent.lua` + `Controllers/LetterUI.lua` | Handwritten reveal, no timer, never auto-closes |
| Finale | `StoryData.FinaleSequence` + `ClientMain` | Camera, lighting bloom, hug, closing line |
| Lighting per chapter | `Shared/Palettes.lua` + `Controllers/LightingController.lua` | Tweened, per-client, no harsh snaps |
| Audio | `Shared/AudioRegistry.lua` + `Controllers/AudioController.lua` | Crossfades; silent until you upload |
| Save data | `ServerScriptService/Services/DataService.lua` | DataStore with session fallback |
| World | `tools/chapters.py` → 9 regions, 1,888 parts | Generated, editable in Studio, markers documented |
| Layout map | [`docs/world_plan.png`](docs/world_plan.png) | Top-down plan of all 9 regions with markers, from `tools/render_plan.py` |

## 4. Honest status

**Working, verified by tooling:**

- The place builds, parses as valid XML, and contains all 10 services, 29
  scripts, 43 prompts, 104 framed photo slots and 240 animated joints.
- 5,069 source-level assertions pass in a real Lua VM: data integrity, every
  animation clip sampling and looping seamlessly, media coverage, letter
  content, palette completeness.
- Every world marker, prompt target, rig, joint, animation clip and `require()`
  path referenced by the code exists in the built place
  (`tools/verify_place.py`: all hard checks pass).

**Not yet proven, and you should check it:**

- **It has never been run in Roblox Studio from this environment.** No Studio,
  no playtest. Expect to fix small things — prop placement, prompt reach,
  camera framing, and how the procedural poses read on screen. Every one of
  those is a tuning value, not missing code.
- **The animation is procedural (pose-driven Motor6D), not uploaded animation
  assets.** It is genuine skeletal animation with easing and cross-fades, but it
  has not been eyeballed frame by frame. `docs/ANIMATION_GUIDE.md` explains how
  to tune a clip and how to swap any clip for an uploaded `rbxassetid://` one.
- **The world is an authored interpretation, not a survey.** Where a real place
  matters (the school, the National Museum), it is a respectful reconstruction of
  the *kind* of place, standing in until your own photos arrive. Accuracy requires your photos;
  see the gap list.
- **All 65 media slots and 28 audio slots are empty on purpose.** Dropping in
  ids is the only step between this build and the real thing.

## 5. Change it

Names, dates, the letter, the photos and the music are all in one place each:

| Want to change | Edit |
| --- | --- |
| Her name / your name / title / date | `Shared/Config.lua` |
| Any chapter's text, memories or camera shots | `Shared/StoryData.lua` |
| The final letter | `Shared/LetterContent.lua` |
| Photos, screenshots, video | `Shared/MediaRegistry.lua` |
| Music and sound | `Shared/AudioRegistry.lua` |
| Mood / lighting per chapter | `Shared/Palettes.lua` |
| How a character moves | `Shared/Poses.lua` |
| Camera positions | move `CAM_*` / `LOOK_*` parts in Studio |
| Geometry | `tools/chapters.py`, then rebuild |

Then run `python3 tools/build_place.py` and reopen the place.

---

*Three years. A thousand memories. One person. Still you.*
