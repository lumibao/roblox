# PROJECT AUDIT

An inspection of the project as it actually is, done before adding anything, and
updated after the second-ring build. Everything below is measured from the files
in this repository — no claim here is an estimate of how it *feels* in Studio,
because there is no Studio in this environment.

---

## 0. Which project was inspected

The message that commissioned this work referred to **`MuseumOfUs (2).rbxlx`**.
That file is not in this workspace. What is here is:

| File | What it is |
| --- | --- |
| `MuseumOfUs.rbxlx` | the project: a generated XML place with the museum, the open world and all 39 scripts embedded |
| `src/` | the authoritative Luau source that gets embedded into that place |
| `tools/` | the generator: 7,300 lines of Python that build the place and check it |

So the "existing project" audited here is the museum + nine-district world built
in the previous two passes (PR #6, PR #7), and this pass extends it rather than
starting again. If you have a locally edited `MuseumOfUs (2).rbxlx` with changes
that are not in git, upload it — nothing in this audit covers those.

## 1. What the project contains now

| Measure | Value |
| --- | --- |
| Instances in the place | 15,596 (15,511 parts, 39 scripts) |
| Place size | 12.06 MB of XML |
| Districts | 21 |
| Connectors (roads, trails, one bridge) | 27 |
| Discoverable memory objects | 72 |
| Museum exhibits | 28 (+3 deliberately empty frames) |
| People (NPCs) | 23 |
| Hidden places | 12 |
| Quests | 5 |
| Photograph slots | 100 (28 museum + 72 world) |
| Photographs supplied | **0** |
| Audio cues | 45 |
| Audio ids supplied | **0** |
| Cameras / film markers | 42 museum + 21 district films (2 shots each) |
| Luau source | 8,214 lines across 39 files |
| Generator + tooling | 7,335 lines across 14 Python files |
| Static checks that pass | 2,881 Lua-level assertions, plus the verifier's structural pass |

Parts per district, from the place itself (largest first):

| District | Parts | District | Parts |
| --- | --- | --- | --- |
| citylights | 1,916 | plaza | 396 |
| city | 1,148 | conversations | 373 |
| residential | 611 | sound | 362 |
| monthsary | 577 | festival | 353 |
| seasons | 469 | beginning | 241 |
| infinite | 461 | garden | 240 |
| school | 454 | distance | 228 |
| rainypark | 454 | fantasy | 225 |
| firstdate | 409 | observatory | 185 |
| theater | 171 | archive | 160 |
| atelier | 155 | | |

`citylights` is the outlier because six towers each need storeys, windows, neon and
street furniture. It is the only district above 1,200 parts and the first place to
look if the client struggles.

## 2. Systems that work (structurally proven)

"Works" here means: the data exists, the geometry exists, the two agree, and the
scripts parse and resolve. It does not mean "observed running".

| System | Evidence |
| --- | --- |
| Museum interior, 28 exhibits, reader, catalogue, guestbook, stars, finale | 2,881 assertions + verifier part checks |
| Nine-district world | verifier connectivity graph + bounds parity |
| Second-ring twelve districts | same checks, plus a per-district content test |
| Memory discovery (client card, server record) | Net channels + WorldService profile |
| Day/night and six weathers | 24 hours × 6 presets asserted finite |
| Street lighting at dusk | **new in this pass**: SkyController nearest-72 lamp management |
| District arrival films | 21 films × 2 shots, markers verified in the place |
| Companion (procedural, client-only) | 6 Motor6Ds, pose table, no replication |
| Garden lanterns tied to exhibits | 28 lanterns numbered, reader hook |
| Save profiles | two DataStores, separately pcall-wrapped |

## 3. Systems that were incomplete, and what happened to them

| Finding | Severity | Resolution |
| --- | --- | --- |
| `MoNightLight` was written on 500+ parts but **nothing read it** — the world had no night lighting at all | high | implemented `collectNightLights` / `refreshNightLights` in `SkyController.lua`, capped at the 72 nearest lamps inside 260 studs, re-evaluated every 1.5 s |
| District connectivity was a hardcoded edge set in the verifier, so a new district could never fail the check | medium | the graph is now derived from the builder's connector table; adding a district without a road fails the build |
| Gates existed for 5 districts; the other 16 had no doorway part | low | one arch per district, and the verifier now requires `Gate_<id>_Lintel`, `_Zone` and `_Sign` for every district |
| `school`/`residential` overlapped `city` at a corner; `archive` overlapped `fantasy` | low | city moved to z ≥ 562, fantasy trimmed to x ≥ −212; the test suite now asserts no two districts overlap |
| Three plinths and lantern posts carried no plaque at all — bare props | low | acceptable: an unlabelled bench is honest; only signs claim things |
| Quest `the_hidden` needed a progress kind the service did not have | low | `secrets` kind added to `WorldService.progressOf` |

## 4. Empty ids, by category

Everything in this table is empty **on purpose**, and every one of them says so in
the world rather than showing invented content.

| Kind | Count | Where the slot lives |
| --- | --- | --- |
| Museum photographs | 28 | `Media.lua` `Media.Slots` |
| World photographs / videos / voice notes | 72 | `Media.lua` `Media.World` |
| Ambient, music and effect cues | 45 | `Audio.lua` `Audio.Cues` |
| Intentionally empty museum frames | 3 | `Story.lua` `EmptyFrames` |
| Month pavilion plates | 12 | brass plates reading `MONTH 01…12`, no dates |
| Message-wall cells | 9 | blank brass cells in the beginning district |
| Conversation highlights | 12 | blank plates above the terminals |
| Animation asset ids | **all of them** | there are none; animation is procedural |

## 5. Duplicated names, and why they are not duplicated geometry

411 names appear more than once inside the place. They are child names that repeat
by design:

| Name | Count | Why |
| --- | --- | --- |
| `LampLight` | 242 | every street lamp has a light named the same, under its own lamp |
| `Prompt` | 142 | every interactable has one `ProximityPrompt` child |
| `LanternLight` | 79 | same pattern for lanterns |
| `MemoryGlow` | 72 | one per memory object |

No two parts have the same *path*, and no geometry is duplicated: every part in the
file is emitted once by a generator function. The verifier would fail if a memory
object were built twice, because it keys objects by `MoKey`.

## 6. Missing references — the honest list

These are the parts of the brief that **cannot** be done without material only you
have. Each one has a place in the world waiting for it, and none of them has been
faked:

| Requested | State | What is needed |
| --- | --- | --- |
| Recreate the National Museum first date, accurately | **not attempted as a recreation.** `firstdate` is the promenade/restaurant/pier district from the previous pass; it is a symbolic place, not the museum | photographs or video of the visit, including the entrance, the galleries you walked, and the building name — the brief explicitly says not to guess which museum |
| Recreate the November 2023 costume parade and dance | **not attempted.** The school district has an auditorium, a stage and a covered court, no parade | the date, the costumes, photographs, and where in the school it happened |
| "The Beginning of Us" conversation timeline | framework only: 12 blank steles and 9 blank message cells | the actual messages, in order, with dates |
| Monthsary boulevard milestones | 12 pavilions, all reading `MONTH 01…12` | which months you count, and one photograph + one line each |
| Conversations archive | 12 terminals with blank screens | screenshots; exact wording is preserved only when you supply it |
| Voice recordings | 3 voice slots in the world, 45 cues | your recordings, uploaded as Roblox audio |
| Ending montage | theatre screen with an empty slot | approved video clips |
| Hand-keyframed animation | procedural rig only | animation clips animated and uploaded under your account |
| 1 GB asset library | **not achievable honestly.** The whole project is 12.4 MB of place plus 0.6 MB of source | real photographs, video masters, audio masters, 3D source files |

## 7. Known risks

1. **Nothing has been rendered.** Streaming, prompt reach, road widths, the night
   lighting budget and the theatre's interior lighting are all reasoned, not seen.
2. **514 point lights exist.** Only the 72 nearest are ever switched on by the
   client, but the *interior* lights (brightness > 0.05 at build time) stay on
   permanently, and Roblox has a per-frame light limit. If interiors look wrong,
   `SkyController.collectNightLights` is where the rule lives.
3. **Two DataStores, no migration.** The world profile and the museum profile are
   separate; a wipe of one leaves the other.
4. **The companion is client-only.** Another player would not see her. That is a
   deliberate single-player decision, documented in `ANIMATION.md`.
5. **Mobile has no companion controls** (H/G/Y/K are keyboard keys).
