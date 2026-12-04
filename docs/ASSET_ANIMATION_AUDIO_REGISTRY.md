# ASTERIA: THE WORLD I BUILT FOR YOU — Asset, Animation & Audio Registry

All assets in this project are **100% original creations** built specifically for *Asteria: The World I Built for You*. Zero copyrighted third-party meshes, characters, UI, or music tracks are used.

---

## 1. Original 3D Source Models (`assets/models/*.obj` + `*.mtl`)

These Wavefront `.obj` + `.mtl` meshes are included in the Development Source Package for optional import into Roblox Studio's **Asset Manager → Meshes** or external editing in Blender:

| Model File | Polygons / Submeshes | In-World Counterpart |
| :--- | :--- | :--- |
| `TreeOfFirstMeeting.obj` / `.mtl` | Root buttresses, twisted heartwood trunk, 11 sakura/lavender canopy clusters | Landmark centerpiece of *The Forgotten Garden* |
| `PurpleTulipCluster.obj` / `.mtl` | 5 stems, emerald leaves, 30 royal-violet petals, golden stamens | *Forgotten Garden* fields, *Starlight Cottage*, & *The Room of Us* |
| `LunariaPagodaTower.obj` / `.mtl` | Stone plinth, crimson timber columns, 3 curved roof tiers, gold finial | *Lunaria, City of Lanterns* architecture |
| `CelestialLanternPost.obj` / `.mtl` | Carved cedar post, cross-arm, glowing silk lantern, gilded cap | Avenues, bridges, & scenic highways |
| `MoonveilLuminescentMushroom.obj` / `.mtl` | Tapered ivory stalk, bioluminescent turquoise cap & crown | *Moonveil Forest* groves |
| `AstrolabeObservatoryRing.obj` / `.mtl` | Marble pedestal, triple concentric brass torus rings, star core | *Ocean of Stars* Crown Observatory |
| `ArchiveGrandBookshelf.obj` / `.mtl` | Walnut frame, gilded cornice, 6 shelves, 60 book spines | *The Memory Archive* & *The Room of Us* |
| `StarfallLighthouse.obj` / `.mtl` | Octagonal masonry tower, navy band, gallery deck, Fresnel crystal | *Starfall Coast* headland |
| `EverafterSanctuaryGate.obj` / `.mtl` | Twin frost-marble columns, lintel beam, sapphire crest | *Everafter Highlands* summit sanctuary |
| `AstralLuminaStag_Reference.obj` / `.mtl` | Pearl body, twilight saddle, 4 legs, constellation antlers | Summonable player mount (`[V]`) |
| `Hatsuki_AnimeCompanion_Reference.obj` / `.mtl` | Stylized anime proportions, twin-ribbon hair, Starweaver coat | Companion character **Hatsuki** |
| `RoomOfUs_WritingDesk.obj` / `.mtl` | Rosewood desk, turned legs, hutch, parchment folio, secret drawer | Centerpiece of **THE ROOM OF US** |

---

## 2. Original 512×512 Seamless Textures & UI Sprites (`assets/textures/*.png`)

1. `StarrySanctuaryCeiling.png` — Deep-space nebula & constellation texture for *The Room of Us*
2. `SakuraPetalCluster.png` — Alpha-masked 5-petal sakura blossom sprite
3. `PurpleTulipAlbedo.png` — Royal-violet petal gradient albedo texture
4. `LunariaPaperLanternGlow.png` — Ribbed warm silk paper lantern texture
5. `MoonveilBioluminescentVein.png` — Glowing cyan-emerald botanical vein map
6. `CelestialConstellationMap.png` — Star-chart linework texture
7. `ArchiveGildedLeatherSpines.png` — Seamless row of gilded leather tome spines
8. `StarlightMarbleTile.png` — Gold-trimmed pearl marble floor tile
9. `EverafterGlacialRune.png` — Hexagonal frost-sanctuary rune emblem
10. `AnniversaryWaxSeal_02252024.png` — Royal-violet & gold wax seal sprite (`02/25/2024`)
11. `CompassRoseCrest.png` — 8-point stardust compass crest
12. `StardustSparkleSprite.png` — Soft additive starlight particle sprite
13. `CottageWovenRugPattern.png` — Twilight woven hearth rug texture
14. `WaterRippleCaustics.png` — Translucent turquoise water caustics map
15. `AuroraCurtainGradient.png` — Highland aurora sky ribbon gradient
16. `AsteriaLogoEmblem.png` — Official crest emblem

---

## 3. Master Animation Registry (42 Custom R15 & Pair Animations)

All 42 animations are:
1. Embedded inside **`Asteria_Final.rbxlx`** under `ReplicatedStorage.Animations.KeyframeSequences`
2. Exported as standalone Roblox Studio XML files in **`assets/animations/*.rbxmx`**
3. Configured in [`src/ReplicatedStorage/Shared/AnimationRegistry.lua`](../src/ReplicatedStorage/Shared/AnimationRegistry.lua) with dual-mode runtime evaluation (`KeyframeSequenceProvider` in Roblox Studio Play Solo + real-time `RunService.Stepped` `Motor6D.Transform` pose blending on live servers until optional cloud `rbxassetid://` publishing is performed).

### Player R15 Animations (14)
`Player_Idle`, `Player_Walk`, `Player_Run`, `Player_Jump`, `Player_Fall`, `Player_Climb`, `Player_Swim`, `Player_Sit`, `Player_Interact`, `Player_PickFlower`, `Player_FishCast`, `Player_FishReel`, `Player_GardenWater`, `Player_CookStir`

### Hatsuki Companion Animations (12)
`Hatsuki_Idle`, `Hatsuki_Walk`, `Hatsuki_Run`, `Hatsuki_Wave`, `Hatsuki_TalkGesture`, `Hatsuki_HappyClap`, `Hatsuki_PointHorizon`, `Hatsuki_SitRelax`, `Hatsuki_LookStars`, `Hatsuki_SurpriseHeart`, `Hatsuki_LanternHold`, `Hatsuki_BowWarmly`

### Town & Story NPC Animations (6)
`NPC_Idle`, `NPC_Greet`, `NPC_MerchantTend`, `NPC_ReadBook`, `NPC_PlayMusic`, `NPC_LanternWatch`

### Synchronized Two-Character Pair Animations (10)
`Sync_HoldHands_A`, `Sync_HoldHands_B`, `Sync_Embrace_A`, `Sync_Embrace_B`, `Sync_SitTogether_A`, `Sync_SitTogether_B`, `Sync_Stargaze_A`, `Sync_Stargaze_B`, `Sync_GiveTulip_A`, `Sync_GiveTulip_B`

---

## 4. Master Audio Registry (18 Original `.wav` Files + Live Studio Sequencer)

All 18 royalty-free 16-bit PCM `.wav` files in `assets/audio/` correspond 1-to-1 with [`src/ReplicatedStorage/Shared/AudioRegistry.lua`](../src/ReplicatedStorage/Shared/AudioRegistry.lua). Out of the box in Roblox Studio, `AudioController.lua` uses verified built-in `rbxasset://sounds/...` bell/chime samples with regional harmonic sequencing so music, chimes, footsteps, and ambience work **immediately with zero broken asset warnings**, while automatically switching to streamed audio whenever you paste an uploaded `rbxassetid://` into `PublishedAssetId`.

- **Regional Themes (11):** `Music_TitleScreen.wav`, `Music_ForgottenGarden.wav`, `Music_Lunaria.wav`, `Music_MoonveilForest.wav`, `Music_OceanOfStars.wav`, `Music_MemoryArchive.wav`, `Music_StarfallCoast.wav`, `Music_EverafterHighlands.wav`, `Music_PlaceBeyondStars.wav`, `Music_RoomOfUs.wav`, `Music_FinaleCrescendo.wav`
- **SFX & Ambience (7):** `SFX_UIChime.wav`, `SFX_QuestComplete.wav`, `SFX_PuzzleSolve.wav`, `SFX_CollectStardust.wav`, `SFX_PhotoShutter.wav`, `Amb_GentleBrook.wav`, `Amb_NightBreeze.wav`
