#!/usr/bin/env python3
"""
ASTERIA: THE WORLD I BUILT FOR YOU
Canonical Roblox Studio .rbxlx / .rbxmx XML v4 Serializer, R15 Rig Builder,
KeyframeSequence Exporter, & Multi-Part Architectural / Botanical Prefab Engine.
"""

import base64
import math
import struct
from pathlib import Path
from xml.sax.saxutils import escape

# Canonical Roblox Material Enum Values (verified from rbx-dom database.json)
MAT = {
    "Plastic": 256,
    "SmoothPlastic": 272,
    "Neon": 288,
    "Wood": 512,
    "WoodPlanks": 528,
    "Marble": 784,
    "Basalt": 788,
    "Slate": 800,
    "CrackedLava": 804,
    "Concrete": 816,
    "Limestone": 820,
    "Granite": 832,
    "Pavement": 836,
    "Brick": 848,
    "Pebble": 864,
    "Cobblestone": 880,
    "Rock": 896,
    "Sandstone": 912,
    "CorrodedMetal": 1040,
    "Foil": 1072,
    "Metal": 1088,
    "Grass": 1280,
    "LeafyGrass": 1284,
    "Sand": 1296,
    "Fabric": 1312,
    "Snow": 1328,
    "Mud": 1344,
    "Ground": 1360,
    "Ice": 1536,
    "Glacier": 1552,
    "Glass": 1568,
    "ForceField": 1584,
    "Carpet": 2305,
    "CeramicTiles": 2306,
    "ClayRoofTiles": 2307,
    "RoofShingles": 2308,
    "Leather": 2309,
    "Plaster": 2310,
}

SHAPE = {
    "Ball": 0,
    "Block": 1,
    "Cylinder": 2,
    "Wedge": 3,
    "CornerWedge": 4,
}


def pack_color3uint8(r: int, g: int, b: int) -> int:
    return (0xFF << 24) | ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF)


def encode_attributes(attrs: dict) -> str:
    if not attrs:
        return ""
    buf = bytearray()
    sorted_items = sorted(attrs.items(), key=lambda kv: kv[0])
    buf.extend(struct.pack("<I", len(sorted_items)))
    for k, v in sorted_items:
        kb = k.encode("utf-8")
        buf.extend(struct.pack("<I", len(kb)))
        buf.extend(kb)
        if isinstance(v, bool):
            buf.append(0x03)
            buf.append(1 if v else 0)
        elif isinstance(v, (int, float)):
            buf.append(0x06)  # Float64 (Luau number)
            buf.extend(struct.pack("<d", float(v)))
        else:
            sb = str(v).encode("utf-8")
            buf.append(0x02)  # String
            buf.extend(struct.pack("<I", len(sb)))
            buf.extend(sb)
    return base64.b64encode(bytes(buf)).decode("ascii")


def cf_identity(x: float = 0.0, y: float = 0.0, z: float = 0.0) -> tuple:
    return (x, y, z, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0)


def cf_euler(x: float, y: float, z: float, rx: float = 0.0, ry: float = 0.0, rz: float = 0.0) -> tuple:
    """Matches Roblox CFrame.new(x,y,z) * CFrame.Angles(rx, ry, rz) (intrinsic XYZ)."""
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    r00 = cy * cz
    r01 = -cy * sz
    r02 = sy
    r10 = sx * sy * cz + cx * sz
    r11 = -sx * sy * sz + cx * cz
    r12 = -sx * cy
    r20 = -cx * sy * cz + sx * sz
    r21 = cx * sy * sz + sx * cz
    r22 = cx * cy
    return (x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)


def cf_look_at(pos: tuple, target: tuple) -> tuple:
    px, py, pz = pos
    tx, ty, tz = target
    fx, fy, fz = tx - px, ty - py, tz - pz
    flen = math.sqrt(fx * fx + fy * fy + fz * fz)
    if flen < 1e-6:
        return cf_identity(px, py, pz)
    # Roblox -Z is forward
    zx, zy, zz = -fx / flen, -fy / flen, -fz / flen
    ux, uy, uz = 0.0, 1.0, 0.0
    if abs(zy) > 0.999:
        ux, uy, uz = 0.0, 0.0, 1.0
    rx = uy * zz - uz * zy
    ry = uz * zx - ux * zz
    rz = ux * zy - uy * zx
    rlen = math.sqrt(rx * rx + ry * ry + rz * rz)
    rx, ry, rz = rx / rlen, ry / rlen, rz / rlen
    vx = zy * rz - zz * ry
    vy = zz * rx - zx * rz
    vz = zx * ry - zy * rx
    return (px, py, pz, rx, vx, zx, ry, vy, zy, rz, vz, zz)


class Node:
    __slots__ = ("class_name", "ref", "props", "children")

    def __init__(self, class_name: str, ref: str):
        self.class_name = class_name
        self.ref = ref
        self.props = []  # raw XML property lines
        self.children = []

    def add(self, child: "Node") -> "Node":
        self.children.append(child)
        return child

    def write_xml(self, out_fp):
        out_fp.write(f'<Item class="{self.class_name}" referent="{self.ref}"><Properties>')
        for p in self.props:
            out_fp.write(p)
        out_fp.write("</Properties>")
        for ch in self.children:
            ch.write_xml(out_fp)
        out_fp.write("</Item>\n")


class DomFactory:
    def __init__(self):
        self._counter = 0

    def next_ref(self) -> str:
        self._counter += 1
        return f"RBXAST{self._counter:07d}"

    @property
    def total_instances(self) -> int:
        return self._counter

    @staticmethod
    def xml_str(name: str, val: str) -> str:
        return f'<string name="{name}">{escape(val)}</string>'

    @staticmethod
    def xml_protected(name: str, code: str) -> str:
        if "]]>" not in code:
            return f'<ProtectedString name="{name}"><![CDATA[{code}]]></ProtectedString>'
        return f'<ProtectedString name="{name}">{escape(code)}</ProtectedString>'

    @staticmethod
    def xml_bool(name: str, val: bool) -> str:
        return f'<bool name="{name}">{"true" if val else "false"}</bool>'

    @staticmethod
    def xml_float(name: str, val: float) -> str:
        return f'<float name="{name}">{val:.4f}</float>'

    @staticmethod
    def xml_int(name: str, val: int) -> str:
        return f'<int name="{name}">{val}</int>'

    @staticmethod
    def xml_token(name: str, val: int) -> str:
        return f'<token name="{name}">{val}</token>'

    @staticmethod
    def xml_ref(name: str, ref_str: str) -> str:
        return f'<Ref name="{name}">{ref_str if ref_str else "null"}</Ref>'

    @staticmethod
    def xml_vec3(name: str, x: float, y: float, z: float) -> str:
        return f'<Vector3 name="{name}"><X>{x:.3f}</X><Y>{y:.3f}</Y><Z>{z:.3f}</Z></Vector3>'

    @staticmethod
    def xml_vec2(name: str, x: float, y: float) -> str:
        return f'<Vector2 name="{name}"><X>{x:.3f}</X><Y>{y:.3f}</Y></Vector2>'

    @staticmethod
    def xml_color3(name: str, r: int, g: int, b: int) -> str:
        return f'<Color3 name="{name}"><R>{r/255.0:.4f}</R><G>{g/255.0:.4f}</G><B>{b/255.0:.4f}</B></Color3>'

    @staticmethod
    def xml_udim2(name: str, sx: float, ox: int, sy: float, oy: int) -> str:
        return f'<UDim2 name="{name}"><XS>{sx:.3f}</XS><XO>{ox}</XO><YS>{sy:.3f}</YS><YO>{oy}</YO></UDim2>'

    @staticmethod
    def xml_cf(name: str, cf: tuple) -> str:
        x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf
        return (
            f'<CoordinateFrame name="{name}">'
            f"<X>{x:.3f}</X><Y>{y:.3f}</Y><Z>{z:.3f}</Z>"
            f"<R00>{r00:.5f}</R00><R01>{r01:.5f}</R01><R02>{r02:.5f}</R02>"
            f"<R10>{r10:.5f}</R10><R11>{r11:.5f}</R11><R12>{r12:.5f}</R12>"
            f"<R20>{r20:.5f}</R20><R21>{r21:.5f}</R21><R22>{r22:.5f}</R22>"
            f"</CoordinateFrame>"
        )

    @staticmethod
    def xml_attrs(attrs: dict) -> str:
        if not attrs:
            return ""
        b64 = encode_attributes(attrs)
        return f'<BinaryString name="AttributesSerialize">{b64}</BinaryString>'

    def folder(self, parent: Node | None, name: str, attrs: dict | None = None) -> Node:
        n = Node("Folder", self.next_ref())
        n.props.append(self.xml_str("Name", name))
        if attrs:
            n.props.append(self.xml_attrs(attrs))
        if parent is not None:
            parent.add(n)
        return n

    def model(self, parent: Node | None, name: str, primary_part: Node | None = None, attrs: dict | None = None) -> Node:
        n = Node("Model", self.next_ref())
        n.props.append(self.xml_str("Name", name))
        if primary_part is not None:
            n.props.append(self.xml_ref("PrimaryPart", primary_part.ref))
        if attrs:
            n.props.append(self.xml_attrs(attrs))
        if parent is not None:
            parent.add(n)
        return n

    def part(
        self,
        parent: Node | None,
        name: str,
        size: tuple,
        cf: tuple,
        color: tuple = (200, 200, 215),
        material: str = "SmoothPlastic",
        shape: str = "Block",
        anchored: bool = True,
        can_collide: bool = True,
        transparency: float = 0.0,
        reflectance: float = 0.0,
        cast_shadow: bool = True,
        attrs: dict | None = None,
        class_override: str | None = None,
    ) -> Node:
        cls = class_override or ("WedgePart" if shape == "Wedge" else ("CornerWedgePart" if shape == "CornerWedge" else "Part"))
        n = Node(cls, self.next_ref())
        n.props.append(self.xml_str("Name", name))
        n.props.append(self.xml_bool("Anchored", anchored))
        n.props.append(self.xml_bool("CanCollide", can_collide))
        n.props.append(self.xml_bool("CastShadow", cast_shadow))
        n.props.append(f'<Color3uint8 name="Color3uint8">{pack_color3uint8(*color)}</Color3uint8>')
        n.props.append(self.xml_token("Material", MAT.get(material, 272)))
        n.props.append(self.xml_float("Transparency", transparency))
        if reflectance > 0.0:
            n.props.append(self.xml_float("Reflectance", reflectance))
        n.props.append(self.xml_vec3("size", size[0], size[1], size[2]))
        n.props.append(self.xml_cf("CFrame", cf))
        n.props.append(self.xml_token("TopSurface", 0))
        n.props.append(self.xml_token("BottomSurface", 0))
        if cls == "Part":
            n.props.append(self.xml_token("formFactorRaw", 1))
            n.props.append(self.xml_token("shape", SHAPE.get(shape, 1)))
        if attrs:
            n.props.append(self.xml_attrs(attrs))
        if parent is not None:
            parent.add(n)
        return n

    def special_mesh(self, parent: Node, mesh_type: int = 3, scale: tuple = (1.0, 1.0, 1.0)) -> Node:
        # mesh_type: 0=Head, 2=Wedge, 3=Sphere, 4=Cylinder, 6=Brick
        n = Node("SpecialMesh", self.next_ref())
        n.props.append(self.xml_token("MeshType", mesh_type))
        n.props.append(self.xml_vec3("Scale", scale[0], scale[1], scale[2]))
        parent.add(n)
        return n

    def point_light(self, parent: Node, color: tuple, brightness: float = 1.6, range_studs: float = 28.0, shadows: bool = False, name: str = "PointLight", enabled: bool = True) -> Node:
        n = Node("PointLight", self.next_ref())
        n.props.append(self.xml_str("Name", name))
        n.props.append(self.xml_bool("Enabled", enabled))
        n.props.append(self.xml_color3("Color", *color))
        n.props.append(self.xml_float("Brightness", brightness))
        n.props.append(self.xml_float("Range", range_studs))
        n.props.append(self.xml_bool("Shadows", shadows))
        parent.add(n)
        return n

    def particles(
        self,
        parent: Node,
        name: str,
        c1: tuple,
        c2: tuple,
        rate: float = 12.0,
        size_val: float = 0.35,
        life: tuple = (2.5, 4.5),
        speed: tuple = (1.2, 3.2),
        light_emission: float = 0.85,
        enabled: bool = True,
    ) -> Node:
        n = Node("ParticleEmitter", self.next_ref())
        n.props.append(self.xml_str("Name", name))
        n.props.append(self.xml_bool("Enabled", enabled))
        cs = f"0 {c1[0]/255:.4f} {c1[1]/255:.4f} {c1[2]/255:.4f} 0 1 {c2[0]/255:.4f} {c2[1]/255:.4f} {c2[2]/255:.4f} 0 "
        n.props.append(f'<ColorSequence name="Color">{cs}</ColorSequence>')
        ns = f"0 0 0 0.5 {size_val:.3f} 0 1 0 0 "
        n.props.append(f'<NumberSequence name="Size">{ns}</NumberSequence>')
        n.props.append(f'<NumberRange name="Lifetime">{life[0]:.2f} {life[1]:.2f} </NumberRange>')
        n.props.append(f'<NumberRange name="Speed">{speed[0]:.2f} {speed[1]:.2f} </NumberRange>')
        n.props.append(self.xml_float("Rate", rate))
        n.props.append(self.xml_float("LightEmission", light_emission))
        n.props.append(self.xml_vec2("SpreadAngle", 160.0, 160.0))
        parent.add(n)
        return n

    def prompt(
        self,
        parent: Node,
        action_text: str,
        object_text: str,
        kind: str,
        target_id: str = "",
        index_val: int | None = None,
        max_dist: float = 14.0,
        hold_dur: float = 0.0,
    ) -> Node:
        n = Node("ProximityPrompt", self.next_ref())
        n.props.append(self.xml_str("Name", "AsteriaPrompt"))
        n.props.append(self.xml_str("ActionText", action_text))
        n.props.append(self.xml_str("ObjectText", object_text))
        n.props.append(self.xml_float("MaxActivationDistance", max_dist))
        n.props.append(self.xml_float("HoldDuration", hold_dur))
        n.props.append(self.xml_bool("RequiresLineOfSight", false_val := False))
        attrs = {"AsteriaPromptKind": kind, "AsteriaTargetId": target_id}
        if index_val is not None:
            attrs["AsteriaIndex"] = index_val
        n.props.append(self.xml_attrs(attrs))
        parent.add(n)
        return n

    def weld(self, parent: Node, p0: Node, p1: Node) -> Node:
        n = Node("WeldConstraint", self.next_ref())
        n.props.append(self.xml_str("Name", f"Weld_{p1.ref}"))
        n.props.append(self.xml_ref("Part0Internal", p0.ref))
        n.props.append(self.xml_ref("Part1Internal", p1.ref))
        parent.add(n)
        return n

    def motor6d(self, parent: Node, name: str, p0: Node, p1: Node, c0: tuple, c1: tuple) -> Node:
        n = Node("Motor6D", self.next_ref())
        n.props.append(self.xml_str("Name", name))
        n.props.append(self.xml_ref("Part0", p0.ref))
        n.props.append(self.xml_ref("Part1", p1.ref))
        n.props.append(self.xml_cf("C0", c0))
        n.props.append(self.xml_cf("C1", c1))
        parent.add(n)
        return n

    def surface_sign(self, parent_part: Node, text: str, face: int = 5, text_color: tuple = (251, 191, 36), bg_color: tuple = (14, 18, 40), label_name: str = "CaptionLabel") -> Node:
        # face: 5=Front, 2=Back, 1=Top
        sg = Node("SurfaceGui", self.next_ref())
        sg.props.append(self.xml_str("Name", "AsteriaSurfaceSign"))
        sg.props.append(self.xml_token("Face", face))
        sg.props.append(self.xml_token("SizingMode", 1))
        sg.props.append(self.xml_vec2("CanvasSize", 520, 220))
        parent_part.add(sg)

        lbl = Node("TextLabel", self.next_ref())
        lbl.props.append(self.xml_str("Name", label_name))
        lbl.props.append(self.xml_udim2("Size", 1.0, 0, 1.0, 0))
        lbl.props.append(self.xml_color3("BackgroundColor3", *bg_color))
        lbl.props.append(self.xml_float("BackgroundTransparency", 0.12))
        lbl.props.append(self.xml_color3("TextColor3", *text_color))
        lbl.props.append(self.xml_bool("TextScaled", True))
        lbl.props.append(self.xml_bool("TextWrapped", True))
        lbl.props.append(self.xml_str("Text", text))
        sg.add(lbl)
        return sg

    def billboard_tag(self, head_part: Node, title: str, subtitle: str, accent: tuple = (251, 191, 36)) -> Node:
        bb = Node("BillboardGui", self.next_ref())
        bb.props.append(self.xml_str("Name", "NPCNameplate"))
        bb.props.append(self.xml_udim2("Size", 0.0, 220, 0.0, 56))
        bb.props.append(self.xml_vec3("StudsOffset", 0.0, 3.2, 0.0))
        bb.props.append(self.xml_float("MaxDistance", 68.0))
        bb.props.append(self.xml_bool("AlwaysOnTop", True))
        head_part.add(bb)

        t1 = Node("TextLabel", self.next_ref())
        t1.props.append(self.xml_str("Name", "NameLabel"))
        t1.props.append(self.xml_udim2("Size", 1.0, 0, 0.56, 0))
        t1.props.append(self.xml_float("BackgroundTransparency", 1.0))
        t1.props.append(self.xml_color3("TextColor3", 248, 250, 255))
        t1.props.append(self.xml_color3("TextStrokeColor3", 10, 12, 26))
        t1.props.append(self.xml_float("TextStrokeTransparency", 0.2))
        t1.props.append(self.xml_bool("TextScaled", True))
        t1.props.append(self.xml_str("Text", f"✦ {title} ✦"))
        bb.add(t1)

        t2 = Node("TextLabel", self.next_ref())
        t2.props.append(self.xml_str("Name", "RoleLabel"))
        t2.props.append(self.xml_udim2("Position", 0.0, 0, 0.56, 0))
        t2.props.append(self.xml_udim2("Size", 1.0, 0, 0.44, 0))
        t2.props.append(self.xml_float("BackgroundTransparency", 1.0))
        t2.props.append(self.xml_color3("TextColor3", *accent))
        t2.props.append(self.xml_float("TextStrokeTransparency", 0.35))
        t2.props.append(self.xml_bool("TextScaled", True))
        t2.props.append(self.xml_str("Text", subtitle))
        bb.add(t2)
        return bb

    def script_node(self, parent: Node, cls: str, name: str, lua_source: str) -> Node:
        n = Node(cls, self.next_ref())
        n.props.append(self.xml_str("Name", name))
        n.props.append(self.xml_protected("Source", lua_source))
        parent.add(n)
        return n


# ==============================================================================
# ARTICULATED 15-PART R15 ANIME CHARACTER RIG BUILDER (Hatsuki & All 14 NPCs)
# ==============================================================================
def build_r15_character_rig(
    df: DomFactory,
    parent: Node,
    model_name: str,
    display_name: str,
    role_title: str,
    npc_target_id: str,
    root_pos: tuple,
    yaw: float = 0.0,
    skin_col: tuple = (255, 228, 214),
    hair_col: tuple = (218, 206, 250),
    coat_col: tuple = (62, 42, 112),
    trim_col: tuple = (251, 191, 36),
    eye_col: tuple = (168, 85, 247),
    twin_ribbons: bool = False,
) -> Node:
    rx, ry, rz = root_pos
    mdl = df.model(parent, model_name, attrs={"AsteriaNPC": True, "NPCId": npc_target_id})

    hum = Node("Humanoid", df.next_ref())
    hum.props.append(df.xml_str("Name", "Humanoid"))
    hum.props.append(df.xml_float("Health_XML", 100.0))
    hum.props.append(df.xml_float("MaxHealth", 100.0))
    hum.props.append(df.xml_token("RigType", 1))  # R15 = 1
    hum.props.append(df.xml_token("DisplayDistanceType", 2))  # None (we use custom BillboardGui)
    mdl.add(hum)
    anim = Node("Animator", df.next_ref())
    anim.props.append(df.xml_str("Name", "Animator"))
    hum.add(anim)

    cy, sy = math.cos(yaw), math.sin(yaw)
    def world_cf(lx: float, ly: float, lz: float) -> tuple:
        wx = rx + lx * cy + lz * sy
        wz = rz - lx * sy + lz * cy
        return cf_euler(wx, ry + ly, wz, 0.0, yaw, 0.0)

    hrp = df.part(mdl, "HumanoidRootPart", (2.0, 2.0, 1.0), world_cf(0, 3.0, 0), skin_col, "SmoothPlastic", anchored=True, can_collide=False, transparency=1.0)
    mdl.props.append(df.xml_ref("PrimaryPart", hrp.ref))

    lt = df.part(mdl, "LowerTorso", (1.6, 0.8, 0.9), world_cf(0, 2.3, 0), coat_col, "Fabric", anchored=False, can_collide=False)
    ut = df.part(mdl, "UpperTorso", (1.7, 1.4, 0.95), world_cf(0, 3.4, 0), coat_col, "Fabric", anchored=False, can_collide=False)
    head = df.part(mdl, "Head", (1.25, 1.25, 1.25), world_cf(0, 4.72, 0), skin_col, "SmoothPlastic", anchored=False, can_collide=False)
    df.special_mesh(head, 0, (1.22, 1.22, 1.22))

    lua = df.part(mdl, "LeftUpperArm", (0.65, 1.05, 0.65), world_cf(-1.22, 3.52, 0), coat_col, "Fabric", anchored=False, can_collide=False)
    lla = df.part(mdl, "LeftLowerArm", (0.60, 0.95, 0.60), world_cf(-1.22, 2.55, 0), skin_col, "SmoothPlastic", anchored=False, can_collide=False)
    lh = df.part(mdl, "LeftHand", (0.58, 0.45, 0.58), world_cf(-1.22, 1.88, 0), skin_col, "SmoothPlastic", anchored=False, can_collide=False)

    rua = df.part(mdl, "RightUpperArm", (0.65, 1.05, 0.65), world_cf(1.22, 3.52, 0), coat_col, "Fabric", anchored=False, can_collide=False)
    rla = df.part(mdl, "RightLowerArm", (0.60, 0.95, 0.60), world_cf(1.22, 2.55, 0), skin_col, "SmoothPlastic", anchored=False, can_collide=False)
    rh = df.part(mdl, "RightHand", (0.58, 0.45, 0.58), world_cf(1.22, 1.88, 0), skin_col, "SmoothPlastic", anchored=False, can_collide=False)

    lul = df.part(mdl, "LeftUpperLeg", (0.72, 1.05, 0.72), world_cf(-0.46, 1.45, 0), (38, 34, 58), "Fabric", anchored=False, can_collide=False)
    lll = df.part(mdl, "LeftLowerLeg", (0.66, 0.98, 0.66), world_cf(-0.46, 0.52, 0), (38, 34, 58), "Fabric", anchored=False, can_collide=False)
    lf = df.part(mdl, "LeftFoot", (0.68, 0.36, 0.92), world_cf(-0.46, -0.12, -0.1), trim_col, "Leather", anchored=False, can_collide=False)

    rul = df.part(mdl, "RightUpperLeg", (0.72, 1.05, 0.72), world_cf(0.46, 1.45, 0), (38, 34, 58), "Fabric", anchored=False, can_collide=False)
    rll = df.part(mdl, "RightLowerLeg", (0.66, 0.98, 0.66), world_cf(0.46, 0.52, 0), (38, 34, 58), "Fabric", anchored=False, can_collide=False)
    rf = df.part(mdl, "RightFoot", (0.68, 0.36, 0.92), world_cf(0.46, -0.12, -0.1), trim_col, "Leather", anchored=False, can_collide=False)

    # Canonical R15 Motor6D hierarchy
    df.motor6d(lt, "Root", hrp, lt, cf_identity(0, -0.7, 0), cf_identity(0, 0, 0))
    df.motor6d(ut, "Waist", lt, ut, cf_identity(0, 0.4, 0), cf_identity(0, -0.7, 0))
    df.motor6d(head, "Neck", ut, head, cf_identity(0, 0.7, 0), cf_identity(0, -0.62, 0))

    df.motor6d(lua, "LeftShoulder", ut, lua, cf_identity(-0.88, 0.55, 0), cf_identity(0.32, 0.42, 0))
    df.motor6d(lla, "LeftElbow", lua, lla, cf_identity(0, -0.48, 0), cf_identity(0, 0.45, 0))
    df.motor6d(lh, "LeftWrist", lla, lh, cf_identity(0, -0.45, 0), cf_identity(0, 0.2, 0))

    df.motor6d(rua, "RightShoulder", ut, rua, cf_identity(0.88, 0.55, 0), cf_identity(-0.32, 0.42, 0))
    df.motor6d(rla, "RightElbow", rua, rla, cf_identity(0, -0.48, 0), cf_identity(0, 0.45, 0))
    df.motor6d(rh, "RightWrist", rla, rh, cf_identity(0, -0.45, 0), cf_identity(0, 0.2, 0))

    df.motor6d(lul, "LeftHip", lt, lul, cf_identity(-0.46, -0.38, 0), cf_identity(0, 0.48, 0))
    df.motor6d(lll, "LeftKnee", lul, lll, cf_identity(0, -0.48, 0), cf_identity(0, 0.46, 0))
    df.motor6d(lf, "LeftAnkle", lll, lf, cf_identity(0, -0.46, 0), cf_identity(0, 0.16, 0.1))

    df.motor6d(rul, "RightHip", lt, rul, cf_identity(0.46, -0.38, 0), cf_identity(0, 0.48, 0))
    df.motor6d(rll, "RightKnee", rul, rll, cf_identity(0, -0.48, 0), cf_identity(0, 0.46, 0))
    df.motor6d(rf, "RightAnkle", rll, rf, cf_identity(0, -0.46, 0), cf_identity(0, 0.16, 0.1))

    # Sculpted Anime Hair, Eyes, Blush, & Coat Lapels welded to Head / Torso
    crown = df.part(mdl, "HairCrown", (1.42, 0.95, 1.44), world_cf(0, 4.98, 0.05), hair_col, "SmoothPlastic", anchored=False, can_collide=False)
    df.special_mesh(crown, 3)
    df.weld(crown, head, crown)

    bangs = df.part(mdl, "HairBangs", (1.26, 0.42, 0.34), world_cf(0, 5.02, -0.56), hair_col, "SmoothPlastic", anchored=False, can_collide=False)
    df.special_mesh(bangs, 3)
    df.weld(bangs, head, bangs)

    for side in (-1, 1):
        eye = df.part(mdl, "AnimeEye", (0.18, 0.24, 0.08), world_cf(side * 0.24, 4.74, -0.60), eye_col, "Neon", anchored=False, can_collide=False)
        df.special_mesh(eye, 3)
        df.weld(eye, head, eye)

        lock = df.part(mdl, "SideLock", (0.34, 1.25, 0.36), world_cf(side * 0.56, 4.35, -0.18), hair_col, "SmoothPlastic", anchored=False, can_collide=False)
        df.special_mesh(lock, 3)
        df.weld(lock, head, lock)

        if twin_ribbons:
            tail = df.part(mdl, "TwinTail", (0.44, 1.95, 0.46), world_cf(side * 0.72, 4.15, 0.32), hair_col, "SmoothPlastic", anchored=False, can_collide=False)
            df.special_mesh(tail, 3)
            df.weld(tail, head, tail)
            bow = df.part(mdl, "StarRibbon", (0.38, 0.24, 0.22), world_cf(side * 0.68, 4.95, 0.28), trim_col, "Neon", anchored=False, can_collide=False)
            df.weld(bow, head, bow)

    cape = df.part(mdl, "StarlightCloak", (1.92, 2.25, 0.24), world_cf(0, 2.75, 0.58), trim_col if twin_ribbons else coat_col, "Fabric", anchored=False, can_collide=False)
    df.weld(cape, ut, cape)

    brooch = df.part(mdl, "CelestialBrooch", (0.32, 0.32, 0.14), world_cf(0, 3.82, -0.52), trim_col, "Neon", anchored=False, can_collide=False)
    df.special_mesh(brooch, 3)
    df.weld(brooch, ut, brooch)
    if twin_ribbons:
        df.point_light(brooch, (232, 185, 255), 1.4, 18.0)

    df.billboard_tag(head, display_name, role_title, trim_col)
    df.prompt(hrp, f"Speak with {display_name}", role_title, "NPC", npc_target_id, max_dist=15.0)
    return mdl


# ==============================================================================
# AUTHORED KEYFRAMESEQUENCE BUILDER & .RBXMX SOURCE EXPORTER
# ==============================================================================
R15_TREE = [
    ("HumanoidRootPart", [
        ("LowerTorso", [
            ("UpperTorso", [
                ("Head", []),
                ("LeftUpperArm", [("LeftLowerArm", [("LeftHand", [])])]),
                ("RightUpperArm", [("RightLowerArm", [("RightHand", [])])]),
            ]),
            ("LeftUpperLeg", [("LeftLowerLeg", [("LeftFoot", [])])]),
            ("RightUpperLeg", [("RightLowerLeg", [("RightFoot", [])])]),
        ]),
    ]),
]


def build_pose_subtree(df: DomFactory, parent_pose: Node, tree_nodes: list, joint_angles: dict):
    for part_name, children in tree_nodes:
        p = Node("Pose", df.next_ref())
        p.props.append(df.xml_str("Name", part_name))
        rx, ry, rz = joint_angles.get(part_name, (0.0, 0.0, 0.0))
        p.props.append(df.xml_cf("CFrame", cf_euler(0, 0, 0, rx, ry, rz)))
        p.props.append(df.xml_float("Weight", 1.0))
        p.props.append(df.xml_token("EasingStyle", 3))  # Cubic
        p.props.append(df.xml_token("EasingDirection", 2))  # InOut
        parent_pose.add(p)
        build_pose_subtree(df, p, children, joint_angles)


def create_keyframe_sequence_node(
    df: DomFactory,
    parent: Node | None,
    anim_id: str,
    looped: bool,
    priority_token: int,
    keyframes: list,  # list of (time_sec, dict_of_part_name_to_euler_rad)
) -> Node:
    kfs = Node("KeyframeSequence", df.next_ref())
    kfs.props.append(df.xml_str("Name", anim_id))
    kfs.props.append(df.xml_bool("Loop", looped))
    kfs.props.append(df.xml_token("Priority", priority_token))
    kfs.props.append(df.xml_float("AuthoredHipHeight", 2.0))
    for t_sec, pose_map in keyframes:
        # Legacy authoring used knee joint labels rather than R15 child-part names.
        aliases = {"LeftKnee": "LeftLowerLeg", "RightKnee": "RightLowerLeg"}
        pose_map = {aliases.get(name, name): angles for name, angles in pose_map.items()}
        valid_parts = {"HumanoidRootPart", "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"}
        unknown = set(pose_map) - valid_parts
        if unknown:
            raise ValueError(f"{anim_id}: unknown R15 pose names: {sorted(unknown)}")
        kf = Node("Keyframe", df.next_ref())
        kf.props.append(df.xml_str("Name", f"KF_{t_sec:.2f}s"))
        kf.props.append(df.xml_float("Time", t_sec))
        build_pose_subtree(df, kf, R15_TREE, pose_map)
        kfs.add(kf)
    if parent is not None:
        parent.add(kfs)
    return kfs


def export_rbxmx_file(node: Node, out_path: Path):
    with open(out_path, "w", encoding="utf-8") as fp:
        fp.write('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n')
        fp.write("<Meta name=\"ExplicitAutoJoints\">true</Meta>\n")
        node.write_xml(fp)
        fp.write("</roblox>\n")
