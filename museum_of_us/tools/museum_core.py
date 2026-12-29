#!/usr/bin/env python3
"""Museum-specific primitives on top of rbxlx_core.

Everything here is deliberately conservative: only XML property names that are
part of the .rbxlx schema for the class in question, and enum tokens whose
numeric value is stable and documented. Anything typographic (fonts, colours of
labels) is set later by the client at runtime, where Roblox itself validates the
enum instead of us guessing a token.

Naming contract used by the rest of the project (the Lua side depends on it):

  Workspace.Museum                          Folder   world root
    Room_<room>                             Folder   one per room
      Frame_<room>_<i>                      Part     the frame itself
        PhotoGui / Photo (ImageLabel)                the photograph slot
        PhotoGui / Pending (TextLabel)               "photograph pending" state
        Plaque / PlaqueGui / TitleText               engraved title
        FrameSpot (SpotLight)                        the spotlight on the frame
        Prompt (ProximityPrompt)                     MoKind=Memory MoRoom=.. MoIndex=n
      View_<room>_<i>                       Part     where the camera stands on replay
      Empty_<room>_<i>                      Part     a frame awaiting a real photo
    Room_.../Keepsake_<n>                   Part     brass star
    Finale/...                              Model    pedestal + covers + light
"""

import math

from rbxlx_core import Node, cf_euler

# ---------------------------------------------------------------- geometry ---


def deg(x):
    return math.radians(x)


def place(df, parent, name, size, pos, yaw=0.0, color=(210, 205, 198),
          material="Concrete", **kwargs):
    """Part with a yaw-only CFrame; the museum is orthogonal apart from the ring."""
    cf = cf_euler(pos[0], pos[1], pos[2], 0.0, deg(yaw), 0.0)
    return df.part(parent, name, size, cf, color=color, material=material, **kwargs)


def disc_slab(df, parent, name, inner, outer, segments, y, thickness,
              color, material="Marble", yaw_offset=0.0):
    """A polygonal ring/disc built from rectangular slabs radiating from centre.

    Roblox `Part` cylinders run along X, so a rotated slab fan is both more
    predictable and cheaper to verify than a cylinder. Slabs overlap near the
    centre, which is invisible on a floor and seals any seam.
    """
    step = 360.0 / segments
    pieces = []
    length = (outer - inner)
    for index in range(segments):
        angle = yaw_offset + index * step
        rad = deg(angle)
        mid_r = inner + length / 2.0
        x = math.cos(rad) * mid_r
        z = math.sin(rad) * mid_r
        width = 2.0 * outer * math.tan(deg(step / 2.0)) + 0.6
        pieces.append(place(df, parent, "{}_{:02d}".format(name, index + 1),
                            (width, thickness, length + 0.4), (x, y, z), yaw=-angle,
                            color=color, material=material, can_collide=True))
    return pieces


# --------------------------------------------------------------- surfaces ---


def surface_text(df, part, text, face=2, canvas=(520, 200), label_name="Text",
                 text_color=(236, 228, 210), bg=(18, 19, 22), bg_transparency=1.0,
                 gui_name="SurfaceText", scroll=False):
    gui = Node("SurfaceGui", df.next_ref())
    gui.props.append(df.xml_str("Name", gui_name))
    gui.props.append(df.xml_token("Face", face))
    gui.props.append(df.xml_token("SizingMode", 1))          # PixelsPerStud
    gui.props.append(df.xml_vec2("CanvasSize", canvas[0], canvas[1]))
    gui.props.append(df.xml_bool("AlwaysOnTop", False))
    gui.props.append(df.xml_float("LightInfluence", 0.25))
    gui.props.append(df.xml_float("MaxDistance", 140.0))
    gui.props.append(df.xml_float("Brightness", 1.0))
    part.add(gui)

    label = Node("TextLabel", df.next_ref())
    label.props.append(df.xml_str("Name", label_name))
    label.props.append(df.xml_udim2("Size", 1.0, 0, 1.0, 0))
    label.props.append(df.xml_udim2("Position", 0.0, 0, 0.0, 0))
    label.props.append(df.xml_color3("BackgroundColor3", *bg))
    label.props.append(df.xml_float("BackgroundTransparency", bg_transparency))
    label.props.append(df.xml_int("BorderSizePixel", 0))
    label.props.append(df.xml_color3("TextColor3", *text_color))
    label.props.append(df.xml_bool("TextScaled", True))
    label.props.append(df.xml_bool("TextWrapped", True))
    label.props.append(df.xml_str("Text", text))
    gui.add(label)
    return gui


def surface_photo(df, part, face=2, gui_name="PhotoGui"):
    """The photograph slot of a frame: an empty ImageLabel plus a pending note.

    The image is left blank on purpose. Media.lua decides what (if anything)
    appears there, and the 'photograph pending' note stays until a real id is
    supplied, so the museum never pretends to hold a picture it does not have.
    """
    gui = Node("SurfaceGui", df.next_ref())
    gui.props.append(df.xml_str("Name", gui_name))
    gui.props.append(df.xml_token("Face", face))
    gui.props.append(df.xml_token("SizingMode", 1))
    gui.props.append(df.xml_vec2("CanvasSize", 460, 340))
    gui.props.append(df.xml_bool("AlwaysOnTop", False))
    gui.props.append(df.xml_float("LightInfluence", 0.12))
    gui.props.append(df.xml_float("MaxDistance", 120.0))
    gui.props.append(df.xml_float("Brightness", 1.0))
    part.add(gui)

    image = Node("ImageLabel", df.next_ref())
    image.props.append(df.xml_str("Name", "Photo"))
    image.props.append(df.xml_udim2("Size", 1.0, 0, 1.0, 0))
    image.props.append(df.xml_color3("BackgroundColor3", 24, 24, 27))
    image.props.append(df.xml_float("BackgroundTransparency", 0.0))
    image.props.append(df.xml_int("BorderSizePixel", 0))
    image.props.append(df.xml_str("Image", ""))
    image.props.append(df.xml_float("ImageTransparency", 0.0))
    gui.add(image)

    pending = Node("TextLabel", df.next_ref())
    pending.props.append(df.xml_str("Name", "Pending"))
    pending.props.append(df.xml_udim2("Size", 1.0, 0, 1.0, 0))
    pending.props.append(df.xml_float("BackgroundTransparency", 1.0))
    pending.props.append(df.xml_color3("TextColor3", 120, 116, 108))
    pending.props.append(df.xml_bool("TextScaled", True))
    pending.props.append(df.xml_bool("TextWrapped", True))
    pending.props.append(df.xml_str("Text", "PHOTOGRAPH\nPENDING"))
    gui.add(pending)
    return gui


# ----------------------------------------------------------------- lights ---


def spotlight(part, brightness=0.0, angle=52.0, range_studs=26.0,
              color=(255, 236, 205), shadows=True, name="FrameSpot", df=None,
              face=4):
    df = df
    light = Node("SpotLight", df.next_ref())
    light.props.append(df.xml_str("Name", name))
    light.props.append(df.xml_float("Brightness", brightness))
    light.props.append(df.xml_float("Angle", angle))
    light.props.append(df.xml_float("Range", range_studs))
    light.props.append(df.xml_color3("Color", *color))
    light.props.append(df.xml_bool("Shadows", shadows))
    light.props.append(df.xml_bool("Enabled", True))
    light.props.append(df.xml_token("Face", face))
    part.add(light)
    return light


def sound(df, parent, name, sound_id="", volume=0.5, looped=True):
    node = Node("Sound", df.next_ref())
    node.props.append(df.xml_str("Name", name))
    node.props.append(df.xml_str("SoundId", sound_id))
    node.props.append(df.xml_float("Volume", volume))
    node.props.append(df.xml_bool("Looped", looped))
    node.props.append(df.xml_float("RollOffMinDistance", 12.0))
    node.props.append(df.xml_float("RollOffMaxDistance", 90.0))
    parent.add(node)
    return node


# ---------------------------------------------------------------- prompts ---


def museum_prompt(df, part, action, object_text, kind, room="", index=None,
                  max_dist=13.0, name="Prompt", hold=0.0, enabled=True):
    prompt = Node("ProximityPrompt", df.next_ref())
    prompt.props.append(df.xml_str("Name", name))
    prompt.props.append(df.xml_str("ActionText", action))
    prompt.props.append(df.xml_str("ObjectText", object_text))
    prompt.props.append(df.xml_float("MaxActivationDistance", max_dist))
    prompt.props.append(df.xml_float("HoldDuration", hold))
    prompt.props.append(df.xml_bool("RequiresLineOfSight", False))
    prompt.props.append(df.xml_bool("Enabled", enabled))
    attrs = {"MoKind": kind, "MoRoom": room}
    if index is not None:
        attrs["MoIndex"] = index
    prompt.props.append(df.xml_attrs(attrs))
    part.add(prompt)
    return prompt


def camera_marker(df, parent, name, pos, look_at=None, fov=55.0):
    """An invisible part the camera director flies to. Orientation is cosmetic."""
    cf = cf_euler(pos[0], pos[1], pos[2])
    part = df.part(parent, name, (1.0, 1.0, 1.0), cf, color=(255, 255, 255),
                   material="SmoothPlastic", anchored=True, can_collide=False,
                   transparency=1.0, cast_shadow=False,
                   attrs={"MoMarker": "Camera", "MoFov": str(fov)})
    return part


def teleport_marker(df, parent, name, pos, yaw=0.0):
    cf = cf_euler(pos[0], pos[1], pos[2], 0.0, deg(yaw), 0.0)
    return df.part(parent, name, (4.0, 0.4, 4.0), cf, color=(255, 255, 255),
                   material="SmoothPlastic", anchored=True, can_collide=False,
                   transparency=1.0, cast_shadow=False,
                   attrs={"MoMarker": "View"})


def dust(df, part, rate=6.0, size_val=0.22, life=(3.0, 6.0), speed=(0.1, 0.7),
         color=(255, 244, 224), name="MuseumDust"):
    """Slow motes drifting in a light shaft. Cheap: one emitter, low rate."""
    emitter = df.particles(part, name, color, color, rate=rate, size_val=size_val,
                           life=life, speed=speed, light_emission=0.55)
    emitter.props.append(df.xml_vec3("Acceleration", 0.0, -0.35, 0.0))
    return emitter
