#!/usr/bin/env python3
"""The second ring: twelve more districts, so the world is twenty-one of them.

`districts.py` holds the first nine, built when the world was one museum and its
immediate surroundings. This file holds everything added afterwards, and it uses
exactly the same vocabulary so the two halves read as one place:

    * a landmark you can see from the road
    * a route through it that passes the memory objects
    * edges that are dressed, middles that are left open
    * interiors wherever a building exists, because a door you cannot open is a lie

Nothing here invents a personal memory. Every object is an empty frame with a key;
every plaque is blank brass; every date plate says `MONTH 01` or `YEAR ONE`, not a
date that belongs to somebody.

Coordinates are in studs, x east, z south, ground at y = 0.
"""

import math

from museum_core import deg, place
from world_core import (AMBER, ASPHALT, BAKED_LIGHT, BRICK, BRICK_PALE, CRYSTAL,
                        DIRT, GLASS, GRASS, GRASS_DARK, LEAF_BLOSSOM, LEAF_DARK,
                        NEON_CYAN, NEON_PINK, PLASTER, PLASTER_WARM, ROOF,
                        ROOF_SLATE, STONE, STONE_DARK, WATER, WOOD, WOOD_DARK,
                        bench, bin_, bush, crosswalk, cylinder, facade, fence,
                        flowerbed, fountain, gazebo, gate, hedge, house,
                        lantern_post, memory_object, npc, picnic_table,
                        playground, plaza_tile, railing, rect_ground, road, rock,
                        shopfront, sign_plate, slab, sphere, statue, street_sign,
                        streetlamp, trail, tree, water, zone)

# ---------------------------------------------------------------- the table --

DISTRICTS = [
    # id, label, bounds (x0, x1, z0, z1), area colour, ground material
    ("beginning", "THE BEGINNING OF US", (-1060, -750, 380, 660), (142, 168, 116), "Grass"),
    ("conversations", "THE CONVERSATIONS", (-1450, -1120, 100, 420), (150, 144, 130), "Slate"),
    ("atelier", "THE ANIMATION ATELIER", (-1450, -1000, -450, -100), (128, 116, 104), "WoodPlanks"),
    ("sound", "THE SOUND GARDEN", (-1000, -600, -750, -350), (110, 140, 96), "Grass"),
    ("monthsary", "THE MONTHSARY BOULEVARD", (-300, 300, 1200, 1520), (188, 176, 158), "Slate"),
    ("theater", "THE MEMORY THEATER", (-800, -380, 1200, 1540), (96, 92, 100), "Slate"),
    ("festival", "THE FESTIVAL OF MEMORIES", (380, 980, 1180, 1620), (140, 152, 108), "Grass"),
    ("distance", "THE DISTANCE BETWEEN US", (820, 1400, 60, 460), (118, 122, 132), "Slate"),
    ("citylights", "THE CITY OF LIGHTS", (900, 1500, 560, 1020), (86, 86, 96), "Slate"),
    ("seasons", "THE VALLEY OF SEASONS", (950, 1550, -520, -60), (150, 168, 124), "Grass"),
    ("observatory", "THE OBSERVATORY OF OUR YEARS", (1600, 2100, 620, 1100), (110, 116, 136), "Slate"),
    ("infinite", "THE INFINITE ARCHIVE", (600, 1150, -880, -520), (132, 128, 120), "Slate"),
]

DISTRICT_IDS = [row[0] for row in DISTRICTS]
DISTRICT_BOUNDS = {row[0]: row[2] for row in DISTRICTS}

MEMORY_KEYS = {
    "beginning": ["w_begin_1", "w_begin_2", "w_begin_3"],
    "conversations": ["w_talk_1", "w_talk_2", "w_talk_3"],
    "atelier": ["w_atelier_1", "w_atelier_2", "w_atelier_3"],
    "sound": ["w_sound_1", "w_sound_2", "w_sound_3"],
    "monthsary": ["w_month_1", "w_month_2", "w_month_3"],
    "theater": ["w_theater_1", "w_theater_2", "w_theater_3"],
    "festival": ["w_fest_1", "w_fest_2", "w_fest_3"],
    "distance": ["w_distance_1", "w_distance_2", "w_distance_3"],
    "citylights": ["w_lights_1", "w_lights_2", "w_lights_3"],
    "seasons": ["w_season_1", "w_season_2", "w_season_3", "w_season_4"],
    "observatory": ["w_star_1", "w_star_2", "w_star_3"],
    "infinite": ["w_infinite_1", "w_infinite_2", "w_infinite_3"],
}

NPC_IDS = ["npc_witness", "npc_reader", "npc_animator", "npc_composer", "npc_planner",
           "npc_usher", "npc_vendor", "npc_conductor", "npc_neon", "npc_herbalist",
           "npc_astronomer", "npc_librarian"]

GOLD = (201, 162, 39)
BRASS = (176, 142, 62)


def _root(df, root, district_id):
    return df.folder(root, "District_" + district_id, attrs={"MoDistrict": district_id})


def _plinth(df, folder, key, pos, index, yaw=0.0):
    x, y, z = pos
    place(df, folder, "Plinth_" + key, (3.6, 1.2, 3.6), (x, y + 0.6, z), yaw=yaw,
          color=STONE, material="Slate", can_collide=True, cast_shadow=False)
    return memory_object(df, folder, key, (x, y + 1.6, z), index=index)


def _room(df, folder, name, cx, cz, width, depth, height=18.0, colour=PLASTER,
          door="south", floor_colour=(138, 130, 120), y0=0.0, light=True,
          door_width=10.0):
    """A room you can walk into: floor, four walls, a ceiling, one door gap.

    Interiors are the difference between a facade and a place, and they cost
    eleven parts. The door is left as a gap in one wall rather than a part that
    swings, because a swinging door needs a hinge script for no gain.
    """
    slab(df, folder, name + "_Floor", cx, cz, width, depth, floor_colour,
         material="Slate", top=y0 + 0.2, thickness=1.4, can_collide=True,
         cast_shadow=False)
    wall = (width, height, 0.8)
    half_w = width / 2.0
    half_d = depth / 2.0
    # north and south walls, split around the door when it is there
    for side, z_off in (("north", -half_d), ("south", half_d)):
        if door == side:
            gap = door_width / 2.0
            left = half_w - gap
            place(df, folder, "{}_Wall{}{}".format(name, side.title(), "A"),
                  (left, height, 0.8), (cx - (gap + left / 2.0), y0 + height / 2.0,
                                        cz + z_off), color=colour, material="Concrete")
            place(df, folder, "{}_Wall{}{}".format(name, side.title(), "B"),
                  (left, height, 0.8), (cx + (gap + left / 2.0), y0 + height / 2.0,
                                        cz + z_off), color=colour, material="Concrete")
        else:
            place(df, folder, name + "_Wall" + side.title(), wall,
                  (cx, y0 + height / 2.0, cz + z_off), color=colour,
                  material="Concrete")
    for side, x_off in (("west", -half_w), ("east", half_w)):
        if door == side:
            gap = door_width / 2.0
            rest = half_d - gap
            place(df, folder, "{}{}A".format(name, side.title()), (0.8, height, rest),
                  (cx + x_off, y0 + height / 2.0, cz - (gap + rest / 2.0)),
                  color=colour, material="Concrete")
            place(df, folder, "{}{}B".format(name, side.title()), (0.8, height, rest),
                  (cx + x_off, y0 + height / 2.0, cz + (gap + rest / 2.0)),
                  color=colour, material="Concrete")
        else:
            place(df, folder, name + side.title(), (0.8, height, depth),
                  (cx + x_off, y0 + height / 2.0, cz), color=colour,
                  material="Concrete")
    place(df, folder, name + "_Ceiling", (width + 0.6, 0.8, depth + 0.6),
          (cx, y0 + height + 0.4, cz), color=ROOF_SLATE, material="Slate",
          can_collide=True, cast_shadow=True)
    if light:
        for index in range(2):
            lx = cx + (-width / 4.0 if index == 0 else width / 4.0)
            lamp = place(df, folder, "{}_Lamp{}".format(name, index + 1),
                         (3.0, 0.3, 3.0), (lx, y0 + height - 1.2, cz),
                         color=(250, 238, 210), material="Neon",
                         can_collide=False, cast_shadow=False,
                         attrs={"MoNightLight": True})
            df.point_light(lamp, (255, 238, 206), brightness=0.9,
                           range_studs=26.0, name="RoomLight")
    return name


def _shelf(df, folder, name, pos, yaw=0.0, width=12.0, height=9.0):
    x, y, z = pos
    place(df, folder, name, (width, height, 1.6), (x, y + height / 2.0, z), yaw=yaw,
          color=WOOD_DARK, material="WoodPlanks")
    for level in range(1, 4):
        place(df, folder, "{}_Shelf{}".format(name, level), (width - 0.6, 0.25, 1.9),
              (x, y + level * (height / 4.0), z), yaw=yaw, color=WOOD,
              material="Wood", can_collide=False, cast_shadow=False)
    # books: one block per shelf, so a shelf is nine parts and still reads full
    for level in range(3):
        place(df, folder, "{}_Books{}".format(name, level + 1), (width - 1.4, 1.5, 1.1),
              (x, y + 1.0 + level * (height / 4.0), z + 0.3), yaw=yaw,
              color=(120 + (level * 37) % 80, 90 + (level * 23) % 60, 80),
              material="Fabric", can_collide=False, cast_shadow=False)


# ------------------------------------------------------- 03 the beginning --

def build_beginning(df, root):
    folder = _root(df, root, "beginning")
    # a warm meadow with a path that runs like a timeline, east to west
    rect_ground(df, folder, "Begin_Meadow", -1060, -750, 380, 660, (146, 168, 116),
                material="Grass", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Grass"})
    trail(df, folder, "Begin_Path", (-770, 470), (-1020, 470), width=10.0, lamp_every=0.0)

    # the meeting place: a low shelter with two seats facing each other
    slab(df, folder, "Begin_NookFloor", -980, 470, 44, 34, STONE, material="Slate",
         top=0.35, thickness=1.0, can_collide=True, cast_shadow=False)
    for index in range(4):
        px = -1000 + index * 13.0
        for side in (-1, 1):
            place(df, folder, "Begin_NookPost{}{}".format(index, "A" if side < 0 else "B"),
                  (0.8, 11.0, 0.8), (px, 5.5, 470 + side * 15.0),
                  color=(232, 226, 210), material="Wood")
    place(df, folder, "Begin_NookRoof", (46, 0.8, 34), (-980, 11.2, 470),
          color=ROOF, material="Slate", can_collide=False, cast_shadow=True)
    bench(df, folder, "Begin_NookSeatA", (-986, 0.35, 458), yaw=0.0, length=8.0)
    bench(df, folder, "Begin_NookSeatB", (-986, 0.35, 482), yaw=180.0, length=8.0)

    # the message wall: panelled frames, every one of them blank brass
    for index in range(3):
        wall_x = -790.0 - index * 12.0
        place(df, folder, "Begin_MessageWall{}".format(index + 1),
              (10.0, 16.0, 1.4), (wall_x, 8.0, 420.0), color=BRICK_PALE,
              material="Brick")
        for cell in range(3):
            place(df, folder, "Begin_MessageCell{}_{}".format(index + 1, cell + 1),
                  (2.6, 3.0, 0.3), (wall_x - 3.0 + cell * 3.0, 12.0, 419.2),
                  color=(60, 56, 50), material="SmoothPlastic",
                  can_collide=False, cast_shadow=False)
            place(df, folder, "Begin_MessagePlate{}_{}".format(index + 1, cell + 1),
                  (2.1, 2.4, 0.12), (wall_x - 3.0 + cell * 3.0, 12.0, 419.0),
                  color=(198, 168, 96), material="Metal",
                  can_collide=False, cast_shadow=False,
                  attrs={"MoPlaque": "message", "MoBlank": True})
    sign_plate(df, folder, "Begin_MessageSign", "THE WALL OF MESSAGES",
               (-803.0, 17.6, 419.0), yaw=180.0, size=(34.0, 2.6, 0.2),
               canvas=(760, 120), text_color=GOLD, bg=(34, 30, 26))

    # the chronological path: twelve steles with blank date plates
    for index in range(12):
        sx = -830.0 - index * 16.0
        sz = 500.0 + (6.0 if index % 2 == 0 else -6.0)
        place(df, folder, "Begin_Stele{:02d}".format(index + 1), (7.0, 1.4, 5.0),
              (sx, 0.7, sz), color=STONE, material="Slate", cast_shadow=False)
        place(df, folder, "Begin_SteleStem{:02d}".format(index + 1), (2.6, 5.0, 2.6),
              (sx, 3.2, sz), color=STONE_DARK, material="Slate")
        place(df, folder, "Begin_StelePlate{:02d}".format(index + 1), (4.6, 2.0, 0.16),
              (sx, 6.2, sz - 1.35), yaw=180.0, color=BRASS, material="Metal",
              can_collide=False, cast_shadow=False,
              attrs={"MoPlaque": "date", "MoBlank": True})
        lantern_post(df, folder, "Begin_SteleLamp{:02d}".format(index + 1),
                     (sx, 0.0, sz + 5.0), height=5.0, range_studs=12.0)

    _plinth(df, folder, "w_begin_1", (-800.0, 0.0, 470.0), 1)
    _plinth(df, folder, "w_begin_2", (-980.0, 0.35, 470.0), 2)
    _plinth(df, folder, "w_begin_3", (-960.0, 0.0, 556.0), 3)

    npc(df, folder, "Npc_Witness", (-940.0, 0.0, 500.0), yaw=140.0,
        npc_id="npc_witness", title="the witness", shirt=(150, 122, 96))
    statue(df, folder, "Begin_TwoStones", (-1010.0, 0.0, 414.0), yaw=0.0,
           text="", color=STONE)
    for index in range(4):
        tree(df, folder, "Begin_Tree{:02d}".format(index + 1),
             (-1040.0 + index * 70.0, 0.0, 610.0), kind="broadleaf",
             scale=1.05, seed=index + 3)
        bush(df, folder, "Begin_Bush{:02d}".format(index + 1),
             (-820.0 + index * 12.0, 0.0, 630.0), size=3.0)
    flowerbed(df, folder, "Begin_Flowers", -900.0, 430.0, 60.0, 14.0, seed=5)
    bench(df, folder, "Begin_BenchA", (-860.0, 0.0, 540.0), yaw=270.0, length=7.0)
    bin_(df, folder, "Begin_Bin", (-846.0, 0.0, 534.0))
    zone(df, folder, "Begin_Zone", "district_beginning", (-905.0, 8.0, 470.0),
         (300.0, 20.0, 280.0), kind="District")
    return folder


# --------------------------------------------------- 09 the conversations --

def build_conversations(df, root):
    folder = _root(df, root, "conversations")
    rect_ground(df, folder, "Talk_Court", -1450, -1120, 100, 420, (152, 146, 132),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    plaza_tile(df, folder, "Talk_Tiles", -1285.0, 260.0, 320.0, 300.0, seed=21,
               base=(160, 154, 140), accent=(150, 144, 130), budget=120)

    # the reading hall: one long room, twelve terminals, warm lamps
    _room(df, folder, "Talk_Hall", -1285.0, 250.0, 210.0, 120.0, height=20.0,
          colour=BRICK_PALE, door="east", floor_colour=(122, 110, 96))
    sign_plate(df, folder, "Talk_HallSign", "THE CONVERSATIONS", (-1178.0, 17.0, 250.0),
               yaw=90.0, size=(40.0, 3.0, 0.2), canvas=(820, 120),
               text_color=GOLD, bg=(30, 28, 26))
    for index in range(12):
        column = index % 4
        row = index // 4
        tx = -1370.0 + column * 44.0
        tz = 202.0 + row * 44.0
        place(df, folder, "Talk_Desk{:02d}".format(index + 1), (18.0, 1.0, 8.0),
              (tx, 4.2, tz), color=WOOD, material="WoodPlanks")
        place(df, folder, "Talk_DeskLeg{:02d}".format(index + 1), (15.0, 3.6, 6.0),
              (tx, 2.2, tz), color=WOOD_DARK, material="Wood")
        screen = place(df, folder, "Talk_Screen{:02d}".format(index + 1),
                       (9.0, 6.0, 0.3), (tx, 8.2, tz - 2.0),
                       color=(24, 30, 34), material="Glass", transparency=0.1,
                       can_collide=False, cast_shadow=False,
                       attrs={"MoScreen": "conversation", "MoBlank": True})
        place(df, folder, "Talk_ScreenGlow{:02d}".format(index + 1), (7.6, 4.8, 0.1),
              (tx, 8.2, tz - 2.25), color=(150, 196, 206), material="Neon",
              transparency=0.55, can_collide=False, cast_shadow=False)
        bench(df, folder, "Talk_Seat{:02d}".format(index + 1), (tx, 4.4, tz + 6.0),
              yaw=0.0, length=7.0)
    for index in range(6):
        _shelf(df, folder, "Talk_Shelf{:02d}".format(index + 1),
               (-1370.0 + index * 34.0, 0.2, 316.0), yaw=0.0, width=26.0, height=12.0)

    # twelve blank slots above the shelves: the highlights, when they exist
    for index in range(12):
        place(df, folder, "Talk_Highlight{:02d}".format(index + 1), (7.0, 5.0, 0.2),
              (-1390.0 + index * 20.0, 15.0, 313.0), color=(44, 40, 38),
              material="SmoothPlastic", can_collide=False, cast_shadow=False,
              attrs={"MoPlaque": "highlight", "MoBlank": True})
        place(df, folder, "Talk_HighlightPlate{:02d}".format(index + 1),
              (6.0, 4.0, 0.1), (-1390.0 + index * 20.0, 15.0, 312.8),
              color=(186, 158, 96), material="Metal", can_collide=False,
              cast_shadow=False)

    _plinth(df, folder, "w_talk_1", (-1285.0, 0.0, 372.0), 1)
    _plinth(df, folder, "w_talk_2", (-1400.0, 0.0, 260.0), 2)
    _plinth(df, folder, "w_talk_3", (-1160.0, 0.0, 160.0), 3)

    npc(df, folder, "Npc_Reader", (-1200.0, 0.0, 250.0), yaw=90.0,
        npc_id="npc_reader", title="the reader", shirt=(92, 104, 128))
    for index in range(5):
        tree(df, folder, "Talk_Tree{:02d}".format(index + 1),
             (-1440.0, 0.0, 130.0 + index * 62.0), kind="broadleaf", scale=0.95,
             seed=index + 11)
    for index in range(4):
        bench(df, folder, "Talk_Bench{:02d}".format(index + 1),
              (-1150.0 + 0.0, 0.0, 150.0 + index * 48.0), yaw=90.0, length=6.0)
    lamp_row = []
    for index in range(5):
        lamp_row.append(streetlamp(df, folder, "Talk_Lamp{:02d}".format(index + 1),
                                   (-1230.0, 0.0, 130.0 + index * 66.0),
                                   yaw=90.0, height=13.0, style="park"))
    zone(df, folder, "Talk_Zone", "district_conversations", (-1285.0, 8.0, 250.0),
         (320.0, 20.0, 310.0), kind="District")
    return folder


# ------------------------------------------------------ 17 the atelier --

def build_atelier(df, root):
    folder = _root(df, root, "atelier")
    rect_ground(df, folder, "Atelier_Floor", -1450, -1000, -450, -100, (126, 114, 102),
                material="WoodPlanks", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Wood"})
    _room(df, folder, "Atelier_Hall", -1300.0, -280.0, 240.0, 150.0, height=26.0,
          colour=(120, 106, 92), door="east", floor_colour=(112, 96, 80))

    # the rig on its turntable: a blocky R15 stand-in with visible joints
    slab(df, folder, "Atelier_Turntable", -1370.0, -280.0, 40.0, 40.0, (52, 50, 48),
         material="Metal", top=1.2, thickness=1.4, can_collide=True,
         cast_shadow=False)
    for name, size, y, colour in (
            ("Torso", (8.0, 9.0, 4.2), 12.4, (196, 176, 148)),
            ("Head", (4.0, 4.0, 4.0), 18.6, (214, 194, 166)),
            ("ArmL", (2.4, 8.0, 2.4), 12.0, (176, 158, 134)),
            ("ArmR", (2.4, 8.0, 2.4), 12.0, (176, 158, 134)),
            ("LegL", (3.0, 8.0, 3.0), 5.0, (120, 118, 124)),
            ("LegR", (3.0, 8.0, 3.0), 5.0, (120, 118, 124))):
        offset = {"Torso": 0.0, "Head": 0.0, "ArmL": -5.6, "ArmR": 5.6,
                  "LegL": -2.2, "LegR": 2.2}[name]
        place(df, folder, "Atelier_Rig" + name, size,
              (-1370.0 + offset, y, -280.0), color=colour, material="Fabric",
              can_collide=False, cast_shadow=False)
        place(df, folder, "Atelier_Joint" + name, (1.4, 1.4, 1.4),
              (-1370.0 + offset, y + size[1] / 2.0, -280.0),
              color=(255, 198, 92), material="Neon", can_collide=False,
              cast_shadow=False, attrs={"MoJoint": name})
    sphere(df, folder, "Atelier_TurntableGlow", 6.0, (-1370.0, 1.4, -280.0),
           (255, 208, 120), material="Neon", transparency=0.5)

    # keyframe timeline: a long board with evenly spaced markers
    place(df, folder, "Atelier_Timeline", (90.0, 8.0, 0.6), (-1290.0, 12.0, -352.0),
          color=(32, 32, 36), material="SmoothPlastic")
    for index in range(18):
        place(df, folder, "Atelier_Key{:02d}".format(index + 1), (0.5, 7.0, 0.3),
              (-1330.0 + index * 4.6, 12.0, -351.4), color=(236, 190, 96),
              material="Neon", can_collide=False, cast_shadow=False)
    sign_plate(df, folder, "Atelier_Sign", "KEYFRAMES  ·  EASING  ·  TIMING",
               (-1290.0, 18.0, -351.0), yaw=0.0, size=(86.0, 3.0, 0.2),
               canvas=(1200, 100), text_color=AMBER, bg=(28, 28, 30))

    # four easing ramps, each a small stepped model of a curve
    for index, name in enumerate(("LINEAR", "EASE IN", "EASE OUT", "EASE IN/OUT")):
        base_x = -1350.0 + index * 34.0
        place(df, folder, "Atelier_RampBoard{}".format(index + 1),
              (26.0, 12.0, 0.5), (base_x, 8.0, -200.0), color=(44, 44, 48),
              material="SmoothPlastic")
        steps = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0]
        for step_index, step in enumerate(steps):
            value = (step / 8.0) ** (1.0 + index * 0.8)
            place(df, folder, "Atelier_Ramp{}_{}".format(index + 1, step_index + 1),
                  (2.2, 0.5, 2.2),
                  (base_x - 10.0 + step_index * 2.8, 4.0 + value * 8.0, -199.6),
                  color=(120, 196, 220), material="Neon", can_collide=False,
                  cast_shadow=False)
        sign_plate(df, folder, "Atelier_RampLabel{}".format(index + 1), name,
                   (base_x, 2.6, -199.0), yaw=0.0, size=(22.0, 2.0, 0.16),
                   canvas=(420, 90), text_color=(228, 220, 206), bg=(30, 30, 32))

    # a small stage, lit, where a walk cycle can be watched
    slab(df, folder, "Atelier_Stage", -1150.0, -280.0, 70.0, 40.0, WOOD_DARK,
         material="WoodPlanks", top=1.6, thickness=1.6, can_collide=True,
         cast_shadow=False)
    for index in range(3):
        lamp = place(df, folder, "Atelier_Spot{}".format(index + 1), (1.6, 0.6, 1.6),
                     (-1180.0 + index * 30.0, 22.0, -280.0), color=(255, 244, 216),
                     material="Neon", can_collide=False, cast_shadow=False)
        df.point_light(lamp, (255, 244, 216), brightness=1.4, range_studs=40.0,
                       name="StageSpot")

    _plinth(df, folder, "w_atelier_1", (-1370.0, 0.0, -220.0), 1)
    _plinth(df, folder, "w_atelier_2", (-1150.0, 1.6, -250.0), 2)
    _plinth(df, folder, "w_atelier_3", (-1060.0, 0.0, -390.0), 3)
    npc(df, folder, "Npc_Animator", (-1150.0, 1.6, -300.0), yaw=0.0,
        npc_id="npc_animator", title="the animator", shirt=(122, 96, 140))
    for index in range(4):
        tree(df, folder, "Atelier_Tree{:02d}".format(index + 1),
             (-1030.0, 0.0, -420.0 + index * 100.0), kind="pine", scale=0.9,
             seed=index + 31)
    zone(df, folder, "Atelier_Zone", "district_atelier", (-1225.0, 8.0, -275.0),
         (440.0, 20.0, 340.0), kind="District")
    return folder


# ----------------------------------------------------- 14 the sound garden --

def build_sound(df, root):
    folder = _root(df, root, "sound")
    rect_ground(df, folder, "Sound_Meadow", -1000, -600, -750, -350, (112, 140, 98),
                material="Grass", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Grass"})
    # the acoustic shell, opening west
    for index in range(7):
        angle = -60.0 + index * 20.0
        rad = deg(angle)
        px = -800.0 + math.cos(rad) * 44.0
        pz = -550.0 + math.sin(rad) * 44.0
        place(df, folder, "Sound_Shell{:02d}".format(index + 1), (10.0, 22.0, 4.0),
              (px, 11.0, pz), yaw=angle + 90.0, color=(226, 220, 202),
              material="Concrete")
    slab(df, folder, "Sound_ShellStage", -800.0, -550.0, 50.0, 22.0, WOOD,
         material="WoodPlanks", top=1.4, thickness=1.4, can_collide=True,
         cast_shadow=False)
    for index in range(4):
        bench(df, folder, "Sound_ShellSeat{:02d}".format(index + 1),
              (-800.0, 0.0, -512.0 + index * 14.0), yaw=180.0, length=30.0)

    # music boxes: eight brass instruments on stone, each with a blank plate
    for index in range(8):
        angle = index * 45.0
        rad = deg(angle)
        bx = -800.0 + math.cos(rad) * 82.0
        bz = -640.0 + math.sin(rad) * 82.0
        place(df, folder, "Sound_BoxBase{:02d}".format(index + 1), (6.0, 2.0, 6.0),
              (bx, 1.0, bz), color=STONE, material="Slate", cast_shadow=False)
        box = place(df, folder, "Sound_Box{:02d}".format(index + 1), (5.0, 4.0, 5.0),
                    (bx, 4.0, bz), color=(150, 112, 62), material="Wood",
                    attrs={"MoInstrument": "music box", "MoBlank": True})
        place(df, folder, "Sound_BoxCrank{:02d}".format(index + 1), (0.6, 2.6, 0.6),
              (bx + 2.8, 4.0, bz), color=GOLD, material="Metal",
              can_collide=False, cast_shadow=False)
        df.point_light(box, (255, 214, 150), brightness=0.5, range_studs=18.0,
                       name="BoxGlow")

    # the sound-reactive fountain: still water, rings that the client can pulse
    fountain(df, folder, "Sound_Fountain", -800.0, -640.0, radius=20.0, y=0.0)
    for index in range(3):
        place(df, folder, "Sound_Ripple{:02d}".format(index + 1),
              (34.0 - index * 8.0, 0.2, 34.0 - index * 8.0),
              (-800.0, 1.4, -640.0), color=(196, 228, 236), material="Glass",
              transparency=0.75, can_collide=False, cast_shadow=False,
              attrs={"MoRipple": index + 1})

    # listening chairs and chimes
    for index in range(6):
        angle = 30.0 + index * 60.0
        rad = deg(angle)
        cx = -800.0 + math.cos(rad) * 58.0
        cz = -640.0 + math.sin(rad) * 58.0
        bench(df, folder, "Sound_Listen{:02d}".format(index + 1), (cx, 0.0, cz),
              yaw=angle + 180.0, length=6.0)
    for index in range(10):
        chime_x = -920.0 + index * 24.0
        place(df, folder, "Sound_Chime{:02d}".format(index + 1), (0.6, 3.0, 0.6),
              (chime_x, 12.0, -420.0), color=(206, 206, 198), material="Metal",
              can_collide=False, cast_shadow=False,
              attrs={"MoBob": True, "MoChime": True})

    _plinth(df, folder, "w_sound_1", (-880.0, 0.0, -550.0), 1)
    _plinth(df, folder, "w_sound_2", (-700.0, 0.0, -640.0), 2)
    _plinth(df, folder, "w_sound_3", (-950.0, 0.0, -700.0), 3)
    npc(df, folder, "Npc_Composer", (-760.0, 0.0, -520.0), yaw=200.0,
        npc_id="npc_composer", title="the composer", shirt=(96, 132, 120))
    for index in range(6):
        tree(df, folder, "Sound_Tree{:02d}".format(index + 1),
             (-980.0, 0.0, -380.0 + index * 70.0), kind="willow", scale=1.0,
             seed=index + 41)
    flowerbed(df, folder, "Sound_Flowers", -930.0, -470.0, 40.0, 120.0, seed=9)
    zone(df, folder, "Sound_Zone", "district_sound", (-800.0, 8.0, -550.0),
         (390.0, 20.0, 380.0), kind="District")
    return folder


# -------------------------------------------------- 08 the monthsary boulevard --

def build_monthsary(df, root):
    folder = _root(df, root, "monthsary")
    rect_ground(df, folder, "Month_Court", -300, 300, 1200, 1520, (190, 178, 160),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    plaza_tile(df, folder, "Month_Tiles", 0.0, 1360.0, 560.0, 280.0, seed=44,
               base=(198, 186, 168), accent=(190, 178, 160), budget=180)

    # the boulevard arch, and the long axis down the middle
    gate(df, folder, "Month_Arch", (0.0, 0.0, 1214.0), yaw=0.0,
         text="THE MONTHSARY BOULEVARD", district="monthsary", width=40.0,
         height=24.0, color=(228, 216, 196), accent=GOLD)
    for index in range(7):
        lamp_x = -210.0 + index * 70.0
        lantern_post(df, folder, "Month_Lamp{:02d}".format(index + 1),
                     (lamp_x, 0.0, 1240.0), height=9.0, range_studs=20.0)
        lantern_post(df, folder, "Month_LampB{:02d}".format(index + 1),
                     (lamp_x, 0.0, 1490.0), height=9.0, range_studs=20.0)

    # twelve pavilions, six each side, every one of them waiting for a month
    for index in range(12):
        side = -1 if index < 6 else 1
        step = index % 6
        px = side * 208.0
        pz = 1245.0 + step * 46.0
        place(df, folder, "Month_Pavilion{:02d}".format(index + 1), (64.0, 0.6, 38.0),
              (px, 0.4, pz), color=(214, 204, 186), material="Slate",
              can_collide=True, cast_shadow=False)
        for corner in (-1, 1):
            for other in (-1, 1):
                place(df, folder, "Month_PavPost{}{}{}".format(index + 1,
                                                              "A" if corner < 0 else "B",
                                                              "A" if other < 0 else "B"),
                      (1.0, 14.0, 1.0), (px + corner * 28.0, 7.0, pz + other * 15.0),
                      color=(236, 228, 210), material="Wood")
        place(df, folder, "Month_PavRoof{:02d}".format(index + 1), (68.0, 1.0, 42.0),
              (px, 14.4, pz), color=ROOF, material="Slate", shape="Wedge",
              can_collide=False, cast_shadow=True)
        place(df, folder, "Month_PavTable{:02d}".format(index + 1), (24.0, 1.0, 14.0),
              (px, 3.4, pz), color=WOOD, material="WoodPlanks")
        # a photograph frame, empty, and a date plate, blank
        place(df, folder, "Month_PavFrame{:02d}".format(index + 1), (16.0, 11.0, 0.4),
              (px, 8.0, pz + 14.0), color=(40, 36, 34), material="SmoothPlastic",
              can_collide=False, cast_shadow=False,
              attrs={"MoPlaque": "pavilion", "MoPavilion": index + 1})
        place(df, folder, "Month_PavPhoto{:02d}".format(index + 1), (13.0, 8.6, 0.1),
              (px, 8.0, pz + 13.8), color=(206, 200, 184), material="Neon",
              transparency=0.6, can_collide=False, cast_shadow=False)
        sign_plate(df, folder, "Month_PavDate{:02d}".format(index + 1),
                   "MONTH {:02d}".format(index + 1), (px, 2.4, pz + 15.0),
                   yaw=180.0, size=(16.0, 2.2, 0.18), canvas=(340, 90),
                   text_color=GOLD, bg=(36, 32, 30))
        place(df, folder, "Month_PavBench{:02d}".format(index + 1), (20.0, 0.5, 4.0),
              (px, 2.0, pz - 12.0), color=WOOD, material="WoodPlanks",
              can_collide=False, cast_shadow=False)

    # a central ellipse of flower beds and a small fountain
    fountain(df, folder, "Month_Fountain", 0.0, 1372.0, radius=22.0, y=0.0)
    for index in range(4):
        flowerbed(df, folder, "Month_Flower{:02d}".format(index + 1),
                  -120.0 + index * 80.0, 1460.0, 60.0, 20.0, seed=index + 61)
    statue(df, folder, "Month_Statue", (-160.0, 0.0, 1240.0), yaw=0.0, text="")
    statue(df, folder, "Month_StatueB", (160.0, 0.0, 1240.0), yaw=0.0, text="")

    _plinth(df, folder, "w_month_1", (0.0, 0.0, 1300.0), 1)
    _plinth(df, folder, "w_month_2", (-120.0, 0.0, 1400.0), 2)
    _plinth(df, folder, "w_month_3", (120.0, 0.0, 1450.0), 3)
    npc(df, folder, "Npc_Planner", (40.0, 0.0, 1330.0), yaw=180.0,
        npc_id="npc_planner", title="the planner", shirt=(186, 152, 96))
    for index in range(6):
        tree(df, folder, "Month_Tree{:02d}".format(index + 1),
             (-260.0 + index * 105.0, 0.0, 1216.0), kind="blossom", scale=0.9,
             seed=index + 71)
    zone(df, folder, "Month_Zone", "district_monthsary", (0.0, 8.0, 1360.0),
         (600.0, 20.0, 320.0), kind="District")
    return folder


# ------------------------------------------------------ 10 the memory theater --

def build_theater(df, root):
    folder = _root(df, root, "theater")
    rect_ground(df, folder, "Theater_Court", -800, -380, 1200, 1540, (98, 94, 102),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    # the house: a long hall with a screen at the north end
    _room(df, folder, "Theater_House", -590.0, 1340.0, 260.0, 200.0, height=34.0,
          colour=(72, 66, 68), door="south", floor_colour=(52, 34, 36),
          door_width=16.0)
    place(df, folder, "Theater_Screen", (150.0, 70.0, 1.2), (-590.0, 52.0, 1244.0),
          color=(16, 18, 20), material="SmoothPlastic", can_collide=False,
          cast_shadow=False, attrs={"MoScreen": "film"})
    place(df, folder, "Theater_ScreenGlow", (142.0, 62.0, 0.4), (-590.0, 52.0, 1243.3),
          color=(226, 226, 218), material="Neon", transparency=0.35,
          can_collide=False, cast_shadow=False)
    for index in range(3):
        place(df, folder, "Theater_Curtain{:02d}".format(index + 1), (150.0, 74.0, 1.0),
              (-590.0, 52.0, 1242.0 + index * 0.5), color=(92, 30, 40),
              material="Fabric", transparency=0.3, can_collide=False,
              cast_shadow=False)

    # eight rows of seats, one part per row plus a back, which is 16 parts
    for row in range(8):
        rz = 1290.0 + row * 26.0
        place(df, folder, "Theater_Row{:02d}".format(row + 1), (190.0, 2.6, 6.0),
              (-590.0, 4.0, rz), color=(120, 34, 44), material="Fabric",
              can_collide=False, cast_shadow=False)
        place(df, folder, "Theater_Back{:02d}".format(row + 1), (190.0, 6.0, 1.0),
              (-590.0, 7.0, rz + 3.0), color=(96, 28, 36), material="Fabric",
              can_collide=False, cast_shadow=False)
        for aisle in (-1, 1):
            place(df, folder, "Theater_RowLight{}{}".format(row + 1, "A" if aisle < 0 else "B"),
                  (1.0, 0.6, 1.0), (-590.0 + aisle * 96.0, 2.0, rz + 4.0),
                  color=(240, 216, 160), material="Neon", can_collide=False,
                  cast_shadow=False, attrs={"MoNightLight": True})

    # the stage lip and the private screening room upstairs
    slab(df, folder, "Theater_Stage", -590.0, 1252.0, 160.0, 20.0, WOOD_DARK,
         material="WoodPlanks", top=5.0, thickness=1.2, can_collide=True,
         cast_shadow=False)
    _room(df, folder, "Theater_Private", -720.0, 1450.0, 90.0, 70.0, height=18.0,
          colour=(88, 78, 80), door="east", floor_colour=(64, 42, 44))
    place(df, folder, "Theater_PrivateScreen", (54.0, 26.0, 0.8), (-760.0, 20.0, 1416.0),
          color=(18, 18, 22), material="SmoothPlastic", can_collide=False,
          cast_shadow=False, attrs={"MoScreen": "private"})
    bench(df, folder, "Theater_PrivateSeatA", (-730.0, 0.4, 1462.0), yaw=0.0, length=26.0)
    bench(df, folder, "Theater_PrivateSeatB", (-730.0, 0.4, 1474.0), yaw=0.0, length=26.0)

    # lobby, marquee and posters that are honestly blank
    _room(df, folder, "Theater_Lobby", -590.0, 1510.0, 150.0, 60.0, height=22.0,
          colour=(96, 88, 88), door="south", floor_colour=(120, 104, 92))
    for index in range(4):
        place(df, folder, "Theater_Poster{:02d}".format(index + 1), (18.0, 26.0, 0.4),
              (-650.0 + index * 22.0, 13.0, 1479.0), color=(36, 34, 34),
              material="SmoothPlastic", can_collide=False, cast_shadow=False,
              attrs={"MoPlaque": "poster", "MoBlank": True})
        place(df, folder, "Theater_PosterPaper{:02d}".format(index + 1),
              (15.0, 22.0, 0.1), (-650.0 + index * 22.0, 13.0, 1478.8),
              color=(188, 182, 168), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
    sign_plate(df, folder, "Theater_Marquee", "THE MEMORY THEATER", (-590.0, 40.0, 1536.0),
               yaw=0.0, size=(90.0, 8.0, 0.4), canvas=(1200, 160),
               text_color=(255, 224, 150), bg=(44, 16, 24))
    for index in range(6):
        place(df, folder, "Theater_Bulb{:02d}".format(index + 1), (1.4, 1.4, 1.4),
              (-638.0 + index * 19.0, 34.0, 1536.0), color=(255, 226, 168),
              material="Neon", can_collide=False, cast_shadow=False,
              attrs={"MoNightLight": True, "MoBulb": True})

    _plinth(df, folder, "w_theater_1", (-460.0, 0.0, 1360.0), 1)
    _plinth(df, folder, "w_theater_2", (-720.0, 0.0, 1340.0), 2)
    _plinth(df, folder, "w_theater_3", (-560.0, 0.0, 1470.0), 3)
    npc(df, folder, "Npc_Usher", (-520.0, 0.0, 1500.0), yaw=180.0,
        npc_id="npc_usher", title="the usher", shirt=(128, 40, 48))
    for index in range(4):
        tree(df, folder, "Theater_Tree{:02d}".format(index + 1),
             (-420.0, 0.0, 1230.0 + index * 90.0), kind="broadleaf", scale=0.9,
             seed=index + 81)
    for index in range(3):
        streetlamp(df, folder, "Theater_Lamp{:02d}".format(index + 1),
                   (-790.0, 0.0, 1240.0 + index * 130.0), yaw=0.0, height=16.0)
    zone(df, folder, "Theater_Zone", "district_theater", (-590.0, 8.0, 1350.0),
         (430.0, 20.0, 350.0), kind="District")
    return folder


# ---------------------------------------------------- 18 the festival --

def build_festival(df, root):
    folder = _root(df, root, "festival")
    rect_ground(df, folder, "Fest_Meadow", 380, 980, 1180, 1620, (142, 154, 110),
                material="Grass", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Grass"})
    plaza_tile(df, folder, "Fest_Tiles", 680.0, 1400.0, 560.0, 380.0, seed=55,
               base=(176, 166, 146), accent=(166, 156, 136), budget=180)

    # the ferris wheel: twelve spokes, twelve gondolas, one honest wheel
    hub = (470.0, 62.0, 1300.0)
    for side in (-1, 1):
        place(df, folder, "Fest_WheelLeg{}".format("A" if side < 0 else "B"),
              (4.0, 62.0, 4.0), (hub[0] + side * 22.0, 31.0, hub[2]),
              pitch=0.0, color=(196, 196, 190), material="Metal")
    place(df, folder, "Fest_WheelAxle", (4.0, 44.0, 4.0), hub, color=(120, 120, 124),
          material="Metal")
    for index in range(12):
        angle = index * 30.0
        rad = deg(angle)
        place(df, folder, "Fest_Spoke{:02d}".format(index + 1), (2.0, 2.0, 54.0),
              (hub[0] + math.cos(rad) * 27.0, hub[1] + math.sin(rad) * 27.0, hub[2]),
              yaw=0.0, pitch=angle - 90.0, color=(228, 224, 210), material="Metal",
              can_collide=False, cast_shadow=False)
        gx = hub[0] + math.cos(rad) * 56.0
        gy = hub[1] + math.sin(rad) * 56.0
        place(df, folder, "Fest_Gondola{:02d}".format(index + 1), (12.0, 10.0, 10.0),
              (gx, gy, hub[2]), color=(226, 168, 96) if index % 2 else (176, 96, 128),
              material="Fabric", can_collide=False, cast_shadow=True)
        place(df, folder, "Fest_GondolaLight{:02d}".format(index + 1), (1.2, 1.2, 1.2),
              (gx, gy - 6.0, hub[2] + 5.4), color=(255, 230, 170), material="Neon",
              can_collide=False, cast_shadow=False, attrs={"MoNightLight": True})

    # the carousel: a canopy, a ring of horses, a brass pole
    cx, cz = 880.0, 1300.0
    slab(df, folder, "Fest_CarouselFloor", cx, cz, 62.0, 62.0, (188, 168, 140),
         material="WoodPlanks", top=1.0, thickness=1.0, can_collide=True,
         cast_shadow=False)
    cylinder(df, folder, "Fest_CarouselPole", (16.0, 3.0, 3.0), (cx, 9.0, cz),
             color=GOLD, material="Metal")
    place(df, folder, "Fest_CarouselCanopy", (66.0, 2.0, 66.0), (cx, 18.0, cz),
          color=(206, 84, 92), material="Fabric", shape="Wedge",
          can_collide=False, cast_shadow=True)
    for index in range(8):
        angle = index * 45.0
        rad = deg(angle)
        hx = cx + math.cos(rad) * 22.0
        hz = cz + math.sin(rad) * 22.0
        place(df, folder, "Fest_Horse{:02d}".format(index + 1), (5.0, 7.0, 10.0),
              (hx, 6.0, hz), yaw=-angle, color=(238, 232, 220), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
        place(df, folder, "Fest_HorsePost{:02d}".format(index + 1), (0.5, 12.0, 0.5),
              (hx, 8.0, hz), color=GOLD, material="Metal", can_collide=False,
              cast_shadow=False)

    # stalls, a music stage, a photo booth, a wishing fountain
    for index in range(6):
        sx = 470.0 + index * 84.0
        place(df, folder, "Fest_Stall{:02d}".format(index + 1), (28.0, 10.0, 14.0),
              (sx, 5.0, 1520.0), color=(186, 148, 96), material="Wood")
        place(df, folder, "Fest_StallRoof{:02d}".format(index + 1), (32.0, 1.0, 18.0),
              (sx, 11.0, 1520.0), color=(226, 96, 88) if index % 2 else (86, 156, 176),
              material="Fabric", can_collide=False, cast_shadow=True)
        sign_plate(df, folder, "Fest_StallSign{:02d}".format(index + 1),
                   ("FLOWERS", "LANTERNS", "SWEETS", "PRINTS", "TEA", "RIBBONS")[index],
                   (sx, 8.0, 1512.6), yaw=180.0, size=(20.0, 2.4, 0.16),
                   canvas=(380, 90), text_color=(255, 240, 214), bg=(48, 34, 28))
    slab(df, folder, "Fest_Stage", 680.0, 1210.0, 120.0, 44.0, WOOD_DARK,
         material="WoodPlanks", top=2.0, thickness=2.0, can_collide=True,
         cast_shadow=False)
    place(df, folder, "Fest_StageBack", (120.0, 26.0, 2.0), (680.0, 15.0, 1190.0),
          color=(58, 52, 62), material="Fabric", can_collide=False, cast_shadow=True)
    sign_plate(df, folder, "Fest_StageSign", "THE FESTIVAL STAGE", (680.0, 30.0, 1189.0),
               yaw=180.0, size=(90.0, 4.0, 0.2), canvas=(1000, 120),
               text_color=(255, 226, 170), bg=(38, 26, 34))
    for index in range(3):
        lamp = place(df, folder, "Fest_StageLight{:02d}".format(index + 1),
                     (1.4, 1.4, 1.4), (620.0 + index * 60.0, 26.0, 1214.0),
                     color=(255, 214, 176), material="Neon", can_collide=False,
                     cast_shadow=False, attrs={"MoNightLight": True})
        df.point_light(lamp, (255, 214, 176), brightness=0.0, range_studs=44.0,
                       name="StageLight")
    fountain(df, folder, "Fest_WishFountain", 680.0, 1400.0, radius=16.0, y=0.0)
    _room(df, folder, "Fest_PhotoBooth", 840.0, 1560.0, 40.0, 34.0, height=14.0,
          colour=(176, 96, 128), door="south", floor_colour=(96, 70, 84))
    sign_plate(df, folder, "Fest_BoothSign", "PHOTOGRAPHS", (840.0, 8.0, 1576.0),
               yaw=0.0, size=(26.0, 2.4, 0.2), canvas=(420, 100),
               text_color=(255, 236, 206), bg=(44, 30, 34))

    # fireflies: particle hosts, cheap and only in this district
    for index in range(8):
        host = place(df, folder, "Fest_Firefly{:02d}".format(index + 1),
                     (1.0, 1.0, 1.0), (420.0 + index * 70.0, 6.0, 1600.0),
                     color=(255, 240, 180), material="Neon", transparency=1.0,
                     can_collide=False, cast_shadow=False)
        df.particles(host, "Fireflies", (255, 240, 170), (255, 250, 210),
                     rate=8.0, size_val=0.28, life=(3.0, 6.0), speed=(0.4, 1.2),
                     light_emission=1.0)

    _plinth(df, folder, "w_fest_1", (680.0, 0.0, 1300.0), 1)
    _plinth(df, folder, "w_fest_2", (500.0, 0.0, 1560.0), 2)
    _plinth(df, folder, "w_fest_3", (900.0, 0.0, 1440.0), 3)
    npc(df, folder, "Npc_Vendor", (600.0, 0.0, 1524.0), yaw=180.0,
        npc_id="npc_vendor", title="the vendor", shirt=(196, 132, 96))
    for index in range(5):
        tree(df, folder, "Fest_Tree{:02d}".format(index + 1),
             (940.0, 0.0, 1220.0 + index * 84.0), kind="blossom", scale=1.0,
             seed=index + 91)
    lantern_post(df, folder, "Fest_Lantern", (680.0, 0.0, 1160.0), height=14.0,
                 range_studs=30.0)
    zone(df, folder, "Fest_Zone", "district_festival", (680.0, 8.0, 1400.0),
         (600.0, 20.0, 440.0), kind="District")
    return folder


# ---------------------------------------------------- 12 the distance --

def build_distance(df, root):
    folder = _root(df, root, "distance")
    rect_ground(df, folder, "Dist_Platform", 820, 1400, 60, 460, (120, 124, 134),
                material="Concrete", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    # two platforms, four rails, one train that is not going anywhere
    for side in (-1, 1):
        pz = 260.0 + side * 34.0
        slab(df, folder, "Dist_Platform{}".format("A" if side < 0 else "B"),
             1090.0, pz, 520.0, 30.0, (146, 148, 152), material="Concrete",
             top=3.0, thickness=3.0, can_collide=True, cast_shadow=True)
        for track in (-1, 1):
            place(df, folder, "Dist_Rail{}{}{}".format("A" if side < 0 else "B",
                                                       track, "x"),
                  (520.0, 0.4, 0.5), (1090.0, 0.5, pz + side * 12.0),
                  color=(120, 118, 112), material="Metal", can_collide=False,
                  cast_shadow=False)
            place(df, folder, "Dist_Sleeper{}{}{}".format("A" if side < 0 else "B",
                                                          track, "y"),
                  (520.0, 0.3, 3.0), (1090.0, 0.2, pz + side * 12.0),
                  color=(90, 82, 74), material="WoodPlanks", can_collide=False,
                  cast_shadow=False)
    # the train: three cars, lit windows, no destination on the board
    for car in range(3):
        cz = 260.0 + 0.0
        car_x = 900.0 + car * 96.0
        place(df, folder, "Dist_Car{}".format(car + 1), (92.0, 26.0, 30.0),
              (car_x, 17.0, cz), color=(196, 200, 204), material="Metal")
        place(df, folder, "Dist_CarRoof{}".format(car + 1), (94.0, 2.0, 32.0),
              (car_x, 30.5, cz), color=(150, 154, 158), material="Metal",
              can_collide=False, cast_shadow=True)
        for window in range(4):
            place(df, folder, "Dist_CarWindow{}_{}".format(car + 1, window + 1),
                  (14.0, 9.0, 0.6), (car_x - 33.0 + window * 22.0, 20.0, cz - 15.2),
                  color=(232, 226, 198), material="Neon", transparency=0.25,
                  can_collide=False, cast_shadow=False,
                  attrs={"MoNightLight": True})
        place(df, folder, "Dist_CarStripe{}".format(car + 1), (92.0, 1.6, 30.4),
              (car_x, 10.0, cz), color=(120, 40, 52), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)

    # the lounge: a room you can sit in, with a departure board that is blank
    _room(df, folder, "Dist_Lounge", 1010.0, 390.0, 220.0, 110.0, height=20.0,
          colour=(132, 126, 118), door="north", floor_colour=(110, 104, 96))
    place(df, folder, "Dist_Board", (120.0, 34.0, 0.8), (1010.0, 24.0, 447.0),
          color=(24, 28, 30), material="SmoothPlastic", can_collide=False,
          cast_shadow=False, attrs={"MoBoard": "departures", "MoBlank": True})
    for row in range(6):
        place(df, folder, "Dist_BoardRow{:02d}".format(row + 1), (104.0, 3.0, 0.2),
              (1010.0, 36.0 - row * 4.4, 446.4), color=(58, 66, 68),
              material="SmoothPlastic", can_collide=False, cast_shadow=False)
    for index in range(6):
        bench(df, folder, "Dist_LoungeSeat{:02d}".format(index + 1),
              (930.0 + (index % 3) * 60.0, 0.3, 356.0 + (index // 3) * 26.0),
              yaw=0.0, length=26.0)
    place(df, folder, "Dist_Clock", (2.0, 6.0, 6.0), (1010.0, 16.0, 336.0),
          color=(240, 236, 224), material="SmoothPlastic", shape="Cylinder",
          can_collide=False, cast_shadow=False, attrs={"MoClock": True})
    place(df, folder, "Dist_ClockHand", (0.6, 4.0, 0.6), (1010.0, 17.0, 333.6),
          color=(40, 40, 44), material="SmoothPlastic", can_collide=False,
          cast_shadow=False, attrs={"MoClockHand": True})

    # the footbridge over the tracks, and the window that looks at a distant city
    slab(df, folder, "Dist_BridgeDeck", 1090.0, 260.0, 260.0, 14.0, (150, 152, 156),
         material="Concrete", top=16.0, thickness=1.4, can_collide=True,
         cast_shadow=True)
    for side in (-1, 1):
        railing(df, folder, "Dist_BridgeRail{}".format("A" if side < 0 else "B"),
                (960.0, 260.0 + side * 7.0), (1220.0, 260.0 + side * 7.0), height=5.0)
        place(df, folder, "Dist_BridgeStair{}".format("A" if side < 0 else "B"),
              (12.0, 16.0, 26.0), (966.0 if side < 0 else 1214.0, 8.0, 260.0),
              color=(150, 152, 156), material="Concrete", pitch=0.0)
    # a lit skyline, far off, visible from the bridge: the view of being apart
    for index in range(12):
        height = 30.0 + (index * 37) % 70
        place(df, folder, "Dist_Skyline{:02d}".format(index + 1),
              (24.0, height, 24.0), (1290.0, height / 2.0, 100.0 + index * 18.0),
              color=(30, 34, 44), material="Concrete", can_collide=False,
              cast_shadow=True)
        place(df, folder, "Dist_SkylineLit{:02d}".format(index + 1), (18.0, 2.0, 0.6),
              (1277.0, height * 0.7, 100.0 + index * 18.0), color=(240, 220, 170),
              material="Neon", can_collide=False, cast_shadow=False,
              attrs={"MoNightLight": True})

    sign_plate(df, folder, "Dist_Sign", "DEPARTURES", (1090.0, 22.0, 226.0),
               yaw=180.0, size=(60.0, 4.0, 0.3), canvas=(760, 120),
               text_color=(240, 232, 206), bg=(30, 34, 38))
    _plinth(df, folder, "w_distance_1", (1000.0, 0.0, 300.0), 1)
    _plinth(df, folder, "w_distance_2", (1090.0, 3.0, 244.0), 2)
    _plinth(df, folder, "w_distance_3", (1180.0, 0.0, 400.0), 3)
    npc(df, folder, "Npc_Conductor", (1090.0, 3.0, 250.0), yaw=90.0,
        npc_id="npc_conductor", title="the conductor", shirt=(48, 56, 72))
    for index in range(4):
        streetlamp(df, folder, "Dist_Lamp{:02d}".format(index + 1),
                   (880.0 + index * 150.0, 3.0, 240.0), yaw=0.0, height=15.0)
    zone(df, folder, "Dist_Zone", "district_distance", (1090.0, 8.0, 260.0),
         (560.0, 20.0, 380.0), kind="District")
    return folder


# ---------------------------------------------------- 11 the city of lights --

def build_citylights(df, root):
    folder = _root(df, root, "citylights")
    rect_ground(df, folder, "Lights_Court", 900, 1500, 560, 1020, (88, 88, 98),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    plaza_tile(df, folder, "Lights_Tiles", 1200.0, 790.0, 560.0, 380.0, seed=66,
               base=(96, 96, 104), accent=(90, 90, 98), budget=200)

    # six towers with neon names, a rooftop cafe on the tallest, a crossing
    towers = ((1010.0, 650.0, 78.0, 120.0), (1170.0, 640.0, 64.0, 150.0),
              (1340.0, 660.0, 84.0, 96.0), (1010.0, 900.0, 70.0, 110.0),
              (1180.0, 920.0, 80.0, 132.0), (1360.0, 900.0, 66.0, 104.0))
    names = ("HOTEL", "CINEMA", "NOODLES", "BOOKS", "COFFEE", "ARCADE")
    for index, (tx, tz, width, height) in enumerate(towers):
        facade(df, folder, "Lights_Tower{:02d}".format(index + 1), tx, tz,
               width, width * 0.9, floors=max(3, int(height // 22.0)),
               floor_h=22.0, wall_color=(58, 58, 68), roof_color=(40, 40, 46),
               seed=index + 101, lit_ratio=0.75,
               sign_text=names[index])
        sign_plate(df, folder, "Lights_Neon{:02d}".format(index + 1), names[index],
                   (tx, height * 0.72, tz - width * 0.46), yaw=180.0,
                   size=(width * 0.8, 8.0, 0.5), canvas=(520, 150),
                   text_color=(255, 150, 200) if index % 2 else (150, 236, 255),
                   bg=(22, 18, 26))
        place(df, folder, "Lights_NeonGlow{:02d}".format(index + 1),
              (width * 0.8, 0.4, 0.3), (tx, height * 0.72, tz - width * 0.47),
              color=(255, 150, 200) if index % 2 else (150, 236, 255),
              material="Neon", transparency=0.35, can_collide=False,
              cast_shadow=False, attrs={"MoNightLight": True})

    # rooftop cafe on the tallest: tables, chairs, string lights
    slab(df, folder, "Lights_RoofDeck", 1170.0, 640.0, 70.0, 60.0, WOOD,
         material="WoodPlanks", top=152.0, thickness=1.4, can_collide=True,
         cast_shadow=True)
    for index in range(4):
        place(df, folder, "Lights_RoofTable{:02d}".format(index + 1), (8.0, 0.6, 8.0),
              (1145.0 + (index % 2) * 46.0, 154.0, 620.0 + (index // 2) * 40.0),
              color=(238, 232, 214), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
    for index in range(8):
        place(df, folder, "Lights_RoofBulb{:02d}".format(index + 1), (0.8, 0.8, 0.8),
              (1138.0 + index * 9.0, 158.0, 612.0), color=(255, 226, 170),
              material="Neon", can_collide=False, cast_shadow=False,
              attrs={"MoNightLight": True, "MoBulb": True})

    # street level: crossings, cars, animated ad boards, performers
    crosswalk(df, folder, "Lights_CrossA", 1200.0, 760.0, 120.0, 24.0, yaw=0.0)
    crosswalk(df, folder, "Lights_CrossB", 1200.0, 860.0, 120.0, 24.0, yaw=0.0)
    for index in range(5):
        car_x = 1000.0 + index * 110.0
        car_z = 812.0 + (index % 2) * 10.0
        place(df, folder, "Lights_Car{}".format(index + 1), (44.0, 12.0, 20.0),
              (car_x, 7.0, car_z), color=(60, 62, 72) if index % 2 else (110, 46, 52),
              material="Metal", can_collide=False, cast_shadow=True)
        place(df, folder, "Lights_CarCabin{}".format(index + 1), (24.0, 8.0, 18.0),
              (car_x - 2.0, 15.0, car_z), color=(120, 130, 140), material="Glass",
              transparency=0.35, can_collide=False, cast_shadow=False)
        for light in (-1, 1):
            place(df, folder, "Lights_CarLight{}{}".format(index + 1,
                                                           "A" if light < 0 else "B"),
                  (1.6, 1.6, 1.6), (car_x + 21.0, 6.0, car_z + light * 7.0),
                  color=(255, 236, 190), material="Neon", can_collide=False,
                  cast_shadow=False, attrs={"MoNightLight": True})
    for index in range(4):
        place(df, folder, "Lights_AdBoard{:02d}".format(index + 1), (30.0, 44.0, 1.0),
              (940.0 + index * 150.0, 26.0, 700.0), color=(28, 26, 32),
              material="SmoothPlastic", can_collide=False, cast_shadow=False,
              attrs={"MoAdBoard": index + 1})
        place(df, folder, "Lights_AdGlow{:02d}".format(index + 1), (26.0, 40.0, 0.2),
              (940.0 + index * 150.0, 26.0, 700.6), color=(120, 216, 255),
              material="Neon", transparency=0.45, can_collide=False,
              cast_shadow=False, attrs={"MoNightLight": True})
    for index in range(3):
        bench(df, folder, "Lights_Bench{:02d}".format(index + 1),
              (1050.0 + index * 90.0, 0.0, 960.0), yaw=0.0, length=8.0)
    npc(df, folder, "Npc_Neon", (1120.0, 0.0, 870.0), yaw=200.0,
        npc_id="npc_neon", title="the busker", shirt=(196, 96, 152))
    for index in range(4):
        streetlamp(df, folder, "Lights_Lamp{:02d}".format(index + 1),
                   (960.0 + index * 160.0, 0.0, 780.0), yaw=180.0, height=18.0,
                   range_studs=52.0)

    _plinth(df, folder, "w_lights_1", (1200.0, 0.0, 824.0), 1)
    _plinth(df, folder, "w_lights_2", (1000.0, 0.0, 960.0), 2)
    _plinth(df, folder, "w_lights_3", (1420.0, 0.0, 760.0), 3)
    zone(df, folder, "Lights_Zone", "district_citylights", (1200.0, 8.0, 790.0),
         (580.0, 20.0, 440.0), kind="District")
    return folder


# ---------------------------------------------------- 16 the valley of seasons --

def build_seasons(df, root):
    folder = _root(df, root, "seasons")
    # four quadrants, each its own ground and its own weather of the mind
    quad = (("Spring", 1112.0, -410.0, (128, 172, 112), (198, 152, 178)),
            ("Summer", 1388.0, -410.0, (196, 184, 140), (232, 196, 120)),
            ("Autumn", 1112.0, -170.0, (168, 142, 92), (206, 130, 64)),
            ("Winter", 1388.0, -170.0, (222, 228, 236), (236, 242, 248)))
    for name, cx, cz, ground, accent in quad:
        rect_ground(df, folder, "Season{}_Ground".format(name), cx - 138.0,
                    cx + 138.0, cz - 120.0, cz + 120.0, ground,
                    material="Snow" if name == "Winter" else "Grass", top=0.0,
                    thickness=1.0, attrs={"MoSurface": name})
        sign_plate(df, folder, "Season{}_Sign".format(name), name.upper(),
                   (cx - 138.0, 12.0, cz - 112.0), yaw=90.0, size=(30.0, 3.0, 0.2),
                   canvas=(520, 110), text_color=(250, 244, 226), bg=(38, 36, 34))

    # spring: blossom, flower beds, a low arch
    for index in range(6):
        tree(df, folder, "SeasonSpring_Tree{:02d}".format(index + 1),
             (1010.0 + index * 40.0, 0.0, -490.0), kind="blossom", scale=0.95,
             seed=index + 111)
    flowerbed(df, folder, "SeasonSpring_Bed", 1112.0, -430.0, 180.0, 40.0, seed=13)
    for index in range(3):
        place(df, folder, "SeasonSpring_Arch{}".format(index + 1), (30.0, 1.0, 1.0),
              (1030.0 + index * 60.0, 10.0, -370.0), color=(232, 196, 210),
              material="Fabric", can_collide=False, cast_shadow=True, pitch=0.0)

    # summer: a lake, a jetty, a parasol or two
    water(df, folder, "SeasonSummer_Lake", 1388.0, -430.0, 200.0, 150.0, y=-0.1,
          color=(58, 132, 148))
    for index in range(5):
        place(df, folder, "SeasonSummer_Jetty{:02d}".format(index + 1),
              (8.0, 0.3, 26.0), (1388.0, 0.6, -360.0 - index * 0.0),
              color=WOOD, material="WoodPlanks", can_collide=True,
              cast_shadow=False)
    for index in range(3):
        place(df, folder, "SeasonSummer_Parasol{}".format(index + 1),
              (0.4, 9.0, 9.0), (1440.0 + index * 24.0, 4.0, -330.0),
              color=(238, 176, 96) if index % 2 else (222, 96, 96),
              material="Fabric", shape="Cylinder", can_collide=False,
              cast_shadow=True)
        bench(df, folder, "SeasonSummer_Chair{}".format(index + 1),
              (1440.0 + index * 24.0, 0.0, -336.0), yaw=0.0, length=5.0)

    # autumn: a leaf trail, benches, one lamp
    trail(df, folder, "SeasonAutumn_Trail", (1000.0, -170.0), (1230.0, -100.0),
          width=9.0, color=(142, 106, 66), lamp_every=0.0)
    for index in range(6):
        tree(df, folder, "SeasonAutumn_Tree{:02d}".format(index + 1),
             (1030.0 + index * 34.0, 0.0, -230.0), kind="broadleaf", scale=0.9,
             seed=index + 121)
    for index in range(3):
        bench(df, folder, "SeasonAutumn_Bench{}".format(index + 1),
              (1060.0 + index * 52.0, 0.0, -150.0), yaw=0.0, length=7.0)
    for index in range(6):
        place(df, folder, "SeasonAutumn_Leaf{}".format(index + 1), (3.0, 0.2, 3.0),
              (1080.0 + index * 18.0, 0.5, -186.0), color=(206, 130, 64),
              material="Grass", can_collide=False, cast_shadow=False,
              attrs={"MoBob": True})

    # winter: snow, a frozen pond, a small warm cabin
    water(df, folder, "SeasonWinter_Pond", 1388.0, -96.0, 150.0, 90.0, y=-0.05,
          color=(168, 196, 210))
    for index in range(4):
        place(df, folder, "SeasonWinter_Snowbank{}".format(index + 1),
              (140.0, 3.0, 30.0), (1388.0, 1.5, -20.0 + index * 8.0),
              color=(240, 246, 252), material="Snow", can_collide=False,
              cast_shadow=False)
    _room(df, folder, "SeasonWinter_Cabin", 1470.0, -110.0, 70.0, 56.0, height=18.0,
          colour=(120, 92, 66), door="west", floor_colour=(112, 82, 58))
    place(df, folder, "SeasonWinter_CabinRoof", (78.0, 10.0, 64.0),
          (1470.0, 24.0, -110.0), color=(236, 242, 248), material="Snow",
          shape="Wedge", can_collide=False, cast_shadow=True)
    fireplace = place(df, folder, "SeasonWinter_Fire", (6.0, 6.0, 4.0),
                      (1445.0, 4.0, -110.0), color=(255, 150, 72), material="Neon",
                      can_collide=False, cast_shadow=False)
    df.point_light(fireplace, (255, 150, 80), brightness=1.6, range_studs=30.0,
                   name="FireLight")
    df.particles(fireplace, "Embers", (255, 180, 90), (255, 240, 200), rate=10.0,
                 size_val=0.3, life=(0.8, 1.8), speed=(1.0, 2.0), light_emission=1.0)
    for index in range(3):
        tree(df, folder, "SeasonWinter_Tree{:02d}".format(index + 1),
             (1320.0 + index * 40.0, 0.0, -40.0), kind="pine", scale=0.85,
             seed=index + 131)

    _plinth(df, folder, "w_season_1", (1112.0, 0.0, -410.0), 1)
    _plinth(df, folder, "w_season_2", (1388.0, 0.0, -430.0), 2)
    _plinth(df, folder, "w_season_3", (1112.0, 0.0, -170.0), 3)
    _plinth(df, folder, "w_season_4", (1388.0, 0.0, -170.0), 4)
    npc(df, folder, "Npc_Herbalist", (1112.0, 0.0, -300.0), yaw=180.0,
        npc_id="npc_herbalist", title="the herbalist", shirt=(120, 148, 108))
    streetlamp(df, folder, "Season_LampA", (1250.0, 0.0, -300.0), height=14.0)
    streetlamp(df, folder, "Season_LampB", (1250.0, 0.0, -120.0), height=14.0)
    zone(df, folder, "Season_Zone", "district_seasons", (1250.0, 8.0, -290.0),
         (600.0, 20.0, 470.0), kind="District")
    return folder


# ---------------------------------------------------- 15 the observatory --

def build_observatory(df, root):
    folder = _root(df, root, "observatory")
    rect_ground(df, folder, "Obs_Terrace", 1600, 2100, 620, 1100, (112, 118, 138),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    # the tower, the dome, and the slit that opens on the sky
    cylinder(df, folder, "Obs_Tower", (120.0, 90.0, 90.0), (1850.0, 60.0, 860.0),
             color=(206, 200, 186), material="Marble")
    cylinder(df, folder, "Obs_Drum", (26.0, 78.0, 78.0), (1850.0, 132.0, 860.0),
             color=(188, 182, 168), material="Marble")
    sphere(df, folder, "Obs_Dome", 78.0, (1850.0, 172.0, 860.0), (86, 96, 116),
           material="Metal", can_collide=True, cast_shadow=True)
    place(df, folder, "Obs_Slit", (14.0, 8.0, 70.0), (1850.0, 186.0, 860.0),
          color=(30, 34, 44), material="SmoothPlastic", can_collide=False,
          cast_shadow=False, pitch=0.0)
    place(df, folder, "Obs_StarLamp", (4.0, 4.0, 4.0), (1850.0, 190.0, 860.0),
          color=(240, 240, 255), material="Neon", can_collide=False,
          cast_shadow=False, attrs={"MoNightLight": True})
    df.point_light(place(df, folder, "Obs_SkyLight", (2.0, 2.0, 2.0),
                         (1850.0, 168.0, 860.0), color=(220, 226, 255),
                         material="Neon", transparency=0.5, can_collide=False,
                         cast_shadow=False),
                   (208, 216, 255), brightness=1.2, range_studs=90.0, name="Skylight")

    # the planetarium: a room with a dome of stars painted in small lights
    _room(df, folder, "Obs_Planetarium", 1740.0, 760.0, 200.0, 160.0, height=30.0,
          colour=(58, 62, 78), door="south", floor_colour=(44, 46, 56),
          door_width=16.0)
    for index in range(40):
        angle = index * 9.0
        rad = deg(angle)
        radius = 20.0 + (index % 5) * 14.0
        height = 26.0 - (radius / 90.0) * 8.0
        place(df, folder, "Obs_Star{:02d}".format(index + 1), (1.0, 1.0, 1.0),
              (1740.0 + math.cos(rad) * radius, height, 760.0 + math.sin(rad) * radius),
              color=(238, 240, 255), material="Neon", can_collide=False,
              cast_shadow=False, attrs={"MoStar": index + 1})

    # three constellations on the terrace floor, one for each year
    for year in range(3):
        base_x = 1670.0 + year * 130.0
        base_z = 980.0
        offsets = ((0.0, 0.0), (18.0, -16.0), (40.0, -6.0), (56.0, 18.0),
                   (34.0, 34.0), (12.0, 26.0), (-8.0, 14.0))
        points = []
        for index, (ox, oz) in enumerate(offsets):
            px = base_x + ox
            pz = base_z + oz
            points.append((px, pz))
            place(df, folder, "Obs_Constellation{}_{}".format(year + 1, index + 1),
                  (2.4, 0.4, 2.4), (px, 0.9, pz), color=(240, 240, 255),
                  material="Neon", can_collide=False, cast_shadow=False,
                  attrs={"MoConstellation": year + 1, "MoStar": index + 1})
        for index in range(len(points) - 1):
            (ax, az), (bx, bz) = points[index], points[index + 1]
            length = math.hypot(bx - ax, bz - az)
            place(df, folder, "Obs_Link{}_{}".format(year + 1, index + 1),
                  (0.35, 0.2, length), ((ax + bx) / 2.0, 0.85, (az + bz) / 2.0),
                  yaw=-deg(math.atan2(bz - az, bx - ax)), color=(140, 176, 236),
                  material="Neon", transparency=0.3, can_collide=False,
                  cast_shadow=False)
        sign_plate(df, folder, "Obs_ConstellationLabel{}".format(year + 1),
                   "YEAR {}".format(year + 1), (base_x + 24.0, 3.0, base_z + 46.0),
                   yaw=180.0, size=(30.0, 2.4, 0.16), canvas=(520, 90),
                   text_color=(212, 226, 255), bg=(30, 34, 46))

    # telescopes on the terrace, four of them, all pointing at nothing yet
    for index in range(4):
        angle = 30.0 + index * 90.0
        rad = deg(angle)
        tx = 1850.0 + math.cos(rad) * 120.0
        tz = 860.0 + math.sin(rad) * 120.0
        cylinder(df, folder, "Obs_TelescopePost{:02d}".format(index + 1),
                 (7.0, 2.4, 2.4), (tx, 3.5, tz), color=(70, 74, 82),
                 material="Metal")
        place(df, folder, "Obs_TelescopeTube{:02d}".format(index + 1),
              (14.0, 3.0, 3.0), (tx, 9.0, tz), yaw=angle + 90.0, color=(206, 202, 194),
              material="Metal", pitch=26.0)
        place(df, folder, "Obs_TelescopeEye{:02d}".format(index + 1),
              (1.2, 1.2, 1.2), (tx, 12.0, tz), color=(255, 238, 190),
              material="Neon", can_collide=False, cast_shadow=False,
              attrs={"MoNightLight": True})

    # star maps on the wall of the approach
    for index in range(6):
        place(df, folder, "Obs_StarMap{:02d}".format(index + 1), (20.0, 26.0, 0.5),
              (1610.0 + index * 26.0, 14.0, 700.0), color=(26, 30, 40),
              material="SmoothPlastic", can_collide=False, cast_shadow=False,
              attrs={"MoPlaque": "starmap", "MoBlank": True})

    _plinth(df, folder, "w_star_1", (1740.0, 0.0, 900.0), 1)
    _plinth(df, folder, "w_star_2", (1850.0, 0.0, 700.0), 2)
    _plinth(df, folder, "w_star_3", (1980.0, 0.0, 980.0), 3)
    npc(df, folder, "Npc_Astronomer", (1740.0, 0.0, 860.0), yaw=180.0,
        npc_id="npc_astronomer", title="the astronomer", shirt=(74, 86, 124))
    for index in range(5):
        tree(df, folder, "Obs_Tree{:02d}".format(index + 1),
             (1630.0, 0.0, 640.0 + index * 90.0), kind="pine", scale=1.0,
             seed=index + 141)
    for index in range(4):
        place(df, folder, "Obs_PlazaStone{:02d}".format(index + 1), (10.0, 1.0, 10.0),
              (1700.0 + index * 80.0, 0.5, 640.0), color=STONE, material="Slate",
              can_collide=True, cast_shadow=False)
    zone(df, folder, "Obs_Zone", "district_observatory", (1850.0, 8.0, 860.0),
         (500.0, 20.0, 500.0), kind="District")
    return folder


# ---------------------------------------------------- 13 the infinite archive --

def build_infinite(df, root):
    folder = _root(df, root, "infinite")
    rect_ground(df, folder, "Inf_Court", 600, 1150, -880, -520, (134, 130, 122),
                material="Slate", top=0.0, thickness=1.0,
                attrs={"MoSurface": "Stone"})
    # three floors, stacked and offset, each a long room of shelves
    for floor in range(3):
        y = floor * 26.0
        _room(df, folder, "Inf_Floor{}".format(floor + 1), 880.0, -700.0,
              420.0, 260.0, height=24.0, colour=(140, 132, 118), door="south",
              floor_colour=(118, 110, 98), y0=y, door_width=18.0)
        for shelf_index in range(8):
            _shelf(df, folder, "Inf_Shelf{}_{}".format(floor + 1, shelf_index + 1),
                   (700.0 + shelf_index * 48.0, y + 0.2, -790.0 + (shelf_index % 2) * 8.0),
                   yaw=0.0, width=38.0, height=16.0)
        for shelf_index in range(6):
            _shelf(df, folder, "Inf_ShelfB{}_{}".format(floor + 1, shelf_index + 1),
                   (1040.0, y + 0.2, -800.0 + shelf_index * 40.0),
                   yaw=90.0, width=34.0, height=16.0)
        # the staircase: a stepped ramp between floors
        if floor < 2:
            for step in range(6):
                place(df, folder, "Inf_Stair{}_{}".format(floor + 1, step + 1),
                      (26.0, 4.4, 8.0),
                      (1040.0, y + 2.2 + step * 4.4, -580.0 - step * 6.0),
                      color=(150, 142, 128), material="Concrete",
                      can_collide=True, cast_shadow=False)
        sign_plate(df, folder, "Inf_FloorSign{}".format(floor + 1),
                   ("FLOOR ONE", "FLOOR TWO", "FLOOR THREE")[floor],
                   (700.0, y + 18.0, -572.0), yaw=0.0, size=(44.0, 3.0, 0.2),
                   canvas=(520, 100), text_color=GOLD, bg=(34, 30, 26))

    # reading desks
    for index in range(6):
        place(df, folder, "Inf_Desk{}".format(index + 1), (22.0, 1.0, 8.0),
              (700.0 + (index % 3) * 90.0, 4.4, -640.0 + (index // 3) * 40.0),
              color=WOOD, material="WoodPlanks", can_collide=False,
              cast_shadow=False)
        bench(df, folder, "Inf_DeskSeat{}".format(index + 1),
              (700.0 + (index % 3) * 90.0, 3.0, -632.0 + (index // 3) * 40.0),
              yaw=0.0, length=8.0)

    # the room for memories not yet discovered: dark, one lamp, one empty shelf
    _room(df, folder, "Inf_Undiscovered", 960.0, -840.0, 90.0, 70.0, height=18.0,
          colour=(52, 48, 46), door="north", floor_colour=(40, 38, 36), light=False)
    place(df, folder, "Inf_UndiscoveredLamp", (1.6, 1.6, 1.6), (960.0, 12.0, -840.0),
          color=(255, 236, 190), material="Neon", can_collide=False,
          cast_shadow=False, attrs={"MoNightLight": True})
    sign_plate(df, folder, "Inf_UndiscoveredSign", "NOT YET", (960.0, 8.0, -876.0),
               yaw=0.0, size=(26.0, 2.2, 0.18), canvas=(360, 90),
               text_color=(196, 186, 168), bg=(30, 28, 26))
    _shelf(df, folder, "Inf_UndiscoveredShelf", (960.0, 0.2, -830.0), yaw=0.0,
           width=50.0, height=14.0)

    # the entrance colonnade and the name over it
    for index in range(6):
        place(df, folder, "Inf_Column{}".format(index + 1), (3.4, 30.0, 3.4),
              (700.0 + index * 72.0, 15.0, -566.0), color=(212, 204, 186),
              material="Marble")
    place(df, folder, "Inf_Colonnade", (450.0, 2.0, 18.0), (880.0, 31.0, -566.0),
          color=(206, 198, 180), material="Marble", can_collide=False,
          cast_shadow=True)
    sign_plate(df, folder, "Inf_Name", "THE INFINITE ARCHIVE", (880.0, 26.0, -576.0),
               yaw=180.0, size=(150.0, 5.0, 0.3), canvas=(1400, 140),
               text_color=GOLD, bg=(36, 32, 28))

    _plinth(df, folder, "w_infinite_1", (880.0, 0.0, -600.0), 1)
    _plinth(df, folder, "w_infinite_2", (760.0, 26.0, -700.0), 2)
    _plinth(df, folder, "w_infinite_3", (1000.0, 52.0, -700.0), 3)
    npc(df, folder, "Npc_Librarian", (880.0, 0.0, -640.0), yaw=0.0,
        npc_id="npc_librarian", title="the librarian", shirt=(112, 96, 84))
    for index in range(4):
        lantern_post(df, folder, "Inf_Lantern{}".format(index + 1),
                     (700.0 + index * 100.0, 0.0, -600.0), height=8.0)
    zone(df, folder, "Inf_Zone", "district_infinite", (880.0, 8.0, -700.0),
         (500.0, 20.0, 340.0), kind="District")
    return folder


BUILDERS = {
    "beginning": build_beginning,
    "conversations": build_conversations,
    "atelier": build_atelier,
    "sound": build_sound,
    "monthsary": build_monthsary,
    "theater": build_theater,
    "festival": build_festival,
    "distance": build_distance,
    "citylights": build_citylights,
    "seasons": build_seasons,
    "observatory": build_observatory,
    "infinite": build_infinite,
}
