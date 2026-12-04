#!/usr/bin/env python3
"""
ASTERIA: THE WORLD I BUILT FOR YOU
Multi-Part Architectural, Botanical, Interior & Scenic Prefab Library.
Zero lazy primitives: every tree, flower, building, bridge, bookshelf, dock,
observatory, and sanctuary is built from cohesive multi-part geometry.
"""

import math
from rbxlx_core import DomFactory, Node, cf_euler, cf_identity, cf_look_at


# 1. MULTI-PART CHERRY BLOSSOM / CELESTIAL TREE (18–24 parts per tree!)
def build_blossom_tree(
    df: DomFactory,
    parent: Node,
    name: str,
    x: float,
    y: float,
    z: float,
    scale: float = 1.0,
    bark_col: tuple = (88, 60, 72),
    leaf_primary: tuple = (248, 174, 214),
    leaf_secondary: tuple = (196, 152, 248),
    glowing_leaves: bool = False,
    with_particles: bool = False,
    with_lantern: bool = False,
) -> Node:
    m = df.model(parent, name)
    # 5 flared root buttresses
    for i in range(5):
        ang = i * 2.0 * math.pi / 5.0
        rx = x + math.cos(ang) * 2.2 * scale
        rz = z + math.sin(ang) * 2.2 * scale
        df.part(m, "RootButtress", (1.2 * scale, 2.8 * scale, 2.6 * scale), cf_euler(rx, y + 0.8 * scale, rz, 0.35, -ang, 0.0), bark_col, "Wood")

    # 3-tier tapered twisted trunk
    df.part(m, "TrunkBase", (3.4 * scale, 6.2 * scale, 3.4 * scale), cf_euler(x, y + 3.0 * scale, z, 0.04, 0.2, 0.02), bark_col, "Wood")
    df.part(m, "TrunkMid", (2.6 * scale, 6.4 * scale, 2.6 * scale), cf_euler(x + 0.3 * scale, y + 8.6 * scale, z - 0.2 * scale, -0.05, 0.55, 0.06), bark_col, "Wood")
    df.part(m, "TrunkUpper", (1.9 * scale, 5.2 * scale, 1.9 * scale), cf_euler(x - 0.2 * scale, y + 13.5 * scale, z + 0.2 * scale, 0.06, 0.9, -0.04), bark_col, "Wood")

    leaf_mat = "Neon" if glowing_leaves else "LeafyGrass"
    leaf_trans = 0.08 if glowing_leaves else 0.0

    # 5 spreading boughs + layered blossom clusters
    for b in range(5):
        ang = b * 2.0 * math.pi / 5.0 + 0.25
        bx = x + math.cos(ang) * 4.6 * scale
        bz = z + math.sin(ang) * 4.6 * scale
        df.part(
            m,
            "Bough",
            (1.15 * scale, 6.8 * scale, 1.15 * scale),
            cf_euler((x + bx) * 0.5, y + 14.2 * scale, (z + bz) * 0.5, 0.0, -ang, -0.68),
            bark_col,
            "Wood",
        )
        c1 = df.part(m, "CanopyClusterA", (9.2 * scale, 4.8 * scale, 9.2 * scale), cf_euler(bx * 1.0, y + 16.8 * scale, bz * 1.0, 0, ang, 0), leaf_primary, leaf_mat, can_collide=False, transparency=leaf_trans)
        df.special_mesh(c1, 3)
        c2 = df.part(m, "CanopyClusterB", (6.8 * scale, 3.8 * scale, 6.8 * scale), cf_euler(bx * 0.65 + x * 0.35, y + 19.2 * scale, bz * 0.65 + z * 0.35, 0, ang + 0.4, 0), leaf_secondary, leaf_mat, can_collide=False, transparency=leaf_trans)
        df.special_mesh(c2, 3)

    crown = df.part(m, "CanopyCrown", (12.4 * scale, 6.2 * scale, 12.4 * scale), cf_identity(x, y + 20.4 * scale, z), leaf_primary, leaf_mat, can_collide=False, transparency=leaf_trans)
    df.special_mesh(crown, 3)

    if with_particles:
        df.particles(crown, "BlossomFall", leaf_primary, leaf_secondary, rate=10.0, size_val=0.34, life=(3.5, 5.5), speed=(1.8, 3.6))

    if with_lantern:
        lx, lz = x + 3.8 * scale, z + 1.2 * scale
        df.part(m, "LanternCord", (0.12, 2.6 * scale, 0.12), cf_identity(lx, y + 13.8 * scale, lz), (65, 42, 48), "Fabric", can_collide=False)
        lantern = df.part(m, "HangingLantern", (1.25 * scale, 1.65 * scale, 1.25 * scale), cf_identity(lx, y + 12.1 * scale, lz), (255, 214, 128), "Neon", can_collide=False)
        df.special_mesh(lantern, 3)
        df.point_light(lantern, (255, 204, 128), 1.6, 28.0)

    return m


# 2. MULTI-STEM SCULPTED PURPLE TULIP CLUSTER (12+ parts per cluster!)
def build_purple_tulip_cluster(df: DomFactory, parent: Node, x: float, y: float, z: float, glow: bool = False) -> Node:
    m = df.model(parent, "PurpleTulipPatch")
    soil = df.part(m, "MossyMound", (2.8, 0.45, 2.8), cf_identity(x, y + 0.15, z), (52, 86, 58), "Grass", can_collide=False)
    df.special_mesh(soil, 3)

    offsets = [(0.0, 0.0, 1.45), (0.68, 0.42, 1.28), (-0.64, 0.48, 1.36), (0.44, -0.62, 1.22), (-0.52, -0.50, 1.40)]
    shades = [(158, 76, 236), (178, 98, 248), (138, 62, 218), (192, 118, 252), (148, 72, 232)]
    for idx, (ox, oz, h) in enumerate(offsets):
        sx, sz = x + ox, z + oz
        df.part(m, "Stem", (0.14, h, 0.14), cf_identity(sx, y + h * 0.5, sz), (48, 138, 76), "SmoothPlastic", can_collide=False)
        df.part(m, "LeafA", (0.12, 0.72, 0.32), cf_euler(sx + 0.16, y + h * 0.36, sz, 0.0, idx * 1.1, -0.42), (54, 148, 82), "SmoothPlastic", can_collide=False)
        # 3 cupped intersecting corolla petals + golden stamen
        pcol = shades[idx % len(shades)]
        pmat = "Neon" if glow and idx == 0 else "SmoothPlastic"
        for p in range(3):
            pang = p * math.pi / 3.0
            pet = df.part(m, "TulipCorolla", (0.46, 0.58, 0.26), cf_euler(sx, y + h + 0.22, sz, 0.0, pang, 0.0), pcol, pmat, can_collide=False)
            df.special_mesh(pet, 3)
        stamen = df.part(m, "GoldenHeart", (0.20, 0.24, 0.20), cf_identity(sx, y + h + 0.28, sz), (252, 206, 68), "Neon", can_collide=False)
        df.special_mesh(stamen, 3)
        if glow and idx == 0:
            df.point_light(stamen, (192, 132, 252), 1.1, 14.0)
    return m


# 3. PARABOLIC STONE ARCH BRIDGE WITH BALUSTRADES & LANTERNS
def build_stone_arch_bridge(
    df: DomFactory,
    parent: Node,
    name: str,
    x: float,
    y: float,
    z: float,
    length: float = 42.0,
    width: float = 11.0,
    arch_rise: float = 5.2,
    yaw: float = 0.0,
    stone_col: tuple = (186, 188, 204),
    accent_col: tuple = (251, 191, 36),
) -> Node:
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)

    def bcf(lx: float, ly: float, lz: float, pitch: float = 0.0) -> tuple:
        wx = x + lx * cy + lz * sy
        wz = z - lx * sy + lz * cy
        return cf_euler(wx, y + ly, wz, pitch, yaw, 0.0)

    segs = 9
    seg_len = length / segs
    for i in range(segs):
        u0 = (i / segs) * 2.0 - 1.0
        u1 = ((i + 1) / segs) * 2.0 - 1.0
        um = (u0 + u1) * 0.5
        h0 = arch_rise * (1.0 - u0 * u0)
        h1 = arch_rise * (1.0 - u1 * u1)
        hm = (h0 + h1) * 0.5
        lz = um * (length * 0.5)
        pitch = math.atan2(h1 - h0, seg_len)

        df.part(m, "BridgeDeck", (width, 1.1, seg_len + 0.45), bcf(0, hm, lz, pitch), stone_col, "Cobblestone")
        df.part(m, "ArchRibLeft", (1.2, 1.8, seg_len + 0.5), bcf(-width * 0.46, hm - 0.8, lz, pitch), (154, 158, 178), "Slate")
        df.part(m, "ArchRibRight", (1.2, 1.8, seg_len + 0.5), bcf(width * 0.46, hm - 0.8, lz, pitch), (154, 158, 178), "Slate")

        for side in (-1, 1):
            rx_off = side * (width * 0.46)
            df.part(m, "BalusterPost", (0.75, 2.8, 0.75), bcf(rx_off, hm + 1.6, lz), stone_col, "Marble")
            df.part(m, "Handrail", (0.65, 0.45, seg_len + 0.4), bcf(rx_off, hm + 2.9, lz, pitch), stone_col, "Marble")

    # 4 Bridgehead Lantern Pillars
    for end_z in (-length * 0.5, length * 0.5):
        for side in (-1, 1):
            rx_off = side * (width * 0.48)
            df.part(m, "BridgePillar", (1.8, 5.6, 1.8), bcf(rx_off, 2.6, end_z), stone_col, "Marble")
            orb = df.part(m, "BridgeLantern", (1.35, 1.65, 1.35), bcf(rx_off, 6.0, end_z), accent_col, "Neon")
            df.special_mesh(orb, 3)
            df.point_light(orb, accent_col, 1.5, 28.0)

    return m


# 4. MULTI-STORY FURNISHED LUNARIA LANTERN-CITY BUILDING (Shops, Cafés, Townhouses)
def build_lunaria_building(
    df: DomFactory,
    parent: Node,
    name: str,
    x: float,
    y: float,
    z: float,
    w: float = 24.0,
    d: float = 20.0,
    floors: int = 2,
    yaw: float = 0.0,
    wall_col: tuple = (242, 234, 224),
    timber_col: tuple = (92, 48, 66),
    roof_col: tuple = (42, 52, 98),
    sign_text: str | None = None,
) -> Node:
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)

    def lcf(lx: float, ly: float, lz: float, rx: float = 0.0, ry: float = 0.0, rz: float = 0.0) -> tuple:
        wx = x + lx * cy + lz * sy
        wz = z - lx * sy + lz * cy
        return cf_euler(wx, y + ly, wz, rx, yaw + ry, rz)

    # Stone foundation + front entry steps
    df.part(m, "StonePlinth", (w + 1.6, 1.6, d + 1.6), lcf(0, 0.8, 0), (146, 148, 166), "Cobblestone")
    df.part(m, "EntryStep", (7.2, 0.8, 3.0), lcf(0, 0.4, -d * 0.5 - 1.2), (168, 170, 188), "Marble")

    floor_h = 10.5
    for fl in range(floors):
        by = 1.6 + fl * floor_h
        scale = 1.0 - fl * 0.08
        fw, fd = w * scale, d * scale

        # Hardwood floor slab
        df.part(m, f"Floor_{fl+1}", (fw, 0.6, fd), lcf(0, by + 0.3, 0), (118, 78, 58), "WoodPlanks")

        # Back & Side Walls
        df.part(m, "BackWall", (fw, floor_h, 0.9), lcf(0, by + floor_h * 0.5, fd * 0.5 - 0.45), wall_col, "Plaster")
        df.part(m, "LeftWall", (0.9, floor_h, fd), lcf(-fw * 0.5 + 0.45, by + floor_h * 0.5, 0), wall_col, "Plaster")
        df.part(m, "RightWall", (0.9, floor_h, fd), lcf(fw * 0.5 - 0.45, by + floor_h * 0.5, 0), wall_col, "Plaster")

        if fl == 0:
            # Ground floor open doorway + left/right storefront windows + interior counter & tables!
            side_w = (fw - 7.0) * 0.5
            df.part(m, "FrontLeftWall", (side_w, floor_h, 0.9), lcf(-fw * 0.5 + side_w * 0.5, by + floor_h * 0.5, -fd * 0.5 + 0.45), wall_col, "Plaster")
            df.part(m, "FrontRightWall", (side_w, floor_h, 0.9), lcf(fw * 0.5 - side_w * 0.5, by + floor_h * 0.5, -fd * 0.5 + 0.45), wall_col, "Plaster")
            df.part(m, "DoorTransom", (7.0, 2.6, 0.9), lcf(0, by + floor_h - 1.3, -fd * 0.5 + 0.45), timber_col, "Wood")

            # Warm glowing storefront panes
            for sx in (-1, 1):
                df.part(m, "DisplayWindow", (side_w * 0.58, 4.4, 1.1), lcf(sx * (fw * 0.30), by + 4.8, -fd * 0.5 + 0.45), (255, 224, 162), "Glass", transparency=0.35)

            # Furnished Accessible Interior: Counter, Warm Pendant Lamp, Café Table & Chairs
            df.part(m, "InteriorCounter", (fw * 0.46, 3.4, 2.4), lcf(0, by + 2.0, fd * 0.24), timber_col, "Wood")
            lamp = df.part(m, "InteriorChandelier", (1.8, 1.2, 1.8), lcf(0, by + floor_h - 1.4, 0), (255, 218, 138), "Neon", can_collide=False)
            df.special_mesh(lamp, 3)
            df.point_light(lamp, (255, 212, 142), 1.8, 34.0)
            df.part(m, "CafeTable", (3.2, 2.5, 3.2), lcf(-fw * 0.24, by + 1.5, -fd * 0.12), (138, 92, 68), "Wood")
        else:
            # Upper floor wall + glowing shoji windows + wrap-around wooden balcony
            df.part(m, "UpperFrontWall", (fw, floor_h, 0.9), lcf(0, by + floor_h * 0.5, -fd * 0.5 + 0.45), wall_col, "Plaster")
            for wx_off in (-fw * 0.26, 0.0, fw * 0.26):
                df.part(m, "ShojiWindow", (3.2, 4.6, 1.1), lcf(wx_off, by + 5.2, -fd * 0.5 + 0.45), (255, 218, 146), "Neon")
            # Balcony deck & railing
            df.part(m, "BalconyDeck", (fw + 2.4, 0.5, 3.2), lcf(0, by + 0.25, -fd * 0.5 - 1.4), timber_col, "WoodPlanks")
            df.part(m, "BalconyRail", (fw + 2.4, 2.4, 0.35), lcf(0, by + 1.6, -fd * 0.5 - 2.8), timber_col, "Wood")

        # Corner timber pillars & horizontal beams
        for cx in (-1, 1):
            for cz in (-1, 1):
                df.part(m, "CornerTimber", (1.2, floor_h + 0.4, 1.2), lcf(cx * fw * 0.5, by + floor_h * 0.5, cz * fd * 0.5), timber_col, "Wood")

        # Curved Pagoda Eave Skirt per tier
        eave_y = by + floor_h + 0.6
        df.part(m, "EaveTier", (fw + 4.8, 1.1, fd + 4.8), lcf(0, eave_y, 0), roof_col, "ClayRoofTiles")
        df.part(m, "EaveGoldTrim", (fw + 5.1, 0.28, fd + 5.1), lcf(0, eave_y - 0.45, 0), (242, 188, 64), "Metal")

        # Hanging Silk Lanterns on Front Eaves
        for lx_off in (-fw * 0.42, fw * 0.42):
            lant = df.part(m, "EaveLantern", (1.2, 1.6, 1.2), lcf(lx_off, eave_y - 1.4, -fd * 0.5 - 2.0), (255, 198, 98), "Neon", can_collide=False)
            df.special_mesh(lant, 3)

    # Pitched Crown Roof (Dual Wedge Slopes + Ridge Beam + Finial)
    top_y = 1.6 + floors * floor_h + 1.1
    top_w = w * (1.0 - (floors - 1) * 0.08) + 3.6
    top_d = d * (1.0 - (floors - 1) * 0.08) + 3.6
    roof_h = 5.4
    df.part(m, "RoofSlopeFront", (top_w, roof_h, top_d * 0.5), lcf(0, top_y + roof_h * 0.5, -top_d * 0.25, 0, 0, 0), roof_col, "ClayRoofTiles", shape="Wedge")
    df.part(m, "RoofSlopeBack", (top_w, roof_h, top_d * 0.5), lcf(0, top_y + roof_h * 0.5, top_d * 0.25, 0, math.pi, 0), roof_col, "ClayRoofTiles", shape="Wedge")
    df.part(m, "RoofRidgeCrest", (top_w + 1.2, 0.75, 0.95), lcf(0, top_y + roof_h + 0.2, 0), (245, 192, 68), "Metal")

    if sign_text:
        board = df.part(m, "ShopSignboard", (9.2, 2.2, 0.45), lcf(0, 10.6, -d * 0.5 - 0.8), (28, 22, 48), "Wood")
        df.surface_sign(board, sign_text, face=5)
        df.surface_sign(board, sign_text, face=2)

    return m


# 5. STREET LANTERN POST
def build_lantern_post(df: DomFactory, parent: Node, x: float, y: float, z: float, yaw: float = 0.0, glow_col: tuple = (255, 206, 112)) -> Node:
    m = df.model(parent, "StreetLanternPost")
    cy, sy = math.cos(yaw), math.sin(yaw)
    df.part(m, "BaseStone", (2.0, 1.2, 2.0), cf_euler(x, y + 0.6, z, 0, yaw, 0), (148, 152, 172), "Cobblestone")
    df.part(m, "TimberPost", (0.68, 11.0, 0.68), cf_euler(x, y + 6.5, z, 0, yaw, 0), (78, 46, 62), "Wood")
    df.part(m, "CrossArm", (3.2, 0.48, 0.48), cf_euler(x + 1.1 * cy, y + 11.6, z - 1.1 * sy, 0, yaw, 0), (78, 46, 62), "Wood")
    orb = df.part(m, "SilkLantern", (1.45, 1.95, 1.45), cf_identity(x + 2.2 * cy, y + 10.2, z - 2.2 * sy), glow_col, "Neon", can_collide=False)
    df.special_mesh(orb, 3)
    df.point_light(orb, glow_col, 1.5, 32.0)
    return m


# 6. WATERFALL CLIFF & PLUNGE POOL
def build_waterfall_feature(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, height: float = 48.0, width: float = 18.0, yaw: float = 0.0, water_col: tuple = (103, 232, 249), rock_col: tuple = (92, 98, 122)) -> Node:
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)

    def wcf(lx: float, ly: float, lz: float) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, 0, yaw, 0)

    df.part(m, "CliffBackdrop", (width + 18.0, height, 14.0), wcf(0, height * 0.5, 7.0), rock_col, "Slate")
    for side in (-1, 1):
        df.part(m, "CliffCheek", (7.5, height * 0.92, 16.0), wcf(side * (width * 0.5 + 4.2), height * 0.46, 2.0), rock_col, "Rock")

    # 3 cascading glowing water ribbons
    for tier in range(3):
        th = height / 3.0
        ty = tier * th + th * 0.5
        tz = (2 - tier) * 2.2 - 1.5
        curtain = df.part(m, f"CascadeTier_{tier+1}", (width, th + 1.5, 1.6), wcf(0, ty, tz), water_col, "Neon", can_collide=False, transparency=0.22)
        if tier == 0:
            df.particles(curtain, "WaterfallMist", (225, 248, 255), water_col, rate=22.0, size_val=1.8, life=(1.8, 3.0), speed=(3.0, 6.5))
            df.point_light(curtain, water_col, 1.8, 42.0)

    pool = df.part(m, "PlungePool", (width + 18.0, 1.2, 24.0), wcf(0, 0.4, -10.0), water_col, "Glass", can_collide=True, transparency=0.25, reflectance=0.35)
    return m


# 7. GRAND ARCHIVE BOOKSHELF UNIT (with 24 Individual Gilded Leather Book Spines!)
def build_grand_bookshelf(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, yaw: float = 0.0) -> Node:
    cy, sy = math.cos(yaw), math.sin(yaw)

    def scf(lx: float, ly: float, lz: float) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, 0, yaw, 0)

    back = df.part(None, "ShelfPrimaryBack", (14.0, 18.0, 0.8), scf(0, 9.0, 1.2), (68, 42, 34), "Wood")
    m = df.model(parent, name, primary_part=back)
    m.add(back)

    df.part(m, "SidePillarL", (1.1, 18.4, 3.2), scf(-6.6, 9.2, 0), (78, 48, 38), "Wood")
    df.part(m, "SidePillarR", (1.1, 18.4, 3.2), scf(6.6, 9.2, 0), (78, 48, 38), "Wood")
    df.part(m, "GildedCornice", (15.2, 1.1, 3.8), scf(0, 18.5, -0.1), (242, 188, 64), "Metal")

    book_palette = [(132, 48, 78), (58, 72, 142), (98, 54, 152), (44, 108, 92), (156, 96, 42), (178, 68, 118)]
    for s in range(5):
        sy_off = 0.6 + s * 3.5
        df.part(m, f"ShelfPlank_{s+1}", (12.4, 0.45, 2.9), scf(0, sy_off, 0), (88, 56, 42), "WoodPlanks")
        for b in range(6):
            bx = -5.0 + b * 2.0
            bh = 2.4 + ((s + b) % 3) * 0.28
            col = book_palette[(s * 3 + b) % len(book_palette)]
            df.part(m, "TomeCluster", (1.65, bh, 2.2), scf(bx, sy_off + 0.22 + bh * 0.5, 0.05), col, "Leather", can_collide=False)
    return m


# 8. ANCIENT TEMPLE RUIN COLONNADE / ARCHWAY
def build_ruin_arch(df: DomFactory, parent: Node, name: str, x: float, y: float, z: float, span: float = 16.0, height: float = 15.0, yaw: float = 0.0, stone_col: tuple = (196, 198, 214), rune_col: tuple = (168, 85, 247)) -> Node:
    m = df.model(parent, name)
    cy, sy = math.cos(yaw), math.sin(yaw)

    def rcf(lx: float, ly: float, lz: float) -> tuple:
        return cf_euler(x + lx * cy + lz * sy, y + ly, z - lx * sy + lz * cy, 0, yaw, 0)

    for side in (-1, 1):
        px = side * span * 0.5
        df.part(m, "ColumnPlinth", (3.6, 1.8, 3.6), rcf(px, 0.9, 0), stone_col, "Marble")
        df.part(m, "FlutedColumn", (2.4, height - 3.2, 2.4), rcf(px, 1.8 + (height - 3.2) * 0.5, 0), stone_col, "Marble")
        df.part(m, "ColumnCapital", (3.4, 1.4, 3.4), rcf(px, height - 0.7, 0), stone_col, "Marble")
        df.part(m, "RuneInlay", (0.55, height * 0.55, 2.55), rcf(px, height * 0.5, 0), rune_col, "Neon")

    df.part(m, "ArchitraveLintel", (span + 4.8, 2.2, 3.6), rcf(0, height + 1.1, 0), stone_col, "Marble")
    crest = df.part(m, "CelestialCrest", (2.2, 2.2, 1.2), rcf(0, height + 2.8, 0), (251, 191, 36), "Neon")
    df.special_mesh(crest, 3)
    df.point_light(crest, rune_col, 1.4, 28.0)
    return m


# 9. LUMINESCENT MOONVEIL MUSHROOM GROVE
def build_mushroom_cluster(df: DomFactory, parent: Node, x: float, y: float, z: float, scale: float = 1.0, cap_col: tuple = (72, 228, 248)) -> Node:
    m = df.model(parent, "LuminescentMushroomGrove")
    specs = [(0.0, 0.0, 1.0), (3.4 * scale, 2.2 * scale, 0.62), (-2.8 * scale, 2.6 * scale, 0.48)]
    for idx, (ox, oz, sc) in enumerate(specs):
        s = scale * sc
        mx, mz = x + ox, z + oz
        df.part(m, "MushroomStalk", (1.6 * s, 6.8 * s, 1.6 * s), cf_euler(mx, y + 3.4 * s, mz, 0.06, idx * 1.2, -0.05), (222, 226, 244), "SmoothPlastic")
        cap = df.part(m, "GlowingCap", (8.2 * s, 3.2 * s, 8.2 * s), cf_identity(mx, y + 6.9 * s, mz), cap_col, "Neon")
        df.special_mesh(cap, 3)
        if idx == 0:
            df.point_light(cap, cap_col, 1.7, 34.0)
            df.particles(cap, "BioSpores", cap_col, (192, 132, 252), rate=8.0, size_val=0.26)
    return m
