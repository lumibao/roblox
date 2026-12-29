#!/usr/bin/env python3
"""Render a top-down plan of every region in the built place.

This is a layout QA aid, not a renderer: it reads part CFrame/size straight out
of the .rbxlx and draws each region to scale, with rigs, prompts, camera markers
and arrival points labelled. It is the fastest way to notice a prop that is
standing in the wrong place, a gate that overlaps the title arch, or a camera
marker buried inside a wall without opening Studio.

    python3 tools/render_plan.py            # writes docs/world_plan.png
    python3 tools/render_plan.py --out /tmp/plan.png
    python3 tools/render_plan.py --region Hub   # single region, large

Requires matplotlib (pip install matplotlib).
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
DEFAULT_PLACE = ROOT / "ThreeYears_A_Thousand_Memories.rbxlx"
DEFAULT_OUT = ROOT / "docs" / "world_plan.png"

# (label, centre x, half extent in x, half extent in z)
REGIONS = [
    ("Hub", 0, 115, 115),
    ("Chapter1_School", 700, 175, 175),
    ("Chapter2_Street", 1400, 165, 165),
    ("Chapter3_Feb25", 2100, 160, 160),
    ("Chapter4_Museum", 2800, 130, 130),
    ("Chapter5_Rain", 3500, 165, 165),
    ("Chapter6_Night", 4200, 165, 165),
    ("Chapter7_Gallery", 4900, 125, 125),
    ("Chapter8_Garden", 5600, 175, 175),
]

MARKER_PREFIXES = ("CAM_", "LOOK_", "Arrive_", "Rig_", "Gate_", "Memory_",
                   "Letter_", "Journal_", "Return_", "Calendar_")


def _properties(item):
    found = {}
    for block in item.findall("Properties"):
        for prop in block:
            found[prop.get("name")] = prop
    return found


def _parts(tree_root):
    parts = []

    def walk(item):
        props = _properties(item)
        name = props["Name"].text if "Name" in props else "?"
        class_name = item.get("class")
        if class_name in ("Part", "WedgePart") and "CFrame" in props and "size" in props:
            cframe = props["CFrame"]

            def value(key):
                node = cframe.find(key)
                return float(node.text) if node is not None else 0.0

            yaw = math.atan2(value("R02"), value("R22"))
            colour = int(props["Color3uint8"].text) if "Color3uint8" in props else 0xFFCFCFCF
            parts.append({
                "name": name,
                "x": value("X"),
                "y": value("Y"),
                "z": value("Z"),
                "yaw": yaw,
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

    for service in tree_root.findall("Item"):
        walk(service)
    return parts


def draw_region(ax, parts, label, cx, hx, hz):
    inside = [p for p in parts
              if abs(p["x"] - cx) <= hx and abs(p["z"]) <= hz
              and p["transparency"] < 0.95]
    # Tall stuff last, so a tower does not hide the plaza under it.
    for part in sorted(inside, key=lambda p: p["y"]):
        if abs(math.cos(part["yaw"])) > 0.5:
            width, depth = part["sx"], part["sz"]
        else:
            width, depth = part["sz"], part["sx"]
        ax.add_patch(Rectangle((part["x"] - width / 2.0, part["z"] - depth / 2.0),
                               width, depth, facecolor=part["colour"],
                               edgecolor="none", alpha=min(1.0, 0.45 + part["y"] * 0.12)))

    for part in parts:
        if abs(part["x"] - cx) > hx or abs(part["z"]) > hz:
            continue
        if not part["name"].startswith(MARKER_PREFIXES):
            continue
        is_rig = part["name"].startswith("Rig_")
        ax.plot(part["x"], part["z"], marker="x" if not is_rig else "o",
                color="magenta" if is_rig else "black", markersize=6 if is_rig else 4)
        text = part["name"].replace("Rig_", "").replace("Memory_", "M:")
        ax.annotate(text, (part["x"], part["z"]), fontsize=5)

    ax.set_xlim(cx - hx, cx + hx)
    ax.set_ylim(-hz, hz)
    ax.set_aspect("equal")
    ax.grid(alpha=0.15)
    ax.set_title("{}  ({} parts)".format(label, len(inside)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--place", default=str(DEFAULT_PLACE))
    parser.add_argument("--out", default=str(DEFAULT_OUT))
    parser.add_argument("--region", help="render one region by label, larger")
    args = parser.parse_args()

    place = pathlib.Path(args.place)
    if not place.exists():
        print("place not found: {}\nrun tools/build_place.py first".format(place))
        return 1

    parts = _parts(ET.parse(str(place)).getroot())
    print("parsed {} parts from {}".format(len(parts), place.name))

    out = pathlib.Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)

    if args.region:
        chosen = [r for r in REGIONS if r[0].lower() == args.region.lower()]
        if not chosen:
            print("unknown region; choose one of: {}".format(", ".join(r[0] for r in REGIONS)))
            return 1
        label, cx, hx, hz = chosen[0]
        figure, axis = plt.subplots(figsize=(13, 13))
        draw_region(axis, parts, label, cx, hx, hz)
    else:
        figure, axes = plt.subplots(3, 3, figsize=(20, 20))
        for axis, region in zip(axes.ravel(), REGIONS):
            draw_region(axis, parts, *region)
        figure.suptitle("THREE YEARS, A THOUSAND MEMORIES - world plan (top down, Z is up the page)",
                        fontsize=14)

    figure.tight_layout()
    figure.savefig(str(out), dpi=80)
    print("wrote {}".format(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
