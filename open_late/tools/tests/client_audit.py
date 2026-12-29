#!/usr/bin/env python3
"""Static audit of the client-side Luau.

There is no Roblox client in this environment, so a client module cannot be run
here honestly. What *can* be checked without pretending is:

  * every `Instance.new("X")` names a real class (a typo here is a runtime error
    the player sees as a missing panel);
  * every `Enum.Font.X` names a real font;
  * every `require` of a module in the source tree points at a file that exists;
  * no client-readable script reaches for ServerStorage or the server services.

It does not prove the interface looks right. That still needs Studio, and the
docs say so.
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "src"

ALLOWED_CLASSES = {
    "Folder", "Model", "Part", "MeshPart", "WedgePart", "SpawnLocation",
    "ScreenGui", "Frame", "ScrollingFrame", "TextLabel", "TextButton", "TextBox",
    "ImageLabel", "ImageButton", "UICorner", "UIPadding", "UIStroke", "UIGradient",
    "UIListLayout", "UIGridLayout", "UIScale", "UISizeConstraint",
    "UITextSizeConstraint", "UIAspectRatioConstraint", "BillboardGui", "SurfaceGui",
    "TextLabel", "RemoteEvent", "ProximityPrompt", "PointLight", "ParticleEmitter", "Sound", "SoundGroup",
    "Animation", "Animator", "TextChatCommand", "TextChatService",
    "ColorCorrectionEffect", "BlurEffect", "SpecialMesh", "Attachment",
    "UIShadow", "CanvasGroup",
}

ALLOWED_FONTS = {
    "Gotham", "GothamMedium", "GothamBold", "GothamBlack", "Code", "Legacy",
    "SourceSans", "SourceSansBold", "SourceSansLight", "SourceSansItalic",
    "Arial", "ArialBold", "Roboto", "RobotoCondensed", "RobotoMono",
    "BuilderSans", "BuilderSansMedium", "BuilderSansBold", "BuilderSansExtraBold",
    "Cartoon", "Fantasy", "SciFi", "Antique", "Arcade", "Bodoni", "Creepster",
    "DenkOne", "Fondamento", "FredokaOne", "Garamond", "GrenzeGotisch", "Highway",
    "IndieFlower", "JosefinSans", "Jura", "Kalam", "LuckiestGuy", "Merriweather",
    "Michroma", "Nunito", "Oswald", "PatrickHand", "PermanentMarker",
    "PressStart2P", "RobotoMono", "Sarpanch", "SpecialElite", "TitilliumWeb",
    "Ubuntu", "Unknown",
}

CLIENT_DIRS = ("ReplicatedStorage", "StarterPlayer", "StarterGui")


def iter_sources():
    for path in sorted(SRC.rglob("*.lua")):
        rel = path.relative_to(SRC)
        yield path, rel, path.read_text(encoding="utf-8")


def main() -> int:
    failures = []
    files = 0
    for path, rel, text in iter_sources():
        files += 1
        for match in re.finditer(r'Instance\.new\(\s*"([A-Za-z0-9_]+)"', text):
            if match.group(1) not in ALLOWED_CLASSES:
                failures.append("{}: Instance.new(\"{}\") is not a known class".format(rel, match.group(1)))
        for match in re.finditer(r"Enum\.Font\.([A-Za-z0-9_]+)", text):
            if match.group(1) not in ALLOWED_FONTS:
                failures.append("{}: Enum.Font.{} is not a known font".format(rel, match.group(1)))
        if rel.parts[0] in CLIENT_DIRS:
            if re.search(r"GetService\(\s*\"ServerStorage\"", text):
                failures.append("{}: client code reaches for ServerStorage".format(rel))
        for match in re.finditer(r"require\(\s*ReplicatedStorage\.([A-Za-z0-9_.]+)\s*\)", text):
            parts = match.group(1).split(".")
            candidate = SRC / "ReplicatedStorage" / pathlib.Path(*parts[:-1]) / (parts[-1] + ".lua")
            if not candidate.exists():
                failures.append("{}: require(ReplicatedStorage.{}) has no module file".format(rel, match.group(1)))
        for match in re.finditer(r'require\(\s*script\.Parent\.([A-Za-z0-9_]+)\s*\)', text):
            sibling = path.parent / (match.group(1) + ".lua")
            if not sibling.exists():
                failures.append("{}: require(script.Parent.{}) has no sibling file".format(rel, match.group(1)))
        for match in re.finditer(r':WaitForChild\(\s*"([A-Za-z0-9_]+)"\s*\)', text):
            name = match.group(1)
            if rel.parts[0] in CLIENT_DIRS and name in ("ServerStorage", "ServerScriptService"):
                failures.append("{}: WaitForChild(\"{}\") is server-only".format(rel, name))

    print("{} files audited, {} problems".format(files, len(failures)))
    for failure in failures:
        print("FAIL:", failure)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
