"""Run the OPEN LATE server test suite against a Lua mock of Roblox.

Every module under src/ is loaded from its real file — the tests exercise the
shipped code, not a copy of it.
"""
import pathlib
import sys

import lupa.lua54 as lupa

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
TESTS = ROOT / "tools" / "tests"


def main() -> int:
    runtime = lupa.LuaRuntime(unpack_returned_tuples=True)
    globals_ = runtime.globals()

    sources = {}
    for path in sorted(SRC.rglob("*.lua")):
        key = path.relative_to(SRC).as_posix()
        sources[key] = path.read_text(encoding="utf-8")
    globals_.sources = runtime.table_from(sources)

    chunk = runtime.eval(
        "function(code, name) return assert(load(code, name))() end"
    )

    mock = chunk((TESTS / "roblox_mock.lua").read_text(encoding="utf-8"), "@roblox_mock")
    mock.install(globals_.sources)

    tests = (TESTS / "server_tests.lua").read_text(encoding="utf-8")
    runner = runtime.eval(
        "function(code, name, mock) local fn = assert(load(code, name)) return fn(mock) end"
    )
    try:
        report = runner(tests, "@server_tests", mock)
    except lupa.LuaError as error:  # pragma: no cover - hard failure path
        print("suite crashed:", error)
        return 2

    print(report)
    return 0 if " 0 failed" in report else 1


if __name__ == "__main__":
    sys.exit(main())
