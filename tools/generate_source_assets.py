#!/usr/bin/env python3
"""
ASTERIA: THE WORLD I BUILT FOR YOU
Original Source Asset Generator (Deliverable B):
- 12 Multi-Part Wavefront .OBJ + .MTL 3D Source Meshes (assets/models/)
- 16 Seamless 512x512 RGBA .PNG Textures & Sprites (assets/textures/)
- 18 Original Polyphonic Synthesized .WAV Music & SFX Files (assets/audio/)
"""

import math
import os
import struct
import wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
MODELS_DIR = ROOT / "assets" / "models"
TEX_DIR = ROOT / "assets" / "textures"
AUDIO_DIR = ROOT / "assets" / "audio"

MODELS_DIR.mkdir(parents=True, exist_ok=True)
TEX_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)


# ==============================================================================
# 1. PROCEDURAL WAVEFRONT .OBJ + .MTL BUILDER
# ==============================================================================
class ObjBuilder:
    def __init__(self, name: str):
        self.name = name
        self.verts = []
        self.norms = []
        self.uvs = []
        self.groups = {}  # mat_name -> list of faces
        self.materials = {}  # mat_name -> (r, g, b, spec)

    def add_material(self, mat_name: str, rgb: tuple, spec: float = 0.35):
        self.materials[mat_name] = (rgb[0], rgb[1], rgb[2], spec)
        if mat_name not in self.groups:
            self.groups[mat_name] = []

    def add_box(self, mat: str, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        base = len(self.verts) + 1
        corners = [
            (cx - hx, cy - hy, cz - hz),
            (cx + hx, cy - hy, cz - hz),
            (cx + hx, cy + hy, cz - hz),
            (cx - hx, cy + hy, cz - hz),
            (cx - hx, cy - hy, cz + hz),
            (cx + hx, cy - hy, cz + hz),
            (cx + hx, cy + hy, cz + hz),
            (cx - hx, cy + hy, cz + hz),
        ]
        self.verts.extend(corners)
        quads = [
            (4, 5, 6, 7),
            (1, 0, 3, 2),
            (0, 4, 7, 3),
            (5, 1, 2, 6),
            (3, 7, 6, 2),
            (0, 1, 5, 4),
        ]
        for a, b, c, d in quads:
            self.groups[mat].append((base + a, base + b, base + c))
            self.groups[mat].append((base + a, base + c, base + d))

    def add_frustum(
        self,
        mat: str,
        cx: float,
        y0: float,
        cz: float,
        r0: float,
        r1: float,
        height: float,
        segs: int = 16,
        twist: float = 0.0,
    ):
        base = len(self.verts) + 1
        y1 = y0 + height
        for i in range(segs):
            ang0 = 2.0 * math.pi * i / segs
            ang1 = ang0 + twist
            self.verts.append((cx + math.cos(ang0) * r0, y0, cz + math.sin(ang0) * r0))
            self.verts.append((cx + math.cos(ang1) * r1, y1, cz + math.sin(ang1) * r1))
        bot_center = len(self.verts) + 1
        self.verts.append((cx, y0, cz))
        top_center = len(self.verts) + 1
        self.verts.append((cx, y1, cz))

        for i in range(segs):
            nxt = (i + 1) % segs
            b0 = base + i * 2
            t0 = b0 + 1
            b1 = base + nxt * 2
            t1 = b1 + 1
            self.groups[mat].append((b0, b1, t1))
            self.groups[mat].append((b0, t1, t0))
            if r0 > 0.001:
                self.groups[mat].append((bot_center, b1, b0))
            if r1 > 0.001:
                self.groups[mat].append((top_center, t0, t1))

    def add_sphere(self, mat: str, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, rings: int = 10, segs: int = 16):
        base = len(self.verts) + 1
        for r in range(rings + 1):
            phi = math.pi * r / rings
            y = cy + math.cos(phi) * ry
            sin_p = math.sin(phi)
            for s in range(segs):
                theta = 2.0 * math.pi * s / segs
                x = cx + sin_p * math.cos(theta) * rx
                z = cz + sin_p * math.sin(theta) * rz
                self.verts.append((x, y, z))
        for r in range(rings):
            for s in range(segs):
                nxt = (s + 1) % segs
                i0 = base + r * segs + s
                i1 = base + r * segs + nxt
                i2 = base + (r + 1) * segs + nxt
                i3 = base + (r + 1) * segs + s
                self.groups[mat].append((i0, i1, i2))
                self.groups[mat].append((i0, i2, i3))

    def add_torus(self, mat: str, cx: float, cy: float, cz: float, major_r: float, minor_r: float, tilt_x: float = 0.0, tilt_z: float = 0.0, segs: int = 24, sides: int = 10):
        base = len(self.verts) + 1
        cx_cos, cx_sin = math.cos(tilt_x), math.sin(tilt_x)
        cz_cos, cz_sin = math.cos(tilt_z), math.sin(tilt_z)
        for i in range(segs):
            u = 2.0 * math.pi * i / segs
            cu, su = math.cos(u), math.sin(u)
            for j in range(sides):
                v = 2.0 * math.pi * j / sides
                cv, sv = math.cos(v), math.sin(v)
                px = (major_r + minor_r * cv) * cu
                py = minor_r * sv
                pz = (major_r + minor_r * cv) * su
                # rotate X then Z
                py1, pz1 = py * cx_cos - pz * cx_sin, py * cx_sin + pz * cx_cos
                px2, py2 = px * cz_cos - py1 * cz_sin, px * cz_sin + py1 * cz_cos
                self.verts.append((cx + px2, cy + py2, cz + pz1))
        for i in range(segs):
            ni = (i + 1) % segs
            for j in range(sides):
                nj = (j + 1) % sides
                a = base + i * sides + j
                b = base + ni * sides + j
                c = base + ni * sides + nj
                d = base + i * sides + nj
                self.groups[mat].append((a, b, c))
                self.groups[mat].append((a, c, d))

    def save(self):
        mtl_path = MODELS_DIR / f"{self.name}.mtl"
        obj_path = MODELS_DIR / f"{self.name}.obj"
        with open(mtl_path, "w", encoding="utf-8") as mf:
            mf.write(f"# Asteria Original Source Material Library: {self.name}\n")
            for mname, (r, g, b, spec) in self.materials.items():
                mf.write(f"\nnewmtl {mname}\n")
                mf.write(f"Ka {r*0.35:.4f} {g*0.35:.4f} {b*0.35:.4f}\n")
                mf.write(f"Kd {r:.4f} {g:.4f} {b:.4f}\n")
                mf.write(f"Ks {spec:.4f} {spec:.4f} {spec:.4f}\n")
                mf.write("Ns 64.0\nd 1.0\nillum 2\n")

        with open(obj_path, "w", encoding="utf-8") as of:
            of.write(f"# Asteria Original 3D Source Model: {self.name}\n")
            of.write(f"mtllib {self.name}.mtl\n")
            of.write(f"o {self.name}\n")
            for vx, vy, vz in self.verts:
                of.write(f"v {vx:.4f} {vy:.4f} {vz:.4f}\n")
            for mname, tris in self.groups.items():
                if not tris:
                    continue
                of.write(f"g {self.name}_{mname}\nusemtl {mname}\n")
                for a, b, c in tris:
                    of.write(f"f {a} {b} {c}\n")


def build_all_source_models():
    # 1. Tree of First Meeting
    m = ObjBuilder("TreeOfFirstMeeting")
    m.add_material("HeartwoodBark", (0.36, 0.24, 0.29))
    m.add_material("SakuraCanopy", (0.96, 0.68, 0.84), 0.5)
    m.add_material("LavenderBlossom", (0.78, 0.58, 0.96), 0.6)
    for i in range(6):
        ang = i * math.pi / 3.0
        m.add_frustum("HeartwoodBark", math.cos(ang) * 2.2, 0.0, math.sin(ang) * 2.2, 1.1, 0.45, 2.4, 10)
    m.add_frustum("HeartwoodBark", 0, 0, 0, 2.4, 1.5, 9.0, 18, 0.35)
    for i in range(5):
        ang = i * 2.0 * math.pi / 5.0
        bx, bz = math.cos(ang) * 3.8, math.sin(ang) * 3.8
        m.add_frustum("HeartwoodBark", bx * 0.45, 8.2, bz * 0.45, 0.85, 0.38, 4.8, 12, 0.2)
        m.add_sphere("SakuraCanopy", bx * 1.15, 13.8, bz * 1.15, 4.6, 2.8, 4.6, 10, 16)
        m.add_sphere("LavenderBlossom", bx * 0.8, 15.2, bz * 0.8, 3.4, 2.2, 3.4, 8, 14)
    m.add_sphere("SakuraCanopy", 0, 16.5, 0, 6.2, 3.5, 6.2, 12, 18)
    m.save()

    # 2. Purple Tulip Cluster
    m = ObjBuilder("PurpleTulipCluster")
    m.add_material("StemEmerald", (0.20, 0.54, 0.32))
    m.add_material("RoyalVioletPetal", (0.62, 0.30, 0.90), 0.55)
    m.add_material("GoldStamen", (0.98, 0.78, 0.22), 0.8)
    offsets = [(0, 0), (0.35, 0.25), (-0.32, 0.28), (0.18, -0.34), (-0.25, -0.22)]
    for idx, (ox, oz) in enumerate(offsets):
        h = 1.05 + (idx % 3) * 0.14
        m.add_frustum("StemEmerald", ox, 0, oz, 0.04, 0.03, h, 8)
        m.add_box("StemEmerald", ox + 0.08, h * 0.38, oz, 0.18, 0.42, 0.04)
        m.add_sphere("GoldStamen", ox, h + 0.08, oz, 0.05, 0.08, 0.05, 6, 8)
        for p in range(6):
            pang = p * math.pi / 3.0
            m.add_sphere("RoyalVioletPetal", ox + math.cos(pang) * 0.08, h + 0.12, oz + math.sin(pang) * 0.08, 0.07, 0.18, 0.07, 7, 10)
    m.save()

    # 3. Lunaria Pagoda Tower
    m = ObjBuilder("LunariaPagodaTower")
    m.add_material("StonePlinth", (0.64, 0.64, 0.72))
    m.add_material("CrimsonTimber", (0.52, 0.18, 0.28))
    m.add_material("PlasterWall", (0.95, 0.92, 0.88))
    m.add_material("IndigoRoofTile", (0.16, 0.20, 0.38), 0.6)
    m.add_material("StardustSpire", (0.96, 0.78, 0.26), 0.9)
    m.add_box("StonePlinth", 0, 1.0, 0, 12.0, 2.0, 12.0)
    for tier in range(3):
        by = 2.0 + tier * 5.2
        scale = 1.0 - tier * 0.18
        w = 9.0 * scale
        m.add_box("PlasterWall", 0, by + 2.1, 0, w, 4.2, w)
        for cx in (-1, 1):
            for cz in (-1, 1):
                m.add_frustum("CrimsonTimber", cx * w * 0.5, by, cz * w * 0.5, 0.32, 0.28, 4.2, 10)
        m.add_frustum("IndigoRoofTile", 0, by + 4.1, 0, w * 0.88, w * 0.32, 1.6, 4, math.pi / 4.0)
    m.add_frustum("StardustSpire", 0, 17.6, 0, 0.45, 0.06, 4.2, 12)
    m.save()

    # 4. Celestial Lantern Post
    m = ObjBuilder("CelestialLanternPost")
    m.add_material("CarvedCedar", (0.28, 0.18, 0.24))
    m.add_material("GildedCap", (0.94, 0.75, 0.24), 0.8)
    m.add_material("WarmLanternSilk", (1.0, 0.84, 0.48), 0.9)
    m.add_frustum("CarvedCedar", 0, 0, 0, 0.35, 0.22, 0.6, 12)
    m.add_frustum("CarvedCedar", 0, 0.6, 0, 0.16, 0.13, 4.2, 12)
    m.add_box("CarvedCedar", 0.55, 4.6, 0, 1.4, 0.16, 0.16)
    m.add_sphere("WarmLanternSilk", 1.05, 4.0, 0, 0.36, 0.48, 0.36, 10, 14)
    m.add_frustum("GildedCap", 1.05, 4.42, 0, 0.44, 0.08, 0.24, 8)
    m.save()

    # 5. Moonveil Luminescent Mushroom
    m = ObjBuilder("MoonveilLuminescentMushroom")
    m.add_material("IvoryStalk", (0.82, 0.84, 0.94))
    m.add_material("BioluminescentCap", (0.24, 0.88, 0.96), 0.85)
    m.add_frustum("IvoryStalk", 0, 0, 0, 0.55, 0.32, 3.4, 14, 0.2)
    m.add_frustum("BioluminescentCap", 0, 3.1, 0, 2.4, 0.4, 1.35, 20)
    m.add_sphere("BioluminescentCap", 0, 4.2, 0, 0.9, 0.45, 0.9, 8, 16)
    m.save()

    # 6. Astrolabe Observatory Ring
    m = ObjBuilder("AstrolabeObservatoryRing")
    m.add_material("MarblePedestal", (0.90, 0.92, 0.98))
    m.add_material("CelestialBrass", (0.94, 0.76, 0.28), 0.9)
    m.add_material("StarCore", (0.45, 0.92, 1.0), 1.0)
    m.add_frustum("MarblePedestal", 0, 0, 0, 2.2, 1.5, 2.2, 16)
    m.add_torus("CelestialBrass", 0, 6.0, 0, 3.6, 0.18, 0.35, 0.15, 28, 12)
    m.add_torus("CelestialBrass", 0, 6.0, 0, 2.8, 0.15, -0.55, 0.45, 26, 10)
    m.add_torus("CelestialBrass", 0, 6.0, 0, 2.0, 0.12, 0.85, -0.35, 24, 10)
    m.add_sphere("StarCore", 0, 6.0, 0, 0.65, 0.65, 0.65, 10, 16)
    m.save()

    # 7. Archive Grand Bookshelf
    m = ObjBuilder("ArchiveGrandBookshelf")
    m.add_material("AgedWalnut", (0.30, 0.19, 0.14))
    m.add_material("GildedTrim", (0.92, 0.74, 0.24), 0.8)
    m.add_material("RoyalBookSpines", (0.48, 0.24, 0.72))
    m.add_box("AgedWalnut", 0, 4.5, -0.55, 5.2, 9.0, 0.18)
    m.add_box("AgedWalnut", -2.5, 4.5, 0, 0.22, 9.0, 1.2)
    m.add_box("AgedWalnut", 2.5, 4.5, 0, 0.22, 9.0, 1.2)
    m.add_box("GildedTrim", 0, 9.1, 0.05, 5.5, 0.35, 1.35)
    for s in range(6):
        sy = 0.3 + s * 1.45
        m.add_box("AgedWalnut", 0, sy, 0, 4.8, 0.14, 1.15)
        if s < 5:
            for b in range(12):
                bx = -2.1 + b * 0.38
                bh = 0.95 + (b % 3) * 0.12
                m.add_box("RoyalBookSpines", bx, sy + 0.07 + bh * 0.5, 0.05, 0.30, bh, 0.82)
    m.save()

    # 8. Starfall Lighthouse
    m = ObjBuilder("StarfallLighthouse")
    m.add_material("WhitewashedStone", (0.94, 0.95, 0.98))
    m.add_material("NavyBand", (0.14, 0.22, 0.44))
    m.add_material("BeaconCrystal", (1.0, 0.90, 0.45), 1.0)
    m.add_frustum("WhitewashedStone", 0, 0, 0, 4.2, 3.1, 10.0, 16)
    m.add_frustum("NavyBand", 0, 10.0, 0, 3.1, 2.5, 6.0, 16)
    m.add_frustum("WhitewashedStone", 0, 16.0, 0, 2.5, 2.1, 6.0, 16)
    m.add_frustum("NavyBand", 0, 22.0, 0, 2.8, 2.8, 0.6, 16)
    m.add_frustum("BeaconCrystal", 0, 22.6, 0, 1.7, 1.7, 3.2, 14)
    m.add_frustum("NavyBand", 0, 25.8, 0, 2.3, 0.15, 2.6, 16)
    m.save()

    # 9. Everafter Sanctuary Gate
    m = ObjBuilder("EverafterSanctuaryGate")
    m.add_material("GlacialMarble", (0.86, 0.92, 0.99), 0.7)
    m.add_material("FrostSapphire", (0.35, 0.78, 0.98), 0.95)
    m.add_frustum("GlacialMarble", -4.2, 0, 0, 0.85, 0.68, 9.5, 12)
    m.add_frustum("GlacialMarble", 4.2, 0, 0, 0.85, 0.68, 9.5, 12)
    m.add_box("GlacialMarble", 0, 9.8, 0, 11.4, 0.85, 1.1)
    m.add_box("GlacialMarble", 0, 8.2, 0, 9.4, 0.55, 0.8)
    m.add_sphere("FrostSapphire", 0, 11.0, 0, 0.75, 1.25, 0.45, 8, 12)
    m.save()

    # 10. Astral Lumina Stag Reference
    m = ObjBuilder("AstralLuminaStag_Reference")
    m.add_material("PearlCoat", (0.94, 0.95, 1.0), 0.6)
    m.add_material("ConstellationAntler", (0.98, 0.80, 0.30), 0.95)
    m.add_material("TwilightSaddle", (0.36, 0.20, 0.58))
    m.add_sphere("PearlCoat", 0, 2.6, 0, 0.85, 0.78, 1.85, 10, 16)
    m.add_box("TwilightSaddle", 0, 3.25, -0.1, 1.1, 0.35, 1.2)
    for lx in (-0.52, 0.52):
        for lz in (-1.15, 1.15):
            m.add_frustum("PearlCoat", lx, 0, lz, 0.14, 0.22, 2.4, 10)
    m.add_frustum("PearlCoat", 0, 2.9, 1.45, 0.42, 0.28, 1.45, 12)
    m.add_sphere("PearlCoat", 0, 4.45, 1.85, 0.34, 0.32, 0.58, 8, 12)
    for side in (-1, 1):
        m.add_frustum("ConstellationAntler", side * 0.25, 4.7, 1.75, 0.07, 0.03, 1.35, 8)
        m.add_frustum("ConstellationAntler", side * 0.52, 5.2, 1.65, 0.05, 0.02, 0.85, 8)
    m.save()

    # 11. Hatsuki Anime Companion Reference
    m = ObjBuilder("Hatsuki_AnimeCompanion_Reference")
    m.add_material("PorcelainSkin", (0.99, 0.89, 0.84))
    m.add_material("SilverLavenderHair", (0.86, 0.82, 0.98), 0.5)
    m.add_material("StarweaverCoat", (0.24, 0.18, 0.44))
    m.add_material("GoldRibbon", (0.96, 0.78, 0.25), 0.85)
    m.add_sphere("PorcelainSkin", 0, 4.55, 0, 0.52, 0.54, 0.50, 10, 16)
    m.add_sphere("SilverLavenderHair", 0, 4.72, -0.06, 0.58, 0.56, 0.58, 10, 16)
    m.add_frustum("SilverLavenderHair", -0.45, 3.3, -0.18, 0.12, 0.22, 1.35, 10)
    m.add_frustum("SilverLavenderHair", 0.45, 3.3, -0.18, 0.12, 0.22, 1.35, 10)
    m.add_frustum("StarweaverCoat", 0, 2.0, 0, 0.88, 0.48, 2.05, 14)
    m.add_box("GoldRibbon", 0, 3.85, 0.38, 0.32, 0.22, 0.12)
    for sx in (-0.24, 0.24):
        m.add_frustum("PorcelainSkin", sx, 0, 0, 0.14, 0.18, 2.0, 10)
    m.save()

    # 12. Room of Us Writing Desk
    m = ObjBuilder("RoomOfUs_WritingDesk")
    m.add_material("Rosewood", (0.34, 0.20, 0.24), 0.5)
    m.add_material("GildedInlay", (0.96, 0.78, 0.26), 0.9)
    m.add_material("ParchmentFolio", (0.99, 0.96, 0.89))
    m.add_box("Rosewood", 0, 2.4, 0, 4.6, 0.22, 2.5)
    for lx in (-2.05, 2.05):
        for lz in (-1.0, 1.0):
            m.add_frustum("Rosewood", lx, 0, lz, 0.11, 0.16, 2.4, 10)
    m.add_box("Rosewood", 0, 2.95, -0.88, 4.4, 0.9, 0.65)
    m.add_box("GildedInlay", 1.35, 2.15, 0.95, 1.1, 0.26, 0.55)  # Secret compartment drawer
    m.add_box("ParchmentFolio", 0, 2.54, 0.25, 1.25, 0.06, 0.92)
    m.save()


# ==============================================================================
# 2. SEAMLESS 512x512 RGBA TEXTURE & SPRITE GENERATOR
# ==============================================================================
def generate_all_textures():
    rng = np.random.default_rng(20240225)
    y, x = np.mgrid[0:512, 0:512]
    nx = x / 512.0 * 2.0 * np.pi
    ny = y / 512.0 * 2.0 * np.pi

    # 1. StarrySanctuaryCeiling.png
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    neb = 0.5 + 0.5 * np.sin(nx * 2 + np.cos(ny * 3))
    arr[..., 0] = (14 + neb * 42).astype(np.uint8)
    arr[..., 1] = (16 + neb * 28).astype(np.uint8)
    arr[..., 2] = (42 + neb * 78).astype(np.uint8)
    arr[..., 3] = 255
    img = Image.fromarray(arr, "RGBA")
    drw = ImageDraw.Draw(img)
    for _ in range(280):
        sx, sy = int(rng.integers(4, 508)), int(rng.integers(4, 508))
        rad = int(rng.choice([1, 1, 2, 3]))
        col = (255, 244, 212, 255) if rng.random() > 0.3 else (145, 232, 255, 255)
        drw.ellipse((sx - rad, sy - rad, sx + rad, sy + rad), fill=col)
    img.save(TEX_DIR / "StarrySanctuaryCeiling.png")

    # 2. SakuraPetalCluster.png
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    drw = ImageDraw.Draw(img)
    for i in range(5):
        ang = i * 2 * math.pi / 5.0
        px = 256 + math.cos(ang) * 115
        py = 256 + math.sin(ang) * 115
        drw.ellipse((px - 78, py - 95, px + 78, py + 95), fill=(249, 175, 216, 235), outline=(255, 224, 242, 255), width=4)
    drw.ellipse((216, 216, 296, 296), fill=(252, 211, 77, 255))
    img.filter(ImageFilter.GaussianBlur(1.2)).save(TEX_DIR / "SakuraPetalCluster.png")

    # 3. PurpleTulipAlbedo.png
    grad = np.clip((512 - y) / 512.0, 0, 1)
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = (92 + grad * 98 + 12 * np.sin(nx * 8)).astype(np.uint8)
    arr[..., 1] = (38 + grad * 56).astype(np.uint8)
    arr[..., 2] = (158 + grad * 88).astype(np.uint8)
    arr[..., 3] = 255
    Image.fromarray(arr, "RGBA").save(TEX_DIR / "PurpleTulipAlbedo.png")

    # 4. LunariaPaperLanternGlow.png
    ribs = 0.85 + 0.15 * np.cos(ny * 12)
    warmth = np.exp(-((y - 256.0) ** 2) / (2 * 165.0 ** 2))
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = np.clip(255 * ribs, 0, 255).astype(np.uint8)
    arr[..., 1] = np.clip((165 + 75 * warmth) * ribs, 0, 255).astype(np.uint8)
    arr[..., 2] = np.clip((72 + 95 * warmth) * ribs, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    Image.fromarray(arr, "RGBA").save(TEX_DIR / "LunariaPaperLanternGlow.png")

    # 5. MoonveilBioluminescentVein.png
    veins = np.abs(np.sin(nx * 4 + np.sin(ny * 3))) < 0.14
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = np.where(veins, 95, 22).astype(np.uint8)
    arr[..., 1] = np.where(veins, 238, 44).astype(np.uint8)
    arr[..., 2] = np.where(veins, 252, 76).astype(np.uint8)
    arr[..., 3] = 255
    Image.fromarray(arr, "RGBA").filter(ImageFilter.GaussianBlur(1.5)).save(TEX_DIR / "MoonveilBioluminescentVein.png")

    # 6. CelestialConstellationMap.png
    img = Image.new("RGBA", (512, 512), (12, 16, 38, 255))
    drw = ImageDraw.Draw(img)
    pts = [(75, 390), (155, 290), (245, 320), (310, 210), (220, 130), (385, 145), (430, 260), (410, 90)]
    for i in range(len(pts) - 1):
        drw.line([pts[i], pts[i + 1]], fill=(251, 191, 36, 175), width=3)
    for px, py in pts:
        drw.ellipse((px - 7, py - 7, px + 7, py + 7), fill=(255, 245, 200, 255), outline=(103, 232, 249, 255), width=2)
    img.save(TEX_DIR / "CelestialConstellationMap.png")

    # 7. ArchiveGildedLeatherSpines.png
    img = Image.new("RGBA", (512, 512), (42, 26, 22, 255))
    drw = ImageDraw.Draw(img)
    palette = [(112, 42, 68, 255), (48, 56, 112, 255), (76, 44, 118, 255), (36, 84, 72, 255), (124, 76, 36, 255)]
    cx = 0
    idx = 0
    while cx < 512:
        bw = 32 + (idx % 4) * 8
        col = palette[idx % len(palette)]
        drw.rectangle((cx, 8, cx + bw - 3, 504), fill=col, outline=(28, 16, 14, 255), width=2)
        drw.rectangle((cx + 4, 58, cx + bw - 7, 68), fill=(244, 196, 68, 255))
        drw.rectangle((cx + 4, 432, cx + bw - 7, 442), fill=(244, 196, 68, 255))
        cx += bw
        idx += 1
    img.save(TEX_DIR / "ArchiveGildedLeatherSpines.png")

    # 8. StarlightMarbleTile.png
    swirl = 0.5 + 0.5 * np.sin(nx * 2 + 1.8 * np.sin(ny * 2))
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = (218 + swirl * 32).astype(np.uint8)
    arr[..., 1] = (222 + swirl * 28).astype(np.uint8)
    arr[..., 2] = (238 + swirl * 16).astype(np.uint8)
    arr[..., 3] = 255
    img = Image.fromarray(arr, "RGBA")
    drw = ImageDraw.Draw(img)
    drw.rectangle((2, 2, 509, 509), outline=(232, 194, 98, 210), width=4)
    img.save(TEX_DIR / "StarlightMarbleTile.png")

    # 9-16: Additional crisp icons, water caustics, aurora gradient, wax seal, rug, emblem
    # 9. EverafterGlacialRune.png
    img = Image.new("RGBA", (512, 512), (210, 235, 252, 255))
    drw = ImageDraw.Draw(img)
    drw.regular_polygon((256, 256, 185), 6, outline=(56, 189, 248, 255), width=8)
    drw.regular_polygon((256, 256, 115), 6, rotation=30, outline=(147, 197, 253, 255), width=6)
    img.save(TEX_DIR / "EverafterGlacialRune.png")

    # 10. AnniversaryWaxSeal_02252024.png
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    drw = ImageDraw.Draw(img)
    drw.ellipse((46, 46, 466, 466), fill=(126, 58, 196, 255), outline=(251, 191, 36, 255), width=14)
    drw.ellipse((86, 86, 426, 426), outline=(251, 191, 36, 220), width=5)
    drw.regular_polygon((256, 256, 108), 8, outline=(255, 236, 179, 255), width=6)
    img.save(TEX_DIR / "AnniversaryWaxSeal_02252024.png")

    # 11. CompassRoseCrest.png
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    drw = ImageDraw.Draw(img)
    drw.polygon([(256, 24), (296, 216), (488, 256), (296, 296), (256, 488), (216, 296), (24, 256), (216, 216)], fill=(251, 191, 36, 255))
    drw.ellipse((212, 212, 300, 300), fill=(244, 114, 182, 255))
    img.save(TEX_DIR / "CompassRoseCrest.png")

    # 12. StardustSparkleSprite.png
    rad = np.sqrt((x - 256.0) ** 2 + (y - 256.0) ** 2)
    glow = np.clip(np.exp(-rad / 52.0), 0, 1)
    cross = np.clip(np.exp(-np.abs(x - 256.0) / 8.0) * np.exp(-rad / 160.0) + np.exp(-np.abs(y - 256.0) / 8.0) * np.exp(-rad / 160.0), 0, 1)
    alpha = np.clip((glow + cross) * 255, 0, 255).astype(np.uint8)
    arr = np.full((512, 512, 4), 255, dtype=np.uint8)
    arr[..., 2] = 215
    arr[..., 3] = alpha
    Image.fromarray(arr, "RGBA").save(TEX_DIR / "StardustSparkleSprite.png")

    # 13. CottageWovenRugPattern.png
    img = Image.new("RGBA", (512, 512), (68, 38, 96, 255))
    drw = ImageDraw.Draw(img)
    for pad, col in [(18, (251, 191, 36, 255)), (44, (244, 114, 182, 255)), (76, (168, 85, 247, 255))]:
        drw.rectangle((pad, pad, 512 - pad, 512 - pad), outline=col, width=8)
    img.save(TEX_DIR / "CottageWovenRugPattern.png")

    # 14. WaterRippleCaustics.png
    caustic = np.clip(0.5 + 0.5 * np.sin(nx * 5 + np.cos(ny * 4)) * np.cos(ny * 5 - np.sin(nx * 4)), 0, 1)
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = (48 + caustic * 150).astype(np.uint8)
    arr[..., 1] = (165 + caustic * 85).astype(np.uint8)
    arr[..., 2] = (225 + caustic * 30).astype(np.uint8)
    arr[..., 3] = (140 + caustic * 95).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(TEX_DIR / "WaterRippleCaustics.png")

    # 15. AuroraCurtainGradient.png
    curtain = 0.5 + 0.5 * np.sin(nx * 3 + 0.6 * np.sin(ny * 2))
    fade = np.sin(np.clip(y / 512.0, 0, 1) * np.pi)
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., 0] = (90 + 150 * curtain).astype(np.uint8)
    arr[..., 1] = (220 - 80 * curtain).astype(np.uint8)
    arr[..., 2] = (210 + 40 * curtain).astype(np.uint8)
    arr[..., 3] = (fade * 195).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(TEX_DIR / "AuroraCurtainGradient.png")

    # 16. AsteriaLogoEmblem.png
    img = Image.new("RGBA", (512, 512), (11, 14, 32, 255))
    drw = ImageDraw.Draw(img)
    drw.ellipse((56, 56, 456, 456), outline=(251, 191, 36, 255), width=8)
    drw.polygon([(256, 76), (302, 210), (436, 256), (302, 302), (256, 436), (210, 302), (76, 256), (210, 210)], fill=(168, 85, 247, 255), outline=(251, 191, 36, 255), width=4)
    img.save(TEX_DIR / "AsteriaLogoEmblem.png")


# ==============================================================================
# 3. ORIGINAL ROYALTY-FREE POLYPHONIC .WAV SOUNDTRACK & SFX GENERATOR
# ==============================================================================
def write_wav(filename: str, samples: np.ndarray, sample_rate: int = 22050):
    peak = np.max(np.abs(samples))
    if peak > 1e-6:
        samples = samples / peak * 0.82
    pcm = (samples * 32767.0).astype(np.int16)
    with wave.open(str(AUDIO_DIR / filename), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm.tobytes())


def synth_music_loop(filename: str, root_hz: float, progression: list, melody_semitones: list, beat_sec: float = 0.55):
    sr = 22050
    total_beats = len(melody_semitones)
    dur = total_beats * beat_sec
    t = np.linspace(0, dur, int(sr * dur), endpoint=False)
    out = np.zeros_like(t)

    # Warm pad chords
    beats_per_chord = max(1, total_beats // len(progression))
    for c_idx, chord in enumerate(progression):
        i0 = int(c_idx * beats_per_chord * beat_sec * sr)
        i1 = min(len(t), int((c_idx + 1) * beats_per_chord * beat_sec * sr))
        if i1 <= i0:
            continue
        seg_t = np.arange(i1 - i0) / sr
        env = np.sin(np.linspace(0, np.pi, len(seg_t))) ** 0.45
        for semi in chord:
            freq = root_hz * (2.0 ** (semi / 12.0)) * 0.5
            out[i0:i1] += 0.16 * env * (np.sin(2 * np.pi * freq * seg_t) + 0.35 * np.sin(4 * np.pi * freq * seg_t))

    # Celesta / music-box bell melody
    for b_idx, semi in enumerate(melody_semitones):
        if semi is None:
            continue
        i0 = int(b_idx * beat_sec * sr)
        note_len = min(len(t) - i0, int(beat_sec * 1.65 * sr))
        if note_len <= 0:
            continue
        nt = np.arange(note_len) / sr
        freq = root_hz * (2.0 ** (semi / 12.0))
        env = np.exp(-nt * 2.8) * np.minimum(1.0, nt * 80.0)
        bell = np.sin(2 * np.pi * freq * nt) + 0.42 * np.sin(4 * np.pi * freq * nt) + 0.14 * np.sin(6 * np.pi * freq * nt)
        out[i0 : i0 + note_len] += 0.42 * env * bell

    write_wav(filename, out, sr)


def generate_all_audio():
    themes = [
        ("Music_TitleScreen.wav", 261.63, [(0, 4, 7), (5, 9, 12), (9, 12, 16), (7, 11, 14)], [0, 4, 7, 12, 11, 7, 9, 12, 16, 14, 12, 7, 5, 9, 12, 14], 0.55),
        ("Music_ForgottenGarden.wav", 293.66, [(0, 4, 7), (7, 11, 14), (9, 12, 16), (5, 9, 12)], [4, 7, 9, 12, 11, 9, 7, 4, 2, 4, 7, 9, 7, None, 4, None], 0.52),
        ("Music_Lunaria.wav", 329.63, [(0, 4, 7), (2, 7, 11), (9, 12, 16), (5, 9, 12)], [0, 2, 4, 7, 9, 7, 4, 2, 4, 7, 12, 9, 7, 4, 2, 0], 0.44),
        ("Music_MoonveilForest.wav", 246.94, [(0, 3, 7), (8, 12, 15), (5, 8, 12), (7, 10, 14)], [0, 3, 7, 10, 12, 10, 7, 3, 5, 8, 12, 15, 14, 10, 7, None], 0.58),
        ("Music_OceanOfStars.wav", 349.23, [(0, 4, 7, 11), (5, 9, 12, 16), (9, 12, 16, 19), (7, 11, 14, 17)], [7, 11, 12, 16, 19, 16, 12, 11, 9, 12, 16, 14, 12, 11, 7, None], 0.56),
        ("Music_MemoryArchive.wav", 277.18, [(0, 3, 7), (5, 8, 12), (8, 12, 15), (7, 11, 14)], [0, 7, 3, 8, 7, 5, 3, 2, 0, 3, 7, 12, 11, 8, 7, None], 0.54),
        ("Music_StarfallCoast.wav", 392.00, [(0, 4, 7), (5, 9, 12), (2, 5, 9), (7, 11, 14)], [0, 4, 7, 9, 7, 4, 2, 0, 5, 9, 12, 9, 7, 4, 2, None], 0.48),
        ("Music_EverafterHighlands.wav", 220.00, [(0, 3, 7), (5, 8, 12), (10, 14, 17), (7, 10, 14)], [0, 7, 12, 10, 8, 7, 5, 3, 0, 5, 8, 12, 10, 7, 3, None], 0.62),
        ("Music_PlaceBeyondStars.wav", 311.13, [(0, 4, 7, 11), (5, 9, 12, 16), (7, 11, 14, 17), (0, 4, 7, 12)], [0, 4, 7, 11, 12, 16, 19, 16, 14, 11, 7, 12, 16, 14, 12, None], 0.58),
        ("Music_RoomOfUs.wav", 261.63, [(0, 4, 7, 11), (9, 12, 16, 19), (5, 9, 12, 16), (7, 11, 14, 17)], [4, 7, 11, 12, 16, 12, 11, 7, 9, 12, 16, 19, 16, 14, 12, None], 0.65),
        ("Music_FinaleCrescendo.wav", 293.66, [(0, 4, 7), (5, 9, 12), (7, 11, 14), (0, 4, 7, 12)], [0, 4, 7, 12, 14, 16, 19, 16, 14, 12, 9, 12, 14, 16, 12, None], 0.46),
    ]
    for args in themes:
        synth_music_loop(*args)

    sr = 22050
    # SFX files
    synth_music_loop("SFX_UIChime.wav", 523.25, [(0, 7)], [0, 7], 0.14)
    synth_music_loop("SFX_QuestComplete.wav", 523.25, [(0, 4, 7, 12)], [0, 4, 7, 12, 16], 0.18)
    synth_music_loop("SFX_PuzzleSolve.wav", 440.0, [(0, 4, 7)], [0, 5, 9, 12], 0.16)
    synth_music_loop("SFX_CollectStardust.wav", 659.25, [(0, 7)], [0, 4, 12], 0.11)

    t_sh = np.linspace(0, 0.25, int(sr * 0.25), endpoint=False)
    rng = np.random.default_rng(42)
    shutter = rng.normal(0, 1, len(t_sh)) * np.exp(-t_sh * 28.0) + 0.5 * np.sin(2 * np.pi * 1200 * t_sh) * np.exp(-t_sh * 45.0)
    write_wav("SFX_PhotoShutter.wav", shutter, sr)

    t_amb = np.linspace(0, 4.0, int(sr * 4.0), endpoint=False)
    noise = rng.normal(0, 0.3, len(t_amb))
    # simple moving-average lowpass for soothing brook & night breeze
    brook = np.convolve(noise, np.ones(18) / 18.0, mode="same") * (0.75 + 0.25 * np.sin(2 * np.pi * 0.8 * t_amb))
    write_wav("Amb_GentleBrook.wav", brook, sr)
    breeze = np.convolve(noise, np.ones(55) / 55.0, mode="same") * (0.65 + 0.35 * np.sin(2 * np.pi * 0.35 * t_amb))
    write_wav("Amb_NightBreeze.wav", breeze, sr)


if __name__ == "__main__":
    build_all_source_models()
    generate_all_textures()
    generate_all_audio()
    print(f"Generated {len(list(MODELS_DIR.glob('*')))} model files, {len(list(TEX_DIR.glob('*.png')))} textures, {len(list(AUDIO_DIR.glob('*.wav')))} audio files.")
