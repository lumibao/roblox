#!/usr/bin/env python3
"""The nine districts of the open world, and the places inside them.

Everything here is *place*, never personal history. A bakery says `BAKERY`; a
bench has a blank brass plaque the client writes on; a memory object is an empty
frame with a key on it. The words that matter live in `src/.../World.lua`, one
slot per key, so replacing a placeholder with a real memory never touches
geometry.

Coordinates are in studs, x east, z south, ground at y = 0. The museum occupies
x [-152, 152], z [-205, 66]; every district lives outside that box.
"""

import math
import random

from museum_core import deg, place
from world_core import (AMBER, ASPHALT, BAKED_LIGHT, BRICK, BRICK_PALE, CRYSTAL,
                        DIRT, GLASS, LEAF_BLOSSOM, NEON_CYAN, NEON_PINK,
                        PLASTER, PLASTER_WARM, ROOF, ROOF_SLATE, STONE, STONE_DARK,
                        WOOD, WOOD_DARK, bench, bin_, bridge, bush, bus_stop,
                        crosswalk, cylinder, facade, fence, flowerbed, fountain,
                        gate, gazebo, hedge, house, hydrant, lantern_post,
                        mailbox, memory_object, npc, picnic_table, playground,
                        plaza_tile, railing, rect_ground, road, rock, shopfront,
                        sign_plate, slab, sphere, statue, street_sign, streetlamp,
                        traffic_light, trail, tree, water, zone)

# ---------------------------------------------------------------- the table --

DISTRICTS = [
    # id, label, bounds (x0, x1, z0, z1), area colour, ground material
    ("plaza", "MUSEUM GROUNDS", (-200, 200, 66, 300), (188, 182, 168), "Slate"),
    ("school", "THE SCHOOL DISTRICT", (-680, -260, 100, 560), (96, 122, 78), "Grass"),
    ("residential", "THE NEIGHBOURHOOD", (260, 680, 100, 560), (100, 126, 80), "Grass"),
    ("city", "THE CITY", (-300, 300, 562, 980), (176, 172, 162), "Slate"),
    ("firstdate", "WHERE IT STARTED", (-1100, -380, 700, 1100), (196, 184, 156), "Sand"),
    ("rainypark", "THE RAINY PARK", (380, 820, 720, 1140), (92, 118, 76), "Grass"),
    ("archive", "THE LONG ARCHIVE", (-380, -220, -640, -280), (150, 144, 132), "Slate"),
    ("fantasy", "THE OTHER WORLD", (-212, 300, -920, -580), (64, 66, 86), "Slate"),
    ("garden", "THE FINAL GARDEN", (-460, 460, -1400, -1000), (78, 110, 70), "Grass"),
]

import districts2

# The second ring is declared in districts2.py and merged here, so there is one
# registry, one BUILDERS table and one set of bounds for the whole map.
DISTRICTS = DISTRICTS + list(districts2.DISTRICTS)

DISTRICT_IDS = [row[0] for row in DISTRICTS]
DISTRICT_BOUNDS = {row[0]: row[2] for row in DISTRICTS}

MARBLE_TOP = (236, 230, 216)

MEMORY_KEYS = {
    "plaza": ["w_plaza_1", "w_plaza_2", "w_plaza_3"],
    "school": ["w_school_1", "w_school_2", "w_school_3", "w_school_4"],
    "residential": ["w_home_1", "w_home_2", "w_home_3", "w_home_4"],
    "city": ["w_city_1", "w_city_2", "w_city_3", "w_city_4", "w_city_5"],
    "firstdate": ["w_date_1", "w_date_2", "w_date_3"],
    "rainypark": ["w_park_1", "w_park_2", "w_park_3", "w_park_4"],
    "archive": ["w_archive_1", "w_archive_2", "w_archive_3", "w_archive_4"],
    "fantasy": ["w_fantasy_1", "w_fantasy_2", "w_fantasy_3", "w_fantasy_4", "w_fantasy_5"],
    "garden": ["w_garden_1", "w_garden_2", "w_garden_3"],
}

MEMORY_KEYS = dict(MEMORY_KEYS)
MEMORY_KEYS.update(districts2.MEMORY_KEYS)

NPC_IDS = ["npc_guide", "npc_caretaker", "npc_student", "npc_neighbour",
           "npc_postman", "npc_florist", "npc_busker", "npc_waiter",
           "npc_groundskeeper", "npc_archivist", "npc_keeper"] + list(districts2.NPC_IDS)


def district_root(df, root, district_id):
    return df.folder(root, "District_" + district_id,
                     attrs={"MoDistrict": district_id})


def _memory_plinth(df, folder, key, pos, index, yaw=0.0):
    """A memory object on a small stone plinth, so it reads as curated."""
    x, y, z = pos
    place(df, folder, "Plinth_" + key, (3.6, 1.2, 3.6), (x, y + 0.6, z), yaw=yaw,
          color=STONE, material="Slate", can_collide=True, cast_shadow=False)
    memory_object(df, folder, key, (x, y + 1.6, z), index=index)


def _tree_line(df, folder, prefix, points, kind="broadleaf", scale=1.0, seed=0):
    for index, (x, z) in enumerate(points):
        tree(df, folder, "{}{:02d}".format(prefix, index + 1), (x, 0.0, z),
             kind=kind, scale=scale, seed=seed + index)


def _lamp_line(df, folder, prefix, points, height=14.0, yaw=0.0):
    for index, (x, z) in enumerate(points):
        streetlamp(df, folder, "{}{:02d}".format(prefix, index + 1), (x, 0.0, z),
                   yaw=yaw, height=height)


# ------------------------------------------------------------------- plaza --

def build_plaza(df, root):
    d = district_root(df, root, "plaza")
    rect_ground(df, d, "Plaza_Ground", -200, 200, 66, 300, (188, 182, 168),
                material="Slate", thickness=8.0)
    plaza_tile(df, d, "Plaza_Pave", 0, 176, 340, 210, seed=3)
    place(df, d, "Plaza_Axis", (24.0, 0.22, 226.0), (0.0, 0.15, 179.0),
          color=(226, 220, 204), material="Marble", can_collide=False,
          cast_shadow=False)

    # two reflecting pools either side of the approach
    for side in (-1, 1):
        cx = side * 104.0
        water(df, d, "Plaza_Pool{}".format("W" if side < 0 else "E"),
              cx, 170.0, 66.0, 96.0, y=0.5, color=(44, 86, 104))
        for edge, (sx, sz, ox, oz) in enumerate((
                (70.0, 3.0, 0.0, -50.0), (70.0, 3.0, 0.0, 50.0),
                (3.0, 103.0, -35.0, 0.0), (3.0, 103.0, 35.0, 0.0))):
            place(df, d, "Plaza_PoolKerb{}{}".format("W" if side < 0 else "E", edge + 1),
                  (sx, 1.4, sz), (cx + ox, 0.3, 170.0 + oz), color=STONE_DARK,
                  material="Slate", can_collide=True, cast_shadow=False)

    fountain(df, d, "Plaza_Fountain", 0.0, 246.0, radius=17.0)
    statue(df, d, "Plaza_StatueW", (-150.0, 0.0, 120.0), yaw=90.0,
           text="THE PAIR\n\ntwo figures, one plinth")
    statue(df, d, "Plaza_StatueE", (150.0, 0.0, 120.0), yaw=-90.0,
           text="THE PAIR\n\ntwo figures, one plinth")

    gate(df, d, "Gate_plaza", (0.0, 0.0, 292.0), yaw=0.0,
         text="THE MUSEUM OF US", district="plaza", width=46.0, height=24.0)

    # information kiosk with the world map on its back
    place(df, d, "Plaza_Kiosk", (10.0, 9.0, 6.0), (-70.0, 4.5, 96.0), yaw=0.0,
          color=WOOD, material="Wood")
    sign_plate(df, d, "Plaza_KioskMap", "THE GROUNDS\n\nplaza · gardens · city\nschool · home · the park",
               (-70.0, 6.2, 99.2), yaw=0.0, size=(8.4, 5.2, 0.2),
               canvas=(420, 300), text_color=(240, 232, 208), bg=(34, 32, 30))
    zone(df, d, "Plaza_KioskZone", "plaza_kiosk", (-70.0, 4.0, 97.0),
         (14.0, 8.0, 10.0), kind="Look")

    for index, x in enumerate((-168.0, -128.0, 128.0, 168.0)):
        bench(df, d, "Plaza_Bench{}".format(index + 1), (x, 0.0, 214.0),
              yaw=90.0 if x < 0 else -90.0, length=8.0)
    _tree_line(df, d, "Plaza_Blossom", [(-186.0, 96.0), (-186.0, 140.0),
                                        (-186.0, 268.0), (186.0, 96.0),
                                        (186.0, 140.0), (186.0, 268.0)],
               kind="blossom", scale=1.05, seed=11)
    _lamp_line(df, d, "Plaza_Lamp", [(-60.0, 92.0), (0.0, 92.0), (60.0, 92.0),
                                     (-90.0, 300.0), (90.0, 300.0)], height=15.0)
    for index, x in enumerate((-42.0, 42.0)):
        cylinder(df, d, "Plaza_Flagpole{}".format(index + 1), (34.0, 0.5, 0.5),
                 (x, 17.0, 86.0), color=(196, 196, 190), material="Metal")
        place(df, d, "Plaza_Flag{}".format(index + 1), (0.15, 6.0, 9.0),
              (x + 4.7, 30.0, 86.0), color=(226, 220, 202), material="Fabric",
              can_collide=False, cast_shadow=False, attrs={"MoWind": True})

    for index, (x, z, yaw) in enumerate(((-150.0, 100.0, 0.0), (150.0, 100.0, 0.0),
                                         (-150.0, 250.0, 0.0), (150.0, 250.0, 0.0))):
        flowerbed(df, d, "Plaza_Bed{}".format(index + 1), x, z, 18.0, 16.0,
                  seed=index * 5)

    _memory_plinth(df, d, "w_plaza_1", (-96.0, 0.0, 262.0), 1)
    _memory_plinth(df, d, "w_plaza_2", (96.0, 0.0, 262.0), 2)
    _memory_plinth(df, d, "w_plaza_3", (0.0, 0.0, 214.0), 3)

    npc(df, d, "Npc_Guide", (0.0, 0.0, 82.0), yaw=180.0, npc_id="npc_guide",
        title="The Guide", shirt=(58, 66, 92), hair=(58, 44, 36))
    zone(df, d, "Plaza_Photo", "plaza_fountain", (0.0, 3.0, 246.0),
         (44.0, 10.0, 44.0), kind="PhotoSpot")
    return d


# ------------------------------------------------------------------ school --

def build_school(df, root):
    d = district_root(df, root, "school")
    rect_ground(df, d, "School_Ground", -680, -260, 100, 560, (96, 122, 78),
                material="Grass", thickness=8.0)
    rect_ground(df, d, "School_Yard", -640, -300, 300, 540, (150, 144, 130),
                material="Concrete")

    # the school itself, facing the yard
    facade(df, d, "School_Building", -470.0, 200.0, 150.0, 62.0, 3, floor_h=13.0,
           wall_color=BRICK, roof_color=ROOF_SLATE, yaw=180.0, seed=5,
           lit_ratio=0.55, sign_text="SCHOOL", roof_style="flat")
    for index in range(5):
        place(df, d, "School_Step{}".format(index + 1), (26.0, 0.6, 2.4),
              (-470.0, 0.9 + index * 0.62, 236.0 + index * 2.2),
              color=STONE, material="Concrete", can_collide=True, cast_shadow=False)
    for index in range(4):
        cylinder(df, d, "School_Column{}".format(index + 1), (16.0, 2.0, 2.0),
                 (-530.0 + index * 40.0, 8.0, 244.0), color=(232, 226, 210),
                 material="Concrete")

    # clock tower to one side, with a real clock face
    cylinder(df, d, "School_Tower", (44.0, 16.0, 16.0), (-570.0, 22.0, 200.0),
             color=BRICK_PALE, material="Brick")
    place(df, d, "School_TowerCap", (18.0, 8.0, 18.0), (-570.0, 47.0, 200.0),
          color=ROOF_SLATE, material="Slate", can_collide=False, cast_shadow=True)
    clock = place(df, d, "School_Clock", (0.3, 7.0, 7.0), (-570.0, 40.0, 208.4),
                  color=(246, 242, 230), material="SmoothPlastic",
                  can_collide=False, cast_shadow=False)
    from museum_core import surface_text
    surface_text(df, clock, "3:25", face=2, canvas=(220, 220),
                 label_name="ClockText", text_color=(38, 36, 34),
                 bg=(246, 242, 230), bg_transparency=1.0, gui_name="ClockGui")

    # covered walkway with lockers, the corridor you remember from school
    for index in range(9):
        x = -630.0 + index * 40.0
        cylinder(df, d, "School_WalkPost{}".format(index + 1), (12.0, 1.2, 1.2),
                 (x, 6.0, 282.0), color=(228, 222, 206), material="Concrete")
        place(df, d, "School_Locker{}".format(index + 1), (5.4, 9.0, 1.4),
              (x + 18.0, 4.5, 292.0), color=(64, 96, 118), material="Metal",
              can_collide=True)
        place(df, d, "School_LockerVent{}".format(index + 1), (3.6, 0.5, 0.2),
              (x + 18.0, 7.4, 291.2), color=(40, 62, 78), material="Metal",
              can_collide=False, cast_shadow=False)
    place(df, d, "School_WalkRoof", (330.0, 0.8, 18.0), (-470.0, 12.4, 284.0),
          color=ROOF_SLATE, material="Slate", can_collide=False, cast_shadow=True)

    # yard: track, court, bleachers, goals, flagpole, notice board
    for index, (sx, sz, ox, oz) in enumerate(((400.0, 6.0, 0.0, -96.0),
                                              (400.0, 6.0, 0.0, 96.0),
                                              (6.0, 190.0, -200.0, 0.0),
                                              (6.0, 190.0, 200.0, 0.0))):
        place(df, d, "School_Track{}".format(index + 1), (sx, 0.16, sz),
              (-470.0 + ox, 0.1, 410.0 + oz), color=(178, 92, 74),
              material="Ground", can_collide=False, cast_shadow=False)
    place(df, d, "School_Court", (110.0, 0.18, 70.0), (-390.0, 0.1, 410.0),
          color=(96, 118, 96), material="Concrete", can_collide=False,
          cast_shadow=False)
    for side in (-1, 1):
        cylinder(df, d, "School_Hoop{}".format("A" if side < 0 else "B"),
                 (12.0, 0.6, 0.6), (-390.0 + side * 54.0, 6.0, 410.0),
                 color=(120, 120, 124), material="Metal")
        place(df, d, "School_Board{}".format("A" if side < 0 else "B"),
              (0.3, 3.2, 5.4), (-390.0 + side * 54.0, 12.0, 410.0),
              color=(236, 232, 220), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
    for tier in range(4):
        place(df, d, "School_Bleacher{}".format(tier + 1), (120.0, 1.6, 5.0),
              (-470.0, 0.8 + tier * 1.6, 520.0 - tier * 5.0),
              color=(112, 104, 92), material="Concrete", can_collide=True,
              cast_shadow=False)
    for side in (-1, 1):
        cylinder(df, d, "School_Goal{}".format("A" if side < 0 else "B"),
                 (14.0, 0.5, 0.5), (-470.0 + side * 70.0, 7.0, 314.0),
                 color=(232, 228, 216), material="Metal")
    cylinder(df, d, "School_Flagpole", (40.0, 0.5, 0.5), (-340.0, 20.0, 320.0),
             color=(198, 198, 192), material="Metal")
    place(df, d, "School_Flag", (0.15, 9.0, 13.0), (-334.0, 35.0, 320.0),
          color=(216, 104, 96), material="Fabric", can_collide=False,
          cast_shadow=False, attrs={"MoWind": True})
    notice = sign_plate(df, d, "School_Notice", "NOTICE BOARD",
                        (-300.0, 5.4, 300.0), yaw=-90.0, size=(9.0, 6.0, 0.3),
                        canvas=(420, 300), text_color=(236, 230, 212),
                        bg=(92, 70, 52))
    for index in range(4):
        place(df, d, "School_NoticePaper{}".format(index + 1), (1.6, 2.0, 0.08),
              (-300.0 + 0.24, 4.2 + (index % 2) * 2.4, 296.0 + (index // 2) * 3.4 + 2.0),
              yaw=-90.0, color=(244, 240, 228), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)

    _tree_line(df, d, "School_Tree", [(-660.0, 140.0), (-660.0, 250.0),
                                      (-660.0, 380.0), (-660.0, 500.0),
                                      (-280.0, 560.0), (-400.0, 560.0)],
               kind="broadleaf", scale=1.1, seed=21)
    _lamp_line(df, d, "School_Lamp", [(-620.0, 300.0), (-470.0, 300.0),
                                      (-320.0, 300.0)], height=13.0)
    for index, (x, z) in enumerate(((-620.0, 520.0), (-320.0, 520.0),
                                    (-620.0, 320.0), (-320.0, 440.0))):
        bench(df, d, "School_Bench{}".format(index + 1), (x, 0.0, z),
              yaw=0.0, length=7.0)
    bin_(df, d, "School_Bin", (-300.0, 0.0, 330.0))

    _memory_plinth(df, d, "w_school_1", (-300.0, 0.0, 268.0), 1)
    _memory_plinth(df, d, "w_school_2", (-470.0, 0.0, 292.0), 2)
    _memory_plinth(df, d, "w_school_3", (-390.0, 0.0, 444.0), 3)
    _memory_plinth(df, d, "w_school_4", (-470.0, 0.0, 505.0), 4)

    npc(df, d, "Npc_Caretaker", (-560.0, 0.0, 296.0), yaw=90.0,
        npc_id="npc_caretaker", title="The Caretaker", shirt=(84, 88, 96),
        hair=(148, 148, 148))
    npc(df, d, "Npc_Student", (-360.0, 0.0, 386.0), yaw=-120.0,
        npc_id="npc_student", title="A Student", shirt=(96, 140, 176),
        hair=(38, 34, 32), height=0.94)
    zone(df, d, "School_Zone", "school", (-470.0, 12.0, 330.0),
         (420.0, 26.0, 440.0), kind="District")
    return d


# ------------------------------------------------------------- residential --

def build_residential(df, root):
    d = district_root(df, root, "residential")
    rect_ground(df, d, "Home_Ground", 260, 680, 100, 560, (100, 126, 80),
                material="Grass", thickness=8.0)
    road(df, d, "Home_Street", (260.0, 330.0), (680.0, 330.0), width=18.0,
         sidewalk=5.0, lamps_every=70.0)
    crosswalk(df, d, "Home_CrossingA", 300.0, 330.0, 18.0, 9.0)
    crosswalk(df, d, "Home_CrossingB", 640.0, 330.0, 18.0, 9.0)

    north = [(330.0, 236.0), (430.0, 236.0), (530.0, 236.0), (630.0, 236.0)]
    south = [(380.0, 430.0), (500.0, 430.0), (620.0, 430.0)]
    for index, (x, z) in enumerate(north):
        house(df, d, "Home_N{}".format(index + 1), x, z, yaw=180.0,
              wall_color=PLASTER_WARM if index % 2 == 0 else (208, 214, 206),
              roof_color=ROOF if index % 2 == 0 else ROOF_SLATE, seed=index * 9)
    for index, (x, z) in enumerate(south):
        house(df, d, "Home_S{}".format(index + 1), x, z, yaw=0.0,
              wall_color=(212, 200, 186) if index % 2 == 0 else BRICK_PALE,
              roof_color=ROOF_SLATE if index % 2 == 0 else ROOF, seed=40 + index * 7)

    # driveways and two cars, so the street looks lived on
    for index, (x, z, yaw) in enumerate(((330.0, 288.0, 0.0), (530.0, 288.0, 0.0),
                                         (620.0, 386.0, 180.0))):
        place(df, d, "Home_Drive{}".format(index + 1), (16.0, 0.1, 26.0),
              (x, 0.12, z), yaw=yaw, color=(160, 156, 148), material="Concrete",
              can_collide=False, cast_shadow=False)
        _car(df, d, "Home_Car{}".format(index + 1), (x, z), yaw=yaw,
             colour=((176, 78, 74), (86, 118, 152), (206, 200, 188))[index])

    # community garden and playground
    flowerbed(df, d, "Home_GardenA", 300.0, 500.0, 40.0, 26.0, seed=2)
    flowerbed(df, d, "Home_GardenB", 350.0, 512.0, 34.0, 20.0, seed=6)
    for index in range(4):
        place(df, d, "Home_Plot{}".format(index + 1), (10.0, 1.0, 8.0),
              (300.0 + index * 13.0, 0.6, 460.0), color=(94, 76, 56),
              material="Ground", can_collide=False, cast_shadow=False)
    playground(df, d, "Home_Playground", 590.0, 480.0)
    hedge(df, d, "Home_HedgeA", 470.0, 386.0, 60.0, 3.0, height=4.0)
    hedge(df, d, "Home_HedgeB", 600.0, 386.0, 44.0, 3.0, height=4.0)
    _tree_line(df, d, "Home_Tree", [(276.0, 120.0), (276.0, 200.0),
                                    (660.0, 120.0), (660.0, 210.0),
                                    (300.0, 550.0), (450.0, 550.0),
                                    (560.0, 552.0), (660.0, 540.0)],
               kind="broadleaf", scale=1.0, seed=31)
    _lamp_line(df, d, "Home_Lamp", [(320.0, 310.0), (420.0, 310.0),
                                    (520.0, 310.0), (620.0, 310.0)], height=13.0)
    street_sign(df, d, "Home_Sign", (280.0, 0.0, 306.0), yaw=0.0)
    hydrant(df, d, "Home_Hydrant", (470.0, 0.0, 314.0))

    _memory_plinth(df, d, "w_home_1", (330.0, 0.0, 276.0), 1)
    _memory_plinth(df, d, "w_home_2", (590.0, 0.0, 458.0), 2)
    _memory_plinth(df, d, "w_home_3", (300.0, 0.0, 470.0), 3)
    _memory_plinth(df, d, "w_home_4", (470.0, 0.0, 360.0), 4)

    npc(df, d, "Npc_Neighbour", (430.0, 0.0, 350.0), yaw=180.0,
        npc_id="npc_neighbour", title="The Neighbour", shirt=(120, 108, 92),
        hair=(72, 58, 48))
    npc(df, d, "Npc_Postman", (560.0, 0.0, 330.0), yaw=-90.0,
        npc_id="npc_postman", title="The Postman", shirt=(70, 92, 122),
        hair=(44, 38, 34))
    zone(df, d, "Home_Zone", "residential", (470.0, 12.0, 330.0),
         (420.0, 26.0, 460.0), kind="District")
    return d


def _car(df, parent, name, pos, yaw=0.0, colour=(176, 78, 74)):
    x, z = pos
    body = place(df, parent, name + "_Body", (7.0, 2.4, 14.0), (x, 2.4, z),
                 yaw=yaw, color=colour, material="Metal", reflectance=0.1)
    place(df, parent, name + "_Cabin", (6.0, 2.0, 6.4), (x, 4.4, z + 0.4), yaw=yaw,
          color=(58, 66, 72), material="Glass", transparency=0.35,
          can_collide=False, cast_shadow=False)
    place(df, parent, name + "_Roof", (6.2, 0.4, 6.0), (x, 5.4, z + 0.4), yaw=yaw,
          color=colour, material="Metal", can_collide=False, cast_shadow=False)
    for side in (-1, 1):
        for front in (-1, 1):
            wheel = place(df, parent, "{}_{}{}".format(name, "W" if side < 0 else "E",
                                                       "F" if front < 0 else "R"),
                          (1.2, 2.0, 2.0),
                          (x + math.cos(deg(yaw)) * side * 3.2, 1.2,
                           z - math.sin(deg(yaw)) * side * 3.2 + front * 4.4),
                          yaw=yaw + 90.0, color=(28, 28, 30), material="Rubber",
                          shape="Cylinder", can_collide=False, cast_shadow=False)
            wheel.props.append(df.xml_cf("CFrame", wheel_cf(x, z, side, front, yaw)))
    lamp = place(df, parent, name + "_Lamps", (5.6, 0.4, 0.4), (x, 3.2, z - 6.9),
                 yaw=yaw, color=(250, 240, 210), material="Neon",
                 can_collide=False, cast_shadow=False,
                 attrs={"MoNightLight": True})
    df.point_light(lamp, BAKED_LIGHT, brightness=0.0, range_studs=16.0,
                   name="Headlight")
    return body


def wheel_cf(x, z, side, front, yaw):
    from rbxlx_core import cf_euler
    px = x + math.cos(deg(yaw)) * side * 3.2
    pz = z - math.sin(deg(yaw)) * side * 3.2 + front * 4.4
    return cf_euler(px, 1.2, pz, 0.0, deg(yaw + 90.0), deg(90.0))


# -------------------------------------------------------------------- city --

def build_city(df, root):
    d = district_root(df, root, "city")
    rect_ground(df, d, "City_Ground", -300, 300, 540, 980, (176, 172, 162),
                material="Slate", thickness=8.0)
    plaza_tile(df, d, "City_Pave", 0.0, 760.0, 560.0, 420.0, seed=8,
               base=(178, 172, 160), accent=(170, 164, 152))
    road(df, d, "City_Main", (0.0, 540.0), (0.0, 980.0), width=24.0,
         sidewalk=7.0, lamps_every=60.0)
    road(df, d, "City_Cross", (-300.0, 800.0), (300.0, 800.0), width=20.0,
         sidewalk=6.0, lamps_every=70.0)
    crosswalk(df, d, "City_CrossA", 0.0, 800.0, 20.0, 10.0, yaw=90.0)
    crosswalk(df, d, "City_CrossB", 30.0, 800.0, 20.0, 10.0, yaw=90.0)
    for index, x in enumerate((-9.0, -5.0, 5.0, 9.0)):
        place(df, d, "City_Rail{}".format(index + 1), (0.35, 0.2, 430.0),
              (x, 0.2, 760.0), color=(120, 116, 110), material="Metal",
              can_collide=False, cast_shadow=False)

    # the two blocks of the high street
    shopfront(df, d, "City_Bakery", -200.0, 620.0, width=52.0, depth=34.0,
              text="BAKERY", seed=3)
    shopfront(df, d, "City_Books", -110.0, 620.0, width=46.0, depth=32.0,
              text="BOOKS", seed=7, awning_color=(64, 96, 132))
    shopfront(df, d, "City_Cafe", 150.0, 620.0, width=52.0, depth=34.0,
              text="CAFE", seed=11, awning_color=(76, 116, 92))
    shopfront(df, d, "City_Flowers", 240.0, 620.0, width=44.0, depth=30.0,
              text="FLOWERS", seed=13, awning_color=(150, 92, 120))
    shopfront(df, d, "City_Cinema", -170.0, 930.0, width=90.0, depth=40.0,
              floors=2, text="CINEMA", seed=17, awning_color=(120, 62, 96))
    facade(df, d, "City_Hotel", 170.0, 930.0, 96.0, 44.0, 3, floor_h=11.0,
           wall_color=PLASTER, roof_color=ROOF_SLATE, yaw=0.0, seed=19,
           lit_ratio=0.6, sign_text="HOTEL", roof_style="flat")
    for index, (x, y, z) in enumerate(((-170.0, 13.0, 908.0), (170.0, 13.0, 908.0),
                                        (-200.0, 11.0, 602.0), (240.0, 11.0, 602.0))):
        neon = place(df, d, "City_Neon{}".format(index + 1), (5.0, 12.0, 0.4),
                     (x, y, z), color=NEON_PINK if index % 2 else NEON_CYAN,
                     material="Neon", can_collide=False, cast_shadow=False,
                     attrs={"MoNightLight": True})
        df.point_light(neon, (240, 150, 190) if index % 2 else (140, 210, 220),
                       brightness=0.0, range_studs=24.0, name="NeonLight")

    fountain(df, d, "City_Fountain", 0.0, 700.0, radius=15.0)
    gazebo(df, d, "City_Gazebo", -230.0, 760.0, radius=8.0)
    for index, (x, z, yaw) in enumerate(((-40.0, 660.0, 0.0), (40.0, 660.0, 0.0),
                                         (-40.0, 860.0, 180.0), (40.0, 860.0, 180.0),
                                         (-120.0, 760.0, 90.0), (120.0, 760.0, -90.0))):
        bench(df, d, "City_Bench{}".format(index + 1), (x, 0.0, z), yaw=yaw,
              length=7.0, style="city")
    for index, (x, z) in enumerate(((-60.0, 620.0), (60.0, 620.0),
                                    (-60.0, 900.0), (60.0, 900.0))):
        place(df, d, "City_Planter{}".format(index + 1), (8.0, 2.6, 8.0),
              (x, 1.3, z), color=STONE, material="Slate")
        bush(df, d, "City_PlanterBush{}".format(index + 1), (x, 0.0, z), size=5.0)
    traffic_light(df, d, "City_LightA", (16.0, 0.0, 812.0), yaw=0.0)
    traffic_light(df, d, "City_LightB", (-16.0, 0.0, 788.0), yaw=180.0)
    bus_stop(df, d, "City_BusStop", 26.0, 690.0, yaw=-90.0)
    for index, x in enumerate((-260.0, -120.0, 120.0, 260.0)):
        bin_(df, d, "City_Bin{}".format(index + 1), (x, 0.0, 812.0))
    _tree_line(df, d, "City_Tree", [(-280.0, 580.0), (-280.0, 700.0),
                                    (280.0, 580.0), (280.0, 700.0),
                                    (-280.0, 900.0), (280.0, 900.0)],
               kind="broadleaf", scale=0.95, seed=41)

    # a flower stall, the only shop that spills onto the pavement
    place(df, d, "City_Stall", (12.0, 1.4, 5.0), (96.0, 1.4, 812.0), yaw=0.0,
          color=WOOD, material="WoodPlanks")
    for index in range(5):
        place(df, d, "City_StallBucket{}".format(index + 1), (2.0, 2.2, 2.0),
              (90.0 + index * 3.0, 3.1, 812.0), color=(150, 134, 118),
              material="Metal", can_collide=False, cast_shadow=False)
        bush(df, d, "City_StallBloom{}".format(index + 1),
             (90.0 + index * 3.0, 3.8, 812.0), size=2.6,
             color=((228, 196, 120), (232, 150, 172), (196, 210, 240),
                    (238, 238, 228), LEAF_BLOSSOM)[index], sway=False)

    _memory_plinth(df, d, "w_city_1", (0.0, 0.0, 676.0), 1)
    _memory_plinth(df, d, "w_city_2", (150.0, 0.0, 648.0), 2)
    _memory_plinth(df, d, "w_city_3", (-170.0, 0.0, 902.0), 3)
    _memory_plinth(df, d, "w_city_4", (60.0, 0.0, 770.0), 4)
    _memory_plinth(df, d, "w_city_5", (96.0, 0.0, 830.0), 5)

    npc(df, d, "Npc_Florist", (96.0, 0.0, 820.0), yaw=180.0,
        npc_id="npc_florist", title="The Florist", shirt=(150, 96, 118),
        hair=(58, 42, 38))
    npc(df, d, "Npc_Busker", (-40.0, 0.0, 744.0), yaw=90.0,
        npc_id="npc_busker", title="The Busker", shirt=(96, 84, 128),
        hair=(36, 32, 30))
    npc(df, d, "Npc_Waiter", (150.0, 0.0, 648.0), yaw=0.0,
        npc_id="npc_waiter", title="The Waiter", shirt=(44, 44, 50),
        hair=(40, 36, 34))
    zone(df, d, "City_Photo", "city_fountain", (0.0, 3.0, 700.0),
         (40.0, 10.0, 40.0), kind="PhotoSpot")
    return d


# --------------------------------------------------------------- first date --

def build_firstdate(df, root):
    d = district_root(df, root, "firstdate")
    rect_ground(df, d, "Date_Ground", -820, -380, 700, 1100, (196, 184, 156),
                material="Sand", thickness=8.0)
    water(df, d, "Date_Sea", -1050.0, 900.0, 460.0, 480.0, y=-0.05,
          color=(36, 82, 106))
    # beach and promenade
    rect_ground(df, d, "Date_Beach", -860, -800, 700, 1100, (208, 194, 162),
                material="Sand", top=0.1)
    rect_ground(df, d, "Date_Promenade", -800, -740, 700, 1100, (186, 178, 164),
                material="Slate", top=0.16)
    railing(df, d, "Date_Rail", (-860.0, 700.0), (-860.0, 1100.0), height=4.0)

    # the restaurant, its courtyard, and the table
    facade(df, d, "Date_Restaurant", -560.0, 760.0, 96.0, 44.0, 2, floor_h=11.0,
           wall_color=PLASTER_WARM, roof_color=ROOF, yaw=180.0, seed=23,
           lit_ratio=0.75, awning=True, sign_text="RESTAURANT", roof_style="gable")
    for index, (x, z) in enumerate(((-600.0, 812.0), (-560.0, 812.0), (-520.0, 812.0))):
        place(df, d, "Date_Table{}".format(index + 1), (4.0, 0.3, 4.0),
              (x, 2.5, z), color=(238, 232, 214), material="SmoothPlastic",
              can_collide=False, cast_shadow=False)
        cylinder(df, d, "Date_TableLeg{}".format(index + 1), (2.4, 0.3, 0.3),
                 (x, 1.3, z), color=(58, 60, 64), material="Metal")
        for side in (-1, 1):
            place(df, d, "Date_Chair{}{}".format(index + 1, "A" if side < 0 else "B"),
                  (2.0, 2.4, 2.0), (x, 1.4, z + side * 3.2),
                  color=WOOD_DARK, material="Wood", can_collide=False,
                  cast_shadow=False)
    for index in range(7):
        lantern_post(df, d, "Date_String{}".format(index + 1),
                     (-640.0 + index * 26.0, 0.0, 840.0), height=9.0,
                     range_studs=13.0) if index % 2 == 0 else None
    place(df, d, "Date_StringWire", (170.0, 0.12, 0.12), (-560.0, 9.4, 840.0),
          color=(30, 30, 30), material="SmoothPlastic", can_collide=False,
          cast_shadow=False)
    for index in range(16):
        place(df, d, "Date_Bulb{}".format(index + 1), (0.6, 0.6, 0.6),
              (-640.0 + index * 10.5, 9.0 - (index % 3) * 0.25, 840.0),
              color=(255, 226, 168), material="Neon", shape="Ball",
              can_collide=False, cast_shadow=False,
              attrs={"MoNightLight": True, "MoBob": True})

    # the bench with the view, and the pier
    bench(df, d, "Date_Bench", (-806.0, 0.16, 940.0), yaw=90.0, length=10.0)
    bench(df, d, "Date_BenchB", (-806.0, 0.16, 980.0), yaw=90.0, length=10.0)
    bridge(df, d, "Date_Pier", -960.0, 960.0, length=210.0, width=18.0,
           yaw=90.0, deck_top=0.9, water_y=-0.05, style="wood")
    place(df, d, "Date_PierEnd", (26.0, 1.0, 40.0), (-1040.0, 0.9, 960.0),
          color=WOOD, material="WoodPlanks", cast_shadow=False)
    gazebo(df, d, "Date_Gazebo", -1040.0, 960.0, radius=9.0)
    for index, (x, z) in enumerate(((-820.0, 760.0), (-820.0, 860.0),
                                    (-820.0, 1040.0), (-700.0, 1080.0))):
        tree(df, d, "Date_Palm{}".format(index + 1), (x, 0.0, z), kind="palm",
             scale=1.1, seed=index + 51)
    _lamp_line(df, d, "Date_Lamp", [(-806.0, 720.0), (-806.0, 820.0),
                                    (-806.0, 1060.0)], height=12.0)
    rock(df, d, "Date_RockA", (-830.0, 0.0, 1080.0), size=5.0, seed=3)
    rock(df, d, "Date_RockB", (-856.0, 0.0, 780.0), size=4.0, seed=4)

    _memory_plinth(df, d, "w_date_1", (-560.0, 0.0, 828.0), 1)
    _memory_plinth(df, d, "w_date_2", (-790.0, 0.16, 960.0), 2)
    _memory_plinth(df, d, "w_date_3", (-1040.0, 0.9, 960.0), 3)

    npc(df, d, "Npc_RestaurantWaiter", (-520.0, 0.0, 836.0), yaw=180.0,
        npc_id="npc_waiter", title="The Waiter", shirt=(44, 44, 50),
        hair=(40, 36, 34))
    zone(df, d, "Date_Photo", "firstdate_pier", (-1040.0, 3.0, 960.0),
         (40.0, 10.0, 30.0), kind="PhotoSpot")
    zone(df, d, "Date_Zone", "firstdate", (-620.0, 12.0, 900.0),
         (400.0, 26.0, 440.0), kind="District")
    return d


# -------------------------------------------------------------- rainy park --

def build_rainypark(df, root):
    d = district_root(df, root, "rainypark")
    rect_ground(df, d, "Park_Ground", 380, 820, 720, 1140, (92, 118, 76),
                material="Grass", thickness=8.0)
    # the wet street on the north edge
    rect_ground(df, d, "Park_Street", 380, 820, 720, 776, ASPHALT,
                material="Asphalt", top=0.02)
    for index in range(7):
        puddle = place(df, d, "Park_Puddle{}".format(index + 1), (12.0, 0.06, 9.0),
                       (410.0 + index * 60.0, 0.09, 742.0 + (index % 2) * 14.0),
                       color=(126, 140, 146), material="Glass", transparency=0.45,
                       can_collide=False, cast_shadow=False, reflectance=0.7,
                       attrs={"MoSurface": "Water"})
        puddle.props.append(df.xml_float("Reflectance", 0.75))
    bus_stop(df, d, "Park_BusStop", 470.0, 800.0, yaw=0.0)
    crosswalk(df, d, "Park_Crossing", 540.0, 748.0, 56.0, 8.0, yaw=90.0)

    # the park: pond, gazebo, playground, tables
    water(df, d, "Park_Pond", 620.0, 990.0, 200.0, 130.0, y=0.3,
          color=(46, 96, 116))
    for index, (x, z, sx, sz) in enumerate(((620.0, 900.0, 220.0, 6.0),
                                            (620.0, 1080.0, 220.0, 6.0),
                                            (508.0, 990.0, 6.0, 190.0),
                                            (732.0, 990.0, 6.0, 190.0))):
        place(df, d, "Park_Bank{}".format(index + 1), (sx, 1.2, sz),
              (x, 0.3, z), color=STONE_DARK, material="Slate",
              can_collide=True, cast_shadow=False)
    bridge(df, d, "Park_Footbridge", 620.0, 990.0, length=110.0, width=10.0,
           yaw=0.0, deck_top=1.4, water_y=0.2, style="wood")
    gazebo(df, d, "Park_Gazebo", 520.0, 946.0, radius=9.0)
    playground(df, d, "Park_Playground", 740.0, 1060.0)
    for index, (x, z) in enumerate(((430.0, 880.0), (430.0, 940.0),
                                    (740.0, 860.0))):
        picnic_table(df, d, "Park_Table{}".format(index + 1), (x, 0.0, z),
                     yaw=0.0 if index % 2 == 0 else 90.0)
    for index, (x, z, yaw) in enumerate(((470.0, 1030.0, 90.0), (700.0, 1030.0, -90.0),
                                         (600.0, 1120.0, 180.0), (760.0, 960.0, 0.0))):
        bench(df, d, "Park_Bench{}".format(index + 1), (x, 0.0, z), yaw=yaw, length=7.0)
    trail(df, d, "Park_TrailWest", (430.0, 820.0), (430.0, 1120.0), width=7.0)
    trail(df, d, "Park_TrailEast", (760.0, 820.0), (760.0, 1120.0), width=7.0)
    trail(df, d, "Park_TrailCross", (430.0, 1120.0), (760.0, 1120.0), width=7.0)
    _tree_line(df, d, "Park_Willow", [(520.0, 850.0), (720.0, 920.0),
                                      (520.0, 1090.0), (700.0, 1120.0)],
               kind="willow", scale=1.2, seed=61)
    _tree_line(df, d, "Park_Pine", [(400.0, 820.0), (400.0, 960.0),
                                    (400.0, 1100.0), (800.0, 840.0),
                                    (800.0, 1080.0)], kind="pine", scale=1.0, seed=63)
    flowerbed(df, d, "Park_BedA", 470.0, 990.0, 40.0, 26.0, seed=9)
    flowerbed(df, d, "Park_BedB", 700.0, 800.0, 46.0, 20.0, seed=12)
    _lamp_line(df, d, "Park_Lamp", [(470.0, 830.0), (620.0, 830.0),
                                    (760.0, 830.0), (430.0, 1000.0)], height=11.0,
               yaw=180.0)

    _memory_plinth(df, d, "w_park_1", (470.0, 0.0, 812.0), 1)
    _memory_plinth(df, d, "w_park_2", (508.0, 0.0, 990.0), 2)
    _memory_plinth(df, d, "w_park_3", (520.0, 0.0, 932.0), 3)
    _memory_plinth(df, d, "w_park_4", (740.0, 0.0, 1042.0), 4)

    npc(df, d, "Npc_Groundskeeper", (700.0, 0.0, 950.0), yaw=-90.0,
        npc_id="npc_groundskeeper", title="The Groundskeeper",
        shirt=(80, 104, 76), hair=(96, 88, 78))
    zone(df, d, "Park_Zone", "rainypark", (600.0, 12.0, 930.0),
         (420.0, 26.0, 420.0), kind="District")
    d.props.append(df.xml_attrs({"MoWeather": "rain"}))
    return d


# ----------------------------------------------------------------- archive --

def build_archive_annex(df, root):
    d = district_root(df, root, "archive")
    rect_ground(df, d, "Archive_Ground", -380, -220, -640, -280, (150, 144, 132),
                material="Slate", thickness=8.0)
    # colonnade: two rows of piers, a stone floor, a roof, and dust
    for index in range(9):
        z = -300.0 - index * 38.0
        for side in (-1, 1):
            cylinder(df, d, "Archive_Pier{}{}".format("W" if side < 0 else "E", index + 1),
                     (18.0, 2.6, 2.6), (-300.0 + side * 34.0, 9.0, z),
                     color=(226, 220, 206), material="Marble")
    place(df, d, "Archive_Roof", (86.0, 1.4, 350.0), (-300.0, 19.0, -460.0),
          color=ROOF_SLATE, material="Slate", cast_shadow=True)
    place(df, d, "Archive_Floor", (78.0, 0.6, 348.0), (-300.0, 0.3, -460.0),
          color=(206, 198, 184), material="Marble", can_collide=True,
          cast_shadow=False)
    for index in range(8):
        z = -318.0 - index * 38.0
        niche = place(df, d, "Archive_Niche{}".format(index + 1), (1.0, 10.0, 26.0),
                      (-340.0, 6.0, z), color=(58, 54, 50), material="Plaster",
                      can_collide=False, cast_shadow=False)
        sign_plate(df, d, "Archive_NichePlaque{}".format(index + 1),
                   "YEAR {:02d}".format(index + 1), (-338.0, 6.0, z),
                   yaw=90.0, size=(0.2, 3.0, 8.0), canvas=(300, 120),
                   text_color=(226, 214, 186), bg=(58, 54, 50))
    gate(df, d, "Gate_archive", (-300.0, 0.0, -292.0), yaw=0.0,
         text="THE LONG ARCHIVE", district="archive", width=40.0, height=20.0)
    for index in range(6):
        bench(df, d, "Archive_Bench{}".format(index + 1),
              (-300.0 + (14.0 if index % 2 else -14.0), 0.0, -330.0 - index * 50.0),
              yaw=90.0 if index % 2 else -90.0, length=6.0)
    for index in range(6):
        lantern_post(df, d, "Archive_Lantern{}".format(index + 1),
                     (-268.0 if index % 2 else -332.0, 0.0, -310.0 - index * 56.0),
                     height=8.0, range_studs=14.0)
    for index in range(4):
        dust_part = place(df, d, "Archive_Dust{}".format(index + 1), (60.0, 12.0, 60.0),
                          (-300.0, 10.0, -320.0 - index * 90.0), color=(255, 250, 236),
                          material="SmoothPlastic", transparency=1.0,
                          can_collide=False, cast_shadow=False)
        from museum_core import dust as dust_fx
        dust_fx(df, dust_part, rate=4.0, size_val=0.3, life=(4.0, 8.0),
                speed=(0.05, 0.4), name="ArchiveMotes")

    _memory_plinth(df, d, "w_archive_1", (-300.0, 0.0, -306.0), 1)
    _memory_plinth(df, d, "w_archive_2", (-300.0, 0.0, -400.0), 2)
    _memory_plinth(df, d, "w_archive_3", (-300.0, 0.0, -500.0), 3)
    _memory_plinth(df, d, "w_archive_4", (-300.0, 0.0, -600.0), 4)

    npc(df, d, "Npc_Archivist", (-286.0, 0.0, -360.0), yaw=-90.0,
        npc_id="npc_archivist", title="The Archivist", shirt=(70, 66, 82),
        hair=(126, 120, 112))
    zone(df, d, "Archive_Zone", "archive", (-300.0, 12.0, -460.0),
         (170.0, 26.0, 360.0), kind="District")
    return d


# ----------------------------------------------------------------- fantasy --

def build_fantasy(df, root):
    d = district_root(df, root, "fantasy")
    rect_ground(df, d, "Fan_Ground", -300, 300, -920, -580, (64, 66, 86),
                material="Slate", thickness=8.0)
    gate(df, d, "Gate_fantasy", (0.0, 0.0, -588.0), yaw=0.0,
         text="THE OTHER WORLD", district="fantasy", width=52.0, height=26.0,
         color=(92, 96, 122), accent=(170, 200, 255))

    # a raised terrace with steps up to it
    slab(df, d, "Fan_Terrace", 0.0, -760.0, 150.0, 150.0, (86, 88, 112),
         material="Slate", top=10.0, thickness=10.0)
    for index in range(6):
        place(df, d, "Fan_Stair{}".format(index + 1), (40.0, 1.7, 6.0),
              (0.0, 1.6 + index * 1.7, -676.0 - index * 6.0),
              color=(94, 96, 120), material="Slate", cast_shadow=False)
    railing(df, d, "Fan_TerraceRailW", (-70.0, -830.0), (-70.0, -690.0), height=4.0)
    railing(df, d, "Fan_TerraceRailE", (70.0, -830.0), (70.0, -690.0), height=4.0)

    # the grove of crystal, ten of them, glowing
    for index in range(10):
        angle = index * 36.0
        rad = deg(angle)
        radius = 130.0 + (index % 3) * 26.0
        x = math.cos(rad) * radius
        z = -760.0 + math.sin(rad) * radius
        tree(df, d, "Fan_Crystal{}".format(index + 1), (x, 0.0, z), kind="crystal",
             scale=1.0 + (index % 4) * 0.15, seed=index + 71)
    # mushrooms and moss
    for index in range(18):
        x = random.Random(index).uniform(-270.0, 270.0)
        z = random.Random(index + 90).uniform(-900.0, -600.0)
        size = random.Random(index + 40).uniform(1.4, 3.4)
        place(df, d, "Fan_Mushroom{}".format(index + 1), (size, size * 0.9, size),
              (x, size * 0.45, z), color=(150, 140, 210), material="Neon",
              shape="Ball", transparency=0.15, can_collide=False,
              cast_shadow=False, attrs={"MoBob": index % 3 == 0})
    for index in range(10):
        radius = 90.0 + index * 18.0
        angle = index * 47.0
        rad = deg(angle)
        bush(df, d, "Fan_Moss{}".format(index + 1),
             (math.cos(rad) * radius, 0.0, -760.0 + math.sin(rad) * radius),
             size=4.0, color=(104, 92, 160))

    # the labyrinth of low hedges, and a wishing well at the mouth of it
    for index in range(5):
        hedge(df, d, "Fan_MazeWest{}".format(index + 1), -170.0, -900.0 + index * 26.0,
              3.0, 22.0, height=6.0)
        hedge(df, d, "Fan_MazeEast{}".format(index + 1), 170.0, -900.0 + index * 26.0,
              3.0, 22.0, height=6.0)
    well = place(df, d, "Fan_Well", (16.0, 4.0, 16.0), (-120.0, 2.0, -860.0),
                 color=STONE, material="Slate", shape="Cylinder")
    well.props.append(df.xml_cf("CFrame", __import__("rbxlx_core").cf_euler(
        -120.0, 2.0, -860.0, 0.0, 0.0, deg(90))))
    place(df, d, "Fan_WellWater", (11.0, 0.4, 11.0), (-120.0, 3.6, -860.0),
          color=(80, 130, 200), material="Glass", transparency=0.3,
          can_collide=False, cast_shadow=False, reflectance=0.6)
    for index in range(4):
        place(df, d, "Fan_WellPost{}".format(index + 1), (0.6, 8.0, 0.6),
              (-127.0 + index * 4.6, 8.0, -860.0), color=WOOD_DARK,
              material="Wood", can_collide=False, cast_shadow=False)
    place(df, d, "Fan_WellRoof", (18.0, 1.0, 18.0), (-120.0, 12.4, -860.0),
          color=ROOF, material="Slate", shape="Wedge", can_collide=False,
          cast_shadow=False)

    # floating lights over the terrace
    for index in range(14):
        angle = index * 25.7
        rad = deg(angle)
        radius = 60.0 + (index % 5) * 14.0
        place(df, d, "Fan_Orb{}".format(index + 1), (1.4, 1.4, 1.4),
              (math.cos(rad) * radius, 22.0 + (index % 4) * 5.0,
               -760.0 + math.sin(rad) * radius),
              color=(180, 210, 255), material="Neon", shape="Ball",
              transparency=0.1, can_collide=False, cast_shadow=False,
              attrs={"MoBob": True, "MoNightLight": True})
    lantern_post(df, d, "Fan_LanternW", (-70.0, 10.0, -760.0), height=8.0,
                 color=(176, 206, 255), range_studs=22.0)
    lantern_post(df, d, "Fan_LanternE", (70.0, 10.0, -760.0), height=8.0,
                 color=(176, 206, 255), range_studs=22.0)

    _memory_plinth(df, d, "w_fantasy_1", (-120.0, 0.0, -700.0), 1)
    _memory_plinth(df, d, "w_fantasy_2", (120.0, 0.0, -700.0), 2)
    _memory_plinth(df, d, "w_fantasy_3", (-120.0, 0.0, -866.0), 3)
    _memory_plinth(df, d, "w_fantasy_4", (0.0, 10.0, -760.0), 4)
    _memory_plinth(df, d, "w_fantasy_5", (120.0, 0.0, -866.0), 5)

    npc(df, d, "Npc_Keeper", (0.0, 10.0, -728.0), yaw=0.0, npc_id="npc_keeper",
        title="The Keeper", shirt=(86, 76, 140), hair=(196, 200, 232))
    zone(df, d, "Fan_Zone", "fantasy", (0.0, 12.0, -760.0),
         (560.0, 30.0, 320.0), kind="District")
    return d


# ------------------------------------------------------------------ garden --

def build_garden(df, root):
    d = district_root(df, root, "garden")
    rect_ground(df, d, "Garden_Ground", -460, 460, -1400, -1000, (78, 110, 70),
                material="Grass", thickness=8.0)
    # terraces and radial paths
    slab(df, d, "Garden_Terrace", 0.0, -1200.0, 300.0, 300.0, (120, 148, 96),
         material="Grass", top=1.0, thickness=2.0)
    for index in range(8):
        angle = index * 45.0
        rad = deg(angle)
        cx = math.cos(rad) * 170.0
        cz = -1200.0 + math.sin(rad) * 170.0
        trail(df, d, "Garden_Spoke{}".format(index + 1),
              (math.cos(rad) * 20.0, -1200.0 + math.sin(rad) * 20.0),
              (cx, cz), width=8.0, color=(196, 190, 170), stones=False)
    for index in range(4):
        place(df, d, "Garden_Ring{}".format(index + 1), (260.0, 0.3, 260.0),
              (0.0, 0.2, -1200.0), color=(206, 198, 176), material="Marble",
              transparency=1.0, can_collide=False, cast_shadow=False)

    # reflecting pool and the lectern at the middle
    water(df, d, "Garden_Pool", 0.0, -1090.0, 220.0, 90.0, y=0.6,
          color=(42, 78, 104))
    for index, (sx, sz, ox, oz) in enumerate(((224.0, 4.0, 0.0, -47.0),
                                              (224.0, 4.0, 0.0, 47.0),
                                              (4.0, 94.0, -112.0, 0.0),
                                              (4.0, 94.0, 112.0, 0.0))):
        place(df, d, "Garden_PoolKerb{}".format(index + 1), (sx, 1.2, sz),
              (ox, 0.4, -1283.0 + oz), color=STONE, material="Slate",
              can_collide=True, cast_shadow=False)

    place(df, d, "Garden_Lectern", (10.0, 4.4, 8.0), (0.0, 2.2, -1200.0),
          color=STONE, material="Marble", cast_shadow=True)
    place(df, d, "Garden_LecternTop", (12.0, 0.6, 10.0), (0.0, 4.6, -1200.0),
          color=MARBLE_TOP, material="Marble", can_collide=False, cast_shadow=False)
    letter = place(df, d, "Garden_Letter", (3.2, 0.2, 4.4), (0.0, 5.0, -1200.0),
                   color=(248, 242, 226), material="SmoothPlastic",
                   can_collide=False, cast_shadow=False,
                   attrs={"MoGardenLetter": True})
    place(df, d, "Garden_LetterGlow", (1.0, 1.0, 1.0), (0.0, 5.6, -1200.0),
          color=(255, 240, 200), material="Neon", shape="Ball", transparency=0.3,
          can_collide=False, cast_shadow=False, attrs={"MoBob": True})
    from rbxlx_core import Node
    prompt = Node("ProximityPrompt", df.next_ref())
    prompt.props.append(df.xml_str("Name", "Prompt"))
    prompt.props.append(df.xml_str("ActionText", "Read"))
    prompt.props.append(df.xml_str("ObjectText", "the anniversary letter"))
    prompt.props.append(df.xml_float("MaxActivationDistance", 12.0))
    prompt.props.append(df.xml_float("HoldDuration", 0.0))
    prompt.props.append(df.xml_bool("RequiresLineOfSight", False))
    prompt.props.append(df.xml_bool("Enabled", True))
    prompt.props.append(df.xml_attrs({"MoKind": "GardenLetter", "MoRoom": "",
                                      "MoIndex": 1}))
    letter.add(prompt)

    # twenty-eight lanterns, one per exhibit: they light as you read the museum
    for index in range(28):
        angle = index * (360.0 / 28.0)
        rad = deg(angle)
        radius = 118.0
        x = math.cos(rad) * radius
        z = -1200.0 + math.sin(rad) * radius
        lamp = lantern_post(df, d, "Garden_Lantern{:02d}".format(index + 1),
                            (x, 1.0, z), height=7.0, range_studs=12.0)
        lamp.props.append(df.xml_attrs({"MoLanternIndex": index + 1}))
    for index in range(6):
        angle = index * 60.0
        rad = deg(angle)
        place(df, d, "Garden_Arch{}".format(index + 1), (2.0, 16.0, 2.0),
              (math.cos(rad) * 60.0, 9.0, -1200.0 + math.sin(rad) * 60.0),
              color=(228, 220, 200), material="Marble", can_collide=False,
              cast_shadow=False)
    for index in range(4):
        bench(df, d, "Garden_Bench{}".format(index + 1),
              (math.cos(deg(index * 90 + 45)) * 46.0, 1.0,
               -1200.0 + math.sin(deg(index * 90 + 45)) * 46.0),
              yaw=index * 90 + 45, length=8.0)
    _tree_line(df, d, "Garden_Blossom", [
        (-380.0, -1060.0), (-300.0, -1020.0), (-200.0, -1330.0),
        (-360.0, -1320.0), (380.0, -1060.0), (300.0, -1020.0),
        (200.0, -1330.0), (360.0, -1320.0), (-60.0, -1370.0), (60.0, -1370.0)],
        kind="blossom", scale=1.3, seed=81)
    for index in range(10):
        angle = index * 36.0
        rad = deg(angle)
        bush(df, d, "Garden_Rose{}".format(index + 1),
             (math.cos(rad) * 150.0, 1.0, -1200.0 + math.sin(rad) * 150.0),
             size=5.0, color=(196, 96, 120))
    firefly = place(df, d, "Garden_Fireflies", (200.0, 20.0, 200.0),
                    (0.0, 12.0, -1200.0), color=(255, 255, 220),
                    material="Neon", transparency=1.0, can_collide=False,
                    cast_shadow=False)
    df.particles(firefly, "Fireflies", (255, 240, 180), (255, 255, 220),
                 rate=22.0, size_val=0.28, life=(4.0, 9.0), speed=(0.2, 1.2),
                 light_emission=1.0)
    _memory_plinth(df, d, "w_garden_1", (-80.0, 1.0, -1060.0), 1)
    _memory_plinth(df, d, "w_garden_2", (80.0, 1.0, -1060.0), 2)
    _memory_plinth(df, d, "w_garden_3", (0.0, 1.0, -1330.0), 3)
    zone(df, d, "Garden_Zone", "garden", (0.0, 12.0, -1200.0),
         (760.0, 30.0, 360.0), kind="District")
    return d


BUILDERS = dict(districts2.BUILDERS)


def _absent_district(df, root):
    """Districts merged from districts2 keep their builders there."""
    raise KeyError("builder lives in districts2")


BUILDERS.update({
    "plaza": build_plaza,
    "school": build_school,
    "residential": build_residential,
    "city": build_city,
    "firstdate": build_firstdate,
    "rainypark": build_rainypark,
    "archive": build_archive_annex,
    "fantasy": build_fantasy,
    "garden": build_garden,
})
