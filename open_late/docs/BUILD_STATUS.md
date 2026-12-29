# BUILD STATUS

As of this commit. Every line below is backed by a command in `tools/`, or is
explicitly marked as not run. **No Roblox Studio and no Roblox account exist in
this environment**, so "runtime" is never claimed.

## Gate results (run with `./tools/check.sh`)

| gate | command | result |
| --- | --- | --- |
| Luau syntax | `tools/tests/lua_syntax.py` (real Lua 5.4 parser) | **41/41 files parse** |
| Client API audit | `tools/tests/client_audit.py` | **41 files audited, 0 problems** |
| Server rules | `tools/tests/server_tests.py` + `roblox_mock.lua` | **63 passed, 0 failed** |
| Place build | `tools/build_place.py` | **459 instances / 0.59 MB / 41 scripts / 22 stations / 13 areas** |
| Place verify | `tools/verify_place.py` | **all checks passed** — 34 animated props, 22 touch-capable prompts, story items, waypoints, client bootstrap placement |
| Source package | `tools/make_source_zip.py` | 70 files |

## Acceptance criteria

Status key: **✅ implemented + statically verified** · **🟡 implemented, pending
external asset/configuration** · **⛔ not done**

| criterion | status | evidence |
| --- | --- | --- |
| Main environment implemented | ✅ | 459 instances, 13 areas, verify gate |
| Players can enter and navigate | ✅ static | spawn waypoint `WP_Spawn`, 8 waypoints, walkable layout |
| Main gameplay loop | ✅ static | ShiftService 5 stages, JobSelect → EconomyService rewards |
| NPC customers behave properly | ✅ static | CustomerService state machine + mock tests; no live pathfinding run |
| All main jobs have interactions | ✅ static | 7 jobs, 22 prompts, station tests (incl. delivery + repair) |
| Shift system works | ✅ static | start/pause/resume/end/reset tested in mock |
| Random events work | ✅ static | 7 events, trigger/cancel/reset tested |
| Player economy works | ✅ static | sale/task/upgrade tests, server-authoritative |
| Progress saves properly *where tested* | 🟡 | DataStore path mocked + tests; **no live DataStore run** |
| Main GUI works | 🟡 | 12 panels build and parse; **never rendered on screen** |
| Game Pass interfaces | ✅ static | shop, owned state, unconfigured refusal tested |
| Game Pass ownership integration | 🟡 | server verification code + tests; **passes unpublished (ids 0)** |
| Owner 2486653722 recognized | ✅ static | ServerConfig + Security tests |
| Milestones awarded once, server-side | ✅ static | AchievementService tests: no payout until earned, no second payout |
| Slash commands share the console permission path | ✅ static | ChatCommands tests: refusal, unknown command, rate limit |
| Owner-only staff management | ✅ static | staff.add/remove/setRole refusal tests |
| Staff permission checks | ✅ static | per-permission tests |
| Administrative actions protected | ✅ static | remote validation, rate limits, audit log |
| Cross-platform controls | ✅ static | InputMap, 11 actions, 3 input modes |
| Responsive GUI | ✅ static | Metrics, safe-area, focus groups, target sizes; **not rendered** |
| Important animations implemented or documented pending | 🟡 | object animations real; 24 character clips all `assetId = 0` |
| Audio implemented or documented pending | 🟡 | 17 cues wired, all `soundId = 0`; pipeline tested, audio absent |
| Major security tests pass | ✅ | 63 mock-server tests incl. privilege escalation attempts and chat-command refusal |
| Critical bugs corrected | ✅ | every gate green at this commit |
| Documentation matches build | ✅ | counts in this file are generated from the gates above |

## What is deliberately not claimed

1. **Nothing has been seen.** No frame of this place has been rendered. Layout
   correctness, readability, overlap and clipping are **unverified**.
2. **Nothing has been played.** No customer has walked, no shift has ticked, no
   purchase has completed.
3. **No asset exists.** 24 animation ids and 17 sound ids are placeholders; the
   three Game Pass ids are 0.
4. **DataStore is mocked.** Persistence logic is tested, the live service is not.
5. **Multiplayer is mocked.** Two simulated players exercise the services; no
   live server has held six.

## Next actions, in the only sensible order

1. Studio playtest: one full solo shift, then two players (see `TESTING.md`).
2. Device matrix: phone portrait + landscape, tablet, 1080p, ultrawide, console
   (`CROSS_PLATFORM.md`).
3. Fix whatever those two passes find. They will find something.
4. Author and upload the animation and audio assets, paste ids, verify markers.
5. Publish the three passes, paste ids, make a test purchase.
6. Live DataStore soak test with two accounts.
