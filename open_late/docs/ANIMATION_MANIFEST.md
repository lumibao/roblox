# ANIMATION MANIFEST

## The honest summary first

`Config.Animations` contains **24 entries**: 16 for the player, 8 for NPCs.
**Every entry has `assetId = 0`.** No custom animation has been authored or
uploaded — that requires Roblox Studio's animation editor and a Roblox account,
neither of which exists in this environment.

What *is* implemented:

* the full action table, rig, priority, loop flag and **marker timing** for each
  entry, so sound and effects fire on the animation's beats rather than on the
  key press;
* a runtime that plays the real `Animation` the moment an id is supplied
  (`Controllers/Animation.lua`), and until then plays a labelled stand-in;
* **object animations that are real geometry moving**, listed below;
* per-NPC procedural variation that does not need any upload.

A test asserts every id is 0, so no document can drift into claiming otherwise.

## Player set (16)

| id | label | priority | markers |
| --- | --- | --- | --- |
| `idle` | Idle | Idle | — |
| `walk` | Walk | Movement | `footstep_left`, `footstep_right` |
| `run` | Run | Movement | `footstep` |
| `carry` | Carry | Action | — |
| `scan` | Scan | Action | `scan` (beep at contact) |
| `bag` | Bag | Action | `bag` |
| `mop` | Mop | Action | `mop` |
| `sweep` | Sweep | Action | — |
| `cook` | Cook | Action | `cook` |
| `pour` | Pour coffee | Action | `coffee` |
| `cctv` | Camera check | Action | — |
| `fridge` | Fridge door | Action | `door` |
| `pickup` | Pick up | Action | `pickup` |
| `look` | Look around | Action | — |
| `scared` | React | Action | — |
| `celebrate` | Celebrate | Action | `cheer` |

## NPC set (8)

`npc_walk`, `npc_idle`, `npc_browse`, `npc_pickup`, `npc_talk`, `npc_pay`,
`npc_turn`, `npc_suspicious`.

NPC variation is *not* waiting on uploads: each rig derives a deterministic phase
from its own name, so sway timing, speed and depth differ per customer, and
mysterious customers use a slower, deeper motion and occasionally turn to face
the nearest player.

## Marker → sound map (implemented, `Controllers/Animation.lua`)

| marker | cue | notes |
| --- | --- | --- |
| `scan` / `beep` | `sfx_register` | fires on contact, not on the keypress |
| `drawer` | `sfx_register` | drawer opens with the drawer sound |
| `door` | `sfx_door` | automatic doors and fridge |
| `footstep*` | `sfx_step` | on the animation's own beats |
| `pickup` | `sfx_step` | product handling |
| `cheer` | `sfx_reward` | rewards only |

## Object animations — these are real, not placeholders

| object | behaviour | file |
| --- | --- | --- |
| Security cameras (3) | slow out-of-phase pan, stops under reduced motion | `Props.lua` |
| Wall clock (hour + minute hands) | follows the shift clock hour | `Props.lua` |
| Automatic doors (2) | slide open for any body within 14 studs | `Props.lua` |
| Fridge doors (5) + interior glow (5) | swing on hinge, interior light warms | `Props.lua` |
| Ceiling tubes (4) | dim and grey out on power failure | `Props.lua` |
| Streetlights (4) | fade on power failure | `Props.lua` |
| Scanners (3) | flash on a completed scan | `Props.lua` |
| Drawers (3) | open, hold, close on a sale | `Props.lua` |
| Receipt printers (3) | animated alongside the drawer | `Props.lua` |
| Rain, fog, window flicker | lighting/fog state from server attributes | `Atmosphere.lua` |
| CCTV static, letterbox beat, vignette | event-driven framing | `Haunting.lua` |

## Upload procedure (the remaining external step)

1. Open the place in Studio → **Avatar → Animation Editor** (or a downloaded rig
   in Blender) and author each clip against the R15 rig.
2. Publish each as *My Animations*, copy the numeric id.
3. Paste into `Config.Animations[id].assetId`.
4. Re-run `./tools/check.sh` — the "no invented ids" test will start failing once
   real ids exist, deliberately, so update it in the same commit with evidence.
5. Play the clip in Studio and confirm each marker lines up with the beat listed
   above before marking anything "verified".

**Status:** object animations implemented; character animations **pending external
assets**. Nothing in this repository claims a character animation is complete.
