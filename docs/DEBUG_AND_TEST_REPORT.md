# Expansion, debugging and test report

## Latest update: research-informed activity reliability

Roblox's [client-server boundary guidance](https://create.roblox.com/docs/scripting/security/client-server-boundary) recommends server-side type, value, context, proximity and rate-limit validation; ProximityPrompt settings alone are not authorization. Applied this to garden/cooking: explicit finite integer plot checks and bounded strings; server checks living characters, unlocked region and proximity to anchored garden beds or cooking stations. Existing rate limits are retained. This is a narrow improvement, not an anti-cheat guarantee; client-influenced character positions and other endpoints still need review.

Fixed a separate consumable issue: speed/stamina character attributes now recalculate on expiry and respawn, including overlapping blessings, rather than remaining boosted indefinitely. `node tools/test_activity_polish.mjs` executes the helper functions in a mocked Luau fixture covering distance, locks, life, anchored parts and overlapping expiry. This is not Roblox networking, real timer scheduling or playtesting. Garden access within the configured 36-stud radius and the three hearth placements must be evaluated in Studio.

## Interaction and camera polish

- Photo mode now takes temporary ownership of camera zoom, preserves the prior field of view, releases it on close or character removal, and avoids opening during scriptable scenes. The control bar scales to fit smaller screens. Capture requests are single-flight, snapshot their metadata and report network errors.
- Dialogue choice replies remain visible instead of being overwritten by the original dialogue line. The title menu stays open if the start request fails, and suppresses duplicate starts. Sprint is cleared when controls are disabled or input is cancelled. Window resize connections are disconnected on destruction.
- `python3 tools/test_polish.py` runs four static regression checks on these integration paths. These checks are not a device, networking, gameplay or camera test. Mobile scaling, overlapping camera controllers, dialogue layout, capture and start failure behavior still require Roblox Studio/device playtesting.

## Animation studies

- Replaced the player and Hatsuki walk/run cycles with four nine-keyframe, multi-joint R15 studies, including knees, ankles, torso and arm counter-swing. These are procedural/stylized authored poses, not motion capture; realistic appearance, foot contact and suitability require Studio review.
- Fixed legacy knee pose names so jump and flower-pick knee motions are exported, ended previous locomotion tracks on state changes across animation priorities, restored idle after a one-shot look-around, cached sampled pose timelines and used authored keyframe durations. The cache fixture checks interpolation and reuse without the Roblox engine.
- `python3 tools/test_animation_assets.py` runs five offline gait/export/contract checks. `node tools/test_animation_sampling.mjs` exercises cached sampling with mock poses. These do not test actual R15 playback or visual realism.
- The existing controller can attempt both native Animator playback and procedural transforms; conflicts, crossfades, performance, multiplayer replication and camera/cinematic alignment still require Studio testing. Published animation IDs remain blank until uploaded; no IDs were invented.
- The request for 100,000 additional lines is not reached; no filler was generated. See `SOURCE_METRICS.md` for the reproducible actual count.

## Fishing and regional atlas

- Fishing now uses server-created, one-use cast sessions. The server checks a living player, unlocked region and distance to the named fishing spot both when casting and reeling; it determines timing from the server clock instead of accepting a client-supplied precision score. Sessions expire, can be cancelled and are cleared when the player leaves. The UI draws the same timing curve using Roblox's synchronized server time. Network latency can affect perceived timing and needs real-device tuning; predictable timing does not prevent automated play or make the whole game exploit-proof.
- The Promise Garden now has a shore fishing prompt, connecting its previously unreachable fish pool. Seven fishing regions have saved catch counts in the collection journal, a six-region side quest and a seven-region achievement. Existing catches cannot be attributed retrospectively, so regional counts start when this update is used.
- `node tools/test_fishing_session.mjs` executes the actual session service against a small mocked Luau environment: ownership, one-use reels, proximity, cancellation, expiry, death and region locks. This is not an engine, networking or physics test.

## Earlier additions

- **Stargazing and Star Atlas:** eight authored observation stations, one per main region, with distinct clues, three choices and short fictional lore entries. At night the server validates the character's location, region unlock, answer and one-time reward; discoveries are persisted and feed a side quest, an achievement and the Star Atlas tab. Definitions are in `tools/stargazing_sites.json`; the place and shared registry are generated from it. Answer data is visible to clients, so this is a casual clue activity, not a cheat-resistant secret puzzle.
- **Initial spellbook:** Celestial Shield creates a temporary Roblox ForceField; Moonlight Dash applies a short forward velocity with a raycast obstacle check. Chapter gates, server-clock cooldowns and request limits are checked on the server; transient effects use Debris cleanup. The spellbook is available from the HUD. The shield only protects damage covered by Roblox ForceField semantics; it is not a universal combat system. Cooldowns are session-local, reset on rejoin, and have not been balanced. The other six requested spells, spell-specific custom animations and custom published sounds are not implemented. A generic UI chime provides feedback.
- **Meteor cache correction:** the existing shared cache now spawns only on MeteorShower rotation when someone has endless mode, is cleaned up after 100 seconds, and requires the claimant's unlocked region, endless mode and proximity. It is a shared first-claim event, not a full suite of private dynamic world events.

## Repairs in this batch

- Fountain wishes now require location and region unlock and award only once per profile.
- Region and landmark progress reports are checked against server-observed player position and unlocks. NPC talk checks distance to the named server-side rig. The finale choice is restricted to the appropriate chapter and location. Puzzle interactions for the seven physical mechanisms validate the actual nearby prompt and unlocked region.
- The cinematic-completion event can no longer grant arbitrary cinematic unlocks; server progression remains the authority.
- Hatsuki's WaitHere no longer immediately falls back to following the first player. This does **not** add pathfinding, private companions or solve obstacle avoidance.
- The New Story button now asks for a second tap before replacing an existing journey. This reduces accidental resets; it is not a backup or a replacement for cross-server session locking.
- Composition region and field of view are checked server-side; the 25-Stardust photo discovery bonus is limited to once per region. Shared photo walls no longer display unfiltered player-supplied text, and wall lookup is cached after its first scan. The owner's album still stores composition metadata and captions, not image files. Photo subjects, framing and Hatsuki presence are still client-described and should not be trusted for sensitive rewards.
- Per-player temporary puzzle state is removed on departure; an empty world descendant listener was removed.

## Tests actually run

- `python3 tools/test_expansion.py`: 13 offline Python test cases (metrics lexer, metrics accounting, catalogue, generated registry, model names in XML, remote bindings, static guard presence, companion wait guard, photo guard, UI/spellbook guard, embedded-source parity).
- `node tools/test_expedition_logic.mjs`: 5 pure Luau logic suites covering expedition order, journal views, spell unlock/cooldown eligibility, stargazing decision boundaries and fishing timing; also syntax-compiles all source Luau files. Install `luau-web` separately to run this optional test.
- `python3 tools/verify_deliverables.py`, `tools/verify_project_contracts.py`, `tools/verify_enhancement_contracts.py`, and `tools/verify_expeditions.py`: four static verification programs passed. The XML verifier checks referents, links and animation assets; other checks inspect selected contracts.
- `tools/test_expansion.py` compares every source script body byte-for-byte (after XML decoding) with the embedded scripts in the generated place. This checks source/place parity, not Studio import or runtime behavior.
- `python3 tools/source_metrics.py --write-report`: regenerates the source metrics; `tools/generate_hierarchy.py` regenerates the place/source inventory. The ZIP is checked with `unzip -tq` after packaging.

These checks were executed in a sandbox without Roblox Studio. There was **no Studio import, Output-window inspection, gameplay, multiplayer, animation, DataStore, mobile emulator, device performance or rejoin test**. A successful XML parse does not prove Studio can open or run the place. A binary `.rbxl` was not produced.

## Remaining risks and requested work

- This update does not satisfy the full massive-expansion directive. There are no newly built caves, temples, villages or region-wide terrain overhaul, and no complete eight-ability, housing, animation, photo-frame, activity or world-event suite. Existing environment/quest/UI functionality is partially implemented and needs repair and playtesting.
- The companion is one shared server model. Follow movement uses pivots and terrain raycasts, not obstacle-aware pathfinding; multiple players can still contend for control. Companion behavior, animation, proposal blocking and respawns require Studio testing.
- User-facing layouts use some fixed offsets, scaling and custom touch changes. Small-screen readability, portrait, safe areas and control overlap are not verified. Quality settings principally control local weather particle density, not comprehensive graphics presets.
- Lore book, photo and other action flows still need further proximity and argument audits; fishing session checks do not prevent automated play. Do not consider the game exploit-secure. DataStore has failed-load write protection and local save serialization, but lacks cross-server session locking and conflict recovery. Test with backups in a private published experience.
- Weather event placement is not terrain/navigation tested; it is shared and can spawn in an inaccessible spot. 88,433 instances, including 54,041 Parts and 26,546 SpecialMeshes, may perform poorly. Static counts are not a profiler; geometry reduction and mobile profiling remain priorities.
- Custom animation and audio sources exist, but published IDs/ownership, upload permissions, visual quality and synchronized playback are not established. No new asset IDs were invented. The proposal remains an initial cinematic rather than a verified complete requested sequence.
- All eight new stargazing station coordinates, prompt access, gameplay and reward behavior require end-to-end Studio validation. The two spell effects need real physics, combat, touch and animation testing. The existing saving, dialogue, quests, inventories, world puzzles, photography, proposals and economy still need the same treatment.
