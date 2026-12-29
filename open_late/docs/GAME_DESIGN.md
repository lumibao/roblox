# GAME DESIGN — OPEN LATE: AFTER HOURS

## The night in numbers

| | |
| --- | --- |
| Shift length | ~12 minutes of stage time (5 stages: 60 / 240 / 220 / 150 / 45 s, scaled 0.6–1.4× by difficulty) |
| Stages | Preparation → Normal Hours → Strange Hours → The Last Customer → Shift Results |
| Jobs | 7: cashier, stocker, cleaner, food attendant, security, deliveries, maintenance |
| Stations | 22 prompts across 13 areas |
| Customers | template-driven, 6 archetypes + 5 mystery encounters |
| Events | 7 random events, weighted, timed, server-owned |
| Story | THE LAST EMPLOYEE — 5 discoverable items + a secret room |
| Progression | cash, XP, level, reputation, 5 upgrades, 6 missions, 13 milestones, journal |

## The seven jobs

| job | station kind | what the player actually does | failure cost |
| --- | --- | --- | --- |
| Cashier | `register` | scan, bag, thank; the scan waits on the server's cooldown | queue grows, customers abandon |
| Stocker | `shelf` | restock shelves before they run empty | shelves empty, sales drop |
| Cleaner | `mop` | spills and tracked-in rain on the floor | reputation drops |
| Food Attendant | `cook` | coffee, noodles, transfer to the counter | food orders time out |
| Security | `cctv` | watch cameras, log anomalies | anomaly event runs unchecked |
| Deliveries | `crate` | unload the crates in the stockroom | shelves stay empty |
| Maintenance | `repair` | repair a broken fridge (clears the event) | breakdown runs its full 80 s |

Jobs are chosen with a picker, not assigned by the server, and a player can
switch mid-shift. The HUD shows the current job and its next task.

## Customers

Archetypes (weighted): student, office worker, family, regular, impatient,
mysterious. States: `enter → browse → queue → pay → leave`, with `abandon` and
`despawn` exits. Mystery encounters are separate spawns: The Silent Customer,
The Midnight Shopper, The Forgotten Customer, The Returning Stranger, The Wrong
Customer — each with its own label, patience and one behavioural quirk (stands
still, never blinks, pays with an expired receipt, and so on).

Server rules that matter:

* spawning is capped per player count and by the difficulty scalar;
* a customer that fails every path attempt is despawned, never left stuck;
* only the server decides whether a service counted.

## Events

| id | length | weight | what it does |
| --- | --- | --- | --- |
| `power_outage` | 55 s | 3 | lights die, fridges go quiet, ceiling tubes dim |
| `fridge_failure` | 80 s | 3 | aisle two drips, fridge glow stays on |
| `cctv_anomaly` | 45 s | 2 | camera three shows an aisle nobody stocked |
| `phone_call` | 30 s | 2 | the store phone rings, line cut in 2009 |
| `inspection` | 70 s | 1 | clipboard at the glass |
| `missing_delivery` | 60 s | 2 | crates never arrived |
| `strange_customer` | 40 s | 3 | somebody very still by the door |

Events set attributes on `workspace.OpenLate`; the client dresses them
(`Atmosphere.lua`, `Props.lua`, `Haunting.lua`). Cancelling an event clears the
attributes, so nothing lingers.

## Story: THE LAST EMPLOYEE

Five items (`Story_1`…`Story_5`) are placed in believable spots — a receipt in
the till drawer, a note taped inside the break-room locker, a tape in the
security office, a photo in the stockroom, and something in the room that is not
on the floor plan. Each is a `ProximityPrompt`; discovering one writes to the
profile, opens a journal entry and nudges the night's tone. The secret room
(`13_SecretRoom`) is behind the stockroom and is not signposted.

## Progression and economy

| lever | source | sink |
| --- | --- | --- |
| store cash | serving customers, tasks | upgrades (400–1200) |
| employee XP | per sale, per task, per shift | level thresholds |
| reputation | clean floors, fast service, unserved customers | — |
| passes | Robux, cosmetic only | — |

Upgrades: Wider Shelves ($400), Faster Till ($650), New Fridges ($800), Bigger
Sign ($1200), Better Coffee ($900). All five are permanent, per player, and
never grant an advantage another player cannot earn.

**Milestones** (13) are lifetime, not per-shift: first sale, fifty sales, five
hundred scans, one night, ten nights, level 5, level 10, reputation 100, first
story item, all five, first upgrade, all five upgrades, ten hours worked. Each
pays cash once, is written to the profile by the server, and is audited.

**Commands** work on two surfaces — the Control Center console and chat — through
the same function and the same permission table: `/startshift`, `/endshift`,
`/pause`, `/resume`, `/resetshift`, `/settime`, `/weather`, `/blackout`,
`/restore`, `/event`, `/spawncustomer`, `/announce`, `/bring`, `/kick`. A
non-staff player typing one gets `not permitted` and an audit entry.

Missions rotate on fixed periods (daily = one day bucket, weekly = 604800 s
bucket) and pay once. Counters: `sales`, `items`, `tasks`, `shifts`.

## Multiplayer

* One shared store state; the shift clock, events and customer flow are global.
* Per-player economy and progression; a level 20 player and a level 1 player
  work the same night at their own pace.
* Difficulty scales with headcount so a full server is not trivially easy and a
  solo night is not impossible.
* No PvP, no friendly fire, no player-to-player trading.

## What this design deliberately refuses

* No jump-scare audio spikes, no forced camera shake, no flashing that cannot be
  disabled.
* No pay-to-win pass: everything purchasable is cosmetic.
* No "mystery" that resolves into nothing: every clue is written to the journal.
