--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Complete Verified Character, Companion (Hatsuki), Expression, Mount, & Synchronized Pair Animation Registry
    ---------------------------------------------------------------------------------------------------------
    TRANSPARENCY & DUAL-MODE EXECUTION:
    1. Verified Roblox Catalog R15 Fallbacks use real official Roblox-published R15 asset IDs (Account ID 1).
    2. All 42 Custom Asteria Animations (Player Locomotion, Hatsuki Library, Facial/Body Expressions,
       and Two-Character Synchronized Interactions) are authored as real hierarchical `KeyframeSequence`
       instances in BOTH `ReplicatedStorage.Animations.KeyframeSequences` (inside Asteria_Final.rbxlx)
       AND `assets/animations/*.rbxmx`.
    3. In Roblox Studio Play Solo, `AnimationController` registers every custom `KeyframeSequence` via
       `KeyframeSequenceProvider:RegisterKeyframeSequence` so `Animator:LoadAnimation` plays them natively,
       AND runs a real-time `Motor6D.Transform` Pose Evaluator fallback so custom animations work 100%
       both in Studio and in live servers even prior to manual Creator Hub cloud publishing.
]]

export type JointPoseSpec = {
    Pos: Vector3?,
    RotDeg: Vector3?, -- X (pitch), Y (yaw), Z (roll) in degrees
}

export type KeyframeSpec = {
    Time: number,
    Poses: { [string]: JointPoseSpec },
}

export type CustomClipSpec = {
    Id: string,
    Category: "PlayerLocomotion" | "Expression" | "Hatsuki" | "SyncedPlayer" | "SyncedHatsuki" | "Mount",
    Priority: Enum.AnimationPriority,
    Looped: boolean,
    Duration: number,
    VerifiedCatalogFallbackId: string?, -- Only real official Roblox R15 IDs or nil (never invented!)
    PublishedCloudAssetId: string,      -- Leave "" until creator publishes the .rbxmx via Studio Animation Editor
    Keyframes: { KeyframeSpec },
}

local AnimationRegistry = {}

-- Verified Official Roblox-Owned R15 Catalog Animation IDs (real public Roblox Animate IDs)
AnimationRegistry.VerifiedRobloxR15 = {
    Idle1 = "http://www.roblox.com/asset/?id=507766388",
    Idle2 = "http://www.roblox.com/asset/?id=507766666",
    Walk = "http://www.roblox.com/asset/?id=507777826",
    Run = "http://www.roblox.com/asset/?id=507767714",
    Jump = "http://www.roblox.com/asset/?id=507765000",
    Fall = "http://www.roblox.com/asset/?id=507767968",
    Climb = "http://www.roblox.com/asset/?id=507765644",
    Swim = "http://www.roblox.com/asset/?id=507784897",
    SwimIdle = "http://www.roblox.com/asset/?id=507785072",
    Sit = "http://www.roblox.com/asset/?id=2506281703",
    Wave = "http://www.roblox.com/asset/?id=507770239",
    Point = "http://www.roblox.com/asset/?id=507770453",
    Cheer = "http://www.roblox.com/asset/?id=507770677",
    Laugh = "http://www.roblox.com/asset/?id=507770818",
}

-- Facial & Body Expression Presets (Drives rig face overlays + head/shoulder micro-poses)
AnimationRegistry.Expressions = {
    Happy = {
        EyeColorBoost = 1.1, BrowTilt = -6, EyeSquint = 0.25, BlushAlpha = 0.25, SmileCurve = 1.0,
        ClipId = "Expr_Happy",
    },
    Sad = {
        EyeColorBoost = 0.85, BrowTilt = 14, EyeSquint = 0.15, BlushAlpha = 0.05, SmileCurve = -0.6,
        ClipId = "Expr_Sad",
    },
    Surprised = {
        EyeColorBoost = 1.2, BrowTilt = -14, EyeSquint = -0.2, BlushAlpha = 0.2, SmileCurve = 0.1,
        ClipId = "Expr_Surprised",
    },
    Embarrassed = {
        EyeColorBoost = 1.05, BrowTilt = 10, EyeSquint = 0.3, BlushAlpha = 0.72, SmileCurve = 0.4,
        ClipId = "Expr_Embarrassed",
    },
    Thinking = {
        EyeColorBoost = 1.0, BrowTilt = 6, EyeSquint = 0.1, BlushAlpha = 0.0, SmileCurve = 0.0,
        ClipId = "Expr_Thinking",
    },
    Confused = {
        EyeColorBoost = 1.0, BrowTilt = 12, EyeSquint = 0.05, BlushAlpha = 0.1, SmileCurve = -0.2,
        ClipId = "Expr_Confused",
    },
    Excited = {
        EyeColorBoost = 1.25, BrowTilt = -10, EyeSquint = 0.2, BlushAlpha = 0.45, SmileCurve = 1.2,
        ClipId = "Expr_Excited",
    },
    Emotional = {
        EyeColorBoost = 1.3, BrowTilt = 11, EyeSquint = 0.22, BlushAlpha = 0.5, SmileCurve = 0.65,
        ClipId = "Expr_Emotional",
    },
}

-- 10 Synchronized Two-Character Interaction Choreography Definitions
AnimationRegistry.SyncedInteractions = {
    HoldHands = {
        Id = "HoldHands",
        Label = "Hold Hands",
        PlayerClip = "Sync_HoldHands_Player",
        HatsukiClip = "Sync_HoldHands_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.85, 0, 0) * CFrame.Angles(0, math.rad(10), 0),
        Duration = 6.0,
        Looped = true,
        Expression = "Embarrassed",
    },
    Hug = {
        Id = "Hug",
        Label = "Warm Hug",
        PlayerClip = "Sync_Hug_Player",
        HatsukiClip = "Sync_Hug_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(0, 0, -1.35) * CFrame.Angles(0, math.rad(180), 0),
        Duration = 4.5,
        Looped = false,
        Expression = "Emotional",
    },
    WalkTogether = {
        Id = "WalkTogether",
        Label = "Walk Side by Side",
        PlayerClip = "Sync_WalkTogether_Player",
        HatsukiClip = "Sync_WalkTogether_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(2.2, 0, 0.15),
        Duration = 8.0,
        Looped = true,
        Expression = "Happy",
    },
    SitTogether = {
        Id = "SitTogether",
        Label = "Sit Together",
        PlayerClip = "Sync_SitTogether_Player",
        HatsukiClip = "Sync_SitTogether_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.9, 0, 0) * CFrame.Angles(0, math.rad(8), 0),
        Duration = 8.0,
        Looped = true,
        Expression = "Happy",
    },
    ReadLetterTogether = {
        Id = "ReadLetterTogether",
        Label = "Read Letter Together",
        PlayerClip = "Sync_ReadLetter_Player",
        HatsukiClip = "Sync_ReadLetter_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.55, 0, -0.25) * CFrame.Angles(0, math.rad(22), 0),
        Duration = 8.0,
        Looped = true,
        Expression = "Emotional",
    },
    LookAtSky = {
        Id = "LookAtSky",
        Label = "Gaze at the Stars",
        PlayerClip = "Sync_LookAtSky_Player",
        HatsukiClip = "Sync_LookAtSky_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.95, 0, 0) * CFrame.Angles(0, math.rad(6), 0),
        Duration = 6.5,
        Looped = true,
        Expression = "Emotional",
    },
    WatchFireworks = {
        Id = "WatchFireworks",
        Label = "Watch Fireworks",
        PlayerClip = "Sync_WatchFireworks_Player",
        HatsukiClip = "Sync_WatchFireworks_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(2.0, 0, 0) * CFrame.Angles(0, math.rad(8), 0),
        Duration = 7.5,
        Looped = false,
        Expression = "Excited",
    },
    ShareObject = {
        Id = "ShareObject",
        Label = "Share Purple Tulip",
        PlayerClip = "Sync_ShareObject_Player",
        HatsukiClip = "Sync_ShareObject_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(0, 0, -2.4) * CFrame.Angles(0, math.rad(180), 0),
        Duration = 4.0,
        Looped = false,
        Expression = "Happy",
    },
    TakePhoto = {
        Id = "TakePhoto",
        Label = "Pose for Photograph",
        PlayerClip = "Sync_TakePhoto_Player",
        HatsukiClip = "Sync_TakePhoto_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.75, 0, -0.2) * CFrame.Angles(0, math.rad(16), 0),
        Duration = 5.0,
        Looped = true,
        Expression = "Excited",
    },
    WatchSunset = {
        Id = "WatchSunset",
        Label = "Watch Horizon Sunset",
        PlayerClip = "Sync_WatchSunset_Player",
        HatsukiClip = "Sync_WatchSunset_Hatsuki",
        HatsukiRelativeCFrame = CFrame.new(1.85, 0, 0) * CFrame.Angles(0, math.rad(6), 0),
        Duration = 7.5,
        Looped = true,
        Expression = "Emotional",
    },
}

-- ALL 42 FULL R15 KEYFRAME SEQUENCES (Used both by build_asteria_rbxlx.py to emit real KeyframeSequence XML
-- AND by AnimationController.lua for real-time Motor6D pose blending!)
AnimationRegistry.Clips = {
    -- ==========================
    -- A. PLAYER LOCOMOTION (11)
    -- ==========================
    Player_Idle_Breath = {
        Id = "Player_Idle_Breath", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Idle, Looped = true, Duration = 3.2,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Idle1, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0), RotDeg = Vector3.new(0, 3, 0) }, UpperTorso = { RotDeg = Vector3.new(-2, -2, 0) }, Head = { RotDeg = Vector3.new(2, -3, 0) }, LeftUpperArm = { RotDeg = Vector3.new(4, 0, -7) }, RightUpperArm = { RotDeg = Vector3.new(-3, 0, 7) }, LeftLowerArm = { RotDeg = Vector3.new(14, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(16, 0, 0) } } },
            { Time = 1.6, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.06, 0), RotDeg = Vector3.new(0, -3, 0) }, UpperTorso = { RotDeg = Vector3.new(3, 2, 0) }, Head = { RotDeg = Vector3.new(-2, 3, 2) }, LeftUpperArm = { RotDeg = Vector3.new(-2, 0, -10) }, RightUpperArm = { RotDeg = Vector3.new(3, 0, 10) }, LeftLowerArm = { RotDeg = Vector3.new(18, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(12, 0, 0) } } },
            { Time = 3.2, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0), RotDeg = Vector3.new(0, 3, 0) }, UpperTorso = { RotDeg = Vector3.new(-2, -2, 0) }, Head = { RotDeg = Vector3.new(2, -3, 0) }, LeftUpperArm = { RotDeg = Vector3.new(4, 0, -7) }, RightUpperArm = { RotDeg = Vector3.new(-3, 0, 7) }, LeftLowerArm = { RotDeg = Vector3.new(14, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(16, 0, 0) } } },
        },
    },
    Player_Idle_Look = {
        Id = "Player_Idle_Look", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Idle, Looped = false, Duration = 3.6,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Idle2, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) }, Head = { RotDeg = Vector3.new(0, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
            { Time = 1.1, Poses = { UpperTorso = { RotDeg = Vector3.new(4, 14, 0) }, Head = { RotDeg = Vector3.new(8, 26, 4) }, RightUpperArm = { RotDeg = Vector3.new(28, 10, 12) }, RightLowerArm = { RotDeg = Vector3.new(45, 0, 0) } } },
            { Time = 2.4, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -14, 0) }, Head = { RotDeg = Vector3.new(10, -24, -4) }, RightUpperArm = { RotDeg = Vector3.new(8, 0, 10) }, RightLowerArm = { RotDeg = Vector3.new(16, 0, 0) } } },
            { Time = 3.6, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) }, Head = { RotDeg = Vector3.new(0, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
        },
    },
    Player_Walk = {
        Id = "Player_Walk", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.96,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Walk, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-3, 5, 0) }, UpperTorso = { RotDeg = Vector3.new(-4, -6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(28, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-14, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-26, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-28, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-22, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(24, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(18, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(22, 0, 0) } } },
            { Time = 0.24, Poses = { LowerTorso = { Pos = Vector3.new(0, -0.04, 0), RotDeg = Vector3.new(-3, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(4, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(4, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-38, 0, 0) } } },
            { Time = 0.48, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-3, -5, 0) }, UpperTorso = { RotDeg = Vector3.new(-4, 6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(-26, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-28, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(28, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-14, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(24, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(-22, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(22, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(18, 0, 0) } } },
            { Time = 0.72, Poses = { LowerTorso = { Pos = Vector3.new(0, -0.04, 0), RotDeg = Vector3.new(-3, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(4, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-38, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(4, 0, 0) } } },
            { Time = 0.96, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-3, 5, 0) }, UpperTorso = { RotDeg = Vector3.new(-4, -6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(28, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-14, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-26, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-28, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-22, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(24, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(18, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(22, 0, 0) } } },
        },
    },
    Player_Run = {
        Id = "Player_Run", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.68,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Run, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, 8, 0) }, UpperTorso = { RotDeg = Vector3.new(-12, -10, 0) }, Head = { RotDeg = Vector3.new(14, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(48, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-24, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-42, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-44, 0, -10) }, RightUpperArm = { RotDeg = Vector3.new(46, 0, 10) }, LeftLowerArm = { RotDeg = Vector3.new(58, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(62, 0, 0) } } },
            { Time = 0.34, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, -8, 0) }, UpperTorso = { RotDeg = Vector3.new(-12, 10, 0) }, Head = { RotDeg = Vector3.new(14, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(-42, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-52, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(48, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-24, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(46, 0, -10) }, RightUpperArm = { RotDeg = Vector3.new(-44, 0, 10) }, LeftLowerArm = { RotDeg = Vector3.new(62, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(58, 0, 0) } } },
            { Time = 0.68, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, 8, 0) }, UpperTorso = { RotDeg = Vector3.new(-12, -10, 0) }, Head = { RotDeg = Vector3.new(14, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(48, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-24, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-42, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-44, 0, -10) }, RightUpperArm = { RotDeg = Vector3.new(46, 0, 10) }, LeftLowerArm = { RotDeg = Vector3.new(58, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(62, 0, 0) } } },
        },
    },
    Player_Sprint = {
        Id = "Player_Sprint", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.52,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Run, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.14, 0), RotDeg = Vector3.new(-18, 10, 0) }, UpperTorso = { RotDeg = Vector3.new(-18, -12, 0) }, Head = { RotDeg = Vector3.new(22, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(62, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-30, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-56, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-68, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-58, 0, -14) }, RightUpperArm = { RotDeg = Vector3.new(56, 0, 14) }, LeftLowerArm = { RotDeg = Vector3.new(74, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(74, 0, 0) } } },
            { Time = 0.26, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.14, 0), RotDeg = Vector3.new(-18, -10, 0) }, UpperTorso = { RotDeg = Vector3.new(-18, 12, 0) }, Head = { RotDeg = Vector3.new(22, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(-56, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-68, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(62, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-30, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(56, 0, -14) }, RightUpperArm = { RotDeg = Vector3.new(-58, 0, 14) }, LeftLowerArm = { RotDeg = Vector3.new(74, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(74, 0, 0) } } },
            { Time = 0.52, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.14, 0), RotDeg = Vector3.new(-18, 10, 0) }, UpperTorso = { RotDeg = Vector3.new(-18, -12, 0) }, Head = { RotDeg = Vector3.new(22, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(62, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-30, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-56, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-68, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-58, 0, -14) }, RightUpperArm = { RotDeg = Vector3.new(56, 0, 14) }, LeftLowerArm = { RotDeg = Vector3.new(74, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(74, 0, 0) } } },
        },
    },
    Player_Jump = {
        Id = "Player_Jump", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 0.55,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Jump, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -0.15, 0) }, UpperTorso = { RotDeg = Vector3.new(6, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(35, 0, -18) }, RightUpperArm = { RotDeg = Vector3.new(35, 0, 18) }, LeftUpperLeg = { RotDeg = Vector3.new(24, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
            { Time = 0.25, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.2, 0) }, UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(125, 0, -24) }, RightUpperArm = { RotDeg = Vector3.new(125, 0, 24) }, LeftUpperLeg = { RotDeg = Vector3.new(38, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-42, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-16, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-22, 0, 0) } } },
            { Time = 0.55, Poses = { UpperTorso = { RotDeg = Vector3.new(4, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(95, 0, -32) }, RightUpperArm = { RotDeg = Vector3.new(95, 0, 32) }, LeftUpperLeg = { RotDeg = Vector3.new(22, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-12, 0, 0) } } },
        },
    },
    Player_Fall = {
        Id = "Player_Fall", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.9,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Fall, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(105, 0, -36) }, RightUpperArm = { RotDeg = Vector3.new(105, 0, 36) }, LeftUpperLeg = { RotDeg = Vector3.new(20, 0, -6) }, LeftLowerLeg = { RotDeg = Vector3.new(-35, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-8, 0, 6) }, RightLowerLeg = { RotDeg = Vector3.new(-24, 0, 0) } } },
            { Time = 0.45, Poses = { UpperTorso = { RotDeg = Vector3.new(-2, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(118, 0, -42) }, RightUpperArm = { RotDeg = Vector3.new(118, 0, 42) }, LeftUpperLeg = { RotDeg = Vector3.new(12, 0, -8) }, LeftLowerLeg = { RotDeg = Vector3.new(-28, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(4, 0, 8) }, RightLowerLeg = { RotDeg = Vector3.new(-32, 0, 0) } } },
            { Time = 0.9, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(105, 0, -36) }, RightUpperArm = { RotDeg = Vector3.new(105, 0, 36) }, LeftUpperLeg = { RotDeg = Vector3.new(20, 0, -6) }, LeftLowerLeg = { RotDeg = Vector3.new(-35, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-8, 0, 6) }, RightLowerLeg = { RotDeg = Vector3.new(-24, 0, 0) } } },
        },
    },
    Player_Land = {
        Id = "Player_Land", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 0.42,
        VerifiedCatalogFallbackId = nil, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, -0.55, 0) }, UpperTorso = { RotDeg = Vector3.new(-22, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(44, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(40, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-58, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(28, 0, -24) }, RightUpperArm = { RotDeg = Vector3.new(28, 0, 24) } } },
            { Time = 0.42, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0) }, UpperTorso = { RotDeg = Vector3.new(0, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(0, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(0, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(0, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(0, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(0, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(0, 0, 6) } } },
        },
    },
    Player_Swim = {
        Id = "Player_Swim", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 1.2,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Swim, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { LowerTorso = { RotDeg = Vector3.new(-68, 0, 0) }, Head = { RotDeg = Vector3.new(52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(140, 0, -20) }, RightUpperArm = { RotDeg = Vector3.new(25, 0, 35) }, LeftUpperLeg = { RotDeg = Vector3.new(18, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
            { Time = 0.6, Poses = { LowerTorso = { RotDeg = Vector3.new(-68, 0, 0) }, Head = { RotDeg = Vector3.new(52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(25, 0, -35) }, RightUpperArm = { RotDeg = Vector3.new(140, 0, 20) }, LeftUpperLeg = { RotDeg = Vector3.new(-18, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(18, 0, 0) } } },
            { Time = 1.2, Poses = { LowerTorso = { RotDeg = Vector3.new(-68, 0, 0) }, Head = { RotDeg = Vector3.new(52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(140, 0, -20) }, RightUpperArm = { RotDeg = Vector3.new(25, 0, 35) }, LeftUpperLeg = { RotDeg = Vector3.new(18, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
        },
    },
    Player_Climb = {
        Id = "Player_Climb", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.85,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Climb, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.00, Poses = { LeftUpperArm = { RotDeg = Vector3.new(135, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(55, 0, 8) }, LeftUpperLeg = { RotDeg = Vector3.new(15, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(55, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-55, 0, 0) } } },
            { Time = 0.42, Poses = { LeftUpperArm = { RotDeg = Vector3.new(55, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(135, 0, 8) }, LeftUpperLeg = { RotDeg = Vector3.new(55, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-55, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(15, 0, 0) } } },
            { Time = 0.85, Poses = { LeftUpperArm = { RotDeg = Vector3.new(135, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(55, 0, 8) }, LeftUpperLeg = { RotDeg = Vector3.new(15, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(55, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-55, 0, 0) } } },
        },
    },
    Player_Sit = {
        Id = "Player_Sit", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 3.0,
        VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Sit, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, UpperTorso = { RotDeg = Vector3.new(4, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(22, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(32, 0, 12) }, RightLowerArm = { RotDeg = Vector3.new(32, 0, -12) } } },
            { Time = 1.5, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.08, 0) }, UpperTorso = { RotDeg = Vector3.new(7, 2, 0) }, Head = { RotDeg = Vector3.new(4, -4, 2) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-74, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-82, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(22, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(32, 0, 12) }, RightLowerArm = { RotDeg = Vector3.new(32, 0, -12) } } },
            { Time = 3.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, UpperTorso = { RotDeg = Vector3.new(4, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(22, 0, 6) }, LeftLowerArm = { RotDeg = Vector3.new(32, 0, 12) }, RightLowerArm = { RotDeg = Vector3.new(32, 0, -12) } } },
        },
    },
    Player_Sleep = {
        Id = "Player_Sleep", Category = "PlayerLocomotion", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 4.0,
        VerifiedCatalogFallbackId = nil, PublishedCloudAssetId = "",
        Keyframes = {
            { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.45, 0), RotDeg = Vector3.new(88, 0, 8) }, Head = { RotDeg = Vector3.new(6, 18, 0) }, LeftUpperArm = { RotDeg = Vector3.new(32, 0, 18) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(18, 0, -12) }, RightLowerArm = { RotDeg = Vector3.new(45, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(14, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
            { Time = 2.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.42, 0), RotDeg = Vector3.new(88, 0, 8) }, UpperTorso = { RotDeg = Vector3.new(3, 0, 0) }, Head = { RotDeg = Vector3.new(8, 20, 0) }, LeftUpperArm = { RotDeg = Vector3.new(32, 0, 18) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(18, 0, -12) }, RightLowerArm = { RotDeg = Vector3.new(45, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(14, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
            { Time = 4.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.45, 0), RotDeg = Vector3.new(88, 0, 8) }, Head = { RotDeg = Vector3.new(6, 18, 0) }, LeftUpperArm = { RotDeg = Vector3.new(32, 0, 18) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(18, 0, -12) }, RightLowerArm = { RotDeg = Vector3.new(45, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(14, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-18, 0, 0) } } },
        },
    },

    -- ==========================
    -- B. EXPRESSIONS (8)
    -- ==========================
    Expr_Happy = { Id = "Expr_Happy", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.5, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 0) }, Head = { RotDeg = Vector3.new(6, 0, 7) }, LeftUpperArm = { RotDeg = Vector3.new(25, 0, -14) }, RightUpperArm = { RotDeg = Vector3.new(25, 0, 14) } } },
        { Time = 1.6, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Sad = { Id = "Expr_Sad", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(-8, 0, 0) }, Head = { RotDeg = Vector3.new(-16, -6, 0) }, LeftUpperArm = { RotDeg = Vector3.new(8, 0, -3) }, RightUpperArm = { RotDeg = Vector3.new(8, 0, 3) } } },
        { Time = 2.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Surprised = { Id = "Expr_Surprised", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.25, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.14, 0) }, UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, Head = { RotDeg = Vector3.new(8, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(52, 0, -28) }, RightUpperArm = { RotDeg = Vector3.new(52, 0, 28) }, LeftLowerArm = { RotDeg = Vector3.new(65, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(65, 0, 0) } } },
        { Time = 1.4, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Embarrassed = { Id = "Expr_Embarrassed", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.6, Poses = { UpperTorso = { RotDeg = Vector3.new(-4, 12, 0) }, Head = { RotDeg = Vector3.new(-10, -16, 6) }, RightUpperArm = { RotDeg = Vector3.new(58, -14, 6) }, RightLowerArm = { RotDeg = Vector3.new(88, 0, 0) } } },
        { Time = 2.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Thinking = { Id = "Expr_Thinking", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.7, Poses = { UpperTorso = { RotDeg = Vector3.new(3, -6, 0) }, Head = { RotDeg = Vector3.new(6, 8, -7) }, RightUpperArm = { RotDeg = Vector3.new(54, -18, 4) }, RightLowerArm = { RotDeg = Vector3.new(95, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(18, 15, 12) }, LeftLowerArm = { RotDeg = Vector3.new(72, 0, 0) } } },
        { Time = 2.2, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Confused = { Id = "Expr_Confused", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.8, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.6, Poses = { Head = { RotDeg = Vector3.new(3, 5, 16) }, LeftUpperArm = { RotDeg = Vector3.new(28, 0, -24) }, RightUpperArm = { RotDeg = Vector3.new(28, 0, 24) }, LeftLowerArm = { RotDeg = Vector3.new(45, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(45, 0, 0) } } },
        { Time = 1.8, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Excited = { Id = "Expr_Excited", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.5, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Cheer, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0) } } },
        { Time = 0.35, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.28, 0) }, UpperTorso = { RotDeg = Vector3.new(8, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(142, 0, -22) }, RightUpperArm = { RotDeg = Vector3.new(142, 0, 22) } } },
        { Time = 0.75, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(95, 0, -16) }, RightUpperArm = { RotDeg = Vector3.new(95, 0, 16) } } },
        { Time = 1.1, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.22, 0) }, LeftUpperArm = { RotDeg = Vector3.new(145, 0, -24) }, RightUpperArm = { RotDeg = Vector3.new(145, 0, 24) } } },
        { Time = 1.5, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0) } } },
    } },
    Expr_Emotional = { Id = "Expr_Emotional", Category = "Expression", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(4, 0, 0) }, Head = { RotDeg = Vector3.new(6, 0, 4) }, LeftUpperArm = { RotDeg = Vector3.new(46, 22, 12) }, LeftLowerArm = { RotDeg = Vector3.new(88, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(46, -22, -12) }, RightLowerArm = { RotDeg = Vector3.new(88, 0, 0) } } },
        { Time = 2.4, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },

    -- ==========================
    -- C. HATSUKI DEDICATED LIBRARY (13)
    -- ==========================
    Hatsuki_Idle = { Id = "Hatsuki_Idle", Category = "Hatsuki", Priority = Enum.AnimationPriority.Idle, Looped = true, Duration = 3.4, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Idle1, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0), RotDeg = Vector3.new(0, 4, 2) }, UpperTorso = { RotDeg = Vector3.new(2, -4, -2) }, Head = { RotDeg = Vector3.new(3, 0, 3) }, LeftUpperArm = { RotDeg = Vector3.new(16, 12, 6) }, LeftLowerArm = { RotDeg = Vector3.new(36, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(16, -12, -6) }, RightLowerArm = { RotDeg = Vector3.new(36, 0, 0) } } },
        { Time = 1.7, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.06, 0), RotDeg = Vector3.new(0, -4, -2) }, UpperTorso = { RotDeg = Vector3.new(5, 4, 2) }, Head = { RotDeg = Vector3.new(1, 3, -3) }, LeftUpperArm = { RotDeg = Vector3.new(18, 12, 4) }, LeftLowerArm = { RotDeg = Vector3.new(40, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(18, -12, -4) }, RightLowerArm = { RotDeg = Vector3.new(40, 0, 0) } } },
        { Time = 3.4, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0), RotDeg = Vector3.new(0, 4, 2) }, UpperTorso = { RotDeg = Vector3.new(2, -4, -2) }, Head = { RotDeg = Vector3.new(3, 0, 3) }, LeftUpperArm = { RotDeg = Vector3.new(16, 12, 6) }, LeftLowerArm = { RotDeg = Vector3.new(36, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(16, -12, -6) }, RightLowerArm = { RotDeg = Vector3.new(36, 0, 0) } } },
    } },
    Hatsuki_Walk = { Id = "Hatsuki_Walk", Category = "Hatsuki", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.92, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Walk, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-2, 6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(26, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-24, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-26, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-20, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(22, 0, 8) }, LeftLowerArm = { RotDeg = Vector3.new(24, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(24, 0, 0) } } },
        { Time = 0.46, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-2, -6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(-24, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-26, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(26, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(-20, 0, 8) }, LeftLowerArm = { RotDeg = Vector3.new(24, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(24, 0, 0) } } },
        { Time = 0.92, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.05, 0), RotDeg = Vector3.new(-2, 6, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(26, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-24, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-26, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-20, 0, -8) }, RightUpperArm = { RotDeg = Vector3.new(22, 0, 8) }, LeftLowerArm = { RotDeg = Vector3.new(24, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(24, 0, 0) } } },
    } },
    Hatsuki_Run = { Id = "Hatsuki_Run", Category = "Hatsuki", Priority = Enum.AnimationPriority.Movement, Looped = true, Duration = 0.64, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Run, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.00, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, 8, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(45, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-40, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-48, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-38, 0, -12) }, RightUpperArm = { RotDeg = Vector3.new(42, 0, 12) }, LeftLowerArm = { RotDeg = Vector3.new(55, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(55, 0, 0) } } },
        { Time = 0.32, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, -8, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(-40, 0, 0) }, LeftLowerLeg = { RotDeg = Vector3.new(-48, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(45, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(42, 0, -12) }, RightUpperArm = { RotDeg = Vector3.new(-38, 0, 12) }, LeftLowerArm = { RotDeg = Vector3.new(55, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(55, 0, 0) } } },
        { Time = 0.64, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.1, 0), RotDeg = Vector3.new(-10, 8, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(45, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(-40, 0, 0) }, RightLowerLeg = { RotDeg = Vector3.new(-48, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(-38, 0, -12) }, RightUpperArm = { RotDeg = Vector3.new(42, 0, 12) }, LeftLowerArm = { RotDeg = Vector3.new(55, 0, 0) }, RightLowerArm = { RotDeg = Vector3.new(55, 0, 0) } } },
    } },
    Hatsuki_Talk = { Id = "Hatsuki_Talk", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 2.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(3, 5, 0) }, Head = { RotDeg = Vector3.new(4, -4, 3) }, RightUpperArm = { RotDeg = Vector3.new(36, -8, 10) }, RightLowerArm = { RotDeg = Vector3.new(52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 6, -8) }, LeftLowerArm = { RotDeg = Vector3.new(38, 0, 0) } } },
        { Time = 1.2, Poses = { UpperTorso = { RotDeg = Vector3.new(5, -5, 0) }, Head = { RotDeg = Vector3.new(2, 5, -3) }, RightUpperArm = { RotDeg = Vector3.new(26, -4, 14) }, RightLowerArm = { RotDeg = Vector3.new(40, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(38, 8, -12) }, LeftLowerArm = { RotDeg = Vector3.new(54, 0, 0) } } },
        { Time = 2.4, Poses = { UpperTorso = { RotDeg = Vector3.new(3, 5, 0) }, Head = { RotDeg = Vector3.new(4, -4, 3) }, RightUpperArm = { RotDeg = Vector3.new(36, -8, 10) }, RightLowerArm = { RotDeg = Vector3.new(52, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(22, 6, -8) }, LeftLowerArm = { RotDeg = Vector3.new(38, 0, 0) } } },
    } },
    Hatsuki_LookAround = { Id = "Hatsuki_LookAround", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.8, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.9, Poses = { UpperTorso = { RotDeg = Vector3.new(4, 18, 0) }, Head = { RotDeg = Vector3.new(12, 28, 4) }, RightUpperArm = { RotDeg = Vector3.new(72, -12, 10) }, RightLowerArm = { RotDeg = Vector3.new(82, 0, 0) } } },
        { Time = 1.9, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -18, 0) }, Head = { RotDeg = Vector3.new(10, -26, -4) }, RightUpperArm = { RotDeg = Vector3.new(16, 0, 8) }, RightLowerArm = { RotDeg = Vector3.new(25, 0, 0) } } },
        { Time = 2.8, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Hatsuki_LookAtPlayer = { Id = "Hatsuki_LookAtPlayer", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 0) }, Head = { RotDeg = Vector3.new(6, 0, 6) }, LeftUpperArm = { RotDeg = Vector3.new(32, 18, 8) }, LeftLowerArm = { RotDeg = Vector3.new(75, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(32, -18, -8) }, RightLowerArm = { RotDeg = Vector3.new(75, 0, 0) } } },
        { Time = 2.0, Poses = { Head = { RotDeg = Vector3.new(3, 0, 3) } } },
    } },
    Hatsuki_Wave = { Id = "Hatsuki_Wave", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.8, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Wave, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
        { Time = 0.4, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -6, 3) }, Head = { RotDeg = Vector3.new(5, 0, 6) }, RightUpperArm = { RotDeg = Vector3.new(138, 0, 22) }, RightLowerArm = { RotDeg = Vector3.new(25, 0, -18) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -6, 3) }, Head = { RotDeg = Vector3.new(5, 0, 6) }, RightUpperArm = { RotDeg = Vector3.new(138, 0, -12) }, RightLowerArm = { RotDeg = Vector3.new(25, 0, 22) } } },
        { Time = 1.2, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -6, 3) }, Head = { RotDeg = Vector3.new(5, 0, 6) }, RightUpperArm = { RotDeg = Vector3.new(138, 0, 22) }, RightLowerArm = { RotDeg = Vector3.new(25, 0, -18) } } },
        { Time = 1.8, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
    } },
    Hatsuki_Sit = { Id = "Hatsuki_Sit", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 3.0, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Sit, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -4) }, LeftLowerLeg = { RotDeg = Vector3.new(-76, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 4) }, RightLowerLeg = { RotDeg = Vector3.new(-76, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(24, 0, -4) }, RightUpperArm = { RotDeg = Vector3.new(24, 0, 4) } } },
        { Time = 3.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -4) }, LeftLowerLeg = { RotDeg = Vector3.new(-76, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 4) }, RightLowerLeg = { RotDeg = Vector3.new(-76, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(24, 0, -4) }, RightUpperArm = { RotDeg = Vector3.new(24, 0, 4) } } },
    } },
    Hatsuki_Read = { Id = "Hatsuki_Read", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 2.8, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(-14, -4, 0) }, LeftUpperArm = { RotDeg = Vector3.new(48, 18, 6) }, LeftLowerArm = { RotDeg = Vector3.new(64, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(48, -18, -6) }, RightLowerArm = { RotDeg = Vector3.new(64, 0, 0) } } },
        { Time = 1.4, Poses = { Head = { RotDeg = Vector3.new(-12, 5, 2) }, LeftUpperArm = { RotDeg = Vector3.new(48, 18, 6) }, LeftLowerArm = { RotDeg = Vector3.new(64, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(56, -12, -4) }, RightLowerArm = { RotDeg = Vector3.new(74, 0, 0) } } },
        { Time = 2.8, Poses = { Head = { RotDeg = Vector3.new(-14, -4, 0) }, LeftUpperArm = { RotDeg = Vector3.new(48, 18, 6) }, LeftLowerArm = { RotDeg = Vector3.new(64, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(48, -18, -6) }, RightLowerArm = { RotDeg = Vector3.new(64, 0, 0) } } },
    } },
    Hatsuki_Gesture = { Id = "Hatsuki_Gesture", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.8, VerifiedCatalogFallbackId = AnimationRegistry.VerifiedRobloxR15.Point, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
        { Time = 0.6, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -12, 0) }, Head = { RotDeg = Vector3.new(6, -8, 0) }, RightUpperArm = { RotDeg = Vector3.new(82, -10, 12) }, RightLowerArm = { RotDeg = Vector3.new(14, 0, 0) } } },
        { Time = 1.8, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
    } },
    Hatsuki_GiveObject = { Id = "Hatsuki_GiveObject", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 0, 0) }, Head = { RotDeg = Vector3.new(4, 0, 4) }, LeftUpperArm = { RotDeg = Vector3.new(64, 16, 6) }, LeftLowerArm = { RotDeg = Vector3.new(38, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(64, -16, -6) }, RightLowerArm = { RotDeg = Vector3.new(38, 0, 0) } } },
        { Time = 2.2, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Hatsuki_Emotional = { Id = "Hatsuki_Emotional", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 2.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
        { Time = 0.8, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 0) }, Head = { RotDeg = Vector3.new(7, 0, 5) }, LeftUpperArm = { RotDeg = Vector3.new(48, 22, 12) }, LeftLowerArm = { RotDeg = Vector3.new(90, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(48, -22, -12) }, RightLowerArm = { RotDeg = Vector3.new(90, 0, 0) } } },
        { Time = 2.4, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },
    Hatsuki_TurnAround = { Id = "Hatsuki_TurnAround", Category = "Hatsuki", Priority = Enum.AnimationPriority.Action, Looped = false, Duration = 1.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { RotDeg = Vector3.new(0, 90, 0) }, Head = { RotDeg = Vector3.new(0, 45, 0) } } },
        { Time = 0.6, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.08, 0), RotDeg = Vector3.new(0, 20, 0) }, RightUpperArm = { RotDeg = Vector3.new(24, 0, 18) }, LeftUpperArm = { RotDeg = Vector3.new(24, 0, -18) } } },
        { Time = 1.2, Poses = { LowerTorso = { RotDeg = Vector3.new(0, 0, 0) }, Head = { RotDeg = Vector3.new(0, 0, 0) } } },
    } },

    -- ==========================
    -- D. SYNCHRONIZED PAIR ANIMATIONS (10 PAIRS = 10 CLIPS + MIRRORED PAIRS)
    -- ==========================
    Sync_HoldHands_Player = { Id = "Sync_HoldHands_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(3, -18, 3) }, RightUpperArm = { RotDeg = Vector3.new(12, 0, 26) }, RightLowerArm = { RotDeg = Vector3.new(18, 0, 8) } } },
        { Time = 1.5, Poses = { Head = { RotDeg = Vector3.new(5, -22, 4) }, RightUpperArm = { RotDeg = Vector3.new(18, 0, 28) }, RightLowerArm = { RotDeg = Vector3.new(22, 0, 8) } } },
        { Time = 3.0, Poses = { Head = { RotDeg = Vector3.new(3, -18, 3) }, RightUpperArm = { RotDeg = Vector3.new(12, 0, 26) }, RightLowerArm = { RotDeg = Vector3.new(18, 0, 8) } } },
    } },
    Sync_HoldHands_Hatsuki = { Id = "Sync_HoldHands_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(4, 18, -4) }, LeftUpperArm = { RotDeg = Vector3.new(12, 0, -26) }, LeftLowerArm = { RotDeg = Vector3.new(18, 0, -8) } } },
        { Time = 1.5, Poses = { Head = { RotDeg = Vector3.new(6, 22, -5) }, LeftUpperArm = { RotDeg = Vector3.new(18, 0, -28) }, LeftLowerArm = { RotDeg = Vector3.new(22, 0, -8) } } },
        { Time = 3.0, Poses = { Head = { RotDeg = Vector3.new(4, 18, -4) }, LeftUpperArm = { RotDeg = Vector3.new(12, 0, -26) }, LeftLowerArm = { RotDeg = Vector3.new(18, 0, -8) } } },
    } },
    Sync_Hug_Player = { Id = "Sync_Hug_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action3, Looped = false, Duration = 4.5, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LeftUpperArm = { RotDeg = Vector3.new(40, 0, -20) }, RightUpperArm = { RotDeg = Vector3.new(40, 0, 20) } } },
        { Time = 0.9, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 0, 2) }, Head = { RotDeg = Vector3.new(-4, 16, 6) }, LeftUpperArm = { RotDeg = Vector3.new(72, 24, 14) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(66, -24, -14) }, RightLowerArm = { RotDeg = Vector3.new(68, 0, 0) } } },
        { Time = 3.6, Poses = { UpperTorso = { RotDeg = Vector3.new(-5, 0, -2) }, Head = { RotDeg = Vector3.new(-4, 16, 6) }, LeftUpperArm = { RotDeg = Vector3.new(72, 24, 14) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(66, -24, -14) }, RightLowerArm = { RotDeg = Vector3.new(68, 0, 0) } } },
        { Time = 4.5, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(0, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(0, 0, 6) } } },
    } },
    Sync_Hug_Hatsuki = { Id = "Sync_Hug_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action3, Looped = false, Duration = 4.5, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LeftUpperArm = { RotDeg = Vector3.new(40, 0, -20) }, RightUpperArm = { RotDeg = Vector3.new(40, 0, 20) } } },
        { Time = 0.9, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 0, -2) }, Head = { RotDeg = Vector3.new(-4, 16, -6) }, LeftUpperArm = { RotDeg = Vector3.new(66, 24, 14) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(72, -24, -14) }, RightLowerArm = { RotDeg = Vector3.new(68, 0, 0) } } },
        { Time = 3.6, Poses = { UpperTorso = { RotDeg = Vector3.new(-5, 0, 2) }, Head = { RotDeg = Vector3.new(-4, 16, -6) }, LeftUpperArm = { RotDeg = Vector3.new(66, 24, 14) }, LeftLowerArm = { RotDeg = Vector3.new(68, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(72, -24, -14) }, RightLowerArm = { RotDeg = Vector3.new(68, 0, 0) } } },
        { Time = 4.5, Poses = { UpperTorso = { RotDeg = Vector3.new(0, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(0, 0, -6) }, RightUpperArm = { RotDeg = Vector3.new(0, 0, 6) } } },
    } },
    Sync_WalkTogether_Player = { Id = "Sync_WalkTogether_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 1.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(2, -12, 0) }, RightUpperArm = { RotDeg = Vector3.new(10, 0, 22) } } },
        { Time = 0.8, Poses = { Head = { RotDeg = Vector3.new(4, -8, 2) }, RightUpperArm = { RotDeg = Vector3.new(16, 0, 24) } } },
        { Time = 1.6, Poses = { Head = { RotDeg = Vector3.new(2, -12, 0) }, RightUpperArm = { RotDeg = Vector3.new(10, 0, 22) } } },
    } },
    Sync_WalkTogether_Hatsuki = { Id = "Sync_WalkTogether_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action, Looped = true, Duration = 1.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(3, 14, -2) }, LeftUpperArm = { RotDeg = Vector3.new(10, 0, -22) } } },
        { Time = 0.8, Poses = { Head = { RotDeg = Vector3.new(5, 10, -3) }, LeftUpperArm = { RotDeg = Vector3.new(16, 0, -24) } } },
        { Time = 1.6, Poses = { Head = { RotDeg = Vector3.new(3, 14, -2) }, LeftUpperArm = { RotDeg = Vector3.new(10, 0, -22) } } },
    } },
    Sync_SitTogether_Player = { Id = "Sync_SitTogether_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, Head = { RotDeg = Vector3.new(4, -14, 3) } } },
        { Time = 3.2, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, Head = { RotDeg = Vector3.new(4, -14, 3) } } },
    } },
    Sync_SitTogether_Hatsuki = { Id = "Sync_SitTogether_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, UpperTorso = { RotDeg = Vector3.new(3, 0, 6) }, Head = { RotDeg = Vector3.new(5, 16, 8) } } },
        { Time = 3.2, Poses = { LowerTorso = { Pos = Vector3.new(0, -1.1, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(86, 0, -5) }, LeftLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(86, 0, 5) }, RightLowerLeg = { RotDeg = Vector3.new(-78, 0, 0) }, UpperTorso = { RotDeg = Vector3.new(3, 0, 6) }, Head = { RotDeg = Vector3.new(5, 16, 8) } } },
    } },
    Sync_ReadLetter_Player = { Id = "Sync_ReadLetter_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(-14, -6, 0) }, LeftUpperArm = { RotDeg = Vector3.new(52, 16, 6) }, LeftLowerArm = { RotDeg = Vector3.new(58, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(52, -16, -6) }, RightLowerArm = { RotDeg = Vector3.new(58, 0, 0) } } },
        { Time = 3.0, Poses = { Head = { RotDeg = Vector3.new(-14, -6, 0) }, LeftUpperArm = { RotDeg = Vector3.new(52, 16, 6) }, LeftLowerArm = { RotDeg = Vector3.new(58, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(52, -16, -6) }, RightLowerArm = { RotDeg = Vector3.new(58, 0, 0) } } },
    } },
    Sync_ReadLetter_Hatsuki = { Id = "Sync_ReadLetter_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 12, 4) }, Head = { RotDeg = Vector3.new(-12, 22, 5) }, LeftUpperArm = { RotDeg = Vector3.new(38, 12, -8) }, LeftLowerArm = { RotDeg = Vector3.new(52, 0, 0) } } },
        { Time = 3.0, Poses = { UpperTorso = { RotDeg = Vector3.new(-6, 12, 4) }, Head = { RotDeg = Vector3.new(-12, 22, 5) }, LeftUpperArm = { RotDeg = Vector3.new(38, 12, -8) }, LeftLowerArm = { RotDeg = Vector3.new(52, 0, 0) } } },
    } },
    Sync_LookAtSky_Player = { Id = "Sync_LookAtSky_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, Head = { RotDeg = Vector3.new(26, -6, 0) }, RightUpperArm = { RotDeg = Vector3.new(14, 0, 22) } } },
        { Time = 1.7, Poses = { UpperTorso = { RotDeg = Vector3.new(12, -4, 0) }, Head = { RotDeg = Vector3.new(30, 4, 3) }, RightUpperArm = { RotDeg = Vector3.new(14, 0, 22) } } },
        { Time = 3.4, Poses = { UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, Head = { RotDeg = Vector3.new(26, -6, 0) }, RightUpperArm = { RotDeg = Vector3.new(14, 0, 22) } } },
    } },
    Sync_LookAtSky_Hatsuki = { Id = "Sync_LookAtSky_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.4, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, Head = { RotDeg = Vector3.new(28, 8, -3) }, LeftUpperArm = { RotDeg = Vector3.new(14, 0, -22) }, RightUpperArm = { RotDeg = Vector3.new(96, -8, 12) } } },
        { Time = 1.7, Poses = { UpperTorso = { RotDeg = Vector3.new(12, 4, 0) }, Head = { RotDeg = Vector3.new(30, -2, -2) }, LeftUpperArm = { RotDeg = Vector3.new(14, 0, -22) }, RightUpperArm = { RotDeg = Vector3.new(104, -8, 14) } } },
        { Time = 3.4, Poses = { UpperTorso = { RotDeg = Vector3.new(10, 0, 0) }, Head = { RotDeg = Vector3.new(28, 8, -3) }, LeftUpperArm = { RotDeg = Vector3.new(14, 0, -22) }, RightUpperArm = { RotDeg = Vector3.new(96, -8, 12) } } },
    } },
    Sync_WatchFireworks_Player = { Id = "Sync_WatchFireworks_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = false, Duration = 4.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(22, 0, 0) } } },
        { Time = 1.4, Poses = { UpperTorso = { RotDeg = Vector3.new(10, -8, 0) }, Head = { RotDeg = Vector3.new(28, -12, 0) }, RightUpperArm = { RotDeg = Vector3.new(112, 0, 16) } } },
        { Time = 3.0, Poses = { UpperTorso = { RotDeg = Vector3.new(8, 6, 0) }, Head = { RotDeg = Vector3.new(24, 10, 0) }, LeftUpperArm = { RotDeg = Vector3.new(125, 0, -18) }, RightUpperArm = { RotDeg = Vector3.new(125, 0, 18) } } },
        { Time = 4.0, Poses = { Head = { RotDeg = Vector3.new(18, 0, 0) } } },
    } },
    Sync_WatchFireworks_Hatsuki = { Id = "Sync_WatchFireworks_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = false, Duration = 4.0, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { Head = { RotDeg = Vector3.new(24, 0, 0) } } },
        { Time = 1.2, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.2, 0) }, UpperTorso = { RotDeg = Vector3.new(10, 8, 0) }, Head = { RotDeg = Vector3.new(30, 8, -4) }, LeftUpperArm = { RotDeg = Vector3.new(138, 0, -20) }, RightUpperArm = { RotDeg = Vector3.new(138, 0, 20) } } },
        { Time = 2.8, Poses = { LowerTorso = { Pos = Vector3.new(0, 0, 0) }, Head = { RotDeg = Vector3.new(20, 20, -4) }, LeftUpperArm = { RotDeg = Vector3.new(46, 20, 10) }, LeftLowerArm = { RotDeg = Vector3.new(85, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(46, -20, -10) }, RightLowerArm = { RotDeg = Vector3.new(85, 0, 0) } } },
        { Time = 4.0, Poses = { Head = { RotDeg = Vector3.new(18, 0, 0) } } },
    } },
    Sync_ShareObject_Player = { Id = "Sync_ShareObject_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = false, Duration = 3.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
        { Time = 1.0, Poses = { UpperTorso = { RotDeg = Vector3.new(-5, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(68, -14, -6) }, RightLowerArm = { RotDeg = Vector3.new(34, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(68, 14, 6) }, LeftLowerArm = { RotDeg = Vector3.new(34, 0, 0) } } },
        { Time = 3.2, Poses = { RightUpperArm = { RotDeg = Vector3.new(0, 0, 8) } } },
    } },
    Sync_ShareObject_Hatsuki = { Id = "Sync_ShareObject_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = false, Duration = 3.2, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LeftUpperArm = { RotDeg = Vector3.new(0, 0, -8) } } },
        { Time = 1.2, Poses = { UpperTorso = { RotDeg = Vector3.new(-4, 0, 0) }, Head = { RotDeg = Vector3.new(6, 0, 5) }, LeftUpperArm = { RotDeg = Vector3.new(62, 16, 8) }, LeftLowerArm = { RotDeg = Vector3.new(44, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(62, -16, -8) }, RightLowerArm = { RotDeg = Vector3.new(44, 0, 0) } } },
        { Time = 3.2, Poses = { LeftUpperArm = { RotDeg = Vector3.new(0, 0, -8) } } },
    } },
    Sync_TakePhoto_Player = { Id = "Sync_TakePhoto_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 2.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -8, 4) }, Head = { RotDeg = Vector3.new(5, -6, 6) }, RightUpperArm = { RotDeg = Vector3.new(98, -12, 16) }, RightLowerArm = { RotDeg = Vector3.new(58, 0, 0) } } },
        { Time = 2.6, Poses = { UpperTorso = { RotDeg = Vector3.new(4, -8, 4) }, Head = { RotDeg = Vector3.new(5, -6, 6) }, RightUpperArm = { RotDeg = Vector3.new(98, -12, 16) }, RightLowerArm = { RotDeg = Vector3.new(58, 0, 0) } } },
    } },
    Sync_TakePhoto_Hatsuki = { Id = "Sync_TakePhoto_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 2.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 10, -5) }, Head = { RotDeg = Vector3.new(6, 8, -7) }, LeftUpperArm = { RotDeg = Vector3.new(104, 12, -18) }, LeftLowerArm = { RotDeg = Vector3.new(62, 0, 0) } } },
        { Time = 2.6, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 10, -5) }, Head = { RotDeg = Vector3.new(6, 8, -7) }, LeftUpperArm = { RotDeg = Vector3.new(104, 12, -18) }, LeftLowerArm = { RotDeg = Vector3.new(62, 0, 0) } } },
    } },
    Sync_WatchSunset_Player = { Id = "Sync_WatchSunset_Player", Category = "SyncedPlayer", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 0) }, Head = { RotDeg = Vector3.new(8, -8, 2) }, RightUpperArm = { RotDeg = Vector3.new(14, 0, 24) } } },
        { Time = 3.6, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 0) }, Head = { RotDeg = Vector3.new(8, -8, 2) }, RightUpperArm = { RotDeg = Vector3.new(14, 0, 24) } } },
    } },
    Sync_WatchSunset_Hatsuki = { Id = "Sync_WatchSunset_Hatsuki", Category = "SyncedHatsuki", Priority = Enum.AnimationPriority.Action2, Looped = true, Duration = 3.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 5) }, Head = { RotDeg = Vector3.new(8, 12, 7) }, LeftUpperArm = { RotDeg = Vector3.new(14, 0, -24) } } },
        { Time = 3.6, Poses = { UpperTorso = { RotDeg = Vector3.new(5, 0, 5) }, Head = { RotDeg = Vector3.new(8, 12, 7) }, LeftUpperArm = { RotDeg = Vector3.new(14, 0, -24) } } },
    } },

    -- ==========================
    -- E. MOUNT RIDING (2)
    -- ==========================
    Mount_Rider_Sit = { Id = "Mount_Rider_Sit", Category = "Mount", Priority = Enum.AnimationPriority.Action3, Looped = true, Duration = 1.6, PublishedCloudAssetId = "", Keyframes = {
        { Time = 0.0, Poses = { LowerTorso = { RotDeg = Vector3.new(-8, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(58, 0, -28) }, LeftLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(58, 0, 28) }, RightLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(44, 12, -8) }, LeftLowerArm = { RotDeg = Vector3.new(38, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(44, -12, 8) }, RightLowerArm = { RotDeg = Vector3.new(38, 0, 0) } } },
        { Time = 0.8, Poses = { LowerTorso = { Pos = Vector3.new(0, 0.08, 0), RotDeg = Vector3.new(-10, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(58, 0, -28) }, LeftLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(58, 0, 28) }, RightLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(48, 12, -8) }, LeftLowerArm = { RotDeg = Vector3.new(42, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(48, -12, 8) }, RightLowerArm = { RotDeg = Vector3.new(42, 0, 0) } } },
        { Time = 1.6, Poses = { LowerTorso = { RotDeg = Vector3.new(-8, 0, 0) }, LeftUpperLeg = { RotDeg = Vector3.new(58, 0, -28) }, LeftLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, RightUpperLeg = { RotDeg = Vector3.new(58, 0, 28) }, RightLowerLeg = { RotDeg = Vector3.new(-62, 0, 0) }, LeftUpperArm = { RotDeg = Vector3.new(44, 12, -8) }, LeftLowerArm = { RotDeg = Vector3.new(38, 0, 0) }, RightUpperArm = { RotDeg = Vector3.new(44, -12, 8) }, RightLowerArm = { RotDeg = Vector3.new(38, 0, 0) } } },
    } },
}

return AnimationRegistry
