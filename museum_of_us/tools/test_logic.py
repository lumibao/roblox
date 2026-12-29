#!/usr/bin/env python3
"""Runs tools/tests/logic_tests.lua in a real Lua VM (lupa).

    .venv/bin/python tools/test_logic.py

The place is never opened; this only proves the data and the state rules. A
small Roblox shim provides the handful of globals the shared modules touch at
load time (Color3, Vector2, Enum, a couple of math/table helpers Luau has and
plain Lua does not).
"""

import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))

try:
    import lupa
except ImportError:
    print("lupa is required: .venv/bin/pip install lupa")
    sys.exit(2)

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
TESTS = ROOT / "tools" / "tests" / "logic_tests.lua"

SHIM = r"""
math.clamp = function(value, low, high)
	if value < low then return low end
	if value > high then return high end
	return value
end
math.round = function(value)
	return math.floor(value + 0.5)
end
if not table.find then
	table.find = function(list, needle)
		for index, value in ipairs(list) do
			if value == needle then return index end
		end
		return nil
	end
end
Color3 = {}
function Color3.fromRGB(r, g, b)
	return { R = r / 255, G = g / 255, B = b / 255 }
end
function Color3.new(r, g, b)
	return { R = r, G = g, B = b }
end
Vector2 = {}
function Vector2.new(x, z)
	return { X = x, Y = 0, Z = z, Magnitude = math.sqrt(x * x + z * z) }
end
Enum = setmetatable({}, {
	__index = function(self, key)
		local group = setmetatable({}, {
			__index = function(_, member)
				return key .. "." .. member
			end,
		})
		self[key] = group
		return group
	end,
})
warned = {}
function warn(message)
	table.insert(warned, tostring(message))
end
"""


def main():
    if not TESTS.exists():
        print("missing test script: {}".format(TESTS))
        return 1
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(SHIM)
    lua.globals().SRC_ROOT = str(SRC)
    print("-" * 74)
    try:
        lua.execute(TESTS.read_text(encoding="utf-8"))
    except lupa.LuaError as error:
        print(error)
        return 1
    print("=" * 74)
    return 0


if __name__ == "__main__":
    sys.exit(main())
