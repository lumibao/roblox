#!/usr/bin/env python3
"""
verify_place.py
Static verification for the generated place and its source.

    python3 tools/verify_place.py

Checks performed (all stdlib only, no Roblox install required):

 1. The .rbxlx is well-formed XML with the expected DataModel services.
 2. Every script that exists in src/ was embedded, and no embedded script is
    empty.
 3. Every world marker referenced by StoryData.lua (arrival points, camera
    markers, prompt hosts, rig names) actually exists in the place.
 4. Every ProximityPrompt carries a valid TYKind/TYTarget/TYChapter and points
    at a memory that exists in StoryData.
 5. Every media id referenced by StoryData.MediaLinks exists in MediaRegistry,
    and reports how many are still empty.
 6. Every `require()` in the Luau source resolves to a ModuleScript that was
    actually embedded (catches the classic "require path typo" at build time).
 7. Animation clips referenced by StoryData.RigCues / casts / finale exist in
    Poses.lua.

Exit code is non-zero when a hard check fails, so it can gate a build.
"""

import base64
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
SRC_DIR = PROJECT_DIR / "src"
PLACE = PROJECT_DIR / "ThreeYears_A_Thousand_Memories.rbxlx"

HARD_FAILURES = []
WARNINGS = []
INFO = []


def fail(message):
    HARD_FAILURES.append(message)


def warn(message):
    WARNINGS.append(message)


def info(message):
    INFO.append(message)


# ---------------------------------------------------------------------------
# Attribute decoding (matches rbxlx_core.encode_attributes)
# ---------------------------------------------------------------------------
def decode_attributes(blob):
    if not blob:
        return {}
    try:
        raw = base64.b64decode(blob)
    except Exception:
        return {}
    attrs = {}
    try:
        (count,) = struct.unpack_from("<I", raw, 0)
        offset = 4
        for _ in range(count):
            (key_len,) = struct.unpack_from("<I", raw, offset)
            offset += 4
            key = raw[offset:offset + key_len].decode("utf-8")
            offset += key_len
            kind = raw[offset]
            offset += 1
            if kind == 0x03:
                attrs[key] = raw[offset] == 1
                offset += 1
            elif kind == 0x06:
                (value,) = struct.unpack_from("<d", raw, offset)
                attrs[key] = value
                offset += 8
            elif kind == 0x02:
                (str_len,) = struct.unpack_from("<I", raw, offset)
                offset += 4
                attrs[key] = raw[offset:offset + str_len].decode("utf-8")
                offset += str_len
            else:
                break
    except Exception:
        return attrs
    return attrs


# ---------------------------------------------------------------------------
# Load the place
# ---------------------------------------------------------------------------
def load_place():
    if not PLACE.exists():
        fail(f"Place file missing: {PLACE.name} (run tools/build_place.py)")
        return None
    try:
        tree = ET.parse(PLACE)
    except ET.ParseError as error:
        fail(f"Place is not well-formed XML: {error}")
        return None
    return tree.getroot()


class Instance:
    __slots__ = ("class_name", "name", "props", "children", "parent")

    def __init__(self, class_name, name, props, parent):
        self.class_name = class_name
        self.name = name
        self.props = props
        self.children = []
        self.parent = parent

    def path(self):
        parts = []
        node = self
        while node is not None:
            parts.append(node.name)
            node = node.parent
        return ".".join(reversed(parts))

    def walk(self):
        yield self
        for child in self.children:
            yield from child.walk()

    def find(self, name):
        for descendant in self.walk():
            if descendant.name == name:
                return descendant
        return None


def parse_instances(root):
    all_instances = []

    def build(item, parent):
        class_name = item.get("class")
        name = "?"
        props = {}
        for properties in item.findall("Properties"):
            for prop in properties:
                key = prop.get("name")
                text = prop.text or ""
                props[key] = text
                if key == "Name":
                    name = text
        instance = Instance(class_name, name, props, parent)
        all_instances.append(instance)
        if parent is not None:
            parent.children.append(instance)
        for child_item in item.findall("Item"):
            build(child_item, instance)
        return instance

    services = {}
    for item in root.findall("Item"):
        instance = build(item, None)
        services[instance.name] = instance
    return services, all_instances


# ---------------------------------------------------------------------------
# Source helpers
# ---------------------------------------------------------------------------
def read(path):
    return path.read_text(encoding="utf-8")


def strip_comments(source):
    """Removes Luau comments so documentation examples are not counted as data."""
    source = re.sub(r"--\[\[.*?\]\]", "", source, flags=re.S)
    source = re.sub(r"--\[=+\[.*?\]=+\]", "", source, flags=re.S)
    source = re.sub(r"--[^\n]*", "", source)
    return source


def extract_lua_string_set(source, key_pattern):
    return set(re.findall(key_pattern + r'\s*=\s*"([^"]+)"', source))


def extract_memory_ids(story_source):
    ids = set()
    for block in re.findall(r'id = "(ch\d_[a-z0-9_]+)"', story_source):
        ids.add(block)
    return ids


def extract_prompt_hosts(story_source):
    """Prompt hosts for enabled memories only (disabled memories are not built)."""
    hosts = set()
    blocks = re.split(r'\n\t\t\t\{\n\t\t\t\tid = "', story_source)
    for block in blocks[1:]:
        if "enabled = false" in block:
            continue
        match = re.search(r'prompt\s*=\s*"([^"]+)"', block)
        if match:
            hosts.add(match.group(1))
    return hosts


def extract_world_refs(story_source):
    refs = set()
    for key in ("fromPart", "toPart", "lookPart", "lookToPart", "arrival", "gateId"):
        refs |= extract_lua_string_set(story_source, key)
    refs |= extract_prompt_hosts(story_source)
    return refs


def extract_rig_names(story_source):
    refs = set(re.findall(r'rig\s*=\s*"([^"]+)"', story_source))
    refs |= set(re.findall(r'"(Rig_[A-Za-z0-9_]+)"', story_source))
    return refs


def extract_clip_names(*sources):
    clips = set()
    for source in sources:
        clips |= set(re.findall(r'clip\s*=\s*"([A-Za-z0-9_]+)"', source))
    return clips


def extract_pose_clip_definitions(poses_source):
    return set(re.findall(r"Poses\.Clips\.([A-Za-z0-9_]+)\s*=", poses_source))


def extract_media_links(story_source):
    ids = set()
    block = re.search(r"StoryData\.MediaLinks = \{(.*?)\n\}", story_source, re.S)
    if not block:
        return ids
    for line in block.group(1).splitlines():
        ids |= set(re.findall(r'"([a-z0-9_]+)"', line))
    return ids


def extract_registry_keys(media_source):
    keys = set(re.findall(r'\["([a-z0-9_]+)"\]\s*=\s*\{', media_source))
    return keys


# ---------------------------------------------------------------------------
# require() resolution
# ---------------------------------------------------------------------------
REQUIRE_PATTERN = re.compile(r"require\s*\(\s*([^()]*(?:\([^()]*\))?[^()]*)\s*\)")
ALIAS_PATTERN = re.compile(
    r'local\s+([A-Za-z0-9_]+)\s*=\s*(game:GetService\("[^"]+"\)|script[\w.:"()\s]*)'
)


def resolve_tokens(node, expression):
    """Walks .Foo / :WaitForChild("Foo") / ["Foo"] / .Parent after a base."""
    tokens = re.findall(r'\.([A-Za-z0-9_]+)|:WaitForChild\("([^"]+)"\)|\[\s*"([^"]+)"\s*\]', expression)
    for dot_name, wait_name, bracket_name in tokens:
        name = dot_name or wait_name or bracket_name
        if not name:
            continue
        if name == "Parent":
            node = node.parent
            if node is None:
                return None, "walked above the service root"
            continue
        child = node.find(name) if node is not None else None
        if child is None:
            return None, f"{name} is not a child of {node.path() if node else '?'}"
        node = child
    return node, None


def resolve_expression(expression, instance, aliases):
    expression = expression.strip()
    if expression.startswith("script"):
        return resolve_tokens(instance, expression[len("script"):])
    if expression.startswith("game:GetService("):
        match = re.match(r'game:GetService\("([^"]+)"\)', expression)
        if not match:
            return None, "unparsable GetService call"
        service_name = match.group(1)
        node = ROOT_SERVICES.get(service_name)
        if node is None:
            return None, f"service {service_name} not found in the place"
        return resolve_tokens(node, expression[match.end():])
    head = re.match(r'([A-Za-z0-9_]+)', expression)
    if head and head.group(1) in aliases:
        node = aliases[head.group(1)]
        return resolve_tokens(node, expression[head.end():])
    return None, "expression not statically resolvable"


def build_aliases(source, instance):
    aliases = {}
    for match in ALIAS_PATTERN.finditer(source):
        name, expression = match.group(1), match.group(2)
        target, _ = resolve_expression(expression, instance, aliases)
        if target is not None:
            aliases[name] = target
    return aliases


# ---------------------------------------------------------------------------
# Main verification
# ---------------------------------------------------------------------------
ROOT_SERVICES = {}

EXPECTED_SERVICES = [
    "Workspace", "Lighting", "ReplicatedFirst", "ReplicatedStorage",
    "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack",
    "StarterPlayer", "SoundService",
]


def verify():
    global ROOT_SERVICES
    root = load_place()
    if root is None:
        return

    services, all_instances = parse_instances(root)
    ROOT_SERVICES = services

    for service_name in EXPECTED_SERVICES:
        if service_name not in services:
            fail(f"Service missing from the place: {service_name}")

    counts = {}
    for instance in all_instances:
        counts[instance.class_name] = counts.get(instance.class_name, 0) + 1
    info("instance count: {:,}".format(len(all_instances)))
    for class_name in sorted(counts):
        if counts[class_name] >= 20 or class_name in (
            "Script", "LocalScript", "ModuleScript", "ProximityPrompt", "SurfaceGui",
        ):
            info(f"  {class_name:<20} {counts[class_name]}")

    # ---- scripts embedded -------------------------------------------------
    source_scripts = []
    for path in sorted(SRC_DIR.rglob("*.lua")):
        source_scripts.append(path)
    embedded_scripts = [i for i in all_instances if i.class_name in ("Script", "LocalScript", "ModuleScript")]
    info(f"scripts: {len(source_scripts)} in src/, {len(embedded_scripts)} embedded")

    embedded_by_name = {}
    for instance in embedded_scripts:
        embedded_by_name.setdefault(instance.name, []).append(instance)

    for path in source_scripts:
        if path.name.endswith(".server.lua") or path.name.endswith(".client.lua"):
            expected = re.sub(r"\.(server|client)\.lua$", "", path.name)
        else:
            expected = path.stem
        if expected not in embedded_by_name:
            fail(f"script in src/ was not embedded: {path.relative_to(PROJECT_DIR)}")

    empty = [i for i in embedded_scripts if not (i.props.get("Source") or "").strip()]
    if empty:
        fail(f"{len(empty)} embedded script(s) have empty Source")

    # ---- world references -------------------------------------------------
    story_source = strip_comments(read(SRC_DIR / "ReplicatedStorage/Shared/StoryData.lua"))
    poses_source = strip_comments(read(SRC_DIR / "ReplicatedStorage/Shared/Poses.lua"))
    media_source = strip_comments(read(SRC_DIR / "ReplicatedStorage/Shared/MediaRegistry.lua"))
    chapter_source = read(PROJECT_DIR / "tools/chapters.py")

    world_names = set()
    workspace_service = services.get("Workspace")
    if workspace_service is not None:
        for instance in workspace_service.walk():
            world_names.add(instance.name)

    refs = extract_world_refs(story_source)
    missing_refs = sorted(r for r in refs if r not in world_names)
    if missing_refs:
        for name in missing_refs:
            fail(f"StoryData references a world object that does not exist: {name}")

    rig_names = extract_rig_names(story_source)
    missing_rigs = sorted(r for r in rig_names if r not in world_names)
    if missing_rigs:
        for name in missing_rigs:
            fail(f"StoryData references a rig that does not exist: {name}")

    # rigs must carry the TYRig attribute so RigService can find them
    rig_models = {i.name: i for i in all_instances if i.class_name == "Model" and i.name.startswith("Rig_")}
    for name in sorted(rig_names):
        model = rig_models.get(name)
        if model is None:
            continue
        attrs = decode_attributes(model.props.get("AttributesSerialize", ""))
        if attrs.get("TYRig") is not True:
            fail(f"rig {name} is missing the TYRig attribute (RigService will not animate it)")
        motors = {c.name for c in model.walk() if c.class_name == "Motor6D"}
        required = {"Root", "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip"}
        if not required.issubset(motors):
            fail(f"rig {name} is missing R15 joints: {sorted(required - motors)}")

    # ---- prompts ----------------------------------------------------------
    memory_ids = extract_memory_ids(story_source)
    prompts = [i for i in all_instances if i.class_name == "ProximityPrompt"]
    info(f"proximity prompts: {len(prompts)}")
    kinds = {}
    for prompt in prompts:
        attrs = decode_attributes(prompt.props.get("AttributesSerialize", ""))
        kind = attrs.get("TYKind")
        target = attrs.get("TYTarget")
        kinds[kind] = kinds.get(kind, 0) + 1
        if not kind:
            fail(f"prompt {prompt.path()} has no TYKind attribute")
            continue
        if kind == "Memory":
            if target not in memory_ids:
                fail(f"prompt {prompt.parent.path() if prompt.parent else '?'} points at unknown memory id {target!r}")
        if kind == "ChapterGate":
            try:
                number = int(attrs.get("TYChapter"))
            except (TypeError, ValueError):
                fail(f"gate prompt {prompt.path()} has no numeric TYChapter")
                continue
            if not 1 <= number <= 8:
                fail(f"gate prompt {prompt.path()} has out-of-range chapter {number}")
    info("prompt kinds: " + ", ".join(f"{k}={v}" for k, v in sorted(kinds.items()) if k))

    # ---- media ------------------------------------------------------------
    link_ids = extract_media_links(story_source)
    registry_keys = extract_registry_keys(media_source)
    registry_keys |= {f"monthsary_{i:02d}" for i in range(1, 37)}
    unknown_media = sorted(i for i in link_ids if i not in registry_keys)
    for media_id in unknown_media:
        fail(f"StoryData.MediaLinks references a media id missing from MediaRegistry: {media_id}")

    configured = re.findall(r'\["([a-z0-9_]+)"\]\s*=\s*\{[^}]*?\bid = (\d+)', media_source)
    filled = [c for c in configured if int(c[1]) > 0]
    info(f"media slots: {len(registry_keys)} total, {len(filled)} with an uploaded asset id")

    frames = [i for i in all_instances if decode_attributes(i.props.get("AttributesSerialize", "")).get("TYMediaId")]
    if not frames:
        fail("no photo frames with a TYMediaId attribute were generated")
    info(f"photo frames in world: {len(frames)}")

    # monthsary frames must exist by name
    for index in range(1, 37):
        if f"MonthFrame_{index:02d}" not in world_names:
            fail(f"monthsary frame MonthFrame_{index:02d} missing from the gallery")

    # ---- animation clips --------------------------------------------------
    clip_defs = {c.lower() for c in extract_pose_clip_definitions(poses_source)}
    used_clips = extract_clip_names(story_source)
    cast_clips = set(re.findall(r'clip = "([A-Za-z0-9_]+)"', chapter_source))
    used_clips |= cast_clips
    missing_clips = sorted(c for c in used_clips if c.lower() not in clip_defs)
    for clip in missing_clips:
        fail(f"animation clip used by StoryData/chapters does not exist in Poses.lua: {clip}")

    # ---- require() resolution --------------------------------------------
    unresolved = []
    for instance in embedded_scripts:
        source = instance.props.get("Source") or ""
        aliases = build_aliases(source, instance)
        for expression in REQUIRE_PATTERN.findall(source):
            if not expression.strip() or expression.strip().startswith("("):
                continue
            target, error = resolve_expression(expression, instance, aliases)
            if target is None:
                unresolved.append((instance.path(), expression.strip(), error))
    if unresolved:
        for path, expression, error in unresolved:
            warn(f"could not resolve require({expression}) in {path}: {error}")


    # ---- camera sanity ----------------------------------------------------
    def part_cframe(instance):
        cf = instance.props.get("CFrame")
        if not cf:
            return None
        root = ET.fromstring("<x>" + cf + "</x>")
        values = {child.tag: float(child.text) for child in root}
        return values

    def part_size(instance):
        size = instance.props.get("size")
        if not size:
            return None
        root = ET.fromstring("<x>" + size + "</x>")
        return {child.tag: float(child.text) for child in root}

    solid_parts = []
    for instance in all_instances:
        if instance.class_name not in ("Part", "WedgePart"):
            continue
        cframe = part_cframe(instance)
        size = part_size(instance)
        if not cframe or not size:
            continue
        transparency = float(instance.props.get("Transparency", "0") or 0)
        if transparency >= 0.9:
            continue
        solid_parts.append((instance.name, cframe, size))

    world_markers = {}
    for instance in all_instances:
        if instance.name.startswith(("CAM_", "LOOK_")):
            cframe = part_cframe(instance)
            if cframe:
                world_markers[instance.name] = cframe

    for name, cframe in world_markers.items():
        if cframe["Y"] < 1.0:
            warn(f"camera marker {name} sits below eye height (Y={cframe['Y']:.1f})")
        for solid_name, solid_cframe, solid_size in solid_parts:
            half_x, half_y, half_z = solid_size["X"] / 2.0, solid_size["Y"] / 2.0, solid_size["Z"] / 2.0
            if (abs(cframe["X"] - solid_cframe["X"]) < half_x - 0.25
                    and abs(cframe["Y"] - solid_cframe["Y"]) < half_y - 0.25
                    and abs(cframe["Z"] - solid_cframe["Z"]) < half_z - 0.25):
                warn(f"camera marker {name} is inside solid part {solid_name}")
                break

    for chapter_source_block in re.findall(r"\{ fromPart = \"([^\"]+)\"[^}]*?lookPart = \"([^\"]+)\"", story_source):
        cam, look = chapter_source_block
        if cam in world_markers and look in world_markers:
            a, b = world_markers[cam], world_markers[look]
            distance = ((a["X"] - b["X"]) ** 2 + (a["Y"] - b["Y"]) ** 2 + (a["Z"] - b["Z"]) ** 2) ** 0.5
            if distance < 8.0:
                warn(f"shot {cam} -> {look} is only {distance:.1f} studs (very tight framing)")
            if distance > 260.0:
                warn(f"shot {cam} -> {look} is {distance:.1f} studs away (far outside the haze)")

    # ---- marker duplication ---------------------------------------------
    name_counts = {}
    for instance in all_instances:
        if instance.name.startswith(("CAM_", "LOOK_", "Arrive_", "Memory_", "Gate_", "Rig_")):
            name_counts[instance.name] = name_counts.get(instance.name, 0) + 1
    duplicates = {k: v for k, v in name_counts.items() if v > 1}
    for name, count in duplicates.items():
        warn(f"marker name {name} appears {count} times (WorldRefs will use the first)")


def main():
    verify()
    print("=" * 74)
    for line in INFO:
        print("  " + line)
    print("-" * 74)
    if WARNINGS:
        print(f"  {len(WARNINGS)} warning(s):")
        for line in WARNINGS:
            print("   ! " + line)
    if HARD_FAILURES:
        print(f"  {len(HARD_FAILURES)} FAILURE(s):")
        for line in HARD_FAILURES:
            print("   X " + line)
        print("=" * 74)
        return 1
    print("  all hard checks passed")
    print("=" * 74)
    return 0


if __name__ == "__main__":
    sys.exit(main())
