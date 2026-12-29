#!/usr/bin/env bash
# Runs every check that can honestly be run outside Roblox Studio.
set -e
cd "$(dirname "$0")/.."
PYTHON="${PYTHON:-/home/user/roblox/.venv/bin/python}"
if [ ! -x "$PYTHON" ]; then
    PYTHON=python3
fi
echo "== luau syntax =============================================="
"$PYTHON" tools/tests/lua_syntax.py
echo "== client audit ============================================="
"$PYTHON" tools/tests/client_audit.py
echo "== server rules (mock Roblox) ==============================="
"$PYTHON" tools/tests/server_tests.py
echo "== build place =============================================="
"$PYTHON" tools/build_place.py
echo "== verify place ============================================="
"$PYTHON" tools/verify_place.py
echo "all checks passed"
