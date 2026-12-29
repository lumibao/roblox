# THE WORLD

Nine districts, one continuous map, no loading screens and no chapter select. The
museum is the centre of it, not the whole of it: you can walk out of the front
doors and keep going for a very long time.

![The world from above](world_map.png)

*Squares are district gates, gold dots are the thirty-five discoverable memory
objects, and the pale rectangle in the middle is the museum itself.*

---

## 1. The map

Coordinates are studs: **x** east, **z** south, ground at y = 0. The museum
occupies x −152…152, z −205…66; every district is outside that box.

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

Between them: one country ground (no voids), a river at z ≈ −960 with a single
stone bridge, roadside lamps the whole way, and a horizon of hills and pines so
the map does not end in a straight edge.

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
4. **Every road leads to a memory.** 35 of the 35 discoverable objects sit on or
   beside a route, not in a corner you would never walk past — with the exception
   of the six hidden places, which are exactly the corners you would never walk
   past.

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
