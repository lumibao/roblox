# MEDIA AND AUDIO

How to put real photographs, a clip, your own voice, and your own music into the
building and into the world outside it.

Everything here is a *slot*. A slot with nothing in it says so — in the frame, in
the reader, and in the catalogue — so you can add material in any order and the
museum never lies about what it holds.

---

## 0. Two kinds of slot

There are now **63 photograph slots**: the museum's 28 frames, and 35 outside.

| Where | Lives in | Shows up as | Checked by |
| --- | --- | --- | --- |
| Museum frames | `Media.<key>` (28 entries) | `Frame_<n>_Photo`, the reader, the catalogue | `verify_place.py` |
| World objects | `Media.World.<key>` (35 entries) | the object's frame, its card, its journal entry | `verify_place.py` |
| Voice notes | `Media.World.<key>.voice` | plays on first discovery only | `verify_place.py` |

The 35 world keys follow the districts:

`w_plaza_1..3`, `w_school_1..4`, `w_home_1..4`, `w_city_1..5`,
`w_date_1..3`, `w_park_1..4`, `w_archive_1..4`, `w_fantasy_1..5`,
`w_garden_1..3`.

Every one is empty. That is the point: a frame with nothing in it says
`AWAITING PHOTOGRAPH` in brass letters, on a plinth, in the world, which is a
sentence you can answer, rather than a fake photograph of somebody else's life.

## 1. Photographs

### Get an image id

1. Roblox Creator Dashboard → **Development Items → Decals** (or Images).
2. Upload the picture. Wait for moderation to finish (usually minutes).
3. Open the item and copy the **asset id**: the long number in the URL.
4. Build the string `rbxassetid://<number>`.

Images you already own work too (your own uploads, group uploads, or the id of an
existing decal you are allowed to use).

### Wire it into an exhibit

Open `src/ReplicatedStorage/Shared/Media.lua` and find the exhibit's key:

```lua
y1_01 = { photo = "", video = "", caption = "" },
```

Fill it in:

```lua
y1_01 = { photo = "rbxassetid://1234567890", video = "", caption = "the first one" },
```

- `caption` is optional; it is stored in the manifest and shown in the catalogue.
- Leave `photo` empty if you do not have the picture yet. The frame keeps its
  engraved plate, which is the honest state.

Then rebuild and reopen:

```bash
python3 tools/build_place.py
```

Or edit the module directly in Studio's Explorer (`ReplicatedStorage.Shared.Media`)
for a quick look, and copy the change back into the file so the next rebuild keeps
it. The file is the source of truth.

### What the frame shows until you upload

No frame is ever an empty hole. Behind the glass there is a **plate**, drawn from
parts (not an image), so it costs nothing and looks deliberate:

```
+--------------------------------------+
|  ====== deep green band ============ |   BandTop
|          ( o )  VIII                 |   Medallion -> PlateNumber (engraved numeral)
|  ====== ochre band ================= |   BandMid
|          CAT. I·8   ·   NO PHOTOGRAPH|   PlateIndex
|  ====== cream band ================= |   BandLow
|          AWAITING PHOTOGRAPH         |   PlateCaption
+--------------------------------------+
```

- The medallion carries the exhibit's numeral inside its wing (`I`–`VIII` for the
  annual rooms, `I`–`IV` for the archive).
- `PlateIndex` repeats the catalogue number, the same one burned into the little
  brass tag beside each frame (`Frame_year1_1_Num`).
- Every frame is glazed (`_Glass`) and hangs from a picture wire (`_Wire`), so the
  wall reads the same whether or not there is a photograph behind the glass.

The moment a real `photo` id exists, `SpotlightController` sets
`Photo.Image` and hides `PlateArt` — the frame fills with the picture and nothing
else has to be rebuilt. Take the id out again and the plate comes back. Nothing is
ever faked: the museum shows a designed stand-in, never a borrowed photograph, and
it says `AWAITING PHOTOGRAPH` in words.

### The three empty frames

`Empty_year1_1`, `Empty_year2_1`, `Empty_year3_1` have no photograph slot at all.
They are placeholders for memories that have no artefact yet. If you want a
picture in one, the honest move is to turn it into a normal exhibit: give it a
title, a body and a date in `Story.lua`, add a media slot, and change the frame in
`tools/building.py` from `empty=True` to a normal mount. Until then they say what
they are.

## 2. Video

Only Roblox-hosted video works in-game, and it must be approved for the
experience's owner. If you have one:

1. Upload the clip (Creator Dashboard → Development Items → Videos).
2. Copy its id into the exhibit's `video` field, e.g. `video = "rbxassetid://987654321"`.
3. The reader grows a **PLAY CLIP** button for that exhibit. No clip, no button.

Do not paste a YouTube link or a file path. Neither can be played inside Roblox,
and the museum will simply show no button rather than a dead one.

## 3. Sound

Audio has its own rules: any sound you use must be **owned by the account or group
that publishes the experience**. Pasted ids from other people's uploads will fail
silently at play time.

Open `src/ReplicatedStorage/Shared/Audio.lua`:

```lua
amb_rotunda  = { id = "", volume = 0.26, looped = true,  label = "Rotunda room tone" },
music_intro  = { id = "", volume = 0.45, looped = false, label = "Opening theme" },
sfx_frame    = { id = "", volume = 0.50, looped = false, label = "Frame opening" },
```

Thirteen cues in total:

| Group | Cues | What they do |
| --- | --- | --- |
| Room tone | `amb_vestibule`, `amb_rotunda`, `amb_year1`, `amb_year2`, `amb_year3`, `amb_archive` | Crossfade over ~1.6 s as you change rooms |
| Music | `music_intro`, `music_wing`, `music_finale` | One shot, at the doors and the ending |
| Detail | `sfx_frame`, `sfx_star`, `sfx_lid`, `sfx_letter` | Small punctuation |

An empty `id` means silence. Nothing breaks, nothing plays something wrong.

Practical advice: room tones should be quiet and long (a room hum, rain, distant
traffic). Music should be one track you can stand to hear twice, because the
finale replays it. Keep `volume` under about 0.5 so the interface sounds and the
letter stay comfortable.

## 4. Regenerating the inventory

After adding anything:

```bash
.venv/bin/python tools/generate_manifest.py   # assets/ASSET_MANIFEST.json
python3 tools/generate_checklist.py           # docs/ASSET_CHECKLIST.md
```

The checklist is generated *from the manifest*, which is generated *from the Lua
modules* — so it cannot drift away from the actual building.

## 5. What good looks like

- Every frame either has a real photograph or says it is pending. No stock images.
- Every cue you turn on is music you own, and the volume leaves room for quiet.
- The letter is the only thing in the building written for her rather than about
  her. Give it the most care.
