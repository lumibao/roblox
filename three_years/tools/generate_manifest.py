#!/usr/bin/env python3
"""
generate_manifest.py
Writes assets/ASSET_MANIFEST.json from the live Luau registries, so the asset
checklist can never drift from the code.

    .venv/bin/python tools/generate_manifest.py

Contents
--------
  media      every photo / screenshot / video slot, whether an asset id is set
  audio      every music / ambience / SFX slot
  animation  every pose clip with its length and loop flag
  story      chapter list with memory counts and word counts
"""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

try:
    import lupa
except ImportError:
    print("lupa is required:  python3 -m venv .venv && .venv/bin/pip install lupa")
    sys.exit(2)

from test_shared_logic import MODULES, STUBS  # noqa: E402

PROJECT_DIR = Path(__file__).resolve().parent.parent
SHARED = PROJECT_DIR / "src" / "ReplicatedStorage" / "Shared"
OUT = PROJECT_DIR / "assets" / "ASSET_MANIFEST.json"

EXTRA = ["AudioRegistry"]


def lua_table_to_dict(table):
    if table is None:
        return {}
    return {key: table[key] for key in table.keys()}


def main():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    names = MODULES + EXTRA
    lua.globals().SOURCES = lua.table_from({
        name: (SHARED / f"{name}.lua").read_text(encoding="utf-8") for name in names
    })
    lua.execute(STUBS)
    loader = lua.eval(
        "function(name) local fn, err = load(SOURCES[name], '@' .. name); "
        "if not fn then error(err, 0) end; return fn() end"
    )

    media = loader("MediaRegistry")
    audio = loader("AudioRegistry")
    story = loader("StoryData")
    letter = loader("LetterContent")
    poses = loader("Poses")

    # ---- media -----------------------------------------------------------
    media_rows = []
    missing_media = 0
    for index in range(1, len(media.All()) + 1):
        pair = media.All()[index]
        key = pair["key"]
        entry = pair["entry"]
        configured = bool(media.IsConfigured(key))
        if not configured:
            missing_media += 1
        media_rows.append({
            "id": key,
            "kind": entry["kind"] if entry else "Image",
            "chapter": entry["chapter"] if entry else None,
            "caption": entry["caption"] if entry else "",
            "uploaded": configured,
        })

    # ---- audio -----------------------------------------------------------
    audio_rows = []
    missing_audio = 0
    for group_name, group in (("sounds", audio.Sounds), ("worldLoops", audio.WorldLoops)):
        for key in group.keys():
            entry = group[key]
            configured = bool(audio.Url(key))
            if not configured:
                missing_audio += 1
            audio_rows.append({
                "id": key,
                "group": group_name,
                "uploaded": configured,
                "volume": round(entry["volume"], 2) if entry["volume"] else 0.3,
                "note": entry["note"] or "",
            })

    # ---- animation -------------------------------------------------------
    clips = []
    clip_names = poses.Names()
    for name_index in range(1, len(clip_names) + 1):
        name = clip_names[name_index]
        clip = poses.Clips[name]
        clips.append({
            "clip": name,
            "looped": bool(clip["looped"]),
            "lengthSeconds": round(float(clip["length"]), 2),
            "keyframes": len(clip["keys"]),
        })

    # ---- story -----------------------------------------------------------
    chapters = []
    total_words = 0
    for index in range(1, len(story.Chapters) + 1):
        chapter = story.Chapters[index]
        memories = []
        for memory_index in range(1, len(chapter.memories) + 1):
            memory = chapter.memories[memory_index]
            words = len(str(memory["body"]).split())
            total_words += words
            memories.append({
                "id": memory["id"],
                "title": memory["title"],
                "date": memory["date"],
                "enabled": memory["enabled"] != False,
                "words": words,
                "needs": memory["needs"] or "",
            })
        chapters.append({
            "number": int(chapter["number"]),
            "title": chapter["title"],
            "date": chapter["date"],
            "cinematic": chapter["cinematic"],
            "memories": memories,
        })

    letter_paragraphs = [str(letter.Paragraphs[i]) for i in range(1, len(letter.Paragraphs) + 1)]
    letter_words = sum(len(p.split()) for p in letter_paragraphs)

    manifest = {
        "project": "THREE YEARS, A THOUSAND MEMORIES",
        "generated_by": "tools/generate_manifest.py",
        "summary": {
            "chapters": len(chapters),
            "playable_memories": sum(1 for c in chapters for m in c["memories"] if m["enabled"]),
            "disabled_memories": sum(1 for c in chapters for m in c["memories"] if not m["enabled"]),
            "memory_words": total_words,
            "letter_paragraphs": len(letter_paragraphs),
            "letter_words": letter_words,
            "animation_clips": len(clips),
            "media_slots": len(media_rows),
            "media_uploaded": len(media_rows) - missing_media,
            "media_missing": missing_media,
            "audio_slots": len(audio_rows),
            "audio_uploaded": len(audio_rows) - missing_audio,
            "audio_missing": missing_audio,
        },
        "media": media_rows,
        "audio": audio_rows,
        "animation": clips,
        "chapters": chapters,
        "letter": letter_paragraphs,
        "gaps": [m["needs"] for c in chapters for m in c["memories"] if m["needs"]],
    }

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    summary = manifest["summary"]
    print(f"wrote {OUT.relative_to(PROJECT_DIR)}")
    for key, value in summary.items():
        print(f"  {key:<20} {value}")


if __name__ == "__main__":
    main()
