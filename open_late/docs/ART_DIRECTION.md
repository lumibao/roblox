# ART DIRECTION — HANDCRAFTED MIDNIGHT URBAN NOSTALGIA

## The idea in one line

A store that has been open for eleven years, photographed at 2 a.m., with the
lights that were installed in 2014 and the floor that was mopped this evening.

## Palette (locked, `Modules/UiKit.lua` and `tools/map_core.py`)

| role | colour | used for |
| --- | --- | --- |
| Midnight Navy | `#101827` | night sky, UI base, unlit surfaces |
| Rain Blue | `#243B53` | wet asphalt, wall panels, secondary UI |
| Neon Cyan | `#4DD0E1` | store signage, price strips, cool light |
| Warm Amber | `#FFC46B` | interior light pools, money, the safe |
| Mystery Purple | `#A66BDD` | mystery customers, journal, the secret room |
| Fog Silver | `#AAB4C3` | fog, quiet captions, secondary text |

Two colours deliberately never touch: Amber and Purple. Warm light belongs to
the store; purple belongs to the thing that is not the store.

## Interior — what is actually in the build

* Merchandise with **varied packaging geometry** (boxes, cans, bottles, bags)
  placed by category, not by scatter: dairy in the cooler, snacks at eye height,
  cans on the bottom shelf.
* **Paperwork as set dressing with a purpose**: receipts on the counter, a notice
  board with three notices at three angles, a clipboard that belongs to the
  inspection event.
* **Wear**: scuffed tiles, a spill decal near aisle two, taped price strips, a
  stain under the mop station.
* **The till is a machine**, not a prop: scanner, drawer, receipt printer and a
  terminal glow — each a separate part so it can move (`MoAnim` attributes).
* **Lighting is layered**: warm ceiling tubes over the aisles, a cool cyan spill
  from the sign, one amber lamp over the counter, fridge glow inside the doors,
  and the streetlight leaking through the front glass.
* **Camera angle** favours the counter: from behind the till you see the door,
  three aisles and the security monitor.

## Exterior

Wet asphalt with puddles that catch the streetlight, four streetlights with real
`PointLight` sources, a utility pole and a sagging cable, an apartment block with
a grid of lit and unlit windows, distant traffic glow, fog that thickens after
midnight, and rain streaks that read as streaks rather than a haze.

## UI

* Type roles: **display** (Gotham Black, used twice per screen at most),
  **readable sans** (Gotham), **compact info** (Gotham Medium 11–12), **numbers**
  (Code, for money, clock and audit lines).
* One card shape, one corner radius (10), one stroke weight (1 px at 45–70 %
  transparency), one padding scale.
* Colour carries meaning: Cyan = interactive, Amber = money/reward, Purple =
  mystery, Silver = information, Danger red reserved for destructive admin acts.
* Nothing glows that does not emit light in the world.

## Anti-patterns this project forbids

No glowing outlines. No neon gradients across cards. No glassmorphism. No grid
of identical rounded cards used as a layout crutch. No oversized title above
every panel. No particle spam. No props placed "for detail" without a reason. No
repeated NPC appearance. No default Roblox UI. No mismatched icon sets (there is
no icon set: labels are typographic). No animation on every element.

## Implementation notes

The map is generated (`tools/map_core.py`), so the palette is enforced in code:
`PALETTE` is the only source of colour in the world geometry, and the same hex
values are literals in `UiKit.Theme`. Changing one requires changing both, which
is intentional friction — the UI and the world drifting apart is the most common
way a project like this starts looking assembled rather than designed.

**Status:** implemented and statically verified (geometry, palette, prop counts
in the verify gate). **Not runtime-tested** — nobody has looked at a rendered
frame of this build yet.
