# STAFF CONFIGURATION

## Roster

```
InitialStaff = {}   -- ships empty, deliberately
MaxStaff = 40
```

No staff identities are invented in this project. The Owner adds real numeric
UserIds to `InitialStaff` in `ServerScriptService/ServerConfig.lua`; until then
only the Owner holds any authority and the Staff module of the Control Center
shows an empty roster.

## Roles and what each can actually do

Taken directly from `Roles.Sets` — this table is a copy, the code is the source.

| permission | OWNER | HEAD_ADMIN | ADMIN | MODERATOR |
| --- | --- | --- | --- | --- |
| `dashboard.view` | ✓ | ✓ | ✓ | ✓ |
| `player.view` | ✓ | ✓ | ✓ | ✓ |
| `player.teleport` | ✓ | ✓ | — | — |
| `player.bring` | ✓ | ✓ | ✓ | — |
| `player.kick` | ✓ | ✓ | — | ✓ |
| `shift.manage` | ✓ | ✓ | — | — |
| `environment.manage` | ✓ | ✓ | — | — |
| `event.manage` | ✓ | ✓ | ✓ | — |
| `announce.send` | ✓ | ✓ | ✓ | — |
| `logs.view` | ✓ | ✓ | — | — |
| `logs.clear` | ✓ | — | — | — |
| `console.command` | ✓ | ✓ | ✓ | — |
| `staff.manage` | ✓ | — | — | — |

Ranks are `OWNER 4 > HEAD_ADMIN 3 > ADMIN 2 > MODERATOR 1`; a role can never
manage a role at or above itself, and the Owner is immutable.

Permissions are declared once (`Roles.PermissionsOf`) and checked by
`Security.Require(player, permission)` on the server for **every** admin action.
The Control Center hides modules the caller cannot use, but that is cosmetic: the
server refuses the action regardless of what the client shows.

## Adding staff (Owner only)

1. Owner opens Control Center → **Staff**.
2. Paste the person's numeric UserId and pick a role (HEAD_ADMIN / ADMIN /
   MODERATOR — never OWNER).
3. `staff.add` is validated server-side: integer id, role in the allowed set,
   not the Owner, under `MaxStaff`, rate-limited, audited (`staff.add`).
4. The appointment is written to the DataStore staff roster and the target's
   client receives `RoleChanged` immediately; rejoining is not required.
5. Removing someone (`staff.remove`) takes effect on their next request — the
   role is resolved per call, so a revoked staff member's next action is refused.

## Guardrails (verified by tests)

* The Owner cannot be appointed, demoted or removed by anyone, including itself.
* `OWNER` is not an appointable role; `Roles.IsAppointable("OWNER")` is false.
* A non-owner calling `staff.add` is refused and audited.
* Removing a staff member revokes their permissions on the next privileged call.
* Staff can never change the Owner's data, and cannot grant staff powers.

## What cannot be done here

Staff identities must come from the Owner. This document will not, and the code
will not, invent a UserId or a person.
