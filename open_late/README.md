# OPEN LATE: AFTER HOURS

A co-op night-shift convenience store sim for Roblox — 1 to 6 players, one
seamless world, a 12-minute shift in five stages, a mysterious storyline hidden
in receipts and CCTV logs, Game Passes, and a server-validated Control Center
for the owner and trusted staff.

This folder is the whole project, buildable from source. It sits beside the
finished museum project in the same repository and does not touch it.

```
open_late/
  src/                     all Luau (the place file embeds these verbatim)
  tools/build_place.py     builds OpenLate.rbxlx from src/ + map_core.py
  tools/map_core.py        the 13-area store, stations, waypoints, NPC body
  tools/verify_place.py    checks the built place against what the code expects
  tools/tests/             syntax check, client audit, server rule tests + mock
  tools/check.sh           runs every check that can run outside Studio
  docs/                    PROJECT_PLAN · GAME_DESIGN · ART_DIRECTION ·
                           ARCHITECTURE · CROSS_PLATFORM · ANIMATION_MANIFEST ·
                           AUDIO_MANIFEST · ASSET_MANIFEST ·
                           OWNER/STAFF/GAMEPASS configuration · ADMIN_GUIDE ·
                           TESTING · BUILD_STATUS · REVIEW · PUBLISHING · EXPANSION
  OpenLate.rbxlx           the build artefact (open this in Roblox Studio)
```

## Quick start

```bash
cd open_late
./tools/check.sh          # syntax + client audit + 50 server tests + build + verify
```

Then open `OpenLate.rbxlx` in Roblox Studio and press Play. See
`docs/PUBLISHING.md` for the steps that must happen in the Creator Dashboard
(they cannot be done from this repository).

## Honest status

Verified here, and reproducible with `tools/check.sh`:

* every Luau file parses (41 files);
* the place builds and passes its structural checks (13 areas, 20 station parts,
  8 waypoints, the NPC template in `ServerStorage/NPCTemplates`, the client
  bootstrap in a real `StarterPlayerScripts`);
* 63 server rule tests run against the real service files in a mock Roblox
  environment: owner recognition, permission sets, staff restrictions, kick
  ordering, pass verification, rate limits, persistence, command parsing,
  audit logging, station reach and cooldowns, story pickups, missions,
  comfort settings, and a check that no asset id in the project is invented.

**Not yet verified, because there is no Roblox Studio in this environment:**
how the game feels, how the interface looks on a real phone, whether customers
walk into anything, frame rate under load, and the actual Studio playtest. Do
not treat the client as playtested. `docs/TESTING.md` lists exactly what to try.

## The rules this project keeps

* The owner is the numeric UserId in `src/ServerScriptService/ServerConfig.lua`
  (2486653722). Never a username, never a chat tag.
* Nobody is staff until the owner adds them by UserId; `InitialStaff = {}`.
* Every privileged action is resolved and checked on the server.
* No invented asset ids, product ids or account ids anywhere: passes, sounds,
  animations and upgrades all use documented placeholders.
* No remote function, no backdoor, no self-deleting log.
