# BUILD AND TOOLS

The place is a build artefact. `src/` and `tools/` are the source of truth; the
`.rbxlx` is what comes out the other end.

---

## The pipeline

```
tools/building.py  ─┐
tools/museum_core.py├─→ tools/build_place.py ─→ MuseumOfUs.rbxlx
src/**/*.lua       ─┘                              │
                                                   ├─→ tools/verify_place.py   (static, no Studio)
                                                   ├─→ tools/test_logic.py     (real Lua VM)
                                                   ├─→ tools/generate_manifest.py
                                                   ├─→ tools/generate_checklist.py
                                                   └─→ tools/render_floorplan.py
```

| Tool | What it proves | Needs |
| --- | --- | --- |
| `build_place.py` | writes the place: 8,100 instances, 39 scripts | python3 |
| `world.py` | terrain, roads, trails, bridges, gates, cameras, story props | python3 |
| `world_core.py` | the open-world vocabulary: trees, roads, buildings, props, NPCs | python3 |
| `districts.py` | the nine districts and what stands in each | python3 |
| `verify_place.py` | every exhibit/marker/prompt/require matches the text | python3 |
| `test_logic.py` | 1,910 checks on data, chronology, gaps, state rules, the map and the sky | lupa |
| `generate_manifest.py` | the inventory of what exists and what is missing | lupa |
| `generate_checklist.py` | the human to-do list, rendered from the manifest | python3 |
| `render_floorplan.py` | the floor plans and `world_map.png`, with each frame's reading direction | matplotlib |

Run them from this folder:

```bash
python3 tools/build_place.py && python3 tools/verify_place.py
.venv/bin/python tools/test_logic.py
.venv/bin/python tools/generate_manifest.py && python3 tools/generate_checklist.py
```

## The naming contract

The world and the text meet through names. Change them in one place and you must
change them in the other; `verify_place.py` fails loudly if you forget.

| Thing | Pattern | Example |
| --- | --- | --- |
| Exhibit frame | `Frame_<room>_<index>` | `Frame_year2_5` |
| Photograph slot | `<frame>_Photo` with `PhotoGui/Photo` | `Frame_year2_5_Photo` |
| Plate behind the glass | `PhotoGui/PlateArt` with `Medallion/PlateNumber`, `PlateIndex`, `PlateCaption` | |
| Plaque | `<frame>_Plaque` with `PlaqueGui/TitleText` | `Frame_year2_5_Plaque` |
| Spotlight | `<frame>_Spot` with `FrameSpot` light | `Frame_year2_5_Spot` |
| Glazing / wire | `<frame>_Glass`, `<frame>_Wire` | `Frame_year2_5_Glass` |
| Accession tag | `<frame>_Num` with `NumGui/NumText` | `Frame_year2_5_Num` |
| Wing panel | `Panel_<room>` and `Panel_<room>_Body` with `PanelBodyGui/PanelText` | `Panel_year2_Body` |
| Prompt | child `Prompt` of the frame, attributes `MoKind`/`MoRoom`/`MoIndex` | |
| Replay marker | `View_<room>_<index>` | `View_year2_5` |
| Empty frame | `Empty_<room>_1` | `Empty_year1_1` |
| Brass star | `Keepsake_<1..12>` | `Keepsake_7` |
| Camera | `CAM_<film>_<shot>` and `LOOK_<film>_<shot>` | `CAM_Year2_A` |
| Finale | `Finale_Box`, `Finale_BoxTop`, `Finale_Lid`, `Finale_Letter`, `Finale_Spot` | |
| Rooms | `year1`, `year2`, `year3`, `archive`, `rotunda`, `vestibule` | |

Prompt kinds: `Memory`, `Empty`, `Keepsake`, `Guestbook`, `Catalogue`, `Finale`.

## The detail pass

`build_details()` runs at the end of `build_all()` and dresses the six rooms so the
building reads as a museum rather than a set of boxes. Everything it makes is
decorative and **non-collidable** except the stanchions, kerb and desk counter, so
it can never trap a visitor or block a walk path.

| Room | What the pass adds |
| --- | --- |
| Corridors | skirting, dado, picture rail, cornice, four wall washers per wall (each with a real `PointLight`), door architraves, one wing introduction panel |
| Rotunda | `Rot_Skirt/Dado/Cornice 01..16`, ceiling coffers, floor inlay, title cartouche (`THE MUSEUM OF US / EST. 25 · 02 · 2024`), four velvet-rope stanchions round the central case, marble kerb |
| Vestibule | checkerboard floor, visitor-services desk with sign and lamp, floor-plan board, doormat |
| Archive | door architrave, handrail with balusters, two sconces with lights |

Helpers live in the same file: `trim()`, `wall_panel()`, `architrave()`,
`stanchion()`, `rope()`, `df_folder()`. Colours come from the existing palette plus
`SOFT_WHITE`, `VELVET` and `DARK_BRASS`.

`verify_place.py` checks a sample of each family — the wing panels, the cartouche
text, the plan board, the desk sign, the handrails, a stanchion, a coffer and the
archive's own panel — so a rename in `building.py` fails the build instead of
quietly producing a blank wall.

## The world naming contract

The open world adds one layer of names. The verifier checks a sample of each family.

| Thing | Pattern | Example |
| --- | --- | --- |
| District | `District_<id>` folder with attribute `MoDistrict` | `District_city` |
| Ground / landmark | `<Prefix>_<Name>` inside its district | `City_Fountain`, `Fan_Terrace` |
| Memory object | `Memory_<key>` + `Plinth_<key>`, attributes `MoDiscovery`/`MoKey` | `Memory_w_city_3` |
| Person | `Npc_<Name>` with attribute `MoNpcId` | `Npc_Florist` |
| Gate | `Gate_<id>_Lintel`, `_Sign`, `_Zone` | `Gate_garden_Lintel` |
| Connector | `Link_<id>_Asphalt` / `_Bed` / `_Deck`, `Link_<id>_Zone` | `Link_plaza_city` |
| District film | `CAM_<district>_A/B`, `LOOK_<district>_A/B` | `CAM_garden_B` |
| Garden lantern | `Garden_Lantern01..28`, attribute `MoLanternIndex` | `Garden_Lantern14` |
| Behaviour tags | `MoWind`, `MoNightLight`, `MoBob`, `MoNpc`, `MoKey`, `MoGate` | |

Contour rules the geometry keeps, all checked in `verify_place.py`:

* no district may overlap the museum box (x −152…152, z −205…66);
* every district sits inside the country ground;
* every connector segment is built and has a zone;
* the nine districts form one connected component that includes the museum.

## Adding an exhibit

1. `src/ReplicatedStorage/Shared/Story.lua` — add an entry with a new `key`,
   `room`, `index` (1–8 for a wing, 1–4 for the archive), title, date, body, needs.
2. `src/ReplicatedStorage/Shared/Media.lua` — add the matching slot key.
3. `tools/building.py` — add a slot to that wing's list (`YEAR1_SLOTS` etc.) and
   bump `FRAMES_PER_ROOM` / `ROOM_COUNTS` in `Controllers/SpotlightController.lua`.
4. `src/ReplicatedStorage/Shared/Story.lua` — raise `TotalExhibits`.
5. Rebuild and verify. The verifier will tell you which of the five steps you
   forgot.

## Moving a camera

Films are lists of markers, not hard-coded CFrames. In Studio, select
`Workspace.Museum.Room_*/CAM_*` or `LOOK_*` and move it; the shot follows. To keep
the change, mirror the numbers into `tools/building.py` (`CAMERA_SHOTS`) or edit
the marker position in the place and save.

## Editing in Studio instead

You can open `MuseumOfUs.rbxlx`, edit anything, and save — but the next
`build_place.py` overwrites geometry and scripts. The two safe workflows are:

- **Studio-only:** keep your own copy, never rebuild. Good for quick fixes.
- **Source-only:** edit `src/` and `tools/`, rebuild, reopen. Good for anything you
  want to keep.

If you mix them, always copy Studio changes back into the files first.

## Rojo

`default.project.json` maps the four services. Rojo syncs the *scripts only* — the
building itself still comes from `build_place.py`:

```bash
rojo serve            # then connect from the Rojo Studio plugin
```

## Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| Black screen forever | `Client.client.lua` errored; check the Output window for `[Museum]` |
| No prompts | the prompt attributes are missing; run `verify_place.py` |
| Frames stay dark | `SpotlightController` could not find the Museum folder |
| Catalogue empty | `RequestState` never answered; check the server script's Output line |
| Progress not saved | Studio API access is off — the corner of the screen says so |
| Letter will not open | the finale has not unlocked: 28 exhibits must be read |
