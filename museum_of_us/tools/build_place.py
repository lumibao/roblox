#!/usr/bin/env python3
"""Compiles THE MUSEUM OF US into a Roblox Studio place file.

    python3 tools/build_place.py

Reads src/ (Luau), builds the building with tools/building.py, writes
MuseumOfUs.rbxlx next to this project folder. Nothing here is hand-placed in
Studio: the place is a reproducible artefact, so a geometry fix is a one-line
change and a rebuild.
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))

from rbxlx_core import DomFactory, Node, cf_euler
import building
import world as openworld
from museum_core import deg

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
OUT = ROOT / "MuseumOfUs.rbxlx"
WORLD_MAP = ROOT / "assets" / "world_map.json"

SERVICE_ORDER = ["ReplicatedFirst", "ReplicatedStorage", "ServerScriptService",
                 "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer",
                 "SoundService"]


def script_class(filename):
    if filename.endswith(".server.lua"):
        return "Script"
    if filename.endswith(".client.lua"):
        return "LocalScript"
    return "ModuleScript"


def script_name(filename):
    name = filename
    for suffix in (".server.lua", ".client.lua", ".lua"):
        if name.endswith(suffix):
            return name[: -len(suffix)]
    return name


def build_lighting(df):
    lighting = Node("Lighting", df.next_ref())
    lighting.props.append(df.xml_str("Name", "Lighting"))
    lighting.props.append(df.xml_color3("Ambient", 26, 24, 24))
    lighting.props.append(df.xml_color3("OutdoorAmbient", 34, 32, 36))
    lighting.props.append(df.xml_color3("ColorShift_Top", 255, 226, 190))
    lighting.props.append(df.xml_color3("ColorShift_Bottom", 20, 20, 24))
    lighting.props.append(df.xml_float("Brightness", 0.9))
    lighting.props.append(df.xml_float("ClockTime", 21.0))
    lighting.props.append(df.xml_float("GeographicLatitude", 14.6))
    lighting.props.append(df.xml_bool("GlobalShadows", True))
    lighting.props.append(df.xml_float("EnvironmentDiffuseScale", 0.25))
    lighting.props.append(df.xml_float("EnvironmentSpecularScale", 0.35))
    lighting.props.append(df.xml_float("ExposureCompensation", -0.15))

    atmosphere = Node("Atmosphere", df.next_ref())
    atmosphere.props.append(df.xml_str("Name", "Atmosphere"))
    atmosphere.props.append(df.xml_float("Density", 0.36))
    atmosphere.props.append(df.xml_color3("Color", 214, 204, 196))
    atmosphere.props.append(df.xml_color3("Decay", 44, 40, 44))
    atmosphere.props.append(df.xml_float("Glare", 0.0))
    atmosphere.props.append(df.xml_float("Haze", 0.6))
    lighting.add(atmosphere)

    bloom = Node("BloomEffect", df.next_ref())
    bloom.props.append(df.xml_str("Name", "BloomEffect"))
    bloom.props.append(df.xml_float("Intensity", 0.6))
    bloom.props.append(df.xml_float("Size", 26.0))
    bloom.props.append(df.xml_float("Threshold", 0.92))
    lighting.add(bloom)

    colour = Node("ColorCorrectionEffect", df.next_ref())
    colour.props.append(df.xml_str("Name", "ColorCorrectionEffect"))
    colour.props.append(df.xml_float("Brightness", -0.02))
    colour.props.append(df.xml_float("Contrast", 0.12))
    colour.props.append(df.xml_float("Saturation", -0.06))
    colour.props.append(df.xml_color3("TintColor", 255, 246, 232))
    lighting.add(colour)

    depth = Node("DepthOfFieldEffect", df.next_ref())
    depth.props.append(df.xml_str("Name", "DepthOfFieldEffect"))
    depth.props.append(df.xml_float("FocusDistance", 34.0))
    depth.props.append(df.xml_float("InFocusRadius", 40.0))
    depth.props.append(df.xml_float("FarIntensity", 0.32))
    depth.props.append(df.xml_float("NearIntensity", 0.12))
    lighting.add(depth)

    sunrays = Node("SunRaysEffect", df.next_ref())
    sunrays.props.append(df.xml_str("Name", "SunRaysEffect"))
    sunrays.props.append(df.xml_float("Intensity", 0.06))
    sunrays.props.append(df.xml_float("Spread", 0.9))
    lighting.add(sunrays)
    return lighting


def build_workspace(df):
    ws = Node("Workspace", df.next_ref())
    ws.props.append(df.xml_str("Name", "Workspace"))
    # Instance streaming on: the world is large and the player only ever needs
    # the part of it they can see. The museum is streamed Persistently (set below)
    # because a building that pops in around you breaks the whole illusion.
    ws.props.append(df.xml_bool("StreamingEnabled", True))
    ws.props.append(df.xml_float("StreamingPauseMode", 0))
    ws.props.append(df.xml_float("StreamingMinRadius", 512.0))
    ws.props.append(df.xml_float("StreamingTargetRadius", 1024.0))
    ws.props.append(df.xml_float("Gravity", 180.0))
    terrain = Node("Terrain", df.next_ref())
    terrain.props.append(df.xml_str("Name", "Terrain"))
    terrain.props.append(df.xml_bool("Anchored", True))
    ws.add(terrain)
    return ws


def service_node(df, name):
    node = Node(name, df.next_ref())
    node.props.append(df.xml_str("Name", name))
    return node


def embed_scripts(df, services):
    folders = {}

    def ensure_folder(parent, name):
        key = (parent.ref, name)
        if key not in folders:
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
    museum = building.build_all(df, ws)
    # ModelStreamingMode 2 = Persistent: always present on every client
    museum.props.append(df.xml_token("ModelStreamingMode", 2))
    world_root, manifest = openworld.build_world(df, ws)
    openworld.write_manifest(manifest, WORLD_MAP)
    lighting = build_lighting(df)

    services = {"Workspace": ws}
    for name in SERVICE_ORDER:
        if name == "SoundService":
            node = service_node(df, name)
            node.props.append(df.xml_token("AmbientReverb", 6))
            services[name] = node
        else:
            services[name] = service_node(df, name)

    starter_player = services["StarterPlayer"]
    starter_player.props.append(df.xml_float("CameraMaxZoomDistance", 26.0))
    starter_player.props.append(df.xml_float("CameraMinZoomDistance", 4.0))

    embedded = embed_scripts(df, services)

    ordered = [ws, lighting] + [services[name] for name in SERVICE_ORDER]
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
    print("  world     : {} districts, {} memories, {} connectors".format(
        len(manifest["districts"]), manifest["memory_count"],
        len(manifest["connectors"])))
    return 0


if __name__ == "__main__":
    sys.exit(build())
