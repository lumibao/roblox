#!/usr/bin/env python3
"""
test_shared_logic.py
Executes the pure Luau modules in a real Lua interpreter (lupa / LuaJIT) with
tiny stubs for Roblox's Color3 / Enum / Vector3 / CFrame.

    python3 -m venv .venv && .venv/bin/pip install lupa
    .venv/bin/python tools/test_shared_logic.py

This is the closest thing to a Roblox playtest that can run outside Studio: it
proves the data tables are internally consistent, every animation clip samples
without error and loops seamlessly, and the media / letter / palette content
matches the specification.
"""

import sys
from pathlib import Path

try:
    import lupa
except ImportError:
    print("lupa is required:  python3 -m venv .venv && .venv/bin/pip install lupa")
    sys.exit(2)

PROJECT_DIR = Path(__file__).resolve().parent.parent
SHARED = PROJECT_DIR / "src" / "ReplicatedStorage" / "Shared"
TESTS = PROJECT_DIR / "tools" / "tests" / "shared_logic_tests.lua"

MODULES = [
    "Config",
    "StoryData",
    "MediaRegistry",
    "LetterContent",
    "Palettes",
    "Poses",
    "PoseEngine",
]

STUBS = r"""
-- Minimal stand-ins for the Roblox globals the shared modules touch at load time.
local function makeColor(r, g, b)
    return { R = r, G = g, B = b }
end

Color3 = {
    new = function(r, g, b) return makeColor(r or 0, g or 0, b or 0) end,
    fromRGB = function(r, g, b) return makeColor((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end,
    fromHSV = function() return makeColor(0, 0, 0) end,
}

local function anyEnumTable()
    return setmetatable({}, { __index = function(t, key)
        local value = setmetatable({ Name = key }, { __tostring = function(self) return "Enum." .. self.Name end })
        rawset(t, key, value)
        return value
    end })
end

Enum = setmetatable({}, { __index = function(t, key)
    local value = anyEnumTable()
    rawset(t, key, value)
    return value
end })

Vector3 = {
    new = function(x, y, z)
        local v = { X = x or 0, Y = y or 0, Z = z or 0 }
        v.Magnitude = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
        return v
    end,
}

CFrame = {
    new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end,
    Angles = function() return {} end,
    lookAt = function() return {} end,
}

-- Luau library additions that the shared modules rely on.
if not math.clamp then
    math.clamp = function(value, low, high)
        if value < low then return low end
        if value > high then return high end
        return value
    end
end
if not math.round then
    math.round = function(value) return math.floor(value + 0.5) end
end
if not table.find then
    table.find = function(list, wanted)
        for index, value in ipairs(list) do
            if value == wanted then return index end
        end
        return nil
    end
end
if not table.clear then
    table.clear = function(list)
        for key in pairs(list) do list[key] = nil end
    end
end
"""


def main():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    globals_table = lua.globals()
    globals_table.SOURCES = lua.table_from({
        name: (SHARED / f"{name}.lua").read_text(encoding="utf-8") for name in MODULES
    })

    lua.execute(STUBS)

    chunk = lua.eval("function(source, name) local fn, err = load(source, name); if not fn then error(err, 0) end; return fn() end")
    report = chunk(TESTS.read_text(encoding="utf-8"), "@shared_logic_tests")

    stats = report["stats"]
    messages = report["messages"]

    print("=" * 74)
    print("  Shared logic tests (real Lua runtime, stubbed Roblox globals)")
    print("=" * 74)
    print(f"  chapters           {stats['chapters']}")
    print(f"  playable memories  {stats['memories']}  ({stats['disabledMemories']} honestly disabled)")
    print(f"  camera shots       {stats['cinematics']}")
    print(f"  animation clips    {stats['clips']}")
    print(f"  media slots        {stats['mediaSlots']}  ({stats['mediaConfigured']} uploaded, "
          f"{stats['mediaLinked']} linked from memories)")
    print(f"  letter paragraphs  {stats['letterParagraphs']}")
    print("-" * 74)

    for message in messages.values():
        print("  " + message)

    passed = int(report["passed"])
    failed = int(report["failed"])
    print("-" * 74)
    print(f"  {passed} checks passed, {failed} failed")
    print("=" * 74)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
