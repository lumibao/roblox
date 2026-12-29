# SELF-REVIEW

The brief asks for separate reviews after implementation. This is that review,
with the findings that actually changed code listed first — a review that found
nothing would be a review that did not look.

## Findings that were fixed

| finding | where | fix |
| --- | --- | --- |
| Two panels asked for theme keys that did not exist (`FontBlack`, `FontCode`), and a third for `Fog`; nil fonts silently fall back to Roblox's default, which is exactly how a project starts looking assembled | `UiKit.Theme` | Added the three roles explicitly (display, numeric, fog) instead of patching call sites |
| The bag looked up owned passes by `pass.passId`, but the profile stores them by pass id string (`"vip"`), so an owned pass would never have shown as owned | `Inventory.lua` | Keyed by `pass.id`, matching `PlayerDataService` and `GamePassService` |
| A mysterious customer turned to stare at the player and was never turned back, leaving the rig rotated until the server next moved it | `Haunting.lua` | Store the original pivot, restore it only if the server has not moved the NPC since |
| The HUD's own duplicate-list call and a stray `height` key were left over from an earlier layout attempt | `Inventory.lua`, `Menu.lua` | Removed; `UiKit.scroll` already installs its list layout |
| A redundant `.replace` target meant the prompt attributes (`ClickablePrompt`, `MoStationKind`) were never applied — prompts would have been keyboard-only on phones | `tools/map_core.py` | Attribute written and now asserted by the verify gate for all 20 prompts |
| A Python builder had been given Lua idioms (`#table`, `~=`) and could not run | `tools/map_core.py` | `len()`, `!=`; the art pass now builds |

## Game design review

The loop is legible: clock in, work a stage, see a report, spend money. The risk
is that seven jobs across twelve minutes is a lot of surface for a solo player, so
difficulty scales with headcount and no job is mandatory to finish a shift. Open
question that only a playtest can answer: whether the strange hours arrive too
late to be noticed by someone who plays one shift.

## Art direction review

The palette is enforced in two places (map generator and UI theme) and nowhere
else, so it cannot drift piecemeal. Interior objects are placed by category, not
scattered. The weakest point is repetition inside a category — the generator
varies size and colour per unit but not silhouette. Acceptable at this scale,
worth authoring real shelving once Studio is available.

## Animation review

Object animation is real and restrained: cameras pan out of phase, the clock
follows the shift clock, doors open for bodies. Character animation is honest
scaffolding: 24 configured clips, all `assetId = 0`, with a labelled stand-in and
markers that fire sound at the right beat. It is *not* an animation system that
looks finished, and no document claims it does.

## UI review

One widget kit, one type scale, one card. Layout is metric-driven and every
screen is a focus group for controllers. What this review cannot see is pixels:
overlap, clipping and text fit are **unverified**. The known sharp edge is the
Control Center's log table on a 5-inch portrait phone — the search toolbar has
room, the table may not. First thing to check in the device pass.

## Engineering review

38 files, clear ownership: services own state, controllers own pixels, `Net.lua`
owns the wire, `Config.lua` owns numbers. No circular requires (checked by the
audit: controllers require downward only). `Main.server.lua` boots in dependency
order and every client controller starts inside `pcall`, so one bad panel does
not take the interface with it.

## Security review

* Every privileged call resolves the caller's role from `ServerConfig` per
  request; nothing trusts an attribute, a GUI or a payload.
* No RemoteFunctions. One allowlist. Rate limits on admin, shift, job, shop,
  settings, missions and emote channels.
* The Owner cannot be created, demoted or removed at runtime; `OWNER` is not
  appointable.
* Unconfigured passes grant nothing, and a failed ownership check is treated as
  **not owned**.
* Residual risk: the audit log is in-memory with a flush hook; a determined
  staff member with `logs.clear` (Owner only) can clear it. Documented, not
  hidden.

## Multiplayer review

State is global (shift, events, customers) and progression is per player. The
mock exercises two simulated players for isolation and privilege tests. Not
verified: six live players, network latency, or two players racing the same
prompt.

## Performance review

Cheap by construction: primitives, four point lights, one NPC template, customer
cap scaled by headcount, client motion at frame rate over a small model list.
No measurement exists, because there is no runtime to measure. Claiming a frame
rate would be fabrication.

## Monetization review

Cosmetic only, server-verified, correctly refuses when unconfigured, and the shop
shows "not published" rather than a fake price. Blocked on the Owner publishing
three passes.

## What still stands between this and a release

1. Studio playtest (solo, then two players).
2. Device matrix across phone, tablet, desktop, ultrawide, console.
3. Uploaded animation and audio assets with markers verified by ear.
4. Three published passes and one real test purchase.
5. A live DataStore soak test.
