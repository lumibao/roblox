#!/usr/bin/env python3
"""Packages the OPEN LATE sources (not the built place) for review or transfer.

    python3 tools/make_source_zip.py
    -> open_late/OpenLate_Source_Package.zip
"""

import pathlib
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "OpenLate_Source_Package.zip"
INCLUDE_DIRS = ("src", "tools", "docs")
INCLUDE_FILES = ("README.md",)


def main():
    files = []
    for directory in INCLUDE_DIRS:
        for path in sorted((ROOT / directory).rglob("*")):
            if path.is_file() and "__pycache__" not in path.parts:
                files.append(path)
    for name in INCLUDE_FILES:
        candidate = ROOT / name
        if candidate.exists():
            files.append(candidate)

    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in files:
            archive.write(path, path.relative_to(ROOT).as_posix())

    size_mb = OUT.stat().st_size / (1024 * 1024)
    print("Wrote {} — {} files, {:.2f} MB".format(OUT.name, len(files), size_mb))


if __name__ == "__main__":
    main()
