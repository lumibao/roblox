# MEDIA & AUDIO INTEGRATION

Everything about photos, screenshots, video, music and sound in one place.

---

## 1. Where media lives in the code

| File | Role |
| --- | --- |
| `src/ReplicatedStorage/Shared/MediaRegistry.lua` | The only list of photos/videos. id `0` = not supplied. |
| `src/ReplicatedStorage/Shared/StoryData.lua` → `StoryData.MediaLinks` | Which slots a memory shows, and in what order. |
| `src/ReplicatedStorage/Shared/AudioRegistry.lua` | Music, ambience and one-shots. |
| `Controllers/WorldMediaController.lua` | Fills the 104 physical frames in the world at load. |
| `Controllers/MemoryUI.lua` | Full-screen reader with a carousel, photos or video. |

Nothing else references an asset id. Replacing a photo is a one-line edit.

---

## 2. Adding a photo (image)

1. Roblox Studio → **View → Asset Manager → Images → Bulk Import** (or
   right-click your image file → *Upload*).
2. Wait for moderation, then right-click the asset → **Copy Asset ID**.
3. Paste it into `MediaRegistry.lua`:

```lua
["ch4_museum_03"] = { kind = "Image", id = 1234567890, caption = "Us, that day", chapter = 4 },
```

4. Rebuild (`python3 tools/build_place.py`) or edit the ModuleScript in Studio.
5. Run the game. The frame fills, the memory card shows it, the caption stays.

Assigned but wrong image? Change the id. Removed it? Set it back to `0` — the
frame returns to its labelled empty state.

### Image sizing advice

The frames use `ScaleType = Fit`, so any aspect ratio works. For crisp results:

- Chapter 7 monthsary frames: roughly square (600×600 or larger).
- Photo-wall frames: portrait 3:4 (900×1200).
- Chapter 1 board and Chapter 5 facade frames: landscape 4:3 (1200×900).

---

## 3. Adding video

Roblox `VideoFrame` needs a **video asset uploaded by the experience owner**
(30 seconds max, moderated). Slots that accept video:

| Slot | Where |
| --- | --- |
| `ch1_dance_01` | Chapter 1, dance representative |
| `ch4_museum_04` | Chapter 4, optional museum clip |
| `ch7_song_01` | Chapter 7, audio-visual slot |

```lua
["ch1_dance_01"] = { kind = "Video", id = 99887766, caption = "Dance representative number", chapter = 1 },
```

The reader switches from `ImageLabel` to `VideoFrame` automatically and plays it
with sound at 35%. If the video id is missing, the slot falls back to the still
image behaviour — it never shows a black rectangle claiming to be a video.

---

## 4. In-world display surfaces

- Every body/notice board in the world is a `Part` with a `TYMediaId` attribute
  and a `SurfaceGui` → `ImageLabel` named `Media`.
- `WorldMediaController` fills them at load and prints
  `Photo frames: N filled, M waiting for an upload` to the output window.
- To add your own frame in Studio: duplicate an existing one (e.g. `Ch7_WallFrame1`),
  move it, and set its `TYMediaId` attribute to the registry key you want.

---

## 5. Adding music and sound

1. Upload audio in Studio (must be owned by the account that owns the place).
2. Paste the id into `AudioRegistry.lua`:

```lua
Music_Ch8 = { id = 555444333, volume = 0.3, loop = true, note = "Cinematic, peaceful" },
```

3. The chapter palette already names its ambience (`Shared/Palettes.lua` → `sound`),
   and `AudioController.SetChapter(n)` picks `Music_Ch<n>` automatically.

Cross-fades are 1.6s for music and 2.2s for ambience. Volumes are per-slot; a
future settings menu can scale the three `SoundGroup`s
(`TY_Music`, `TY_Ambience`, `TY_SFX`) without touching the registry.

**Silence is explicit.** With no ids the game logs how many slots are empty and
plays nothing — it does not leave broken looping audio objects in the service.

---

## 6. Verifying your work

```bash
.venv/bin/python tools/generate_manifest.py   # refresh the asset manifest
python3 tools/generate_checklist.py           # refresh docs/ASSET_CHECKLIST.md
python3 tools/verify_place.py                 # confirms every slot is wired
```

`docs/ASSET_CHECKLIST.md` is the same list you can read on your phone while
uploading: every slot, its caption, and whether an id is set.
