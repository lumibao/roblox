#!/usr/bin/env python3
"""Compiles OPEN LATE: AFTER HOURS into a Roblox Studio place file.

    python3 tools/build_place.py

Reads src/ (Luau) and tools/map_core.py (geometry), writes OpenLate.rbxlx and
OpenLate_Place.rbxl next to this project folder. Nothing is hand-placed in
Studio: the place is a reproducible artefact.
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))

from rbxlx_core import DomFactory, Node, cf_euler
import map_core

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
OUT = ROOT / "OpenLate.rbxlx"

SERVICE_ORDER = [
    "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage",
    "StarterGui", "StarterPack", "StarterPlayer", "SoundService", "Lighting",
]


def script_class(filename):
    if filename.endswith(".server.lua"):
        return "Script"
    if filename.endswith(".client.lua"):
        return "LocalScript"
    return "ModuleScript"


def script_name(filename):
    for suffix in (".server.lua", ".client.lua", ".lua"):
        if filename.endswith(suffix):
            return filename[: -len(suffix)]
    return filename


def build_lighting(df):
    lighting = Node("Lighting", df.next_ref())
    lighting.props.append(df.xml_str("Name", "Lighting"))
    lighting.props.append(df.xml_color3("Ambient", 28, 34, 48))
    lighting.props.append(df.xml_color3("OutdoorAmbient", 22, 28, 42))
    lighting.props.append(df.xml_color3("ColorShift_Top", 120, 190, 210))
    lighting.props.append(df.xml_color3("ColorShift_Bottom", 16, 20, 34))
    lighting.props.append(df.xml_float("Brightness", 1.4))
    lighting.props.append(df.xml_float("ClockTime", 22.0))
    lighting.props.append(df.xml_float("FogStart", 40.0))
    lighting.props.append(df.xml_float("FogEnd", 420.0))
    lighting.props.append(df.xml_color3("FogColor", 18, 26, 42))
    lighting.props.append(df.xml_float("GeographicLatitude", 12.0))
    lighting.props.append(df.xml_bool("GlobalShadows", True))
    lighting.props.append(df.xml_float("ExposureCompensation", 0.1))
    lighting.props.append(df.xml_token("Technology", 4))  # Future

    atmosphere = Node("Atmosphere", df.next_ref())
    atmosphere.props.append(df.xml_str("Name", "Atmosphere"))
    atmosphere.props.append(df.xml_float("Density", 0.32))
    atmosphere.props.append(df.xml_color3("Color", 150, 180, 210))
    atmosphere.props.append(df.xml_color3("Decay", 24, 30, 48))
    atmosphere.props.append(df.xml_float("Glare", 0.1))
    atmosphere.props.append(df.xml_float("Haze", 2.4))
    lighting.add(atmosphere)

    bloom = Node("BloomEffect", df.next_ref())
    bloom.props.append(df.xml_str("Name", "BloomEffect"))
    bloom.props.append(df.xml_float("Intensity", 0.9))
    bloom.props.append(df.xml_float("Size", 28.0))
    bloom.props.append(df.xml_float("Threshold", 1.0))
    lighting.add(bloom)

    correction = Node("ColorCorrectionEffect", df.next_ref())
    correction.props.append(df.xml_str("Name", "ColorCorrectionEffect"))
    correction.props.append(df.xml_float("Brightness", -0.02))
    correction.props.append(df.xml_float("Contrast", 0.16))
    correction.props.append(df.xml_float("Saturation", 0.05))
    correction.props.append(df.xml_color3("TintColor", 226, 240, 255))
    lighting.add(correction)
    return lighting


def build_workspace(df):
    ws = Node("Workspace", df.next_ref())
    ws.props.append(df.xml_str("Name", "Workspace"))
    # The store is one seamless interior plus its lot and alley: streaming would
    # only add pop-in at the front door.
    ws.props.append(df.xml_bool("StreamingEnabled", False))
    ws.props.append(df.xml_float("Gravity", 196.2))
    terrain = Node("Terrain", df.next_ref())
    terrain.props.append(df.xml_str("Name", "Terrain"))
    terrain.props.append(df.xml_bool("Anchored", True))
    ws.add(terrain)
    return ws


def build_spawn(df, ws):
    spawn = df.part(ws, "SpawnLocation", (12.0, 1.0, 8.0),
                    cf_euler(-10.0, 1.0, 33.0), (77, 208, 225),
                    "Neon", transparency=0.35, can_collide=True)
    spawn.props.append(df.xml_bool("Neutral", True))
    spawn.props.append(df.xml_bool("AllowTeamChangeOnTouch", False))
    spawn.props.append(df.xml_float("Duration", 0.0))
    return spawn


def service_node(df, name):
    node = Node(name, df.next_ref())
    node.props.append(df.xml_str("Name", name))
    return node


def embed_scripts(df, services):
    folders = {}

    def ensure_folder(parent, name):
        key = (parent.ref, name)
        if key not in folders:
            # StarterPlayerScripts is a real class, not a folder. A Folder with
            # that name sits silently in Explorer and never runs its scripts, so
            # the class is chosen explicitly here.
            if name in ("StarterPlayerScripts", "StarterCharacterScripts"):
                node = Node(name, df.next_ref())
                node.props.append(df.xml_str("Name", name))
                parent.add(node)
                folders[key] = node
            else:
                folders[key] = df.folder(parent, name)
        return folders[key]

    embedded = []
    if not SRC.exists():
        raise SystemExit("no src/ directory found next to tools/")
    for path in sorted(SRC.rglob("*.lua")):
        rel = path.relative_to(SRC)
        if len(rel.parts) < 2:
            raise SystemExit("script outside a service folder: {}".format(rel))
        service_name = rel.parts[0]
        if service_name not in services:
            raise SystemExit("unknown service folder: {}".format(service_name))
        parent = services[service_name]
        for part in rel.parts[1:-1]:
            parent = ensure_folder(parent, part)
        source = path.read_text(encoding="utf-8")
        if not source.strip():
            raise SystemExit("empty script: {}".format(rel))
        df.script_node(parent, script_class(rel.name), script_name(rel.name), source)
        embedded.append(rel.as_posix())
    return embedded


def build():
    df = DomFactory()
    ws = build_workspace(df)
    map_core.build_map(df, ws)
    build_spawn(df, ws)
    lighting = build_lighting(df)

    services = {"Workspace": ws}
    for name in SERVICE_ORDER:
        if name == "Lighting":
            continue
        node = service_node(df, name)
        if name == "SoundService":
            node.props.append(df.xml_token("AmbientReverb", 6))
        services[name] = node

    starter_player = services["StarterPlayer"]
    starter_player.props.append(df.xml_float("CameraMaxZoomDistance", 32.0))
    starter_player.props.append(df.xml_float("CameraMinZoomDistance", 4.0))
    starter_player.props.append(df.xml_bool("CharacterWalkSpeed", 18.0))

    # ServerStorage: the NPC body the server clones, and the only place a
    # template can live without a client being able to spawn one itself.
    map_core.build_customer_template(df, services["ServerStorage"])

    embedded = embed_scripts(df, services)

    ordered = [ws, lighting] + [services[name] for name in SERVICE_ORDER if name != "Lighting"]
    with open(OUT, "w", encoding="utf-8", buffering=1024 * 1024) as fp:
        fp.write('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
                 'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
                 'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n')
        fp.write("\t<External>null</External>\n\t<External>nil</External>\n")
        fp.write('\t<Meta name="ExplicitAutoJoints">true</Meta>\n')
        for service in ordered:
            service.write_xml(fp)
        fp.write("</roblox>\n")

    size_mb = OUT.stat().st_size / (1024 * 1024)
    print("Built {}".format(OUT.name))
    print("  instances : {:,}".format(df.total_instances))
    print("  size      : {:.2f} MB".format(size_mb))
    print("  scripts   : {} source files embedded".format(len(embedded)))
    info = map_core.counts()
    print("  world     : {} areas, {} stations, {} story items, {} waypoints".format(
        info["areas"], info["stations"], info["story"], info["waypoints"]))
    return OUT, embedded


if __name__ == "__main__":
    build()
