#!/usr/bin/env python3
"""Verifies the built place against the contract the Luau code expects.

    python3 tools/verify_place.py

The server looks stations up by name and reads their `MoStation` attribute; the
customer walker looks for `WP_*` parts; the client reads prompts from
`MoStationName`. If any of those drift, the game fails at runtime in a way that
is painful to debug in Studio. So they are checked here, on every build.
"""

import pathlib
import re
import sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
PLACE = ROOT / "OpenLate.rbxlx"
SRC = ROOT / "src"
STATION_TYPES = {"register", "shelf", "fridge", "mop", "cook", "trash", "cctv", "door",
                 "phone", "story", "crate", "repair"}
REQUIRED_WAYPOINTS = ["WP_Spawn", "WP_Aisle", "WP_Queue", "WP_Exit",
                      "WP_Shelf1", "WP_Shelf2", "WP_Shelf3", "WP_Shelf4"]
AREAS_EXPECTED = 13
MAX_PLACE_BYTES = 104_857_600


class Checker:
    def __init__(self):
        self.failures = []
        self.notes = []

    def check(self, condition, message):
        if not condition:
            self.failures.append(message)

    def note(self, message):
        self.notes.append(message)


def decode_attributes(node):
    """Attributes are a base64 blob; pull out the string and bool entries.

    Only the attribute names and string/bool values matter to these checks, so
    the decoder is deliberately minimal but still real (no guessing).
    """
    import base64
    import struct

    blob = node.find("Properties/BinaryString[@name='AttributesSerialize']")
    if blob is None:
        blob = node.find("Properties/Attributes")
    if blob is None or not (blob.text or "").strip():
        return {}
    try:
        raw = base64.b64decode(blob.text.strip())
    except Exception:
        return {}
    out = {}
    try:
        offset = 0
        (count,) = struct.unpack_from("<I", raw, offset)
        offset += 4
        for _ in range(count):
            (name_len,) = struct.unpack_from("<I", raw, offset)
            offset += 4
            name = raw[offset:offset + name_len].decode("utf-8", "replace")
            offset += name_len
            kind = raw[offset]
            offset += 1
            if kind == 0x03:  # bool
                out[name] = bool(raw[offset])
                offset += 1
            elif kind == 0x02:  # string
                (length,) = struct.unpack_from("<I", raw, offset)
                offset += 4
                out[name] = raw[offset:offset + length].decode("utf-8", "replace")
                offset += length
            elif kind == 0x06:  # float64
                (value,) = struct.unpack_from("<d", raw, offset)
                offset += 8
                out[name] = value
            else:
                break
    except Exception:
        return out
    return out


def name_of(node):
    element = node.find("Properties/string[@name='Name']")
    return (element.text or "") if element is not None else ""


def walk_items(node, path=()):
    """Yield (Item, path) for every instance, in document order."""
    for child in node:
        if child.tag != "Item":
            continue
        child_path = path + (name_of(child),)
        yield child, child_path
        yield from walk_items(child, child_path)


def main():
    checker = Checker()
    if not PLACE.exists():
        print("no place file — run tools/build_place.py first")
        return 1

    size = PLACE.stat().st_size
    checker.check(size < MAX_PLACE_BYTES,
                  "place is {:,} bytes, over the 100 MB Roblox cap".format(size))

    tree = ET.parse(PLACE)
    root = tree.getroot()

    by_name = {}
    parts = {}
    scripts = {}
    instances = list(walk_items(root))
    for node, path in instances:
        name = name_of(node)
        by_name.setdefault(name, []).append((node, path))
        cls = node.get("class")
        if cls in ("Part", "WedgePart", "CornerWedgePart"):
            parts[name] = (node, path)
        elif cls in ("Script", "LocalScript", "ModuleScript"):
            scripts.setdefault(name, []).append((node, path, cls))

    # --- areas ------------------------------------------------------------
    area_slabs = {}
    for node, _ in instances:
        attrs = decode_attributes(node)
        if "MoArea" in attrs:
            area_slabs[attrs["MoArea"]] = attrs.get("MoAreaLabel", "")
    checker.check(len(area_slabs) == AREAS_EXPECTED,
                  "expected {} named areas, found {}: {}".format(
                      AREAS_EXPECTED, len(area_slabs), sorted(area_slabs)))
    for area, label in sorted(area_slabs.items()):
        checker.check(bool(label), "area {} has no label attribute".format(area))

    # --- stations ---------------------------------------------------------
    station_kinds = {}
    prompt_targets = set()
    story_ids = set()
    for name, (node, path) in parts.items():
        attrs = decode_attributes(node)
        kind = attrs.get("MoStation")
        if kind:
            station_kinds.setdefault(kind, []).append(name)
            checker.check(kind in STATION_TYPES, "{} has unknown MoStation {}".format(name, kind))
            if kind == "story":
                story_ids.add(attrs.get("MoStoryId", ""))
    for node, _ in instances:
        if node.get("class") == "ProximityPrompt":
            target = decode_attributes(node).get("MoStationName")
            if target:
                prompt_targets.add(target)

    for kind in ("register", "shelf", "fridge", "mop", "cook", "trash", "cctv", "door", "phone",
                 "crate", "repair"):
        checker.check(kind in station_kinds, "no station of kind {}".format(kind))
    for name in station_kinds.get("register", []) + station_kinds.get("shelf", []):
        checker.check(name in prompt_targets, "{} has no prompt pointing at it".format(name))
    checker.check(len(story_ids) >= 4, "fewer than four story items: {}".format(sorted(story_ids)))

    # --- waypoints --------------------------------------------------------
    for waypoint in REQUIRED_WAYPOINTS:
        checker.check(waypoint in parts, "missing waypoint {}".format(waypoint))

    # --- spawn and template ----------------------------------------------
    checker.check("SpawnLocation" in parts, "no SpawnLocation")
    template_parts = [name for name in parts if name == "Torso"]
    checker.check(bool(template_parts), "customer template has no torso")

    # --- scripts ----------------------------------------------------------
    expected_scripts = {}
    for path in sorted(SRC.rglob("*.lua")):
        rel = path.relative_to(SRC)
        base = rel.name
        for suffix in (".server.lua", ".client.lua", ".lua"):
            if base.endswith(suffix):
                base = base[: -len(suffix)]
                break
        expected_scripts[str(rel.parent / base)] = rel.name
    for key, filename in expected_scripts.items():
        name = key.rsplit("/", 1)[-1]
        checker.check(name in scripts, "script {} was not embedded".format(filename))
    for name, entries in scripts.items():
        if len(entries) > 1:
            paths = {tuple(path) for _, path, _ in entries}
            if len(paths) > 1:
                checker.check(False, "script name {} is used {} times in different folders".format(
                    name, len(entries)))

    # --- security: client-readable code must not reach server modules -----
    server_only = ("ServerConfig", "SecurityService", "StaffService", "Roles")
    for path in sorted(SRC.rglob("*.lua")):
        rel = path.relative_to(SRC)
        if rel.parts[0] not in ("ReplicatedStorage", "StarterPlayer", "StarterGui"):
            continue
        text = path.read_text(encoding="utf-8")
        for forbidden in server_only:
            checker.check(
                not re.search(r"require\s*\([^)]*" + forbidden, text),
                "{} (client-readable) requires server-only {}".format(rel, forbidden))

    # --- animated props and touch-friendly prompts -----------------------
    anim_kinds = {}
    prompt_attrs = []
    for node, _ in instances:
        if node.get("class") == "ProximityPrompt":
            prompt_attrs.append(decode_attributes(node))
        attrs = decode_attributes(node)
        if "MoAnim" in attrs:
            anim_kinds[attrs["MoAnim"]] = anim_kinds.get(attrs["MoAnim"], 0) + 1
    for kind in ("camera", "clock_hour", "clock_minute", "fridge_door", "auto_door",
                 "scanner", "drawer", "ceiling_light", "street_light"):
        checker.check(kind in anim_kinds, "no prop marked MoAnim={} for the client to animate".format(kind))
    checker.note("{} animated props: {}".format(sum(anim_kinds.values()),
        ", ".join("{}×{}".format(k, v) for k, v in sorted(anim_kinds.items()))))

    for attrs in prompt_attrs:
        checker.check("MoStationName" in attrs, "a prompt has no MoStationName")
        checker.check("MoStationKind" in attrs, "a prompt has no MoStationKind for the client animator")
    clickable = [node for node, _ in instances if node.get("class") == "ProximityPrompt"
                 and node.find("Properties/bool[@name='ClickablePrompt']") is not None]
    checker.check(len(clickable) == len(prompt_attrs),
                  "prompts without ClickablePrompt cannot be tapped on a phone: {}".format(
                      len(prompt_attrs) - len(clickable)))

    for outside in ("Puddle_1", "StreetLightHead_1", "ApartmentBlock", "UtilityPole_1",
                    "Camera_1", "ClockFace"):
        checker.check(outside in parts, "missing environment prop {}".format(outside))

    # --- client bootstrap placement --------------------------------------
    # A LocalScript under a *Folder* called StarterPlayerScripts never runs. The
    # class has to be the real one, which is easy to get wrong from a builder.
    starter_player_scripts = [
        node for node, _ in instances if node.get("class") == "StarterPlayerScripts"
    ]
    checker.check(len(starter_player_scripts) == 1,
                  "expected one StarterPlayerScripts instance, found {}".format(
                      len(starter_player_scripts)))
    client_script = None
    for node, path in instances:
        if node.get("class") == "LocalScript" and name_of(node) == "Client":
            client_script = (node, path)
    checker.check(client_script is not None, "no Client LocalScript")
    if client_script and starter_player_scripts:
        checker.check("StarterPlayerScripts" in client_script[1],
                      "Client is not inside StarterPlayerScripts: {}".format(client_script[1]))

    # --- remote names used by client code --------------------------------
    net = (SRC / "ReplicatedStorage" / "Shared" / "Net.lua").read_text(encoding="utf-8")
    declared = set(re.findall(r'^\t"([A-Za-z]+)",', net, flags=re.M))
    used = set()
    for path in sorted(SRC.rglob("*.lua")):
        rel = path.relative_to(SRC)
        if rel.parts[0] not in ("ReplicatedStorage", "StarterPlayer", "StarterGui"):
            continue
        text = path.read_text(encoding="utf-8")
        used.update(re.findall(r'Net\.(?:OnClientEvent|FireServer)\("([A-Za-z]+)"', text))
        used.update(re.findall(r'Net\.FireAll\("([A-Za-z]+)"', text))
    checker.check(used <= declared,
                  "client code names channels that do not exist: {}".format(sorted(used - declared)))
    checker.note("{} remote channels used by client code".format(len(used)))

    # --- Net allowlist sanity --------------------------------------------
    channels = set(re.findall(r'^\t"([A-Za-z]+)",', net, flags=re.M))
    allow = set(re.findall(r"([A-Za-z]+) = true,", net))
    checker.check(allow and allow <= channels,
                  "Net.ClientToServer lists channels that are not declared: {}".format(allow - channels))
    checker.check("AdminAction" in allow, "AdminAction is not client->server")

    print("{} instances, {:,} bytes ({:.2f} MB), {} scripts, {} stations, {} areas".format(
        len(instances), size, size / (1024 * 1024),
        sum(len(v) for v in scripts.values()), sum(len(v) for v in station_kinds.values()),
        len(area_slabs)))
    for note in checker.notes:
        print("note:", note)
    if checker.failures:
        for failure in checker.failures:
            print("FAIL:", failure)
        print("{} checks failed".format(len(checker.failures)))
        return 1
    print("all checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
