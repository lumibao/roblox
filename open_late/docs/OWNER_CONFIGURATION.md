# OWNER CONFIGURATION

## The one authoritative fact

```
ServerScriptService/ServerConfig.lua
    OwnerUserId = 2486653722
    Ownership   = "PERSONAL"
    AccessMode  = "OWNER_AND_TRUSTED_STAFF"
    InitialStaff = {}
```

The Owner is identified by **numeric UserId only**. There is no username,
display name, chat tag, badge or password anywhere in the authorization path.
Renaming the account changes nothing; there is no name to match.

## Where it lives, and why

`ServerConfig.lua` is a `ModuleScript` under **ServerScriptService**, so it is
never replicated to a client. `Security.ResolveRole` reads it on the server for
every privileged call. A client cannot read the roster, cannot claim a role, and
cannot influence the result: the role is recomputed from the UserId on each
request, not trusted from an attribute or a payload.

## Ownership model

* `Ownership = "PERSONAL"` — the experience belongs to the individual account
  `2486653722`, not to a group. Nothing in this project grants rights to a group.
* The Owner is the only identity that can manage staff (`staff.add`,
  `staff.remove`, `staff.setRole`).
* `Security.AssignRole` refuses to set or change the `OWNER` role at runtime, and
  `StaffService` refuses to appoint, remove or demote the Owner. There is no code
  path in this project that can create a second Owner.

## What the Owner must do manually (this environment cannot)

1. Create/publish the experience **from the personal account 2486653722**.
2. Paste the real Game Pass ids into `Config.Passes` (see
   `GAMEPASS_CONFIGURATION.md`).
3. Add real staff UserIds to `InitialStaff` (see `STAFF_CONFIGURATION.md`) — the
   roster ships empty on purpose.
4. Confirm the DataStore name is enabled for the experience.
5. Run the Studio and device passes in `TESTING.md` / `CROSS_PLATFORM.md`.

## Verification status

* Owner recognition, staff refusal and "only the Owner manages staff" are covered
  by the mock-server test suite (`63 passed`), including a test that a
  non-owner cannot appoint, remove or set a role.
* **Not verified against the live Roblox API** — no account access here.
