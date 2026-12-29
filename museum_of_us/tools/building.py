#!/usr/bin/env python3
"""Builds THE MUSEUM OF US: one building, six spaces, fixed geometry.

Everything is orthogonal boxes plus a 16-sided ring, because Roblox cylinders
run along X and a museum should not be a stack of surprises. No personal text
lives here: frames, plaques and labels are *slots*. The Luau content modules
fill them at runtime, which is why this file can be regenerated freely without
touching a single memory, date or name.

Room ids used everywhere else: rotunda, year1, year2, year3, archive, vestibule.

Wall/facing contract: a part's Back face (SurfaceGui token 2) points along its
local +Z. Every frame is yawed so that +Z faces into the room, which is why all
frames use face=2 no matter which wall they hang on.
"""

import math

from rbxlx_core import Node, cf_euler
from museum_core import (camera_marker, deg, dust, museum_prompt, place, sound,
                         spotlight, surface_photo, surface_text, teleport_marker)

# --- palette ---------------------------------------------------------------
CHARCOAL = (30, 31, 34)
CHARCOAL_LIGHT = (44, 45, 49)
PLASTER = (214, 208, 196)
MARBLE = (231, 226, 214)
MARBLE_DARK = (188, 182, 170)
WALNUT = (74, 55, 40)
BRASS = (201, 162, 39)
BRASS_DEEP = (150, 116, 30)
AMBER = (224, 169, 109)
BLUE = (122, 147, 184)
GOLD = (217, 180, 91)
ARCHIVE_WALL = (58, 54, 50)

WALL_H = 26.0
ROT_R = 42.0
CORR_H = 16.0
CORR_HALF = 7.7
FRAME_Y = 6.2
FRAME_W = 5.2
FRAME_H = 4.2
ARCHIVE_FLOOR = -5.0

FRAME_ROOMS = ("year1", "year2", "year3", "archive")
FRAMES_PER_ROOM = {"year1": 8, "year2": 8, "year3": 8, "archive": 4}

# (x, z, yaw, inward normal) for each exhibit; frame centre sits 0.25 inside a wall
YEAR1_SLOTS = [(-52, -7.7, 0, (0, 1)), (-76, -7.7, 0, (0, 1)),
               (-100, -7.7, 0, (0, 1)), (-124, -7.7, 0, (0, 1)),
               (-52, 7.7, 180, (0, -1)), (-76, 7.7, 180, (0, -1)),
               (-100, 7.7, 180, (0, -1)), (-124, 7.7, 180, (0, -1))]
YEAR2_SLOTS = [(-7.7, -52, 90, (1, 0)), (-7.7, -76, 90, (1, 0)),
               (-7.7, -100, 90, (1, 0)), (-7.7, -124, 90, (1, 0)),
               (7.7, -52, -90, (-1, 0)), (7.7, -76, -90, (-1, 0)),
               (7.7, -100, -90, (-1, 0)), (7.7, -124, -90, (-1, 0))]
YEAR3_SLOTS = [(52, -7.7, 0, (0, 1)), (76, -7.7, 0, (0, 1)),
               (100, -7.7, 0, (0, 1)), (124, -7.7, 0, (0, 1)),
               (52, 7.7, 180, (0, -1)), (76, 7.7, 180, (0, -1)),
               (100, 7.7, 180, (0, -1)), (124, 7.7, 180, (0, -1))]
ARCHIVE_SLOTS = [(-13, -189.15, 0, (0, 1)), (13, -189.15, 0, (0, 1)),
                 (-27.15, -170, 90, (1, 0)), (27.15, -170, -90, (-1, 0))]

EMPTY_SLOTS = {"year1": (-136, -7.7, 0, (0, 1)),
               "year2": (-7.7, -136, 90, (1, 0)),
               "year3": (136, 7.7, 180, (0, -1))}

CAMERA_SHOTS = {
    "intro": [("CAM_Intro_A", (0, 6.4, 51), "LOOK_Intro_A", (0, 5.4, 4)),
              ("CAM_Intro_B", (0, 9.0, 22), "LOOK_Intro_B", (0, 24.0, -2))],
    "year1": [("CAM_Year1_A", (-47, 6.0, 0), "LOOK_Year1_A", (-84, 5.4, -4)),
              ("CAM_Year1_B", (-119, 5.2, 3.4), "LOOK_Year1_B", (-124, 5.0, -7))],
    "year2": [("CAM_Year2_A", (0, 6.0, -47), "LOOK_Year2_A", (-4, 5.4, -84)),
              ("CAM_Year2_B", (3.4, 5.2, -119), "LOOK_Year2_B", (-7, 5.0, -124))],
    "year3": [("CAM_Year3_A", (47, 6.0, 0), "LOOK_Year3_A", (84, 5.4, -4)),
              ("CAM_Year3_B", (119, 5.2, -3.4), "LOOK_Year3_B", (124, 5.0, 7))],
    "archive": [("CAM_Archive_A", (0, 5.0, -154), "LOOK_Archive_A", (0, 1.5, -180)),
                ("CAM_Archive_B", (9, 3.4, -176), "LOOK_Archive_B", (-6, 2.0, -188))],
    "finale": [("CAM_Finale_A", (0, 7.4, 27), "LOOK_Finale_A", (0, 4.6, 0)),
               ("CAM_Finale_B", (13, 4.4, 11), "LOOK_Finale_B", (0, 3.6, 0))],
}

# 12 brass stars: (index, position). Positions only; names/hints live in Lua.
KEEPSAKES = [
    (1, (-37.0, 0.55, -13.0)),
    (2, (-30.0, 0.55, 18.0)),
    (3, (-56.0, 0.55, 5.6)),
    (4, (-118.0, 0.55, -6.6)),
    (5, (-6.2, 0.55, -58.0)),
    (6, (-6.4, 0.55, -118.0)),
    (7, (6.4, 0.55, -70.0)),
    (8, (58.0, 0.55, 6.0)),
    (9, (118.0, 0.55, -6.0)),
    (10, (0.0, -4.45, -159.0)),
    (11, (-20.0, -4.45, -184.0)),
    (12, (20.0, -4.45, -152.0)),
]


def rot_offset(dx, dz, yaw):
    """Rotate a local offset by a yaw, so furniture assemblies stay coherent."""
    rad = deg(yaw)
    return (dx * math.cos(rad) + dz * math.sin(rad), -dx * math.sin(rad) + dz * math.cos(rad))


def room_folder(df, museum, name):
    return df.folder(museum, name)


# --------------------------------------------------------------- furniture ---


def bench(df, parent, name, pos, yaw=0.0, length=10.0, floor=0.0):
    x, y, z = pos
    ox, oz = rot_offset(0.0, 1.7, yaw)
    place(df, parent, name + "_Seat", (length, 0.5, 2.6), (x, y + 1.45, z), yaw=yaw,
          color=WALNUT, material="WoodPlanks")
    place(df, parent, name + "_Back", (length, 0.45, 1.5), (x + ox, y + 2.6, z + oz), yaw=yaw,
          color=WALNUT, material="WoodPlanks")
    for side in (-1, 1):
        lx, lz = rot_offset(side * (length / 2.0 - 1.2), 0.0, yaw)
        place(df, parent, "{}_Leg{}".format(name, "A" if side < 0 else "B"),
              (0.7, 1.5, 2.1), (x + lx, y + 0.75, z + lz), yaw=yaw,
              color=BRASS_DEEP, material="Metal")


def pilaster(df, parent, name, pos, yaw=0.0, height=WALL_H):
    x, y, z = pos
    place(df, parent, name + "_Base", (2.6, 1.2, 2.6), (x, y + 0.6, z), yaw=yaw,
          color=MARBLE_DARK, material="Marble")
    place(df, parent, name + "_Shaft", (1.7, height - 2.6, 1.7), (x, y + height / 2 - 0.1, z),
          yaw=yaw, color=PLASTER, material="Plaster")
    place(df, parent, name + "_Capital", (2.4, 1.1, 2.4), (x, y + height - 1.0, z), yaw=yaw,
          color=BRASS, material="Metal")


def mount_frame(df, parent, room, index, slot, bright=0.0, scale=1.0,
                empty=False, base_y=0.0):
    """One exhibit: frame, photograph slot, plaque, spotlight, prompt, view spot."""
    x, z, yaw, normal = slot
    nx, nz = normal
    prefix = "Empty" if empty else "Frame"
    name = "{}_{}_{}".format(prefix, room, index)
    frame_y = base_y + FRAME_Y

    frame_part = place(df, parent, name, (FRAME_W * scale, FRAME_H * scale, 0.5),
                       (x, frame_y, z), yaw=yaw, color=BRASS_DEEP, material="Metal",
                       attrs={"MoRoom": room, "MoIndex": index})

    photo = place(df, parent, name + "_Photo",
                  (FRAME_W * scale - 0.85, FRAME_H * scale - 0.85, 0.16),
                  (x + nx * 0.34, frame_y + 0.1, z + nz * 0.34), yaw=yaw,
                  color=(20, 20, 22), material="SmoothPlastic", can_collide=False)
    surface_photo(df, photo, face=2)

    # museum glazing: a pane in front of the photograph, faint enough to read through
    place(df, parent, name + "_Glass", (FRAME_W * scale - 0.95, FRAME_H * scale - 0.95, 0.05),
          (x + nx * 0.44, frame_y + 0.1, z + nz * 0.44), yaw=yaw,
          color=(236, 240, 246), material="Glass", transparency=0.9,
          can_collide=False, cast_shadow=False)

    # accession tag under the plaque, like a real catalogue number
    tag = place(df, parent, name + "_Num", (2.3, 0.46, 0.14),
                (x + nx * 0.30, frame_y - 3.55, z + nz * 0.30), yaw=yaw,
                color=BRASS_DEEP, material="Metal", can_collide=False)
    surface_text(df, tag, "", face=2, canvas=(230, 46), label_name="NumText",
                 text_color=(246, 236, 208), bg=BRASS_DEEP, gui_name="NumGui")

    # picture wire up to the rail
    place(df, parent, name + "_Wire", (0.05, 3.2, 0.05),
          (x + nx * 0.30, frame_y + FRAME_H / 2.0 + 1.6, z + nz * 0.30), yaw=yaw,
          color=(128, 118, 96), material="Metal", can_collide=False, cast_shadow=False)

    plaque = place(df, parent, name + "_Plaque", (FRAME_W - 1.4, 0.95, 0.2),
                   (x + nx * 0.30, frame_y - 2.85, z + nz * 0.30), yaw=yaw,
                   color=CHARCOAL_LIGHT, material="SmoothPlastic", can_collide=False)
    surface_text(df, plaque, "EXHIBIT — AWAITING PHOTOGRAPH" if empty else "EXHIBIT",
                 face=2, canvas=(430, 90), label_name="TitleText",
                 text_color=(206, 196, 176), bg=CHARCOAL_LIGHT, gui_name="PlaqueGui")

    housing = place(df, parent, name + "_Spot", (1.0, 0.45, 1.5),
                    (x + nx * 1.25, frame_y + 3.3, z + nz * 1.25), yaw=yaw,
                    color=CHARCOAL, material="Metal", can_collide=False)
    spotlight(housing, df=df, brightness=bright, angle=50.0, range_studs=26.0,
              color=(255, 238, 208), name="FrameSpot")

    if empty:
        museum_prompt(df, frame_part, "Look closer", "An empty frame", "Empty", room, index)
    else:
        museum_prompt(df, frame_part, "Read the memory", "Exhibit {}".format(index), "Memory",
                      room, index)

    teleport_marker(df, parent, "View_{}_{}".format(room, index),
                    (x + nx * 7.0, base_y, z + nz * 7.0), yaw=yaw)
    return frame_part


def brass_star(df, parent, index, pos):
    star = place(df, parent, "Keepsake_{}".format(index), (0.85, 0.85, 0.85), pos,
                 color=BRASS, material="Neon",
                 attrs={"MoKind": "Keepsake", "MoIndex": index})
    museum_prompt(df, star, "Take the brass star", "A small brass star", "Keepsake",
                  "", index, max_dist=11.0)
    light = Node("PointLight", df.next_ref())
    light.props.append(df.xml_str("Name", "StarGlow"))
    light.props.append(df.xml_color3("Color", 255, 214, 120))
    light.props.append(df.xml_float("Brightness", 0.7))
    light.props.append(df.xml_float("Range", 9.0))
    light.props.append(df.xml_bool("Shadows", False))
    star.add(light)
    return star


# ------------------------------------------------------------------- rooms ---


def build_vestibule(df, museum):
    room = room_folder(df, museum, "Room_Vestibule")
    place(df, room, "Vest_Floor", (16, 1.2, 22), (0, -0.6, 53), color=MARBLE_DARK, material="Marble")
    place(df, room, "Vest_Ceiling", (17.2, 0.8, 23.2), (0, 13.4, 53), color=CHARCOAL, material="Concrete")
    place(df, room, "Vest_WallW", (1.2, 14, 22), (-8.6, 7, 53), color=PLASTER, material="Plaster")
    place(df, room, "Vest_WallE", (1.2, 14, 22), (8.6, 7, 53), color=PLASTER, material="Plaster")
    place(df, room, "Vest_FrontL", (5.6, 14, 1.2), (-5.6, 7, 64), color=PLASTER, material="Plaster")
    place(df, room, "Vest_FrontR", (5.6, 14, 1.2), (5.6, 7, 64), color=PLASTER, material="Plaster")
    place(df, room, "Vest_FrontTop", (17.2, 4.4, 1.2), (0, 11.8, 64), color=PLASTER, material="Plaster")

    place(df, room, "Vest_LintelSign", (14, 2.2, 0.3), (0, 11.4, 63.2),
          color=CHARCOAL, material="SmoothPlastic", can_collide=False)
    sign = place(df, room, "Vest_EntranceSign", (13.6, 1.9, 0.14), (0, 11.4, 63.0),
                 color=CHARCOAL, material="SmoothPlastic", can_collide=False)
    surface_text(df, sign, "THE MUSEUM OF US", face=5, canvas=(700, 100),
                 label_name="SignText", text_color=GOLD, bg=CHARCOAL)

    for side in (-1, 1):
        place(df, room, "Vest_DoorLeaf{}".format("W" if side < 0 else "E"),
              (0.32, 9.2, 4.8), (side * 2.4, 4.6, 61.6), yaw=side * 26.0,
              color=WALNUT, material="Wood")
        place(df, room, "Vest_Jamb{}".format("W" if side < 0 else "E"),
              (0.6, 10.6, 0.6), (side * 4.8, 5.3, 63.6), color=BRASS_DEEP, material="Metal")

    dedication = place(df, room, "Vest_Dedication", (0.22, 4.4, 7.6), (-7.9, 6.4, 53),
                       color=BRASS_DEEP, material="Metal", can_collide=False)
    surface_text(df, dedication,
                 "FOR HER\n\nEVERY ROOM IN THIS BUILDING\nIS A WAY OF SAYING\nI REMEMBER.",
                 face=0, canvas=(430, 260), label_name="DedicationText",
                 text_color=(240, 230, 206), bg=BRASS_DEEP, gui_name="DedicationGui")

    place(df, room, "Guestbook_Base", (1.7, 3.0, 1.7), (4.6, 1.5, 47.5), color=WALNUT, material="Wood")
    top = place(df, room, "Guestbook_Top", (2.8, 0.3, 2.1), (4.6, 3.15, 47.5),
                color=WALNUT, material="WoodPlanks")
    top.props.append(df.xml_cf("CFrame", cf_euler(4.6, 3.15, 47.5, deg(-18), 0, 0)))
    book = place(df, room, "Guestbook_Page", (2.3, 0.14, 1.6), (4.6, 3.42, 47.5),
                 color=(250, 246, 236), material="SmoothPlastic", can_collide=False)
    museum_prompt(df, book, "Sign the guestbook", "The visitor's book", "Guestbook",
                  "vestibule", 1, max_dist=10.0)
    nameplate = place(df, room, "Guestbook_Nameplate", (3.2, 0.8, 0.16), (4.6, 2.55, 46.6),
                      color=CHARCOAL_LIGHT, material="SmoothPlastic", can_collide=False)
    surface_text(df, nameplate, "GUESTBOOK", face=2, canvas=(420, 90),
                 label_name="GuestName", text_color=AMBER, bg=CHARCOAL_LIGHT,
                 gui_name="NameplateGui")

    bench(df, room, "Vest_Bench", (-6.2, 0.0, 50.0), yaw=90.0, length=7.0)
    place(df, room, "Vest_CoatRail", (0.3, 0.3, 6.0), (-7.6, 8.4, 52.0),
          color=BRASS, material="Metal")

    spawn = Node("SpawnLocation", df.next_ref())
    spawn.props.append(df.xml_str("Name", "Spawn_Museum"))
    spawn.props.append(df.xml_bool("Anchored", True))
    spawn.props.append(df.xml_bool("CanCollide", True))
    spawn.props.append(df.xml_bool("Neutral", True))
    spawn.props.append(df.xml_float("Duration", 0.0))
    spawn.props.append(df.xml_vec3("size", 8.0, 0.6, 8.0))
    spawn.props.append(df.xml_cf("CFrame", cf_euler(0.0, 0.1, 56.0, 0.0, deg(0), 0.0)))
    spawn.props.append(df.xml_token("Material", 784))
    spawn.props.append(df.xml_token("formFactorRaw", 1))
    spawn.props.append(df.xml_token("shape", 1))
    room.add(spawn)

    sound(df, room, "Amb_vestibule", "", 0.25)
    return room


def build_rotunda(df, museum):
    room = room_folder(df, museum, "Room_Rotunda")

    place(df, room, "Rot_Floor", (92, 1.2, 92), (0, -0.6, 0), color=MARBLE, material="Marble")
    place(df, room, "Rot_Ceiling", (92, 1.0, 92), (0, WALL_H + 0.5, 0),
          color=CHARCOAL, material="Concrete")

    for index in range(24):
        angle = index * 15.0
        rad = deg(angle)
        place(df, room, "Rot_Stud{:02d}".format(index + 1), (0.9, 0.16, 0.9),
              (math.cos(rad) * 30.0, 0.08, math.sin(rad) * 30.0), yaw=-angle,
              color=BRASS, material="Metal", can_collide=False)

    segments = 16
    for index in range(segments):
        angle = index * (360.0 / segments)
        rad = deg(angle)
        x = math.cos(rad) * ROT_R
        z = math.sin(rad) * ROT_R
        chord = 2.0 * ROT_R * math.tan(deg(360.0 / segments / 2.0)) + 0.5
        wall_yaw = -angle - 90.0          # tangent to the ring
        if index % 4 == 0:
            place(df, room, "Rot_Lintel{:02d}".format(index + 1),
                  (chord, 8.0, 1.8), (x, WALL_H - 4.0, z), yaw=wall_yaw,
                  color=PLASTER, material="Plaster")
        else:
            place(df, room, "Rot_Wall{:02d}".format(index + 1),
                  (chord, WALL_H, 1.8), (x, WALL_H / 2, z), yaw=wall_yaw,
                  color=PLASTER, material="Plaster")

    for step, (size, y) in enumerate([(34, WALL_H - 1.2), (24, WALL_H - 1.7), (14, WALL_H - 2.2)]):
        place(df, room, "Rot_Oculus{}".format(step + 1), (size, 0.3, size), (0, y, 0),
              color=(255, 248, 232), material="Neon", can_collide=False)

    shaft = place(df, room, "Rot_LightShaft", (10, 22, 10), (0, 12.0, 0),
                  color=(255, 250, 236), material="Neon", can_collide=False,
                  transparency=0.94, cast_shadow=False)
    dust(df, shaft, rate=7.0, size_val=0.26)

    oculus_light = Node("PointLight", df.next_ref())
    oculus_light.props.append(df.xml_str("Name", "OculusLight"))
    oculus_light.props.append(df.xml_color3("Color", 255, 244, 220))
    oculus_light.props.append(df.xml_float("Brightness", 1.5))
    oculus_light.props.append(df.xml_float("Range", 62.0))
    oculus_light.props.append(df.xml_bool("Shadows", True))
    shaft.add(oculus_light)

    for index in range(8):
        angle = 22.5 + index * 45.0
        rad = deg(angle)
        pilaster(df, room, "Rot_Column{:02d}".format(index + 1),
                 (math.cos(rad) * 36.0, 0.0, math.sin(rad) * 36.0), yaw=-angle - 90.0)

    # doorway labels sit inside the lintels, reading back into the rotunda
    for angle, text in [(180.0, "YEAR ONE\n2024 — 2025"),
                        (270.0, "YEAR TWO\n2025 — 2026"),
                        (0.0, "YEAR THREE\n2026 — 2027")]:
        rad = deg(angle)
        sign = place(df, room, "Rot_DoorSign{:03d}".format(int(angle)),
                     (11, 2.6, 0.22),
                     (math.cos(rad) * (ROT_R - 1.0), 21.6, math.sin(rad) * (ROT_R - 1.0)),
                     yaw=-angle - 90.0, color=CHARCOAL, material="SmoothPlastic",
                     can_collide=False)
        surface_text(df, sign, text, face=2, canvas=(560, 140), label_name="DoorLabel",
                     text_color=GOLD, bg=CHARCOAL, gui_name="DoorLabelGui")

    place(df, room, "Catalogue_Base", (1.6, 3.1, 1.6), (16.5, 1.55, 22.0), color=WALNUT, material="Wood")
    stand_top = place(df, room, "Catalogue_Top", (2.4, 0.26, 1.9), (16.5, 3.2, 22.0),
                      color=BRASS_DEEP, material="Metal")
    stand_top.props.append(df.xml_cf("CFrame", cf_euler(16.5, 3.2, 22.0, deg(-22), 0, 0)))
    ledger = place(df, room, "Catalogue_Ledger", (2.0, 0.12, 1.4), (16.5, 3.45, 22.0),
                   color=(244, 238, 224), material="SmoothPlastic", can_collide=False)
    museum_prompt(df, ledger, "Open the catalogue", "The museum catalogue", "Catalogue",
                  "rotunda", 1, max_dist=11.0)

    place(df, room, "Directory_Post", (1.3, 3.4, 1.3), (-16.5, 1.7, 22.0), color=WALNUT, material="Wood")
    directory = place(df, room, "Directory_Board", (6.0, 4.2, 0.28), (-16.5, 4.4, 22.0),
                      color=CHARCOAL_LIGHT, material="SmoothPlastic", can_collide=False)
    surface_text(df, directory,
                 "THIS WAY\n\nYEAR ONE — WEST\nYEAR TWO — NORTH\nYEAR THREE — EAST\n"
                 "LOWER ARCHIVE — THROUGH YEAR TWO",
                 face=2, canvas=(430, 320), label_name="DirectoryText",
                 text_color=(226, 216, 196), bg=CHARCOAL_LIGHT, gui_name="DirectoryGui")

    # abstract bronze: two forms joined by one band. No likenesses, no invented people.
    place(df, room, "Sculpture_Base", (7.0, 1.0, 7.0), (0, 0.5, -19.0), color=MARBLE_DARK, material="Marble")
    place(df, room, "Sculpture_Base2", (5.6, 0.6, 5.6), (0, 1.3, -19.0), color=MARBLE, material="Marble")
    form_a = place(df, room, "Sculpture_FormA", (1.1, 9.0, 1.1), (-1.5, 6.0, -19.0),
                   color=BRASS_DEEP, material="Metal", can_collide=False)
    form_a.props.append(df.xml_cf("CFrame", cf_euler(-1.5, 6.0, -19.0, deg(4), 0, deg(-7))))
    form_b = place(df, room, "Sculpture_FormB", (1.1, 9.0, 1.1), (1.5, 6.0, -19.0),
                   color=BRASS_DEEP, material="Metal", can_collide=False)
    form_b.props.append(df.xml_cf("CFrame", cf_euler(1.5, 6.0, -19.0, deg(-3), 0, deg(6))))
    band = place(df, room, "Sculpture_Band", (4.6, 0.45, 1.3), (0, 8.4, -19.0),
                 color=BRASS, material="Metal", can_collide=False)
    band.props.append(df.xml_cf("CFrame", cf_euler(0, 8.4, -19.0, 0, 0, deg(3))))

    bench(df, room, "Rot_BenchW", (-9.0, 0.0, -8.0), yaw=90.0, length=9.0)
    bench(df, room, "Rot_BenchE", (9.0, 0.0, -8.0), yaw=-90.0, length=9.0)

    # finale: a stone case at the centre, a lid that lifts, and the letter inside
    place(df, room, "Finale_Box", (7.2, 1.6, 7.2), (0, 0.8, 0), color=MARBLE_DARK, material="Marble")
    place(df, room, "Finale_BoxTop", (6.2, 0.5, 6.2), (0, 1.75, 0), color=MARBLE, material="Marble")
    lid = place(df, room, "Finale_Lid", (7.6, 0.8, 7.6), (0, 2.35, 0),
                color=MARBLE, material="Marble", attrs={"MoFinale": "Lid"})
    letter = place(df, room, "Finale_Letter", (1.8, 0.2, 2.6), (0, 1.8, 0),
                   color=(250, 244, 226), material="SmoothPlastic", can_collide=False,
                   attrs={"MoFinale": "Letter"})
    museum_prompt(df, letter, "Read the letter", "A letter, sealed", "Finale", "rotunda", 1,
                  max_dist=9.0, name="FinalePrompt", enabled=False)
    finale_spot = place(df, room, "Finale_Spot", (1.2, 0.5, 1.2), (0, 12.0, 0),
                        color=CHARCOAL, material="Metal", can_collide=False)
    spotlight(finale_spot, df=df, brightness=0.0, angle=32.0, range_studs=22.0,
              color=(255, 245, 226), name="FinaleSpot")

    for index, angle in enumerate((45.0, 135.0, 225.0, 315.0)):
        rad = deg(angle)
        lamp = place(df, room, "Rot_Wash{:02d}".format(index + 1), (0.8, 0.8, 0.8),
                     (math.cos(rad) * 38.0, 15.0, math.sin(rad) * 38.0),
                     color=CHARCOAL, material="Metal", can_collide=False)
        light = Node("PointLight", df.next_ref())
        light.props.append(df.xml_str("Name", "WashLight"))
        light.props.append(df.xml_color3("Color", 255, 226, 186))
        light.props.append(df.xml_float("Brightness", 0.85))
        light.props.append(df.xml_float("Range", 42.0))
        light.props.append(df.xml_bool("Shadows", False))
        lamp.add(light)

    sound(df, room, "Amb_rotunda", "", 0.3)
    return room


def rug_color(room_id):
    return {"year1": (86, 58, 42), "year2": (44, 52, 68),
            "year3": (78, 66, 34)}.get(room_id, (60, 56, 52))


def build_gallery(df, museum, room_id, axis, sign_dir, label, accent, slots,
                  empty_slot, cam_shots):
    """One gallery wing. axis 'x' = west/east wing, axis 'z' = north wing."""
    room = room_folder(df, museum, "Room_" + room_id)

    if axis == "x":
        near, far = 42.0 * sign_dir, 142.0 * sign_dir
        cx = (near + far) / 2.0
        length = abs(far - near) + 12
        place(df, room, "Corr_Floor", (length, 1.2, 2 * CORR_HALF), (cx, -0.6, 0),
              color=MARBLE, material="Marble")
        place(df, room, "Corr_Ceiling", (length, 0.8, 2 * CORR_HALF), (cx, CORR_H + 0.4, 0),
              color=CHARCOAL, material="Concrete")
        place(df, room, "Corr_WallA", (length, CORR_H, 1.2), (cx, CORR_H / 2, -CORR_HALF - 0.6),
              color=PLASTER, material="Plaster")
        place(df, room, "Corr_WallB", (length, CORR_H, 1.2), (cx, CORR_H / 2, CORR_HALF + 0.6),
              color=PLASTER, material="Plaster")
        place(df, room, "Corr_EndWall", (1.2, CORR_H, 2 * CORR_HALF + 2.4), (far, CORR_H / 2, 0),
              color=PLASTER, material="Plaster")
        place(df, room, "Corr_Rug", (length - 26, 0.08, 6.4), (cx, 0.05, 0),
              color=rug_color(room_id), material="Carpet", can_collide=False)
        sign = place(df, room, "Corr_Label", (0.22, 2.0, 10),
                     (near + 9.0 * sign_dir, 9.4, 0), color=CHARCOAL,
                     material="SmoothPlastic", can_collide=False)
        surface_text(df, sign, label, face=0 if sign_dir < 0 else 3, canvas=(620, 120),
                     label_name="WingLabel", text_color=accent, bg=CHARCOAL,
                     gui_name="WingLabelGui")
        bench(df, room, "Corr_Bench", (far - 6.0 * sign_dir, 0.0, 0.0), yaw=90.0, length=8.0)
    else:
        near, far = -42.0, -142.0
        cz = (near + far) / 2.0
        depth = abs(far - near)
        place(df, room, "Corr_Floor", (2 * CORR_HALF, 1.2, depth), (0, -0.6, cz),
              color=MARBLE, material="Marble")
        place(df, room, "Corr_Ceiling", (2 * CORR_HALF, 0.8, depth), (0, CORR_H + 0.4, cz),
              color=CHARCOAL, material="Concrete")
        place(df, room, "Corr_WallA", (1.2, CORR_H, depth), (-CORR_HALF - 0.6, CORR_H / 2, cz),
              color=PLASTER, material="Plaster")
        place(df, room, "Corr_WallB", (1.2, CORR_H, depth), (CORR_HALF + 0.6, CORR_H / 2, cz),
              color=PLASTER, material="Plaster")
        place(df, room, "Corr_Rug", (6.4, 0.08, depth - 26), (0, 0.05, cz),
              color=rug_color(room_id), material="Carpet", can_collide=False)
        sign = place(df, room, "Corr_Label", (10, 2.0, 0.22), (0, 9.4, near - 9.0),
                     color=CHARCOAL, material="SmoothPlastic", can_collide=False)
        surface_text(df, sign, label, face=2, canvas=(620, 120), label_name="WingLabel",
                     text_color=accent, bg=CHARCOAL, gui_name="WingLabelGui")
        bench(df, room, "Corr_Bench", (0.0, 0.0, far + 6.0), yaw=0.0, length=8.0)

    for index, slot in enumerate(slots, start=1):
        mount_frame(df, room, room_id, index, slot,
                    bright=0.35 if room_id == "archive" else 0.0)
    mount_frame(df, room, room_id, 1, empty_slot, empty=True, scale=0.92)

    for marker_name, marker_pos, look_name, look_pos in cam_shots:
        camera_marker(df, room, marker_name, marker_pos)
        camera_marker(df, room, look_name, look_pos)

    sound(df, room, "Amb_" + room_id, "", 0.3)
    return room


def build_archive(df, museum):
    room = room_folder(df, museum, "Room_Archive")
    fy = ARCHIVE_FLOOR
    place(df, room, "Arch_Floor", (56, 1.2, 48), (0, fy - 0.6, -168),
          color=(92, 86, 78), material="Concrete")
    place(df, room, "Arch_Ceiling", (56, 0.8, 44), (0, 11.4, -168),
          color=(20, 20, 22), material="Concrete")
    place(df, room, "Arch_WallW", (1.2, 17, 44), (-28, 3.5, -168), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_WallE", (1.2, 17, 44), (28, 3.5, -168), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_WallBack", (56, 17, 1.2), (0, 3.5, -190), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_WallFrontL", (18, 17, 1.2), (-19, 3.5, -146), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_WallFrontR", (18, 17, 1.2), (19, 3.5, -146), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_WallFrontTop", (20, 6, 1.2), (0, 9, -146), color=ARCHIVE_WALL, material="Brick")

    for side in (-1, 1):
        place(df, room, "Arch_StairWall{}".format("W" if side < 0 else "E"),
              (1.2, 17, 4.6), (side * 8.6, 3.5, -144.6), color=ARCHIVE_WALL, material="Brick")
    place(df, room, "Arch_StairCeiling", (18.4, 0.8, 4.6), (0, 16.4, -144.6),
          color=CHARCOAL, material="Concrete")

    for step in range(5):
        top = -(step + 1)
        height = top - fy
        if height <= 0.01:
            continue
        place(df, room, "Arch_Step{}".format(step + 1), (16, height, 1.02),
              (0, fy + height / 2.0, -142.5 - step * 1.0),
              color=(78, 73, 67), material="Concrete")

    place(df, room, "Arch_LampCord", (0.2, 6.0, 0.2), (0, 8.0, -168), color=(30, 30, 32), material="Metal")
    lamp = place(df, room, "Arch_Lamp", (1.6, 1.0, 1.6), (0, 5.2, -168),
                 color=(255, 232, 190), material="Neon", can_collide=False)
    lamp_light = Node("PointLight", df.next_ref())
    lamp_light.props.append(df.xml_str("Name", "ArchiveLamp"))
    lamp_light.props.append(df.xml_color3("Color", 255, 226, 180))
    lamp_light.props.append(df.xml_float("Brightness", 1.1))
    lamp_light.props.append(df.xml_float("Range", 34.0))
    lamp_light.props.append(df.xml_bool("Shadows", True))
    lamp.add(lamp_light)

    bench(df, room, "Arch_Bench", (0.0, fy, -176.0), yaw=0.0, length=7.0)

    for index, slot in enumerate(ARCHIVE_SLOTS, start=1):
        mount_frame(df, room, "archive", index, slot, bright=0.35, base_y=fy)

    for marker_name, marker_pos, look_name, look_pos in CAMERA_SHOTS["archive"]:
        camera_marker(df, room, marker_name, marker_pos)
        camera_marker(df, room, look_name, look_pos)

    sound(df, room, "Amb_archive", "", 0.35)
    return room




# ============================================================================
#  DETAIL PASS: what turns six boxes into a museum
# ============================================================================

SOFT_WHITE = (236, 231, 219)
VELVET = (118, 26, 34)
DARK_BRASS = (120, 92, 26)


def trim(df, parent, name, size, pos, yaw=0.0, color=SOFT_WHITE, material="Plaster"):
    return place(df, parent, name, size, pos, yaw=yaw, color=color, material=material,
                 can_collide=False, cast_shadow=False)


def wall_panel(df, parent, room, title, subtitle, pos, yaw, size=(7.6, 5.2, 0.3),
               text_color=(232, 224, 206)):
    """A framed introduction panel. The title is set here; the paragraph is filled
    at runtime from Story.Wings so there is only one copy of the writing."""
    x, y, z = pos
    nx, nz = (0, 1) if yaw == 0 else (0, -1) if yaw == 180 else (1, 0) if yaw == 90 else (-1, 0)
    place(df, parent, "Panel_{}".format(room), size, (x, y, z), yaw=yaw,
          color=CHARCOAL, material="Plaster", can_collide=False)
    # brass surround
    width, height = size[0], size[1]
    for name, part_size, offset in (
            ("Top", (width + 0.5, 0.34, 0.36), (0, height / 2 + 0.17)),
            ("Bottom", (width + 0.5, 0.34, 0.36), (0, -height / 2 - 0.17)),
            ("Left", (0.34, height + 0.7, 0.36), (-width / 2 - 0.17, 0)),
            ("Right", (0.34, height + 0.7, 0.36), (width / 2 + 0.17, 0))):
        along = offset[0] * nx + offset[1] * 0
        trim(df, parent, "Panel_{}_Frame{}".format(room, name), part_size,
             (x + nx * 0.16 + (offset[0] if nz == 0 else 0),
              y + offset[1],
              z + nz * 0.16 + (offset[0] if nz != 0 else 0)),
             yaw=yaw, color=BRASS_DEEP, material="Metal")
    text_part = place(df, parent, "Panel_{}_Text".format(room),
                      (width - 1.2, height - 1.2, 0.1),
                      (x + nx * 0.22, y, z + nz * 0.22), yaw=yaw,
                      color=CHARCOAL, material="SmoothPlastic", can_collide=False)
    surface_text(df, text_part, title, face=2, canvas=(520, 90), label_name="PanelTitle",
                 text_color=GOLD, bg=CHARCOAL, gui_name="PanelGui")
    body = place(df, parent, "Panel_{}_Body".format(room),
                 (width - 1.4, height - 2.1, 0.06),
                 (x + nx * 0.24, y - 0.95, z + nz * 0.24), yaw=yaw,
                 color=CHARCOAL, material="SmoothPlastic", can_collide=False)
    surface_text(df, body, subtitle, face=2, canvas=(520, 200), label_name="PanelText",
                 text_color=text_color, bg=CHARCOAL, gui_name="PanelBodyGui")
    return text_part


def architrave(df, parent, name, pos, axis, span, yaw=0.0, height=15.6):
    """Door surround: two jambs and a head. axis 'x' means the door faces along X."""
    x, y, z = pos
    if axis == "x":
        for side in (-1, 1):
            trim(df, parent, "{}_Jamb{}".format(name, "A" if side < 0 else "B"),
                 (0.9, height, 1.0), (x, height / 2, z + side * span / 2), color=MARBLE_DARK,
                 material="Marble")
        trim(df, parent, name + "_Head", (0.9, 0.9, span + 1.0),
             (x, height + 0.4, z), color=MARBLE_DARK, material="Marble")
    else:
        for side in (-1, 1):
            trim(df, parent, "{}_Jamb{}".format(name, "A" if side < 0 else "B"),
                 (1.0, height, 0.9), (x + side * span / 2, height / 2, z), color=MARBLE_DARK,
                 material="Marble")
        trim(df, parent, name + "_Head", (span + 1.0, 0.9, 0.9),
             (x, height + 0.4, z), color=MARBLE_DARK, material="Marble")


def stanchion(df, parent, name, pos):
    x, y, z = pos
    trim(df, parent, name + "_Base", (0.95, 0.16, 0.95), (x, y + 0.08, z),
         color=BRASS_DEEP, material="Metal")
    trim(df, parent, name + "_Stem", (0.2, 2.1, 0.2), (x, y + 1.15, z),
         color=BRASS, material="Metal")
    place(df, parent, name + "_Knob", (0.36, 0.36, 0.36), (x, y + 2.3, z),
          color=BRASS, material="Metal", shape="Ball", can_collide=False)


def rope(df, parent, name, size, pos, yaw=0.0):
    return place(df, parent, name, size, pos, yaw=yaw, color=VELVET, material="Fabric")


def df_folder(museum, name):
    """Find a room folder by name inside the Museum folder."""
    for child in museum.children:
        for prop in child.props:
            if prop.startswith('<string name="Name">'):
                if name in prop:
                    return child
    raise KeyError("no folder named " + name)


def detail_corridor(df, museum, room_id, axis, sign_dir, near, far, accent, title):
    folder = df_folder(museum, "Room_" + room_id)
    length = abs(far - near) - 4.0
    centre = (near + far) / 2.0
    for side in (-1, 1):
        if axis == "x":
            z = side * (CORR_HALF + 0.12)
            trim(df, folder, "Trim_{}_Skirt{}".format(room_id, side), (length, 0.55, 0.2),
                 (centre, 0.28, z), color=SOFT_WHITE, material="Plaster")
            trim(df, folder, "Trim_{}_Dado{}".format(room_id, side), (length, 0.22, 0.2),
                 (centre, 3.1, z), color=SOFT_WHITE, material="Plaster")
            trim(df, folder, "Trim_{}_PictureRail{}".format(room_id, side), (length, 0.28, 0.24),
                 (centre, 11.5, z), color=MARBLE_DARK, material="Marble")
            trim(df, folder, "Trim_{}_Cornice{}".format(room_id, side), (length, 0.5, 0.3),
                 (centre, 15.3, z), color=SOFT_WHITE, material="Plaster")
        else:
            x = side * (CORR_HALF + 0.12)
            trim(df, folder, "Trim_{}_Skirt{}".format(room_id, side), (0.2, 0.55, length),
                 (x, 0.28, centre), color=SOFT_WHITE, material="Plaster")
            trim(df, folder, "Trim_{}_Dado{}".format(room_id, side), (0.2, 0.22, length),
                 (x, 3.1, centre), color=SOFT_WHITE, material="Plaster")
            trim(df, folder, "Trim_{}_PictureRail{}".format(room_id, side), (0.24, 0.28, length),
                 (x, 11.5, centre), color=MARBLE_DARK, material="Marble")
            trim(df, folder, "Trim_{}_Cornice{}".format(room_id, side), (0.3, 0.5, length),
                 (x, 15.3, centre), color=SOFT_WHITE, material="Plaster")

    # wall washers, one every ~25 studs, alternating sides
    for index in range(4):
        wheel = near + sign_dir * (12.0 + index * 25.0)
        side = -1 if index % 2 == 0 else 1
        if axis == "x":
            pos = (wheel, 12.8, side * (CORR_HALF - 0.35))
        else:
            pos = (side * (CORR_HALF - 0.35), 12.8, wheel)
        lamp = place(df, folder, "Trim_{}_Wash{}".format(room_id, index + 1), (0.5, 0.22, 0.9) if axis == "x"
                     else (0.9, 0.22, 0.5), pos, color=CHARCOAL, material="Metal", can_collide=False)
        light = Node("PointLight", df.next_ref())
        light.props.append(df.xml_str("Name", "WashLight"))
        light.props.append(df.xml_color3("Color", 255, 238, 210))
        light.props.append(df.xml_float("Brightness", 0.55))
        light.props.append(df.xml_float("Range", 26.0))
        light.props.append(df.xml_bool("Shadows", False))
        lamp.add(light)

    # wing introduction panel in the gap between the first two exhibits
    wheel = near + sign_dir * 22.0
    if axis == "x":
        wall_panel(df, folder, room_id, title, "", (wheel, 6.6, -CORR_HALF + 0.05), yaw=0)
    else:
        wall_panel(df, folder, room_id, title, "", (-CORR_HALF + 0.05, 6.6, wheel), yaw=90)

    # door surround at the rotunda end
    if axis == "x":
        architrave(df, folder, "Trim_{}_Door".format(room_id), (near - sign_dir * 0.6, 0, 0),
                   axis="x", span=2 * CORR_HALF + 1.4)
    else:
        architrave(df, folder, "Trim_{}_Door".format(room_id), (0, 0, near + 0.6),
                   axis="z", span=2 * CORR_HALF + 1.4)


def detail_rotunda(df, museum):
    folder = df_folder(museum, "Room_Rotunda")
    segments = 16
    for index in range(segments):
        angle = index * (360.0 / segments)
        rad = deg(angle)
        x = math.cos(rad) * 41.1
        z = math.sin(rad) * 41.1
        chord = 2.0 * ROT_R * math.tan(deg(360.0 / segments / 2.0)) + 0.4
        wall_yaw = -angle - 90.0
        trim(df, folder, "Rot_Skirt{:02d}".format(index + 1), (chord, 0.6, 0.22),
             (x, 0.31, z), yaw=wall_yaw, color=SOFT_WHITE, material="Plaster")
        trim(df, folder, "Rot_Dado{:02d}".format(index + 1), (chord, 0.24, 0.22),
             (x, 3.1, z), yaw=wall_yaw, color=SOFT_WHITE, material="Plaster")
        trim(df, folder, "Rot_Cornice{:02d}".format(index + 1), (chord, 0.62, 0.4),
             (math.cos(rad) * 40.9, 25.1, math.sin(rad) * 40.9), yaw=wall_yaw,
             color=SOFT_WHITE, material="Plaster")

    # ceiling coffers under the oculus
    for index in range(4):
        offset = -30.0 + index * 20.0
        trim(df, folder, "Rot_CofferX{}".format(index + 1), (84, 0.9, 1.2),
             (0, 25.45, offset), color=CHARCOAL_LIGHT, material="Plaster")
        trim(df, folder, "Rot_CofferZ{}".format(index + 1), (1.2, 0.9, 84),
             (offset, 25.45, 0), color=CHARCOAL_LIGHT, material="Plaster")

    # inlaid ring in the floor
    for index in range(12):
        angle = index * 30.0
        rad = deg(angle)
        trim(df, folder, "Rot_Inlay{:02d}".format(index + 1), (3.2, 0.1, 0.5),
             (math.cos(rad) * 20.0, 0.06, math.sin(rad) * 20.0), yaw=-angle,
             color=MARBLE_DARK, material="Marble")

    # title cartouche over the doors from the entrance hall
    cartouche = place(df, folder, "Rot_TitleCartouche", (30, 3.6, 0.5), (0, 21.4, 40.5),
                      color=CHARCOAL, material="Plaster", can_collide=False)
    surface_text(df, cartouche, "THE MUSEUM OF US\nEST. 25 · 02 · 2024", face=5,
                 canvas=(760, 130), label_name="CartoucheText", text_color=GOLD,
                 bg=CHARCOAL, gui_name="CartoucheGui")

    # velvet rope around the case at the centre
    for index, (sx, sz) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        stanchion(df, folder, "Rot_Stanchion{}".format(index + 1), (sx * 6.6, 0.0, sz * 6.6))
    rope(df, folder, "Rot_RopeN", (13.2, 0.14, 0.14), (0, 2.2, -6.6))
    rope(df, folder, "Rot_RopeS", (13.2, 0.14, 0.14), (0, 2.2, 6.6))
    rope(df, folder, "Rot_RopeW", (0.14, 0.14, 13.2), (-6.6, 2.2, 0))
    rope(df, folder, "Rot_RopeE", (0.14, 0.14, 13.2), (6.6, 2.2, 0))

    # low marble kerb around the sculpture
    for index, (size, pos) in enumerate((
            ((11.4, 0.36, 0.4), (0, 0.18, -24.2)),
            ((11.4, 0.36, 0.4), (0, 0.18, -13.8)),
            ((0.4, 0.36, 10.8), (-5.6, 0.18, -19.0)),
            ((0.4, 0.36, 10.8), (5.6, 0.18, -19.0)))):
        trim(df, folder, "Rot_Kerb{}".format(index + 1), size, pos,
             color=MARBLE_DARK, material="Marble")


def detail_vestibule(df, museum):
    folder = df_folder(museum, "Room_Vestibule")
    # checkerboard inlay
    for gx in range(6):
        for gz in range(6):
            x = -6.6 + gx * 2.2 + 1.1
            z = 45.4 + gz * 2.2 + 1.1
            colour = MARBLE if (gx + gz) % 2 == 0 else (150, 142, 130)
            trim(df, folder, "Vest_Tile{}_{}".format(gx + 1, gz + 1), (2.16, 0.1, 2.16),
                 (x, 0.06, z), color=colour, material="Marble")

    # visitor services niche on the west wall
    trim(df, folder, "Vest_DeskCounter", (1.9, 0.28, 5.4), (-6.9, 3.2, 57.0),
         color=WALNUT, material="Wood")
    grille = place(df, folder, "Vest_DeskSign", (0.16, 2.4, 5.2), (-7.9, 4.7, 57.0),
                   color=CHARCOAL_LIGHT, material="SmoothPlastic", can_collide=False)
    surface_text(df, grille, "VISITOR SERVICES\n\nONE VISITOR AT A TIME\n\nPLEASE SIGN THE BOOK",
                 face=0, canvas=(430, 240), label_name="DeskText", text_color=(232, 224, 206),
                 bg=CHARCOAL_LIGHT, gui_name="DeskGui")
    desk_lamp = place(df, folder, "Vest_DeskLamp", (0.5, 0.7, 0.5), (-6.6, 3.7, 59.2),
                      color=(255, 236, 198), material="Neon", can_collide=False)
    lamp_light = Node("PointLight", df.next_ref())
    lamp_light.props.append(df.xml_str("Name", "DeskLight"))
    lamp_light.props.append(df.xml_color3("Color", 255, 226, 180))
    lamp_light.props.append(df.xml_float("Brightness", 1.0))
    lamp_light.props.append(df.xml_float("Range", 18.0))
    lamp_light.props.append(df.xml_bool("Shadows", False))
    desk_lamp.add(lamp_light)

    # floor plan board on the east wall
    board = place(df, folder, "Vest_PlanBoard", (0.22, 3.6, 5.8), (7.9, 4.4, 45.8),
                  color=CHARCOAL_LIGHT, material="SmoothPlastic", can_collide=False)
    surface_text(df, board,
                 "THE BUILDING\n\n"
                 "      YEAR TWO\n         |\n"
                 "YEAR ONE - ROTUNDA - YEAR THREE\n"
                 "         |\n"
                 "      ENTRANCE\n\n"
                 "THE LOWER ARCHIVE IS DOWN THE STAIRS IN YEAR TWO",
                 face=3, canvas=(430, 320), label_name="PlanText",
                 text_color=(226, 216, 196), bg=CHARCOAL_LIGHT, gui_name="PlanGui")

    # doormat inside the doors
    trim(df, folder, "Vest_Doormat", (5.8, 0.1, 2.6), (0, 0.07, 62.0),
         color=(52, 44, 38), material="Fabric")


def detail_archive(df, museum):
    folder = df_folder(museum, "Room_Archive")
    architrave(df, folder, "Arch_DoorTrim", (0, 0, -145.7), axis="z", span=20.4)

    for side in (-1, 1):
        rail = place(df, folder, "Arch_Handrail{}".format("W" if side < 0 else "E"),
                     (0.16, 0.16, 7.6), (side * 7.2, -1.4, -144.5), pitch=135.0,
                     color=BRASS_DEEP, material="Metal", can_collide=False)
        for index in range(3):
            trim(df, folder, "Arch_Baluster{}{}".format("W" if side < 0 else "E", index + 1),
                 (0.1, 1.3, 0.1), (side * 7.2, 0.35 - index * 1.0, -142.6 - index * 1.4),
                 color=BRASS_DEEP, material="Metal")

    wall_panel(df, folder, "archive", "THE LOWER ARCHIVE", "",
               (27.3, -5.0 + 6.6, -158.0), yaw=-90)

    for index, side in enumerate((-1, 1)):
        sconce = place(df, folder, "Arch_Sconce{}".format(index + 1), (0.5, 0.9, 0.5),
                       (side * 22.0, 3.4, -189.4), color=(255, 228, 186), material="Neon",
                       can_collide=False)
        light = Node("PointLight", df.next_ref())
        light.props.append(df.xml_str("Name", "SconceLight"))
        light.props.append(df.xml_color3("Color", 255, 224, 178))
        light.props.append(df.xml_float("Brightness", 0.8))
        light.props.append(df.xml_float("Range", 22.0))
        light.props.append(df.xml_bool("Shadows", False))
        sconce.add(light)


def build_details(df, museum):
    detail_corridor(df, museum, "year1", "x", -1, -42.0, -142.0, AMBER, "YEAR ONE")
    detail_corridor(df, museum, "year2", "z", -1, -42.0, -142.0, BLUE, "YEAR TWO")
    detail_corridor(df, museum, "year3", "x", 1, 42.0, 142.0, GOLD, "YEAR THREE")
    detail_rotunda(df, museum)
    detail_vestibule(df, museum)
    detail_archive(df, museum)


def build_all(df, ws):
    # a Model, not a Folder, so the whole building can be marked Persistent and
    # survive instance streaming: the museum must never pop in around you
    museum = df.model(ws, "Museum", attrs={"MoPersistent": True})
    build_vestibule(df, museum)
    rotunda = build_rotunda(df, museum)
    build_gallery(df, museum, "year1", "x", -1, "YEAR ONE  ·  2024 — 2025", AMBER,
                  YEAR1_SLOTS, EMPTY_SLOTS["year1"], CAMERA_SHOTS["year1"])
    build_gallery(df, museum, "year2", "z", -1, "YEAR TWO  ·  2025 — 2026", BLUE,
                  YEAR2_SLOTS, EMPTY_SLOTS["year2"], CAMERA_SHOTS["year2"])
    build_gallery(df, museum, "year3", "x", 1, "YEAR THREE  ·  2026 — 2027", GOLD,
                  YEAR3_SLOTS, EMPTY_SLOTS["year3"], CAMERA_SHOTS["year3"])
    build_archive(df, museum)

    stars = df.folder(museum, "Keepsakes")
    for index, pos in KEEPSAKES:
        brass_star(df, stars, index, pos)

    for shot in ("intro", "finale"):
        for marker_name, marker_pos, look_name, look_pos in CAMERA_SHOTS[shot]:
            camera_marker(df, rotunda, marker_name, marker_pos)
            camera_marker(df, rotunda, look_name, look_pos)

    build_details(df, museum)
    return museum
