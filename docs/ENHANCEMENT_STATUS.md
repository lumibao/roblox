> The current, authoritative project status is [PROJECT_CONTENT_REPORT.md](PROJECT_CONTENT_REPORT.md). This older snapshot has been superseded.

# Promise Beyond the Stars — work in progress

The enhancement is not release-ready. The place has not been run in Roblox Studio; structural and Luau syntax checks do not prove gameplay works.

Implemented so far: an initial walkable Promise Garden, five-page letter transition, proposal UI with timed subtitles and two choices, server-side completion/replay persistence, a voice volume group, four proposal keyframe assets, client-only memory echo markers, a per-player ring visibility check, short landmark particle reactions, a weather-effects quality selector, and an interruptible proposal flow. Six generated voice recordings are in `assets/audio/voice/`. They are not uploaded to Roblox; captions work without them. Upload the recordings and set their `PublishedAssetId` fields in `AudioRegistry` to enable speech.

Known outstanding work:
- The complete nine-scene presentation, ring close-up, robust interruption/skip behavior and per-player companion isolation are unfinished. The companion remains a shared server-world object; concurrent proposals are serialized, not isolated.
- The animation registry now lists 64 clips with 64 standalone/embedded sequences; the 18 newly authored simplified motions need visual review. The proposal choreography and all fallback animations need in-Studio testing.
- The ring showcase is visual only; living-world VFX, broader graphics-quality profiles, and complete mobile-safe HUD/layouts remain unfinished. Memory echoes, landmark reactions, and the small-touch HUD adjustments need in-Studio testing.
- Verify and repair all story/NPC/item/puzzle paths and save migrations in Studio on desktop and mobile. Place-building and static checks cannot establish this.
- Older documentation and prior release claims have not yet been comprehensively updated for the enhancement.

The generated `.rbxlx` and source archive are development snapshots, not a validated final release.
