#!/usr/bin/env python3
"""
build_place.py
Builds THREE_YEARS_A_THOUSAND_MEMORIES.rbxlx from source.

    python3 tools/build_place.py

What it does
------------
1. Creates the DataModel services a Studio place needs.
2. Generates the nine regions (hub + eight chapters) with chapters.py.
3. Writes lighting, atmosphere and post effects with a neutral dusk baseline
   (LightingController re-tunes them per chapter at runtime).
4. Embeds every Luau file from src/ into the correct service as
   Script / LocalScript / ModuleScript, preserving folder structure.
5. Adds a ProjectGuide module inside the place explaining where to edit.

Output: ../ThreeYears_A_Thousand_Memories.rbxlx (repository root of this project)
"""

import math
import sys
from pathlib import Path

from rbxlx_core import DomFactory, Node, cf_identity, cf_euler
import chapters

TOOLS_DIR = Path(__file__).resolve().parent
PROJECT_DIR = TOOLS_DIR.parent
SRC_DIR = PROJECT_DIR / "src"
OUT_PATH = PROJECT_DIR / "ThreeYears_A_Thousand_Memories.rbxlx"

PLACE_NAME = "ThreeYears_A_Thousand_Memories"


# ---------------------------------------------------------------------------
# Script embedding
# ---------------------------------------------------------------------------
def add_script(df, parent, class_name, name, source, attrs=None):
    node = Node(class_name, df.next_ref())
    node.props.append(df.xml_str("Name", name))
    node.props.append(df.xml_protected("Source", source))
    if attrs:
        node.props.append(df.xml_attrs(attrs))
    parent.add(node)
    return node


def script_class_for(path: Path, default="ModuleScript"):
    name = path.name
    if name.endswith(".server.lua"):
        return "Script", name[: -len(".server.lua")]
    if name.endswith(".client.lua"):
        return "LocalScript", name[: -len(".client.lua")]
    return default, name[: -len(".lua")]


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def embed_tree(df, source_dir: Path, parent, default_class="ModuleScript"):
    """Recursively mirrors a source directory into the place."""
    if not source_dir.exists():
        return
    for entry in sorted(source_dir.iterdir()):
        if entry.name.startswith("."):
            continue
        if entry.is_dir():
            folder = df.folder(parent, entry.name)
            embed_tree(df, entry, folder, default_class)
        elif entry.suffix == ".lua":
            class_name, script_name = script_class_for(entry, default_class)
            add_script(df, parent, class_name, script_name, read(entry))


# ---------------------------------------------------------------------------
# DataModel
# ---------------------------------------------------------------------------
PROJECT_GUIDE = """
--[[
	ProjectGuide — read me first.

	THREE YEARS, A THOUSAND MEMORIES
	Generated from source in the repository; every script below is the same
	file you can edit in the repo and rebuild with tools/build_place.py.

	WHERE TO EDIT THINGS
	--------------------
	Names, dates, tuning ........ ReplicatedStorage.Shared.Config
	Chapter text, memories, camera shots .... ReplicatedStorage.Shared.StoryData
	The final letter ............ ReplicatedStorage.Shared.LetterContent
	Photos / screenshots / video  ReplicatedStorage.Shared.MediaRegistry
	Music and sound effects ..... ReplicatedStorage.Shared.AudioRegistry
	Lighting per chapter ........ ReplicatedStorage.Shared.Palettes
	Character animation clips ... ReplicatedStorage.Shared.Poses

	WORLD LAYOUT
	------------
	Workspace.ThreeYears.World holds one folder per region:
		Hub, Chapter1_School, Chapter2_Street, Chapter3_Feb25,
		Chapter4_Museum, Chapter5_Rain, Chapter6_Night,
		Chapter7_Gallery, Chapter8_Garden
	Each folder contains its geometry, prompts, photo frames and markers.

	MARKERS (move these in Studio to re-frame anything)
	--------------------------------------------------
	Arrive_Ch1..8 / Arrive_Hub   where the player lands
	CAM_* / LOOK_*               camera positions and look targets
	Rig_*                        the two characters in each chapter

	PROMPTS carry attributes TYKind / TYTarget / TYChapter. The server reads
	them in ServerScriptService.Services.InteractionService.

	DEVELOPER COMMANDS (in chat, owner only)
	----------------------------------------
	/ty help   /ty unlockall   /ty reset   /ty media   /ty hub
	/ty rigs   /ty clip <rig> <clip>
]]

return nil
"""


def build():
    df = DomFactory()

    # ---------------- Workspace ----------------
    workspace = Node("Workspace", df.next_ref())
    workspace.props.append(df.xml_str("Name", "Workspace"))
    workspace.props.append(df.xml_bool("StreamingEnabled", False))
    workspace.props.append(df.xml_bool("FilteringEnabled", True))
    workspace.props.append(df.xml_float("Gravity", 196.2))
    workspace.props.append(df.xml_float("FallenPartsDestroyHeight", -300.0))
    workspace.props.append(df.xml_float("RespawnTime", 2.0))

    terrain = Node("Terrain", df.next_ref())
    terrain.props.append(df.xml_str("Name", "Terrain"))
    terrain.props.append(df.xml_bool("Anchored", True))
    workspace.add(terrain)

    spawn = Node("SpawnLocation", df.next_ref())
    spawn.props.append(df.xml_str("Name", "MemoryThresholdSpawn"))
    spawn.props.append(df.xml_bool("Anchored", True))
    spawn.props.append(df.xml_bool("CanCollide", True))
    spawn.props.append(df.xml_bool("Neutral", True))
    spawn.props.append(df.xml_bool("Enabled", True))
    spawn.props.append(df.xml_bool("AllowTeamChangeOnTouch", False))
    spawn.props.append(df.xml_float("Duration", 0.0))
    spawn.props.append(df.xml_token("Material", 784))  # Marble
    spawn.props.append(df.xml_token("TopSurface", 0))
    spawn.props.append(df.xml_token("BottomSurface", 0))
    spawn.props.append(df.xml_token("formFactorRaw", 1))
    spawn.props.append(df.xml_token("shape", 1))
    spawn.props.append(df.xml_float("Transparency", 1.0))
    spawn.props.append(df.xml_vec3("size", 16.0, 1.2, 16.0))
    spawn.props.append(df.xml_cf("CFrame", cf_euler(0.0, 2.6, 40.0)))
    workspace.add(spawn)

    root = df.folder(workspace, "ThreeYears")
    world = df.folder(root, "World")
    regions = chapters.build_all(df, world)
    print("   regions built:", ", ".join(str(k) for k in sorted(regions.keys(), key=str)))

    markers = df.folder(root, "Markers")
    markers.props.append(df.xml_attrs({"TYNote": "Runtime markers live inside each region folder; this folder is for your own additions."}))

    # ---------------- Lighting ----------------
    lighting = Node("Lighting", df.next_ref())
    lighting.props.append(df.xml_str("Name", "Lighting"))
    lighting.props.append(df.xml_color3("Ambient", 96, 88, 112))
    lighting.props.append(df.xml_color3("OutdoorAmbient", 128, 118, 146))
    lighting.props.append(df.xml_float("Brightness", 2.2))
    lighting.props.append(df.xml_float("ClockTime", 18.2))
    lighting.props.append(df.xml_float("GeographicLatitude", 22.0))
    lighting.props.append(df.xml_bool("GlobalShadows", True))
    lighting.props.append(df.xml_float("ShadowSoftness", 0.35))
    lighting.props.append(df.xml_float("ExposureCompensation", 0.1))
    lighting.props.append(df.xml_float("EnvironmentDiffuseScale", 0.35))
    lighting.props.append(df.xml_float("EnvironmentSpecularScale", 0.5))

    atmosphere = Node("Atmosphere", df.next_ref())
    atmosphere.props.append(df.xml_str("Name", "TY_Atmosphere"))
    atmosphere.props.append(df.xml_float("Density", 0.32))
    atmosphere.props.append(df.xml_float("Offset", 0.1))
    atmosphere.props.append(df.xml_color3("Color", 196, 186, 206))
    atmosphere.props.append(df.xml_color3("Decay", 118, 108, 138))
    atmosphere.props.append(df.xml_float("Glare", 0.15))
    atmosphere.props.append(df.xml_float("Haze", 1.6))
    lighting.add(atmosphere)

    bloom = Node("BloomEffect", df.next_ref())
    bloom.props.append(df.xml_str("Name", "TY_Bloom"))
    bloom.props.append(df.xml_float("Intensity", 0.5))
    bloom.props.append(df.xml_float("Size", 26.0))
    bloom.props.append(df.xml_float("Threshold", 0.92))
    lighting.add(bloom)

    color_correction = Node("ColorCorrectionEffect", df.next_ref())
    color_correction.props.append(df.xml_str("Name", "TY_ColorCorrection"))
    color_correction.props.append(df.xml_float("Contrast", 0.06))
    color_correction.props.append(df.xml_float("Saturation", 0.05))
    color_correction.props.append(df.xml_color3("TintColor", 252, 246, 240))
    lighting.add(color_correction)

    depth_of_field = Node("DepthOfFieldEffect", df.next_ref())
    depth_of_field.props.append(df.xml_str("Name", "TY_DepthOfField"))
    depth_of_field.props.append(df.xml_float("FarIntensity", 0.28))
    depth_of_field.props.append(df.xml_float("FocusDistance", 60.0))
    depth_of_field.props.append(df.xml_float("InFocusRadius", 60.0))
    depth_of_field.props.append(df.xml_float("NearIntensity", 0.12))
    lighting.add(depth_of_field)

    sun_rays = Node("SunRaysEffect", df.next_ref())
    sun_rays.props.append(df.xml_str("Name", "TY_SunRays"))
    sun_rays.props.append(df.xml_float("Intensity", 0.1))
    sun_rays.props.append(df.xml_float("Spread", 0.8))
    lighting.add(sun_rays)

    # ---------------- Services ----------------
    replicated_first = Node("ReplicatedFirst", df.next_ref())
    replicated_first.props.append(df.xml_str("Name", "ReplicatedFirst"))

    replicated_storage = Node("ReplicatedStorage", df.next_ref())
    replicated_storage.props.append(df.xml_str("Name", "ReplicatedStorage"))
    shared = df.folder(replicated_storage, "Shared")
    embed_tree(df, SRC_DIR / "ReplicatedStorage" / "Shared", shared, "ModuleScript")
    add_script(df, replicated_storage, "ModuleScript", "ProjectGuide", PROJECT_GUIDE.strip())

    server_script_service = Node("ServerScriptService", df.next_ref())
    server_script_service.props.append(df.xml_str("Name", "ServerScriptService"))
    services_folder = df.folder(server_script_service, "Services")
    embed_tree(df, SRC_DIR / "ServerScriptService" / "Services", services_folder, "ModuleScript")
    for entry in sorted((SRC_DIR / "ServerScriptService").glob("*.server.lua")):
        class_name, script_name = script_class_for(entry)
        add_script(df, server_script_service, class_name, script_name, read(entry))

    server_storage = Node("ServerStorage", df.next_ref())
    server_storage.props.append(df.xml_str("Name", "ServerStorage"))

    starter_gui = Node("StarterGui", df.next_ref())
    starter_gui.props.append(df.xml_str("Name", "StarterGui"))
    starter_gui.props.append(df.xml_bool("ResetPlayerGuiOnSpawn", False))

    starter_pack = Node("StarterPack", df.next_ref())
    starter_pack.props.append(df.xml_str("Name", "StarterPack"))

    starter_player = Node("StarterPlayer", df.next_ref())
    starter_player.props.append(df.xml_str("Name", "StarterPlayer"))
    starter_player.props.append(df.xml_float("CharacterWalkSpeed", 15.0))
    starter_player.props.append(df.xml_float("CharacterJumpPower", 42.0))
    starter_player.props.append(df.xml_float("CameraMaxZoomDistance", 40.0))
    starter_player.props.append(df.xml_float("CameraMinZoomDistance", 6.0))
    starter_player.props.append(df.xml_bool("CharacterUseJumpPower", True))

    starter_player_scripts = df.folder(starter_player, "StarterPlayerScripts")
    for entry in sorted((SRC_DIR / "StarterPlayer" / "StarterPlayerScripts").glob("*.client.lua")):
        class_name, script_name = script_class_for(entry)
        add_script(df, starter_player_scripts, class_name, script_name, read(entry))
    embed_tree(df, SRC_DIR / "StarterPlayer" / "StarterPlayerScripts" / "Controllers",
               df.folder(starter_player_scripts, "Controllers"), "ModuleScript")

    starter_character_scripts = df.folder(starter_player, "StarterCharacterScripts")

    sound_service = Node("SoundService", df.next_ref())
    sound_service.props.append(df.xml_str("Name", "SoundService"))
    sound_service.props.append(df.xml_token("AmbientReverb", 6))  # ConcertHall, very subtle
    sound_service.props.append(df.xml_float("DistanceFactor", 3.33))
    sound_service.props.append(df.xml_float("RolloffScale", 1.0))

    embed_tree(df, SRC_DIR / "ReplicatedFirst", replicated_first, "LocalScript")

    services = [
        workspace, lighting, replicated_first, replicated_storage,
        server_script_service, server_storage, starter_gui, starter_pack,
        starter_player, sound_service,
    ]

    # ---------------- Write ----------------
    with open(OUT_PATH, "w", encoding="utf-8", buffering=1024 * 1024) as fp:
        fp.write('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
                 'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
                 'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n')
        fp.write("\t<External>null</External>\n")
        fp.write("\t<External>nil</External>\n")
        fp.write('\t<Meta name="ExplicitAutoJoints">true</Meta>\n')
        for service in services:
            service.write_xml(fp)
        fp.write("</roblox>\n")

    size_mb = OUT_PATH.stat().st_size / (1024 * 1024)
    print(f"\nBuilt {OUT_PATH.name}")
    print(f"  instances : {df.total_instances:,}")
    print(f"  size      : {size_mb:.2f} MB")
    return OUT_PATH


if __name__ == "__main__":
    build()
