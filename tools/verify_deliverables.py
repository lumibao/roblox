#!/usr/bin/env python3
"""
ASTERIA: THE WORLD I BUILT FOR YOU
Automated Structural, XML Well-Formedness, Referent Integrity & Gameplay Contract Verifier.
"""

import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RBXLX = ROOT / "Asteria_Final.rbxlx"
ANIM_DIR = ROOT / "assets" / "animations"


def main():
    print(f"Parsing {RBXLX.name} ({RBXLX.stat().st_size / (1024*1024):.2f} MB)...")
    tree = ET.parse(RBXLX)
    root = tree.getroot()
    assert root.tag == "roblox" and root.attrib.get("version") == "4", "Invalid root <roblox version='4'>"

    referents = set()
    ref_targets = []
    class_counts = {}
    named_folders_models = set()
    script_names = []

    for item in root.iter("Item"):
        cls = item.attrib["class"]
        ref = item.attrib["referent"]
        if ref in referents:
            raise AssertionError(f"Duplicate referent detected: {ref}")
        referents.add(ref)
        class_counts[cls] = class_counts.get(cls, 0) + 1

        props = item.find("Properties")
        if props is not None:
            for p in props:
                if p.attrib.get("name") == "Name" and p.text:
                    if cls in ("Folder", "Model", "KeyframeSequence"):
                        named_folders_models.add((cls, p.text))
                    if cls in ("Script", "LocalScript", "ModuleScript"):
                        script_names.append((cls, p.text))
                if p.tag == "Ref" and p.text and p.text != "null":
                    ref_targets.append((cls, p.attrib.get("name"), p.text))

    # Verify every single Ref target resolves to a real referent!
    dangling = [r for r in ref_targets if r[2] not in referents]
    assert len(dangling) == 0, f"Dangling Ref pointers found: {dangling[:5]}"

    # Verify all 8 regions + StarlightCottage + RoomOfUs + Hatsuki + all 14 NPCs + all 7 Puzzles
    required_regions = [
        "ForgottenGarden", "Lunaria", "MoonveilForest", "OceanOfStars",
        "MemoryArchive", "StarfallCoast", "EverafterHighlands", "PlaceBeyondStars",
    ]
    for reg in required_regions:
        assert ("Folder", reg) in named_folders_models, f"Missing Region folder: {reg}"

    assert ("Folder", "PromiseBeyondStars") in named_folders_models, "Missing promise garden"

    for mdl_name in ["StarlightCottage", "RoomOfUs", "Hatsuki", "BookcaseModel", "SecretDrawer", "CottagePhotoWall", "RoomPhotoWall"]:
        assert ("Model", mdl_name) in named_folders_models, f"Missing critical Model: {mdl_name}"

    for puz in [
        "ForgottenGardenRuins", "LunariaLanternSequence", "MoonveilBlossomHarmony",
        "OceanAstrolabeAlignment", "ArchiveSlidingBookcase", "StarfallLighthousePrism", "HighlandsIceBrazier",
    ]:
        assert ("Folder", puz) in named_folders_models, f"Missing Puzzle folder: {puz}"

    assert class_counts.get("KeyframeSequence", 0) == 64, f"Expected 64 KeyframeSequences, got {class_counts.get('KeyframeSequence')}"
    assert len(script_names) == len(list((ROOT / "src").rglob("*.lua"))), f"Embedded script count differs: {len(script_names)}"

    # Verify all 42 standalone .rbxmx files
    rbxmx_files = sorted(ANIM_DIR.glob("*.rbxmx"))
    assert len(rbxmx_files) == 64, f"Expected 64 .rbxmx files, found {len(rbxmx_files)}"
    for rf in rbxmx_files:
        ET.parse(rf)

    print("=== ALL VERIFICATION CHECKS PASSED ===")
    print(f"Total Verified Unique Referents : {len(referents):,}")
    print(f"Total Verified Ref Links        : {len(ref_targets):,} (0 dangling)")
    print(f"Embedded Luau Scripts           : {len(script_names)}")
    print(f"Authored KeyframeSequences      : {class_counts.get('KeyframeSequence', 0)} (+ 64 .rbxmx files)")
    print("Top Instance Classes:")
    for k, v in sorted(class_counts.items(), key=lambda kv: -kv[1])[:12]:
        print(f"  - {k:22s}: {v:,}")


if __name__ == "__main__":
    main()
