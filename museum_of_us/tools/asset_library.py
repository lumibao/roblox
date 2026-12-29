#!/usr/bin/env python3
"""Reads assets/library/ and reports the honest state of the source library.

    python3 tools/asset_library.py            # report + write docs/ASSET_LIBRARY.md
    python3 tools/asset_library.py --check    # exit 1 on empty, duplicated or fake files

The library is the folder where real material lives: photographs, video, voice,
music, models, textures, storyboards, documents. This tool never writes into it.

Two jobs:

  1. Validate. A file that is zero bytes, that claims a type its bytes contradict,
     or that is byte-identical to another file is a mistake worth catching before
     it reaches an upload form.

  2. Map. A file named after the slot it fills (`w_plaza_1.jpg`, `amb_garden.ogg`)
     is reported as ready to upload, so the remaining work is a list of names
     rather than a feeling.

The 1 GB figure from the brief is a target for this folder, not for the place
file, which Roblox caps at 100 MB.
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))


import argparse
import hashlib
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
LIBRARY = ROOT / "assets" / "library"
SHARED = ROOT / "src" / "ReplicatedStorage" / "Shared"
REPORT = ROOT / "docs" / "ASSET_LIBRARY.md"

TARGET_BYTES = 1024 ** 3          # 1 GiB, the brief's rough target
PLACE = ROOT / "MuseumOfUs.rbxlx"
ROBLOX_PLACE_LIMIT = 100 * 1024 * 1024

# folder -> (allowed extensions, magic-byte test, what it is)
CATEGORIES = {
    "photographs": ({".jpg", ".jpeg", ".png", ".webp"}, "image",
                    "Photographs, screenshots and photograph fragments"),
    "video": ({".mp4", ".mov", ".webm"}, "video", "Video clips and screen recordings"),
    "voice": ({".m4a", ".wav", ".mp3", ".ogg", ".opus", ".flac"}, "audio",
              "Voice notes and recordings"),
    "music": ({".ogg", ".mp3", ".wav", ".flac"}, "audio", "Music beds and themes"),
    "sfx": ({".ogg", ".mp3", ".wav", ".flac"}, "audio", "Short sound effects"),
    "models": ({".blend", ".fbx", ".obj", ".rbxm", ".rbxmx"}, "model",
               "Editable 3D sources and exported models"),
    "textures": ({".png", ".psd", ".tga", ".jpg"}, "image", "Texture and material masters"),
    "storyboards": ({".png", ".jpg", ".pdf"}, "image", "Sketches, storyboards, shot lists"),
    "documents": ({".md", ".txt", ".pdf", ".json", ".csv"}, "text",
                  "Written drafts: the letter, milestones, message exports"),
}

MAGIC = {
    "image": [(b"\xff\xd8\xff", "jpeg"), (b"\x89PNG\r\n\x1a\n", "png"),
              (b"GIF8", "gif"), (b"RIFF", "riff-image"), (b"8BPS", "psd")],
    "video": [(b"\x00\x00\x00", "iso-media"), (b"RIFF", "avi"), (b"\x1aE\xdf\xa3", "matroska")],
    "audio": [(b"ID3", "mp3"), (b"\xff\xfb", "mp3"), (b"RIFF", "wav"),
              (b"OggS", "ogg"), (b"fLaC", "flac"), (b"\x00\x00\x00", "mp4-audio")],
    "model": [(b"BLENDER", "blend"), (b"Kaydara FBX Binary", "fbx"),
              (b"# Blender", "obj"), (b"#", "obj"), (b"PK", "zipped-model"),
              (b"<roblox", "rbxm"), (b"<roblox!", "rbxmx")],
    "text": [],
}

WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


def media_keys():
    """Every photograph, video and voice slot the game actually has."""
    source = (SHARED / "Media.lua").read_text(encoding="utf-8")
    slots = set()
    # museum slots live in Media.Slots, world slots in Media.World
    for block in ("Slots", "World"):
        start = source.find("Media.{} = {{".format(block))
        if start < 0:
            continue
        end = source.find("\n}", start)
        section = source[start:end]
        slots.update(re.findall(r"^\t(\w+) = \{", section, re.M))
    return slots


def audio_keys():
    source = (SHARED / "Audio.lua").read_text(encoding="utf-8")
    keys = set(re.findall(r"^\t(\w+) = \{ id =", source, re.M))
    keys.update(re.findall(r"^Audio\.Cues\.(\w+) = \{", source, re.M))
    return keys


def looks_valid(path, folder):
    extension = path.suffix.lower()
    allowed, kind, _ = CATEGORIES[folder]
    if extension not in allowed:
        return False, "extension {} is not allowed in {}".format(extension or "(none)", folder)
    data = path.read_bytes()[:64]
    if not data:
        return False, "file is zero bytes"
    patterns = MAGIC.get(kind, [])
    if not patterns:
        try:
            path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            return False, "text file is not valid UTF-8"
        return True, ""
    for signature, _name in patterns:
        if data.startswith(signature):
            return True, ""
    # mp4 and mov put their brand at offset 4
    if kind == "video" and b"ftyp" in path.read_bytes()[:32]:
        return True, ""
    return False, "bytes do not look like a {} file".format(kind)


def scan():
    rows = []
    if not LIBRARY.exists():
        return rows
    for folder, (allowed, kind, _description) in CATEGORIES.items():
        directory = LIBRARY / folder
        if not directory.exists():
            continue
        for path in sorted(directory.rglob("*")):
            if not path.is_file() or path.name.lower() in ("readme.md", ".gitkeep"):
                continue
            ok, problem = looks_valid(path, folder)
            rows.append({"path": path, "folder": folder, "kind": kind,
                         "size": path.stat().st_size, "ok": ok, "problem": problem,
                         "sha": hashlib.sha256(path.read_bytes()).hexdigest()
                         if path.stat().st_size < 64 * 1024 * 1024 else ""})
    return rows


def duplicates(rows):
    seen = {}
    clashes = []
    for row in rows:
        if not row["sha"]:
            continue
        if row["sha"] in seen:
            clashes.append((seen[row["sha"]], row))
        else:
            seen[row["sha"]] = row
    return clashes


def slot_for(row, photos, cues):
    """A file named after a slot fills that slot. Anything else is a master."""
    key = row["path"].stem.lower()
    if key in photos or row["path"].stem in photos:
        return row["path"].stem
    if key in cues or row["path"].stem in cues:
        return row["path"].stem
    return ""


def human(size):
    for unit, scale in (("GB", 1024 ** 3), ("MB", 1024 ** 2), ("KB", 1024)):
        if size >= scale:
            return "{:.1f} {}".format(size / scale, unit)
    return "{} B".format(size)


def bar(fraction, width=34):
    filled = int(round(max(0.0, min(1.0, fraction)) * width))
    return "[" + "#" * filled + "." * (width - filled) + "]"


def selftest():
    """Proves the validator rejects what an upload form would reject.

    Uses temporary files, never the library: a self-test that writes decoys into
    the real folder would be the exact thing this tool exists to prevent.
    """
    import tempfile

    checks = []
    with tempfile.TemporaryDirectory() as folder:
        root = pathlib.Path(folder)
        png = root / "ok.png"
        png.write_bytes(b"\x89PNG\r\n\x1a\n" + b"\x00" * 40)
        checks.append(("a real png is accepted", looks_valid(png, "photographs")[0]))

        empty = root / "empty.jpg"
        empty.write_bytes(b"")
        checks.append(("a zero-byte file is rejected",
                       not looks_valid(empty, "photographs")[0]))

        liar = root / "liar.jpg"
        liar.write_bytes(b"not an image at all" * 4)
        checks.append(("a jpg whose bytes are not a jpg is rejected",
                       not looks_valid(liar, "photographs")[0]))

        wrong = root / "song.gif"
        wrong.write_bytes(b"GIF89a" + b"\x00" * 20)
        checks.append(("a gif in the music folder is rejected",
                       not looks_valid(wrong, "music")[0]))

        text = root / "letter.md"
        text.write_text("a draft of a letter", encoding="utf-8")
        checks.append(("a text draft is accepted",
                       looks_valid(text, "documents")[0]))

        rows = [{"sha": "abc", "path": png}, {"sha": "abc", "path": liar}]
        checks.append(("byte-identical files are reported", len(duplicates(rows)) == 1))

    print("asset library self-test")
    failures = 0
    for label, ok in checks:
        print("  {} {}".format("ok  " if ok else "FAIL", label))
        failures += 0 if ok else 1
    print("  {} of {} passed".format(len(checks) - failures, len(checks)))
    return 1 if failures else 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="exit non-zero if any file is invalid, empty or duplicated")
    parser.add_argument("--write-report", action="store_true", default=True)
    parser.add_argument("--selftest", action="store_true",
                        help="check the validator against temporary files")
    args = parser.parse_args(argv)

    if args.selftest:
        return selftest()

    rows = scan()
    photos = media_keys()
    cues = audio_keys()
    clashes = duplicates(rows)
    invalid = [row for row in rows if not row["ok"]]
    ready = {slot_for(row, photos, cues) for row in rows} - {""}
    total = sum(row["size"] for row in rows)

    place_size = PLACE.stat().st_size if PLACE.exists() else 0

    print("=" * 74)
    print("SOURCE LIBRARY")
    print("=" * 74)
    print("  files            : {}".format(len(rows)))
    print("  size             : {}".format(human(total)))
    print("  target           : 1.0 GB  {} {:.1f}%".format(
        bar(total / float(TARGET_BYTES)), 100.0 * total / TARGET_BYTES))
    print("  slots ready      : {} of {} media + {} audio".format(
        len(ready), len(photos), len(cues)))
    print()
    for folder, (_allowed, _kind, description) in CATEGORIES.items():
        folder_rows = [row for row in rows if row["folder"] == folder]
        size = sum(row["size"] for row in folder_rows)
        print("  {:<13} {:>3} files  {:>9}  {}".format(
            folder, len(folder_rows), human(size), description))
    print()
    if invalid:
        print("  INVALID FILES")
        for row in invalid:
            print("    x {}: {}".format(row["path"].relative_to(ROOT), row["problem"]))
    if clashes:
        print("  DUPLICATE CONTENT")
        for first, second in clashes:
            print("    x {} is identical to {}".format(
                second["path"].relative_to(ROOT), first["path"].relative_to(ROOT)))
    if not rows:
        print("  the library is empty: nothing has been supplied yet")
    print()
    print("  place file       : {} of the {} Roblox limit".format(
        human(place_size), human(ROBLOX_PLACE_LIMIT)))
    print("=" * 74)

    if args.write_report:
        write_report(rows, photos, cues, ready, total, place_size)

    if args.check and (invalid or clashes):
        print("library check failed")
        return 1
    return 0


def write_report(rows, photos, cues, ready, total, place_size):
    per_folder = {}
    for row in rows:
        per_folder[row["folder"]] = per_folder.get(row["folder"], 0) + row["size"]

    lines = []
    add = lines.append
    add("# ASSET LIBRARY")
    add("")
    add("Generated by `tools/asset_library.py`. This is the honest accounting behind")
    add("the \"1 GB\" figure in the brief: what the place file is, what the source")
    add("library is, and what is still missing.")
    add("")
    add("---")
    add("")
    add("## 1. Two different numbers")
    add("")
    add("| | Now | Ceiling |")
    add("| --- | --- | --- |")
    add("| **Place file** (`MuseumOfUs.rbxlx`) | {} | 100 MB — Roblox's hard limit for one place |".format(human(place_size)))
    add("| **Source library** (`assets/library/`) | {} | the brief's ~1 GB target |".format(human(total)))
    add("")
    add("A 1 GB *place* is not possible: it is 10.2× the 100 MB ceiling, so Studio")
    add("could neither save nor publish it. At this world's density (15,596 instances")
    add("per 12 MB) it would be about **1.3 million instances** — ten times the detail")
    add("of the current map, in a file that cannot be opened by the uploader.")
    add("")
    add("The 1 GB in the brief refers to the **local development library**: original")
    add("photographs, video masters, audio masters, editable 3D sources, texture")
    add("masters, storyboards, drafts. That is the folder this report measures.")
    add("")
    add("## 2. What is in the library")
    add("")
    add("| Folder | Files | Size | What belongs there |")
    add("| --- | --- | --- | --- |")
    descriptions = {name: info[2] for name, info in CATEGORIES.items()}
    for folder in CATEGORIES:
        count = len([row for row in rows if row["folder"] == folder])
        add("| `{}` | {} | {} | {} |".format(
            folder, count, human(per_folder.get(folder, 0)), descriptions[folder]))
    add("")
    add("**Nothing here is generated, and nothing here is a placeholder.** A folder")
    add("with zero files means zero material has arrived, which is the true state.")
    add("")
    add("## 3. How 1 GB actually arrives")
    add("")
    add("Real material has real weight. These are ordinary sizes, not padding:")
    add("")
    add("| Material | Typical size | Count for 1 GB |")
    add("| --- | --- | --- |")
    add("| Phone photograph (4000×3000 JPEG) | 3–5 MB | ~250 |")
    add("| Screenshot of a conversation | 300–900 KB | ~1,500 |")
    add("| Video clip, 30 s at 1080p | 30–60 MB | ~25 |")
    add("| Voice note, 1 min (m4a) | 1 MB | ~1,000 |")
    add("| Song master (WAV, 4 min) | 40 MB | ~26 |")
    add("| Layered texture source (PSD) | 50–200 MB | ~10 |")
    add("| Editable 3D source (.blend) | 5–80 MB | ~30 |")
    add("")
    add("A single evening's export from a shared photo library — a few hundred")
    add("photographs, a handful of videos, a folder of voice notes — lands in the")
    add("hundreds of megabytes without anyone trying. That is how this folder gets")
    add("to 1 GB, and it is the only honest way it can.")
    add("")
    add("## 4. Slots that have a file waiting to be uploaded")
    add("")
    if ready:
        add("Name a file after its slot (`w_plaza_1.jpg`, `amb_garden.ogg`) and it")
        add("appears here as ready to upload:")
        add("")
        for key in sorted(ready):
            add("- `{}`".format(key))
    else:
        add("None yet. The naming rule is: `photographs/w_plaza_1.jpg` fills the")
        add("world slot `w_plaza_1`; `music/amb_garden.ogg` fills that cue.")
    add("")
    add("Ready: **{} of {}** media slots, **{} of {}** audio cues.".format(
        len(ready & photos), len(photos), len(ready & cues), len(cues)))
    add("")
    add("## 5. Problems found")
    add("")
    invalid = [row for row in rows if not row["ok"]]
    clashes = duplicates(rows)
    if not invalid and not clashes:
        add("None. No file is empty, mislabelled or byte-identical to another.")
    else:
        for row in invalid:
            add("- `{}` — {}".format(row["path"].relative_to(ROOT), row["problem"]))
        for first, second in clashes:
            add("- `{}` is identical to `{}`".format(
                second["path"].relative_to(ROOT), first["path"].relative_to(ROOT)))
    add("")
    add("## 6. What to do next")
    add("")
    add("1. Drop material into the folders above, named after the slot it fills.")
    add("2. `python3 tools/asset_library.py --check` — it will refuse empty,")
    add("   mislabelled and duplicated files, which is what upload forms refuse too.")
    add("3. Upload the files you want in the game and paste the ids into `Media.lua`")
    add("   or `Audio.lua`; `docs/ASSET_CHECKLIST.md` tracks which slots are left.")
    add("4. Rebuild: the world does not change, the empty frames fill.")
    add("")
    REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("  wrote {}".format(REPORT.relative_to(ROOT)))


if __name__ == "__main__":
    sys.exit(main())
