#!/usr/bin/env python3
"""Packs the project into MuseumOfUs_Source_Package.zip.

    python3 tools/make_source_zip.py

The zip is the artefact somebody else can rebuild from: sources, tools, docs,
assets and the place file itself. It deliberately excludes python caches, the
virtual environment and anything the ignore file drops.
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))


import pathlib
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "MuseumOfUs_Source_Package.zip"
INCLUDE = ["README.md", "default.project.json", "MuseumOfUs.rbxlx", "src", "tools",
           "docs", "assets"]
SKIP_DIRS = {"__pycache__", ".venv", ".git"}
SKIP_SUFFIX = {".pyc", ".pyo"}


def main():
    files = []
    for entry in INCLUDE:
        path = ROOT / entry
        if not path.exists():
            print("missing, skipped: {}".format(entry))
            continue
        if path.is_file():
            files.append(path)
            continue
        for child in sorted(path.rglob("*")):
            if not child.is_file():
                continue
            if any(part in SKIP_DIRS for part in child.parts):
                continue
            if child.suffix in SKIP_SUFFIX:
                continue
            files.append(child)

    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in files:
            archive.write(path, path.relative_to(ROOT).as_posix())

    size = OUT.stat().st_size / (1024.0 * 1024.0)
    print("wrote {} ({} files, {:.2f} MB)".format(
        OUT.relative_to(ROOT), len(files), size))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
