# OPTIMIZATION

The world is 8,100 instances and 6.2 MB of `.rbxlx`, which is small for an open
world and large for a museum. This file is the accounting: what was done, what it
costs, and what has not been measured because there is no Studio to measure it in.

---

## 1. Instance streaming

`Workspace.StreamingEnabled = true`, `StreamingMinRadius = 512`,
`StreamingTargetRadius = 1024`.

The city is 560 × 440 studs; the whole map is about 2,300 × 2,700. Without
streaming the client would receive all 8,100 instances at join. With it, the part
of the map you can see is roughly the part that exists.

**The museum is exempt.** Its root is a `Model` with
`ModelStreamingMode = Persistent`, because a building that pops in around you
breaks the only illusion this place cannot afford. The verifier fails the build if
either setting disappears.

Costs of streaming, paid deliberately:

- client scripts must tolerate a part being absent. Every controller in the world
  folder checks `FindFirstChild` and returns instead of erroring, and prompts are
  bound through `DescendantAdded` so they arrive with their geometry.
- the garden lantern list is collected with a retry, because the garden may not
  have streamed in the first time the player reads the museum.

## 2. What runs on the client, and why

| System | Where | Replication cost |
| --- | --- | --- |
| rain, clouds, wind sway | client | none — cosmetic only |
| night lights | client | none — the parts replicate, the brightness does not |
| companion | client | none — she is not a server model |
| garden lanterns | client | none — brightness is derived from state |
| wildlife (fireflies, motes) | server-side `ParticleEmitter`s on static parts | tiny, they replicate once |

Nothing cosmetic is replicated per frame. The server replicates two numbers
(hour, weather) and a small profile.

## 3. Per-frame budgets

These are the only loops that run every frame, and each is capped:

| Loop | Cap |
| --- | --- |
| `SkyController` wind sway | 90 parts per frame, only within 140 studs, list rebuilt every 6 s |
| `SkyController` clouds | 12 cloud models, wrapped relative to the player |
| `PoseController` | one rig, 10 joints, one `Transform` write each |
| `CompanionController` | one model, 6 joints, one `PivotTo` |
| `DiscoveryController` / UI | event driven, nothing per frame |
| `ZoneController` | one rectangle test, four times a second |
| `GardenController` | 28 parts, twice a second while in the garden |

## 4. Geometry policy

- **Decoration does not collide.** Foliage, trim, signs, benches' backs, lamps,
  railings, hedges, props: `CanCollide = false`. Only ground, walls, roads,
  bridges, plinths, stanchions and buildings collide.
- **Decoration does not cast shadows** unless it is large (buildings, trees,
  arches). A 6-stud hedge casting a shadow costs more than it looks.
- **Cylinders are `Part` cylinders, not meshes.** A vertical cylinder is a part
  rolled 90°; a tree is three or four spheres. There is exactly one mesh type in
  the whole file: none.
- **No duplicated geometry.** Everything is generated from a generator function
  with parameters; there is no copy-pasted 300-part building anywhere. If a
  district has 1,144 parts, that is 1,144 generated parts.
- **Tiling adapts.** `plaza_tile` scales its tile size to the area with a 260-part
  budget, which is why the city is not 5,000 paving stones.

## 5. Server / client split

| Server | Client |
| --- | --- |
| progress, saves, quests | every visual system |
| clock + weather authority | rain, clouds, wind, lights |
| prompts are **not** handled | prompts read by the player who triggered them |
| two DataStores, separately wrapped | no DataStore access at all |

`WorldService` is started in its own `pcall` in `Main.server.lua`: if the world's
save layer dies, the museum still opens its doors. That is also why the world has
a second DataStore (`MuseumOfUs_v1_World_v1`) instead of extending the museum's
profile.

## 6. Mobile

Nothing in the world requires a keyboard:

- prompts are `ProximityPrompt`s, which Roblox renders as a touch button;
- the journal is a scrolling frame with no hover-only affordances;
- the cinematic skip accepts a tap;
- the companion controls are the problem — H/G/Y/K are keyboard keys. On touch the
  companion is unavailable, which is documented rather than half-implemented.

`StarterPlayer.CameraMaxZoomDistance = 26` keeps the third-person camera close
enough that the map still reads on a phone.

## 7. What has not been measured

Stated plainly, because the rest of these docs are careful about this:

- **no Studio run**, so no microprofiler capture, no memory graph, no real frame
  time on any device;
- **no mobile test**, so thumb reach, prompt size and the journal layout are
  unverified;
- **streaming behaviour is theoretically right, not observed** — the museum's
  persistence is a model property, not something anyone has watched work;
- the 8,100 figure is instance count from the XML, not a memory number.

If the first Studio run shows a problem, the order to try fixes in is: turn off
tree sway first (it is the biggest per-frame cost), then reduce the horizon
treeline, then raise `StreamingTargetRadius` down to 768.
