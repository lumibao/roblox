# Architecture

## Explorer hierarchy (as built)

```
Workspace
  SpawnLocation
  OpenLate                        Folder   attributes: PowerOn, Weather, event flags
    Structure                     Folder   floors, walls (13 named area slabs)
    Fixtures                      Folder   aisles, fridges, tills, office, alley…
    Stations                      Folder   15 station parts + 5 story items
    Waypoints                     (inside StoreLayout)
    StoreLayout                   Folder
      Waypoints                   Folder   WP_Spawn, WP_Aisle, WP_Queue, WP_Exit, WP_Shelf1..4
      Customers                   Folder   NPC models are parented here at runtime
    Lights                        Folder   PointLights
    Areas                         Folder   13 empty, named, attributed markers
ReplicatedStorage
  Shared/Config.lua               palette, jobs, shift stages, economy, passes, audio, emotes
  Shared/Net.lua                  19 named channels, one RemoteEvent each
  Modules/InputMap.lua            actions -> keyboard/gamepad/touch, live mode
  Modules/UiKit.lua               theme, widgets, metrics, safe area, focus
  Modules/AdminPanel.lua          the Control Center
  Remotes/                        AdminAction, ShiftState, HudUpdate, … (created by Net.Init)
ServerScriptService
  Main.server.lua                 boot order, pcall per service
  ServerConfig.lua                OWNER USERID, InitialStaff, limits, datastore names
  Services/
    Roles.lua                     permissions, role sets, ranks
    SecurityService.lua           role resolution, Require, rate limits, audit log
    StaffService.lua              roster CRUD (owner only), persistence
    PlayerDataService.lua         profiles, autosave, BindToClose
    GamePassService.lua           server-side ownership verification, grants
    ShiftService.lua              5 stages, clock, pause/resume, difficulty scaling
    CustomerService.lua           10 customer kinds, 4 Hz tick, waypoint movement
    EconomyService.lua            stations, rewards, upgrades
    EventService.lua              random + forced events, world attributes
    AdminService.lua              the action dispatch table and the /command parser
    RequestService.lua            gameplay remotes (job, interact, shop, settings, emote)
    MissionService.lua            daily/weekly mission state and claims
    AchievementService.lua        13 lifetime milestones, server-awarded once
    ChatCommands.lua              slash commands in chat → AdminService.RunCommand
ServerStorage
  NPCTemplates/CustomerTemplate   cloned by CustomerService, never visible to clients
StarterPlayer
  StarterPlayerScripts            real class (not a Folder)
    Client.client.lua             boot
    Loading.lua                   boot card; progress driven by real init count
    Controllers/                  Atmosphere, Hud, Props, Animation, Menu, Haunting,
                                  Inventory, Profile, Interact, Customers, Jobs,
                                  ShopPanel, Emotes, Journal, Missions, Settings,
                                  Audio, AdminClient
StarterGui                        (empty: every screen is built from code)
Lighting                          night palette, Atmosphere, Bloom, ColorCorrection
```

`ServerConfig.lua` and every service live in `ServerScriptService`; nothing that
decides permissions is in a replicated folder. `Config.lua` in
`ReplicatedStorage` is client-safe by design: palette, prices, pass ids, job
names — no owner id, no roster, no permission logic.

## The authority chain

```
client button
   → RemoteEvent (AdminAction)
      → AdminService dispatch table
         → Security.Require(player, permission)      -- role resolved on the server
            → Roles.Has(role, permission)
         → handler (StaffService / ShiftService / EventService / …)
            → Security.Audit(actor, action, result)  -- DataStore every 20 entries
         → AdminResult(player, action, ok, message)
            → the panel redraws with what the server said
```

There is no second path. `/startshift` typed in the console goes through the
same table as the Start button (`AdminService._runCommand` looks the command up
in `COMMANDS`, then calls the *same* `ACTIONS` entry), so a command can never be
softer than the button.

Gameplay requests take the same shape but a smaller table: `RequestService`
validates the payload, rate-limits, then calls the service that owns the rule.

## Roles

| role | permissions | can be appointed |
| --- | --- | --- |
| OWNER | all 13 | no — it is the account |
| HEAD_ADMIN | 11 (no `staff.manage`, no `logs.clear`) | by owner |
| ADMIN | `dashboard.view`, `player.view`, `player.bring`, `event.manage`, `announce.send`, `console.command` | by owner |
| MODERATOR | `dashboard.view`, `player.view`, `player.kick` | by owner |

Rank: OWNER 4, HEAD_ADMIN 3, ADMIN 2, MODERATOR 1. `Roles.CanModerate` refuses
peers and anything above; `Roles.CanManage` is owner-only and refuses OWNER as a
target. `Security.AssignRole` independently refuses to write OWNER, so even a
bug in `StaffService` cannot mint a second owner.

## Shift

Five stages, `preparation 60s → normal 240s → strange 220s → finale 150s →
results 45s` at duration scale 1.0 (≈12 minutes). The store clock runs 22:00 →
06:00 across the whole shift. Difficulty is a table indexed by player count
(`1.0, 0.72, 0.58, 0.48, 0.42, 0.38`), which drives customer interval
(9.0 s down to a 3.2 s floor) and patience (26 s base, per-kind multipliers).

## Customers

Ten kinds — student, office worker, family, regular, impatient, plus five
mysterious ones (Silent, Midnight Shopper, Forgotten, Returning Stranger, Wrong
Customer). State machine: `entering → browsing → queue → served → leaving`.
Movement is a straight `PivotTo` lerp along the named waypoints at 4 Hz, not a
PathfindingService request per NPC: the store is one corridor, so the path is
the same every time. There is a hard cap of 10 concurrent customers.

Serving is authoritative: `CustomerService.ServeFront` picks the front of the
queue, `EconomyService` pays from `Config.Economy` — the client sends only the
station name it is standing at.

## Events

`EventService` owns `power_outage`, `fridge_failure`, `cctv_anomaly`,
`phone_call`, `inspection`, `missing_delivery`, `strange_customer`. Each event is
a set of attributes on `workspace.OpenLate`; the client only draws them. During
Strange Hours and the Finale they fire on their own every 50–95 s; the Control
Center can force, cancel or reset them.

## Persistence

| store | key | contents |
| --- | --- | --- |
| `OpenLate_Players_v1` | `player_<userId>` | cash, xp, level, reputation, sales, passes, cosmetics, upgrades, settings (audio, camera, comfort), story discoveries, per-period mission progress |
| `OpenLate_Staff_v1` | `roster` | `{ ["<userId>"] = { role, addedAt, addedBy } }` |
| `OpenLate_Audit_v1` | `log` | ≤400 entries on disk, ≤120 in memory |

The staff roster is keyed by **string** userIds because DataStore keys are
strings; `StaffService` converts back with `tonumber`. The owner is never written
to it.

## Known gaps (documented, not hidden)

* Client code has never run in a real Roblox client. See `docs/TESTING.md`.
* Emotes are procedural (floating label + hop), not uploaded animations.
* `Config.Animations` holds 28 entries (17 player, 11 NPC) with `assetId = 0`:
  the action labels, marker timings and sound hooks are wired, the authored rig
  animations are not — see `docs/EXPANSION.md`.
* Sounds are silent until ids are pasted into `Config.Audio`.
* The store is one floor; the "Upgrades" system changes rewards, not geometry.
* The journal (`THE LAST EMPLOYEE`) reads the five story entries from
  `Config.Story`; entries not yet found show only their area.
