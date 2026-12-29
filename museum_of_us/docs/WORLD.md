# THE WORLD

Twenty-one districts, one continuous map, no loading screens and no chapter
select. The museum is the centre of it, not the whole of it: you can walk out of
the front doors and keep going for a very long time.

![The world from above](world_map.png)

*Diamonds are district gates, gold dots are the seventy-two discoverable memory
objects, and the pale rectangle in the middle is the museum itself.*

---

## 1. The map

Coordinates are studs: **x** east, **z** south, ground at y = 0. The museum
occupies x −152…152, z −205…66; every district is outside that box.

### The first ring

| District | Id | Bounds (x0, x1, z0, z1) | What is there |
| --- | --- | --- | --- |
| Museum Grounds | `plaza` | −200, 200, 66, 300 | Forecourt, two reflecting pools, a fountain, statues, kiosk, flags, the south gate |
| The School District | `school` | −680, −260, 100, 560 | Three-storey school, clock tower, covered walkway, lockers, yard, track, court, bleachers, notice board |
| The Neighbourhood | `residential` | 260, 680, 100, 560 | Seven houses, porches, driveways, cars, community garden, playground, street |
| The City | `city` | −300, 300, 540, 980 | Boulevard, two shop blocks, bakery, books, café, flowers, cinema, hotel, fountain, tram rails, bus stop, neon |
| Where It Started | `firstdate` | −1100, −380, 700, 1100 | Restaurant with courtyard tables, string lights, promenade, two benches, a 210-stud pier, the sea |
| The Rainy Park | `rainypark` | 380, 820, 720, 1140 | Wet street, bus shelter, puddles, pond with footbridge, gazebo, playground, picnic tables, willows |
| The Long Archive | `archive` | −380, −220, −640, −280 | A colonnade of eight year-bays, dust in the light, lanterns, benches |
| The Other World | `fantasy` | −300, 300, −920, −580 | Crystal grove, raised terrace and stairs, hedge maze, wishing well, floating lights |
| The Final Garden | `garden` | −460, 460, −1400, −1000 | Terraces, radial paths, reflecting pool, lectern and letter, twenty-eight lanterns, blossom trees |

### The second ring

| District | Id | Bounds (x0, x1, z0, z1) | What is there |
| --- | --- | --- | --- |
| The Beginning of Us | `beginning` | −1060, −750, 380, 660 | Two chairs in a shelter, a wall of nine blank message cells, twelve date steles, a quiet bench |
| The Conversations | `conversations` | −1450, −1120, 100, 420 | A reading hall with twelve terminals, six shelves, twelve blank highlight plates |
| The Animation Atelier | `atelier` | −1450, −1000, −450, −100 | A rig on a turntable with visible joints, a keyframe timeline, four easing ramps, a lit stage |
| The Sound Garden | `sound` | −1000, −600, −750, −350 | An acoustic shell, eight music boxes, a sound fountain with rings, ten chimes, six listening benches |
| The Monthsary Boulevard | `monthsary` | −300, 300, 1200, 1520 | An arch, twelve pavilions with brass month plates, a fountain, four flower beds, two statues |
| The Memory Theater | `theater` | −800, −380, 1200, 1540 | A screen, eight rows, a private room upstairs, a lobby of blank posters, a marquee |
| The Festival of Memories | `festival` | 380, 980, 1180, 1620 | A twelve-gondola wheel, a carousel, six stalls, a stage, a wishing fountain, a photo booth, fireflies |
| The Distance Between Us | `distance` | 820, 1400, 60, 460 | Two platforms, four rails, a three-car train, a waiting lounge, a footbridge, a lit skyline |
| The City of Lights | `citylights` | 900, 1500, 560, 1020 | Six towers with neon names, a rooftop café, cars, ad boards, crossings |
| The Valley of Seasons | `seasons` | 950, 1550, −520, −60 | Four quadrants: blossom and beds, a lake with a jetty, an autumn trail, snow and a cabin with a fire |
| The Observatory | `observatory` | 1600, 2100, 620, 1100 | A tower and dome, a planetarium of forty stars, three constellations, four telescopes, star maps |
| The Infinite Archive | `infinite` | 600, 1150, −880, −520 | Three floors of shelves, two stairs, reading desks, a colonnade, the room marked NOT YET |

Between them: one country ground (no voids), a river at z ≈ −960 with a single
stone bridge, roadside lamps the whole way, and a horizon of hills so the map does
not end in a straight edge. Every district has an arch at the point where its road
crosses its boundary.

## 2. How the map is held together

Every connective piece is declared once, in `tools/world.py`:

```python
CONNECTORS = [
    {"id": "plaza_city", "kind": "road", "a": (0, 300), "b": (0, 540),
     "width": 24, "links": ("plaza", "city")},
    {"id": "west_north", "kind": "trail", "a": (-190, 66), "b": (-190, -270), ...},
    {"id": "garden_bridge", "kind": "bridge", "a": (0, -905), "b": (0, -1015), ...},
]
```

| From | To | How |
| --- | --- | --- |
| plaza | school | Road at z = 230, west gate sign |
| plaza | residential | Road at z = 230, east gate sign |
| plaza | city | The boulevard, 24 studs wide, lamps every 54 |
| plaza | archive | West trail past the museum's west wall, then the archive gate |
| plaza | fantasy | East trail past the museum's east wall, then the north gate |
| archive | fantasy | North trail joining the east trail at (0, −560) |
| city | firstdate | Road at z = 820, west |
| city | rainypark | Road at z = 748, east |
| fantasy | garden | The only bridge over the river, then the garden gate |
| school | beginning | Road west at z = 470, into the meadow |
| beginning | firstdate | Trail south at x = −900 |
| school | conversations | Road west at z = 250, along the museum's back |
| conversations | atelier | Trail north at x = −1250 |
| sound | archive | Trail east at z = −470, joining the archive walk |
| residential | distance | Road east at z = 260 into the station forecourt |
| distance | seasons | Road north at x = 1150 |
| seasons | infinite | Trail north at x = 1050 |
| rainypark | citylights | Road east at z = 820 |
| distance | citylights | Road north at x = 1150 |
| citylights | observatory | Road east at z = 800 |
| city | monthsary | The boulevard continues south at x = 0 |
| monthsary | theater | Road west at z = 1320 |
| monthsary | festival | Road east at z = 1300 |

The verifier walks this as a graph and fails the build if any district becomes
unreachable, if a connector has no trigger zone, or if `World.lua`'s bounds drift
away from `assets/world_map.json`.

## 3. Design rules the world keeps

1. **No invented history.** Every sign says what a place *is* — BAKERY, SCHOOL,
   BUS  ·  CITY LINE, NOTICE BOARD. Nothing says who you are or what happened
   there. The personal text is in `World.lua`, one slot per object, and each slot
   carries a `needs` field saying what should replace it.
2. **Nothing is a set dressing that lies.** A plaque with no words is a blank
   brass plate, not a fake inscription. A photograph slot with no photograph says
   `AWAITING PHOTOGRAPH` on the object.
3. **Landmarks, then edges.** Each district has one thing you can see from the
   road, and its edges are dressed with trees, lamps and benches so no area is
   bare grass. The middle is left open on purpose: empty ground between landmarks
   is how a place breathes.
4. **Every road leads to a memory.** All 72 discoverable objects sit on or beside a
   route, not in a corner you would never walk past — with the exception of the
   twelve hidden places, which are exactly the corners you would never walk past.
5. **Interiors exist where buildings exist.** Every second-ring building has a
   room you can walk into: eleven parts for a door, four walls, a floor and a
   ceiling. A door you cannot open would be a lie.

## 4. Adding a district

1. Add a row to `DISTRICTS` in `tools/districts.py` (id, label, bounds, colour).
2. Write `build_<id>(df, root)` and register it in `BUILDERS`.
3. Add its memory keys to `MEMORY_KEYS` and its media slots to `Media.World`.
4. Add the district to `World.Districts` in `src/.../World.lua` with the *same*
   bounds — the verifier compares the two.
5. Add two camera shots to `CAMERAS` in `tools/world.py` and a film entry in
   `World.Cinematics`.
6. Connect it: at least one `CONNECTORS` row whose `links` names it.
7. Rebuild and run the four tools; a missing gate, memory or camera marker is a
   hard failure, not a warning.
