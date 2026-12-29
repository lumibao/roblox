# Control Center and staff

## Who is the owner

`src/ServerScriptService/ServerConfig.lua`:

```lua
ServerConfig.OwnerUserId = 2486653722      -- a number, never a name
ServerConfig.OwnerRole = "OWNER"
ServerConfig.ExperienceOwnership = "PERSONAL"
ServerConfig.AdminAccessMode = "OWNER_AND_TRUSTED_STAFF"
ServerConfig.InitialStaff = {}             -- nobody is staff yet
```

The owner is recognised on every join by comparing `player.UserId` with that
number, before the staff roster is even read. A roster entry for the same UserId
cannot shadow it, cannot demote it, and cannot be created: `Security.AssignRole`
refuses `OWNER` outright.

## Adding staff

In game, as the owner: **Control Center → Staff → type a numeric UserId → pick a
role → Add** (confirm). Or in `ServerConfig.InitialStaff` before publishing:

```lua
ServerConfig.InitialStaff = {
    ["1234567890"] = "HEAD_ADMIN",
    ["0987654321"] = "ADMIN",
}
```

Keys are strings (DataStore-shaped) but must be digits; `StaffService.Load`
drops anything that is not numeric, is the owner, or is not an appointable role.
The roster is stored in `OpenLate_Staff_v1/roster`, keyed by string UserId.

Only the owner can add, remove, promote or demote. Head Admins and Admins do not
hold `staff.manage`; if they send the action anyway they are refused and the
refusal is audited.

## Permissions

| permission | owner | head admin | admin | moderator |
| --- | :-: | :-: | :-: | :-: |
| dashboard.view | ✓ | ✓ | ✓ | ✓ |
| player.view | ✓ | ✓ | ✓ | ✓ |
| player.kick | ✓ | ✓ | ✗ | ✓ |
| player.bring | ✓ | ✓ | ✓ | ✗ |
| player.teleport | ✓ | ✓ | ✗ | ✗ |
| shift.manage | ✓ | ✓ | ✗ | ✗ |
| environment.manage | ✓ | ✓ | ✗ | ✗ |
| event.manage | ✓ | ✓ | ✓ | ✗ |
| announce.send | ✓ | ✓ | ✓ | ✗ |
| console.command | ✓ | ✓ | ✓ | ✗ |
| logs.view | ✓ | ✓ | ✗ | ✗ |
| staff.manage | ✓ | ✗ | ✗ | ✗ |
| logs.clear | ✓ | ✗ | ✗ | ✗ |

`logs.clear` exists as a permission but **no action implements it**: staff cannot
delete the audit log in this build, and the owner cannot either from the panel.
Clearing would be an owner-only, audited action if it is ever added.

## Modules

* **Dashboard** — server status, player count, staff online, shift stage and
  clock, weather, active events, recent admin activity, and quick shift buttons.
  Refreshes once a second while open.
* **Players** — searchable by name, display name or UserId; name, UserId, role,
  level, cash, reputation, job; Teleport, Bring, Kick (confirm). Bring and Kick are greyed out for targets at or above
  your rank, and the server enforces the same rule.
* **Shift** — start, pause, resume, end, reset; duration scale 0.6–1.4; set the
  in-game hour; difficulty presets.
* **Environment** — clear, rain, fog, night (fog distance, brightness, clock);
  blackout and restore power (the same event the game triggers itself).
* **Events** — trigger any event from the catalog, cancel one, reset all, spawn
  an ordinary or a mysterious customer.
* **Announce** — a banner to every player, four tone presets (info, shift,
  warning, mystery), 180 character limit, 20 second cooldown.
* **Staff** — owner only: appoint by UserId, change role, remove.
* **Logs** — the last 60 audit entries: timestamp, actor name, UserId, role,
  action, result, detail.
* **Console** — the slash commands below, with the same permission checks as the
  buttons.

## Commands

```
/startshift            /endshift              /pause
/resume                /resetshift            /settime 3
/weather rain          /weather clear|fog|night
/blackout              /restore
/event power_outage    /event cctv_anomaly    /event phone_call
/spawncustomer
/announce <text…>
/bring <userId>
/kick <userId> <reason…>
```

Validation: the command must start with `/`, unknown commands are refused,
missing arguments are refused (`/settime` without an hour), unknown weather and
unknown events are refused, and the caller needs the permission of the action
the command maps to. Five commands per ten seconds.

## Rate limits and cooldowns (from `ServerConfig.Limits`)

| thing | limit |
| --- | --- |
| admin actions | 10 per 10 s per player |
| console commands | 5 per 10 s |
| kicks | 8 per 5 min |
| announcements | 1 per 20 s (owner exempt) |
| forced events | 1 per 45 s (owner exempt) |
| station work | 12 per 10 s per player |
| shop requests | 10 per 10 s |
| emotes | 5 per 10 s |

## Audit log

Every privileged attempt is written with actor UserId, actor name, role at the
time, action, target, result (`ok` / `denied` / `failed` / `error` / `cancelled`)
and a detail string. Denials are logged too — including "unknown action" and
"not permitted" — so an attempt to use the panel without permission leaves a
trace. The log is kept in memory (≤120 entries) and flushed to
`OpenLate_Audit_v1/log` every 20 entries and on `BindToClose` (≤400 on disk).

## What is deliberately absent

* No group-owned permissions, no Rank API, no "creator" tag checks.
* No chat-based admin commands: everything goes through the remote or the panel.
* No hidden accounts. The only privileged identity in the source is
  `OwnerUserId`; search for `2486653722` and you will find it once.
