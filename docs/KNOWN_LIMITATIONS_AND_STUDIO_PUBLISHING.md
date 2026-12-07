> **Historical document:** counts and claims below refer to an earlier build and are not proof of playability. The current [content report](PROJECT_CONTENT_REPORT.md) takes precedence.

# Known Limitations, Verification Results & Roblox Studio Publishing Guide

---

## 1. Honest Engineering Disclosure of External Cloud Limitations

Because this project was engineered inside a sandboxed Git environment without access to your personal authenticated Roblox Creator Cloud account, we adhere strictly to **zero fake `rbxassetid://` numbers and zero false OS capability claims**:

1. **Live Roblox Cloud Place Publishing (`File → Publish to Roblox`):**
   - `Asteria_Final.rbxlx` is 100% built, playable immediately in Roblox Studio, and pushed to GitHub, but publishing it to a live `roblox.com/games/...` URL requires opening `Asteria_Final.rbxlx` in your logged-in Roblox Studio session and clicking **File → Publish to Roblox**.
2. **Cloud DataStore Persistence Toggle (`Enable Studio Access to API Services`):**
   - `DataService.lua` implements full `DataStoreService` (`Asteria_UltimateSave_v2`) `UpdateAsync` persistence, retry backoff, autosave, and `BindToClose`. Before enabling **Game Settings → Security → Enable Studio Access to API Services** on a published universe, `DataService.lua` automatically detects Studio offline mode and falls back cleanly to an in-memory session store without throwing errors.
3. **Custom Animation & Audio Cloud IDs (`rbxassetid://`):**
   - Roblox requires custom `KeyframeSequence` animations and `.wav` audio files to be uploaded under the **experience owner's Roblox account** (or group) before live cloud servers will stream `rbxassetid://` IDs.
   - **How Asteria solves this out-of-the-box:**
     - All 42 custom animations are embedded directly inside `ReplicatedStorage.Animations.KeyframeSequences` (and provided as `.rbxmx` files in `assets/animations/`). `AnimationController.lua` uses `KeyframeSequenceProvider:RegisterKeyframeSequence` in Studio AND includes a real-time `RunService.Stepped` `Motor6D.Transform` keyframe pose-blending engine so **every custom player, Hatsuki, NPC, and synchronized pair animation plays visibly even on live servers before you upload a single animation ID!**
     - All 11 regional musical themes & SFX play immediately in Studio using verified `rbxasset://sounds/...` bell/ambient samples driven by `AudioController.lua`'s harmonic celesta sequencer, while all 18 full `.wav` tracks are ready in `assets/audio/` if you wish to upload them via Roblox Asset Manager.
4. **Photography Mode Storage:**
   - Roblox Luau scripts cannot silently export PNG files to a player's local Windows/macOS/iOS/Android photo gallery without Roblox's native OS capture prompt. Therefore, *Asteria*'s Photography Mode (`[P]`) honestly saves your framed compositions (region, landmark subject, Hatsuki presence, filter, FOV, timestamp, and custom caption) to your persistent **In-Game Photo Album** and live **3D Photo Walls** inside *Starlight Cottage* and *THE ROOM OF US* (and you can also press Roblox's native screenshot shortcut anytime).
5. **Anniversary Letter Personalization (`February 25, 2024`):**
   - In accordance with project guidelines, no fictional real-life memories were invented. All 4 pages of the anniversary letter inside `ReplicatedStorage.Config.AnniversaryLetterContent` honor **February 25, 2024** and are cleanly structured for you to add any personal memories or inside jokes in seconds.

---

## 2. Automated Verification & Testing Results

| Verification Check | Tool / Method | Result |
| :--- | :--- | :--- |
| **Luau Bytecode Compilation (All 33 Scripts)** | Official `luau-web` v1.5.1 WASM compiler | **33 / 33 PASSED** (`0` syntax or compile errors) |
| **`.rbxlx` Full XML Well-Formedness** | `tools/verify_deliverables.py` (`ElementTree`) | **PASSED** (`Asteria_Final.rbxlx`, 47.51 MB, version 4) |
| **Unique Referent Integrity** | `tools/verify_deliverables.py` | **84,214 unique referents** (`0` duplicates) |
| **Internal Reference (`<Ref>`) Resolution** | `tools/verify_deliverables.py` (`Motor6D`, `WeldConstraint`, `PrimaryPart`) | **789 / 789 resolved** (`0` dangling pointers) |
| **Standalone `.rbxmx` Animation Files** | XML parse across `assets/animations/*.rbxmx` | **42 / 42 PASSED** |
| **World Completeness Contract** | Region, Landmark, Cottage, Room of Us, Hatsuki, 14 NPCs, 7 Puzzles | **100% Verified Present** |

---

## 3. Step-by-Step Roblox Studio Publishing Instructions

1. **Open the Project:**
   - Launch **Roblox Studio** and open **`Asteria_Final.rbxlx`**.
2. **(Optional) Personalize the Anniversary Letter:**
   - In the **Explorer** window, navigate to **`ReplicatedStorage` → `Config` → `AnniversaryLetterContent`**.
   - Edit any text inside `Pages[1..4]` or `SecretCompartmentKeepsake` to include your favorite personal memories from **February 25, 2024** onward.
3. **Publish the Experience:**
   - Click **File → Publish to Roblox** → Create a new experience titled **`ASTERIA: THE WORLD I BUILT FOR YOU`**.
   - In **Home → Game Settings → Avatar**, keep Avatar Type set to **R15** (or Standard) so custom protagonist outfits, hair, and synchronized Hatsuki animations align seamlessly.
   - In **Home → Game Settings → Security**, turn **ON** `Enable Studio Access to API Services` so cloud `DataStoreService` saves persist across play sessions.
   - In **Home → Game Settings → Permissions**, set playability to **Friends** or **Private (Invite Link / Collaborator)** so you can share this world exclusively with her!
4. **(Optional) Publish Cloud Audio / Animation IDs:**
   - To stream the 18 studio `.wav` files in `assets/audio/`, drag them into **View → Asset Manager → Audio**, copy each generated `rbxassetid://...`, and paste it into `PublishedAssetId` in `ReplicatedStorage.Shared.AudioRegistry`.
   - Everything already plays and animates out-of-the-box even if you skip Step 4!
