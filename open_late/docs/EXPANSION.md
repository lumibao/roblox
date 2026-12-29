# Expansion and roadmap

The eight stages of the brief, honestly scored:

| stage | state |
| --- | --- |
| 1. Environment and map | built from source: 13 areas, lighting, 15 stations, waypoints, NPC template. Not seen in Studio. |
| 2. Customers and jobs | ten kinds, four-state machine, queue ownership, job selection, difficulty scaling. Tested headlessly, not playtested. |
| 3. Animation, sound, events | events real; object animations real (doors, fridge, tills, clock, cameras, lights); character animations configured with placeholder ids and procedural stand-ins; sounds silent until ids are pasted in. |
| 4. Economy and saving | stations, rewards, upgrades, XP/levels, reputation, DataStore + autosave + BindToClose. Tested. |
| 5. Admin and staff | full dispatch table, four roles, audit log, Control Center with nine modules. Heavily tested server-side. |
| 6. Game Passes | server-verified ownership, live prices, zero-id safety. Tested with a mock MarketplaceService. |
| 7. Storyline | five story items with text, a journal (`N`) that shows what you have found, mysterious customers, the phone, the secret room, events. |
| 8. Testing and publishing | `./tools/check.sh` + `docs/TESTING.md` + `docs/PUBLISHING.md`. Studio playtest still outstanding. |

## Next, in order

1. **Studio playtest + device matrix** (`docs/TESTING.md`,
   `docs/CROSS_PLATFORM.md`) and fix what it finds. This is the only item that
   matters until it is done.
2. **The secret room as a real door.** Today the panel is static. Add a
   `ProximityPrompt` action that pivots the panel and sets `MoSecretOpen`, and
   gate the fifth story item on the first four being found.
3. **CCTV as a screen.** The CCTV room has a monitor wall; wire a `SurfaceGui`
   on the centre monitor to a camera feed (`ViewportFrame` + a `Camera` looking
   at the aisles) so checking the cameras is a real act rather than a button.
4. **Uniforms.** Use `HumanoidDescription`/classic clothing with owner-uploaded
   asset ids to make the pass uniforms visible on the character.
5. **Animated NPCs.** The brief's animation list (idle, walk, run, scan, bag,
   stock, clean, cook, carry, CCTV, doors, scared, celebrate) needs uploaded
   animations; the state machine already emits the states, so the hook is
   `MoState` on the model.
6. **Deeper progression.** Daily/weekly missions, titles, badges, collectibles
   beyond the five story items. `profile.missions` already exists and persists.
7. **Difficulty options and solo tuning.** The scaling table is in place; a
   lobby toggle per server would let a solo player pick a calmer night.
8. **More shifts as content**: a second store layout, a delivery shift, an
   inventory audit night — the shift service is stage-driven and would take a new
   stage table cleanly.

## Deliberately not done

* No second place, no loading screens: the brief asks for one seamless world and
  the store fits in 0.35 MB.
* No paid gameplay advantage.
* No chat commands, no group ranks, no hidden accounts.
* No invented ids: passes, sounds, animations and art are placeholders with
  written instructions.
