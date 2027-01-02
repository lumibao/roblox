> **Current deliverable:** *THE MUSEUM OF US* lives in
> [`museum_of_us/`](museum_of_us/README.md) — open
> [`museum_of_us/MuseumOfUs.rbxlx`](museum_of_us/MuseumOfUs.rbxlx) in Roblox Studio.
> It is now an open world: nine connected districts around the museum, 35 memory
> objects, eleven people, six hidden places and a night garden at the far end.
> Map and rules in [`museum_of_us/docs/WORLD.md`](museum_of_us/docs/WORLD.md).
> Everything below this note documents the earlier ASTERIA prototype, kept for reference.

# ASTERIA: The World I Built for You

A Roblox Studio anime-fantasy adventure project with an anniversary story, built from the source in this repository. **This is a development build, not a verified complete game.** Roblox Studio is required to test and publish it; the project has not been playtested in Studio in this environment.

## Deliverables

- [`Asteria_Final.rbxlx`](Asteria_Final.rbxlx) — generated editable Roblox Studio XML place.
- [`Asteria_Source_Package.zip`](Asteria_Source_Package.zip) — source, build tools, documentation and assets.
- [`assets/ASSET_MANIFEST.json`](assets/ASSET_MANIFEST.json) — generated asset inventory.
- [`docs/PROJECT_CONTENT_REPORT.md`](docs/PROJECT_CONTENT_REPORT.md) — actual contents, verification and limitations.
- [`docs/DEBUG_AND_TEST_REPORT.md`](docs/DEBUG_AND_TEST_REPORT.md) — repairs, executed tests and remaining risks.
- [`docs/SOURCE_METRICS.md`](docs/SOURCE_METRICS.md) and [`docs/PROJECT_HIERARCHY.md`](docs/PROJECT_HIERARCHY.md) — reproducible source counts and hierarchy.

A binary `.rbxl` is not supplied. Open the XML place in Roblox Studio and use **File → Save to File** if you need a binary copy.

## Opening and rebuilding

1. Open `Asteria_Final.rbxlx` in Roblox Studio and run a local playtest. Test progression, UI, animations and persistence before sharing it.
2. The anniversary letter is editable at `ReplicatedStorage/Config/AnniversaryLetterContent` in Studio or `src/ReplicatedStorage/Config/AnniversaryLetterContent.lua` in source.
3. To rebuild from source, run `python3 tools/build_asteria_rbxlx.py`, then `python3 tools/verify_deliverables.py`, `python3 tools/verify_project_contracts.py`, `python3 tools/verify_expeditions.py`, and `python3 tools/verify_enhancement_contracts.py`, and `python3 tools/test_expansion.py` and `python3 tools/test_polish.py`. Run `python3 tools/source_metrics.py --write-report` for source counts; optional pure Luau logic checks require Node and `luau-web` (`node tools/test_expedition_logic.mjs`, `node tools/test_fishing_session.mjs` and `node tools/test_animation_sampling.mjs`, `node tools/test_activity_polish.mjs`); `python3 tools/test_animation_assets.py` checks gait exports. Paths are relative to the repository, not a specific machine.
4. To test durable saves, publish a private experience and enable Studio API access. Without access, the project uses session-only storage; **session data is not durable**. Never test on valuable production saves without a backup.
5. Custom audio and animation assets require upload and permissions under the experience owner. Voice IDs in `AudioRegistry` are intentionally blank until uploaded; proposal subtitles remain available without narration.

## Source hierarchy

`src/ReplicatedStorage/Shared` holds content and configuration. `src/ServerScriptService/Services` contains progression, data, interaction, companion and activity services. `src/StarterPlayer/StarterPlayerScripts` contains client controllers and UI. `tools/` generates the world and asset manifest; `assets/` contains animation, audio, texture and model sources. Eight newly authored discovery sites are defined in `tools/regional_discoveries.json` and built into the place, with their saved journal entries generated from the same data.

The project includes a substantial generated world and many authored systems, but the degree of playability, navigation, mobile layout, persistence and multiplayer behavior is **not established** by XML and syntax checks. Shared companion and home objects are not isolated per player. See the report for specific outstanding work.
