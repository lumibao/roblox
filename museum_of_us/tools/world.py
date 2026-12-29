#!/usr/bin/env python3
"""The open world around the museum: terrain, roads, trails, bridges, cameras.

`building.py` still owns the building. This file owns everything between the
districts — which is the part that makes the map feel like one place instead of
nine postcards:

    * one continuous country ground, so there is no void between anywhere
    * a road and trail network whose every segment is listed in `CONNECTORS`, and
      whose connectivity the verifier walks as a graph
    * a river, and exactly one bridge over it
    * camera markers for the district films, so arriving somewhere is scored
    * small honest story props (a left umbrella, chalk on the pavement) that hint
      at a life without inventing one
"""

import json
import math
import pathlib

from museum_core import camera_marker, deg, place
from rbxlx_core import cf_euler
from world_core import (AMBER, GRASS, GRASS_DARK, LEAF_DARK, STONE, STONE_DARK,
                        bench, bridge, bush, flowerbed, gate, lantern_post,
                        railing, rect_ground, road, sign_plate, slab, streetlamp,
                        trail, tree, water, zone)

import districts

COUNTRY = (-1560.0, 2160.0, -1520.0, 1720.0)
RIVER = (COUNTRY[0], COUNTRY[1], -985.0, -935.0)      # x0, x1, z0, z1
BRIDGE_Z = -960.0
BRIDGE_SPAN = 110.0

# Every connective piece of the map. The verifier turns this into a graph and
# insists that it is a single connected component that includes the museum.
CONNECTORS = [
    {"id": "plaza_city", "kind": "road", "a": (0.0, 300.0), "b": (0.0, 540.0),
     "width": 24.0, "links": ("plaza", "city")},
    {"id": "plaza_school", "kind": "road", "a": (-200.0, 230.0), "b": (-260.0, 230.0),
     "width": 18.0, "links": ("plaza", "school")},
    {"id": "plaza_home", "kind": "road", "a": (200.0, 230.0), "b": (260.0, 230.0),
     "width": 18.0, "links": ("plaza", "residential")},
    {"id": "city_date", "kind": "road", "a": (-300.0, 820.0), "b": (-380.0, 820.0),
     "width": 18.0, "links": ("city", "firstdate")},
    {"id": "city_park", "kind": "road", "a": (300.0, 748.0), "b": (380.0, 748.0),
     "width": 18.0, "links": ("city", "rainypark")},
    {"id": "west_north", "kind": "trail", "a": (-190.0, 66.0), "b": (-190.0, -270.0),
     "width": 8.0, "links": ("plaza", "junction_west")},
    {"id": "west_archive", "kind": "trail", "a": (-190.0, -270.0), "b": (-300.0, -270.0),
     "width": 8.0, "links": ("junction_west", "archive")},
    {"id": "north_junction", "kind": "trail", "a": (190.0, 66.0), "b": (190.0, -560.0),
     "width": 8.0, "links": ("plaza", "junction_north")},
    {"id": "north_gate", "kind": "trail", "a": (190.0, -560.0), "b": (0.0, -560.0),
     "width": 8.0, "links": ("junction_north", "fantasy")},
    {"id": "archive_north", "kind": "trail", "a": (-300.0, -600.0), "b": (-300.0, -560.0),
     "width": 7.0, "links": ("archive", "junction_arc")},
    {"id": "archive_gate", "kind": "trail", "a": (-300.0, -560.0), "b": (0.0, -560.0),
     "width": 7.0, "links": ("junction_arc", "junction_north")},
    {"id": "garden_approach", "kind": "trail", "a": (0.0, -588.0), "b": (0.0, -905.0),
     "width": 9.0, "links": ("fantasy", "junction_garden")},
    {"id": "garden_bridge", "kind": "bridge", "a": (0.0, -905.0), "b": (0.0, -1015.0),
     "width": 24.0, "links": ("junction_garden", "garden")},
    # --- the second ring -----------------------------------------------------
    {"id": "school_beginning", "kind": "road", "a": (-660.0, 470.0), "b": (-1080.0, 470.0),
     "width": 18.0, "links": ("school", "beginning")},
    {"id": "beginning_date", "kind": "trail", "a": (-900.0, 630.0), "b": (-900.0, 730.0),
     "width": 12.0, "links": ("beginning", "firstdate")},
    {"id": "school_conversations", "kind": "road", "a": (-660.0, 250.0), "b": (-1140.0, 250.0),
     "width": 16.0, "links": ("school", "conversations")},
    {"id": "atelier_link", "kind": "trail", "a": (-1250.0, 80.0), "b": (-1250.0, -120.0),
     "width": 12.0, "links": ("conversations", "atelier")},
    {"id": "sound_archive", "kind": "trail", "a": (-620.0, -470.0), "b": (-340.0, -470.0),
     "width": 12.0, "links": ("sound", "archive")},
    {"id": "home_station", "kind": "road", "a": (660.0, 260.0), "b": (840.0, 260.0),
     "width": 18.0, "links": ("residential", "distance")},
    {"id": "station_seasons", "kind": "road", "a": (1150.0, 40.0), "b": (1150.0, -80.0),
     "width": 18.0, "links": ("distance", "seasons")},
    {"id": "seasons_infinite", "kind": "trail", "a": (1050.0, -480.0), "b": (1050.0, -560.0),
     "width": 14.0, "links": ("seasons", "infinite")},
    {"id": "park_nights", "kind": "road", "a": (800.0, 820.0), "b": (920.0, 820.0),
     "width": 18.0, "links": ("rainypark", "citylights")},
    {"id": "station_nights", "kind": "road", "a": (1150.0, 440.0), "b": (1150.0, 580.0),
     "width": 18.0, "links": ("distance", "citylights")},
    {"id": "nights_observatory", "kind": "road", "a": (1480.0, 800.0), "b": (1620.0, 800.0),
     "width": 18.0, "links": ("citylights", "observatory")},
    {"id": "city_monthsary", "kind": "road", "a": (0.0, 960.0), "b": (0.0, 1220.0),
     "width": 24.0, "links": ("city", "monthsary")},
    {"id": "monthsary_theater", "kind": "road", "a": (-280.0, 1320.0), "b": (-400.0, 1320.0),
     "width": 16.0, "links": ("monthsary", "theater")},
    {"id": "monthsary_festival", "kind": "road", "a": (280.0, 1300.0), "b": (400.0, 1300.0),
     "width": 16.0, "links": ("monthsary", "festival")},
]

# Where the district films fly. Two shots each: a wide establishing frame and a
# closer one that shows what the place is actually made of.
CAMERAS = {
    "plaza": [((0.0, 34.0, 288.0), (0.0, 8.0, 96.0)),
              ((-120.0, 9.0, 214.0), (0.0, 4.0, 246.0))],
    "school": [((-470.0, 46.0, 560.0), (-470.0, 12.0, 240.0)),
               ((-300.0, 12.0, 300.0), (-520.0, 8.0, 296.0))],
    "residential": [((470.0, 40.0, 600.0), (470.0, 6.0, 300.0)),
                    ((330.0, 10.0, 300.0), (330.0, 5.0, 250.0))],
    "city": [((0.0, 52.0, 960.0), (0.0, 10.0, 700.0)),
             ((96.0, 8.0, 826.0), (0.0, 6.0, 700.0))],
    "firstdate": [((-560.0, 30.0, 900.0), (-960.0, 6.0, 960.0)),
                  ((-1000.0, 8.0, 1000.0), (-1060.0, 6.0, 960.0))],
    "rainypark": [((600.0, 44.0, 1150.0), (600.0, 8.0, 940.0)),
                  ((540.0, 9.0, 1000.0), (620.0, 4.0, 990.0))],
    "archive": [((-160.0, 30.0, -300.0), (-300.0, 8.0, -460.0)),
                ((-300.0, 10.0, -300.0), (-300.0, 6.0, -560.0))],
    "fantasy": [((0.0, 44.0, -540.0), (0.0, 14.0, -760.0)),
                ((0.0, 18.0, -690.0), (0.0, 12.0, -800.0))],
    "garden": [((0.0, 60.0, -1010.0), (0.0, 8.0, -1200.0)),
               ((0.0, 14.0, -1120.0), (0.0, 6.0, -1200.0))],
    "beginning": [((-760.0, 34.0, 470.0), (-1000.0, 8.0, 470.0)),
                  ((-980.0, 8.0, 512.0), (-800.0, 10.0, 420.0))],
    "conversations": [((-1120.0, 30.0, 250.0), (-1290.0, 10.0, 250.0)),
                      ((-1285.0, 14.0, 320.0), (-1285.0, 8.0, 240.0))],
    "atelier": [((-1000.0, 26.0, -280.0), (-1300.0, 10.0, -280.0)),
                ((-1300.0, 16.0, -200.0), (-1370.0, 12.0, -280.0))],
    "sound": [((-680.0, 26.0, -550.0), (-820.0, 6.0, -600.0)),
              ((-800.0, 12.0, -700.0), (-800.0, 8.0, -550.0))],
    "monthsary": [((0.0, 40.0, 1190.0), (0.0, 10.0, 1400.0)),
                  ((0.0, 12.0, 1330.0), (208.0, 8.0, 1380.0))],
    "theater": [((-590.0, 30.0, 1560.0), (-590.0, 18.0, 1340.0)),
                ((-430.0, 14.0, 1360.0), (-590.0, 20.0, 1340.0))],
    "festival": [((680.0, 46.0, 1640.0), (680.0, 16.0, 1300.0)),
                 ((900.0, 18.0, 1360.0), (560.0, 14.0, 1350.0))],
    "distance": [((900.0, 30.0, 470.0), (1090.0, 20.0, 260.0)),
                 ((1180.0, 22.0, 300.0), (960.0, 20.0, 260.0))],
    "citylights": [((1200.0, 60.0, 1050.0), (1200.0, 24.0, 760.0)),
                   ((980.0, 22.0, 840.0), (1200.0, 20.0, 800.0))],
    "seasons": [((1250.0, 54.0, -20.0), (1250.0, 8.0, -320.0)),
                ((1388.0, 16.0, -430.0), (1112.0, 10.0, -430.0))],
    "observatory": [((1600.0, 50.0, 1100.0), (1850.0, 90.0, 860.0)),
                    ((1740.0, 30.0, 980.0), (1850.0, 60.0, 860.0))],
    "infinite": [((880.0, 40.0, -500.0), (880.0, 14.0, -700.0)),
                 ((700.0, 16.0, -560.0), (880.0, 12.0, -760.0))],
}

# Small scenery that tells a story without a word of personal history.
STORY_PROPS = [
    ("school", "Story_Chalk", "chalk", (-470.0, 0.0, 268.0), "hopscotch, chalk, half washed away"),
    ("school", "Story_Ball", "ball", (-390.0, 0.0, 470.0), "a ball nobody came back for"),
    ("residential", "Story_Umbrella", "umbrella", (470.0, 0.0, 300.0), "left under the street lamp"),
    ("residential", "Story_Bike", "bike", (330.0, 0.0, 320.0), "a bicycle on its side"),
    ("city", "Story_Note", "note", (60.0, 0.0, 812.0), "a note left on the bench"),
    ("city", "Story_Coins", "coins", (0.0, 0.0, 716.0), "coins at the bottom of the fountain"),
    ("rainypark", "Story_Boat", "boat", (620.0, 0.3, 1030.0), "a paper boat that survived"),
    ("rainypark", "Story_Swing", "swing", (740.0, 0.3, 1044.0), "one swing still moving"),
    ("firstdate", "Story_Glasses", "glasses", (-560.0, 0.0, 816.0), "two glasses, one table"),
    ("firstdate", "Story_Shell", "shell", (-840.0, 0.2, 1010.0), "a shell from the tideline"),
    ("fantasy", "Story_Wish", "wish", (-120.0, 3.9, -860.0), "a coin on the ledge of the well"),
    ("garden", "Story_Stone", "stone", (-60.0, 1.2, -1120.0), "a name-shaped stone, blank"),
    ("beginning", "Story_Chairs", "chairs", (-986.0, 0.0, 470.0), "two chairs facing each other"),
    ("monthsary", "Story_Ribbon", "ribbon", (208.0, 2.0, 1450.0), "a ribbon tied to a pavilion post"),
    ("distance", "Story_Suitcase", "suitcase", (1090.0, 3.0, 250.0), "a suitcase nobody claimed"),
    ("festival", "Story_Lantern", "lantern", (680.0, 0.0, 1440.0), "a lantern still lit at noon"),
    ("observatory", "Story_Chart", "chart", (1740.0, 0.0, 940.0), "a star chart with one star circled"),
    ("seasons", "Story_Coat", "coat", (1112.0, 0.0, -146.0), "a coat left on an autumn bench"),
]


def _country(df, world):
    folder = df.folder(world, "Country")
    rect_ground(df, folder, "Country_Ground", COUNTRY[0], COUNTRY[1],
                COUNTRY[2], COUNTRY[3], GRASS, material="Grass", top=-0.4,
                thickness=12.0, attrs={"MoSurface": "Country"})
    # a lighter meadow patch each side of the river, so the middle of the map reads
    rect_ground(df, folder, "Country_MeadowN", -1100.0, 1100.0, -1500.0, -1000.0,
                GRASS_DARK, material="Grass", top=-0.36, thickness=0.3)
    rect_ground(df, folder, "Country_MeadowS", -1100.0, 1100.0, -900.0, 1280.0,
                (100, 128, 78), material="Grass", top=-0.36, thickness=0.3)

    # horizon: low hills and treelines, so the world does not end in a straight edge
    for index in range(30):
        angle = index * (360.0 / 30.0) + 6.0
        rad = deg(angle)
        radius = 1520.0 + (index % 3) * 90.0
        x = math.cos(rad) * radius
        z = 760.0 + math.sin(rad) * radius
        height = 80.0 + (index % 5) * 30.0
        place(df, folder, "Horizon_Hill{:02d}".format(index + 1),
              (340.0, height, 150.0), (x, height / 2.0 - 8.0, z),
              yaw=-angle + 18.0, color=(64, 86, 60), material="Grass",
              can_collide=False, cast_shadow=False, shape="Wedge")
    for index in range(36):
        angle = index * 10.0 + 5.0
        rad = deg(angle)
        radius = 1020.0
        x = math.cos(rad) * radius
        z = 900.0 + math.sin(rad) * radius
        tree(df, folder, "Horizon_Tree{:02d}".format(index + 1), (x, -0.4, z),
             kind="pine" if index % 2 else "broadleaf", scale=1.6,
             seed=index + 3, sway=False)
    return folder


def _river(df, world):
    folder = df.folder(world, "River")
    x0, x1, z0, z1 = RIVER
    cx, cz = (x0 + x1) / 2.0, (z0 + z1) / 2.0
    water(df, folder, "River_Water", cx, cz, x1 - x0, z1 - z0, y=-0.25,
          color=(34, 78, 104))
    for side, z in (("N", z0 - 2.0), ("S", z1 + 2.0)):
        place(df, folder, "River_Bank" + side, (x1 - x0, 0.8, 4.0),
              (cx, 0.1, z), color=STONE_DARK, material="Slate",
              can_collide=True, cast_shadow=False)
    # railings, with a gap exactly at the bridge
    for side, z in (("N", z0 - 4.0), ("S", z1 + 4.0)):
        for part in (-1, 0, 1):
            span_centre = part * 760.0
            length = 700.0
            if part == 0:
                # two short runs either side of the bridge
                for sign in (-1, 1):
                    railing(df, folder, "River_Rail{}C{}".format(side, "W" if sign < 0 else "E"),
                            (sign * (BRIDGE_SPAN / 2.0 + 6.0), z),
                            (sign * 360.0, z), height=4.0)
                continue
            railing(df, folder, "River_Rail{}{}".format(side, "W" if part < 0 else "E"),
                    (span_centre - length / 2.0, z), (span_centre + length / 2.0, z),
                    height=4.0)
    for index in range(8):
        x = -700.0 + index * 200.0
        lantern_post(df, folder, "River_Lantern{}".format(index + 1),
                     (x, 0.0, z1 + 10.0 if index % 2 else z0 - 10.0),
                     height=8.0, range_studs=16.0)
    return folder


def _connectors(df, world):
    folder = df.folder(world, "Links")
    built = []
    for spec in CONNECTORS:
        name = "Link_" + spec["id"]
        ax, az = spec["a"]
        bx, bz = spec["b"]
        if spec["kind"] == "road":
            # pavement under the road so it never sits on bare grass
            pad = spec["width"] / 2.0 + 10.0
            rect_ground(df, folder, name + "_Pad",
                        min(ax, bx) - pad, max(ax, bx) + pad,
                        min(az, bz) - pad, max(az, bz) + pad,
                        (158, 154, 146), material="Concrete", top=-0.06,
                        thickness=0.5)
            road(df, folder, name, (ax, az), (bx, bz), width=spec["width"],
                 sidewalk=6.0, lamps_every=54.0)
        elif spec["kind"] == "trail":
            pad = spec["width"] / 2.0 + 6.0
            rect_ground(df, folder, name + "_Pad",
                        min(ax, bx) - pad, max(ax, bx) + pad,
                        min(az, bz) - pad, max(az, bz) + pad,
                        (108, 128, 86), material="Grass", top=-0.2,
                        thickness=0.4)
            trail(df, folder, name, (ax, az), (bx, bz), width=spec["width"],
                  lamp_every=120.0)
        else:
            bridge(df, folder, name, (ax + bx) / 2.0, (az + bz) / 2.0,
                   length=BRIDGE_SPAN, width=spec["width"], yaw=90.0,
                   deck_top=0.6, water_y=-0.25, style="stone")
        zone(df, folder, name + "_Zone", "link_" + spec["id"],
             ((ax + bx) / 2.0, 6.0, (az + bz) / 2.0),
             (abs(bx - ax) + 20.0, 14.0, abs(bz - az) + 20.0), kind="Link")
        built.append(spec)
    return folder, built


def _cameras(df, world):
    folder = df.folder(world, "Cameras")
    for district_id, shots in CAMERAS.items():
        for index, (cam_pos, look_pos) in enumerate(shots):
            suffix = chr(ord("A") + index)
            camera_marker(df, folder, "CAM_{}_{}".format(district_id, suffix), cam_pos)
            camera_marker(df, folder, "LOOK_{}_{}".format(district_id, suffix), look_pos)
    return folder


def _story_props(df, world):
    folder = df.folder(world, "StoryProps")
    for district_id, name, kind, pos, caption in STORY_PROPS:
        x, y, z = pos
        if kind == "umbrella":
            place(df, folder, name + "_Canopy", (4.0, 0.5, 4.0), (x, y + 0.6, z),
                  color=(58, 74, 96), material="Fabric", shape="Ball",
                  can_collide=False, cast_shadow=True)
            place(df, folder, name + "_Shaft", (0.25, 3.0, 0.25), (x, y + 0.4, z),
                  color=(40, 40, 42), material="Metal", can_collide=False,
                  cast_shadow=False)
        elif kind == "bike":
            for wheel_side in (-1, 1):
                wheel = place(df, folder, "{}_{}".format(name, "W" if wheel_side < 0 else "E"),
                              (0.3, 2.6, 2.6), (x + wheel_side * 1.6, y + 0.2, z),
                              color=(34, 34, 36), material="Rubber",
                              shape="Cylinder", can_collide=False, cast_shadow=False)
                wheel.props.append(df.xml_cf("CFrame", cf_euler(
                    x + wheel_side * 1.6, y + 0.2, z, 0.0, 0.0, deg(90))))
            place(df, folder, name + "_Frame", (3.6, 0.2, 0.2), (x, y + 1.2, z),
                  color=(150, 70, 60), material="Metal", can_collide=False,
                  cast_shadow=False)
        elif kind == "ball":
            place(df, folder, name, (1.6, 1.6, 1.6), (x, y + 0.8, z),
                  color=(226, 214, 190), material="SmoothPlastic", shape="Ball",
                  can_collide=False, cast_shadow=True)
        elif kind == "chalk":
            for index in range(4):
                place(df, folder, "{}_{}".format(name, index + 1), (3.0, 0.05, 0.5),
                      (x - 4.0 + index * 2.6, y + 0.06, z + (index % 2) * 3.0),
                      color=(238, 234, 224), material="SmoothPlastic",
                      can_collide=False, cast_shadow=False)
        elif kind == "note":
            place(df, folder, name, (1.2, 0.06, 1.6), (x, y + 1.85, z),
                  color=(246, 240, 226), material="SmoothPlastic",
                  can_collide=False, cast_shadow=False)
        elif kind == "coins":
            for index in range(6):
                place(df, folder, "{}_{}".format(name, index + 1), (0.5, 0.06, 0.5),
                      (x - 4.0 + index * 1.6, y + 1.24, z + (index % 2) * 2.0),
                      color=(214, 178, 82), material="Metal",
                      can_collide=False, cast_shadow=False)
        elif kind == "boat":
            place(df, folder, name, (1.8, 0.6, 2.6), (x, y + 0.2, z),
                  color=(240, 236, 224), material="SmoothPlastic", yaw=24.0,
                  can_collide=False, cast_shadow=False)
        elif kind == "swing":
            for index in range(2):
                place(df, folder, "{}_{}".format(name, index + 1), (0.14, 4.0, 0.14),
                      (x - 1.0 + index * 2.0, y + 3.4, z), color=(170, 168, 160),
                      material="Metal", can_collide=False, cast_shadow=False)
        elif kind == "glasses":
            for index in range(2):
                place(df, folder, "{}_{}".format(name, index + 1), (1.0, 1.6, 1.0),
                      (x - 2.0 + index * 4.0, y + 3.2, z),
                      color=(228, 234, 236), material="Glass", transparency=0.4,
                      shape="Cylinder", can_collide=False, cast_shadow=False)
        elif kind == "shell":
            place(df, folder, name, (1.4, 0.5, 1.2), (x, y + 0.2, z),
                  color=(240, 226, 214), material="SmoothPlastic", yaw=38.0,
                  can_collide=False, cast_shadow=False, shape="Ball")
        elif kind == "wish":
            place(df, folder, name, (0.6, 0.06, 0.6), (x, y, z),
                  color=(222, 184, 86), material="Metal", can_collide=False,
                  cast_shadow=False)
        elif kind == "stone":
            place(df, folder, name, (2.4, 0.4, 1.6), (x, y, z), yaw=12.0,
                  color=(206, 200, 186), material="Slate", can_collide=False,
                  cast_shadow=False)
        sign_plate(df, folder, name + "_Card", caption,
                   (x, y + 3.6, z), yaw=0.0, size=(6.4, 1.2, 0.12),
                   canvas=(420, 90), text_color=(236, 228, 206), bg=(30, 30, 33))
    return folder


# One arch per district, standing where its road or trail crosses the boundary.
# The verifier requires a `Gate_<id>_Lintel` and a `Gate_<id>_Zone` for every
# district in World.lua, so a district without a doorway fails the build.
GATES = [
    ("plaza", (0.0, 0.0, 74.0), 0.0, "MUSEUM GROUNDS", 44.0),
    ("school", (-262.0, 0.0, 230.0), 90.0, "THE SCHOOL DISTRICT", 34.0),
    ("residential", (262.0, 0.0, 230.0), 270.0, "THE NEIGHBOURHOOD", 34.0),
    ("city", (0.0, 0.0, 548.0), 180.0, "THE CITY", 44.0),
    ("firstdate", (-382.0, 0.0, 820.0), 90.0, "WHERE IT STARTED", 32.0),
    ("rainypark", (382.0, 0.0, 748.0), 270.0, "THE RAINY PARK", 32.0),
    ("archive", (-300.0, 0.0, -278.0), 0.0, "THE LONG ARCHIVE", 32.0),
    ("fantasy", (0.0, 0.0, -572.0), 0.0, "THE OTHER WORLD", 36.0),
    ("garden", (0.0, 0.0, -1004.0), 0.0, "THE FINAL GARDEN", 48.0),
    ("beginning", (-762.0, 0.0, 470.0), 270.0, "THE BEGINNING OF US", 34.0),
    ("conversations", (-1122.0, 0.0, 250.0), 270.0, "THE CONVERSATIONS", 34.0),
    ("atelier", (-1250.0, 0.0, -108.0), 0.0, "THE ANIMATION ATELIER", 32.0),
    ("sound", (-604.0, 0.0, -470.0), 270.0, "THE SOUND GARDEN", 32.0),
    ("monthsary", (0.0, 0.0, 1210.0), 0.0, "THE MONTHSARY BOULEVARD", 42.0),
    ("theater", (-378.0, 0.0, 1320.0), 270.0, "THE MEMORY THEATER", 32.0),
    ("festival", (378.0, 0.0, 1300.0), 90.0, "THE FESTIVAL OF MEMORIES", 34.0),
    ("distance", (824.0, 0.0, 260.0), 90.0, "THE DISTANCE BETWEEN US", 34.0),
    ("citylights", (906.0, 0.0, 820.0), 90.0, "THE CITY OF LIGHTS", 34.0),
    ("seasons", (1150.0, 0.0, -64.0), 0.0, "THE VALLEY OF SEASONS", 34.0),
    ("observatory", (1606.0, 0.0, 800.0), 90.0, "THE OBSERVATORY", 34.0),
    ("infinite", (1050.0, 0.0, -514.0), 180.0, "THE INFINITE ARCHIVE", 34.0),
]


def _gates(df, world):
    folder = df.folder(world, "Gates")
    for district_id, pos, yaw, text, width in GATES:
        gate(df, folder, "Gate_" + district_id, pos, yaw=yaw, text=text,
             district=district_id, width=width, height=24.0,
             color=(228, 220, 202) if district_id in ("garden", "monthsary") else (152, 148, 140),
             accent=(255, 236, 198))
    return folder


POLISH = {
    # district: (tree kind, tree count per side, lamp count per side, bench rows)
    "school": ("broadleaf", 5, 2, 1),
    "residential": ("broadleaf", 5, 2, 1),
    "city": ("broadleaf", 4, 3, 2),
    "firstdate": ("palm", 4, 2, 1),
    "rainypark": ("willow", 5, 2, 2),
    "archive": ("pine", 4, 2, 1),
    "fantasy": ("crystal", 4, 2, 1),
    "garden": ("blossom", 5, 2, 2),
    "plaza": ("blossom", 3, 1, 1),
    "beginning": ("broadleaf", 4, 2, 1),
    "conversations": ("broadleaf", 4, 2, 1),
    "atelier": ("pine", 3, 1, 1),
    "sound": ("willow", 4, 2, 1),
    "monthsary": ("blossom", 4, 2, 2),
    "theater": ("broadleaf", 3, 2, 1),
    "festival": ("blossom", 4, 2, 2),
    "distance": ("pine", 3, 2, 1),
    "citylights": ("broadleaf", 3, 3, 1),
    "seasons": ("blossom", 4, 2, 2),
    "observatory": ("pine", 4, 2, 1),
    "infinite": ("pine", 3, 1, 1),
}


def _polish(df, world, district_id, bounds):
    """Fill the edges of a district so no area is bare grass.

    Deliberately a *perimeter* pass: the middle of a district already has its
    landmark, and empty ground between landmarks is how a world breathes. What
    looked unfinished in the first build was the edges, so that is what this adds.
    """
    kind, trees_per_side, lamps_per_side, bench_rows = POLISH.get(district_id, ("broadleaf", 3, 1, 1))
    folder = df.folder(world, "Polish_" + district_id)
    min_x, max_x, min_z, max_z = bounds
    rng = math.sin(max_x + min_z) * 0.5 + 0.5
    inset = 14.0
    seed = int(abs(min_x) + abs(max_z)) + 7

    def edge_points(along_x, fixed, low, high, count):
        points = []
        for index in range(count):
            t = (index + 0.5) / count
            value = low + (high - low) * t
            jitter = math.sin((index + 1) * 2.399 + rng) * 6.0
            if along_x:
                points.append((value, fixed + jitter))
            else:
                points.append((fixed + jitter, value))
        return points

    spots = []
    spots += edge_points(True, min_z + inset, min_x + 24, max_x - 24, trees_per_side)
    spots += edge_points(True, max_z - inset, min_x + 24, max_x - 24, trees_per_side)
    spots += edge_points(False, min_x + inset, min_z + 24, max_z - 24, max(2, trees_per_side - 1))
    spots += edge_points(False, max_x - inset, min_z + 24, max_z - 24, max(2, trees_per_side - 1))
    for index, (x, z) in enumerate(spots):
        tree(df, folder, "Edge_Tree{:02d}".format(index + 1), (x, 0.0, z), kind=kind,
             scale=0.9 + (index % 3) * 0.1, seed=seed + index)

    for index, (x, z) in enumerate(
            edge_points(True, min_z + inset * 0.5, min_x + 40, max_x - 40, lamps_per_side)
            + edge_points(True, max_z - inset * 0.5, min_x + 40, max_x - 40, lamps_per_side)):
        streetlamp(df, folder, "Edge_Lamp{:02d}".format(index + 1), (x, 0.0, z),
                   yaw=0.0 if index % 2 == 0 else 180.0, height=12.0, style="park")

    for index, (x, z) in enumerate(
            edge_points(True, min_z + inset * 0.8, min_x + 60, max_x - 60, bench_rows)):
        bench(df, folder, "Edge_Bench{:02d}".format(index + 1), (x, 0.0, z), yaw=0.0, length=7.0)
        bench(df, folder, "Edge_BenchB{:02d}".format(index + 1), (x, 0.0, z + 4.0), yaw=180.0, length=7.0)
    return folder


def build_world(df, ws):
    """Builds every outdoor thing and returns a manifest of what is where."""
    world = df.folder(ws, "World", attrs={"MoWorld": True})
    country = _country(df, world)
    river = _river(df, world)
    links, connectors = _connectors(df, world)
    cams = _cameras(df, world)
    props = _story_props(df, world)
    gates = _gates(df, world)

    built = {}
    for district_id in districts.DISTRICT_IDS:
        built[district_id] = districts.BUILDERS[district_id](df, world)
        _polish(df, world, district_id, districts.DISTRICT_BOUNDS[district_id])

    manifest = {
        "country": {"bounds": list(COUNTRY), "river": list(RIVER)},
        "districts": [
            {"id": row[0], "label": row[1], "bounds": list(row[2]),
             "memories": districts.MEMORY_KEYS[row[0]]}
            for row in districts.DISTRICTS
        ],
        "connectors": [{"id": s["id"], "kind": s["kind"],
                        "a": list(s["a"]), "b": list(s["b"]),
                        "links": [l for l in s["links"] if l]} for s in connectors],
        "cameras": {district_id: ["CAM_{}_A".format(district_id),
                                  "CAM_{}_B".format(district_id)]
                    for district_id in CAMERAS},
        "story_props": [{"district": row[0], "name": row[1], "caption": row[4]}
                        for row in STORY_PROPS],
        "npcs": districts.NPC_IDS,
        "memory_count": sum(len(keys) for keys in districts.MEMORY_KEYS.values()),
    }
    return world, manifest


def write_manifest(manifest, path):
    path = pathlib.Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return path
