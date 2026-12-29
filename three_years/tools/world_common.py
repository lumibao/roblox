#!/usr/bin/env python3
"""
world_common.py
Reusable geometry for THREE YEARS, A THOUSAND MEMORIES.

Every chapter is generated from code (see chapters.py) so the whole world is
reproducible, diffable and easy to re-tune. Nothing here is imported at
runtime: this runs once, when the place file is built.

Coordinate convention
---------------------
Each chapter owns a 320 x 320 stud "region". Chapters are laid out along +X.
A Region object lets a chapter author write local coordinates (0,0,0 = centre
of its floor at ground level) and get a world CFrame back.
"""

import math

from rbxlx_core import Node, cf_euler, cf_look_at, cf_identity

def deg(value):
    return math.radians(value)


# ---------------------------------------------------------------------------
# Region: local -> world coordinates
# ---------------------------------------------------------------------------
class Region:
    def __init__(self, df, parent, name, cx, cz, cy=0.0):
        self.df = df
        self.parent = parent
        self.name = name
        self.cx = cx
        self.cz = cz
        self.cy = cy
        self.folder = df.folder(parent, name)

    # -- low level ---------------------------------------------------------
    def cf(self, x, y, z, yaw=0.0, pitch=0.0, roll=0.0):
        return cf_euler(self.cx + x, self.cy + y, self.cz + z, pitch, yaw, roll)

    def part(self, name, size, pos, color, material="SmoothPlastic",
             yaw=0.0, pitch=0.0, roll=0.0, shape="Block", anchored=True,
             collidable=True, transparency=0.0, reflectance=0.0, shadow=True,
             attrs=None, parent=None, class_override=None):
        # Roblox cylinders run along their X axis, so an authored
        # (diameter, height, diameter) column would otherwise lie on its side.
        # Re-emit it as (height, diameter, diameter) with a 90 degree roll, which
        # makes every "Cylinder" in this project stand up as written.
        if shape == "Cylinder":
            diameter = (size[0] + size[2]) / 2.0
            size = (size[1], diameter, diameter)
            roll = roll + 90.0
        return self.df.part(
            parent or self.folder,
            name,
            size,
            self.cf(pos[0], pos[1], pos[2], deg(yaw), deg(pitch), deg(roll)),
            color,
            material,
            shape,
            anchored=anchored,
            can_collide=collidable,
            transparency=transparency,
            reflectance=reflectance,
            cast_shadow=shadow,
            attrs=attrs,
            class_override=class_override,
        )

    def raw_part(self, name, size, world_pos, color, material="SmoothPlastic",
                 yaw=0.0, transparency=0.0, collidable=False, shadow=False,
                 attrs=None):
        """A part placed in world coordinates (used for markers)."""
        return self.df.part(
            self.folder,
            name,
            size,
            cf_euler(world_pos[0], world_pos[1], world_pos[2], 0, deg(yaw), 0),
            color,
            material,
            anchored=True,
            can_collide=collidable,
            transparency=transparency,
            cast_shadow=shadow,
            attrs=attrs,
        )

    def marker(self, name, pos, yaw=0.0):
        """Invisible anchor used by cameras, arrivals and rigs."""
        return self.raw_part(name, (1, 1, 1), (self.cx + pos[0], self.cy + pos[1], self.cz + pos[2]),
                             (255, 255, 255), "SmoothPlastic", yaw=yaw, transparency=1.0)

    def light(self, part, color, brightness=1.6, rng=26.0, shadows=False, name="Light"):
        return self.df.point_light(part, color, brightness, rng, shadows, name)

    def prompt(self, part, kind, target, chapter, action, obj, max_dist=12.0, hold=0.0, name=None):
        return ty_prompt(self.df, part, kind, target, chapter, action, obj, max_dist, hold, name)

    def particles(self, part, name, c1, c2, rate=10.0, size_val=0.3,
                  life=(2.5, 4.5), speed=(1.0, 3.0), light=0.8):
        return self.df.particles(part, name, c1, c2, rate, size_val, life, speed, light)


# ---------------------------------------------------------------------------
# Prompts / labels / frames
# ---------------------------------------------------------------------------
def ty_prompt(df, parent, kind, target, chapter, action, obj, max_dist=12.0,
              hold=0.0, name=None):
    node = Node("ProximityPrompt", df.next_ref())
    node.props.append(df.xml_str("Name", name or "TY_Prompt"))
    node.props.append(df.xml_str("ActionText", action))
    node.props.append(df.xml_str("ObjectText", obj))
    node.props.append(df.xml_float("MaxActivationDistance", max_dist))
    node.props.append(df.xml_float("HoldDuration", hold))
    node.props.append(df.xml_bool("RequiresLineOfSight", False))
    node.props.append(df.xml_bool("ClickablePrompt", True))
    attrs = {"TYKind": kind, "TYTarget": str(target)}
    if chapter is not None:
        attrs["TYChapter"] = int(chapter)
    node.props.append(df.xml_attrs(attrs))
    parent.add(node)
    return node


def ty_surface_text(df, part, text, face=5, text_color=(248, 242, 231),
                    bg_color=(16, 18, 28), canvas=(520, 220), font_token=36,
                    name="TY_Sign", text_size=48, transparency=0.1):
    gui = Node("SurfaceGui", df.next_ref())
    gui.props.append(df.xml_str("Name", name))
    gui.props.append(df.xml_token("Face", face))
    gui.props.append(df.xml_token("SizingMode", 1))
    gui.props.append(df.xml_vec2("CanvasSize", canvas[0], canvas[1]))
    gui.props.append(df.xml_float("LightInfluence", 0.25))
    part.add(gui)

    label = Node("TextLabel", df.next_ref())
    label.props.append(df.xml_str("Name", "Label"))
    label.props.append(df.xml_udim2("Size", 1.0, 0, 1.0, 0))
    label.props.append(df.xml_color3("BackgroundColor3", *bg_color))
    label.props.append(df.xml_float("BackgroundTransparency", 0.15))
    label.props.append(df.xml_color3("TextColor3", *text_color))
    label.props.append(df.xml_bool("TextScaled", True))
    label.props.append(df.xml_bool("TextWrapped", True))
    label.props.append(df.xml_str("Text", text))
    gui.add(label)
    return gui


def ty_photo_frame(df, parent, name, media_id, size, pos_cf, yaw, frame_color=(210, 186, 140),
                   caption="", backdrop=(24, 26, 36), face=5, thickness=0.28):
    """A framed photo whose SurfaceGui ImageLabel is filled at runtime from
    MediaRegistry by WorldMediaController (the frame carries TYMediaId)."""
    width, height = size[0], size[1]
    frame = df.part(parent, name, (width + 0.5, height + 0.5, thickness), pos_cf,
                    frame_color, "Wood", anchored=True, can_collide=False,
                    attrs={"TYMediaId": media_id})
    # recessed image plane, slightly in front of the frame so it never z-fights
    plane = df.part(parent, name + "_Plane", (width, height, 0.06),
                    _offset_cf(pos_cf, 0.0, 0.0, 0.0, -0.18),
                    backdrop, "SmoothPlastic", anchored=True, can_collide=False,
                    attrs={"TYMediaId": media_id})

    gui = Node("SurfaceGui", df.next_ref())
    gui.props.append(df.xml_str("Name", "TY_PhotoSurface"))
    gui.props.append(df.xml_token("Face", face))
    gui.props.append(df.xml_token("SizingMode", 1))
    gui.props.append(df.xml_vec2("CanvasSize", int(width * 40), int(height * 40)))
    gui.props.append(df.xml_float("LightInfluence", 0.15))
    plane.add(gui)

    image = Node("ImageLabel", df.next_ref())
    image.props.append(df.xml_str("Name", "Media"))
    image.props.append(df.xml_udim2("Size", 1.0, 0, 1.0, 0))
    image.props.append(df.xml_udim2("Position", 0.0, 0, 0.0, 0))
    image.props.append(df.xml_float("BackgroundTransparency", 1.0))
    image.props.append(df.xml_token("ScaleType", 2))
    image.props.append(df.xml_str("Image", ""))
    gui.add(image)

    if caption:
        label = Node("TextLabel", df.next_ref())
        label.props.append(df.xml_str("Name", "Caption"))
        label.props.append(df.xml_udim2("Position", 0.0, 0, 1.0, 4))
        label.props.append(df.xml_udim2("Size", 1.0, 0, 0.0, 26))
        label.props.append(df.xml_float("BackgroundTransparency", 1.0))
        label.props.append(df.xml_color3("TextColor3", 226, 188, 128))
        label.props.append(df.xml_bool("TextScaled", True))
        label.props.append(df.xml_str("Text", caption))
        label.props.append(df.xml_token("Font", 36))
        plane.add(label)

    return frame, plane


def _offset_cf(cf, dx, dy, dz, forward_offset=0.0):
    """Moves a CFrame along its local +Z (the 'face' direction for SurfaceGui)."""
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf
    ox = x + r00 * dx + r01 * dy + r02 * (dz + forward_offset)
    oy = y + r10 * dx + r11 * dy + r12 * (dz + forward_offset)
    oz = z + r20 * dx + r21 * dy + r22 * (dz + forward_offset)
    return (ox, oy, oz, r00, r01, r02, r10, r11, r12, r20, r21, r22)


# ---------------------------------------------------------------------------
# Architecture
# ---------------------------------------------------------------------------
def ground(region, size, color, material="Ground", y=-1.0, name="Ground"):
    return region.part(name, (size[0], 2.0, size[1]), (0, y, 0), color, material)


def boundary(region, size, height=40.0, name="Boundary"):
    """Invisible walls so nobody walks off the edge of a chapter."""
    half_x, half_z = size[0] / 2.0, size[1] / 2.0
    thickness = 4.0
    walls = [
        ((size[0], height, thickness), (0, height / 2.0, -half_z)),
        ((size[0], height, thickness), (0, height / 2.0, half_z)),
        ((thickness, height, size[1]), (-half_x, height / 2.0, 0)),
        ((thickness, height, size[1]), (half_x, height / 2.0, 0)),
    ]
    for index, (wall_size, position) in enumerate(walls):
        region.part(f"{name}_{index}", wall_size, position, (60, 62, 80), "SmoothPlastic",
                    transparency=1.0)


def wall(region, name, size, pos, color, material="Plaster", yaw=0.0,
         holes=None, thickness_axis="z"):
    """A wall with optional rectangular holes (windows/doors)."""
    if not holes:
        return [region.part(name, size, pos, color, material, yaw=yaw)]

    parts = []
    width, height, thickness = size
    cursor = -width / 2.0
    for hole in sorted(holes, key=lambda h: h[0]):
        start, hole_width, sill, hole_height = hole
        if start > cursor:
            parts.append(region.part(
                f"{name}_A{len(parts)}",
                (start - cursor, height, thickness),
                _local_offset(pos, cursor + (start - cursor) / 2.0, 0, yaw),
                color, material, yaw=yaw))
        # below the hole
        if sill > 0:
            parts.append(region.part(
                f"{name}_S{len(parts)}", (hole_width, sill, thickness),
                _local_offset(pos, start + hole_width / 2.0, -height / 2.0 + sill / 2.0, yaw),
                color, material, yaw=yaw))
        # above the hole
        top_height = height - sill - hole_height
        if top_height > 0:
            parts.append(region.part(
                f"{name}_H{len(parts)}", (hole_width, top_height, thickness),
                _local_offset(pos, start + hole_width / 2.0, height / 2.0 - top_height / 2.0, yaw),
                color, material, yaw=yaw))
        cursor = start + hole_width
    if cursor < width / 2.0:
        parts.append(region.part(
            f"{name}_A{len(parts)}", (width / 2.0 - cursor, height, thickness),
            _local_offset(pos, (cursor + width / 2.0) / 2.0, 0, yaw),
            color, material, yaw=yaw))
    return parts


def _local_offset(pos, dx, dy, yaw):
    c, s = math.cos(deg(yaw)), math.sin(deg(yaw))
    return (pos[0] + dx * c, pos[1] + dy, pos[2] - dx * s)


def window_pane(region, name, size, pos, yaw=0.0, color=(180, 208, 226), transparency=0.45):
    return region.part(name, size, pos, color, "Glass", yaw=yaw,
                       transparency=transparency, collidable=False, reflectance=0.12)


def column(region, name, pos, height=18.0, radius=1.1, color=(228, 224, 214),
           material="Marble", base=True):
    parts = [region.part(name, (radius * 2.0, height, radius * 2.0), pos, color, material,
                         shape="Cylinder")]
    if base:
        parts.append(region.part(name + "_Base", (radius * 2.6, 0.9, radius * 2.6),
                                 (pos[0], pos[1] - height / 2.0, pos[2]), color, material))
        parts.append(region.part(name + "_Cap", (radius * 2.6, 0.8, radius * 2.6),
                                 (pos[0], pos[1] + height / 2.0, pos[2]), color, material))
    return parts


def steps(region, name, width, pos, count=5, rise=0.8, run=2.2, color=(210, 206, 196),
          material="Concrete", yaw=0.0):
    parts = []
    for index in range(count):
        parts.append(region.part(
            f"{name}_{index}",
            (width - index * 0.0, rise * (count - index), run),
            (pos[0], pos[1] + rise * (count - index) / 2.0, pos[2] - index * run),
            color, material, yaw=yaw))
    return parts


def bench(region, name, pos, yaw=0.0, wood=(122, 82, 54), metal=(68, 70, 82), seat_height=1.9):
    parts = []
    parts.append(region.part(name + "_Seat", (9.0, 0.4, 2.4), (pos[0], pos[1] + seat_height, pos[2]),
                             wood, "WoodPlanks", yaw=yaw))
    parts.append(region.part(name + "_Back", (9.0, 1.8, 0.3), (pos[0], pos[1] + seat_height + 1.1, pos[2] - 1.1),
                             wood, "WoodPlanks", yaw=yaw))
    for side in (-1, 1):
        parts.append(region.part(f"{name}_Leg{side}", (0.4, seat_height, 2.2),
                                 (pos[0] + side * 3.8, pos[1] + seat_height / 2.0, pos[2]),
                                 metal, "Metal", yaw=yaw))
    return parts


def lamp_post(region, name, pos, height=13.0, warm=(255, 206, 138), metal=(52, 54, 66)):
    post = region.part(name, (0.45, height, 0.45), (pos[0], pos[1] + height / 2.0, pos[2]),
                       metal, "Metal")
    head = region.part(name + "_Head", (1.5, 1.5, 1.5), (pos[0], pos[1] + height + 0.4, pos[2]),
                       warm, "Neon", shape="Ball")
    region.light(head, warm, 2.2, 34.0, name=name + "_Light")
    return post, head


def string_lights(region, name, start, finish, count=14, sag=2.2, color=(255, 214, 158)):
    """Catenary-ish fairy lights between two points, plus a thin cable."""
    bulbs = []
    for index in range(count + 1):
        t = index / count
        x = start[0] + (finish[0] - start[0]) * t
        z = start[2] + (finish[2] - start[2]) * t
        y = start[1] + (finish[1] - start[1]) * t - math.sin(math.pi * t) * sag
        bulb = region.part(f"{name}_Bulb{index}", (0.34, 0.34, 0.34), (x, y, z),
                           color, "Neon", shape="Ball", collidable=False)
        if index % 2 == 0:
            region.light(bulb, color, 0.85, 15.0, name=f"{name}_Glow{index}")
        bulbs.append(bulb)
    return bulbs


def blossom_tree(region, name, pos, height=17.0, trunk=(96, 72, 58), leaf=(232, 168, 190),
                 material="SmoothPlastic", spread=1.0):
    parts = []
    trunk_part = region.part(name + "_Trunk", (1.7, height, 1.7),
                             (pos[0], pos[1] + height / 2.0, pos[2]), trunk, "Wood", shape="Cylinder")
    parts.append(trunk_part)
    blobs = [
        (0.0, height + 1.2, 0.0, 9.5),
        (-4.2, height - 0.6, 1.6, 6.6),
        (4.4, height - 0.2, -1.4, 6.2),
        (1.2, height + 3.4, 2.2, 6.0),
        (-1.6, height + 2.2, -3.0, 5.4),
    ]
    for index, (dx, dy, dz, size) in enumerate(blobs):
        blob = region.part(f"{name}_Leaf{index}", (size * spread, size * 0.78 * spread, size * spread),
                           (pos[0] + dx, pos[1] + dy, pos[2] + dz), leaf, material,
                           shape="Ball", collidable=False)
        parts.append(blob)
    return parts


def pine_tree(region, name, pos, height=16.0, trunk=(88, 66, 54), leaf=(58, 92, 76)):
    parts = [region.part(name + "_Trunk", (1.4, height * 0.55, 1.4),
                         (pos[0], pos[1] + height * 0.275, pos[2]), trunk, "Wood", shape="Cylinder")]
    for index in range(3):
        size = 9.0 - index * 2.0
        parts.append(region.part(f"{name}_Tier{index}", (size, 4.2, size),
                                 (pos[0], pos[1] + height * 0.5 + index * 3.2, pos[2]),
                                 leaf, "Grass", shape="Ball", collidable=False))
    return parts


def hedge(region, name, pos, length, yaw=0.0, height=3.2, color=(64, 104, 74)):
    return region.part(name, (length, height, 2.6), (pos[0], pos[1] + height / 2.0, pos[2]),
                       color, "LeafyGrass", yaw=yaw)


def flower_bed(region, name, pos, radius=6.0, colors=None):
    colors = colors or [(226, 128, 146), (246, 222, 178), (176, 160, 214)]
    region.part(name + "_Soil", (radius * 2.0, 0.5, radius * 2.0),
                (pos[0], pos[1] + 0.25, pos[2]), (74, 58, 48), "Mud")
    for index in range(9):
        angle = index * (math.pi * 2.0 / 9.0)
        distance = radius * (0.35 + 0.5 * ((index * 37) % 100) / 100.0)
        color = colors[index % len(colors)]
        region.part(f"{name}_Bloom{index}", (0.9, 0.9, 0.9),
                    (pos[0] + math.cos(angle) * distance, pos[1] + 1.0,
                     pos[2] + math.sin(angle) * distance),
                    color, "SmoothPlastic", shape="Ball", collidable=False)


def arch(region, name, pos, width=18.0, height=16.0, depth=2.4, color=(196, 190, 180),
         material="Marble", yaw=0.0, trim=None, sign_text=None, sign_face=5):
    parts = []
    parts.append(region.part(name + "_L", (2.4, height, depth),
                             (pos[0] - width / 2.0, pos[1] + height / 2.0, pos[2]),
                             color, material, yaw=yaw))
    parts.append(region.part(name + "_R", (2.4, height, depth),
                             (pos[0] + width / 2.0, pos[1] + height / 2.0, pos[2]),
                             color, material, yaw=yaw))
    parts.append(region.part(name + "_Top", (width + 2.4, 2.2, depth),
                             (pos[0], pos[1] + height + 1.1, pos[2]),
                             trim or color, material, yaw=yaw))
    if sign_text:
        sign = region.part(name + "_Sign", (width * 0.86, 3.0, 0.4),
                           (pos[0], pos[1] + height + 3.2, pos[2]), (26, 28, 40), "SmoothPlastic", yaw=yaw)
        ty_surface_text(region.df, sign, sign_text, face=sign_face,
                        text_color=(246, 222, 178), bg_color=(26, 28, 40),
                        canvas=(int(width * 40), 120), name=name + "_SignGui")
        parts.append(sign)
    return parts


def ring_of_petals(region, name, pos, radius=5.0, count=16, color=(244, 206, 214)):
    for index in range(count):
        angle = index * (math.pi * 2.0 / count)
        region.part(f"{name}_{index}", (0.5, 0.14, 0.5),
                    (pos[0] + math.cos(angle) * radius, pos[1] + 0.12,
                     pos[2] + math.sin(angle) * radius),
                    color, "SmoothPlastic", collidable=False, shadow=False)


def star_dome(region, name, center, radius=320.0, count=220, color=(246, 244, 255)):
    """A dome of tiny neon points for the final garden's sky."""
    parts = []
    for index in range(count):
        # deterministic pseudo-random sphere distribution
        u = ((index * 0.618033988749895) % 1.0)
        v = ((index * 0.7548776662466927) % 1.0)
        theta = 2.0 * math.pi * u
        phi = math.acos(1.0 - 0.98 * v)
        x = center[0] + radius * math.sin(phi) * math.cos(theta)
        y = center[1] + radius * math.cos(phi) * 0.6 + 40.0
        z = center[2] + radius * math.sin(phi) * math.sin(theta)
        size = 0.9 + 1.8 * (((index * 29) % 17) / 17.0)
        parts.append(region.part(f"{name}_{index}", (size, size, size), (x, y, z),
                                 color, "Neon", shape="Ball", collidable=False, shadow=False))
    return parts


# ---------------------------------------------------------------------------
# Characters (R15, anchored, posed at runtime by PoseEngine)
# ---------------------------------------------------------------------------
def build_character(region, name, pos, yaw=0.0, skin=(246, 214, 190), hair=(46, 38, 48),
                    top=(236, 236, 240), bottom=(54, 58, 74), shoes=(32, 34, 42),
                    hair_style="long", accessory=None, gender_hint="neutral"):
    """Anchored R15 rig with canonical Motor6D joints.

    Parts are anchored so nothing jitters; PoseEngine drives Motor6D.Transform
    on the server and every client sees the same performance.
    """
    df = region.df
    model = df.model(region.folder, name, attrs={"TYRig": True, "TYRigName": name})

    humanoid = Node("Humanoid", df.next_ref())
    humanoid.props.append(df.xml_str("Name", "Humanoid"))
    humanoid.props.append(df.xml_float("MaxHealth", 100.0))
    humanoid.props.append(df.xml_float("Health_XML", 100.0))
    humanoid.props.append(df.xml_token("RigType", 1))          # R15
    humanoid.props.append(df.xml_token("DisplayDistanceType", 2))  # never show name/health
    model.add(humanoid)

    animator = Node("Animator", df.next_ref())
    animator.props.append(df.xml_str("Name", "Animator"))
    humanoid.add(animator)

    c, s = math.cos(deg(yaw)), math.sin(deg(yaw))

    def world(px, py, pz):
        return (region.cx + pos[0] + px * c + pz * s,
                region.cy + pos[1] + py,
                region.cz + pos[2] - px * s + pz * c)

    def part(part_name, size, local, color, material="SmoothPlastic", shape="Block", anchored=False):
        x, y, z = world(local[0], local[1], local[2])
        node = df.part(model, part_name, size, cf_euler(x, y, z, 0, deg(yaw), 0),
                       color, material, shape, anchored=anchored, can_collide=False, cast_shadow=True)
        return node

    # Only the root is anchored: the Motor6D joints then drive the rest of the
    # body, which is exactly how Roblox animates a rig whose root is pinned.
    root = part("HumanoidRootPart", (2.0, 2.0, 1.0), (0, 3.0, 0), skin, anchored=True)
    root.props.append(df.xml_float("Transparency", 1.0))
    model.props.append(df.xml_ref("PrimaryPart", root.ref))

    lower_torso = part("LowerTorso", (1.6, 0.8, 0.9), (0, 2.3, 0), bottom, "Fabric")
    upper_torso = part("UpperTorso", (1.7, 1.4, 0.95), (0, 3.4, 0), top, "Fabric")
    head = part("Head", (1.2, 1.2, 1.2), (0, 4.7, 0), skin, shape="Ball")

    left_upper_arm = part("LeftUpperArm", (0.62, 1.05, 0.62), (-1.16, 3.52, 0), top, "Fabric")
    left_lower_arm = part("LeftLowerArm", (0.58, 0.95, 0.58), (-1.16, 2.55, 0), skin)
    left_hand = part("LeftHand", (0.56, 0.42, 0.56), (-1.16, 1.9, 0), skin)

    right_upper_arm = part("RightUpperArm", (0.62, 1.05, 0.62), (1.16, 3.52, 0), top, "Fabric")
    right_lower_arm = part("RightLowerArm", (0.58, 0.95, 0.58), (1.16, 2.55, 0), skin)
    right_hand = part("RightHand", (0.56, 0.42, 0.56), (1.16, 1.9, 0), skin)

    left_upper_leg = part("LeftUpperLeg", (0.7, 1.05, 0.7), (-0.45, 1.45, 0), bottom, "Fabric")
    left_lower_leg = part("LeftLowerLeg", (0.64, 0.98, 0.64), (-0.45, 0.52, 0), bottom, "Fabric")
    left_foot = part("LeftFoot", (0.66, 0.34, 0.9), (-0.45, -0.02, -0.08), shoes, "Fabric")

    right_upper_leg = part("RightUpperLeg", (0.7, 1.05, 0.7), (0.45, 1.45, 0), bottom, "Fabric")
    right_lower_leg = part("RightLowerLeg", (0.64, 0.98, 0.64), (0.45, 0.52, 0), bottom, "Fabric")
    right_foot = part("RightFoot", (0.66, 0.34, 0.9), (0.45, -0.02, -0.08), shoes, "Fabric")

    # canonical R15 joints
    df.motor6d(lower_torso, "Root", root, lower_torso, cf_identity(0, -0.7, 0), cf_identity(0, 0, 0))
    df.motor6d(upper_torso, "Waist", lower_torso, upper_torso, cf_identity(0, 0.4, 0), cf_identity(0, -0.7, 0))
    df.motor6d(head, "Neck", upper_torso, head, cf_identity(0, 0.7, 0), cf_identity(0, -0.6, 0))
    df.motor6d(left_upper_arm, "LeftShoulder", upper_torso, left_upper_arm, cf_identity(-0.86, 0.55, 0), cf_identity(0.3, 0.42, 0))
    df.motor6d(left_lower_arm, "LeftElbow", left_upper_arm, left_lower_arm, cf_identity(0, -0.48, 0), cf_identity(0, 0.45, 0))
    df.motor6d(left_hand, "LeftWrist", left_lower_arm, left_hand, cf_identity(0, -0.46, 0), cf_identity(0, 0.2, 0))
    df.motor6d(right_upper_arm, "RightShoulder", upper_torso, right_upper_arm, cf_identity(0.86, 0.55, 0), cf_identity(-0.3, 0.42, 0))
    df.motor6d(right_lower_arm, "RightElbow", right_upper_arm, right_lower_arm, cf_identity(0, -0.48, 0), cf_identity(0, 0.45, 0))
    df.motor6d(right_hand, "RightWrist", right_lower_arm, right_hand, cf_identity(0, -0.46, 0), cf_identity(0, 0.2, 0))
    df.motor6d(left_upper_leg, "LeftHip", lower_torso, left_upper_leg, cf_identity(-0.45, -0.38, 0), cf_identity(0, 0.48, 0))
    df.motor6d(left_lower_leg, "LeftKnee", left_upper_leg, left_lower_leg, cf_identity(0, -0.48, 0), cf_identity(0, 0.46, 0))
    df.motor6d(left_foot, "LeftAnkle", left_lower_leg, left_foot, cf_identity(0, -0.46, 0), cf_identity(0, 0.16, 0.08))
    df.motor6d(right_upper_leg, "RightHip", lower_torso, right_upper_leg, cf_identity(0.45, -0.38, 0), cf_identity(0, 0.48, 0))
    df.motor6d(right_lower_leg, "RightKnee", right_upper_leg, right_lower_leg, cf_identity(0, -0.48, 0), cf_identity(0, 0.46, 0))
    df.motor6d(right_foot, "RightAnkle", right_lower_leg, right_foot, cf_identity(0, -0.46, 0), cf_identity(0, 0.16, 0.08))

    # hair + face, welded to the head (welds are inside the head so poses carry them)
    if hair_style == "long":
        back = part("HairBack", (1.34, 2.2, 0.62), (0, 4.55, 0.42), hair, shape="Ball")
        crown = part("HairCrown", (1.32, 0.86, 1.3), (0, 5.05, 0.04), hair, shape="Ball")
        df.weld(head, head, back)
        df.weld(head, head, crown)
        for side in (-1, 1):
            lock = part("HairLock" + ("L" if side < 0 else "R"), (0.3, 1.5, 0.34),
                        (side * 0.56, 4.32, -0.12), hair, shape="Ball")
            df.weld(head, head, lock)
    else:
        crown = part("HairCrown", (1.3, 0.72, 1.28), (0, 5.02, 0.02), hair, shape="Ball")
        df.weld(head, head, crown)

    for side in (-1, 1):
        eye = part("Eye" + ("L" if side < 0 else "R"), (0.2, 0.24, 0.1),
                   (side * 0.24, 4.74, -0.56), (34, 32, 40))
        df.weld(head, head, eye)

    if accessory == "umbrella":
        shaft = part("UmbrellaShaft", (0.14, 6.4, 0.14), (-1.3, 3.2, -0.4), (74, 74, 84), "Metal")
        canopy = part("UmbrellaCanopy", (7.2, 1.3, 7.2), (-1.3, 6.5, -0.4), (72, 96, 128), "Fabric", shape="Ball")
        df.weld(head, left_hand, shaft)
        df.weld(head, left_hand, canopy)
    elif accessory == "towel":
        cloth = part("Towel", (1.1, 2.0, 0.24), (0.9, 2.6, -0.5), (226, 226, 232), "Fabric")
        df.weld(head, right_hand, cloth)
    elif accessory == "schoolbag":
        bag = part("SchoolBag", (1.24, 1.5, 0.7), (0, 3.2, 0.72), (76, 96, 120), "Fabric")
        df.weld(head, upper_torso, bag)

    return model
