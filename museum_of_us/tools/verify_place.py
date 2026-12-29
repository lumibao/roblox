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

import base64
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
    if not block:
        return []
    return re.findall(r"^\t(\w+) = \{ id", block.group(1), re.M)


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

    names = [svc.name for svc in top]
    for service in SERVICES:
        if service not in names:
            fail("missing service: {}".format(service))

    embedded = check_scripts(top, files)
    exhibit_count = check_exhibits(top, story, empty_frames)
    instance_names = check_markers_and_props(top, cinematics)
    media_count, audio_count = check_content_coverage(story, media_keys, audio_keys, room_ambience)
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
