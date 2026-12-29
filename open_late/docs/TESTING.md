# Testing

## What runs here (and how to re-run it)

```bash
cd open_late
./tools/check.sh
```

| step | tool | current result |
| --- | --- | --- |
| Luau syntax | `tools/tests/lua_syntax.py` (real Lua 5.4 parser) | 41/41 files parse |
| Client audit | `tools/tests/client_audit.py` | 37 files, 0 problems |
| Server rules | `tools/tests/server_tests.py` + `roblox_mock.lua` | **63 passed, 0 failed** |
| Build | `tools/build_place.py` | 459 instances, 0.59 MB, 41 scripts |
| Place verification | `tools/verify_place.py` | all checks passed |

The syntax check uses a real Lua parser rather than a linter, and the source
avoids Luau-only syntax (`continue`, `+=`, type annotations) specifically so the
same files can be executed by the mock. Luau accepts that subset unchanged.

`roblox_mock.lua` implements the parts of Roblox the services touch — Instances
and attributes, Signals, Players, DataStore, MarketplaceService, Lighting,
Vector3/CFrame/Color3/Random, `task`, `math.clamp` — and the tests `require` the
**real files from `src/`**, not copies.

## What the 60 tests prove

Identity and ownership
* the owner id is the documented number and the mode is `PERSONAL` /
  `OWNER_AND_TRUSTED_STAFF`;
* no staff exist at boot (`InitialStaff = {}`);
* the owner is recognised by UserId only, and a staff record cannot shadow or
  demote them;
* `AssignRole(owner, …)` is refused;
* an ordinary player has no role.

Permissions and staff
* the four role sets match the brief exactly (13 / 11 / 6 / 3);
* rank ordering: peers cannot moderate each other, juniors cannot moderate
  seniors, nobody moderates the owner;
* staff cannot appoint, remove or change anyone (only the owner can);
* appointment requires a numeric UserId — a username is refused;
* the owner cannot appoint themselves, cannot appoint `OWNER`, cannot appoint a
  junk role, and cannot be removed or demoted;
* the roster persists to the data store, the owner is never written to it, and a
  returning staff member gets their role back on rejoin.

The admin channel
* a non-staff player is refused `dashboard`, `players` and everything else;
* unknown actions are refused *and* audited;
* admins cannot manage staff or list staff; head admins can read logs but not
  manage staff; moderators can only view players and kick;
* kick respects rank, the owner cannot be kicked, staff cannot kick themselves,
  and a kick reason is recorded;
* teleport/bring follow permissions and rank (`head admin cannot bring the
  owner`);
* the admin channel is rate limited (10 per 10 s — the 11th is refused);
* `/startshift` is refused to a role without `shift.manage` and accepted for the
  owner; `/settime`, `/weather`, `/blackout`, `/restore`, `/announce` change real
  state; missing arguments, unknown commands, missing slashes and unknown weather
  are refused.

Passes
* all three ship with `passId = 0` and are reported as unconfigured;
* an unconfigured pass cannot be prompted or bought (refused, audited);
* verified ownership grants the cosmetic; a failed ownership check grants
  nothing; a cancelled purchase grants nothing; a purchase event without
  verification grants nothing; the verified purchase after it does.

Gameplay and data
* jobs come from a fixed list, invalid jobs are ignored;
* stations cannot be worked while the store is closed, cannot be worked from
  across the store, pay the configured reward when worked in reach, and then sit
  on their cooldown;
* the register refuses to serve an empty queue and pays for a real one;
* picking up a story item records it on the profile and removes it from the
  world, and `Config.Story` has all five entries;
* upgrades cost money, cannot be double-bought, and cannot be afforded with
  insufficient cash;
* emotes are limited to the configured list;
* profiles save on leave and reload on rejoin;
* earning uses `Config.Economy` numbers and levels up on the curve;
* the audit log records successful kicks, denials and staff changes, and flushes
  to disk without losing its memory copy;
* customers spawn from the template, carry their state attributes, and fail safe
  when the template is missing;
* comfort settings are clamped and type-checked on the server, and an old profile
  grows the new settings keys when it loads;
* mission progress is bucketed per period, a claim is refused until the target is
  met, pays exactly once, and is audited;
* no animation, sound or pass asset id in the project is invented — all are 0.

## What is NOT tested here — and must be, in Studio

Nothing below has been run. Treat each line as a task, not a claim.

Playtest checklist
1. **Join and spawn** — you appear in the entrance, HUD draws, no output errors.
2. **Job select** — pick each of the seven jobs; the chip updates.
3. **Shift** — start a shift; watch all five stages with the clock moving 22:00 →
   06:00; pause/resume; end; results.
4. **Stations** — walk to each of the 15 station parts and press E: register (with
   a customer queueing), shelf, fridge, mop, trash, cook, CCTV, door, phone.
   Rewards appear as toasts and the HUD cash increases.
5. **Customers** — queue forms, patience runs out, abandoned customers walk out,
   labels follow them and hide at distance.
6. **Events** — force each event from the Control Center and watch the store
   respond; confirm a blackout looks dark but is still playable.
7. **Control Center** — open on desktop, phone and console. Check every module,
   including the confirmations, the staff form and the console.
8. **Second account** — owner + a non-staff player: confirm the player has no
   Control Center button and that forcing the remote is refused.
9. **Staff** — appoint the second account as MODERATOR, rejoin, confirm the
   button appears; try a kick of a higher rank and confirm the refusal.
10. **Passes** — with real product ids, buy one, cancel one, and confirm the
    audit log and cosmetics.
11. **Persistence** — earn, leave, rejoin; cash and upgrades survive.
12. **Performance** — 6 players, all stations busy, 10 customers, an event
    running: check the server's frame time and the client's (F9 → Performance).
13. **Title card, bag and haunting beats** — the title card's CLOCK IN actually starts a shift; the bag lists the real upgrades and shows passes as NOT PUBLISHED; trigger `phone_call` and `cctv_anomaly` from the Control Center and confirm each beat appears once and leaves.\n14. **Mobile** — thumb reach, prompt sizing, no text smaller than readable, no
    panel off-screen at 3:2 and 16:9. Use the device matrix in
    `docs/CROSS_PLATFORM.md`.
15. **Console** — D-pad reaches every button in every panel, the selection ring is
    visible, B backs out of a modal, no action needs a cursor.
16. **Input switching** — start on keyboard, pick up a controller: every label,
    the hint bar and the layout must change without a rejoin.

Known risks to look at first
* The Control Center's layout is code-drawn and has never been seen; expect to
  tune paddings/sizes.
* Customers move by straight-line lerp: they will walk through any fixture that
  ends up between a waypoint and the queue. The waypoints are placed to avoid it,
  but this needs a real look.
* `Atmosphere` fights `Lighting` presets on a blackout if the owner also changes
  weather mid-blackout.
* The 13 areas are one floor plan; the secret room's panel is a static part, not
  a working hidden door (see `docs/EXPANSION.md`).
