#!/usr/bin/env python3
"""
generate_checklist.py
Renders docs/ASSET_CHECKLIST.md from assets/ASSET_MANIFEST.json so the checklist
always matches the registries.

    .venv/bin/python tools/generate_manifest.py
    python3 tools/generate_checklist.py
"""

import json
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
MANIFEST = PROJECT_DIR / "assets" / "ASSET_MANIFEST.json"
OUT = PROJECT_DIR / "docs" / "ASSET_CHECKLIST.md"

CHAPTER_NAMES = {
    1: "Before We Became Us",
    2: "The Beginning of Us",
    3: "February 25, 2024",
    4: "Our First Memories Together",
    5: "The Little Things I Never Forgot",
    6: "The Difficult Chapters",
    7: "Three Years of Choosing You",
    8: "February 25, 2027: Still You",
}


def main():
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    summary = data["summary"]

    lines = []
    lines.append("# ASSET CHECKLIST")
    lines.append("")
    lines.append("Generated from `assets/ASSET_MANIFEST.json` by `tools/generate_checklist.py`.")
    lines.append("Every row below is a real slot in the game. `uploaded` = an asset id is set.")
    lines.append("")
    lines.append("## Summary")
    lines.append("")
    lines.append("| Item | Count |")
    lines.append("| --- | --- |")
    lines.append(f"| Media slots (photos / screenshots / video) | {summary['media_slots']} |")
    lines.append(f"| … uploaded | {summary['media_uploaded']} |")
    lines.append(f"| … still empty | {summary['media_missing']} |")
    lines.append(f"| Audio slots (music / ambience / SFX) | {summary['audio_slots']} |")
    lines.append(f"| … uploaded | {summary['audio_uploaded']} |")
    lines.append(f"| … still empty | {summary['audio_missing']} |")
    lines.append(f"| Animation clips (procedural, no upload needed) | {summary['animation_clips']} |")
    lines.append(f"| Playable memories | {summary['playable_memories']} |")
    lines.append(f"| Disabled placeholders awaiting your story | {summary['disabled_memories']} |")
    lines.append("")

    # ---- media ---------------------------------------------------------
    lines.append("## Media slots")
    lines.append("")
    lines.append("Put the Roblox asset id in `src/ReplicatedStorage/Shared/MediaRegistry.lua`.")
    lines.append("Video slots need a video uploaded to the same account (30s max, moderated).")
    lines.append("")
    by_chapter = {}
    for row in data["media"]:
        by_chapter.setdefault(row.get("chapter") or 0, []).append(row)

    for chapter_number in sorted(by_chapter):
        title = CHAPTER_NAMES.get(chapter_number, "Unassigned")
        lines.append(f"### Chapter {chapter_number} — {title}")
        lines.append("")
        lines.append("| Slot id | Kind | Caption | Uploaded |")
        lines.append("| --- | --- | --- | --- |")
        for row in by_chapter[chapter_number]:
            mark = "yes" if row["uploaded"] else "**no**"
            lines.append(f"| `{row['id']}` | {row['kind']} | {row['caption']} | {mark} |")
        lines.append("")

    # ---- audio ---------------------------------------------------------
    lines.append("## Audio slots")
    lines.append("")
    lines.append("Put the asset id in `src/ReplicatedStorage/Shared/AudioRegistry.lua`.")
    lines.append("Audio longer than 6 seconds must be moderated for public use; the game is")
    lines.append("silent (and reports it) until then.")
    lines.append("")
    lines.append("| Slot id | Group | Volume | Purpose | Uploaded |")
    lines.append("| --- | --- | --- | --- | --- |")
    for row in data["audio"]:
        mark = "yes" if row["uploaded"] else "**no**"
        lines.append(f"| `{row['id']}` | {row['group']} | {row['volume']} | {row['note']} | {mark} |")
    lines.append("")

    # ---- animation -----------------------------------------------------
    lines.append("## Animation clips (already implemented, no upload required)")
    lines.append("")
    lines.append("Authored as keyframes in `src/ReplicatedStorage/Shared/Poses.lua` and played")
    lines.append("through the rig's Motor6D joints by `PoseEngine.lua` + `RigService.lua`.")
    lines.append("")
    lines.append("| Clip | Length | Looped |")
    lines.append("| --- | --- | --- |")
    for clip in data["animation"]:
        lines.append(f"| `{clip['clip']}` | {clip['lengthSeconds']}s | {'yes' if clip['looped'] else 'no'} |")
    lines.append("")

    # ---- gaps ----------------------------------------------------------
    lines.append("## What the build is waiting for")
    lines.append("")
    for gap in dict.fromkeys(data["gaps"]):
        lines.append(f"- {gap}")
    lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT.relative_to(PROJECT_DIR)} ({len(lines)} lines)")


if __name__ == "__main__":
    main()
