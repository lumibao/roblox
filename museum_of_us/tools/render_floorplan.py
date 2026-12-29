#!/usr/bin/env python3
"""Draw a top-down floor plan of the built museum.

Not a renderer: it reads CFrame/size straight out of MuseumOfUs.rbxlx and draws
each part to scale, then marks exhibits with an arrow along the face the
photograph is on. That arrow is the fastest way to catch a frame hung backwards
without opening Studio.

    python3 tools/render_floorplan.py
    python3 tools/render_floorplan.py --zoom

Requires matplotlib.
"""

import argparse
import math
import pathlib
import sys
import xml.etree.ElementTree as ET

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
PLACE = ROOT / "MuseumOfUs.rbxlx"
DEFAULT_OUT = ROOT / "docs" / "floorplan.png"

FRAME_PREFIXES = ("Frame_", "Empty_")
MARKER_PREFIXES = ("CAM_", "LOOK_", "View_", "Spawn_", "Keepsake_", "Finale_",
                   "Guestbook_", "Catalogue_", "Sculpture_")


def properties(item):
    found = {}
    for block in item.findall("Properties"):
        for prop in block:
            found[prop.get("name")] = prop
    return found


def collect(root):
    parts = []

    def walk(item):
        props = properties(item)
        name = props["Name"].text if "Name" in props else "?"
        if item.get("class") in ("Part", "WedgePart", "SpawnLocation") and "CFrame" in props and "size" in props:
            cframe = props["CFrame"]

            def value(key):
                node = cframe.find(key)
                return float(node.text) if node is not None else 0.0

            colour = int(props["Color3uint8"].text) if "Color3uint8" in props else 0xFFCFCFCF
            parts.append({
                "name": name,
                "x": value("X"),
                "y": value("Y"),
                "z": value("Z"),
                "yaw": math.atan2(value("R02"), value("R22")),
                "r02": value("R02"),
                "r22": value("R22"),
                "sx": float(props["size"].find("X").text),
                "sy": float(props["size"].find("Y").text),
                "sz": float(props["size"].find("Z").text),
                "transparency": float(props["Transparency"].text) if "Transparency" in props else 0.0,
                "colour": ((colour >> 16 & 255) / 255.0,
                           (colour >> 8 & 255) / 255.0,
                           (colour & 255) / 255.0),
            })
        for child in item.findall("Item"):
            walk(child)

    for service in root.findall("Item"):
        walk(service)
    return parts


def draw(ax, parts, xlim, zlim, title, annotate=True):
    inside = [p for p in parts
              if xlim[0] <= p["x"] <= xlim[1] and zlim[0] <= p["z"] <= zlim[1]
              and p["transparency"] < 0.95 and p["sy"] < 200]
    for part in sorted(inside, key=lambda p: p["y"]):
        if abs(math.cos(part["yaw"])) > 0.5:
            width, depth = part["sx"], part["sz"]
        else:
            width, depth = part["sz"], part["sx"]
        ax.add_patch(Rectangle((part["x"] - width / 2.0, part["z"] - depth / 2.0),
                               width, depth, facecolor=part["colour"], edgecolor="none",
                               alpha=min(1.0, 0.45 + max(part["y"], 0) * 0.10)))

    for part in parts:
        if not (xlim[0] <= part["x"] <= xlim[1] and zlim[0] <= part["z"] <= zlim[1]):
            continue
        name = part["name"]
        if name.startswith(FRAME_PREFIXES):
            # the visible face is local +Z; draw an arrow along it
            ax.annotate("", xy=(part["x"] + part["r02"] * 5.0, part["z"] + part["r22"] * 5.0),
                        xytext=(part["x"], part["z"]),
                        arrowprops=dict(arrowstyle="->", color="magenta", lw=1.1))
            if annotate:
                ax.annotate(name.replace("Frame_", "").replace("Empty_", "E:"),
                            (part["x"], part["z"]), fontsize=5, color="magenta")
        elif name.startswith(MARKER_PREFIXES):
            ax.plot(part["x"], part["z"], marker="x", color="black", markersize=3)
            if annotate:
                ax.annotate(name, (part["x"], part["z"]), fontsize=4, color="black")

    ax.set_xlim(*xlim)
    ax.set_ylim(*zlim)
    ax.set_aspect("equal")
    ax.grid(alpha=0.12)
    ax.set_title(title)
    ax.set_xlabel("X")
    ax.set_ylabel("Z")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", default=str(DEFAULT_OUT))
    parser.add_argument("--zoom", action="store_true", help="rotunda and vestibule only")
    args = parser.parse_args()

    if not PLACE.exists():
        print("no place file - run tools/build_place.py first")
        return 1
    parts = collect(ET.parse(str(PLACE)).getroot())
    print("parsed {} parts".format(len(parts)))

    out = pathlib.Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)

    if args.zoom:
        figure, axis = plt.subplots(figsize=(13, 13))
        draw(axis, parts, (-50, 50), (-50, 70), "Entrance hall and rotunda")
    else:
        figure, (axis, zoom) = plt.subplots(1, 2, figsize=(22, 12))
        draw(axis, parts, (-155, 155), (-200, 75), "THE MUSEUM OF US - plan (arrows = reading face)")
        draw(zoom, parts, (-50, 50), (-50, 70), "Rotunda detail")

    figure.tight_layout()
    figure.savefig(str(out), dpi=90)
    print("wrote {}".format(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
