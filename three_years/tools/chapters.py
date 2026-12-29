#!/usr/bin/env python3
"""
chapters.py
THREE YEARS, A THOUSAND MEMORIES — the world.

Nine regions are generated:
    Hub ......... The Memory Threshold (gates to every chapter, journal table)
    ch1 ......... Before We Became Us (school, November 2023)
    ch2 ......... The Beginning of Us (street at dusk, January 2024)
    ch3 ......... February 25, 2024 (terrace, candles, calendar)
    ch4 ......... Our First Memories Together (National Museum)
    ch5 ......... The Little Things I Never Forgot (rain, porch, mug)
    ch6 ......... The Difficult Chapters (night bus stop)
    ch7 ......... Three Years of Choosing You (memory gallery, 36 monthsaries)
    ch8 ......... February 25, 2027: Still You (night garden, letter podium)

Names that Scripts depend on (do not rename without updating StoryData):
    Markers:        Arrive_*, CAM_*, LOOK_*
    Prompts:        Gate_*, Memory_*, Journal_Table, Letter_Podium, Return_*
    Characters:     Rig_*
    Photo frames:   MonthFrame_01..36, plus parts with a TYMediaId attribute
"""

import math

from rbxlx_core import cf_identity
from world_common import (
    Region, deg, ground, boundary, wall, window_pane, column, steps, bench,
    lamp_post, string_lights, blossom_tree, pine_tree, hedge, flower_bed, arch,
    ring_of_petals, star_dome, ty_photo_frame, ty_surface_text, ty_prompt,
    build_character, _offset_cf,
)

# chapter region centres along +X
CHAPTER_X = {1: 700, 2: 1400, 3: 2100, 4: 2800, 5: 3500, 6: 4200, 7: 4900, 8: 5600}

HUB_PALETTE = {
    "stone": (206, 200, 190),
    "ink": (26, 28, 40),
    "gold": (226, 188, 128),
    "rose": (226, 150, 162),
}


# ===========================================================================
# HUB — THE MEMORY THRESHOLD
# ===========================================================================
def build_hub(df, parent):
    region = Region(df, parent, "Hub", 0, 0)

    # plaza -----------------------------------------------------------------
    region.part("Hub_Plaza", (150, 2, 150), (0, 0, 0), (196, 192, 184), "Marble", shape="Cylinder")
    region.part("Hub_Inlay", (104, 0.3, 104), (0, 1.06, 0), (168, 160, 152), "Marble", shape="Cylinder")
    region.part("Hub_Inlay2", (58, 0.3, 58), (0, 1.14, 0), (206, 176, 140), "Marble", shape="Cylinder")

    # title arch ------------------------------------------------------------
    arch(region, "Hub_TitleArch", (0, 1.2, -46), width=42, height=22, depth=3.2,
         color=(52, 48, 64), material="Marble", trim=(226, 188, 128),
         sign_text="THREE YEARS,\nA THOUSAND MEMORIES", sign_face=2)

    sign = region.part("Hub_Subtitle", (34, 4.2, 0.5), (0, 15.5, -44.6), (26, 28, 40), "SmoothPlastic")
    ty_surface_text(df, sign, "In Every Lifetime, I Would Still Find You.", face=2,
                    text_color=(246, 222, 178), bg_color=(26, 28, 40),
                    canvas=(1360, 170), name="Hub_SubtitleGui")

    # eight gates -----------------------------------------------------------
    gates = [
        (1, "Before We Became Us", "NOVEMBER 2023"),
        (2, "The Beginning of Us", "JANUARY 2024"),
        (3, "February 25, 2024", "THE DAY OUR CALENDAR STARTED"),
        (4, "Our First Memories Together", "THE NATIONAL MUSEUM"),
        (5, "The Little Things I Never Forgot", "THE ORDINARY DAYS"),
        (6, "The Difficult Chapters", "THE HARD MONTHS"),
        (7, "Three Years of Choosing You", "2024 — 2027"),
        (8, "February 25, 2027: Still You", "THREE YEARS, A THOUSAND MEMORIES"),
    ]
    radius = 58.0
    for index, (number, title, subtitle) in enumerate(gates):
        theta = math.radians(112.5 + index * 45)
        gx = math.cos(theta) * radius
        gz = -math.sin(theta) * radius
        yaw = 90 - math.degrees(theta)
        accent = (226, 188, 128) if number % 2 == 0 else (222, 156, 168)
        gates_parts = arch(
            region, f"Hub_Gate{number}", (gx, 1.2, gz), width=20, height=15, depth=2.0,
            color=(44, 42, 56), material="Marble", yaw=yaw, trim=accent,
            sign_text=title.upper(),
        )
        gate_sign = gates_parts[-1]
        caption = region.part(f"Hub_Gate{number}_Caption", (18, 2.4, 0.4),
                              (gx, 1.2 + 11.4, gz), (26, 28, 40), "SmoothPlastic", yaw=yaw)
        ty_surface_text(df, caption, subtitle, face=5, text_color=accent,
                        bg_color=(26, 28, 40), canvas=(720, 96), name=f"Hub_Gate{number}_CaptionGui")

        trigger = region.part(f"Gate_{_gate_id(number)}", (14, 14, 4),
                              (gx, 8, gz), (255, 255, 255), "SmoothPlastic",
                              yaw=yaw, transparency=1, collidable=False)
        ty_prompt(df, trigger, "ChapterGate", number, number,
                  "Enter Chapter " + str(number), title, max_dist=16.0)

        region.part(f"Hub_Gate{number}_Step", (24, 1.0, 14), (gx * 0.94, 1.1, gz * 0.94),
                    (180, 174, 166), "Marble", yaw=yaw)
        # a lantern beside each gate
        lamp_post(region, f"Hub_Gate{number}_Lamp",
                  (gx + math.cos(theta + 0.16) * 13, 1.2, gz - math.sin(theta + 0.16) * 13),
                  height=9.0, warm=accent)

    # journal table ---------------------------------------------------------
    table_top = region.part("Hub_Table", (12, 0.6, 8), (0, 4.2, 26), (108, 78, 54), "Wood")
    for dx in (-5.2, 5.2):
        for dz in (-3.2, 3.2):
            region.part(f"Hub_TableLeg{dx}_{dz}", (0.7, 4.0, 0.7), (dx, 2.2, 26 + dz),
                        (74, 62, 52), "Wood")
    book = region.part("Hub_Journal", (4.4, 0.5, 3.2), (0, 4.66, 26), (196, 62, 78), "Fabric")
    pages = region.part("Hub_JournalPages", (4.0, 0.3, 2.9), (0, 4.95, 26), (248, 242, 231), "SmoothPlastic")
    ty_prompt(df, book, "Journal", "journal", 0, "Open", "Our Memory Journal", max_dist=10.0)
    region.light(book, (255, 214, 158), 1.4, 16.0)

    # spawn -----------------------------------------------------------------
    spawn_plinth = region.part("Hub_SpawnPlinth", (18, 1.4, 18), (0, 1.9, 40), (150, 146, 140), "Marble")
    ty_surface_text(df, spawn_plinth, "MEMORY THRESHOLD", face=1, text_color=(246, 222, 178),
                    bg_color=(150, 146, 140), canvas=(720, 120), name="Hub_SpawnGui")

    # greenery + seating ----------------------------------------------------
    for index in range(8):
        theta = math.radians(index * 45 + 22.5)
        blossom_tree(region, f"Hub_Tree{index}",
                     (math.cos(theta) * 74, 1.0, -math.sin(theta) * 74),
                     height=15.0 + (index % 3) * 1.6,
                     leaf=(228, 172, 196) if index % 2 == 0 else (200, 176, 226))
    for index in range(4):
        theta = math.radians(index * 90 + 45)
        bench(region, f"Hub_Bench{index}",
              (math.cos(theta) * 30, 1.2, -math.sin(theta) * 30),
              yaw=90 - math.degrees(theta))

    flower_bed(region, "Hub_Flowers", (0, 1.2, -24), radius=7.0)
    ring_of_petals(region, "Hub_Petals", (0, 1.2, 0), radius=32.0, count=28)

    for index in range(6):
        theta = math.radians(index * 60 + 30)
        string_lights(region, f"Hub_String{index}",
                      (math.cos(theta) * 20, 13.0, -math.sin(theta) * 20),
                      (math.cos(theta) * 46, 11.0, -math.sin(theta) * 46), count=9, sag=1.8)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Hub", (0, 0.2, 34), yaw=180)
    region.marker("CAM_Hub_A", (0, 30, 96), yaw=0)
    region.marker("LOOK_Hub_A", (0, 10, -20))
    region.marker("CAM_Hub_B", (26, 12, 62), yaw=0)
    region.marker("LOOK_Hub_B", (0, 6, 0))

    boundary(region, (170, 170), height=60.0)
    return region


def _gate_id(number):
    return {1: "School", 2: "Street", 3: "Feb25", 4: "Museum",
            5: "Rain", 6: "Night", 7: "Gallery", 8: "Garden"}[number]


# ===========================================================================
# CHAPTER 1 — BEFORE WE BECAME US (school, November 2023)
# ===========================================================================
def build_ch1(df, parent):
    region = Region(df, parent, "Chapter1_School", CHAPTER_X[1], 0)
    ground(region, (320, 320), (150, 148, 138), "Pavement")
    region.part("Ch1_Courtyard", (240, 0.4, 220), (0, 0.2, 10), (172, 168, 158), "Concrete")

    # main building (back) --------------------------------------------------
    wall(region, "Ch1_MainWall", (220, 42, 3), (0, 21, -108), (214, 206, 190), "Plaster",
         holes=[(-92, 16, 10, 16), (-56, 16, 10, 16), (40, 16, 10, 16), (76, 16, 10, 16),
                (-10, 22, 0, 20)])
    for index, x in enumerate((-92, -56, 40, 76)):
        window_pane(region, f"Ch1_MainGlass{index}", (15.4, 15.4, 0.4), (x, 18, -106.4))
        region.part(f"Ch1_MainSill{index}", (17, 0.6, 1.2), (x, 10, -105.6), (188, 180, 166), "Concrete")
    region.part("Ch1_MainRoof", (232, 2.4, 22), (0, 43.2, -100), (120, 96, 88), "Slate")
    region.part("Ch1_MainLintel", (240, 2.0, 4), (0, 8.6, -106), (198, 190, 174), "Concrete")
    for index, x in enumerate((-104, -88, 88, 104)):
        column(region, f"Ch1_MainPillar{index}", (x, 20, -104), height=40.0, radius=1.5,
               color=(206, 198, 182), material="Plaster", base=False)

    # side buildings --------------------------------------------------------
    wall(region, "Ch1_WestWall", (3, 30, 120), (-118, 15, 0), (206, 196, 180), "Plaster",
         holes=[(-40, 14, 12, 12), (10, 14, 12, 12), (30, 14, 12, 12)])
    for index, z in enumerate((-40, 10, 30)):
        window_pane(region, f"Ch1_WestGlass{index}", (0.4, 11.4, 13.4), (-116.2, 18, z), yaw=90)
    region.part("Ch1_WestRoof", (18, 2.0, 126), (-126, 31, 0), (120, 96, 88), "Slate")

    wall(region, "Ch1_EastWall", (3, 26, 120), (118, 13, 0), (206, 196, 180), "Plaster",
         holes=[(-40, 14, 12, 12), (10, 14, 12, 12), (30, 14, 12, 12)])
    for index, z in enumerate((-40, 10, 30)):
        window_pane(region, f"Ch1_EastGlass{index}", (0.4, 11.4, 13.4), (116.2, 16, z), yaw=90)
    region.part("Ch1_EastRoof", (18, 2.0, 126), (126, 27, 0), (120, 96, 88), "Slate")

    # covered walkway along the east side
    for index in range(7):
        z = -70 + index * 24
        column(region, f"Ch1_WalkCol{index}", (58, 13, z), height=26.0, radius=1.0,
               color=(212, 204, 188), material="Plaster")
    region.part("Ch1_WalkRoof", (24, 1.6, 156), (58, 27.2, 0), (188, 172, 150), "Slate")

    # stage (parade) --------------------------------------------------------
    region.part("Ch1_Stage", (64, 3.0, 34), (0, 1.5, 26), (128, 104, 92), "WoodPlanks")
    steps(region, "Ch1_StageStep", 26, (0, 0.2, 46), count=3, rise=0.7, run=2.0,
          color=(128, 104, 92), material="WoodPlanks")
    region.part("Ch1_StageBackdrop", (52, 22, 1.2), (0, 14, 10), (36, 44, 78), "Fabric")
    backdrop_sign = region.part("Ch1_StageSign", (40, 7, 0.6), (0, 18, 10.8), (26, 28, 40), "SmoothPlastic")
    ty_surface_text(df, backdrop_sign, "COSTUME PARADE\nGRADE 10", face=2,
                    text_color=(246, 222, 178), bg_color=(26, 28, 40),
                    canvas=(1600, 280), name="Ch1_StageSignGui")
    for side in (-1, 1):
        region.part(f"Ch1_StageWing{side}", (10, 20, 0.8), (side * 31, 13, 11), (200, 190, 176), "Fabric")

    # parade props: costume rack + chairs + bunting
    for index in range(5):
        region.part(f"Ch1_Costume{index}", (3.0, 6.0, 1.0),
                    (-40 + index * 4.0, 8.6, 42), (200, 96 + index * 12, 120 + index * 8), "Fabric")
    region.part("Ch1_CostumeRack", (22, 0.5, 0.5), (-32, 11.8, 42), (86, 76, 68), "Metal")
    for side in (-1, 1):
        region.part(f"Ch1_RackLeg{side}", (0.5, 11.0, 0.5), (-32 + side * 10, 6.0, 42), (86, 76, 68), "Metal")

    for index in range(12):
        theta = math.pi * (index / 11.0)
        bx = math.cos(theta) * 46
        by = 30.0 - math.sin(theta) * 5.0
        region.part(f"Ch1_Bunting{index}", (1.6, 1.6, 0.2), (bx, by, 8), 
                    [(226, 96, 110), (246, 214, 140), (110, 150, 210)][index % 3], "Fabric",
                    roll=45.0, collidable=False)

    # flag pole, trees, benches
    pole = region.part("Ch1_FlagPole", (0.6, 42, 0.6), (-56, 21, 66), (196, 198, 206), "Metal")
    region.part("Ch1_Flag", (9, 5.5, 0.3), (-51.4, 39, 66), (30, 62, 132), "Fabric")
    for index in range(6):
        blossom_tree(region, f"Ch1_Tree{index}", (-96 + index * 40, 0.4, 82 - (index % 2) * 22),
                     height=14.0 + (index % 3) * 2.0, leaf=(112, 148, 110))
    bench(region, "Ch1_BenchA", (-30, 0.4, 62), yaw=0)
    bench(region, "Ch1_BenchB", (30, 0.4, 62), yaw=180)
    region.part("Ch1_Bin", (2.4, 3.6, 2.4), (34, 2.2, 60), (86, 96, 104), "CorrodedMetal", shape="Cylinder")

    # notice board with the dance poster (memory prop)
    board = region.part("Ch1_NoticeBoard", (18, 12, 0.7), (-58, 10, 20), (96, 74, 56), "Wood", yaw=90)
    for index in range(4):
        region.part(f"Ch1_Poster{index}", (3.6, 5.0, 0.2),
                    (-57.4, 10 + (index % 2) * 4.4, 14 + index * 3.4),
                    [(232, 200, 128), (198, 216, 232), (226, 176, 176), (206, 214, 196)][index],
                    "SmoothPlastic", yaw=90)

    # photo wall for the parade pictures (filled from MediaRegistry)
    region.part("Ch1_PhotoBoard", (26, 14, 0.8), (52, 11, 44), (60, 52, 44), "Wood", yaw=90)
    ty_photo_frame(df, region.folder, "Ch1_FrameA", "ch1_parade_01", (9.0, 6.6),
                   region.cf(52.6, 12.6, 40, deg(90)), 90, caption="Costume parade")
    ty_photo_frame(df, region.folder, "Ch1_FrameB", "ch1_parade_02", (9.0, 6.6),
                   region.cf(52.6, 12.6, 50, deg(90)), 90, caption="November 2023")

    # characters ------------------------------------------------------------
    build_character(region, "Rig_Her_School", (-8, 0.4, 44), yaw=0, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(238, 240, 246), bottom=(62, 66, 88),
                    shoes=(34, 36, 46), hair_style="long", accessory="schoolbag",
                    gender_hint="feminine")
    build_character(region, "Rig_Him_School", (8, 0.4, 44), yaw=0, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(232, 234, 240), bottom=(56, 60, 76),
                    shoes=(30, 32, 40), hair_style="short", accessory="schoolbag")

    # prompts ---------------------------------------------------------------
    parade_trigger = region.part("Memory_Ch1_Parade", (6, 6, 4), (0, 6, 17), (255, 255, 255),
                                 transparency=1, collidable=False)
    ty_prompt(df, parade_trigger, "Memory", "ch1_parade", 1,
              "Remember", "The Costume Parade", max_dist=14.0)

    dance_trigger = region.part("Memory_Ch1_Dance", (5, 5, 4), (-56, 11, 20), (255, 255, 255),
                                transparency=1, collidable=False)
    ty_prompt(df, dance_trigger, "Memory", "ch1_dance", 1,
              "Remember", "Dance Representative", max_dist=12.0)

    ordinary_trigger = region.part("Memory_Ch1_Ordinary", (5, 5, 4), (-30, 5, 62), (255, 255, 255),
                                   transparency=1, collidable=False)
    ty_prompt(df, ordinary_trigger, "Memory", "ch1_ordinary", 1,
              "Remember", "Ordinary School Days", max_dist=12.0)

    # back to the hub
    return_trigger = region.part("Return_Ch1", (8, 8, 4), (0, 6, 118), (255, 255, 255),
                                 transparency=1, collidable=False)
    ty_prompt(df, return_trigger, "ReturnHub", "hub", 1, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch1", (0, 0.4, 116), yaw=180)
    region.marker("CAM_Ch1_A", (0, 30, 150), yaw=0)
    region.marker("LOOK_Ch1_A", (0, 12, 20))
    region.marker("CAM_Ch1_B", (34, 10, 74), yaw=0)
    region.marker("LOOK_Ch1_B", (0, 7, 44))
    region.marker("CAM_Ch1_C", (4, 5.5, 46), yaw=0)
    region.marker("LOOK_Ch1_C", (0, 16, 10))

    boundary(region, (320, 320), height=70.0)
    return region


# ===========================================================================
# CHAPTER 2 — THE BEGINNING OF US (street at dusk, January 2024)
# ===========================================================================
def build_ch2(df, parent):
    region = Region(df, parent, "Chapter2_Street", CHAPTER_X[2], 0)
    ground(region, (300, 300), (74, 76, 88), "Asphalt")
    region.part("Ch2_Road", (300, 0.4, 54), (0, 0.2, 0), (52, 54, 62), "Asphalt")
    region.part("Ch2_RoadLine", (300, 0.1, 1.2), (0, 0.42, 0), (206, 200, 150), "SmoothPlastic")
    for side in (-1, 1):
        region.part(f"Ch2_Sidewalk{side}", (300, 1.2, 22), (0, 0.6, side * 40),
                    (162, 158, 150), "Pavement")
        region.part(f"Ch2_Curb{side}", (300, 0.9, 1.6), (0, 0.45, side * 29),
                    (196, 192, 184), "Concrete")

    # shophouse row on the far side -----------------------------------------
    for index in range(6):
        x = -110 + index * 44
        height = 30 + (index % 3) * 10
        region.part(f"Ch2_Building{index}", (42, height, 34), (x, height / 2, -78),
                    [(206, 196, 186), (188, 182, 176), (198, 188, 180)][index % 3], "Brick")
        for row in range(3):
            for col in range(2):
                lit = ((index + row + col) % 3) != 0
                window = region.part(f"Ch2_Win{index}_{row}_{col}", (7, 8, 0.4),
                                     (x - 10 + col * 20, 12 + row * 9, -60.6),
                                     (255, 206, 138) if lit else (46, 50, 64), "Glass",
                                     transparency=0.15 if lit else 0.55, collidable=False)
                if lit and row == 0:
                    region.light(window, (255, 206, 138), 0.7, 16.0)
        region.part(f"Ch2_Awning{index}", (44, 0.6, 8), (x, 8.0, -56), (74, 84, 104), "Fabric")

    store_sign = region.part("Ch2_StoreSign", (26, 4, 0.6), (-66, 10.0, -60.4), (36, 40, 56), "SmoothPlastic")
    ty_surface_text(df, store_sign, "OPEN  ·  TILL LATE", face=2, text_color=(246, 222, 178),
                    bg_color=(36, 40, 56), canvas=(1040, 160), name="Ch2_StoreGui")

    # the bench under the fairy lights (hero prop) --------------------------
    bench(region, "Ch2_Bench", (0, 1.2, 34), yaw=180)
    for side in (-1, 1):
        lamp_post(region, f"Ch2_Lamp{side}", (side * 26, 1.2, 40), height=13.0)
        region.part(f"Ch2_LampPole{side}", (0.4, 15.0, 0.4), (side * 26, 8.6, 40), (52, 54, 66), "Metal")
    string_lights(region, "Ch2_String", (-26, 15.0, 40), (26, 15.0, 40), count=16, sag=2.6)
    string_lights(region, "Ch2_String2", (-26, 15.0, 30), (26, 15.0, 30), count=14, sag=2.2)

    # bus shelter (so the street reads as a street, and for later rhyme with ch6)
    region.part("Ch2_Shelter", (22, 0.5, 9), (72, 10.0, 26), (86, 90, 104), "Metal")
    for dx in (-9, 9):
        region.part(f"Ch2_ShelterPost{dx}", (0.4, 10.0, 0.4), (72 + dx, 5.2, 26), (86, 90, 104), "Metal")
    region.part("Ch2_ShelterBack", (22, 8.0, 0.3), (72, 6.0, 30), (152, 178, 196), "Glass", transparency=0.4)

    # trees + planters ------------------------------------------------------
    for index in range(5):
        blossom_tree(region, f"Ch2_Tree{index}", (-100 + index * 50, 1.2, 62),
                     height=16.0, leaf=(126, 148, 122))
    for index in range(4):
        flower_bed(region, f"Ch2_Planter{index}", (-70 + index * 46, 1.2, 46), radius=4.0,
                   colors=[(216, 150, 164), (238, 214, 168)])

    # a phone lying on the bench: the chapter's quiet centrepiece
    phone = region.part("Ch2_Phone", (1.1, 0.2, 2.0), (2.4, 3.2, 34), (28, 30, 40), "SmoothPlastic")
    phone_screen = region.part("Ch2_PhoneScreen", (0.9, 0.05, 1.7), (2.4, 3.32, 34), (196, 226, 240),
                               "Neon", transparency=0.1, collidable=False)
    region.light(phone_screen, (168, 208, 236), 1.2, 12.0)

    # characters ------------------------------------------------------------
    build_character(region, "Rig_Her_Street", (-9, 1.2, 30), yaw=180, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(228, 182, 196), bottom=(58, 62, 84),
                    shoes=(34, 36, 46), hair_style="long", gender_hint="feminine")
    build_character(region, "Rig_Him_Street", (9, 1.2, 30), yaw=180, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(92, 110, 148), bottom=(48, 52, 66),
                    shoes=(30, 32, 40), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch2_NewYear", (5, 5, 4), (0, 5, 34), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch2_afternewyear", 2, "Remember", "After New Year", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch2_Bench", (5, 5, 4), (2.4, 4, 34), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch2_night", 2, "Remember", "The Night It Felt Different", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch2_Lights", (5, 5, 4), (-26, 8, 40), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch2_nervous", 2, "Remember", "Nervous", max_dist=12.0)
    ty_prompt(df, region.part("Return_Ch2", (8, 8, 4), (0, 6, 120), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 2, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch2", (0, 0.6, 116), yaw=180)
    region.marker("CAM_Ch2_A", (0, 26, 120), yaw=0)
    region.marker("LOOK_Ch2_A", (0, 8, 10))
    region.marker("CAM_Ch2_B", (18, 8, 52), yaw=0)
    region.marker("LOOK_Ch2_B", (0, 6, 32))

    boundary(region, (300, 300), height=70.0)
    return region


# ===========================================================================
# CHAPTER 3 — FEBRUARY 25, 2024
# ===========================================================================
def build_ch3(df, parent):
    region = Region(df, parent, "Chapter3_Feb25", CHAPTER_X[3], 0)
    ground(region, (280, 280), (86, 70, 74), "Ground")
    region.part("Ch3_Deck", (170, 1.4, 170), (0, 0.7, 0), (128, 92, 72), "WoodPlanks")
    for index in range(11):
        region.part(f"Ch3_DeckBoard{index}", (168, 0.12, 0.5), (0, 1.46, -80 + index * 16),
                    (108, 76, 62), "Wood", collidable=False)

    # railing + the edge of the terrace
    for index in range(19):
        x = -84 + index * 9.3
        region.part(f"Ch3_RailPost{index}", (0.4, 6.0, 0.4), (x, 4.4, -84), (74, 60, 52), "Metal")
    region.part("Ch3_RailTop", (172, 0.4, 0.6), (0, 7.3, -84), (92, 74, 62), "Metal")

    # city skyline beyond the terrace
    for index in range(9):
        x = -160 + index * 40
        height = 40 + ((index * 37) % 60)
        region.part(f"Ch3_Tower{index}", (34, height, 34), (x, height / 2, -170),
                    (38, 40, 56), "Concrete")
        for row in range(4):
            if (index + row) % 3 == 0:
                continue
            glow = region.part(f"Ch3_TowerLight{index}_{row}", (26, 1.2, 0.4),
                               (x, 10 + row * 12, -152.6), (255, 206, 150), "Neon",
                               transparency=0.35, collidable=False)
            if row == 0:
                region.light(glow, (255, 206, 150), 0.5, 40.0)

    # string lights crisscrossing the terrace
    for index in range(4):
        x = -54 + index * 36
        string_lights(region, f"Ch3_String{index}", (x, 18.0, -80), (x + 18, 15.0, 60),
                      count=14, sag=2.4)

    # table, chairs, candles
    table = region.part("Ch3_Table", (16, 0.8, 16), (0, 8.4, 8), (196, 186, 168), "Marble", shape="Cylinder")
    region.part("Ch3_TableLeg", (2.0, 8.0, 2.0), (0, 4.2, 8), (74, 62, 54), "Metal", shape="Cylinder")
    for index in range(3):
        theta = index * (math.pi * 2 / 3)
        cx = math.cos(theta) * 2.6
        cz = 8 + math.sin(theta) * 2.6
        candle = region.part(f"Ch3_Candle{index}", (0.8, 2.2, 0.8), (cx, 9.8, cz), (250, 240, 224), "SmoothPlastic", shape="Cylinder")
        flame = region.part(f"Ch3_Flame{index}", (0.5, 0.9, 0.5), (cx, 11.2, cz), (255, 196, 120), "Neon", shape="Ball", collidable=False)
        region.light(flame, (255, 190, 120), 1.6, 14.0)
        region.particles(flame, f"Ch3_FlameParticles{index}", (255, 210, 150), (255, 140, 90),
                         rate=3.0, size_val=0.16, life=(0.6, 1.2), speed=(0.3, 0.9), light=1.0)

    for index, (dx, dz, yaw) in enumerate(((-11, 8, 90), (11, 8, -90))):
        region.part(f"Ch3_Chair{index}_Seat", (6, 0.5, 6), (dx, 5.4, dz), (146, 168, 168), "Fabric")
        region.part(f"Ch3_Chair{index}_Back", (0.6, 7, 6), (dx + (4.4 if dx > 0 else -4.4), 8.6, dz),
                    (146, 168, 168), "Fabric")

    # cake + gift
    cake = region.part("Ch3_Cake", (5.0, 2.4, 5.0), (0, 10.0, 2), (248, 232, 216), "SmoothPlastic", shape="Cylinder")
    region.part("Ch3_CakeTop", (4.4, 0.4, 4.4), (0, 11.3, 2), (238, 168, 178), "SmoothPlastic", shape="Cylinder")
    region.part("Ch3_CandleOne", (0.3, 1.6, 0.3), (0, 12.2, 2), (206, 150, 220), "SmoothPlastic")
    gift = region.part("Ch3_Gift", (5.0, 4.0, 5.0), (0, 10.0, 14), (206, 74, 96), "Fabric")
    region.part("Ch3_GiftRibbon", (5.2, 4.2, 1.2), (0, 10.0, 14), (244, 216, 150), "Fabric")

    # the calendar board (the interactive centrepiece)
    board = region.part("Ch3_CalendarBoard", (34, 24, 1.2), (-58, 14, 20), (62, 52, 44), "Wood", yaw=90)
    face = region.part("Ch3_CalendarFace", (32, 22, 0.3), (-57.0, 14, 20), (248, 242, 231), "SmoothPlastic", yaw=90)
    ty_surface_text(df, face, "FEBRUARY 2024\n\n25", face=2, text_color=(120, 46, 62),
                    bg_color=(248, 242, 231), canvas=(1280, 880), name="Ch3_CalendarGui", text_size=120)

    # photo frames for the three anniversary years
    ty_photo_frame(df, region.folder, "Ch3_Frame2024", "ch3_day_01", (9.0, 6.6),
                   region.cf(-58.6, 12.0, 42, deg(90)), 90, caption="February 25, 2024")
    ty_photo_frame(df, region.folder, "Ch3_Frame2025", "ch3_day_02", (9.0, 6.6),
                   region.cf(-58.6, 12.0, 52, deg(90)), 90, caption="February 25, 2025")
    ty_photo_frame(df, region.folder, "Ch3_Frame2026", "ch3_day_03", (9.0, 6.6),
                   region.cf(-58.6, 12.0, 62, deg(90)), 90, caption="February 25, 2026")

    # seating at the edge + greenery
    bench(region, "Ch3_Bench", (0, 1.4, -70), yaw=0, wood=(120, 96, 84))
    for index in range(4):
        blossom_tree(region, f"Ch3_Tree{index}", (-70 + index * 46, 1.4, -40),
                     height=13.0, leaf=(196, 150, 176))
    flower_bed(region, "Ch3_Flowers", (52, 1.4, -20), radius=6.0)

    # characters seated on the bench
    build_character(region, "Rig_Her_Feb25", (-5, 2.45, -70), yaw=0, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(226, 156, 170), bottom=(56, 50, 68),
                    shoes=(34, 36, 46), hair_style="long", gender_hint="feminine")
    build_character(region, "Rig_Him_Feb25", (5, 2.45, -70), yaw=0, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(58, 62, 84), bottom=(44, 46, 58),
                    shoes=(30, 32, 40), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch3_Calendar", (6, 6, 4), (-54, 14, 20), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch3_the_day", 3, "Remember", "The 25th", max_dist=14.0)
    ty_prompt(df, region.part("Memory_Ch3_CalendarUi", (6, 10, 4), (-52, 14, 20), (255, 255, 255),
                              transparency=1, collidable=False),
              "Calendar", "calendar", 3, "Open", "February 2024", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch3_Tradition", (5, 5, 4), (0, 11, 14), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch3_tradition", 3, "Remember", "A Tradition", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch3_Candles", (5, 5, 4), (0, 11, 8), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch3_two_people", 3, "Remember", "Two People, One Date", max_dist=12.0)
    ty_prompt(df, region.part("Return_Ch3", (8, 8, 4), (0, 6, 76), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 3, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch3", (0, 1.4, 68), yaw=180)
    region.marker("CAM_Ch3_A", (0, 22, 66), yaw=0)
    region.marker("LOOK_Ch3_A", (0, 8, -60))
    region.marker("CAM_Ch3_B", (22, 8, -34), yaw=0)
    region.marker("LOOK_Ch3_B", (0, 8, -70))

    boundary(region, (280, 280), height=80.0)
    return region


# ===========================================================================
# CHAPTER 4 — OUR FIRST MEMORIES TOGETHER (The National Museum)
# ===========================================================================
def build_ch4(df, parent):
    region = Region(df, parent, "Chapter4_Museum", CHAPTER_X[4], 0)
    ground(region, (320, 320), (150, 148, 140), "Pavement")
    region.part("Ch4_Forecourt", (200, 0.4, 60), (0, 0.2, 6), (178, 174, 164), "Pavement")

    FLOOR_Y = 7.2
    # stylobate + steps -----------------------------------------------------
    region.part("Ch4_Stylobate", (180, FLOOR_Y, 156), (0, FLOOR_Y / 2, -90), (206, 200, 188), "Marble")
    for index in range(8):
        height = (index + 1) * (FLOOR_Y / 8.0)
        region.part(f"Ch4_Step{index}", (96, height, 2.4),
                    (0, height / 2, -18 + (7 - index) * 2.4), (214, 208, 196), "Marble")

    # facade ----------------------------------------------------------------
    region.part("Ch4_FacadeWall", (180, 46, 3), (0, FLOOR_Y + 23, -20), (216, 210, 198), "Marble")
    # carve the entrance with a frame instead of CSG: wall pieces either side
    region.part("Ch4_EntranceL", (64, 30, 3.4), (-58, FLOOR_Y + 15, -19.6), (216, 210, 198), "Marble")
    region.part("Ch4_EntranceR", (64, 30, 3.4), (58, FLOOR_Y + 15, -19.6), (216, 210, 198), "Marble")
    region.part("Ch4_EntranceTop", (52, 8, 3.4), (0, FLOOR_Y + 34, -19.6), (216, 210, 198), "Marble")
    region.part("Ch4_DoorFrame", (52, 0.8, 4.2), (0, FLOOR_Y + 30, -19.4), (196, 176, 140), "Metal")
    for side in (-1, 1):
        region.part(f"Ch4_DoorJamb{side}", (0.8, 30, 4.2), (side * 26, FLOOR_Y + 15, -19.4),
                    (196, 176, 140), "Metal")
    region.part("Ch4_EntranceGlass", (50, 28, 0.3), (0, FLOOR_Y + 15, -21.4), (222, 230, 236),
                "Glass", transparency=0.75, collidable=False)

    # portico columns
    for index in range(8):
        x = -70 + index * 20
        column(region, f"Ch4_PorticoCol{index}", (x, FLOOR_Y + 16, -14), height=32.0, radius=1.9,
               color=(224, 218, 206), material="Marble")
    region.part("Ch4_Entablature", (176, 5.0, 16), (0, FLOOR_Y + 34.5, -14), (212, 206, 194), "Marble")
    region.part("Ch4_Pediment", (176, 12, 12), (0, FLOOR_Y + 43, -16), (212, 206, 194), "Marble",
                pitch=0.0)
    pediment_text = region.part("Ch4_PedimentSign", (110, 6, 0.6), (0, FLOOR_Y + 42, -9.6),
                                (198, 192, 180), "Marble")
    ty_surface_text(df, pediment_text, "THE NATIONAL MUSEUM", face=2, text_color=(88, 76, 64),
                    bg_color=(198, 192, 180), canvas=(2200, 240), name="Ch4_PedimentGui")

    # interior --------------------------------------------------------------
    region.part("Ch4_Floor", (170, 0.6, 140), (0, FLOOR_Y + 0.3, -90), (232, 228, 220), "Marble",
                reflectance=0.06)
    region.part("Ch4_FloorInlay", (120, 0.1, 100), (0, FLOOR_Y + 0.62, -90), (206, 198, 186), "Marble",
                collidable=False)
    for side in (-1, 1):
        region.part(f"Ch4_SideWall{side}", (3, 40, 140), (side * 85, FLOOR_Y + 20, -90),
                    (226, 220, 208), "Plaster")
    region.part("Ch4_BackWall", (170, 40, 3), (0, FLOOR_Y + 20, -160), (226, 220, 208), "Plaster")
    region.part("Ch4_Ceiling", (174, 2, 144), (0, FLOOR_Y + 40, -90), (214, 208, 196), "Plaster")
    region.part("Ch4_Skylight", (60, 0.4, 60), (0, FLOOR_Y + 39.4, -80), (236, 244, 248), "Glass",
                transparency=0.35, collidable=False)
    skylight_glow = region.part("Ch4_SkylightGlow", (56, 0.2, 56), (0, FLOOR_Y + 39.0, -80),
                                (255, 246, 226), "Neon", transparency=0.55, collidable=False)
    region.light(skylight_glow, (255, 246, 226), 1.6, 70.0)

    for row in range(4):
        for side in (-1, 1):
            column(region, f"Ch4_HallCol{row}_{side}", (side * 44, FLOOR_Y + 14, -40 - row * 32),
                   height=28.0, radius=1.6, color=(230, 224, 212), material="Marble")
    for index in range(5):
        region.part(f"Ch4_CeilingBeam{index}", (170, 1.6, 1.6), (0, FLOOR_Y + 38.6, -30 - index * 30),
                    (200, 194, 182), "Plaster", collidable=False)

    # decorative paintings (set dressing, not memory media) -----------------
    art_colors = [
        ((122, 148, 176), (214, 202, 178)),
        ((168, 128, 108), (232, 220, 198)),
        ((104, 128, 116), (222, 226, 214)),
        ((150, 118, 146), (236, 224, 232)),
    ]
    for index in range(6):
        side = -1 if index < 3 else 1
        z = -34 - (index % 3) * 34
        frame = region.part(f"Ch4_Painting{index}_Frame", (0.6, 12, 16), (side * 84.4, FLOOR_Y + 18, z),
                            (176, 154, 112), "Metal")
        canvas = region.part(f"Ch4_Painting{index}_Canvas", (0.3, 10.4, 14.4),
                             (side * 84.0, FLOOR_Y + 18, z), art_colors[index % 4][0], "SmoothPlastic",
                             collidable=False)
        region.part(f"Ch4_Painting{index}_Shape", (0.2, 6.0, 8.0),
                    (side * 83.8, FLOOR_Y + 19, z), art_colors[index % 4][1], "SmoothPlastic",
                    collidable=False)

    # museum benches
    bench(region, "Ch4_BenchA", (0, FLOOR_Y, -70), yaw=0, wood=(122, 96, 70))
    bench(region, "Ch4_BenchB", (0, FLOOR_Y, -110), yaw=180, wood=(122, 96, 70))

    # the photograph from that day
    ty_photo_frame(df, region.folder, "Ch4_FramePhoto", "ch4_museum_03", (14.0, 10.0),
                   region.cf(-84.0, FLOOR_Y + 16, -140, deg(-90)), -90, caption="Us, that day")
    ty_photo_frame(df, region.folder, "Ch4_FrameMuseum", "ch4_museum_01", (10.0, 7.4),
                   region.cf(84.0, FLOOR_Y + 16, -140, deg(90)), 90, caption="The National Museum")

    # plants + floor reflections
    for index in range(4):
        region.part(f"Ch4_Planter{index}", (5, 4, 5), (-70 + index * 46, FLOOR_Y + 2, -34),
                    (188, 182, 170), "Marble")
        blossom_tree(region, f"Ch4_Plant{index}", (-70 + index * 46, FLOOR_Y + 4, -34),
                     height=8.0, leaf=(112, 140, 110))

    # characters ------------------------------------------------------------
    build_character(region, "Rig_Her_Museum", (-14, FLOOR_Y + 0.6, -96), yaw=100,
                    skin=(248, 220, 198), hair=(42, 32, 36), top=(236, 226, 210),
                    bottom=(70, 76, 96), shoes=(36, 34, 40), hair_style="long",
                    gender_hint="feminine")
    build_character(region, "Rig_Him_Museum", (-8, FLOOR_Y + 0.6, -92), yaw=56,
                    skin=(238, 206, 176), hair=(34, 30, 30), top=(84, 96, 118),
                    bottom=(48, 50, 62), shoes=(30, 32, 40), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch4_Steps", (10, 8, 4), (0, 4, -10), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch4_steps", 4, "Remember", "The Steps", max_dist=16.0)
    ty_prompt(df, region.part("Memory_Ch4_Gallery", (6, 6, 4), (-82, FLOOR_Y + 18, -68),
                              (255, 255, 255), transparency=1, collidable=False),
              "Memory", "ch4_gallery", 4, "Remember", "The Gallery", max_dist=14.0)
    ty_prompt(df, region.part("Memory_Ch4_Photo", (6, 6, 4), (-82, FLOOR_Y + 16, -140),
                              (255, 255, 255), transparency=1, collidable=False),
              "Memory", "ch4_photo", 4, "Remember", "The Photo", max_dist=14.0)
    ty_prompt(df, region.part("Memory_Ch4_Bench", (5, 5, 4), (0, FLOOR_Y + 3, -70),
                              (255, 255, 255), transparency=1, collidable=False),
              "Memory", "ch4_walk", 4, "Remember", "Walking Out", max_dist=12.0)
    ty_prompt(df, region.part("Return_Ch4", (8, 8, 4), (0, 4, 40), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 4, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch4", (0, 0.4, 38), yaw=180)
    region.marker("CAM_Ch4_A", (0, 16, 78), yaw=0)
    region.marker("LOOK_Ch4_A", (0, FLOOR_Y + 22, -14))
    region.marker("CAM_Ch4_B", (0, FLOOR_Y + 12, -34), yaw=180)
    region.marker("LOOK_Ch4_B", (0, FLOOR_Y + 10, -140))
    region.marker("CAM_Ch4_C", (-52, FLOOR_Y + 9, -110), yaw=0)
    region.marker("LOOK_Ch4_C", (-14, FLOOR_Y + 7, -96))

    boundary(region, (320, 320), height=90.0)
    return region


# ===========================================================================
# CHAPTER 5 — THE LITTLE THINGS I NEVER FORGOT (rain, porch, mug)
# ===========================================================================
def build_ch5(df, parent):
    region = Region(df, parent, "Chapter5_Rain", CHAPTER_X[5], 0)
    ground(region, (300, 300), (66, 74, 82), "Ground")
    region.part("Ch5_Street", (300, 0.4, 120), (0, 0.2, 30), (48, 52, 60), "Asphalt")
    for index in range(11):
        region.part(f"Ch5_Puddle{index}", (8 + (index % 4) * 3, 0.08, 5 + (index % 3) * 2),
                    (-110 + index * 22, 0.46, 10 + (index % 3) * 14), (120, 146, 168), "Glass",
                    transparency=0.45, reflectance=0.35, collidable=False)

    # the house: porch, awning, warm door light ----------------------------
    region.part("Ch5_House", (120, 60, 40), (0, 30, -80), (188, 178, 166), "Plaster")
    region.part("Ch5_HouseRoof", (128, 3, 46), (0, 61, -80), (110, 88, 80), "Slate")
    region.part("Ch5_Door", (12, 22, 1.0), (0, 11, -59.6), (96, 62, 46), "Wood")
    region.part("Ch5_DoorGlow", (10, 1.0, 0.4), (0, 23, -59.2), (255, 206, 150), "Neon", collidable=False)
    region.light(region.part("Ch5_PorchLampBulb", (1.6, 1.6, 1.6), (0, 26, -57), (255, 206, 150),
                            "Neon", shape="Ball", collidable=False),
                 (255, 206, 150), 2.4, 40.0)
    region.part("Ch5_Porch", (48, 1.2, 16), (0, 0.6, -52), (150, 138, 128), "Concrete")
    region.part("Ch5_Awning", (54, 0.8, 18), (0, 20, -50), (86, 96, 112), "Fabric")
    for side in (-1, 1):
        region.part(f"Ch5_AwningPost{side}", (0.6, 20, 0.6), (side * 26, 10, -42), (74, 62, 54), "Wood")

    # windows
    for index, x in enumerate((-40, -18, 18, 40)):
        window = region.part(f"Ch5_Window{index}", (12, 14, 0.5), (x, 26, -59.6), (255, 210, 156),
                             "Glass", transparency=0.3)
        region.light(window, (255, 200, 140), 0.8, 18.0)

    # rain: emitters high above the street, angled slightly
    rain_host = region.part("Ch5_RainHost", (260, 1, 240), (0, 70, 10), (255, 255, 255),
                            "SmoothPlastic", transparency=1, collidable=False)
    region.particles(rain_host, "Ch5_Rain", (198, 216, 236), (150, 172, 196), rate=180.0,
                     size_val=0.22, life=(1.0, 1.6), speed=(52.0, 62.0), light=0.35)
    region.part("Ch5_MistGround", (300, 0.4, 300), (0, 1.2, 10), (188, 200, 214), "SmoothPlastic",
                transparency=0.9, collidable=False)

    # props: chair with a towel, mug on a small table, umbrella stand
    region.part("Ch5_Chair", (6, 0.5, 6), (14, 6.2, -46), (128, 96, 74), "Wood")
    region.part("Ch5_ChairBack", (6, 6, 0.6), (14, 9.2, -49), (128, 96, 74), "Wood")
    for dx in (-2.4, 2.4):
        for dz in (-2.4, 2.4):
            region.part(f"Ch5_ChairLeg{dx}{dz}", (0.5, 4.6, 0.5), (14 + dx, 3.6, -46 + dz),
                        (110, 84, 64), "Wood")
    towel = region.part("Ch5_Towel", (4.0, 0.4, 3.0), (14, 6.6, -46), (238, 238, 240), "Fabric")

    table = region.part("Ch5_SideTable", (5, 0.4, 5), (-14, 5.8, -46), (120, 92, 68), "Wood")
    mug = region.part("Ch5_Mug", (1.6, 1.8, 1.6), (-14, 6.9, -46), (232, 226, 214), "SmoothPlastic",
                      shape="Cylinder")
    steam = region.part("Ch5_Steam", (0.3, 0.3, 0.3), (-14, 8.4, -46), (250, 250, 250), "Neon",
                        transparency=0.8, collidable=False)
    region.particles(steam, "Ch5_SteamParticles", (255, 255, 255), (220, 230, 240), rate=8.0,
                     size_val=0.5, life=(1.4, 2.4), speed=(0.6, 1.4), light=0.2)
    region.light(mug, (255, 214, 170), 1.0, 10.0)

    stand = region.part("Ch5_UmbrellaStand", (2.0, 4.0, 2.0), (-26, 3.2, -44), (86, 76, 68),
                        "SmoothPlastic", shape="Cylinder")
    region.part("Ch5_LeaningUmbrella", (0.2, 8.0, 0.2), (-26, 6.2, -44), (70, 88, 116), "Metal",
                roll=8.0)
    region.part("Ch5_LeaningCanopy", (3.4, 1.0, 3.4), (-25.4, 10.2, -44), (70, 88, 116), "Fabric",
                shape="Ball", collidable=False)

    # characters ------------------------------------------------------------
    build_character(region, "Rig_Her_Rain", (-4, 0.2, -40), yaw=0, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(210, 160, 168), bottom=(58, 58, 74),
                    shoes=(34, 36, 46), hair_style="long", accessory="umbrella",
                    gender_hint="feminine")
    build_character(region, "Rig_Him_Rain", (8, 0.2, -34), yaw=-20, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(72, 86, 108), bottom=(44, 46, 58),
                    shoes=(30, 32, 40), hair_style="short", accessory="towel")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch5_Rain", (5, 5, 4), (-14, 6, -46), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch5_rain", 5, "Remember", "The Night I Got Soaked", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch5_Messages", (5, 5, 4), (14, 6, -46), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch5_messages", 5, "Remember", "The Small Messages", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch5_Noticing", (6, 6, 4), (0, 22, -52), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch5_noticing", 5, "Remember", "The Things You Notice", max_dist=14.0)
    ty_prompt(df, region.part("Return_Ch5", (8, 8, 4), (0, 6, 100), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 5, "Return", "The Memory Threshold", max_dist=14.0)

    # photo frames: the messages and the rain
    ty_photo_frame(df, region.folder, "Ch5_FrameRain", "ch5_rain_01", (9.0, 6.6),
                   region.cf(40, 14, -59.4, deg(180)), 180, caption="That night")
    ty_photo_frame(df, region.folder, "Ch5_FrameMsg1", "ch5_msg_01", (7.0, 8.0),
                   region.cf(-40, 14, -59.4, deg(180)), 180, caption="Ingat ka")
    ty_photo_frame(df, region.folder, "Ch5_FrameMsg2", "ch5_msg_02", (7.0, 8.0),
                   region.cf(-26, 14, -59.4, deg(180)), 180, caption="Kumain ka na ba?")

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch5", (0, 0.6, 96), yaw=180)
    region.marker("CAM_Ch5_A", (0, 14, 70), yaw=0)
    region.marker("LOOK_Ch5_A", (0, 8, -44))
    region.marker("CAM_Ch5_B", (16, 6.5, -20), yaw=0)
    region.marker("LOOK_Ch5_B", (-6, 6, -40))

    boundary(region, (300, 300), height=80.0)
    return region


# ===========================================================================
# CHAPTER 6 — THE DIFFICULT CHAPTERS (night bus stop)
# ===========================================================================
def build_ch6(df, parent):
    region = Region(df, parent, "Chapter6_Night", CHAPTER_X[6], 0)
    ground(region, (300, 300), (40, 44, 54), "Asphalt")
    region.part("Ch6_Road", (300, 0.4, 90), (0, 0.2, 0), (34, 36, 46), "Asphalt")
    region.part("Ch6_RoadLine", (300, 0.1, 0.9), (0, 0.42, 0), (150, 146, 118), "SmoothPlastic")
    for index in range(9):
        region.part(f"Ch6_Wet{index}", (10 + (index % 3) * 4, 0.06, 6),
                    (-120 + index * 30, 0.45, -20 + (index % 4) * 14), (86, 100, 122), "Glass",
                    transparency=0.5, reflectance=0.3, collidable=False)

    region.part("Ch6_Sidewalk", (300, 1.0, 26), (0, 0.5, 58), (108, 108, 114), "Pavement")
    region.part("Ch6_Kerb", (300, 0.8, 1.4), (0, 0.4, 45), (128, 126, 130), "Concrete")

    # bus shelter
    region.part("Ch6_ShelterRoof", (30, 0.6, 12), (0, 12.0, 58), (56, 60, 72), "Metal")
    for side in (-1, 1):
        region.part(f"Ch6_ShelterPost{side}", (0.5, 12.0, 0.5), (side * 14, 6.4, 64), (56, 60, 72), "Metal")
        region.part(f"Ch6_ShelterPostB{side}", (0.5, 12.0, 0.5), (side * 14, 6.4, 52), (56, 60, 72), "Metal")
    region.part("Ch6_ShelterGlass", (28, 9, 0.3), (0, 6.5, 65), (140, 160, 180), "Glass", transparency=0.55)
    bench(region, "Ch6_Bench", (0, 1.0, 60), yaw=0, wood=(92, 76, 62), metal=(56, 58, 68))
    shelter_light = region.part("Ch6_ShelterLight", (4, 0.3, 2), (0, 11.6, 58), (206, 224, 244), "Neon",
                                collidable=False)
    region.light(shelter_light, (196, 216, 240), 1.2, 26.0)

    # one lamp post, slightly flickering colour
    lamp_post(region, "Ch6_Lamp", (26, 1.0, 50), height=16.0, warm=(226, 214, 178))

    # the city, very far and very quiet
    for index in range(7):
        x = -170 + index * 56
        height = 50 + ((index * 41) % 70)
        region.part(f"Ch6_Far{index}", (40, height, 24), (x, height / 2, -150), (26, 28, 38), "Concrete")
        if index % 2 == 0:
            glow = region.part(f"Ch6_FarLight{index}", (10, 1.2, 0.3), (x, 14, -137.6),
                               (188, 200, 220), "Neon", transparency=0.4, collidable=False)
            region.light(glow, (188, 200, 220), 0.4, 30.0)

    # a letter left on the bench (the "what we kept" prop)
    letter = region.part("Ch6_Letter", (2.4, 0.15, 3.2), (2.6, 2.4, 60), (246, 240, 226),
                         "SmoothPlastic")
    letter_seal = region.part("Ch6_LetterSeal", (0.9, 0.1, 0.9), (2.6, 2.5, 60), (168, 62, 78),
                              "SmoothPlastic", shape="Cylinder", collidable=False)

    for index in range(4):
        pine_tree(region, f"Ch6_Tree{index}", (-90 + index * 60, 0.2, 90), height=14.0,
                  leaf=(38, 54, 48))

    # characters, standing apart
    build_character(region, "Rig_Her_Night", (-16, 1.0, 56), yaw=110, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(84, 88, 104), bottom=(48, 50, 62),
                    shoes=(32, 34, 42), hair_style="long", gender_hint="feminine")
    build_character(region, "Rig_Him_Night", (16, 1.0, 54), yaw=-110, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(58, 64, 80), bottom=(40, 42, 52),
                    shoes=(28, 30, 36), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch6_Tired", (6, 6, 4), (0, 5, 60), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch6_tired", 6, "Remember", "The Tired Months", max_dist=13.0)
    ty_prompt(df, region.part("Memory_Ch6_Misunderstanding", (5, 5, 4), (26, 8, 50), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch6_misunderstanding", 6, "Remember", "The Misunderstandings", max_dist=12.0)
    ty_prompt(df, region.part("Memory_Ch6_Kept", (4, 4, 4), (2.6, 4, 60), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch6_kept", 6, "Remember", "What We Kept", max_dist=11.0)
    ty_prompt(df, region.part("Return_Ch6", (8, 8, 4), (0, 6, 100), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 6, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch6", (0, 1.0, 96), yaw=180)
    region.marker("CAM_Ch6_A", (-40, 12, 100), yaw=0)
    region.marker("LOOK_Ch6_A", (0, 7, 56))
    region.marker("CAM_Ch6_B", (20, 6.5, 76), yaw=0)
    region.marker("LOOK_Ch6_B", (0, 6, 58))

    boundary(region, (300, 300), height=80.0)
    return region


# ===========================================================================
# CHAPTER 7 — THREE YEARS OF CHOOSING YOU (memory gallery)
# ===========================================================================
def build_ch7(df, parent):
    region = Region(df, parent, "Chapter7_Gallery", CHAPTER_X[7], 0)
    ground(region, (300, 300), (52, 48, 58), "Concrete")

    # hall shell ------------------------------------------------------------
    region.part("Ch7_Floor", (170, 1.0, 160), (0, 0.5, -55), (138, 106, 82), "WoodPlanks")
    region.part("Ch7_Rug", (110, 0.1, 40), (0, 1.06, -20), (146, 116, 96), "Carpet", collidable=False)
    for side in (-1, 1):
        region.part(f"Ch7_SideWall{side}", (3, 34, 160), (side * 85, 17, -55), (176, 162, 148), "Plaster")
    region.part("Ch7_BackWall", (170, 34, 3), (0, 17, -135), (166, 152, 138), "Plaster")
    region.part("Ch7_FrontWall", (170, 34, 3), (0, 17, 25), (176, 162, 148), "Plaster")
    region.part("Ch7_FrontL", (66, 24, 3.4), (-52, 12, 24.6), (176, 162, 148), "Plaster")
    region.part("Ch7_FrontR", (66, 24, 3.4), (52, 12, 24.6), (176, 162, 148), "Plaster")
    region.part("Ch7_FrontTop", (42, 12, 3.4), (0, 28, 24.6), (176, 162, 148), "Plaster")
    region.part("Ch7_Ceiling", (174, 2, 164), (0, 34, -55), (150, 136, 124), "Plaster")

    # ceiling beams + warm chandeliers
    for index in range(5):
        z = -110 + index * 28
        region.part(f"Ch7_Beam{index}", (170, 1.6, 2.0), (0, 32.6, z), (120, 96, 78), "Wood", collidable=False)
        bulb = region.part(f"Ch7_Chandelier{index}", (5.0, 1.2, 5.0), (0, 28.0, z), (255, 214, 160),
                           "Neon", shape="Cylinder", collidable=False)
        region.light(bulb, (255, 210, 160), 1.8, 46.0)

    # the monthsary wall: 36 frames, 12 across, 3 rows ---------------------
    month_index = 0
    for row in range(3):
        for col in range(12):
            month_index += 1
            x = -39.6 + col * 7.2
            y = 7.4 + row * 9.4
            ty_photo_frame(
                df, region.folder, f"MonthFrame_{month_index:02d}", f"monthsary_{month_index:02d}",
                (5.4, 6.8), region.cf(x, y, -133.2, deg(180)), 180,
                caption=f"{month_index:02d}", frame_color=(196, 168, 132),
            )
    month_header = region.part("Ch7_MonthHeader", (60, 4.0, 0.5), (0, 32.0, -133.0), (36, 32, 46),
                               "SmoothPlastic")
    ty_surface_text(df, month_header, "THIRTY-SIX MONTHSARIES", face=2, text_color=(246, 222, 178),
                    bg_color=(36, 32, 46), canvas=(2400, 160), name="Ch7_MonthHeaderGui")

    # the favourite-photos wall (left side) --------------------------------
    sizes = [(11, 8), (9, 12), (12, 9), (10, 10), (9, 12), (11, 8)]
    z = -112
    for index, size in enumerate(sizes):
        ty_photo_frame(df, region.folder, f"Ch7_WallFrame{index + 1}", f"ch7_wall_{index + 1:02d}",
                       size, region.cf(-83.2, 16 + (index % 2) * 3, z, deg(-90)), -90,
                       caption="")
        z += 22

    wall_title = region.part("Ch7_WallTitle", (0.5, 4.0, 70), (-83.0, 27.0, -77), (36, 32, 46),
                             "SmoothPlastic")
    ty_surface_text(df, wall_title, "THE PHOTO WALL", face=0, text_color=(246, 222, 178),
                    bg_color=(36, 32, 46), canvas=(1800, 120), name="Ch7_WallTitleGui")

    # plinth + journal + benches ------------------------------------------
    region.part("Ch7_Plinth", (12, 4.0, 12), (0, 3.0, -30), (208, 200, 188), "Marble")
    journal = region.part("Ch7_JournalBook", (5, 0.6, 4), (0, 5.3, -30), (168, 62, 78), "Fabric")
    region.light(journal, (255, 214, 160), 1.2, 18.0)
    bench(region, "Ch7_BenchMid", (0, 1.0, -55), yaw=0, wood=(122, 92, 70))

    # characters looking at the wall
    build_character(region, "Rig_Her_Gallery", (-12, 1.0, -104), yaw=0, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(226, 206, 180), bottom=(58, 54, 68),
                    shoes=(34, 36, 46), hair_style="long", gender_hint="feminine")
    build_character(region, "Rig_Him_Gallery", (12, 1.0, -104), yaw=0, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(70, 78, 96), bottom=(44, 46, 58),
                    shoes=(30, 32, 40), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch7_Monthsaries", (10, 10, 4), (0, 12, -128), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch7_monthsaries", 7, "Remember", "Thirty-Six Little Dates", max_dist=16.0)
    ty_prompt(df, region.part("Memory_Ch7_Wall", (8, 10, 4), (-76, 16, -77), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch7_wall", 7, "Remember", "The Photo Wall", max_dist=15.0)
    ty_prompt(df, region.part("Memory_Ch7_Ordinary", (5, 5, 4), (0, 6, -30), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch7_ordinary", 7, "Remember", "The Ordinary Frames", max_dist=12.0)
    ty_prompt(df, region.part("Return_Ch7", (8, 8, 4), (0, 6, 14), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 7, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch7", (0, 1.0, 12), yaw=180)
    region.marker("CAM_Ch7_A", (0, 20, 18), yaw=180)
    region.marker("LOOK_Ch7_A", (0, 14, -130))
    region.marker("CAM_Ch7_B", (-30, 10, -104), yaw=180)
    region.marker("LOOK_Ch7_B", (0, 14, -132))

    boundary(region, (300, 300), height=80.0)
    return region


# ===========================================================================
# CHAPTER 8 — FEBRUARY 25, 2027: STILL YOU (night garden)
# ===========================================================================
def build_ch8(df, parent):
    region = Region(df, parent, "Chapter8_Garden", CHAPTER_X[8], 0)
    ground(region, (320, 320), (44, 62, 54), "LeafyGrass")

    # path from arrival to the bench and the pond
    for index in range(14):
        z = 130 - index * 16
        region.part(f"Ch8_Path{index}", (14, 0.3, 13), (0, 0.32, z), (168, 162, 150), "Pebble",
                    collidable=False)

    # pond with a soft reflective surface
    region.part("Ch8_PondRim", (78, 1.2, 58), (0, 0.6, -62), (150, 146, 138), "Pebble")
    region.part("Ch8_Pond", (68, 0.6, 48), (0, 0.9, -62), (38, 62, 78), "Glass", transparency=0.25,
                reflectance=0.4, collidable=False)
    pond_glow = region.part("Ch8_PondGlow", (60, 0.2, 40), (0, 1.25, -62), (120, 168, 210), "Neon",
                            transparency=0.85, collidable=False)
    region.light(pond_glow, (140, 180, 230), 1.2, 40.0)
    for index in range(6):
        theta = index * (math.pi / 3)
        region.part(f"Ch8_Lily{index}", (4.0, 0.2, 4.0),
                    (math.cos(theta) * 22, 1.3, -62 + math.sin(theta) * 14), (92, 132, 96),
                    "LeafyGrass", shape="Cylinder", collidable=False)

    # stone bench under the big tree
    bench(region, "Ch8_Bench", (0, 0.4, 12), yaw=0, wood=(150, 146, 138), metal=(96, 96, 100))
    blossom_tree(region, "Ch8_BigTree", (0, 0.4, 34), height=26.0, leaf=(226, 186, 212), spread=1.35)
    for index in range(9):
        theta = math.radians(index * 40 + 15)
        blossom_tree(region, f"Ch8_Tree{index}",
                     (math.cos(theta) * (58 + (index % 3) * 22), 0.4,
                      -math.sin(theta) * (58 + (index % 3) * 22) - 10),
                     height=18.0 + (index % 3) * 4.0,
                     leaf=(226, 180, 206) if index % 2 == 0 else (196, 178, 224))

    # lanterns
    lantern_positions = [(-30, -18), (30, -18), (-46, 6), (46, 6), (-22, 52), (22, 52), (0, 74)]
    for index, (x, z) in enumerate(lantern_positions):
        post = region.part(f"Ch8_LanternPost{index}", (0.5, 11.0, 0.5), (x, 5.9, z), (58, 54, 50), "Metal")
        lantern = region.part(f"Ch8_Lantern{index}", (2.6, 3.2, 2.6), (x, 12.0, z), (255, 214, 158),
                              "Neon", shape="Cylinder", collidable=False)
        region.light(lantern, (255, 208, 150), 2.0, 34.0)
        region.particles(lantern, f"Ch8_LanternParticles{index}", (255, 226, 180), (255, 180, 140),
                         rate=2.0, size_val=0.2, life=(2.0, 3.4), speed=(0.2, 0.8), light=0.9)

    # letter podium in front of the bench
    region.part("Ch8_PodiumBase", (7, 1.0, 7), (0, 0.9, -12), (146, 142, 134), "Marble")
    region.part("Ch8_Podium", (5, 8.0, 4), (0, 5.0, -12), (206, 200, 188), "Marble")
    region.part("Ch8_PodiumTop", (8, 0.6, 6), (0, 9.2, -12), (150, 146, 138), "Marble")
    podium_letter = region.part("Ch8_Letter", (4.4, 0.2, 3.0), (0, 9.6, -12), (250, 244, 232),
                                "SmoothPlastic", pitch=-12.0)
    region.light(podium_letter, (255, 226, 180), 2.2, 24.0)
    region.particles(podium_letter, "Ch8_LetterMotes", (255, 240, 214), (255, 200, 160), rate=6.0,
                     size_val=0.18, life=(2.4, 4.0), speed=(0.3, 1.0), light=1.0)

    # fireflies + falling petals + the star dome
    firefly_host = region.part("Ch8_FireflyHost", (240, 1, 240), (0, 10, 0), (255, 255, 255),
                               "SmoothPlastic", transparency=1, collidable=False)
    region.particles(firefly_host, "Ch8_Fireflies", (255, 246, 200), (180, 230, 190), rate=26.0,
                     size_val=0.16, life=(3.0, 6.0), speed=(0.4, 1.4), light=1.0)
    petal_host = region.part("Ch8_PetalHost", (200, 1, 200), (0, 30, 18), (255, 255, 255),
                             "SmoothPlastic", transparency=1, collidable=False)
    region.particles(petal_host, "Ch8_Petals", (246, 206, 224), (226, 174, 202), rate=14.0,
                     size_val=0.26, life=(4.0, 7.0), speed=(0.5, 1.6), light=0.4)
    star_dome(region, "Ch8_Star", (0, 0, -20), radius=300.0, count=190)

    # characters seated on the bench
    build_character(region, "Rig_Her_Garden", (-4.4, 1.45, 12), yaw=0, skin=(248, 220, 198),
                    hair=(38, 30, 36), top=(232, 210, 226), bottom=(60, 54, 72),
                    shoes=(34, 36, 46), hair_style="long", gender_hint="feminine")
    build_character(region, "Rig_Him_Garden", (4.4, 1.45, 12), yaw=0, skin=(238, 206, 176),
                    hair=(34, 30, 30), top=(56, 62, 84), bottom=(42, 44, 56),
                    shoes=(30, 32, 40), hair_style="short")

    # prompts ---------------------------------------------------------------
    ty_prompt(df, region.part("Memory_Ch8_Bench", (8, 8, 4), (0, 5, 12), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch8_bench", 8, "Sit", "with me", max_dist=14.0)
    ty_prompt(df, region.part("Memory_Ch8_Lanterns", (8, 8, 4), (0, 8, -30), (255, 255, 255),
                              transparency=1, collidable=False),
              "Memory", "ch8_stars", 8, "Remember", "The Lanterns", max_dist=14.0)
    ty_prompt(df, region.part("Letter_Podium", (6, 8, 4), (0, 8, -12), (255, 255, 255),
                              transparency=1, collidable=False),
              "FinalLetter", "letter", 8, "Read", "the letter", max_dist=14.0)
    ty_prompt(df, region.part("Return_Ch8", (8, 8, 4), (0, 6, 120), (255, 255, 255),
                              transparency=1, collidable=False),
              "ReturnHub", "hub", 8, "Return", "The Memory Threshold", max_dist=14.0)

    # markers ---------------------------------------------------------------
    region.marker("Arrive_Ch8", (0, 0.4, 124), yaw=180)
    region.marker("CAM_Ch8_A", (0, 34, 96), yaw=0)
    region.marker("LOOK_Ch8_A", (0, 10, -50))
    region.marker("CAM_Ch8_B", (54, 12, 44), yaw=0)
    region.marker("LOOK_Ch8_B", (-6, 8, 6))
    region.marker("CAM_Ch8_C", (-16, 7, 34), yaw=0)
    region.marker("LOOK_Ch8_C", (0, 6, 4))
    region.marker("CAM_Final_A", (0, 8, 40), yaw=0)
    region.marker("LOOK_Final_A", (0, 7, -20))
    region.marker("CAM_Final_B", (-9, 5.5, 26), yaw=0)
    region.marker("LOOK_Final_B", (0, 5.5, 12))

    boundary(region, (320, 320), height=80.0)
    return region


# ===========================================================================
# ALL REGIONS
# ===========================================================================
def build_all(df, world_parent):
    """Creates every region and returns a dict of Region objects."""
    regions = {}
    regions["hub"] = build_hub(df, world_parent)
    regions[1] = build_ch1(df, world_parent)
    regions[2] = build_ch2(df, world_parent)
    regions[3] = build_ch3(df, world_parent)
    regions[4] = build_ch4(df, world_parent)
    regions[5] = build_ch5(df, world_parent)
    regions[6] = build_ch6(df, world_parent)
    regions[7] = build_ch7(df, world_parent)
    regions[8] = build_ch8(df, world_parent)
    return regions
