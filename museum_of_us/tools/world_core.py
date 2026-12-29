#!/usr/bin/env python3
"""Open-world primitives for THE MUSEUM OF US.

The museum in `building.py` is a building: orthogonal walls, a fixed plan, one
author. The world outside it is the opposite — districts, roads, weather, things
that sway — so it gets its own vocabulary of pieces.

Rules kept throughout:

* **Nothing is invented about the two of you.** Every sign, plaque and label in
  this file says what a *place* is (bus stop, bakery, trailhead) and never who
  you are or what happened there. Personal text lives in `src/.../World.lua` as
  slots, exactly like the museum's plaques.
* **Geometry is anchored and cheap.** Decor is non-collidable, cast no shadow
  unless it is large, and is built from boxes, balls, wedges and vertical
  cylinders (a Part cylinder runs along X, so a vertical one is rolled 90°).
* **Behaviour is data, not code baked into geometry.** Pieces that need to move
  at play time (foliage in wind, night lights, collectibles that bob, regions
  that trigger a memory) carry one attribute each and the client finds them by
  attribute scan.

Attribute vocabulary (the Lua side depends on these names):

    MoWind        foliage that sways in the wind
    MoNightLight  a light that only burns after dusk
    MoBob         a part that floats and turns slowly
    MoZone        an invisible region that watches for the player
    MoZoneId      which region it is
    MoNpc         a character with dialogue
    MoNpcId       which character it is
    MoDiscovery   a collectible memory object
    MoKey         its key in World.lua
    MoGate        the entrance marker of a district
"""

import math
import random

from rbxlx_core import Node, cf_euler
from museum_core import deg, place, surface_text

# ------------------------------------------------------------------ palette --

ASPHALT = (56, 57, 61)
ASPHALT_LIGHT = (74, 75, 80)
SIDEWALK = (172, 168, 158)
CURB = (136, 132, 124)
GRASS = (86, 122, 64)
GRASS_DARK = (66, 100, 54)
GRASS_DRY = (124, 130, 78)
DIRT = (118, 98, 76)
SAND = (198, 184, 150)
STONE = (152, 148, 140)
STONE_DARK = (108, 106, 100)
BRICK = (142, 86, 66)
BRICK_PALE = (176, 138, 118)
PLASTER = (214, 208, 196)
PLASTER_WARM = (226, 210, 186)
WOOD = (98, 72, 50)
WOOD_DARK = (66, 48, 34)
ROOF = (74, 58, 52)
ROOF_SLATE = (62, 66, 72)
GLASS = (140, 176, 188)
GLASS_DARK = (46, 56, 62)
WATER = (38, 88, 112)
WATER_DEEP = (22, 56, 76)
LEAF = (74, 118, 62)
LEAF_DARK = (52, 92, 48)
LEAF_BLOSSOM = (226, 168, 180)
LEAF_WILLOW = (128, 158, 84)
PINE = (44, 84, 62)
CRYSTAL = (150, 190, 255)
AMBER = (224, 169, 109)
WARM = (255, 214, 150)
NEON_PINK = (232, 120, 166)
NEON_CYAN = (120, 214, 224)
BAKED_LIGHT = (255, 236, 200)

GROUND_Y = 0.0          # every outdoor surface this file makes ends up here
GROUND_THICKNESS = 6.0
ROAD_Y = 0.02


# ------------------------------------------------------------------ helpers --

def cylinder(df, parent, name, size, pos, color, material="SmoothPlastic",
             yaw=0.0, transparency=0.0, can_collide=True, attrs=None,
             reflectance=0.0, cast_shadow=True):
    """A vertical cylinder: a Part cylinder is built along X, so roll it 90°.

    `size` is read as (height, diameter, diameter) for convenience, which is why
    the values are re-ordered before they reach the engine.
    """
    height, a, b = size
    return place(df, parent, name, (height, a, b), pos, yaw=yaw, roll=90.0,
                 color=color, material=material, transparency=transparency,
                 can_collide=can_collide, attrs=attrs, shape="Cylinder",
                 reflectance=reflectance, cast_shadow=cast_shadow)


def sphere(df, parent, name, diameter, pos, color, material="Grass",
           transparency=0.0, can_collide=False, attrs=None, cast_shadow=False,
           reflectance=0.0):
    return place(df, parent, name, (diameter, diameter, diameter), pos,
                 color=color, material=material, shape="Ball",
                 can_collide=can_collide, transparency=transparency,
                 attrs=attrs, cast_shadow=cast_shadow, reflectance=reflectance)


def slab(df, parent, name, cx, cz, sx, sz, color, material="Grass",
         top=GROUND_Y, thickness=GROUND_THICKNESS, can_collide=True,
         attrs=None, transparency=0.0, cast_shadow=False, reflectance=0.0):
    """A ground slab given its centre and size. Everything outdoor starts here."""
    return place(df, parent, name, (sx, thickness, sz),
                 (cx, top - thickness / 2.0, cz), color=color,
                 material=material, can_collide=can_collide, attrs=attrs,
                 transparency=transparency, cast_shadow=cast_shadow,
                 reflectance=reflectance)


def rect_ground(df, parent, name, x0, x1, z0, z1, color, material="Grass",
                top=GROUND_Y, thickness=GROUND_THICKNESS, attrs=None):
    return slab(df, parent, name, (x0 + x1) / 2.0, (z0 + z1) / 2.0,
                abs(x1 - x0), abs(z1 - z0), color, material=material,
                top=top, thickness=thickness, attrs=attrs)


def sign_plate(df, parent, name, text, pos, yaw=0.0, size=(7.0, 1.6, 0.18),
               face=2, canvas=(520, 120), text_color=(240, 230, 206),
               bg=(26, 26, 29), font_ratio=0.5):
    """A board with words on it. Face 2 = the part's Back face (+Z after yaw)."""
    board = place(df, parent, name, size, pos, yaw=yaw, color=bg,
                  material="SmoothPlastic", can_collide=False,
                  cast_shadow=False)
    surface_text(df, board, text, face=face, canvas=canvas,
                 label_name=name + "Text", text_color=text_color, bg=bg,
                 gui_name=name + "Gui", scroll=False)
    return board


# -------------------------------------------------------------------- roads --

def crosswalk(df, parent, name, cx, cz, across, length, yaw=0.0, top=ROAD_Y):
    """Zebra stripes. `across` is the road width, `length` how deep the crossing."""
    stripe_count = max(3, int(across // 4))
    step = across / float(stripe_count)
    for index in range(stripe_count):
        offset = -across / 2.0 + step * (index + 0.5)
        x, z = (cx + offset, cz) if yaw == 0.0 else (cx, cz + offset)
        sx, sz = (step * 0.55, length) if yaw == 0.0 else (length, step * 0.55)
        place(df, parent, "{}S{:02d}".format(name, index + 1), (sx, 0.08, sz),
              (x, top + 0.05, z), color=(228, 228, 224), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)


def streetlamp(df, parent, name, pos, yaw=0.0, height=16.0, style="city",
               light_color=WARM, range_studs=44.0):
    x, _, z = pos
    base = place(df, parent, name + "_Base", (1.6, 1.0, 1.6), (x, 0.5, z),
                 color=STONE_DARK, material="Concrete")
    cylinder(df, parent, name + "_Pole", (height, 0.7, 0.7), (x, height / 2.0 + 0.4, z),
             color=(52, 54, 58), material="Metal")
    ox = math.sin(deg(yaw)) * 1.5
    oz = math.cos(deg(yaw)) * 1.5
    place(df, parent, name + "_Arm", (0.5, 0.5, 3.2),
          (x + ox, height + 0.3, z + oz), yaw=yaw, color=(52, 54, 58), material="Metal")
    head = place(df, parent, name + "_Head", (1.5, 0.7, 2.2),
                 (x + ox * 1.6, height - 0.1, z + oz * 1.6), yaw=yaw,
                 color=(238, 226, 198), material="Neon", transparency=0.05,
                 can_collide=False, attrs={"MoNightLight": True})
    df.point_light(head, light_color, brightness=0.0, range_studs=range_studs,
                   shadows=False, name="LampLight")
    if style == "park":
        place(df, parent, name + "_Banner", (0.12, 2.4, 0.9),
              (x + ox * 1.2, height - 3.2, z + oz * 1.2), yaw=yaw,
              color=NEON_PINK, material="Fabric", can_collide=False)
    base.props.append(df.xml_float("Transparency", 0.0))
    return head


def road(df, parent, name, a, b, width=20.0, sidewalk=6.0, lamps_every=46.0,
         dashes=True, sidewalk_color=SIDEWALK, asphalt=ASPHALT):
    """A straight road between two points on one axis, with kerbs and trees of light.

    Roads are axis-aligned on purpose: the map stays readable, pathfinding stays
    cheap and a player can always tell which way is "back to the museum".
    """
    ax, az = a
    bx, bz = b
    horizontal = abs(bx - ax) >= abs(bz - az)
    length = abs(bx - ax) + abs(bz - az) if horizontal else abs(bz - az) + abs(bx - ax)
    cx, cz = (ax + bx) / 2.0, (az + bz) / 2.0
    sx, sz = (length, width) if horizontal else (width, length)
    place(df, parent, name + "_Asphalt", (sx, 0.5, sz), (cx, -0.25, cz),
          color=asphalt, material="Asphalt", can_collide=True, cast_shadow=False)
    # sidewalks, one each side, flush with the road
    walk = (length, sidewalk) if horizontal else (sidewalk, length)
    for side in (-1, 1):
        offset = side * (width / 2.0 + sidewalk / 2.0)
        px, pz = (cx, cz + offset) if horizontal else (cx + offset, cz)
        place(df, parent, "{}_Walk{}".format(name, "A" if side < 0 else "B"),
              (walk[0], 0.44, walk[1]), (px, 0.08, pz), color=sidewalk_color,
              material="Concrete", can_collide=True, cast_shadow=False)
        # kerb strip along the road edge
        kx, kz = (cx, cz + side * (width / 2.0 + 0.15)) if horizontal else (cx + side * (width / 2.0 + 0.15), cz)
        place(df, parent, "{}_Kerb{}".format(name, "A" if side < 0 else "B"),
              (length, 0.5, 0.3) if horizontal else (0.3, 0.5, length),
              (kx, 0.02, kz), color=CURB, material="Concrete",
              can_collide=False, cast_shadow=False)

    if dashes:
        count = int(length // 18)
        for index in range(count):
            t = (index + 0.5) / max(1, count)
            dx = ax + (bx - ax) * t
            dz = az + (bz - az) * t
            place(df, parent, "{}_Dash{:02d}".format(name, index + 1),
                  (3.2, 0.06, 0.5) if horizontal else (0.5, 0.06, 3.2),
                  (dx, ROAD_Y + 0.03, dz), color=(226, 222, 206),
                  material="SmoothPlastic", can_collide=False, cast_shadow=False)

    if lamps_every > 0:
        count = max(1, int(length // lamps_every))
        for index in range(count + 1):
            t = index / float(max(1, count))
            dx = ax + (bx - ax) * t
            dz = az + (bz - az) * t
            side = -1 if index % 2 == 0 else 1
            if horizontal:
                pos = (dx, 0.0, dz + side * (width / 2.0 + sidewalk * 0.5))
                yaw = 180.0 if side > 0 else 0.0
            else:
                pos = (dx + side * (width / 2.0 + sidewalk * 0.5), 0.0, dz)
                yaw = 90.0 if side < 0 else -90.0
            streetlamp(df, parent, "{}_Lamp{:02d}".format(name, index + 1), pos, yaw=yaw)
    return cx, cz


def trail(df, parent, name, a, b, width=7.0, color=DIRT, lamp_every=0.0,
          stones=True):
    """A walking path: softer edges than a road, stepping stones, no kerbs."""
    ax, az = a
    bx, bz = b
    horizontal = abs(bx - ax) >= abs(bz - az)
    length = abs(bx - ax) + abs(bz - az) if horizontal else abs(bz - az) + abs(bx - ax)
    cx, cz = (ax + bx) / 2.0, (az + bz) / 2.0
    sx, sz = (length, width) if horizontal else (width, length)
    place(df, parent, name + "_Bed", (sx, 0.36, sz), (cx, 0.06, cz),
          color=color, material="Ground", can_collide=True, cast_shadow=False)
    if stones:
        count = max(2, int(length // 9))
        for index in range(count):
            t = (index + 0.5) / count
            dx = ax + (bx - ax) * t
            dz = az + (bz - az) * t
            place(df, parent, "{}_Stone{:02d}".format(name, index + 1),
                  (2.6, 0.12, 2.2) if horizontal else (2.2, 0.12, 2.6),
                  (dx, 0.24, dz), yaw=(index * 17) % 40 - 20,
                  color=STONE, material="Slate", can_collide=False,
                  cast_shadow=False)
    if lamp_every > 0:
        count = max(1, int(length // lamp_every))
        for index in range(count + 1):
            t = index / float(max(1, count))
            dx = ax + (bx - ax) * t
            dz = az + (bz - az) * t
            side = -1 if index % 2 == 0 else 1
            offset = width / 2.0 + 2.4
            pos = (dx, 0.0, dz + side * offset) if horizontal else (dx + side * offset, 0.0, dz)
            streetlamp(df, parent, "{}_Lamp{:02d}".format(name, index + 1), pos,
                       yaw=0.0 if horizontal else 90.0, height=12.0, style="park")
    return cx, cz


def bridge(df, parent, name, cx, cz, length, width=24.0, yaw=0.0, deck_top=0.6,
           water_y=-3.0, style="stone"):
    """A span over the river: deck, railings, arches, lamps at both ends."""
    horizontal = yaw % 180.0 == 0.0
    sx, sz = (length, width) if horizontal else (width, length)
    deck = place(df, parent, name + "_Deck", (sx, 0.8, sz), (cx, deck_top - 0.4, cz),
                 color=STONE if style == "stone" else WOOD, material="Slate",
                 reflectance=0.05)
    for side in (-1, 1):
        offset = side * (width / 2.0 - 0.6)
        px, pz = (cx, cz + offset) if horizontal else (cx + offset, cz)
        place(df, parent, "{}_Rail{}".format(name, "A" if side < 0 else "B"),
              (length, 0.35, 0.35) if horizontal else (0.35, 0.35, length),
              (px, deck_top + 4.2, pz), color=STONE_DARK, material="Metal")
        posts = max(2, int(length // 8))
        for index in range(posts + 1):
            t = index / float(posts)
            dx = cx - length / 2.0 + length * t if horizontal else px
            dz = cz if horizontal else cz - length / 2.0 + length * t
            place(df, parent, "{}_Post{}{:02d}".format(name, "A" if side < 0 else "B", index + 1),
                  (0.5, 4.4, 0.5), (dx, deck_top + 2.2, dz), color=STONE_DARK,
                  material="Metal", can_collide=False, cast_shadow=False)
    arches = max(1, int(length // 40))
    for index in range(arches):
        t = (index + 0.5) / arches
        dx = cx - length / 2.0 + length * t if horizontal else cx
        dz = cz if horizontal else cz - length / 2.0 + length * t
        place(df, parent, "{}_Arch{:02d}".format(name, index + 1),
              (6.0, 6.0, width) if horizontal else (width, 6.0, 6.0),
              (dx, (deck_top + water_y) / 2.0, dz), color=STONE,
              material="Slate", can_collide=False, cast_shadow=False,
              shape="Cylinder", transparency=0.0)
    for end in (-1, 1):
        px = cx + (end * (length / 2.0 + 3.0) if horizontal else 0.0)
        pz = cz + (0.0 if horizontal else end * (length / 2.0 + 3.0))
        for side in (-1, 1):
            ox = 0.0 if horizontal else side * (width / 2.0)
            oz = side * (width / 2.0) if horizontal else 0.0
            streetlamp(df, parent, "{}_Lamp{}{}".format(name, "A" if end < 0 else "B",
                                                        "A" if side < 0 else "B"),
                       (px + ox, 0.0, pz + oz), yaw=0.0, height=13.0, style="park")
    return deck


def water(df, parent, name, cx, cz, sx, sz, y=-1.0, color=WATER, deep=WATER_DEEP):
    """Still water. Two layers: a deep bed and a glassy surface for the reflection."""
    slab(df, parent, name + "_Bed", cx, cz, sx, sz, deep, material="Mud",
         top=y - 2.4, thickness=1.0, can_collide=True, cast_shadow=False)
    surface = place(df, parent, name + "_Surface", (sx, 0.2, sz), (cx, y, cz),
                    color=color, material="Glass", transparency=0.25,
                    can_collide=False, cast_shadow=False, reflectance=0.55,
                    attrs={"MoSurface": "Water"})
    return surface


# --------------------------------------------------------------- vegetation --

def tree(df, parent, name, pos, kind="broadleaf", scale=1.0, seed=0, sway=True):
    """One tree: trunk, branches, foliage. Foliage carries MoWind so the client
    can sway it without asking the server anything."""
    rng = random.Random(seed)
    x, _, z = pos
    leaf_attr = {"MoWind": True} if sway else None
    trunk_h = 14.0 * scale
    trunk_w = 2.2 * scale
    cylinder(df, parent, name + "_Trunk", (trunk_h, trunk_w, trunk_w),
             (x, trunk_h / 2.0, z), color=WOOD_DARK if kind != "blossom" else (86, 62, 50),
             material="Wood")

    if kind == "pine":
        for index in range(3):
            w = (11.0 - index * 3.0) * scale
            h = 5.0 * scale
            y = trunk_h * 0.45 + index * h * 0.8
            place(df, parent, "{}_Tier{}".format(name, index + 1), (w, h, w),
                  (x, y, z), yaw=rng.uniform(0, 30), color=PINE,
                  material="Grass", shape="Wedge", can_collide=False,
                  cast_shadow=False, attrs=leaf_attr)
        return

    if kind == "crystal":
        for index in range(4):
            h = (10.0 + rng.uniform(-2, 4)) * scale
            w = (2.4 + rng.uniform(0, 1.6)) * scale
            ox = rng.uniform(-2.2, 2.2) * scale
            oz = rng.uniform(-2.2, 2.2) * scale
            shard = cylinder(df, parent, "{}_Shard{}".format(name, index + 1),
                             (h, w, w), (x + ox, trunk_h * 0.5 + h / 2.0, z + oz),
                             color=CRYSTAL, material="Neon",
                             transparency=0.25, attrs=leaf_attr)
            shard.props.append(df.xml_float("Reflectance", 0.2))
            if index == 0:
                df.point_light(shard, (150, 196, 255), brightness=0.0,
                               range_studs=26.0, name="CrystalLight")
                shard.props.append(df.xml_bool("MoAttrPlaceholder", False))
        return

    if kind == "willow":
        canopy_y = trunk_h * 0.92
        sphere(df, parent, name + "_Canopy", 13.0 * scale, (x, canopy_y, z),
               LEAF_WILLOW, material="Grass", attrs=leaf_attr)
        for index in range(6):
            angle = index * 60.0 + rng.uniform(-12, 12)
            rad = deg(angle)
            ox = math.cos(rad) * 5.2 * scale
            oz = math.sin(rad) * 5.2 * scale
            place(df, parent, "{}_Frond{}".format(name, index + 1),
                  (1.2 * scale, 9.0 * scale, 1.2 * scale),
                  (x + ox, canopy_y - 4.4 * scale, z + oz), yaw=angle,
                  color=LEAF_WILLOW, material="Grass", can_collide=False,
                  cast_shadow=False, attrs=leaf_attr)
        return

    if kind == "palm":
        for index in range(7):
            angle = index * (360.0 / 7.0) + rng.uniform(-8, 8)
            rad = deg(angle)
            place(df, parent, "{}_Frond{}".format(name, index + 1),
                  (10.0 * scale, 0.6, 2.6 * scale),
                  (x + math.cos(rad) * 4.6 * scale, trunk_h + 0.5,
                   z + math.sin(rad) * 4.6 * scale), yaw=-angle,
                  color=LEAF, material="Grass", can_collide=False,
                  cast_shadow=False, attrs=leaf_attr)
        return

    # broadleaf / blossom: three or four overlapping crowns
    crown = LEAF_BLOSSOM if kind == "blossom" else (LEAF if rng.random() > 0.4 else LEAF_DARK)
    clusters = 3 if kind == "blossom" else 4
    for index in range(clusters):
        angle = rng.uniform(0, 360)
        rad = deg(angle)
        radius = rng.uniform(0.0, 3.4) * scale
        size = rng.uniform(7.0, 10.5) * scale
        sphere(df, parent, "{}_Crown{}".format(name, index + 1), size,
               (x + math.cos(rad) * radius, trunk_h + rng.uniform(-1.0, 2.4) * scale,
                z + math.sin(rad) * radius),
               crown, material="Grass", attrs=leaf_attr)
    if kind == "blossom":
        for index in range(3):
            place(df, parent, "{}_Petal{}".format(name, index + 1), (0.4, 0.4, 0.4),
                  (x + rng.uniform(-4, 4), rng.uniform(0.6, 2.0), z + rng.uniform(-4, 4)),
                  color=LEAF_BLOSSOM, material="SmoothPlastic", shape="Ball",
                  can_collide=False, cast_shadow=False)


def bush(df, parent, name, pos, size=3.4, color=LEAF_DARK, sway=True):
    x, _, z = pos
    sphere(df, parent, name, size, (x, size / 2.0, z), color, material="Grass",
           attrs={"MoWind": True} if sway else None)


def flowerbed(df, parent, name, cx, cz, sx, sz, seed=0):
    """A bed of flowers: the soil, then colour in small pieces, not a carpet."""
    rng = random.Random(seed)
    slab(df, parent, name + "_Soil", cx, cz, sx, sz, (78, 62, 48), material="Ground",
         top=0.35, thickness=1.4, can_collide=False, cast_shadow=False)
    colours = [(228, 196, 120), (232, 150, 172), (196, 210, 240), (238, 238, 228)]
    count = max(6, int(sx * sz / 34))
    for index in range(count):
        px = cx + rng.uniform(-sx / 2.0 + 0.6, sx / 2.0 - 0.6)
        pz = cz + rng.uniform(-sz / 2.0 + 0.6, sz / 2.0 - 0.6)
        place(df, parent, "{}_Bloom{:02d}".format(name, index + 1), (0.9, 1.5, 0.9),
              (px, 1.0, pz), color=rng.choice(colours), material="Grass",
              can_collide=False, cast_shadow=False)


def hedge(df, parent, name, cx, cz, sx, sz, height=4.5):
    place(df, parent, name, (sx, height, sz), (cx, height / 2.0, cz),
          color=LEAF_DARK, material="Grass", attrs={"MoWind": True})


def fence(df, parent, name, a, b, height=4.0, style="picket", color=(232, 228, 216)):
    ax, az = a
    bx, bz = b
    horizontal = abs(bx - ax) >= abs(bz - az)
    length = abs(bx - ax) + abs(bz - az)
    cx, cz = (ax + bx) / 2.0, (az + bz) / 2.0
    if style == "hedge":
        hedge(df, parent, name + "_Hedge", cx, cz,
              length if horizontal else 2.6, 2.6 if horizontal else length, height=height)
        return
    posts = max(1, int(length // 10))
    for index in range(posts + 1):
        t = index / float(posts)
        px = ax + (bx - ax) * t
        pz = az + (bz - az) * t
        place(df, parent, "{}_Post{:02d}".format(name, index + 1),
              (0.6, height, 0.6), (px, height / 2.0, pz), color=color,
              material="Wood", can_collide=False, cast_shadow=False)
    for level, ratio in (("Low", 0.35), ("High", 0.72)):
        place(df, parent, "{}_Rail{}".format(name, level),
              (length, 0.35, 0.25) if horizontal else (0.25, 0.35, length),
              (cx, height * ratio, cz), color=color, material="Wood",
              can_collide=style == "iron", cast_shadow=False)


def railing(df, parent, name, a, b, height=4.5, color=STONE_DARK):
    ax, az = a
    bx, bz = b
    horizontal = abs(bx - ax) >= abs(bz - az)
    length = abs(bx - ax) + abs(bz - az)
    cx, cz = (ax + bx) / 2.0, (az + bz) / 2.0
    place(df, parent, name + "_Top", (length, 0.3, 0.3) if horizontal else (0.3, 0.3, length),
          (cx, height, cz), color=color, material="Metal", cast_shadow=False)
    posts = max(1, int(length // 9))
    for index in range(posts + 1):
        t = index / float(posts)
        px = ax + (bx - ax) * t
        pz = az + (bz - az) * t
        place(df, parent, "{}_Post{:02d}".format(name, index + 1), (0.35, height, 0.35),
              (px, height / 2.0, pz), color=color, material="Metal",
              can_collide=False, cast_shadow=False)


def rock(df, parent, name, pos, size=4.0, seed=0):
    rng = random.Random(seed)
    x, _, z = pos
    place(df, parent, name, (size, size * rng.uniform(0.5, 0.9), size * rng.uniform(0.7, 1.2)),
          (x, size * 0.25, z), yaw=rng.uniform(0, 360), color=STONE_DARK,
          material="Rock", can_collide=True, cast_shadow=True)


# ------------------------------------------------------------------ street --

def bench(df, parent, name, pos, yaw=0.0, length=8.0, style="park"):
    x, _, z = pos
    slat = WOOD if style == "park" else (120, 104, 92)
    place(df, parent, name + "_Seat", (length, 0.5, 2.6), (x, 1.6, z), yaw=yaw,
          color=slat, material="WoodPlanks")
    ox = math.sin(deg(yaw)) * 1.5
    oz = math.cos(deg(yaw)) * 1.5
    place(df, parent, name + "_Back", (length, 2.0, 0.4), (x - ox, 2.7, z - oz),
          yaw=yaw, color=slat, material="WoodPlanks")
    for side in (-1, 1):
        lx = math.cos(deg(yaw)) * side * (length / 2.0 - 1.0)
        lz = -math.sin(deg(yaw)) * side * (length / 2.0 - 1.0)
        place(df, parent, "{}_Leg{}".format(name, "A" if side < 0 else "B"),
              (0.6, 1.6, 2.0), (x + lx, 0.8, z + lz), yaw=yaw, color=STONE_DARK,
              material="Metal", cast_shadow=False)
    if style == "park":
        place(df, parent, name + "_Plaque", (2.6, 0.5, 0.12),
              (x - math.sin(deg(yaw)) * 1.05, 2.0, z - math.cos(deg(yaw)) * 1.05),
              yaw=yaw, color=(150, 128, 60), material="Metal", can_collide=False,
              cast_shadow=False, attrs={"MoBenchPlaque": True})


def bin_(df, parent, name, pos, yaw=0.0):
    x, _, z = pos
    cylinder(df, parent, name, (3.2, 1.8, 1.8), (x, 1.6, z), color=(58, 62, 58),
             material="Metal", yaw=yaw)
    place(df, parent, name + "_Lid", (2.1, 0.25, 2.1), (x, 3.3, z), yaw=yaw,
          color=(44, 48, 44), material="Metal", can_collide=False, cast_shadow=False)


def bus_stop(df, parent, name, x, z, yaw=0.0):
    """Shelter, bench, timetable and a lit sign — the smallest complete street."""
    pos = (x, 0.0, z)
    place(df, parent, name + "_Back", (10.0, 8.0, 0.4), (x, 4.0, z + 2.2), yaw=yaw,
          color=GLASS_DARK, material="Glass", transparency=0.35)
    place(df, parent, name + "_Roof", (11.0, 0.4, 4.6), (x, 8.2, z), yaw=yaw,
          color=(72, 76, 74), material="Metal")
    for side in (-1, 1):
        lx = math.cos(deg(yaw)) * side * 5.0
        lz = -math.sin(deg(yaw)) * side * 5.0
        place(df, parent, "{}_Post{}".format(name, "A" if side < 0 else "B"),
              (0.4, 8.2, 0.4), (x + lx, 4.1, z + lz), yaw=yaw,
              color=(72, 76, 74), material="Metal", can_collide=False,
              cast_shadow=False)
    bench(df, parent, name + "_Seat", (x, 0.0, z + 0.6), yaw=yaw, length=6.0)
    sign_plate(df, parent, name + "_Sign", "BUS  ·  CITY LINE", (x + 4.6, 6.6, z + 2.0),
               yaw=yaw, size=(3.6, 1.0, 0.14), canvas=(360, 100),
               text_color=NEON_CYAN, bg=(20, 24, 26))
    lamp = place(df, parent, name + "_Light", (2.2, 0.3, 2.2), (x, 7.9, z),
                 color=(240, 232, 210), material="Neon", can_collide=False,
                 cast_shadow=False, attrs={"MoNightLight": True})
    df.point_light(lamp, WARM, brightness=0.0, range_studs=22.0, name="ShelterLight")


def mailbox(df, parent, name, pos, yaw=0.0):
    x, _, z = pos
    cylinder(df, parent, name + "_Post", (4.0, 0.4, 0.4), (x, 2.0, z), color=WOOD_DARK,
             material="Wood")
    place(df, parent, name + "_Box", (1.4, 1.6, 1.0), (x, 4.6, z), yaw=yaw,
          color=(58, 92, 70), material="Metal")
    place(df, parent, name + "_Flag", (0.1, 1.0, 0.5), (x + 0.8, 5.2, z + 0.3),
          yaw=yaw, color=(196, 74, 66), material="SmoothPlastic",
          can_collide=False, cast_shadow=False)


def hydrant(df, parent, name, pos):
    x, _, z = pos
    cylinder(df, parent, name, (3.0, 1.2, 1.2), (x, 1.5, z), color=(178, 62, 54),
             material="Metal")
    place(df, parent, name + "_Cap", (1.4, 0.4, 1.4), (x, 3.1, z), color=(178, 62, 54),
          material="Metal", can_collide=False, cast_shadow=False)


def traffic_light(df, parent, name, pos, yaw=0.0):
    x, _, z = pos
    cylinder(df, parent, name + "_Pole", (14.0, 0.6, 0.6), (x, 7.0, z),
             color=(48, 52, 56), material="Metal")
    place(df, parent, name + "_Arm", (0.5, 0.5, 7.0),
          (x + math.sin(deg(yaw)) * 3.4, 13.6, z + math.cos(deg(yaw)) * 3.4),
          yaw=yaw, color=(48, 52, 56), material="Metal")
    head = place(df, parent, name + "_Head", (0.8, 3.0, 1.2),
                 (x + math.sin(deg(yaw)) * 6.6, 12.4, z + math.cos(deg(yaw)) * 6.6),
                 yaw=yaw, color=(28, 30, 32), material="Metal", can_collide=False,
                 cast_shadow=False)
    for index, colour in enumerate(((208, 70, 60), (222, 190, 90), (96, 190, 120))):
        place(df, parent, "{}_{}".format(name, ("Red", "Amber", "Green")[index]),
              (0.3, 0.7, 0.7),
              (x + math.sin(deg(yaw)) * 6.6, 13.4 - index * 0.95,
               z + math.cos(deg(yaw)) * 6.6 + math.cos(deg(yaw)) * 0.0),
              yaw=yaw, color=colour, material="Neon", can_collide=False,
              cast_shadow=False, attrs={"MoNightLight": False})
    return head


def street_sign(df, parent, name, pos, yaw=0.0):
    x, _, z = pos
    cylinder(df, parent, name + "_Post", (11.0, 0.4, 0.4), (x, 5.5, z),
             color=(58, 62, 66), material="Metal")
    sign_plate(df, parent, name + "_Plate", "", (x, 9.6, z), yaw=yaw,
               size=(4.2, 1.2, 0.12), canvas=(320, 90), text_color=(230, 236, 232),
               bg=(38, 74, 60))


# ----------------------------------------------------------------- landmark --

def fountain(df, parent, name, cx, cz, radius=18.0, y=0.0, water_color=WATER):
    """Basin, water, pedestal, tiers and a light in the middle."""
    from museum_core import disc_slab
    disc_slab(df, parent, name + "_Kerb", radius - 1.4, radius, 24, y + 0.9, 1.8,
              STONE, "Slate")
    slab(df, parent, name + "_Basin", cx, cz, radius * 2.0 - 2.6, radius * 2.0 - 2.6,
         (86, 84, 80), material="Slate", top=y + 0.9, thickness=1.8,
         can_collide=True, cast_shadow=False)
    place(df, parent, name + "_Water", (radius * 2.0 - 3.4, 0.3, radius * 2.0 - 3.4),
          (cx, y + 1.2, cz), color=water_color, material="Glass", transparency=0.25,
          can_collide=False, cast_shadow=False, reflectance=0.5,
          attrs={"MoSurface": "Water"})
    cylinder(df, parent, name + "_Pedestal", (5.0, 4.4, 4.4), (cx, y + 3.4, cz),
             color=STONE, material="Slate")
    place(df, parent, name + "_Bowl", (10.0, 0.8, 10.0), (cx, y + 6.2, cz),
          color=STONE, material="Slate", can_collide=False, cast_shadow=False)
    jet = place(df, parent, name + "_Jet", (1.4, 7.0, 1.4), (cx, y + 9.6, cz),
                color=(198, 226, 236), material="Glass", transparency=0.55,
                can_collide=False, cast_shadow=False)
    df.particles(jet, "Spray", (206, 230, 240), (240, 250, 255), rate=26.0,
                 size_val=0.55, life=(1.2, 2.2), speed=(3.0, 6.0),
                 light_emission=0.2)
    lamp = place(df, parent, name + "_Lamp", (2.0, 0.4, 2.0), (cx, y + 1.6, cz),
                 color=(240, 236, 220), material="Neon", can_collide=False,
                 cast_shadow=False, transparency=0.2, attrs={"MoNightLight": True})
    df.point_light(lamp, (180, 220, 235), brightness=0.0, range_studs=34.0,
                   name="FountainLight")
    return lamp


def statue(df, parent, name, pos, yaw=0.0, text="", color=STONE):
    x, _, z = pos
    place(df, parent, name + "_Plinth", (6.0, 3.0, 6.0), (x, 1.5, z), yaw=yaw,
          color=STONE_DARK, material="Slate")
    place(df, parent, name + "_Step", (8.0, 0.8, 8.0), (x, 0.4, z), yaw=yaw,
          color=STONE, material="Slate", can_collide=False, cast_shadow=False)
    cylinder(df, parent, name + "_Figure", (7.0, 3.2, 3.2), (x, 6.4, z), color=color,
             material="Marble", yaw=yaw)
    sphere(df, parent, name + "_Head", 2.6, (x, 10.6, z), color, material="Marble")
    if text:
        sign_plate(df, parent, name + "_Plaque", text, (x, 2.2, z - 3.1), yaw=yaw + 180.0,
                   size=(4.4, 1.6, 0.12), canvas=(330, 120), text_color=(240, 234, 214),
                   bg=(52, 50, 46))


def gazebo(df, parent, name, x, z, radius=9.0, yaw=0.0):
    slab(df, parent, name + "_Floor", x, z, radius * 2.0, radius * 2.0, WOOD,
         material="WoodPlanks", top=1.2, thickness=1.2)
    for index in range(6):
        angle = index * 60.0
        rad = deg(angle)
        px = x + math.cos(rad) * radius
        pz = z + math.sin(rad) * radius
        cylinder(df, parent, "{}_Post{}".format(name, index + 1), (9.0, 0.7, 0.7),
                 (px, 5.4, pz), color=(232, 228, 216), material="Wood", yaw=angle)
    place(df, parent, name + "_Roof", (radius * 2.4, 1.0, radius * 2.4),
          (x, 10.4, z), yaw=yaw, color=ROOF, material="Slate",
          shape="Wedge", can_collide=False, cast_shadow=True)
    bench(df, parent, name + "_SeatA", (x - radius * 0.55, 1.2, z), yaw=90.0, length=6.0)
    bench(df, parent, name + "_SeatB", (x + radius * 0.55, 1.2, z), yaw=-90.0, length=6.0)
    lamp = place(df, parent, name + "_Lamp", (1.4, 1.6, 1.4), (x, 9.0, z),
                 color=(246, 238, 214), material="Neon", can_collide=False,
                 cast_shadow=False, attrs={"MoNightLight": True})
    df.point_light(lamp, WARM, brightness=0.0, range_studs=30.0, name="Gazebolight")


def playground(df, parent, name, x, z, yaw=0.0):
    slab(df, parent, name + "_Ground", x, z, 40.0, 32.0, (196, 176, 138),
         material="Sand", top=0.3, thickness=1.2, can_collide=True, cast_shadow=False)
    for side in (-1, 1):
        lx = x + side * 6.0
        cylinder(df, parent, "{}_Frame{}".format(name, "A" if side < 0 else "B"),
                 (9.0, 0.6, 0.6), (lx, 4.5, z - 6.0), color=(196, 74, 66),
                 material="Metal", yaw=yaw)
    place(df, parent, name + "_Beam", (13.0, 0.6, 0.6), (x, 9.0, z - 6.0), yaw=yaw,
          color=(96, 160, 210), material="Metal")
    for index in range(2):
        place(df, parent, "{}_Swing{}".format(name, index + 1), (0.16, 4.4, 0.16),
              (x - 2.6 + index * 5.2, 6.6, z - 6.0), color=(160, 158, 150),
              material="Metal", can_collide=False, cast_shadow=False)
        place(df, parent, "{}_Seat{}".format(name, index + 1), (1.8, 0.3, 1.0),
              (x - 2.6 + index * 5.2, 4.3, z - 6.0), color=(60, 62, 66),
              material="Metal", can_collide=False, cast_shadow=False)
    slide = place(df, parent, name + "_Slide", (2.2, 0.4, 11.0), (x + 7.0, 4.0, z + 2.0),
                  yaw=yaw, color=(240, 196, 96), material="Metal",
                  cast_shadow=False)
    slide.props.append(df.xml_cf("CFrame", cf_euler(x + 7.0, 4.0, z + 2.0,
                                                    deg(24), deg(yaw), 0.0)))
    bench(df, parent, name + "_Bench", (x - 13.0, 0.3, z + 9.0), yaw=0.0, length=6.0)


def picnic_table(df, parent, name, pos, yaw=0.0):
    x, _, z = pos
    place(df, parent, name + "_Top", (7.0, 0.4, 3.0), (x, 2.6, z), yaw=yaw,
          color=WOOD, material="WoodPlanks")
    for side in (-1, 1):
        place(df, parent, "{}_Seat{}".format(name, "A" if side < 0 else "B"),
              (7.0, 0.4, 1.2), (x + side * 2.1 * math.sin(deg(yaw)),
                                1.5, z + side * 2.1 * math.cos(deg(yaw))),
              yaw=yaw, color=WOOD, material="WoodPlanks", cast_shadow=False)
    for lx, lz in ((-3.0, -1.0), (3.0, -1.0), (-3.0, 1.0), (3.0, 1.0)):
        place(df, parent, "{}_Leg{:d}".format(name, int(lx + 6) * 2 + (0 if lz < 0 else 1)),
              (0.5, 2.4, 0.5), (x + lx, 1.2, z + lz), yaw=yaw, color=WOOD_DARK,
              material="Wood", can_collide=False, cast_shadow=False)


# --------------------------------------------------------------- buildings --

def window_grid(df, parent, name, cx, cz, span, floors, floor_h, yaw=0.0,
                face_sign=1.0, window_w=2.6, window_h=3.0, per_floor=4,
                lit_ratio=0.45, seed=0):
    """Windows on one facade. `face_sign` says which way the wall faces along its
    normal so the glass sits proud of the wall rather than inside it."""
    rng = random.Random(seed)
    step = span / float(per_floor)
    for floor in range(floors):
        for slot in range(per_floor):
            offset = -span / 2.0 + step * (slot + 0.5)
            px = cx + math.cos(deg(yaw)) * offset
            pz = cz - math.sin(deg(yaw)) * offset
            py = floor_h * (floor + 1) - floor_h * 0.35
            lit = rng.random() < lit_ratio
            glass = place(df, parent, "{}_W{:d}_{:d}".format(name, floor + 1, slot + 1),
                          (window_w, window_h, 0.3), (px, py, pz), yaw=yaw,
                          color=(228, 202, 148) if lit else GLASS_DARK,
                          material="Neon" if lit else "Glass",
                          transparency=0.18 if lit else 0.35,
                          can_collide=False, cast_shadow=False)
            if lit:
                glass.props.append(df.xml_bool("MoNightLight", True))
            place(df, parent, "{}_Sill{:d}_{:d}".format(name, floor + 1, slot + 1),
                  (window_w + 0.6, 0.3, 0.5), (px, py - window_h / 2.0, pz),
                  yaw=yaw, color=STONE, material="Concrete", can_collide=False,
                  cast_shadow=False)


def facade(df, parent, name, cx, cz, width, depth, floors, floor_h=11.0,
           wall_color=PLASTER, roof_color=ROOF, yaw=0.0, seed=0,
           windows=True, lit_ratio=0.45, awning=False, sign_text="",
           door_side=-1, roof_style="flat", setback=0.0):
    """A building shell you can read from the street: base, walls, roof, windows,
    a door with steps, and optionally an awning and a sign."""
    height = floors * floor_h
    base = place(df, parent, name + "_Base", (width + 1.2, 1.4, depth + 1.2),
                 (cx, 0.7 + setback, cz), yaw=yaw, color=STONE_DARK,
                 material="Concrete")
    place(df, parent, name + "_Body", (width, height, depth),
          (cx, height / 2.0 + setback + 1.0, cz), yaw=yaw, color=wall_color,
          material="Brick" if wall_color == BRICK else "Concrete")
    # floor bands: a horizontal line per storey, cheap and convincing
    for floor in range(1, floors):
        place(df, parent, "{}_Band{:d}".format(name, floor), (width + 0.5, 0.4, depth + 0.5),
              (cx, floor_h * floor + setback + 1.0, cz), yaw=yaw, color=STONE,
              material="Concrete", can_collide=False, cast_shadow=False)
    if roof_style == "flat":
        place(df, parent, name + "_Roof", (width + 0.8, 0.8, depth + 0.8),
              (cx, height + setback + 1.2, cz), yaw=yaw, color=roof_color,
              material="Slate", can_collide=False, cast_shadow=False)
        place(df, parent, name + "_Parapet", (width + 1.4, 1.6, depth + 1.4),
              (cx, height + setback + 2.2, cz), yaw=yaw, color=roof_color,
              material="Slate", can_collide=False, cast_shadow=False)
    elif roof_style == "gable":
        place(df, parent, name + "_Roof", (width + 1.6, floor_h * 0.75, depth + 1.6),
              (cx, height + setback + 1.0 + floor_h * 0.2, cz), yaw=yaw,
              color=roof_color, material="Slate", shape="Wedge",
              can_collide=False, cast_shadow=True)
    else:  # tent / pyramid roof
        place(df, parent, name + "_Roof", (width * 0.85, floor_h, depth * 0.85),
              (cx, height + setback + floor_h * 0.45, cz), yaw=yaw,
              color=roof_color, material="Slate", can_collide=False,
              cast_shadow=True)

    if windows:
        # front and back facades
        window_grid(df, parent, name + "_F", cx, cz - (depth / 2.0 + 0.2), width * 0.86,
                    floors, floor_h, yaw=yaw + 180.0, per_floor=max(2, int(width // 9)),
                    lit_ratio=lit_ratio, seed=seed)
        window_grid(df, parent, name + "_B", cx, cz + (depth / 2.0 + 0.2), width * 0.86,
                    floors, floor_h, yaw=yaw, per_floor=max(2, int(width // 9)),
                    lit_ratio=lit_ratio, seed=seed + 7)
        # side facades
        window_grid(df, parent, name + "_L", cx - (width / 2.0 + 0.2), cz, depth * 0.8,
                    floors, floor_h, yaw=yaw - 90.0, per_floor=max(1, int(depth // 12)),
                    lit_ratio=lit_ratio, seed=seed + 13)
        window_grid(df, parent, name + "_R", cx + (width / 2.0 + 0.2), cz, depth * 0.8,
                    floors, floor_h, yaw=yaw + 90.0, per_floor=max(1, int(depth // 12)),
                    lit_ratio=lit_ratio, seed=seed + 23)

    # door, steps, awning and sign on the street face. Buildings only use yaw 0
    # or 180, so "which way the street is" is a sign, not a general case.
    facing_north = (yaw % 360.0) == 0.0
    out = -1.0 if facing_north else 1.0
    sign_yaw = 0.0 if facing_north else 180.0
    face_z = cz + out * (depth / 2.0 + 0.25)
    dx = cx + math.cos(deg(yaw)) * door_side * width * 0.3
    place(df, parent, name + "_Door", (3.4, 6.4, 0.4), (dx, 3.9, face_z), yaw=yaw,
          color=WOOD_DARK, material="Wood", can_collide=False, cast_shadow=False)
    place(df, parent, name + "_Step", (5.2, 0.5, 2.2), (dx, 0.85, face_z + out * 1.2),
          yaw=yaw, color=STONE, material="Concrete", can_collide=False,
          cast_shadow=False)
    if awning:
        place(df, parent, name + "_Awning", (width * 0.7, 0.3, 3.4),
              (cx, 7.4, face_z + out * 1.6), yaw=yaw, color=(178, 66, 62),
              material="Fabric", can_collide=False, cast_shadow=False)
    if sign_text:
        sign_plate(df, parent, name + "_Sign", sign_text,
                   (cx, min(height, 9.0) + setback + 1.0, face_z + out * 0.2),
                   yaw=sign_yaw, size=(min(width * 0.8, 14.0), 2.0, 0.16),
                   canvas=(520, 110), text_color=(244, 228, 186), bg=(30, 30, 34))
    return base


def house(df, parent, name, cx, cz, yaw=0.0, width=26.0, depth=22.0, floors=2,
          wall_color=PLASTER_WARM, roof_color=ROOF, seed=0, yard=True):
    facade(df, parent, name, cx, cz, width, depth, floors, floor_h=9.5,
           wall_color=wall_color, roof_color=roof_color, yaw=yaw, seed=seed,
           lit_ratio=0.4, roof_style="gable")
    if yard:
        # porch, lamp, hedge, mailbox, path to the door
        place(df, parent, name + "_Porch", (width * 0.6, 0.5, 5.0),
              (cx, 0.9, cz + depth / 2.0 + 2.2), yaw=yaw, color=WOOD,
              material="WoodPlanks", can_collide=True, cast_shadow=False)
        for side in (-1, 1):
            place(df, parent, "{}_PorchPost{}".format(name, "A" if side < 0 else "B"),
                  (0.5, 6.0, 0.5),
                  (cx + side * width * 0.24, 3.9, cz + depth / 2.0 + 4.2),
                  yaw=yaw, color=(232, 228, 216), material="Wood",
                  can_collide=False, cast_shadow=False)
        place(df, parent, name + "_PorchRoof", (width * 0.68, 0.4, 5.4),
              (cx, 7.2, cz + depth / 2.0 + 2.2), yaw=yaw, color=roof_color,
              material="Slate", can_collide=False, cast_shadow=False)
        porch_lamp = place(df, parent, name + "_PorchLamp", (0.9, 1.0, 0.9),
                           (cx + 3.0, 6.0, cz + depth / 2.0 + 0.6), yaw=yaw,
                           color=(250, 232, 190), material="Neon",
                           can_collide=False, cast_shadow=False,
                           attrs={"MoNightLight": True})
        df.point_light(porch_lamp, WARM, brightness=0.0, range_studs=18.0,
                       name="PorchLight")
        fence(df, parent, name + "_FenceA", (cx - width / 2.0 - 4.0, cz + depth / 2.0 + 6.0),
              (cx + width / 2.0 + 4.0, cz + depth / 2.0 + 6.0), height=3.4)
        mailbox(df, parent, name + "_Mailbox", (cx + width / 2.0 + 5.0, 0.0, cz + depth / 2.0 + 7.0))
    return


def shopfront(df, parent, name, cx, cz, width=30.0, depth=24.0, floors=2, yaw=0.0,
              text="", seed=0, awning_color=(178, 66, 62)):
    facade(df, parent, name, cx, cz, width, depth, floors, floor_h=10.0,
           wall_color=BRICK_PALE, roof_color=ROOF, yaw=yaw, seed=seed,
           lit_ratio=0.7, awning=True, sign_text=text)
    face_z = cz + (depth / 2.0 + 0.4)
    # shop window and door glass at street level
    place(df, parent, name + "_Glass", (width * 0.62, 7.0, 0.3),
          (cx - width * 0.14, 4.2, face_z), yaw=yaw,
          color=(196, 214, 210), material="Glass", transparency=0.4,
          can_collide=False, cast_shadow=False)
    place(df, parent, name + "_AwningEdge", (width * 0.74, 0.5, 0.6),
          (cx, 7.0, face_z + 1.8), yaw=yaw, color=awning_color,
          material="Fabric", can_collide=False, cast_shadow=False)
    for index in range(2):
        place(df, parent, "{}_OutTable{}".format(name, index + 1), (2.6, 0.3, 2.6),
              (cx + 6.0 + index * 6.0, 2.4, face_z + 6.0), yaw=yaw,
              color=(238, 232, 214), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
        cylinder(df, parent, "{}_OutLeg{}".format(name, index + 1), (2.4, 0.3, 0.3),
                 (cx + 6.0 + index * 6.0, 1.2, face_z + 6.0),
                 color=(58, 60, 64), material="Metal")
        cylinder(df, parent, "{}_Umbrella{}".format(name, index + 1), (0.3, 8.0, 8.0),
                 (cx + 6.0 + index * 6.0, 5.0, face_z + 6.0),
                 color=awning_color, material="Fabric", transparency=0.15,
                 can_collide=False)


# ------------------------------------------------------- characters & props --

SKIN = (232, 196, 168)


def npc(df, parent, name, pos, yaw=0.0, npc_id="", title="", shirt=(74, 96, 132),
        trousers=(52, 54, 60), hair=(48, 40, 36), height=1.0, pose="stand",
        skin=SKIN):
    """A blocky but readable character. Static on the server (no physics, no
    replication cost) and given a slow idle sway on the client."""
    x, _, z = pos
    h = height
    model = df.model(parent, name, attrs={"MoNpc": True, "MoNpcId": npc_id, "MoTitle": title})
    legs = place(df, model, name + "_Legs", (2.6, 3.4 * h, 1.4), (x, 1.7 * h, z),
                 yaw=yaw, color=trousers, material="Fabric", can_collide=False)
    torso = place(df, model, name + "_Torso", (2.8, 3.4 * h, 1.6), (x, 5.1 * h, z),
                  yaw=yaw, color=shirt, material="Fabric", can_collide=False,
                  attrs={"MoNpc": True, "MoNpcId": npc_id})
    for side in (-1, 1):
        place(df, model, "{}_Arm{}".format(name, "L" if side < 0 else "R"),
              (1.0, 3.2 * h, 1.0),
              (x + math.cos(deg(yaw)) * side * 1.9, 5.0 * h,
               z - math.sin(deg(yaw)) * side * 1.9),
              yaw=yaw, color=shirt, material="Fabric", can_collide=False)
    neck = place(df, model, name + "_Neck", (0.9, 0.7, 0.9), (x, 7.0 * h, z),
                 yaw=yaw, color=skin, material="SmoothPlastic", can_collide=False,
                 cast_shadow=False)
    head = place(df, model, name + "_Head", (2.2, 2.4 * h, 2.0), (x, 8.5 * h, z),
                 yaw=yaw, color=skin, material="SmoothPlastic", can_collide=False,
                 attrs={"MoNpc": True, "MoNpcId": npc_id})
    place(df, model, name + "_Hair", (2.35, 1.0, 2.15), (x, 9.6 * h, z), yaw=yaw,
          color=hair, material="SmoothPlastic", can_collide=False, cast_shadow=False)
    place(df, model, name + "_Eyes", (1.8, 0.3, 0.12),
          (x + math.sin(deg(yaw)) * 1.02, 8.7 * h, z + math.cos(deg(yaw)) * 1.02),
          yaw=yaw, color=(32, 30, 30), material="SmoothPlastic",
          can_collide=False, cast_shadow=False)

    # name tag and dialogue prompt, both on the torso so the whole model is the target
    tag = df.billboard_tag(head, title or "Visitor", "")
    tag.props.append(df.xml_float("MaxDistance", 70.0))
    prompt = Node("ProximityPrompt", df.next_ref())
    prompt.props.append(df.xml_str("Name", "Prompt"))
    prompt.props.append(df.xml_str("ActionText", "Talk"))
    prompt.props.append(df.xml_str("ObjectText", title or "Visitor"))
    prompt.props.append(df.xml_float("MaxActivationDistance", 12.0))
    prompt.props.append(df.xml_float("HoldDuration", 0.0))
    prompt.props.append(df.xml_bool("RequiresLineOfSight", False))
    prompt.props.append(df.xml_bool("Enabled", True))
    prompt.props.append(df.xml_attrs({"MoKind": "Npc", "MoNpcId": npc_id, "MoRoom": ""}))
    torso.add(prompt)
    if pose == "sit":
        place(df, model, name + "_Sit", (2.8, 0.8, 2.4), (x, 1.9 * h, z), yaw=yaw,
              color=trousers, material="Fabric", can_collide=False, cast_shadow=False)
    return model


def memory_object(df, parent, key, pos, kind="frame", name=None, index=0):
    """A discoverable memory. It looks like something you would pick up in a
    museum — a small framed photograph on a brass stand — and it carries the key
    of the memory it unlocks. The photograph itself is an empty slot."""
    x, y, z = pos
    name = name or "Memory_" + key
    stand = cylinder(df, parent, name + "_Stand", (y * 0.9, 0.5, 0.5),
                     (x, y / 2.0, z), color=(201, 162, 39), material="Metal")
    frame = place(df, parent, name, (2.2, 2.8, 0.35), (x, y + 1.0, z),
                  color=(28, 28, 31), material="SmoothPlastic",
                  can_collide=False, cast_shadow=False,
                  attrs={"MoDiscovery": True, "MoKey": key, "MoBob": True,
                         "MoIndex": str(index)})
    place(df, parent, name + "_Glass", (1.7, 2.2, 0.12), (x, y + 1.0, z + 0.24),
          color=(236, 230, 210), material="Neon", transparency=0.55,
          can_collide=False, cast_shadow=False)
    glow = place(df, parent, name + "_Glow", (0.6, 0.6, 0.6), (x, y + 1.0, z),
                 color=(255, 238, 200), material="Neon", transparency=0.4,
                 can_collide=False, cast_shadow=False, shape="Ball")
    df.point_light(glow, (255, 236, 198), brightness=0.7, range_studs=14.0,
                   name="MemoryGlow")
    prompt = Node("ProximityPrompt", df.next_ref())
    prompt.props.append(df.xml_str("Name", "Prompt"))
    prompt.props.append(df.xml_str("ActionText", "Remember"))
    prompt.props.append(df.xml_str("ObjectText", "a memory"))
    prompt.props.append(df.xml_float("MaxActivationDistance", 11.0))
    prompt.props.append(df.xml_float("HoldDuration", 0.0))
    prompt.props.append(df.xml_bool("RequiresLineOfSight", False))
    prompt.props.append(df.xml_bool("Enabled", True))
    prompt.props.append(df.xml_attrs({"MoKind": "Discovery", "MoKey": key,
                                      "MoRoom": "", "MoIndex": index}))
    frame.add(prompt)
    return frame


def zone(df, parent, name, zone_id, pos, size, kind="Cinematic"):
    """An invisible region the client watches for the player. Used for district
    entries, cinematic triggers and 'you have arrived' moments."""
    return place(df, parent, name, size, pos, color=(255, 255, 255),
                 material="SmoothPlastic", transparency=1.0, can_collide=False,
                 cast_shadow=False,
                 attrs={"MoZone": True, "MoZoneId": zone_id, "MoZoneKind": kind})


def gate(df, parent, name, pos, yaw=0.0, text="", district="", width=34.0,
         height=22.0, color=STONE, accent=(201, 162, 39)):
    """The arch you walk through when you enter a district, with its name on it."""
    x, _, z = pos
    for side in (-1, 1):
        place(df, parent, "{}_Pier{}".format(name, "A" if side < 0 else "B"),
              (4.0, height, 4.0),
              (x + math.cos(deg(yaw)) * side * width / 2.0, height / 2.0,
               z - math.sin(deg(yaw)) * side * width / 2.0),
              yaw=yaw, color=color, material="Slate")
    place(df, parent, name + "_Lintel", (width + 4.0, 3.4, 4.0), (x, height - 1.7, z),
          yaw=yaw, color=color, material="Slate")
    sign_plate(df, parent, name + "_Sign", text,
               (x + math.sin(deg(yaw)) * 2.1, height - 1.7, z + math.cos(deg(yaw)) * 2.1),
               yaw=yaw, size=(width - 3.0, 2.6, 0.2), canvas=(640, 120),
               text_color=accent, bg=(24, 24, 27))
    place(df, parent, "{}_Light".format(name), (width - 4.0, 0.5, 0.5),
          (x + math.sin(deg(yaw)) * 2.4, height - 3.6, z + math.cos(deg(yaw)) * 2.4),
          yaw=yaw, color=(250, 234, 196), material="Neon",
          can_collide=False, cast_shadow=False, attrs={"MoNightLight": True})
    zone(df, parent, name + "_Zone", district, (x, height / 2.0, z),
         (width, height, 8.0), kind="District")
    return name


def plaza_tile(df, parent, name, cx, cz, sx, sz, seed=0, base=(196, 190, 176),
               accent=(168, 160, 144), budget=260):
    """Paving with a pattern, so a plaza is not a single grey rectangle.

    The tile size adapts to the area: a 6-stud grid over a whole district would be
    thousands of parts for something nobody can see from standing height, so the
    pattern scales up instead of the part count.
    """
    rng = random.Random(seed)
    tile = max(6.0, math.sqrt((sx * sz) / float(budget)))
    nx = max(1, int(sx // tile))
    nz = max(1, int(sz // tile))
    for ix in range(nx):
        for iz in range(nz):
            if (ix + iz) % 3 == 0:
                continue  # leave the base showing between tiles
            px = cx - sx / 2.0 + tile * (ix + 0.5)
            pz = cz - sz / 2.0 + tile * (iz + 0.5)
            place(df, parent, "{}_T{:02d}{:02d}".format(name, ix, iz),
                  (tile - 0.3, 0.16, tile - 0.3), (px, 0.1, pz),
                  color=accent if rng.random() > 0.75 else base,
                  material="Slate", can_collide=False, cast_shadow=False)


def lantern_post(df, parent, name, pos, color=(255, 226, 176), height=7.0,
                 range_studs=16.0, sway=True):
    x, _, z = pos
    cylinder(df, parent, name + "_Post", (height, 0.3, 0.3), (x, height / 2.0, z),
             color=(56, 50, 46), material="Metal")
    lamp = place(df, parent, name, (0.9, 1.3, 0.9), (x, height + 0.4, z),
                 color=color, material="Neon", transparency=0.1,
                 can_collide=False, cast_shadow=False,
                 attrs={"MoNightLight": True, "MoBob": sway})
    df.point_light(lamp, color, brightness=0.6, range_studs=range_studs,
                   name="LanternLight")
    return lamp
