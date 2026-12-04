# ASTERIA: THE WORLD I BUILT FOR YOU — Complete Feature & 38-System Reference

Every system listed below is implemented end-to-end in strict modular Luau (`src/`) and embedded directly inside `Asteria_Final.rbxlx`.

---

## 1. Core Architecture & All 38 Implemented Systems

| # | System | Implementation Module(s) | Summary |
| :- | :--- | :--- | :--- |
| 1 | **Custom Loading & Intro Sequence** | `ReplicatedFirst/BootLoader.client.lua` | Calls `RemoveDefaultLoadingScreen()`, displays animated constellation ring & starfield while preloading world geometry. |
| 2 | **Animated 3D Main Menu** | `UI/MasterUIController.lua` | Live `Scriptable` camera orbiting *The Tree of First Meeting* with Continue, New Story, Protagonist Studio, Cinematics, and Settings. |
| 3 | **Protagonist Name & Customization** | `PlayerCharacterService.lua`, `MasterUIController.lua` | Custom protagonist display nameplate, 5 sculpted anime hairstyles, 7 hair colors, 6 outfit/cloak palettes, 6 eye colors, 5 accessories, 6 skin tones. |
| 4 | **Responsive Player Controller** | `PlayerMovementController.lua`, `CharacterRigInit.client.lua` | Stamina-managed sprinting, FOV interpolation, mid-air double-jump, climbing/swimming support, dish buffs, and material-aware footsteps. |
| 5 | **R15 Player Animation System** | `AnimationController.lua`, `AnimationRegistry.lua` | 14 custom player animations (`Idle`, `Walk`, `Run`, `Jump`, `Fall`, `Climb`, `Swim`, `Sit`, `Interact`, `PickFlower`, `FishCast`, `FishReel`, `GardenWater`, `CookStir`). |
| 6 | **Hatsuki Companion AI & Dialogue** | `HatsukiServerService.lua`, `DialogueData.lua` | Articulated 15-part R15 companion with Follow, Wait, Summon-Beside-Me, chapter-reactive dialogue, and sky firework launcher. |
| 7 | **Hatsuki Dedicated Animations** | `AnimationController.lua`, `AnimationRegistry.lua` | 12 expressive companion animations (`Idle`, `Walk`, `Run`, `Wave`, `TalkGesture`, `HappyClap`, `PointHorizon`, `SitRelax`, `LookStars`, `SurpriseHeart`, `LanternHold`, `BowWarmly`). |
| 8 | **Synchronized 2-Character Moments** | `HatsukiServerService.lua`, `AnimationController.lua` | 10 paired interactions (`HoldHands`, `Embrace`, `SitTogether`, `Stargaze`, `GivePurpleTulip`, `WatchFireworks`, `ReadLetterTogether`, etc.) aligning CFrames and playing dual animations. |
| 9 | **NPC Interaction & Town Life** | `DialogueData.lua`, `QuestAndStoryService.lua` | 14 named R15 NPCs across all 8 regions with ambient animations, overhead nameplates, and branching dialogue. |
| 10 | **10-Chapter Main Story Progression** | `StoryData.lua`, `QuestAndStoryService.lua` | Complete server-authoritative progression through Chapters 1–10 (*When the Stars Awaken* → *The World I Built for You*). |
| 11 | **Side, Collectible & Hidden Quests** | `StoryData.lua`, `QuestAndStoryService.lua` | 12 regional side/collectible/hidden quests + 4 repeatable post-game endless horizon quests. |
| 12 | **Cinematic Camera & Timeline Engine**| `CinematicController.lua`, `CinematicData.lua` | Multi-shot cubic-bezier camera paths, letterbox bars, timed subtitles, DepthOfField, Skip button, and Replay gallery. |
| 13 | **Chronicle Quest Journal UI** | `UI/MasterUIController.lua` | Live chapter tracker on HUD + full Quest Journal window with objective counters and one-click Cinematic Replay. |
| 14 | **Starlight Satchel Inventory** | `ItemData.lua`, `ActivityService.lua`, `MasterUIController.lua` | Categorized inventory for Flowers, Seeds, Fish, Ingredients, Dishes (usable for movement/stamina buffs), Relics, and Keepsakes. |
| 15 | **Anti-Duplicate World Collectibles** | `QuestAndStoryService.lua` | 96 placed 3D collectible nodes tracked by unique persistent IDs so nodes cannot be exploited or duplicated. |
| 16 | **28-Milestone Achievement System** | `AchievementData.lua`, `QuestAndStoryService.lua` | Automatic unlock checks awarding Stardust and displaying celebratory HUD toast banners. |
| 17 | **Constellation World Map & Fast Travel**| `WorldData.lua`, `QuestAndStoryService.lua`, `MasterUIController.lua` | Interactive constellation map with server-validated region unlock checks and instant Starlight Cottage return. |
| 18 | **7 Environmental Puzzles** | `QuestAndStoryService.lua` | Ruin Rune Pillars, Lunaria 4-Lantern Sequence, Moonveil Blossom Harmony, Ocean Astrolabe Rings, Tweening Archive Sliding Bookcase + `02252024` Cipher, Lighthouse Prisms, and Highland Ice Braziers. |
| 19 | **Dynamic Weather System** | `WeatherTimeService.lua`, `WeatherVisualController.lua` | 6 rotating weather states (`ClearStarlight`, `SakuraBreeze`, `GentleRain`, `MeteorShower`, `GoldenTwilight`, `AuroraBorealis`) with indoor sanctuary protection. |
| 20 | **Smooth Day / Night Cycle** | `WeatherTimeService.lua`, `WeatherVisualController.lua` | Continuous server-synced `ClockTime` + smooth regional `Lighting`, `Atmosphere`, and `BloomEffect` interpolation. |
| 21 | **3D Flower Gardening System** | `ActivityService.lua`, `ActivityModalsUI.lua` | 8 interactive soil beds at Starlight Cottage supporting planting, watering (2× growth speed), live 3D workspace plant stages, and harvesting. |
| 22 | **Sweet-Spot Fishing Minigame** | `ActivityService.lua`, `ActivityModalsUI.lua` | 6 regional fishing pools with oscillating sweet-spot timing bar, rarity rolls, weight records, and Fish Encyclopedia tracking. |
| 23 | **Artisan Cooking & Buff System** | `CraftingAndActivitiesData.lua`, `ActivityService.lua` | 8 recipes cooked at hearths/ovens producing consumable dishes that grant real walk/sprint speed & stamina buffs. |
| 24 | **Photography Viewfinder Mode** | `PhotographyController.lua`, `ActivityService.lua` | Rule-of-thirds overlay, FOV zoom (`25°–85°`), 4 color-grading filters, landmark & Hatsuki framing detection, custom captions, and live 3D Photo Wall updates. |
| 25 | **Starlight Cottage Customization** | `HomeAndMountService.lua`, `ActivityModalsUI.lua` | 5 interior lighting mood themes and 8 toggleable 3D furniture upgrades persisted in player save data. |
| 26 | **Rideable Astral Lumina Stag Mount** | `HomeAndMountService.lua`, `PlayerMovementController.lua` | Multi-part celestial stag with golden constellation antlers and `VehicleSeat` summoned/dismissed anywhere via `[V]`. |
| 27 | **THE ROOM OF US & Feb 25, 2024 Letter**| `AnniversaryLetterContent.lua`, `AnniversaryUI.lua` | Hidden starry sanctuary, purple tulips, February 25, 2024 calendar, secret desk latch (`02252024`), and 4-page animated parchment letter reader. |
| 28 | **Post-Game Endless Exploration** | `WeatherTimeService.lua`, `QuestAndStoryService.lua` | Unlocks automatically upon completing Chapter 10, spawning periodic radiant Starfall Caches across all 8 regions. |
| 29 | **Dynamic Regional Music & SFX** | `AudioController.lua`, `AudioRegistry.lua` | `SoundGroup` mixer (Music / Ambience / SFX) with real-time harmonic celesta melodies per region + published asset ID slots. |
| 30 | **DataStore Save / Load / Migration** | `DataService.lua` | `UpdateAsync`, exponential retry backoff, Studio offline fallback, schema v2 migration, 90s autosave, Manual Save, and `BindToClose`. |
| 31 | **Remote Security & Rate Limiting** | `DataService.lua`, `MainServer.server.lua` | Per-player token-bucket rate limiting and strict server-side type/unlock validation on all 15 remotes. |
| 32 | **Streaming & Performance Engineering**| `Workspace` properties, `WeatherVisualController.lua` | `StreamingEnabled = true` (`MinRadius=256`, `TargetRadius=1024`), client-only weather canopy, and configurable `High/Medium/Low` particle density. |
| 33–38 | **Complete 15-Screen Responsive UI, Mobile Touch Controls, Gamepad Support, Lore Book Reader, Collection Codex & Pause Mixer** | `UI/MasterUIController.lua`, `UI/ActivityModalsUI.lua`, `UI/AnniversaryUI.lua` | Cohesive Deep Space Navy, Twilight Purple & Stardust Gold anime fantasy interface with zero placeholder buttons. |

---

## 2. All 10 Playable Main Story Chapters

1. **Chapter 1 — *When the Stars Awaken*** (*The Forgotten Garden*)
2. **Chapter 2 — *A World Without a Map*** (*Whispering Ruins & Starlight Cottage*)
3. **Chapter 3 — *The City That Never Sleeps*** (*Lunaria, City of Lanterns*)
4. **Chapter 4 — *Five Flowers, One Memory*** (*Purple Tulip Fields & Cottage Garden*)
5. **Chapter 5 — *The Forest That Remembers*** (*Moonveil Forest*)
6. **Chapter 6 — *The Library of Unfinished Stories*** (*The Memory Archive*)
7. **Chapter 7 — *Above the Clouds*** (*Ocean of Stars*)
8. **Chapter 8 — *The Places We Keep*** (*Starfall Coast*)
9. **Chapter 9 — *What Remains*** (*Everafter Highlands*)
10. **Chapter 10 — *The World I Built for You*** (*The Place Beyond the Stars & THE ROOM OF US*)
