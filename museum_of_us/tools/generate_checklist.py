#!/usr/bin/env python3
"""Renders docs/ASSET_CHECKLIST.md from assets/ASSET_MANIFEST.json.

    python3 tools/generate_checklist.py

One page you can actually work from: every photograph, every sound, every piece
of text that is still a template, and the studio checks that only a human can do.
"""

import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "assets" / "ASSET_MANIFEST.json"
OUT = ROOT / "docs" / "ASSET_CHECKLIST.md"

WING_NAMES = {"year1": "Year One", "year2": "Year Two", "year3": "Year Three",
              "archive": "Lower Archive"}


def table(rows, header):
    lines = ["| " + " | ".join(header) + " |",
             "| " + " | ".join("---" for _ in header) + " |"]
    for row in rows:
        lines.append("| " + " | ".join(str(cell) for cell in row) + " |")
    return "\n".join(lines)


def main():
    if not MANIFEST.exists():
        print("run tools/generate_manifest.py first")
        return 1
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    counts = data["counts"]

    lines = []
    add = lines.append
    add("# ASSET CHECKLIST")
    add("")
    add("Everything the museum still needs from you, in one place. Generated from")
    add("`assets/ASSET_MANIFEST.json` — regenerate it after you fill anything in.")
    add("")
    add("**Current state:** {} exhibits, {} photographs uploaded, {} audio cues supplied.".format(
        counts["exhibits"], counts["media_slots"] - data["missing"]["photographs"],
        counts["audio_cues"] - data["missing"]["audio"]))
    add("")
    add("---")
    add("")
    add("## 1. Photographs — {} slots".format(counts["media_slots"]))
    add("")
    add("Upload each image, then paste `rbxassetid://<id>` into `photo = \"\"` for the")
    add("matching key in `src/ReplicatedStorage/Shared/Media.lua` and rebuild.")
    add("")
    rows = []
    for exhibit in data["exhibits"]:
        rows.append([
            "{}-{}".format(exhibit["room"], exhibit["index"]),
            WING_NAMES.get(exhibit["room"], exhibit["room"]),
            exhibit["title"],
            exhibit["date"],
            "yes" if exhibit["has_photo"] else "**missing**",
        ])
    add(table(rows, ["Slot", "Wing", "Exhibit", "Date label", "Photo"]))
    add("")
    add("## 2. Frames that stay empty until you send something")
    add("")
    add("These are in the building on purpose. They are not bugs.")
    add("")
    for frame in data["empty_frames"]:
        add("- **{}** — needs: {}".format(WING_NAMES.get(frame["room"], frame["room"]), frame["needs"]))
    add("")
    add("## 3. Audio — {} cues".format(counts["audio_cues"]))
    add("")
    add("Roblox audio must be uploaded by the owner of the experience. Paste ids into")
    add("`src/ReplicatedStorage/Shared/Audio.lua`.")
    add("")
    rows = []
    for cue in data["audio"]:
        rows.append([cue["cue"], cue["label"],
                     "looped" if cue["looped"] else "one shot",
                     "filled" if cue["id"] else "**missing**"])
    add(table(rows, ["Cue", "What it is", "Mode", "Status"]))
    add("")
    add("## 4. Text that is still a template")
    add("")
    add("Every exhibit carries a note about what should replace it. The bodies avoid")
    add("inventing anything, which also means they are general: your real memories will")
    add("be shorter, stranger and much better.")
    add("")
    for exhibit in data["exhibits"]:
        add("- **{}** (`{}`) — {}".format(exhibit["title"], exhibit["key"], exhibit["needs"]))
    add("")
    add("## 5. Before you give it to her")
    add("")
    add(table([
        ["Open the place in Studio", "File → Open from File → `MuseumOfUs.rbxlx`", "not done yet"],
        ["Walk every wing once", "check floors, doorways, the stair down to the archive", "not done yet"],
        ["Trigger all six films", "intro, three wings, archive, finale", "not done yet"],
        ["Read every exhibit", "repeat prompts, NEXT/PREV, ESC", "not done yet"],
        ["Open the catalogue", "TAB, all six tabs, GO teleports", "not done yet"],
        ["Sign the guestbook", "name persists after rejoin if API access is on", "not done yet"],
        ["Collect all twelve stars", "they hide in obvious-but-untouched places", "not done yet"],
        ["Finish all 28 exhibits", "lid lifts, film plays, line appears, letter opens", "not done yet"],
        ["Read the letter", "paragraph by paragraph, close only at the end", "not done yet"],
        ["Mobile test", "Studio → Test → Device, thumb reach on prompts", "not done yet"],
        ["Replace the letter", "`src/ReplicatedStorage/Shared/Letter.lua`", "**not done**"],
        ["Publish", "Game Settings → Permissions: private, or Friends only", "not done yet"],
    ], ["Check", "How", "Status"]))
    add("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print("wrote {} ({} lines)".format(OUT.relative_to(ROOT), len(lines)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
