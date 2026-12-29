# THE MUSEUM OF US

**A playable Roblox museum for one person. Opens on February 25, 2027.**
*"In Every Lifetime, I Would Still Find You."*

One dark building. Three wings of framed memories, a lower archive for the months
that needed patience, a catalogue that keeps your place, twelve hidden brass
stars, and one case at the centre of the rotunda that only opens when every
exhibit has been read.

The building is dressed, not furnished: skirting, dado, picture rail and cornice
along every wall, glazed frames hung on wires with brass accession tags, wall
washers washing the paint, a velvet-rope queue around the central case, a marble
kerb round the sculpture, a checkerboard entrance hall with a visitor-services
desk and floor-plan board, and a title cartouche over the rotunda that says what
the building is. Until you upload your own photographs, every frame holds a
designed plate — engraved numeral, catalogue number, `AWAITING PHOTOGRAPH` — so
there are no empty holes anywhere in it.

- **Place file:** [`MuseumOfUs.rbxlx`](MuseumOfUs.rbxlx) — open in Roblox Studio, press Play.
- **Source package:** [`MuseumOfUs_Source_Package.zip`](MuseumOfUs_Source_Package.zip) — place + source + tools + docs.
- **What is still missing:** [`docs/ASSET_CHECKLIST.md`](docs/ASSET_CHECKLIST.md) (28 photographs, 13 sounds, 3 empty frames, your letter).
- **The plan, from above:** [`docs/floorplan.png`](docs/floorplan.png).

---

## 1. Open it

1. Roblox Studio → **File → Open from File** → `MuseumOfUs.rbxlx`.
2. Press **Play** (F5). You start in the entrance hall, facing the rotunda.
3. Walk. Nothing is locked. `E` reads a lit frame, `TAB` opens the catalogue.

To keep progress between sessions: **Game Settings → Security → Enable Studio
Access to API Services**. Without it the museum still runs and tells you, in the
corner, that this visit will not be saved.

## 2. What is in it

| System | Where | Notes |
| --- | --- | --- |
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

## 3. Honest status

**Verified by tooling (all exit 0):**

- The place builds and parses: **1,450 instances**, 27 scripts embedded, 0.99 MB, 677 parts in the floor plan.
- **819 source-level checks pass in a real Lua VM** (`tools/test_logic.py`):
  exhibit integrity, chronology, honest gaps, films, letter, keepsakes, media
  coverage, audio coverage, and every state rule behind the catalogue bar.
- **Every exhibit in the text exists in the world and vice versa**
  (`tools/verify_place.py`): frames, photograph slots, plaques, spotlights,
  prompts (with matching attributes), replay markers, camera markers, finale
  parts, guestbook, catalogue, spawn.

**Not verified, and you should assume it needs a pass:**

- **It has never been opened in Roblox Studio.** No Studio exists in the build
  environment. Camera framing, prompt reach, spotlight strength and UI spacing
  are all taste values that need one human walk-through. `docs/QA_AND_PLAYTEST.md`
  is the script for that walk.
- **No photograph, video or sound has been supplied**, so all 28 frames show
  their engraved stand-in plate (`AWAITING PHOTOGRAPH`) and the building is
  silent. That is the intended default, not a bug — supply an id in `Media.lua`
  and that frame fills with the picture on the next run, no rebuild of the world.
- **The text is a template.** It deliberately avoids inventing your memories; the
  real ones are yours to paste in.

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
| Camera moves | move `CAM_*` / `LOOK_*` parts in Studio, or edit `tools/building.py` |

Then:

```bash
cd museum_of_us
python3 tools/build_place.py        # rebuild the place
python3 tools/verify_place.py       # static QA
python3 tools/generate_manifest.py  # refresh the inventory
python3 tools/generate_checklist.py # refresh the checklist
```

The optional, deeper checks need two pip packages:

```bash
python3 -m venv .venv && .venv/bin/pip install lupa matplotlib
.venv/bin/python tools/test_logic.py      # 819 checks in a real Lua VM
.venv/bin/python tools/render_floorplan.py
```

A `default.project.json` is included if you prefer Rojo for the scripts only.

---

*Nothing in this building is invented. The empty frames are the proof.*
