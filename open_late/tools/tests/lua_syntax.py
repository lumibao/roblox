"""Parse every Luau file in the project with a real Lua parser.

Catches unbalanced `end`, stray commas, unclosed strings and the like before the
filesever reach Studio. Uses lupa (Lua 5.4) rather than the weaker luaparser.
"""
import pathlib
import sys

import lupa.lua54 as lupa

ROOT = pathlib.Path(__file__).resolve().parents[2] / "src"


def main() -> int:
    runtime = lupa.LuaRuntime(unpack_returned_tuples=True)
    load = runtime.eval("function(src, name) local fn, err = load(src, name) if fn then return true, '' else return false, err end end")
    failures = []
    count = 0
    for path in sorted(ROOT.rglob("*.lua")):
        source = path.read_text(encoding="utf-8")
        # Luau-only syntax that plain Lua 5.4 cannot parse is flagged, not silently skipped.
        ok, err = load(source, str(path))
        count += 1
        if not ok:
            failures.append((path, err))
    for path, err in failures:
        print(f"FAIL {path}\n     {err}")
    print(f"{count - len(failures)}/{count} files parse")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
