--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Complete 64-Clip Custom R15 Animation &Procedural Pose Blending Registry
    ------------------------------------------------------------------------
    ARCHITECTURAL TRANSPARENCY & HONESTY:
    1. 64 clips are registered; 46 `KeyframeSequence` assets are currently embedded inside
       `ReplicatedStorage.Animations.KeyframeSequences` in `Asteria_Final.rbxlx` AND exported as
       standalone `.rbxmx` files in `assets/animations/*.rbxmx`. The remaining 18 require authoring.
    2. Because Roblox live clients only stream `AnimationTrack` assets uploaded under the place owner's
       account (`rbxassetid://...`), `PublishedAssetId` is left blank (`""`) rather than inventing
       broken IDs. When `PublishedAssetId` is populated, `AnimationController` automatically plays native
       `Animator:LoadAnimation` tracks; otherwise it smoothly interpolates the authored multi-keyframe
       poses on every R15 `Motor6D` joint in real time with crossfade blending, idle variation cycling,
       soft landing knee-flex, weather-umbrella holding, and network-safe synchronized alignment!
]]

export type JointPoseMap = { [string]: CFrame }

export type AnimationClipDef = {
    Id: string,
    Category: "Player" | "Hatsuki" | "NPC" | "Paired" | "Proposal",
    Priority: Enum.AnimationPriority,
    Looped: boolean,
    FadeTime: number,
    Duration: number,
    PublishedAssetId: string,
    SourceRbxmx: string,
    Description: string,
}

local AnimationRegistry = {}

AnimationRegistry.Clips = {
    -- =========================================================================
    -- 1. PLAYER CHARACTER ANIMATIONS (22 CLIPS)
    -- =========================================================================
    Player_Idle = { Id = "Player_Idle", Category = "Player", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.32, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Idle.rbxmx", Description = "Relaxed anime-fantasy idle stance with gentle chest rise and soft finger curl." },
    Player_IdleBreathing = { Id = "Player_IdleBreathing", Category = "Player", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.40, Duration = 3.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_IdleBreathing.rbxmx", Description = "Deep calm breathing idle variation with subtle weight shift." },
    Player_IdleLookAround = { Id = "Player_IdleLookAround", Category = "Player", Priority = Enum.AnimationPriority.Idle, Looped = false, FadeTime = 0.35, Duration = 3.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_IdleLookAround.rbxmx", Description = "Occasional natural head turn admiring surrounding blossoms and lanterns." },
    Player_Walk = { Id = "Player_Walk", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.22, Duration = 0.72, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Walk.rbxmx", Description = "Fluid balanced R15 walk stride with counter-rotated shoulders." },
    Player_Run = { Id = "Player_Run", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.18, Duration = 0.48, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Run.rbxmx", Description = "Expressive forward-leaning sprint cycle." },
    Player_Jump = { Id = "Player_Jump", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.12, Duration = 0.50, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Jump.rbxmx", Description = "Light upward leap with tucked trailing knee." },
    Player_Fall = { Id = "Player_Fall", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.22, Duration = 0.90, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Fall.rbxmx", Description = "Graceful wind-borne descent pose." },
    Player_LandSoft = { Id = "Player_LandSoft", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.10, Duration = 0.42, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_LandSoft.rbxmx", Description = "Responsive cushioned knee-flex landing recovery." },
    Player_Climb = { Id = "Player_Climb", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.18, Duration = 0.80, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Climb.rbxmx", Description = "Alternating ladder and vine reach cycle." },
    Player_Swim = { Id = "Player_Swim", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.28, Duration = 1.10, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Swim.rbxmx", Description = "Smooth breaststroke glide across lakes and coastal bays." },
    Player_Sit = { Id = "Player_Sit", Category = "Player", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.30, Duration = 2.6, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Sit.rbxmx", Description = "Relaxed seated bench and gazebo posture." },
    Player_Interact = { Id = "Player_Interact", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.15, Duration = 0.80, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Interact.rbxmx", Description = "Gentle forward hand reach for shrines and switches." },
    Player_PickFlower = { Id = "Player_PickFlower", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.25, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_PickFlower.rbxmx", Description = "Crouching kneel to cradle and gather a glowing purple tulip." },
    Player_OpenDoor = { Id = "Player_OpenDoor", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.16, Duration = 0.95, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_OpenDoor.rbxmx", Description = "Pushes open sanctuary doors and thresholds gracefully." },
    Player_ReadLetter = { Id = "Player_ReadLetter", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.26, Duration = 2.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_ReadLetter.rbxmx", Description = "Cradles the personalized Anniversary Letter folio in both hands." },
    Player_HoldLantern = { Id = "Player_HoldLantern", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.25, Duration = 2.0, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_HoldLantern.rbxmx", Description = "Raises a warm starlight lantern ahead at shoulder height." },
    Player_TakePhoto = { Id = "Player_TakePhoto", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.16, Duration = 1.15, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_TakePhoto.rbxmx", Description = "Frames an in-game camera viewfinder with both hands." },
    Player_Celebrate = { Id = "Player_Celebrate", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.50, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_Celebrate.rbxmx", Description = "Joyful clasped-hand celebration upon completing milestones." },
    Player_FishCast = { Id = "Player_FishCast", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.14, Duration = 1.05, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_FishCast.rbxmx", Description = "Overhead fishing rod arc cast." },
    Player_FishReel = { Id = "Player_FishReel", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.18, Duration = 0.75, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_FishReel.rbxmx", Description = "Rhythmic two-handed fishing reel motion." },
    Player_GardenWater = { Id = "Player_GardenWater", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.35, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_GardenWater.rbxmx", Description = "Tilts a starlight watering pitcher over cottage flower plots." },
    Player_CookStir = { Id = "Player_CookStir", Category = "Player", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.20, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_CookStir.rbxmx", Description = "Circular artisan cooking stir at the hearth." },

    -- =========================================================================
    -- 2. HATSUKI MALE COMPANION PERSONALITY & WEATHER ANIMATIONS (18 CLIPS)
    -- =========================================================================
    Hatsuki_Idle = { Id = "Hatsuki_Idle", Category = "Hatsuki", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_Idle.rbxmx", Description = "Warm, attentive male guardian idle stance with relaxed shoulders." },
    Hatsuki_IdleGentleSway = { Id = "Hatsuki_IdleGentleSway", Category = "Hatsuki", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.38, Duration = 3.6, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_IdleGentleSway.rbxmx", Description = "Thoughtful breeze-sway idle variation looking fondly toward the horizon." },
    Hatsuki_Walk = { Id = "Hatsuki_Walk", Category = "Hatsuki", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.24, Duration = 0.76, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_Walk.rbxmx", Description = "Calm, unhurried companion stride beside the player." },
    Hatsuki_Run = { Id = "Hatsuki_Run", Category = "Hatsuki", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.18, Duration = 0.52, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_Run.rbxmx", Description = "Lightfooted catch-up jog." },
    Hatsuki_Wave = { Id = "Hatsuki_Wave", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.20, Duration = 1.35, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_Wave.rbxmx", Description = "Warm welcoming wave with a gentle head tilt." },
    Hatsuki_TalkGesture = { Id = "Hatsuki_TalkGesture", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.22, Duration = 1.40, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_TalkGesture.rbxmx", Description = "Open-palmed conversational storytelling gesture." },
    Hatsuki_HappyClap = { Id = "Hatsuki_HappyClap", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.20, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_HappyClap.rbxmx", Description = "Delighted soft applause when the player solves a puzzle or catches a fish." },
    Hatsuki_ShyRubNeck = { Id = "Hatsuki_ShyRubNeck", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.22, Duration = 1.60, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_ShyRubNeck.rbxmx", Description = "Affectionate shy smile while rubbing the back of his neck." },
    Hatsuki_PointHorizon = { Id = "Hatsuki_PointHorizon", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.24, Duration = 2.00, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_PointHorizon.rbxmx", Description = "Points out distant landmarks, constellations, and fireworks." },
    Hatsuki_SitRelax = { Id = "Hatsuki_SitRelax", Category = "Hatsuki", Priority = Enum.AnimationPriority.Movement, Looped = true, FadeTime = 0.30, Duration = 2.60, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_SitRelax.rbxmx", Description = "Seated peacefully on benches and cliffside overlooks." },
    Hatsuki_LookStars = { Id = "Hatsuki_LookStars", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.32, Duration = 2.80, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_LookStars.rbxmx", Description = "Tilts head skyward watching constellations and drifting petals." },
    Hatsuki_SurpriseHeart = { Id = "Hatsuki_SurpriseHeart", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.18, Duration = 1.30, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_SurpriseHeart.rbxmx", Description = "Touches hand over his heart with touched emotion." },
    Hatsuki_LanternHold = { Id = "Hatsuki_LanternHold", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.26, Duration = 2.20, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_LanternHold.rbxmx", Description = "Carries a warm guiding lantern during dusk and cave walks." },
    Hatsuki_BowWarmly = { Id = "Hatsuki_BowWarmly", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.22, Duration = 1.40, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_BowWarmly.rbxmx", Description = "Gentle chivalrous bow with right hand over chest." },
    Hatsuki_HoldUmbrellaIdle = { Id = "Hatsuki_HoldUmbrellaIdle", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.28, Duration = 2.60, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_HoldUmbrellaIdle.rbxmx", Description = "Holds his starlight umbrella steady during GentleRain weather." },
    Hatsuki_HoldUmbrellaWalk = { Id = "Hatsuki_HoldUmbrellaWalk", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, FadeTime = 0.24, Duration = 0.78, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_HoldUmbrellaWalk.rbxmx", Description = "Walks smoothly while keeping the starlight umbrella raised overhead." },
    Hatsuki_LookRainSky = { Id = "Hatsuki_LookRainSky", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.26, Duration = 2.20, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_LookRainSky.rbxmx", Description = "Holds umbrella with right hand, extends left palm to feel raindrops, and glances toward the sky." },
    Hatsuki_GiveLetter = { Id = "Hatsuki_GiveLetter", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.24, Duration = 1.90, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_GiveLetter.rbxmx", Description = "Offers a wax-sealed keepsake letter with both hands." },

    -- =========================================================================
    -- 3. REGIONAL NPC AMBIENT ANIMATIONS (6 CLIPS)
    -- =========================================================================
    NPC_Idle = { Id = "NPC_Idle", Category = "NPC", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.35, Duration = 4.0, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_Idle.rbxmx", Description = "Calm townsperson idle breathing." },
    NPC_Greet = { Id = "NPC_Greet", Category = "NPC", Priority = Enum.AnimationPriority.Action, Looped = false, FadeTime = 0.20, Duration = 1.1, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_Greet.rbxmx", Description = "Friendly shopkeeper greeting wave." },
    NPC_MerchantTend = { Id = "NPC_MerchantTend", Category = "NPC", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.30, Duration = 3.0, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_MerchantTend.rbxmx", Description = "Arranges pastries, lanterns, and bouquets." },
    NPC_ReadBook = { Id = "NPC_ReadBook", Category = "NPC", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.30, Duration = 3.6, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_ReadBook.rbxmx", Description = "Studies an illuminated chronicle folio." },
    NPC_PlayMusic = { Id = "NPC_PlayMusic", Category = "NPC", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.28, Duration = 1.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_PlayMusic.rbxmx", Description = "Gentle festival chime performance." },
    NPC_LanternWatch = { Id = "NPC_LanternWatch", Category = "NPC", Priority = Enum.AnimationPriority.Idle, Looped = true, FadeTime = 0.35, Duration = 3.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/NPC_LanternWatch.rbxmx", Description = "Gazes up at floating lanterns and auroras." },

    -- =========================================================================
    -- 4. SYNCHRONIZED TWO-CHARACTER & PROPOSAL CINEMATIC ANIMATIONS (18 CLIPS)
    -- =========================================================================
    Sync_HoldHands_A = { Id = "Sync_HoldHands_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 2.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_HoldHands_A.rbxmx", Description = "Player extends inner hand warmly to clasp Hatsuki's hand." },
    Sync_HoldHands_B = { Id = "Sync_HoldHands_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 2.8, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_HoldHands_B.rbxmx", Description = "Hatsuki clasps the player's hand with a fond side glance." },
    Sync_WalkSideBySide_A = { Id = "Sync_WalkSideBySide_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.30, Duration = 0.84, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_WalkSideBySide_A.rbxmx", Description = "Player synchronized moonlit garden stroll stride." },
    Sync_WalkSideBySide_B = { Id = "Sync_WalkSideBySide_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.30, Duration = 0.84, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_WalkSideBySide_B.rbxmx", Description = "Hatsuki synchronized moonlit garden stroll stride." },
    Sync_Embrace_A = { Id = "Sync_Embrace_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = false, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_Embrace_A.rbxmx", Description = "Player steps close into a heartfelt two-arm embrace." },
    Sync_Embrace_B = { Id = "Sync_Embrace_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = false, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_Embrace_B.rbxmx", Description = "Hatsuki wraps arms gently around the player in a warm hug." },
    Sync_SitTogether_A = { Id = "Sync_SitTogether_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_SitTogether_A.rbxmx", Description = "Player sits shoulder-to-shoulder beneath cherry blossoms." },
    Sync_SitTogether_B = { Id = "Sync_SitTogether_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_SitTogether_B.rbxmx", Description = "Hatsuki sits close beside the player, gazing at the stars together." },
    Sync_Stargaze_A = { Id = "Sync_Stargaze_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_Stargaze_A.rbxmx", Description = "Player points upward toward constellations and fireworks." },
    Sync_Stargaze_B = { Id = "Sync_Stargaze_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_Stargaze_B.rbxmx", Description = "Hatsuki gazes upward beside the player with a soft smile." },
    Sync_GiveTulip_A = { Id = "Sync_GiveTulip_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = false, FadeTime = 0.30, Duration = 2.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_GiveTulip_A.rbxmx", Description = "Player receives a glowing purple tulip keepsake." },
    Sync_GiveTulip_B = { Id = "Sync_GiveTulip_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = false, FadeTime = 0.30, Duration = 2.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_GiveTulip_B.rbxmx", Description = "Hatsuki presents a Starlight Purple Tulip." },
    Sync_ShareUmbrella_A = { Id = "Sync_ShareUmbrella_A", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.0, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_ShareUmbrella_A.rbxmx", Description = "Player stands close beneath Hatsuki's starlight umbrella." },
    Sync_ShareUmbrella_B = { Id = "Sync_ShareUmbrella_B", Category = "Paired", Priority = Enum.AnimationPriority.Action2, Looped = true, FadeTime = 0.35, Duration = 3.0, PublishedAssetId = "", SourceRbxmx = "assets/animations/Sync_ShareUmbrella_B.rbxmx", Description = "Hatsuki tilts the starlight umbrella over both of them warmly." },

    -- DEDICATED REAL MULTI-KEYFRAME PROPOSAL CHOREOGRAPHY CLIPS
    Hatsuki_ProposalBreath = { Id = "Hatsuki_ProposalBreath", Category = "Proposal", Priority = Enum.AnimationPriority.Action3, Looped = false, FadeTime = 0.40, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_ProposalBreath.rbxmx", Description = "Scene 3: Hatsuki stops, turns softly toward the player, places a hand over his chest, and takes a small steadying breath." },
    Hatsuki_ProposalKneel = { Id = "Hatsuki_ProposalKneel", Category = "Proposal", Priority = Enum.AnimationPriority.Action3, Looped = false, FadeTime = 0.45, Duration = 3.4, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_ProposalKneel.rbxmx", Description = "Scene 4: Smooth multi-keyframe descent onto one knee—lowering center of gravity, resting right knee gently on the petals, and looking up at the player." },
    Hatsuki_ProposalOfferRing = { Id = "Hatsuki_ProposalOfferRing", Category = "Proposal", Priority = Enum.AnimationPriority.Action3, Looped = true, FadeTime = 0.35, Duration = 3.6, PublishedAssetId = "", SourceRbxmx = "assets/animations/Hatsuki_ProposalOfferRing.rbxmx", Description = "Scenes 5–7: Kneeling steadily on one knee while cradling and opening the velvet ring box forward with both hands." },
    Player_ProposalHandHeart = { Id = "Player_ProposalHandHeart", Category = "Proposal", Priority = Enum.AnimationPriority.Action3, Looped = true, FadeTime = 0.35, Duration = 3.2, PublishedAssetId = "", SourceRbxmx = "assets/animations/Player_ProposalHandHeart.rbxmx", Description = "Scenes 4–7: Player brings hands softly toward heart while looking down warmly at kneeling Hatsuki." },
}

-- 12 Synchronized Romantic Bond Definitions (Network-Safe Alignment Offsets, Zero Snapping!)
AnimationRegistry.BondPairs = {
    HoldHands = {
        DisplayName = "Hold Hands",
        PlayerClip = "Sync_HoldHands_A",
        HatsukiClip = "Sync_HoldHands_B",
        RelativeOffset = CFrame.new(2.05, 0, 0),
        Duration = 5.0,
    },
    WalkTogether = {
        DisplayName = "Walk Side by Side",
        PlayerClip = "Sync_HoldHands_A",
        HatsukiClip = "Sync_HoldHands_B",
        RelativeOffset = CFrame.new(2.25, 0, 0),
        Duration = 6.0,
    },
    Hug = {
        DisplayName = "Warm Embrace",
        PlayerClip = "Sync_Embrace_A",
        HatsukiClip = "Sync_Embrace_B",
        RelativeOffset = CFrame.new(0, 0, -1.75) * CFrame.Angles(0, math.pi, 0),
        Duration = 4.2,
    },
    Embrace = {
        DisplayName = "Warm Embrace",
        PlayerClip = "Sync_Embrace_A",
        HatsukiClip = "Sync_Embrace_B",
        RelativeOffset = CFrame.new(0, 0, -1.75) * CFrame.Angles(0, math.pi, 0),
        Duration = 4.2,
    },
    SitTogether = {
        DisplayName = "Sit Together",
        PlayerClip = "Sync_SitTogether_A",
        HatsukiClip = "Sync_SitTogether_B",
        RelativeOffset = CFrame.new(2.1, 0, 0),
        Duration = 6.5,
    },
    LookAtSky = {
        DisplayName = "Stargaze Together",
        PlayerClip = "Sync_Stargaze_A",
        HatsukiClip = "Sync_Stargaze_B",
        RelativeOffset = CFrame.new(2.2, 0, 0),
        Duration = 5.5,
    },
    Stargaze = {
        DisplayName = "Stargaze Together",
        PlayerClip = "Sync_Stargaze_A",
        HatsukiClip = "Sync_Stargaze_B",
        RelativeOffset = CFrame.new(2.2, 0, 0),
        Duration = 5.5,
    },
    WatchFireworks = {
        DisplayName = "Watch Fireworks",
        PlayerClip = "Sync_Stargaze_A",
        HatsukiClip = "Sync_Stargaze_B",
        RelativeOffset = CFrame.new(2.2, 0, 0),
        Duration = 6.0,
    },
    WatchSunset = {
        DisplayName = "Watch Horizon Sunset",
        PlayerClip = "Sync_SitTogether_A",
        HatsukiClip = "Sync_SitTogether_B",
        RelativeOffset = CFrame.new(2.1, 0, 0),
        Duration = 6.0,
    },
    ShareUmbrella = {
        DisplayName = "Share Starlight Umbrella",
        PlayerClip = "Sync_ShareUmbrella_A",
        HatsukiClip = "Sync_ShareUmbrella_B",
        RelativeOffset = CFrame.new(1.85, 0, 0),
        Duration = 6.5,
        RequiresUmbrella = true,
    },
    GivePurpleTulip = {
        DisplayName = "Offer Purple Tulip",
        PlayerClip = "Sync_GiveTulip_A",
        HatsukiClip = "Sync_GiveTulip_B",
        RelativeOffset = CFrame.new(0, 0, -2.5) * CFrame.Angles(0, math.pi, 0),
        Duration = 4.2,
    },
    GiveLetter = {
        DisplayName = "Offer Keepsake Letter",
        PlayerClip = "Player_ReadLetter",
        HatsukiClip = "Hatsuki_GiveLetter",
        RelativeOffset = CFrame.new(0, 0, -2.5) * CFrame.Angles(0, math.pi, 0),
        Duration = 4.5,
    },
    ReadLetterTogether = {
        DisplayName = "Read Letter Together",
        PlayerClip = "Player_ReadLetter",
        HatsukiClip = "Sync_HoldHands_B",
        RelativeOffset = CFrame.new(2.05, 0, 0.2),
        Duration = 6.0,
    },
    TakePhoto = {
        DisplayName = "Pose for Photo",
        PlayerClip = "Player_TakePhoto",
        HatsukiClip = "Hatsuki_Wave",
        RelativeOffset = CFrame.new(2.2, 0, -0.4),
        Duration = 4.0,
    },
}

return AnimationRegistry
