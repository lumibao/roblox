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
| `build_place.py` | writes the place: 701 instances, 27 scripts | python3 |
| `verify_place.py` | every exhibit/marker/prompt/require matches the text | python3 |
| `test_logic.py` | 819 checks on data, chronology, gaps and state rules | lupa |
| `generate_manifest.py` | the inventory of what exists and what is missing | lupa |
| `generate_checklist.py` | the human to-do list, rendered from the manifest | python3 |
| `render_floorplan.py` | a top-down plan with each frame's reading direction | matplotlib |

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
| Plaque | `<frame>_Plaque` with `PlaqueGui/TitleText` | `Frame_year2_5_Plaque` |
| Spotlight | `<frame>_Spot` with `FrameSpot` light | `Frame_year2_5_Spot` |
| Prompt | child `Prompt` of the frame, attributes `MoKind`/`MoRoom`/`MoIndex` | |
| Replay marker | `View_<room>_<index>` | `View_year2_5` |
| Empty frame | `Empty_<room>_1` | `Empty_year1_1` |
| Brass star | `Keepsake_<1..12>` | `Keepsake_7` |
| Camera | `CAM_<film>_<shot>` and `LOOK_<film>_<shot>` | `CAM_Year2_A` |
| Finale | `Finale_Box`, `Finale_BoxTop`, `Finale_Lid`, `Finale_Letter`, `Finale_Spot` | |
| Rooms | `year1`, `year2`, `year3`, `archive`, `rotunda`, `vestibule` | |

Prompt kinds: `Memory`, `Empty`, `Keepsake`, `Guestbook`, `Catalogue`, `Finale`.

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
