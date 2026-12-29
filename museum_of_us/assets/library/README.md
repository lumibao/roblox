# THE SOURCE LIBRARY

This folder is where the *real* material lives: your photographs, video, voice
notes, music, 3D sources, textures and documents. It is deliberately empty.

The brief asked for roughly **1 GB of source library**. That is a target for this
folder — not for the place file, which Roblox caps at 100 MB and which is
currently 12.06 MB. Both numbers are explained in `docs/ASSET_LIBRARY.md`.

---

## How to add material

1. Drop the file into the right folder.
2. **Name it after the slot it fills.** The intake tool reads the filename:

   | File | Fills |
   | --- | --- |
   | `photographs/w_plaza_1.jpg` | the first memory object outside the museum |
   | `photographs/year1-03.jpg` | exhibit 3 of Year One |
   | `voice/w_sound_1.m4a` | the voice note on the sound garden's memory |
   | `music/amb_garden.ogg` | the garden's ambience bed |
   | `video/theater_film.mp4` | the theatre's screen |
   | `models/pavilion.blend` | a source model (not uploaded directly) |

3. Run the intake:

   ```bash
   python3 tools/asset_library.py            # report
   python3 tools/asset_library.py --check    # fail on bad or duplicated files
   ```

`tools/asset_library.py` never writes into this folder, never pads it, and never
invents a file. It validates what is here, tells you which slots are ready to
upload, and how far the library is from the 1 GB target.

## What "ready to upload" means

A file being here does not put it in the game. Roblox assets are uploaded under
the experience owner's account and referenced by id. The pipeline is:

```
file here  →  upload  →  copy the id  →  paste into Media.lua / Audio.lua  →  rebuild
```

The intake report tells you which slots are still waiting for a file, so you can
work through it in any order.
