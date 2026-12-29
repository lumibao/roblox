# Publishing

Everything in this file happens in Roblox Studio or the Creator Dashboard. None
of it can be done from this repository, and none of it is done yet.

## 1. Open the place

```bash
cd open_late && ./tools/check.sh     # rebuild + verify first
```

Studio → **File → Open from File…** → `open_late/OpenLate.rbxlx`.

Check the Output window: you should see

```
[OpenLate] 10/10 services online — OPEN LATE: AFTER HOURS
```

on the server, and `[OpenLate] 8/8 client controllers running` on the client.
If a service is missing, the warning names it.

## 2. Confirm the identity settings before anything goes live

`src/ServerScriptService/ServerConfig.lua`:

* `OwnerUserId = 2486653722` — **your own account**. Everything about staff
  access is anchored to this number. If it is wrong, you will have no owner and
  no way to appoint anyone.
* `InitialStaff = {}` — leave it empty and appoint people in game, or fill it
  with real UserIds you have looked up yourself.
* `ExperienceOwnership = "PERSONAL"` — the experience must be created under your
  account, not a group. A group-owned experience would have a different
  permission model entirely and this code does not support it.

## 3. API services and data

Studio → **Game Settings (Home → Game Settings)**:

* **Security → Enable Studio Access to API Services**: on (needed for DataStores
  in Studio tests).
* **Security → Allow HTTP Requests**: not required by this build.
* **Options → Enable Studio Access to API Services** is per-place; publishing
  with it off means DataStores silently fail in the published place too.
* DataStores: `OpenLate_Players_v1`, `OpenLate_Staff_v1`, `OpenLate_Audit_v1` are
  created on first use. Nothing needs to be set up in the dashboard.

## 4. Publish the place

**File → Publish to Roblox As…** → create a new experience (or overwrite one you
own). Name it `OPEN LATE: AFTER HOURS`.

Then in the Creator Dashboard:

* **Places**: keep the maximum player count at 6 (the brief's 1–6 co-op design);
* **Access**: Public, or Private with friends for the first sessions;
* **Devices**: tick Phone, Tablet, Desktop, Console — the interface is built for
  all four;
* **Avatar settings** (optional): the game reads nothing from the avatar except
  the character it is given.

## 5. Create the passes

See `docs/GAMEPASSES.md`. Short version: Creator Dashboard → Monetization →
Passes → create the three, copy the ids into `Config.Passes`, rebuild, republish.
Until then the shop correctly shows them as `NOT CREATED` and sells nothing.

## 6. Sounds, animations, badges (all manual, all optional)

| asset | where | what to paste |
| --- | --- | --- |
| Sounds | Creator Dashboard → Development Items → Audio, upload, copy the id | `Config.Audio[*].soundId` |
| Animations | Studio → Animation Editor → publish → copy the id | `Config.Emotes[*].assetId` (field does not exist yet; see `docs/EXPANSION.md`) |
| Badge for "first shift" | Creator Dashboard → Engagement → Badges | award via `BadgeService` (not implemented yet) |

No ids are baked into the repository on purpose.

## 7. Before you announce it

* Join with a second account; confirm it has no Control Center button and that
  firing `AdminAction` from its console is refused.
* Check the audit log in the panel after those attempts: you should see
  `denied:` entries with the second account's UserId.
* Buy a pass with a tester account and confirm the log line `pass.granted`.
* Run the playtest checklist in `docs/TESTING.md`.

## 8. Updating later

```bash
./tools/check.sh                  # build + verify + tests
```

then re-open the place in Studio and publish over the same experience. The
`.rbxlx` is a build artefact: edit `src/` and `tools/map_core.py`, never the
place file, or the next build will overwrite your Studio edits.
