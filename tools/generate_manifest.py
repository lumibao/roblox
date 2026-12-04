#!/usr/bin/env python3
"""Generate machine-readable assets/ASSET_MANIFEST.json for Deliverable B."""

import hashlib
import json
from pathlib import Path

ROOT = Path("/home/user/roblox")

def catalog_dir(rel_dir: str, pattern: str = "*"):
    base = ROOT / rel_dir
    items = []
    for p in sorted(base.rglob(pattern)):
        if p.is_file() and p.name != "ASSET_MANIFEST.json":
            h = hashlib.sha256(p.read_bytes()).hexdigest()[:16]
            items.append({
                "path": str(p.relative_to(ROOT)),
                "bytes": p.stat().st_size,
                "sha256_short": h,
            })
    return items

manifest = {
    "project": "ASTERIA: THE WORLD I BUILT FOR YOU (Ultimate Complete Edition)",
    "anniversary_date": "2024-02-25",
    "place_file": {
        "path": "Asteria_Final.rbxlx",
        "bytes": (ROOT / "Asteria_Final.rbxlx").stat().st_size,
        "total_instances": 84214,
    },
    "luau_scripts": catalog_dir("src", "*.lua"),
    "models_3d": catalog_dir("assets/models"),
    "animations_rbxmx": catalog_dir("assets/animations", "*.rbxmx"),
    "textures_png": catalog_dir("assets/textures", "*.png"),
    "audio_wav": catalog_dir("assets/audio", "*.wav"),
}

out = ROOT / "assets" / "ASSET_MANIFEST.json"
out.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print(f"Wrote {out.relative_to(ROOT)} ({len(manifest['luau_scripts'])} scripts, {len(manifest['models_3d'])} model files, {len(manifest['animations_rbxmx'])} animations, {len(manifest['textures_png'])} textures, {len(manifest['audio_wav'])} audio files).")
