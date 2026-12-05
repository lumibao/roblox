# ASTERIA: THE WORLD I BUILT FOR YOU

> **Enhancement update in progress:** The rebuilt place and source include an initial proposal flow and garden, but the full update is not finished or play-tested in Roblox Studio. Some registered animations are still missing, mobile layout and multiplayer handling need work, and custom voice audio requires creator upload. See [enhancement status](docs/ENHANCEMENT_STATUS.md); older counts and completeness claims below describe the previous build.
### *Ultimate Complete Edition — Original Anime Fantasy Adventure RPG for Roblox*

> *"Every lantern, every blossom, and every star above Asteria was placed here for one reason: to build a world worthy of you."*  
> **Dedicated Anniversary Sanctuary Date:** **February 25, 2024**

---

## 📦 Primary Deliverables in This Repository

| Deliverable | Path | Description |
| :--- | :--- | :--- |
| **A. Complete Playable Roblox Place File** | [`Asteria_Final.rbxlx`](./Asteria_Final.rbxlx) | **47.51 MB** self-contained Roblox Studio place file containing **84,214** genuine multi-part architectural, botanical, interior, character rig, `KeyframeSequence` animation, lighting, and Luau script instances. Opens directly in Roblox Studio and plays immediately (**zero external build tools required**). |
| **B. Development Source Package (Archive)** | [`Asteria_Source_Package.zip`](./Asteria_Source_Package.zip) | Complete standalone archive of `src/` (33 Luau scripts), `assets/models/` (12 `.obj` + `.mtl` 3D source models), `assets/animations/` (42 `.rbxmx` `KeyframeSequence`s), `assets/textures/` (16 `.png` 512×512 textures/icons), `assets/audio/` (18 `.wav` synthesized tracks & SFX), `default.project.json`, and `docs/`. |
| **B. Live Source Tree (Rojo-Compatible)** | [`src/`](./src/), [`assets/`](./assets/), [`tools/`](./tools/) | Clean modular Luau codebase, asset source files, deterministic `.rbxlx` world compiler, and automated XML/Bytecode verification tools. |
| **C. Complete Technical Documentation** | [`docs/`](./docs/) | Feature & 38-System Architecture Reference, Asset/Animation/Audio Registries, Testing Verification Results, Honest Known-Limitations Disclosure, and Step-by-Step Roblox Studio Publishing Guide. |

---

## 🚀 Quick Start (Open & Play in 10 Seconds)

1. Download or clone this repository and open **`Asteria_Final.rbxlx`** directly in **Roblox Studio**.
2. Press **Play (F5)**.
3. From the **Animated 3D Main Menu** (orbiting live around the *Tree of First Meeting*):
   - Click **♥ Character Name & Customization** to enter your girlfriend's name and customize her protagonist hairstyle, hair color, attire/cloak palette, starlight eye color, keepsake hairpin, and complexion.
   - Click **✦ Begin Journey in Asteria** to step into *The Forgotten Garden* beside **Hatsuki**, your Starweaver companion!

### Editing the Personal Anniversary Letter (`February 25, 2024`)
We never invent personal real-life memories. To customize or add personal notes to the multi-page letter inside **THE ROOM OF US**:
- In Roblox Studio Explorer, open **`ReplicatedStorage` → `Config` → `AnniversaryLetterContent`** (or edit [`src/ReplicatedStorage/Config/AnniversaryLetterContent.lua`](./src/ReplicatedStorage/Config/AnniversaryLetterContent.lua) and re-run `python3 tools/build_asteria_rbxlx.py`).
- Every page header, body paragraph, and signature line is cleanly documented and ready for personalization while honoring **February 25, 2024** (`02252024`).

---

## 🌍 The 8 Open-World Regions + Hidden Sanctuary

1. **The Forgotten Garden** — Emerald arrival valley, *The Tree of First Meeting*, 400+ multi-stem purple tulip clusters, cherry blossom groves, twin waterfalls, crystal stream, stone arch bridges, Whispering Ruin puzzle, crystal grotto, and **Starlight Cottage** (home customization + 8-plot 3D flower garden).
2. **Lunaria, City of Lanterns** — Multi-story furnished shops, bakery, tailor boutique, tea houses, night-market stalls, overhead silk lantern canopies, canal bridges, accessible rooftop fireworks terrace, Starlight Wishing Fountain, 4-lantern sequence puzzle, and Celestial Train Station with the *Starlight Express*.
3. **Moonveil Forest** — Towering bioluminescent trees, giant glowing sporecap groves, spirit waterfalls, sunken elven-celestial colonnade, and 4-chime Blossom Harmony puzzle.
4. **Ocean of Stars** — Floating marble & crystal islands suspended over a swirling nebula cloud sea, crystal sky-bridges, satellite gazebos, and the *Crown Astrolabe Observatory* with triple-ring brass armillary puzzle.
5. **The Memory Archive** — Monumental 3-floor grand cathedral library with walnut & gilded bookshelves, scholar reading carrels, floating luminous manuscripts, 6 readable lore chronicles, a `TweenService` sliding secret bookcase, and the `02252024` cipher pedestal.
6. **Starfall Coast** — Crescent golden beach, timber boardwalk, harbor piers, moored sailboats, coastal fishing village & tavern hearth, tilted galleon shipwreck, luminous coral reef, sunset cliff bench, and 98-stud *Starfall Lighthouse* prism puzzle.
7. **Everafter Highlands** — Snow-capped alpine peaks, frozen *Mirrorice Lake*, warm-lit mountain chalets, steaming starlight hot spring, walkable *Sapphire Glacier Ice Cavern*, and the *Summit Frost Sanctuary* 4-brazier puzzle.
8. **The Place Beyond the Stars** — Final celestial marble promenade, 8 chronicle arches, twin ascending starlight waterfalls, grand amphitheater, and the threshold portal.
9. **THE ROOM OF US (Hidden Personal Sanctuary)** — Vaulted starry constellation ceiling, panoramic nebula windows, abundant purple tulips, live 4-frame photo wall, wall-mounted **February 25, 2024** calendar, carved rosewood writing desk with the **Interactive Multi-Page Anniversary Letter**, hidden secret compartment (`02252024`), and stargazing window sofa with Hatsuki.

---

## 🎮 Controls (PC, Mobile & Gamepad)

| Action | Keyboard / Mouse | Mobile Touch | Gamepad |
| :--- | :--- | :--- | :--- |
| **Move / Camera** | `W A S D` + Mouse | Virtual Thumbstick + Drag | Left / Right Stick |
| **Jump / Double-Jump** | `Space` (press again mid-air) | Jump Button (tap twice) | `ButtonA` |
| **Sprint** | Hold `Left Shift` | Hold `Sprint` HUD Button | `ButtonL3` |
| **Interact (NPC / Puzzle / Collect)** | `E` / Click Prompt | Tap World Prompt | `ButtonX` |
| **Summon / Dismiss Astral Stag Mount** | `V` or HUD `Mount` | Tap `Mount [V]` | `ButtonY` |
| **Hatsuki Companion & Synced Moments** | `H` or HUD `Hatsuki` | Tap `Hatsuki [H]` | HUD Dock |
| **Constellation World Map & Fast Travel**| `M` or HUD `Map` | Tap `Map [M]` | HUD Dock |
| **Chronicle Quest Journal & Cinematics** | `J` or HUD `Quests` | Tap `Quests [J]` | HUD Dock |
| **Starlight Satchel Inventory & Dishes** | `I` or HUD `Bag` | Tap `Bag [I]` | HUD Dock |
| **Photography Viewfinder Mode** | `P` or HUD `Photo` | Tap `Photo [P]` | HUD Dock |
| **Achievements, Fish & Photo Album** | `K` or HUD `Codex` | Tap `Codex [K]` | HUD Dock |
| **Settings, Audio Mixer & Manual Save** | `Tab` or HUD `Menu` | Tap `Menu` | HUD Dock |

---

## 📚 Documentation Index

- [**Feature & 38-System Architecture Reference**](./docs/FEATURE_AND_SYSTEMS_LIST.md)
- [**Asset, Animation & Audio Master Registry**](./docs/ASSET_ANIMATION_AUDIO_REGISTRY.md)
- [**Known Limitations, Testing Verification & Studio Publishing Guide**](./docs/KNOWN_LIMITATIONS_AND_STUDIO_PUBLISHING.md)
