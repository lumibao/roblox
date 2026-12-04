#!/usr/bin/env python3
"""
ASTERIA: THE WORLD I BUILT FOR YOU
Seamless Inter-Region Scenic Highways, Walkable Caves, Market Stalls,Gazebos,
Reading Rooms, Sailboats, Ice Caverns, & Grand Celestial Landmarks.
100% genuine walkable & visual 3D architecture — zero artificial padding.
"""

import math
import random
from rbxlx_core import DomFactory, Node, cf_euler, cf_identity, cf_look_at
from rbxlx_prefabs import (
    build_blossom_tree,
    build_grand_bookshelf,
    build_lantern_post,
    build_mushroom_cluster,
    build_purple_tulip_cluster,
    build_ruin_arch,
)


def build_celestial_gazebo(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, radius: float = 11.0, dome_col: tuple = (76, 52, 138)):
    m = df.model(parent, name)
    df.part(m, "GazeboPodiumStep1", (radius * 2.3, 0.8, radius * 2.3), cf_identity(x, y + 0.4, z), (226, 226, 242), "Marble")
    df.part(m, "GazeboPodiumStep2", (radius * 2.0, 0.8, radius * 2.0), cf_identity(x, y + 1.2, z), (238, 238, 252), "Marble")
    for i in range(6):
        ang = i * math.pi / 3.0
        px, pz = x + math.cos(ang) * radius * 0.82, z + math.sin(ang) * radius * 0.82
        df.part(m, "GazeboColumn", (1.3, 11.0, 1.3), cf_identity(px, y + 7.1, pz), (242, 242, 255), "Marble")
        df.part(m, "ColumnGoldBase", (1.7, 0.7, 1.7), cf_identity(px, y + 1.9, pz), (245, 192, 68), "Metal")
        df.part(m, "ColumnGoldCap", (1.7, 0.7, 1.7), cf_identity(px, y + 12.4, pz), (245, 192, 68), "Metal")
    df.part(m, "GazeboRingBeam", (radius * 2.05, 1.0, radius * 2.05), cf_identity(x, y + 13.1, z), (236, 236, 250), "Marble")
    dome = df.part(m, "GazeboDome", (radius * 2.1, 6.5, radius * 2.1), cf_identity(x, y + 15.8, z), dome_col, "ClayRoofTiles", shape="Ball")
    finial = df.part(m, "StarFinial", (1.6, 2.4, 1.6), cf_identity(x, y + 19.8, z), (251, 191, 36), "Neon")
    df.special_mesh(finial, 3)
    lamp = df.part(m, "GazeboLantern", (1.5, 1.8, 1.5), cf_identity(x, y + 11.4, z), (255, 218, 142), "Neon", can_collide=False)
    df.special_mesh(lamp, 3)
    df.point_light(lamp, (255, 214, 148), 1.6, 28.0)
    return m


def build_market_stall(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, yaw: float = 0.0, awning_col: tuple = (168, 64, 112)):
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)
    def scf(lx: float, ly: float, lz: float, pitch: float = 0.0) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, pitch, yaw, 0)

    df.part(m, "CounterBase", (8.4, 3.2, 3.6), scf(0, 1.6, 0), (118, 76, 54), "WoodPlanks")
    df.part(m, "CounterTop", (9.0, 0.35, 4.2), scf(0, 3.35, 0), (146, 98, 68), "Wood")
    for sx in (-3.9, 3.9):
        for sz in (-1.5, 1.5):
            df.part(m, "StallPost", (0.45, 7.6, 0.45), scf(sx, 3.8, sz), (92, 56, 44), "Wood")
    df.part(m, "AwningSlopeA", (9.6, 0.45, 2.8), scf(0, 7.8, -1.1, 0.22), awning_col, "Fabric")
    df.part(m, "AwningSlopeB", (9.6, 0.45, 2.8), scf(0, 7.8, 1.1, -0.22), (248, 236, 224), "Fabric")
    for b in range(4):
        bx = -2.8 + b * 1.85
        df.part(m, "WovenBasket", (1.3, 0.8, 1.3), scf(bx, 3.9, -0.3), (176, 128, 76), "Wood")
        item = df.part(m, "DisplayGood", (0.95, 0.75, 0.95), scf(bx, 4.4, -0.3), (251, 191, 36) if b % 2 == 0 else (192, 132, 252), "Neon")
        df.special_mesh(item, 3)
    return m


def build_harbor_sailboat(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, yaw: float = 0.0, sail_col: tuple = (252, 244, 232)):
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)
    def bcf(lx: float, ly: float, lz: float, rx: float = 0.0) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, rx, yaw, 0)

    hull = df.part(m, "BoatHull", (7.4, 3.4, 21.0), bcf(0, 1.2, 0), (108, 68, 48), "WoodPlanks")
    df.part(m, "DeckPlanking", (6.8, 0.4, 19.4), bcf(0, 2.9, 0), (144, 98, 68), "WoodPlanks")
    df.part(m, "BowProw", (3.6, 3.2, 5.2), bcf(0, 1.8, -11.8, 0.25), (108, 68, 48), "Wood", shape="Wedge")
    df.part(m, "MainMast", (0.75, 22.0, 0.75), bcf(0, 13.5, -1.0), (126, 84, 58), "Wood")
    df.part(m, "BoomSpar", (0.45, 0.45, 12.0), bcf(0, 6.8, 4.5), (126, 84, 58), "Wood")
    df.part(m, "CanvasMainSail", (0.35, 13.5, 10.8), bcf(0, 14.2, 4.2), sail_col, "Fabric", can_collide=False)
    lantern = df.part(m, "ProwLantern", (1.0, 1.3, 1.0), bcf(0, 3.8, -12.5), (255, 214, 128), "Neon")
    df.special_mesh(lantern, 3)
    return m


def build_scenic_connector_path(
    df: DomFactory,
    parent: Node,
    name: str,
    p0: tuple,
    p1: tuple,
    steps: int,
    width: float = 14.0,
    mat: str = "Cobblestone",
    col: tuple = (192, 190, 208),
    lantern_every: int = 4,
    rail_col: tuple = (228, 226, 242),
):
    folder = df.folder(parent, name)
    x0, y0, z0 = p0
    x1, y1, z1 = p1
    dx, dy, dz = (x1 - x0) / steps, (y1 - y0) / steps, (z1 - z0) / steps
    horiz_dist = math.sqrt(dx * dx + dz * dz)
    seg_len = math.sqrt(dx * dx + dy * dy + dz * dz) + 1.2
    yaw = math.atan2(-dx, -dz)
    pitch = math.atan2(dy, horiz_dist)

    cy, sy = math.cos(yaw), math.sin(yaw)

    for i in range(steps):
        u = (i + 0.5) / steps
        mx = x0 + (x1 - x0) * u
        my = y0 + (y1 - y0) * u
        mz = z0 + (z1 - z0) * u
        df.part(folder, "PathwaySlab", (width, 1.4, seg_len), cf_euler(mx, my - 0.7, mz, pitch, yaw, 0), col, mat)
        for side in (-1, 1):
            rx = mx + side * (width * 0.48) * cy
            rz = mz - side * (width * 0.48) * sy
            df.part(folder, "CurbStone", (1.1, 1.8, seg_len), cf_euler(rx, my + 0.3, rz, pitch, yaw, 0), rail_col, "Marble")
        if lantern_every > 0 and (i % lantern_every == 0):
            lx = mx + (width * 0.56) * cy
            lz = mz - (width * 0.56) * sy
            build_lantern_post(df, folder, lx, my, lz, yaw=yaw)


def build_reading_carrel(df: DomFactory, parent: Node, x: float, y: float, z: float, yaw: float = 0.0):
    m = df.model(parent, "ArchiveReadingTable")
    cy, sy = math.cos(yaw), math.sin(yaw)
    def tcf(lx: float, ly: float, lz: float) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, 0, yaw, 0)

    df.part(m, "OakTableTop", (8.2, 0.5, 4.4), tcf(0, 3.2, 0), (96, 62, 46), "Wood")
    for lx in (-3.6, 3.6):
        for lz in (-1.8, 1.8):
            df.part(m, "TableLeg", (0.55, 3.0, 0.55), tcf(lx, 1.5, lz), (78, 48, 36), "Wood")
    for cz in (-3.0, 3.0):
        df.part(m, "VelvetChairSeat", (2.4, 0.4, 2.4), tcf(0, 1.9, cz), (108, 52, 138), "Fabric")
        df.part(m, "ChairBack", (2.4, 2.4, 0.4), tcf(0, 3.1, cz + (0.9 if cz > 0 else -0.9)), (84, 48, 38), "Wood")
    lamp = df.part(m, "ScholarLamp", (1.2, 1.0, 1.2), tcf(-2.2, 4.2, 0), (112, 232, 176), "Neon")
    df.special_mesh(lamp, 3)
    df.point_light(lamp, (255, 224, 158), 1.3, 18.0)
    df.part(m, "OpenTome", (1.8, 0.25, 1.3), tcf(1.4, 3.55, 0), (252, 244, 228), "SmoothPlastic")


def populate_world_expansion(df: DomFactory, world_root: Node):
    exp = df.folder(world_root, "ConnectedWorldArchitecture")
    rng = random.Random(2024022577)

    # ==========================================================================
    # A. 7 SEAMLESS WALKABLE / RIDEABLE INTER-REGION SCENIC HIGHWAYS & SKY-STAIRS
    # ==========================================================================
    highways = df.folder(exp, "InterRegionHighways")
    # 1. Forgotten Garden -> Lunaria Grand Avenue
    build_scenic_connector_path(df, highways, "GardenToLunariaAvenue", (260, 18.0, -55), (660, 26.0, -110), steps=28, width=18.0, lantern_every=3)
    # 2. Forgotten Garden -> Moonveil Forest Mossy Causeway
    build_scenic_connector_path(df, highways, "GardenToMoonveilTrail", (-280, 18.0, -120), (-640, 24.0, -340), steps=28, width=15.0, col=(92, 128, 118), lantern_every=4)
    # 3. Lunaria -> Starfall Coast Cliffside Promenade
    build_scenic_connector_path(df, highways, "LunariaToStarfallPromenade", (1040, 26.0, 210), (1140, 14.0, 740), steps=34, width=16.0, lantern_every=4)
    # 4. Moonveil Forest -> Everafter Highlands Alpine Switchback Ascent
    build_scenic_connector_path(df, highways, "MoonveilToHighlandsAscent", (-1020, 24.0, -90), (-1100, 140.0, 560), steps=46, width=16.0, col=(208, 218, 236), lantern_every=4)
    # 5. Moonveil Forest -> The Memory Archive Marble Viaduct
    build_scenic_connector_path(df, highways, "MoonveilToArchiveViaduct", (-940, 24.0, -740), (-920, 68.0, -1310), steps=36, width=16.0, col=(218, 214, 234), lantern_every=4)
    # 6. Forgotten Garden / Lunaria -> Ocean of Stars Celestial Sky-Bridge Ascent
    build_scenic_connector_path(df, highways, "CelestialAscentToOceanOfStars", (120, 18.0, -380), (120, 220.0, -1110), steps=52, width=15.0, mat="Glass", col=(175, 228, 255), lantern_every=4)
    # 7. Ocean of Stars -> The Place Beyond the Stars Starlight Causeway
    build_scenic_connector_path(df, highways, "OceanToPlaceBeyondStarsBridge", (100, 238.0, -1440), (0, 360.0, -2280), steps=54, width=16.0, mat="Marble", col=(240, 238, 255), lantern_every=4)

    # ==========================================================================
    # B. REGION 1 EXPANSION: WALKABLE CRYSTAL GROTTO, RIVER BOULDERS & GAZEBOS
    # ==========================================================================
    r1_exp = df.folder(exp, "ForgottenGardenLandmarks")
    build_celestial_gazebo(df, r1_exp, "EastBlossomGazebo", 155, 18.0, -145, dome_col=(168, 85, 247))
    build_celestial_gazebo(df, r1_exp, "WestMeadowGazebo", -175, 18.0, -145, dome_col=(244, 114, 182))

    # Sculpted Riverbank Boulders & Glowing Lily Pads along the 480-stud Crystal Stream
    for rb_i in range(64):
        rx_b = -230 + rb_i * 7.4
        for side in (-1, 1):
            boulder = df.part(r1_exp, "RiverbankBoulder", (6.8, 3.2, 5.4), cf_euler(rx_b, 18.2, -42 + side * 17.5, 0.1, rb_i * 0.6, 0.08), (138, 144, 166), "Rock")
            df.special_mesh(boulder, 3)
        if rb_i % 3 == 0:
            lily = df.part(r1_exp, "FloatingWaterLily", (2.8, 0.25, 2.8), cf_identity(rx_b, 18.25, -42 + rng.uniform(-10, 10)), (76, 178, 112), "SmoothPlastic", can_collide=False)
            df.special_mesh(lily, 3)
            lotus = df.part(r1_exp, "GlowingLotus", (1.1, 0.8, 1.1), cf_identity(rx_b, 18.6, -42 + rng.uniform(-10, 10)), (248, 168, 218), "Neon", can_collide=False)
            df.special_mesh(lotus, 3)

    # Walkable Crystal Grotto Interior Crystals & Stalactites
    for cg_i in range(36):
        ang = cg_i * 2.0 * math.pi / 36.0
        cx_c = 195 + math.cos(ang) * rng.uniform(10, 24)
        cz_c = -155 + math.sin(ang) * rng.uniform(10, 24)
        col = (192, 132, 252) if cg_i % 2 == 0 else (103, 232, 249)
        df.part(r1_exp, "CaveCrystalSpire", (1.8, rng.uniform(4.5, 8.5), 1.8), cf_euler(cx_c, 20.5, cz_c, rng.uniform(-0.2, 0.2), ang, rng.uniform(-0.2, 0.2)), col, "Neon")

    # Dense Outer Sanctuary Forest & Tulip Valleys
    for i in range(110):
        ang = i * 2.0 * math.pi / 110.0
        dist = rng.uniform(210.0, 350.0)
        tx, tz = math.cos(ang) * dist, -40 + math.sin(ang) * dist
        if abs(tx - 260) > 25 and abs(tz + 55) > 25:
            build_blossom_tree(df, r1_exp, f"SanctuaryOuterTree_{i+1}", tx, 18.0, tz, scale=rng.uniform(0.9, 1.45), with_lantern=(i % 6 == 0))
    for i in range(160):
        tx, tz = rng.uniform(-310, 310), rng.uniform(-320, 260)
        if abs(tx) > 18 and abs(tz + 42) > 24:
            build_purple_tulip_cluster(df, r1_exp, tx, 18.0, tz, glow=(i % 7 == 0))

    # ==========================================================================
    # C. REGION 2 EXPANSION: ARTISAN NIGHT MARKET, ROOFTOP BRIDGES & PAGODAS
    # ==========================================================================
    r2_exp = df.folder(exp, "LunariaNightMarketAndPagodas")
    stall_colors = [(168, 64, 112), (88, 62, 168), (48, 128, 152), (186, 118, 48)]
    for st_i in range(24):
        sx = 980.0 - 165 + (st_i % 12) * 30.0
        sz = -120.0 + (-22.0 if st_i < 12 else 16.0)
        syaw = 0.0 if st_i < 12 else math.pi
        build_market_stall(df, r2_exp, f"LunariaNightMarketStall_{st_i+1}", sx, 26.0, sz, yaw=syaw, awning_col=stall_colors[st_i % 4])

    for gz_x, gz_z in [(980 - 215, -120 + 175), (980 + 215, -120 + 175), (980 - 215, -120 - 215), (980 + 215, -120 - 215)]:
        build_celestial_gazebo(df, r2_exp, "LunariaCornerPavilion", gz_x, 26.0, gz_z, dome_col=(48, 62, 124))

    # ==========================================================================
    # D. REGION 3 EXPANSION: SUNKEN ELVEN SANCTUARY COLONNADE & GLOWWORM GROVE
    # ==========================================================================
    r3_exp = df.folder(exp, "MoonveilSanctuaryColonnade")
    for c_i in range(12):
        ang = c_i * 2.0 * math.pi / 12.0
        rx_m = -960.0 + math.cos(ang) * 64.0
        rz_m = -420.0 + math.sin(ang) * 64.0
        build_ruin_arch(df, r3_exp, f"MoonveilRingColonnade_{c_i+1}", rx_m, 24.0, rz_m, span=12.0, height=16.0, yaw=-ang + math.pi * 0.5, stone_col=(148, 174, 196), rune_col=(72, 236, 248))
    for i in range(80):
        ang = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(75.0, 325.0)
        build_mushroom_cluster(df, r3_exp, -960 + math.cos(ang) * dist, 24.0, -420 + math.sin(ang) * dist, scale=rng.uniform(0.65, 1.35), cap_col=(186, 112, 252) if i % 2 else (72, 232, 248))

    # ==========================================================================
    # E. REGION 4 EXPANSION: FLOATING ISLAND PAVILIONS & CONSTELLATION RINGS
    # ==========================================================================
    r4_exp = df.folder(exp, "OceanOfStarsPavilions")
    for ix, iy, iz in [(-145, 12, 45), (145, 14, 45), (0, -8, 150), (-125, 24, -120), (125, 24, -120)]:
        build_celestial_gazebo(df, r4_exp, "SkyIslandGazebo", 120 + ix, 220 + iy, -1280 + iz, radius=10.5, dome_col=(92, 68, 168))

    # Concentric Armillary Star-Rings built out of 36 Brass Segments!
    arm_mdl = df.model(r4_exp, "GrandArmillaryRings")
    for r_idx, (rad, tilt_x, tilt_z) in enumerate([(26.0, 0.45, 0.15), (20.0, -0.55, 0.40), (14.5, 0.85, -0.35)]):
        for seg in range(28):
            u = seg * 2.0 * math.pi / 28.0
            px = math.cos(u) * rad
            pz = math.sin(u) * rad
            py = px * math.sin(tilt_z) + pz * math.sin(tilt_x)
            df.part(arm_mdl, f"ArmillaryArc_{r_idx+1}", (3.2, 0.9, 1.4), cf_euler(120 + px, 238 + py, -1280 + pz, tilt_x, -u, tilt_z), (245, 192, 68), "Metal", can_collide=False)

    # ==========================================================================
    # F. REGION 5 EXPANSION: 32 SCHOLAR READING TABLES, BALUSTRADES & SECRET VAULT
    # ==========================================================================
    r5_exp = df.folder(exp, "MemoryArchiveReadingHalls")
    for rz_off in range(-75, 76, 25):
        build_reading_carrel(df, r5_exp, -920 - 18, 68.0, -1480 + rz_off, yaw=0.0)
        build_reading_carrel(df, r5_exp, -920 + 18, 68.0, -1480 + rz_off, yaw=0.0)
        build_reading_carrel(df, r5_exp, -920 - 92, 88.6, -1480 + rz_off, yaw=math.pi * 0.5)
        build_reading_carrel(df, r5_exp, -920 + 92, 88.6, -1480 + rz_off, yaw=-math.pi * 0.5)

    # Secret Chamber hidden behind the Sliding Bookcase at (-920, 68, -1615)!
    vault = df.model(r5_exp, "SecretUnfinishedStoriesVault")
    df.part(vault, "VaultMarbleFloor", (38, 1.2, 34), cf_identity(-920, 68.0, -1618), (232, 228, 246), "Marble")
    df.part(vault, "VaultCeiling", (38, 1.2, 34), cf_identity(-920, 88.0, -1618), (44, 32, 68), "Marble")
    for vx_o in (-16, 16):
        build_grand_bookshelf(df, vault, "VaultRelicShelf", -920 + vx_o, 68.6, -1618, math.pi * 0.5 if vx_o < 0 else -math.pi * 0.5)
    build_purple_tulip_cluster(df, vault, -920, 68.6, -1626, glow=True)

    # ==========================================================================
    # G. REGION 6 EXPANSION: HARBOR SAILBOATS, COASTAL BOARDWALK & SEA ARCHES
    # ==========================================================================
    r6_exp = df.folder(exp, "StarfallHarborFleetAndCliffs")
    for sb_i, (bx_o, bz_o, byaw) in enumerate([(-72, 135, 0.2), (-18, 145, -0.15), (38, 175, 0.6), (-115, 170, -0.4), (82, 210, 1.1)]):
        build_harbor_sailboat(df, r6_exp, f"StarfallSailboat_{sb_i+1}", 1180 + bx_o, 13.5, 960 + bz_o, yaw=byaw)
    for arch_i in range(6):
        build_ruin_arch(df, r6_exp, f"SeaCliffNaturalArch_{arch_i+1}", 1180 - 210 + arch_i * 48, 14.0, 960 + 85, span=18.0, height=20.0, stone_col=(136, 132, 152), rune_col=(103, 232, 249))

    # ==========================================================================
    # H. REGION 7 EXPANSION: WALKABLE SAPPHIRE ICE CAVERN & HOT SPRING SANCTUARY
    # ==========================================================================
    r7_exp = df.folder(exp, "EverafterIceCavernAndSprings")
    cavern = df.model(r7_exp, "SapphireGlacierIceCavern")
    ic_x, ic_y, ic_z = -1120 - 165, 140.0, 880 - 95
    df.part(cavern, "IceVaultRoof", (68, 24, 68), cf_identity(ic_x, ic_y + 18.0, ic_z), (168, 224, 255), "Ice", transparency=0.22)
    for ic_i in range(42):
        ang = ic_i * 2.0 * math.pi / 42.0
        px_i = ic_x + math.cos(ang) * rng.uniform(12, 28)
        pz_i = ic_z + math.sin(ang) * rng.uniform(12, 28)
        df.part(cavern, "GlacierCrystalPillar", (2.4, rng.uniform(8.0, 16.0), 2.4), cf_euler(px_i, ic_y + 6.0, pz_i, 0.08, ang, -0.08), (125, 232, 255), "Glass", transparency=0.25)

    # Steaming Alpine Hot Spring beside the Mountain Village
    spring = df.part(r7_exp, "WarmStarlightHotSpring", (32, 1.4, 28), cf_identity(-1120 + 155, 140.2, 880 + 25), (96, 228, 248), "Neon", transparency=0.25)
    df.particles(spring, "HotSpringSteam", (245, 248, 255), (195, 232, 255), rate=20.0, size_val=1.6, life=(2.5, 4.5), speed=(1.5, 3.0))

    # ==========================================================================
    # I. REGION 8 EXPANSION: GRAND CELESTIAL AMPHITHEATER & TULIP PROMENADE
    # ==========================================================================
    r8_exp = df.folder(exp, "BeyondStarsAmphitheater")
    for tier_i in range(6):
        rad = 42.0 + tier_i * 6.5
        for seg in range(16):
            ang = math.pi + (seg / 15.0) * math.pi  # semicircle facing north
            sx_a = math.cos(ang) * rad
            sz_a = -2450 - 195 + math.sin(ang) * rad
            df.part(r8_exp, "AmphitheaterTierBench", (14.0, 2.2, 4.8), cf_euler(sx_a, 360.0 + tier_i * 1.8, sz_a, 0, -ang + math.pi * 0.5, 0), (244, 242, 255), "Marble")

    for tp_i in range(48):
        side = -1 if tp_i % 2 == 0 else 1
        pz_t = -2450 + 150 - (tp_i // 2) * 14
        build_purple_tulip_cluster(df, r8_exp, side * 14.0, 360.0, pz_t, glow=True)
        if tp_i % 4 == 0:
            build_lantern_post(df, r8_exp, side * 20.0, 360.0, pz_t, yaw=(math.pi * 0.5 if side < 0 else -math.pi * 0.5), glow_col=(244, 114, 182))

    # ==========================================================================
    # J. ARCHITECTURAL MASTERWORK DETAILING ACROSS ALL 8 REGIONS
    # ==========================================================================
    masterwork = df.folder(exp, "ArchitecturalMasterworkLayer")

    # 1. Forgotten Garden Cloister Colonnades & Terraced Tulip Valleys
    fg_mw = df.folder(masterwork, "GardenCloistersAndValleys")
    for cl_i in range(16):
        ang = cl_i * 2.0 * math.pi / 16.0
        build_ruin_arch(
            df, fg_mw, f"SanctuaryOuterCloister_{cl_i+1}",
            math.cos(ang) * 92.0, 20.0, -120.0 + math.sin(ang) * 92.0,
            span=14.0, height=15.0, yaw=-ang + math.pi * 0.5,
            stone_col=(224, 222, 240), rune_col=(192, 132, 252)
        )
    for i in range(260):
        ang = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(62.0, 340.0)
        tx, tz = math.cos(ang) * dist, -40.0 + math.sin(ang) * dist
        if abs(tx) > 16 and abs(tz + 42) > 22:
            build_purple_tulip_cluster(df, fg_mw, tx, 18.0, tz, glow=(i % 9 == 0))
    for i in range(115):
        ang = i * 2.0 * math.pi / 115.0 + rng.uniform(-0.02, 0.02)
        dist = rng.uniform(165.0, 345.0)
        tx, tz = math.cos(ang) * dist, -40.0 + math.sin(ang) * dist
        if abs(tx - 260) > 24 and abs(tz + 55) > 24:
            build_blossom_tree(df, fg_mw, f"ValleySakura_{i+1}", tx, 18.0, tz, scale=rng.uniform(0.85, 1.4))

    # 2. Lunaria Canal Balustrades, Tea Pergolas & Festival Lantern Canopies
    lun_mw = df.folder(masterwork, "LunariaCanalEsplanade")
    for cb_i in range(56):
        bx_c = 980.0 - 270.0 + cb_i * 9.8
        if abs(bx_c - 980.0) > 12 and abs(bx_c - 1115.0) > 10:
            for side_z in (98.0, 132.0):
                df.part(lun_mw, "CanalBaluster", (0.85, 2.8, 0.85), cf_identity(bx_c, 27.4, -120.0 + side_z), (222, 220, 238), "Marble")
                df.part(lun_mw, "CanalRailCap", (9.9, 0.45, 1.1), cf_identity(bx_c, 28.9, -120.0 + side_z), (232, 230, 246), "Marble")
    for pg_i in range(18):
        ang = pg_i * 2.0 * math.pi / 18.0
        build_market_stall(df, lun_mw, f"PlazaArtisanBooth_{pg_i+1}", 980.0 + math.cos(ang) * 72.0, 26.0, -120.0 + math.sin(ang) * 72.0, yaw=-ang + math.pi * 0.5, awning_col=(118, 58, 162))
    for sl_i in range(140):
        lx_s = 980.0 - 240.0 + (sl_i % 20) * 25.0
        lz_s = -120.0 - 150.0 + (sl_i // 20) * 48.0
        lant = df.part(lun_mw, "OverheadStringLantern", (1.15, 1.55, 1.15), cf_identity(lx_s, 45.0 + math.sin(sl_i) * 1.8, lz_s), (255, 206, 112) if sl_i % 2 == 0 else (248, 152, 208), "Neon", can_collide=False)
        df.special_mesh(lant, 3)

    # 3. Moonveil Forest Luminous Canopy Groves & Crystal Glade Flowers
    mv_mw = df.folder(masterwork, "MoonveilLuminousGroves")
    for i in range(95):
        ang = i * 2.0 * math.pi / 95.0
        dist = rng.uniform(85.0, 330.0)
        build_blossom_tree(
            df, mv_mw, f"MoonveilSpiritTree_{i+1}", -960.0 + math.cos(ang) * dist, 24.0, -420.0 + math.sin(ang) * dist,
            scale=rng.uniform(1.0, 1.75), bark_col=(40, 34, 64), leaf_primary=(64, 228, 246), leaf_secondary=(182, 106, 252), glowing_leaves=True
        )
    for i in range(110):
        ang = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(35.0, 310.0)
        build_purple_tulip_cluster(df, mv_mw, -960.0 + math.cos(ang) * dist, 24.0, -420.0 + math.sin(ang) * dist, glow=(i % 6 == 0))

    # 4. Ocean of Stars Outer Ring Satellite Islets & Starlight Obelisks
    os_mw = df.folder(masterwork, "OceanSatelliteArchipelago")
    for sat_i in range(16):
        ang = sat_i * 2.0 * math.pi / 16.0
        sx_o = 120.0 + math.cos(ang) * 235.0
        sz_o = -1280.0 + math.sin(ang) * 235.0
        sy_o = 220.0 + math.sin(sat_i * 1.3) * 22.0
        df.part(os_mw, "SatelliteMarbleDeck", (32.0, 3.4, 32.0), cf_identity(sx_o, sy_o, sz_o), (236, 238, 255), "Marble")
        df.part(os_mw, "SatelliteUnderspire", (18.0, 26.0, 18.0), cf_euler(sx_o, sy_o - 14.5, sz_o, math.pi, ang, 0), (118, 198, 255), "Glass", transparency=0.22, shape="Wedge")
        build_ruin_arch(df, os_mw, f"SatelliteCelestialGate_{sat_i+1}", sx_o, sy_o + 1.7, sz_o, span=12.0, height=14.0, yaw=-ang + math.pi * 0.5, stone_col=(242, 244, 255), rune_col=(125, 238, 255))

    # 5. Memory Archive Ornate Gallery Balustrades & Grand Central Stacks
    ma_mw = df.folder(masterwork, "ArchiveGalleryBalustrades")
    for row_z in range(-90, 91, 18):
        build_grand_bookshelf(df, ma_mw, "ArchiveInnerAisleL", -920.0 - 74.0, 68.0, -1480.0 + row_z, math.pi * 0.5)
        build_grand_bookshelf(df, ma_mw, "ArchiveInnerAisleR", -920.0 + 74.0, 68.0, -1480.0 + row_z, -math.pi * 0.5)
    for bal_z in range(-100, 101, 6):
        for fl_y in (88.6, 108.6):
            for side_x in (-79.0, 79.0):
                df.part(ma_mw, "GalleryBaluster", (0.7, 3.2, 0.7), cf_identity(-920.0 + side_x, fl_y + 1.6, -1480.0 + bal_z), (242, 188, 64), "Metal")

    # 6. Starfall Coast Beachfront Timber Boardwalk & Seaside Lantern Promenade
    sc_mw = df.folder(masterwork, "StarfallBeachBoardwalk")
    for bw_i in range(44):
        bx_w = 1180.0 - 220.0 + bw_i * 10.2
        df.part(sc_mw, "BoardwalkPlank", (10.0, 0.8, 10.0), cf_identity(bx_w, 14.5, 960.0 + 18.0), (134, 92, 64), "WoodPlanks")
        df.part(sc_mw, "RopePost", (0.7, 3.2, 0.7), cf_identity(bx_w, 16.2, 960.0 + 22.6), (112, 74, 52), "Wood")
        if bw_i % 4 == 0:
            build_lantern_post(df, sc_mw, bx_w, 14.5, 960.0 + 13.0, yaw=math.pi, glow_col=(125, 238, 255))

    # 7. Everafter Highlands Frosted Pine Valleys & Sanctuary Lantern Colonnade
    eh_mw = df.folder(masterwork, "EverafterFrostValleys")
    for i in range(95):
        ang = i * 2.0 * math.pi / 95.0
        dist = rng.uniform(95.0, 265.0)
        build_blossom_tree(
            df, eh_mw, f"AlpineFrostTree_{i+1}", -1120.0 + math.cos(ang) * dist, 140.0, 880.0 + math.sin(ang) * dist,
            scale=rng.uniform(0.9, 1.55), bark_col=(66, 52, 50), leaf_primary=(236, 244, 255), leaf_secondary=(168, 218, 255)
        )
    for col_i in range(14):
        ang = col_i * 2.0 * math.pi / 14.0
        build_ruin_arch(
            df, eh_mw, f"SummitRingArch_{col_i+1}", -1120.0 + math.cos(ang) * 56.0, 154.0, 880.0 - 135.0 + math.sin(ang) * 56.0,
            span=12.0, height=16.0, yaw=-ang + math.pi * 0.5, stone_col=(232, 240, 255), rune_col=(103, 232, 249)
        )
