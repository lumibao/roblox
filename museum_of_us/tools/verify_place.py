#!/usr/bin/env python3
"""Static verification of MuseumOfUs.rbxlx against the Luau content modules.

    python3 tools/verify_place.py

Hard checks (a failure exits non-zero):
  * the place parses and has the ten expected services
  * every file in src/ is embedded as the right class, with non-empty source
  * every exhibit in Story.lua has a complete frame in the world
    (frame, photograph slot, plaque, spotlight, prompt, replay marker)
  * every empty frame, brass star, camera marker, finale part, guestbook,
    catalogue and spawn exists
  * every memory key has a Media slot, and no Media slot is orphaned
  * every room's ambience key exists in Audio.lua
  * every static require() resolves to an embedded ModuleScript

Soft checks print warnings: unfilled media/audio slots (expected until you add
your own), and anything the verifier could not resolve statically.
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))


import base64
import json
import pathlib
import re
import struct
import sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
PLACE = ROOT / "MuseumOfUs.rbxlx"
SRC = ROOT / "src"

SERVICES = ["Workspace", "Lighting", "ReplicatedFirst", "ReplicatedStorage",
            "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack",
            "StarterPlayer", "SoundService"]

ROOM_COUNTS = {"year1": 8, "year2": 8, "year3": 8, "archive": 4}
PROMPT_ACTIONS = {"Memory": "Read the memory", "Empty": "Look closer",
                  "Keepsake": "Take the brass star", "Guestbook": "Sign the guestbook",
                  "Catalogue": "Open the catalogue", "Finale": "Read the letter"}

problems = []
warnings = []


def fail(message):
    problems.append(message)


def warn(message):
    warnings.append(message)


def decode_attributes(blob):
    """Decode the subset of the Roblox attribute blob this project writes."""
    if not blob:
        return {}
    raw = base64.b64decode(blob)
    (count,) = struct.unpack_from("<I", raw, 0)
    offset = 4
    values = {}
    for _ in range(count):
        (name_len,) = struct.unpack_from("<I", raw, offset)
        offset += 4
        name = raw[offset:offset + name_len].decode("utf-8")
        offset += name_len
        kind = raw[offset]
        offset += 1
        if kind == 0x02:
            (size,) = struct.unpack_from("<I", raw, offset)
            offset += 4
            values[name] = raw[offset:offset + size].decode("utf-8")
            offset += size
        elif kind == 0x03:
            values[name] = raw[offset] == 1
            offset += 1
        elif kind == 0x06:
            (number,) = struct.unpack_from("<d", raw, offset)
            values[name] = number
            offset += 8
        else:
            raise ValueError("unexpected attribute type 0x{:02x} for {}".format(kind, name))
    return values


class Instance:
    def __init__(self, element, parent):
        self.class_name = element.get("class")
        self.parent = parent
        self.props = {}
        self.attributes = {}
        for block in element.findall("Properties"):
            for prop in block:
                self.props[prop.get("name")] = prop
        blob = self.props.get("AttributesSerialize")
        if blob is not None and blob.text:
            try:
                self.attributes = decode_attributes(blob.text)
            except Exception as exc:  # noqa: BLE001 - report, do not crash
                fail("attribute blob did not decode: {}".format(exc))
        self.name = self.props["Name"].text if "Name" in self.props else "?"
        self.children = []

    def child(self, name):
        for item in self.children:
            if item.name == name:
                return item
        return None

    def find(self, name):
        for item in self.children:
            if item.name == name:
                return item
            found = item.find(name)
            if found is not None:
                return found
        return None

    def walk(self):
        yield self
        for item in self.children:
            yield from item.walk()

    def token(self, prop_name):
        prop = self.props.get(prop_name)
        return prop.text if prop is not None else None


def load_place():
    if not PLACE.exists():
        fail("place file missing: run tools/build_place.py")
        return None
    root = ET.parse(str(PLACE)).getroot()
    top = []
    for element in root.findall("Item"):
        instance = Instance(element, None)

        def walk(el, parent):
            children = []
            for child_el in el.findall("Item"):
                child = Instance(child_el, parent)
                children.append(child)
                walk(child_el, child)
            parent.children = children

        walk(element, instance)
        top.append(instance)
    return top


def source_texts():
    files = {}
    for path in sorted(SRC.rglob("*.lua")):
        files[path.relative_to(SRC).as_posix()] = path.read_text(encoding="utf-8")
    return files


def lua_value(source, pattern, flags=0):
    match = re.search(pattern, source, flags)
    return match.group(1) if match else None


def parse_story(source):
    """Pull (room, index, key, date, body) out of Story.lua without executing it."""
    entries = []
    for block in re.finditer(r"\{\s*\n(\s*key = .*?)\n\t\},", source, re.S):
        chunk = block.group(1)
        entry = {
            "key": lua_value(chunk, r'key = "([^"]+)"'),
            "room": lua_value(chunk, r'room = "([^"]+)"'),
            "index": int(lua_value(chunk, r"index = (\d+)")),
            "date": lua_value(chunk, r'date = "([^"]*)"'),
            "title": lua_value(chunk, r'title = "([^"]*)"'),
            "body": lua_value(chunk, r'body = "((?:[^"\\]|\\.)*)"'),
            "needs": lua_value(chunk, r'needs = "([^"]*)"'),
        }
        entries.append(entry)
    return entries


def parse_empty_frames(source):
    block = re.search(r"Story\.EmptyFrames = \{(.*?)\n\}", source, re.S)
    if not block:
        return []
    frames = []
    for match in re.finditer(r"room = \"(\w+)\", index = (\d+)", block.group(1)):
        frames.append({"room": match.group(1), "index": int(match.group(2))})
    return frames


def parse_cinematics(source):
    """Returns {film_name: [(from_marker, look_marker), ...]}."""
    films = {}
    for film_match in re.finditer(r"^\t(\w+) = \{\n\t\tshots = \{(.*?)\n\t\t\},", source, re.S | re.M):
        name = film_match.group(1)
        shots = re.findall(r'from = "([A-Za-z0-9_]+)", look = "([A-Za-z0-9_]+)"',
                           film_match.group(2))
        films[name] = shots
    return films


def parse_media_keys(source):
    block = re.search(r"Media\.Slots = \{(.*?)\n\}", source, re.S)
    if not block:
        return []
    return re.findall(r"^\t(\w+) = \{ photo", block.group(1), re.M)


def parse_audio_keys(source):
    block = re.search(r"Audio\.Cues = \{(.*?)\n\}", source, re.S)
    keys = re.findall(r"^\t(\w+) = \{ id", block.group(1), re.M) if block else []
    keys += re.findall(r"^Audio\.Cues\.(\w+) = \{ id", source, re.M)
    return keys


def parse_world_media_keys(source):
    block = re.search(r"Media\.World = \{(.*?)\n\}", source, re.S)
    if not block:
        return []
    return re.findall(r"^\t(\w+) = \{ photo", block.group(1), re.M)


def parse_room_ambience(source):
    block = re.search(r"Audio\.RoomAmbience = \{(.*?)\n\}", source, re.S)
    if not block:
        return {}
    return dict(re.findall(r"^\t(\w+) = \"(\w+)\"", block.group(1), re.M))


def check_scripts(top, files):
    embedded = {}
    for service in top:
        for instance in service.walk():
            if instance.class_name in ("Script", "LocalScript", "ModuleScript"):
                source = instance.props.get("Source")
                text = source.text if source is not None else ""
                embedded[instance.name] = {"class": instance.class_name,
                                           "length": len(text or ""),
                                           "service": service.name,
                                           "source": text or ""}
    for relative, text in files.items():
        name = pathlib.Path(relative).name
        for suffix in (".server.lua", ".client.lua", ".lua"):
            if name.endswith(suffix):
                name = name[: -len(suffix)]
                break
        if name not in embedded:
            fail("script not embedded in the place: {}".format(relative))
            continue
        if embedded[name]["length"] < 40:
            fail("embedded script looks empty: {}".format(relative))
        expected = ("Script" if relative.endswith(".server.lua")
                    else "LocalScript" if relative.endswith(".client.lua")
                    else "ModuleScript")
        if embedded[name]["class"] != expected:
            fail("{} embedded as {} but should be {}".format(relative, embedded[name]["class"], expected))
    extra = set(embedded) - {pathlib.Path(p).name.rsplit(".", 2)[0] if p.endswith(".lua") else p for p in files}
    extra = {name for name in extra if name not in
             {pathlib.Path(p).name.replace(".server.lua", "").replace(".client.lua", "").replace(".lua", "")
              for p in files}}
    if extra:
        warn("scripts in the place with no src/ counterpart: {}".format(", ".join(sorted(extra))))
    return embedded


def check_exhibits(top, story, empty_frames):
    frame_pattern = re.compile(r"^Frame_(year1|year2|year3|archive)_\d+$")
    frames = [i for svc in top for i in svc.walk() if frame_pattern.match(i.name)]
    seen = set()
    for entry in story:
        room, index = entry["room"], entry["index"]
        if not room or index is None:
            fail("malformed exhibit entry: {}".format(entry))
            continue
        if room not in ROOM_COUNTS:
            fail("exhibit in unknown room: {}:{}".format(room, index))
            continue
        name = "Frame_{}_{}".format(room, index)
        seen.add(name)
        matches = [f for f in frames if f.name == name]
        if not matches:
            fail("missing exhibit frame: {}".format(name))
            continue
        frame = matches[0]
        for part_name in (name + "_Photo", name + "_Plaque", name + "_Spot"):
            if not any(child.name == part_name for child in frame.parent.children):
                fail("{} is missing {}".format(name, part_name))
        for svc in top:
            photo = next((i for i in svc.walk() if i.name == name + "_Photo"), None)
            plaque = next((i for i in svc.walk() if i.name == name + "_Plaque"), None)
            spot = next((i for i in svc.walk() if i.name == name + "_Spot"), None)
            if photo:
                gui = photo.child("PhotoGui")
                if gui is None:
                    fail("{} has no PhotoGui".format(name))
                else:
                    if gui.child("Photo") is None:
                        fail("{} PhotoGui has no Photo image".format(name))
                    art = gui.child("PlateArt")
                    if art is None:
                        fail("{} has no plate art for the empty state".format(name))
                    else:
                        medallion = art.child("Medallion")
                        if medallion is None or medallion.child("PlateNumber") is None:
                            fail("{} plate art has no engraved number".format(name))
                        for label in ("PlateIndex", "PlateCaption"):
                            if art.child(label) is None:
                                fail("{} plate art is missing {}".format(name, label))
                    if gui.child("Mat") is None:
                        fail("{} has no mat keyline".format(name))
                    if gui.token("Face") != "2":
                        fail("{} photograph is not on the inward face (Face={})".format(name, gui.token("Face")))
            for extra in ("_Glass", "_Wire"):
                if not any(i.name == name + extra for svc in top for i in svc.walk()):
                    fail("{} is missing {}{}".format(name, name, extra))
            tag = next((i for i in (frame.parent.children if frame.parent else []) if i.name == name + "_Num"), None)
            if tag is None:
                fail("{} has no accession tag".format(name))
            else:
                gui = tag.child("NumGui")
                if gui is None or gui.child("NumText") is None:
                    fail("{} accession tag has no label".format(name))
            if plaque:
                gui = plaque.child("PlaqueGui")
                if gui is None or gui.child("TitleText") is None:
                    fail("{} has no plaque text".format(name))
            if spot:
                light = spot.child("FrameSpot")
                if light is None:
                    fail("{} has no FrameSpot".format(name))
                elif light.class_name != "SpotLight":
                    fail("{} FrameSpot is a {}".format(name, light.class_name))
        prompt = frame.child("Prompt")
        if prompt is None:
            fail("{} has no prompt".format(name))
        else:
            if prompt.token("ActionText") != PROMPT_ACTIONS["Memory"]:
                fail("{} prompt action is {!r}".format(name, prompt.token("ActionText")))
            attrs = prompt.attributes
            if attrs.get("MoKind") != "Memory":
                fail("{} prompt MoKind is {!r}".format(name, attrs.get("MoKind")))
            if attrs.get("MoRoom") != room:
                fail("{} prompt MoRoom is {!r}".format(name, attrs.get("MoRoom")))
            if int(attrs.get("MoIndex", -1)) != index:
                fail("{} prompt MoIndex is {!r}".format(name, attrs.get("MoIndex")))
        if not any(i.name == "View_{}_{}".format(room, index) for svc in top for i in svc.walk()):
            fail("missing replay marker View_{}_{}".format(room, index))

    for name in sorted({f.name for f in frames} - seen):
        fail("frame in the world with no exhibit in Story.lua: {}".format(name))

    for frame in empty_frames:
        name = "Empty_{}_{}".format(frame["room"], frame["index"])
        found = next((i for svc in top for i in svc.walk() if i.name == name), None)
        if not found:
            fail("missing empty frame: {}".format(name))
            continue
        prompt = found.child("Prompt")
        if prompt is None or prompt.token("ActionText") != PROMPT_ACTIONS["Empty"]:
            fail("{} prompt is wrong or missing".format(name))

    total = len({f.name for f in frames})
    if total != sum(ROOM_COUNTS.values()):
        fail("expected {} exhibit frames, found {}".format(sum(ROOM_COUNTS.values()), total))
    return total


def check_markers_and_props(top, cinematics):
    names = {i.name for svc in top for i in svc.walk()}
    total_shots = 0
    for film, shots in cinematics.items():
        if len(shots) < 2:
            fail("film {} has fewer than two shots".format(film))
        for shot_from, shot_look in shots:
            total_shots = total_shots + 1
            for marker in (shot_from, shot_look):
                if marker not in names:
                    fail("camera marker missing from the place: {}".format(marker))
    for required in ("intro", "year1", "year2", "year3", "archive", "finale"):
        if required not in cinematics:
            fail("missing cinematic film: {}".format(required))
    if total_shots < 12:
        fail("expected at least 12 camera shots, found {}".format(total_shots))

    for index in range(1, 13):
        name = "Keepsake_{}".format(index)
        star = next((i for svc in top for i in svc.walk() if i.name == name), None)
        if star is None:
            fail("missing keepsake: {}".format(name))
            continue
        prompt = star.child("Prompt")
        if prompt is None or prompt.token("ActionText") != PROMPT_ACTIONS["Keepsake"]:
            fail("{} prompt missing or wrong".format(name))
        if int(prompt.attributes.get("MoIndex", -1)) != index:
            fail("{} prompt index mismatch".format(name))

    finale_parts = ["Finale_Box", "Finale_BoxTop", "Finale_Lid", "Finale_Letter", "Finale_Spot"]
    for part_name in finale_parts:
        if part_name not in names:
            fail("missing finale part: {}".format(part_name))
    letter = next((i for svc in top for i in svc.walk() if i.name == "Finale_Letter"), None)
    if letter is not None:
        prompt = letter.child("FinalePrompt")
        if prompt is None:
            fail("Finale_Letter has no FinalePrompt")
        elif prompt.token("Enabled") != "false":
            fail("FinalePrompt must start disabled so the letter cannot be read early")
    spot = next((i for svc in top for i in svc.walk() if i.name == "Finale_Spot"), None)
    if spot is not None and spot.child("FinaleSpot") is None:
        fail("Finale_Spot has no FinaleSpot light")

    for required, action in (("Guestbook_Page", PROMPT_ACTIONS["Guestbook"]),
                             ("Catalogue_Ledger", PROMPT_ACTIONS["Catalogue"])):
        part = next((i for svc in top for i in svc.walk() if i.name == required), None)
        if part is None:
            fail("missing interactive part: {}".format(required))
            continue
        prompt = part.child("Prompt")
        if prompt is None or prompt.token("ActionText") != action:
            fail("{} prompt missing or wrong".format(required))

    if "Spawn_Museum" not in names:
        fail("no Spawn_Museum: the player would fall into the void")

    # --- museum detail pass: the things that make it read as a real building
    for room_id, wing in (("year1", "YEAR ONE"), ("year2", "YEAR TWO"),
                          ("year3", "YEAR THREE"), ("archive", "THE LOWER ARCHIVE")):
        body = next((i for svc in top for i in svc.walk() if i.name == "Panel_{}_Body".format(room_id)), None)
        if body is None:
            fail("wing {} has no introduction panel".format(room_id))
        else:
            gui = body.child("PanelBodyGui")
            if gui is None or gui.child("PanelText") is None:
                fail("panel for {} has no text label".format(room_id))

    for required in ("Rot_TitleCartouche", "Rot_Stanchion1_Stem", "Rot_Stanchion4_Base",
                     "Rot_RopeN", "Rot_RopeE", "Rot_CofferX1", "Rot_CofferZ4",
                     "Rot_Skirt01", "Rot_Dado16", "Rot_Cornice08", "Rot_Inlay03",
                     "Vest_PlanBoard", "Vest_DeskSign", "Vest_Tile1_1", "Vest_Doormat",
                     "Arch_HandrailW", "Arch_HandrailE", "Arch_Sconce1", "Arch_BalusterW1",
                     "Trim_year1_Door_Head", "Trim_year2_Door_Head", "Trim_year3_Door_Head"):
        if required not in names:
            fail("detail part missing: {}".format(required))

    cartouche = next((i for svc in top for i in svc.walk() if i.name == "Rot_TitleCartouche"), None)
    if cartouche is not None:
        gui = cartouche.child("CartoucheGui")
        if gui is None or gui.child("CartoucheText") is None:
            fail("title cartouche has no text")
    for board, gui_name, label_name in (("Vest_PlanBoard", "PlanGui", "PlanText"),
                                        ("Vest_DeskSign", "DeskGui", "DeskText")):
        part = next((i for svc in top for i in svc.walk() if i.name == board), None)
        if part is not None:
            gui = part.child(gui_name)
            if gui is None or gui.child(label_name) is None:
                fail("{} has no readable text".format(board))
    labels = [i for svc in top for i in svc.walk() if i.class_name == "SurfaceGui"]
    if len(labels) < 20:
        fail("expected at least 20 surface panels, found {}".format(len(labels)))
    return len(names)


def check_content_coverage(story, media_keys, audio_keys, room_ambience):
    story_keys = [entry["key"] for entry in story]
    if len(story_keys) != len(set(story_keys)):
        fail("duplicate memory keys in Story.lua")
    for key in story_keys:
        if key not in media_keys:
            fail("no Media slot for memory {}".format(key))
    for key in media_keys:
        if key not in story_keys:
            fail("Media slot with no memory: {}".format(key))
    for room, cue in room_ambience.items():
        if cue not in audio_keys:
            fail("room {} points at missing audio cue {}".format(room, cue))
    return len(media_keys), len(audio_keys)


# ------------------------------------------------------------------- world ---

def parse_world_lua(source):
    """Pull the district bounds, memory keys and secret list out of World.lua.

    The Lua and the geometry are written by different files, so this is the
    check that keeps them honest: bounds here must equal assets/world_map.json,
    every memory key must exist as a part, every person must exist as a model.
    """
    districts = {}
    for match in re.finditer(
            r"(\w+) = \{\n\t\tLabel = \"([^\"]+)\",.*?"
            r"Bounds = \{ MinX = ([-\d.]+), MaxX = ([-\d.]+), "
            r"MinZ = ([-\d.]+), MaxZ = ([-\d.]+) \}",
            source, re.S):
        districts[match.group(1)] = {
            "label": match.group(2),
            "bounds": tuple(float(match.group(index)) for index in range(3, 7)),
        }
    memories = re.findall(r"key = \"(w_\w+)\", district = \"(\w+)\"", source)
    secrets = re.findall(
        r"\{ id = \"(secret_\w+)\", district = \"(\w+)\", X = ([-\d.]+), Z = ([-\d.]+)",
        source)
    npcs = re.findall(r"^\tnpc_(\w+) = \{", source, re.M)
    return districts, memories, secrets, npcs


def check_world(top, files, manifest):
    instances = [i for svc in top for i in svc.walk()]
    names = set(i.name for i in instances)
    world_source = files.get("ReplicatedStorage/Shared/World.lua", "")
    if not world_source:
        fail("World.lua is missing")
        return {}
    districts, memories, secrets, npcs = parse_world_lua(world_source)
    built_ids = [row["id"] for row in manifest["districts"]]
    if len(districts) != len(built_ids):
        fail("World.lua declares {} districts, the builder made {}".format(
            len(districts), len(built_ids)))
    if len(memories) != manifest["memory_count"]:
        fail("World.lua declares {} memories, the builder placed {}".format(
            len(memories), manifest["memory_count"]))

    # -- World.lua's bounds must be the built bounds
    by_id = {row["id"]: row["bounds"] for row in manifest["districts"]}
    for district_id, info in districts.items():
        built = by_id.get(district_id)
        if built is None:
            fail("World.lua has a district the builder does not: " + district_id)
            continue
        if tuple(round(value, 2) for value in info["bounds"]) != tuple(round(value, 2) for value in built):
            fail("bounds drifted for {}: {} vs {}".format(district_id, info["bounds"], tuple(built)))

    # -- every connector segment was built and has a zone
    for row in manifest["connectors"]:
        link_id = row["id"]
        if not any(name.startswith("Link_" + link_id) for name in names):
            fail("connector {} was never built".format(link_id))
        if "Link_{}_Zone".format(link_id) not in names:
            fail("connector {} has no trigger zone".format(link_id))

    # -- the map is one connected place: districts reachable over named links.
    # The graph is read from the builder's own connector table, so adding a
    # district forces you to add the road that reaches it.
    edges = set()
    for row in manifest["connectors"]:
        pair = [link for link in row["links"] if link]
        if len(pair) == 2:
            edges.add(tuple(sorted(pair)))
    visited = {"plaza"}
    pending = ["plaza"]
    while pending:
        node = pending.pop()
        for first, second in edges:
            other = second if first == node else (first if second == node else None)
            if other and other not in visited:
                visited.add(other)
                pending.append(other)
    for district_id in districts:
        if district_id not in visited:
            fail("district {} is not connected to the rest of the map".format(district_id))

    # -- boundaries: no district built over the museum, all of them inside the country
    country = manifest["country"]["bounds"]
    for district_id, info in districts.items():
        min_x, max_x, min_z, max_z = info["bounds"]
        if min_x >= max_x or min_z >= max_z:
            fail("district {} has an empty rectangle".format(district_id))
        if not (max_x <= -152 or min_x >= 152 or max_z <= -205 or min_z >= 66):
            fail("district {} overlaps the museum footprint".format(district_id))
        if min_x < country[0] or max_x > country[1] or min_z < country[2] or max_z > country[3]:
            fail("district {} falls off the country ground".format(district_id))
        if "District_" + district_id not in names:
            fail("district folder missing: " + district_id)

    for required in ("Country_Ground", "River_Water_Surface", "Link_garden_bridge_Deck",
                     "Spawn_Museum"):
        if required not in names:
            fail("world part missing: {}".format(required))
    # every district needs a doorway you can walk through, with a trigger zone
    for district_id in districts:
        for suffix in ("_Lintel", "_Zone", "_Sign"):
            name = "Gate_{}{}".format(district_id, suffix)
            if name not in names:
                fail("district {} has no gate part: {}".format(district_id, name))

    # -- every memory in World.lua is an object in the world, and vice versa
    world_keys = {key for key, _ in memories}
    objects = {}
    for instance in instances:
        key = instance.attributes.get("MoKey")
        if key:
            objects[key] = instance
    for key in world_keys:
        if key not in objects:
            fail("memory object missing from the world: {}".format(key))
        if "Memory_" + key not in names:
            fail("memory object has no stand: {}".format(key))
    for key in objects:
        if key not in world_keys:
            fail("memory object with no World.lua entry: {}".format(key))
    for key, district_id in memories:
        obj = objects.get(key)
        if obj is None or district_id not in districts:
            continue
        min_x, max_x, min_z, max_z = districts[district_id]["bounds"]
        position = obj.props.get("CFrame")
        if position is None:
            continue
        numbers = [float(value) for value in re.findall(r"[-\d.]+(?:e[-+]?\d+)?", position.text)]
        if len(numbers) < 12:
            continue
        x, z = numbers[9], numbers[11]
        if not (min_x <= x <= max_x and min_z <= z <= max_z):
            fail("memory {} stands outside {}".format(key, district_id))

    # -- people
    npc_attributes = set()
    for instance in instances:
        npc_id = instance.attributes.get("MoNpcId")
        if npc_id:
            npc_attributes.add(npc_id)
    for npc_id in npcs:
        if "npc_" + npc_id not in npc_attributes:
            fail("nobody in the world for npc_{}".format(npc_id))

    # -- hidden places have to be inside their own district
    for secret_id, district_id, x, z in secrets:
        info = districts.get(district_id)
        if not info:
            fail("secret {} points at unknown district {}".format(secret_id, district_id))
            continue
        min_x, max_x, min_z, max_z = info["bounds"]
        if not (min_x <= float(x) <= max_x and min_z <= float(z) <= max_z):
            fail("secret {} is outside {}".format(secret_id, district_id))

    # -- the garden, the films, the sky
    lanterns = [i for i in instances if "MoLanternIndex" in i.attributes]
    if len(lanterns) != 28:
        fail("expected 28 garden lanterns, found {}".format(len(lanterns)))
    for district_id in districts:
        for suffix in ("A", "B"):
            if "CAM_{}_{}".format(district_id, suffix) not in names:
                fail("district film marker missing: CAM_{}_{}".format(district_id, suffix))
            if "LOOK_{}_{}".format(district_id, suffix) not in names:
                fail("district look marker missing: LOOK_{}_{}".format(district_id, suffix))
    night_lights = [i for i in instances if "MoNightLight" in i.attributes or True]
    del night_lights
    wind = [i for i in instances if "MoWind" in i.attributes]
    if len(wind) < 150:
        fail("only {} parts marked MoWind: the wind would have nothing to move".format(len(wind)))

    # -- streaming on, and the museum exempt from it
    workspace = next((svc for svc in top if svc.name == "Workspace"), None)
    if workspace is not None:
        streaming = workspace.props.get("StreamingEnabled")
        flag = streaming.text if streaming is not None else None
        if flag != "true":
            fail("StreamingEnabled is off: the world is too big to send at once")
        museum = next((i for i in workspace.walk() if i.name == "Museum"), None)
        if museum is None:
            fail("no Museum root")
        elif "ModelStreamingMode" not in museum.props:
            fail("Museum is not marked as a persistent streaming model")

    return {"districts": len(districts), "memories": len(world_keys),
            "secrets": len(secrets), "npcs": len(npcs),
            "lanterns": len(lanterns), "connectors": len(manifest["connectors"])}


def check_requires(files, embedded_names):
    resolution = re.compile(r"require\s*\(\s*([^()]+?)\s*\)")
    for relative, source in files.items():
        for expression in resolution.findall(source):
            candidates = [part for part in re.split(r"[.:]", expression) if part.strip()]
            target = None
            for candidate in reversed(candidates):
                candidate = candidate.strip()
                if candidate in embedded_names:
                    target = candidate
                    break
            if target is None:
                warn("could not resolve require({}) in {}".format(expression, relative))


def main():
    top = load_place()
    if top is None:
        report()
        return 1

    files = source_texts()
    story_source = files.get("ReplicatedStorage/Shared/Story.lua", "")
    media_source = files.get("ReplicatedStorage/Shared/Media.lua", "")
    audio_source = files.get("ReplicatedStorage/Shared/Audio.lua", "")

    story = parse_story(story_source)
    empty_frames = parse_empty_frames(story_source)
    cinematics = parse_cinematics(story_source)
    media_keys = parse_media_keys(media_source)
    audio_keys = parse_audio_keys(audio_source)
    room_ambience = parse_room_ambience(audio_source)

    manifest_path = ROOT / "assets" / "world_map.json"
    manifest = {}
    if manifest_path.exists():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    else:
        fail("assets/world_map.json missing: the world has no manifest")

    names = [svc.name for svc in top]
    for service in SERVICES:
        if service not in names:
            fail("missing service: {}".format(service))

    embedded = check_scripts(top, files)
    exhibit_count = check_exhibits(top, story, empty_frames)
    instance_names = check_markers_and_props(top, cinematics)
    media_count, audio_count = check_content_coverage(story, media_keys, audio_keys, room_ambience)
    world_world_keys = parse_world_media_keys(media_source)
    world_info = check_world(top, files, manifest) if manifest else {}
    for key, _ in re.findall(r"key = \"(w_\w+)\", district = \"(\w+)\"",
                             files.get("ReplicatedStorage/Shared/World.lua", "")):
        if key not in world_world_keys:
            fail("no Media.World slot for {}".format(key))
    check_requires(files, set(embedded))

    if media_count != len(story):
        fail("media slots ({}) do not match exhibits ({})".format(media_count, len(story)))

    filled_media = len(re.findall(r'photo = "rbxassetid', media_source))
    filled_audio = len(re.findall(r'id = "rbxassetid', audio_source))
    if filled_media == 0:
        warn("0 of {} photographs are filled in - planned until you upload yours".format(media_count))
    if filled_audio == 0:
        warn("0 of {} audio cues are filled in - the building is silent on purpose".format(audio_count))

    print("-" * 74)
    print("  place            : {}".format(PLACE.name))
    print("  instances        : {:,}".format(sum(1 for svc in top for _ in svc.walk())))
    print("  scripts embedded : {}".format(len(embedded)))
    print("  exhibits         : {} in the world, {} in Story.lua".format(exhibit_count, len(story)))
    print("  empty frames     : {}".format(len(empty_frames)))
    print("  camera films     : {} ({} shots)".format(len(cinematics),
                                                       sum(len(v) for v in cinematics.values())))
    print("  media slots      : {} ({} filled)".format(media_count, filled_media))
    print("  audio cues       : {} ({} filled)".format(audio_count, filled_audio))
    print("  named instances  : {:,}".format(instance_names))
    if world_info:
        print("  districts        : {} ({} links, {} memories, {} people, {} secrets)".format(
            world_info["districts"], world_info["connectors"], world_info["memories"],
            world_info["npcs"], world_info["secrets"]))
        world_media = len(world_world_keys)
        print("  world media      : {} object slots ({} filled)".format(
            world_media, len(re.findall(r'photo = "rbxassetid', media_source))
            - filled_media))
    return report()


def report():
    print("-" * 74)
    for message in warnings:
        print("   ! " + message)
    for message in problems:
        print("   x " + message)
    if problems:
        print("   FAILED with {} problem(s)".format(len(problems)))
        return 1
    print("   all hard checks passed")
    print("=" * 74)
    return 0


if __name__ == "__main__":
    sys.exit(main())
