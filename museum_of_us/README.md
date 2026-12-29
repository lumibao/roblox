# THE MUSEUM OF US

**A playable Roblox open world for one person. Opens on February 25, 2027.**
*"In Every Lifetime, I Would Still Find You."*

One dark museum in the middle of twenty-one districts. Three wings of framed memories, a
lower archive for the months that needed patience, a catalogue that keeps your
place, twelve hidden brass stars, and one case at the centre of the rotunda that
only opens when every exhibit has been read.

Outside it: a school, a neighbourhood, a city, the place where it started, a
rainy park, a colonnade of years, a world with crystal in it, and an enormous
garden at the far north where twenty-eight lanterns light as you read. Add a
beginning, an archive of conversations, an animation atelier, a sound garden, a
monthsary boulevard, a memory theatre, a festival, a station for the distance
between you, a city of lights, a valley holding all four seasons, an observatory
counting three years in constellations, and an archive with a room marked NOT YET.

Everything is connected by roads, trails and one stone bridge. There is no chapter
select: you walk.

The building is dressed, not furnished: skirting, dado, picture rail and cornice
along every wall, glazed frames hung on wires with brass accession tags, wall
washers washing the paint, a velvet-rope queue around the central case, a marble
kerb round the sculpture, a checkerboard entrance hall with a visitor-services
desk and floor-plan board, and a title cartouche over the rotunda that says what
the building is. Until you upload your own photographs, every frame holds a
designed plate — engraved numeral, catalogue number, `AWAITING PHOTOGRAPH` — so
there are no empty holes anywhere in it.

- **Place file:** [`MuseumOfUs.rbxlx`](MuseumOfUs.rbxlx) — open in Roblox Studio, press Play.
- **The source library:** [`assets/library/`](assets/library/README.md) and
  [`docs/ASSET_LIBRARY.md`](docs/ASSET_LIBRARY.md) — where real photographs, video,
  audio and 3D sources go, and why the place file is 12 MB while the library target
  is 1 GB.
- **The map:** [`docs/WORLD.md`](docs/WORLD.md) and [`docs/world_map.png`](docs/world_map.png).
- **Source package:** [`MuseumOfUs_Source_Package.zip`](MuseumOfUs_Source_Package.zip) — place + source + tools + docs.
- **What is still missing:** [`docs/ASSET_CHECKLIST.md`](docs/ASSET_CHECKLIST.md) (28 photographs, 13 sounds, 3 empty frames, your letter).
- **The plan, from above:** [`docs/floorplan.png`](docs/floorplan.png).

---

## 1. Open it

1. Roblox Studio → **File → Open from File** → `MuseumOfUs.rbxlx`.
2. Press **Play** (F5). You start in the entrance hall, facing the rotunda.
3. Walk. Nothing is locked. `E` reads whatever is in front of you, `TAB` opens the
   catalogue, `J` opens the journal, and the front doors lead outside.

To keep progress between sessions: **Game Settings → Security → Enable Studio
Access to API Services**. Without it the museum still runs and tells you, in the
corner, that this visit will not be saved.

## 2. What is in it

| System | Where | Notes |
| --- | --- | --- |
| Twenty-one districts, one map | `tools/districts.py`, `tools/districts2.py`, `tools/world.py` | 4,000+ parts of place, 27 connectors, a river and one bridge |
| Six spaces, 28 exhibits | `tools/building.py` | Rotunda, three year wings, lower archive, entrance hall |
| Exhibit text, dates, films | `src/ReplicatedStorage/Shared/Story.lua` | No invented specifics: every entry says what to replace |
| The letter | `src/ReplicatedStorage/Shared/Letter.lua` | 14 paragraphs, reveal at your pace, never auto-closes |
| Photographs | `src/ReplicatedStorage/Shared/Media.lua` | 28 slots, empty on purpose; each frame already carries a plate to swap out |
| Museum dressing | `tools/building.py` (`build_details`) | trim, glazing, wires, tags, panels, stanchions, coffers, desk, plan board |
| Sound | `src/ReplicatedStorage/Shared/Audio.lua` | 13 cues, silent until you supply ids |
| Spotlight choreography | `Controllers/SpotlightController.lua` | Frames stay dim until you are near, brighter once read |
| Camera films | `Controllers/CameraRig.lua` + `CAM_*`/`LOOK_*` markers | 6 films, 12 shots, skippable |
| Catalogue & replay | `Controllers/CatalogueUI.lua` | Every exhibit, every star, teleport back |
| Progress | `ServerScriptService/Services/DataService.lua` | DataStore with an honest session-only fallback |
| The finale | `Services/MuseumService.lua` + `Controllers/FinaleController.lua` | Lid lifts, light rises, the line lands, then the letter |
| Open-world progress | `Services/WorldService.lua` | 35 objects, 9 districts, 6 secrets, 4 quests, its own DataStore |
| The clock and the weather | `Shared/DayNight.lua` + `Controllers/SkyController.lua` | A 40-minute day, six weather presets, night lights, rain, wind, clouds |
| People | `Shared/World.lua` + `Controllers/DialogueUI.lua` | Eleven of them, three to five lines each, round-robin |
| Memory objects | `Controllers/DiscoveryController.lua` | Every one is an empty frame with a catalogue number, never a fake photo |
| Character animation | `Controllers/PoseController.lua` | Procedural walk, idle, sit, hold, hug, eye contact |
| Someone to walk with | `Controllers/CompanionController.lua` | `H` calls her, `G` holds hands, `Y` hugs, `K` sits |
| The garden ending | `Controllers/GardenController.lua` | 28 lanterns tied to the 28 exhibits, then the letter |

## 3. Honest status

**Verified by tooling (all exit 0):**

- The place builds and parses: **15,596 instances**, 39 scripts embedded, 12.1 MB,
  13,829 parts in the plan, 21 districts and 27 connectors.
- **2,881 source-level checks pass in a real Lua VM** (`tools/test_logic.py`):
  exhibit integrity, chronology, honest gaps, films, letter, keepsakes, media
  coverage, audio coverage, every state rule behind the catalogue bar, every
  district bound, every memory slot, every person's lines, every secret's
  position, and the sky at all 24 hours in all six weathers.
- **Every exhibit in the text exists in the world and vice versa**
  (`tools/verify_place.py`): frames, photograph slots, plaques, spotlights,
  prompts (with matching attributes), replay markers, camera markers, finale
  parts, guestbook, catalogue, spawn.
- **The map is connected** (`tools/verify_place.py`): every district reachable,
  every connector built with a trigger zone, World.lua's bounds identical to the
  built geometry, every memory object inside its own district, every person
  present, 28 lanterns, 18 district camera markers, streaming on and the museum
  exempt from it.

**Not verified, and you should assume it needs a pass:**

- **It has never been opened in Roblox Studio.** No Studio exists in the build
  environment. Camera framing, prompt reach, spotlight strength, road widths,
  whether the river reads as a river and UI spacing are all taste values that need
  one human walk-through. `docs/QA_AND_PLAYTEST.md` is the script for that walk.
- **Nothing has been profiled.** Streaming, part counts and the per-frame budgets
  are reasoned, not measured; `docs/OPTIMIZATION.md` says exactly what to measure
  first.
- **`docs/AUDIT.md` lists what is missing and why**, and `docs/ROADMAP.md` says
  what comes next. The short version: no reference photographs, messages, video or
  audio have been supplied, so nothing has been invented to fill them.
- **No photograph, video or sound has been supplied**, so all 28 frames show
  their engraved stand-in plate (`AWAITING PHOTOGRAPH`) and the building is
  silent. That is the intended default, not a bug — supply an id in `Media.lua`
  and that frame fills with the picture on the next run, no rebuild of the world.
- **The text is a template.** It deliberately avoids inventing your memories; the
  real ones are yours to paste in. The world's 35 object slots and the museum's 28
  frames are the same kind of slot: empty, labelled, and waiting.
- **The animation is procedural.** No uploaded animation assets exist; the rig is
  driven by joint angles in `PoseController.lua`. `docs/ANIMATION.md` says how to
  swap in hand-keyframed clips if you want them.

## 4. Change it

| Want to change | Edit |
| --- | --- |
| Names, date, colours, fonts | `src/ReplicatedStorage/Shared/Config.lua` |
| Exhibit text, dates, films | `src/ReplicatedStorage/Shared/Story.lua` |
| The letter | `src/ReplicatedStorage/Shared/Letter.lua` |
| Photographs and video | `src/ReplicatedStorage/Shared/Media.lua` |
| Sound and music | `src/ReplicatedStorage/Shared/Audio.lua` |
| Room moods | `src/ReplicatedStorage/Shared/Rooms.lua` |
| Brass star names and hints | `src/ReplicatedStorage/Shared/Keepsakes.lua` |
| Geometry, frame positions | `tools/building.py`, then rebuild |
| Districts and roads | `tools/districts.py`, `tools/world.py`, then rebuild |
| World memories, people, quests, secrets | `src/ReplicatedStorage/Shared/World.lua` |
| World photographs and voice notes | `Media.World` in `src/ReplicatedStorage/Shared/Media.lua` |
| Weather presets, day length | `World.lua` (`Weather`, `Clock`) |
| Animation poses | `Controllers/PoseController.lua` |
| Camera moves | move `CAM_*` / `LOOK_*` parts in Studio, or edit `tools/building.py` |

Then:

```bash
cd museum_of_us
python3 tools/build_place.py        # rebuild the place
python3 tools/verify_place.py       # static QA
python3 tools/generate_manifest.py  # refresh the inventory
python3 tools/generate_checklist.py # refresh the checklist
python3 tools/asset_library.py --check     # validate the source library
.venv/bin/python tools/make_source_zip.py  # repack MuseumOfUs_Source_Package.zip
```

The optional, deeper checks need two pip packages:

```bash
python3 -m venv .venv && .venv/bin/pip install lupa matplotlib
.venv/bin/python tools/test_logic.py      # 2,881 checks in a real Lua VM
.venv/bin/python tools/render_floorplan.py
```

A `default.project.json` is included if you prefer Rojo for the scripts only.

---

*Nothing in this world is invented. The empty frames are the proof, in the museum
and on every plinth outside it.*
