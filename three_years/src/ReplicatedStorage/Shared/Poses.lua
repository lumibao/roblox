--[[
	Poses.lua
	The animation library for every non-player character in this experience.

	WHY POSES INSTEAD OF UPLOADED ANIMATION ASSETS
	---------------------------------------------
	Roblox animation assets (the ones you make in the Animation Editor) have to
	be uploaded to your account before they can be used, and they cannot be
	authored from source code in this repository. To make the game animate
	*today* — and to keep every motion editable as plain Luau — each clip is
	authored here as keyframed joint angles and played by Shared/PoseEngine.lua
	through the rig's Motor6D joints. The result is real, replicated skeletal
	animation with easing and blending, no uploads required.

	If you later prefer uploaded Animation assets, docs/ANIMATION_GUIDE.md
	explains how to swap any clip for an `rbxassetid://` animation without
	touching the rest of the game.

	JOINT NAMES (canonical R15 Motor6D names)
	----------------------------------------
	Root, Waist, Neck,
	LeftShoulder, LeftElbow, LeftWrist,
	RightShoulder, RightElbow, RightWrist,
	LeftHip, LeftKnee, LeftAnkle,
	RightHip, RightKnee, RightAnkle

	A JOINT VALUE is  { x = pitch, y = yaw, z = roll, px = dX, py = dY, pz = dZ }
	all angles in RADIANS, offsets in studs, relative to the joint's rest pose.

	SIGN CHEATSHEET (so you can tune without guessing)
	--------------------------------------------------
	+ shoulder.x  -> arm swings FORWARD (toward -Z, the way the rig faces)
	- shoulder.x  -> arm swings backward
	- left shoulder.z / + right shoulder.z -> that arm moves AWAY from the body
	+ hip.x       -> thigh swings forward
	- knee.x      -> knee bends (foot travels backward)
	+ neck.y      -> head turns to the rig's left
	+ waist.x     -> torso leans forward
	Root.py       -> whole body up/down (used for sitting / lowering)
]]

local Poses = {}

local RAD = math.rad

local function d(degrees)
	return RAD(degrees)
end

-- Mirrors any Left* joint onto the matching Right* joint (y and z negated),
-- so a symmetric pose is written once.
local function symmetric(joints)
	local out = {}
	for name, value in pairs(joints) do
		out[name] = value
	end
	for name, value in pairs(joints) do
		local opposite = string.gsub(name, "^Left", "Right")
		if opposite ~= name and joints[opposite] == nil then
			out[opposite] = { x = value.x or 0, y = -(value.y or 0), z = -(value.z or 0), px = -(value.px or 0) }
		end
	end
	return out
end

Poses.Symmetric = symmetric

-- ============================================================
-- A calm standing base used by most idle clips.
-- ============================================================
local STAND = symmetric({
	Waist = { x = d(-1) },
	Neck = { x = d(1) },
	LeftShoulder = { z = d(-5), x = d(2) },
	LeftElbow = { x = d(-8) },
	LeftWrist = { x = d(-2) },
	LeftHip = { z = d(1) },
	LeftKnee = { x = d(-2) },
})

Poses.Clips = {}

-- ------------------------------------------------------------
-- IDLES
-- ------------------------------------------------------------
Poses.Clips.IdleGentle = {
	looped = true,
	length = 7.0,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 1.75, p = symmetric({
			Waist = { x = d(-2.4), z = d(0.8) },
			Neck = { x = d(2), y = d(-3) },
			LeftShoulder = { z = d(-6.5), x = d(1) },
			LeftElbow = { x = d(-10) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-3) },
		}) },
		{ t = 3.5, p = symmetric({
			Waist = { x = d(-0.5) },
			Neck = { x = d(1), y = d(2) },
			LeftShoulder = { z = d(-4), x = d(3) },
			LeftElbow = { x = d(-7) },
			LeftKnee = { x = d(-1) },
		}) },
		{ t = 5.25, p = symmetric({
			Waist = { x = d(-2), z = d(-0.8) },
			Neck = { x = d(2.5), y = d(3) },
			LeftShoulder = { z = d(-6), x = d(1.5) },
			LeftElbow = { x = d(-11) },
			LeftKnee = { x = d(-2.5) },
		}) },
		{ t = 7.0, p = STAND },
	},
}

Poses.Clips.IdleLookAround = {
	looped = true,
	length = 9.0,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 2.0, p = symmetric({
			Waist = { x = d(-1.5), y = d(6) },
			Neck = { x = d(0), y = d(22) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-9) },
			LeftKnee = { x = d(-2) },
		}) },
		{ t = 4.2, p = symmetric({
			Waist = { x = d(-1), y = d(-4) },
			Neck = { x = d(1), y = d(-26) },
			LeftShoulder = { z = d(-5) },
			LeftElbow = { x = d(-8) },
			LeftKnee = { x = d(-2) },
		}) },
		{ t = 6.4, p = symmetric({
			Waist = { x = d(-1.2) },
			Neck = { x = d(3), y = d(-4) },
			LeftShoulder = { z = d(-5.5) },
			LeftElbow = { x = d(-9) },
		}) },
		{ t = 9.0, p = STAND },
	},
}

Poses.Clips.QuietStand = {
	looped = true,
	length = 8.0,
	keys = {
		{ t = 0.0, p = symmetric({
			Waist = { x = d(4) },
			Neck = { x = d(10) },
			LeftShoulder = { z = d(-2), x = d(-4) },
			LeftElbow = { x = d(-14) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-3) },
		}) },
		{ t = 4.0, p = symmetric({
			Waist = { x = d(5.5) },
			Neck = { x = d(13), y = d(-2) },
			LeftShoulder = { z = d(-1.5), x = d(-5) },
			LeftElbow = { x = d(-17) },
			LeftKnee = { x = d(-4) },
		}) },
		{ t = 8.0, p = symmetric({
			Waist = { x = d(4) },
			Neck = { x = d(10) },
			LeftShoulder = { z = d(-2), x = d(-4) },
			LeftElbow = { x = d(-14) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-3) },
		}) },
	},
}

-- ------------------------------------------------------------
-- LOCOMOTION
-- ------------------------------------------------------------
Poses.Clips.Walk = {
	looped = true,
	length = 1.1,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(2), y = d(-3) },
			Neck = { x = d(-1), y = d(3) },
			LeftHip = { x = d(24) },
			LeftKnee = { x = d(-6) },
			RightHip = { x = d(-20) },
			RightKnee = { x = d(-16) },
			LeftShoulder = { x = d(-18), z = d(-6) },
			LeftElbow = { x = d(-14) },
			RightShoulder = { x = d(16), z = d(6) },
			RightElbow = { x = d(-20) },
		} },
		{ t = 0.275, p = {
			Waist = { x = d(3) },
			Neck = { x = d(0) },
			LeftHip = { x = d(6) },
			LeftKnee = { x = d(-4) },
			RightHip = { x = d(-4) },
			RightKnee = { x = d(-30) },
			LeftShoulder = { x = d(-6), z = d(-6) },
			LeftElbow = { x = d(-12) },
			RightShoulder = { x = d(4), z = d(6) },
			RightElbow = { x = d(-16) },
		} },
		{ t = 0.55, p = {
			Waist = { x = d(2), y = d(3) },
			Neck = { x = d(-1), y = d(-3) },
			LeftHip = { x = d(-20) },
			LeftKnee = { x = d(-16) },
			RightHip = { x = d(24) },
			RightKnee = { x = d(-6) },
			LeftShoulder = { x = d(16), z = d(-6) },
			LeftElbow = { x = d(-20) },
			RightShoulder = { x = d(-18), z = d(6) },
			RightElbow = { x = d(-14) },
		} },
		{ t = 0.825, p = {
			Waist = { x = d(3) },
			Neck = { x = d(0) },
			LeftHip = { x = d(-4) },
			LeftKnee = { x = d(-30) },
			RightHip = { x = d(6) },
			RightKnee = { x = d(-4) },
			LeftShoulder = { x = d(4), z = d(-6) },
			LeftElbow = { x = d(-16) },
			RightShoulder = { x = d(-6), z = d(6) },
			RightElbow = { x = d(-12) },
		} },
		{ t = 1.1, p = {
			Waist = { x = d(2), y = d(-3) },
			Neck = { x = d(-1), y = d(3) },
			LeftHip = { x = d(24) },
			LeftKnee = { x = d(-6) },
			RightHip = { x = d(-20) },
			RightKnee = { x = d(-16) },
			LeftShoulder = { x = d(-18), z = d(-6) },
			LeftElbow = { x = d(-14) },
			RightShoulder = { x = d(16), z = d(6) },
			RightElbow = { x = d(-20) },
		} },
	},
}

Poses.Clips.WalkTogether = {
	looped = true,
	length = 1.2,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(2), y = d(-5) },
			Neck = { x = d(-2), y = d(10) },
			LeftHip = { x = d(22) },
			LeftKnee = { x = d(-8) },
			RightHip = { x = d(-18) },
			RightKnee = { x = d(-18) },
			LeftShoulder = { x = d(-10), z = d(-14) },
			LeftElbow = { x = d(-24) },
			RightShoulder = { x = d(12), z = d(20) },
			RightElbow = { x = d(-34) },
			RightWrist = { x = d(-10) },
		} },
		{ t = 0.3, p = {
			Waist = { x = d(3), y = d(-5) },
			LeftHip = { x = d(6) },
			LeftKnee = { x = d(-6) },
			RightHip = { x = d(-3) },
			RightKnee = { x = d(-32) },
			LeftShoulder = { x = d(-2), z = d(-14) },
			LeftElbow = { x = d(-22) },
			RightShoulder = { x = d(6), z = d(20) },
			RightElbow = { x = d(-32) },
			Neck = { x = d(-2), y = d(10) },
			RightWrist = { x = d(-10) },
		} },
		{ t = 0.6, p = {
			Waist = { x = d(2), y = d(-5) },
			LeftHip = { x = d(-18) },
			LeftKnee = { x = d(-18) },
			RightHip = { x = d(22) },
			RightKnee = { x = d(-8) },
			LeftShoulder = { x = d(10), z = d(-14) },
			LeftElbow = { x = d(-26) },
			RightShoulder = { x = d(-8), z = d(20) },
			RightElbow = { x = d(-30) },
			Neck = { x = d(-2), y = d(10) },
			RightWrist = { x = d(-10) },
		} },
		{ t = 0.9, p = {
			Waist = { x = d(3), y = d(-5) },
			LeftHip = { x = d(-3) },
			LeftKnee = { x = d(-32) },
			RightHip = { x = d(6) },
			RightKnee = { x = d(-6) },
			LeftShoulder = { x = d(2), z = d(-14) },
			LeftElbow = { x = d(-22) },
			RightShoulder = { x = d(-2), z = d(20) },
			RightElbow = { x = d(-32) },
			Neck = { x = d(-2), y = d(10) },
			RightWrist = { x = d(-10) },
		} },
		{ t = 1.2, p = {
			Waist = { x = d(2), y = d(-5) },
			Neck = { x = d(-2), y = d(10) },
			LeftHip = { x = d(22) },
			LeftKnee = { x = d(-8) },
			RightHip = { x = d(-18) },
			RightKnee = { x = d(-18) },
			LeftShoulder = { x = d(-10), z = d(-14) },
			LeftElbow = { x = d(-24) },
			RightShoulder = { x = d(12), z = d(20) },
			RightElbow = { x = d(-34) },
			RightWrist = { x = d(-10) },
		} },
	},
}

-- ------------------------------------------------------------
-- LOOKING / TURNING (one-shots that hold their last pose)
-- ------------------------------------------------------------
Poses.Clips.LookAtPartner = {
	looped = false,
	length = 2.6,
	holdLast = true,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 0.5, p = symmetric({
			Waist = { x = d(-1) },
			Neck = { x = d(-1) },
			LeftShoulder = { z = d(-5), x = d(2) },
			LeftElbow = { x = d(-8) },
		}) },
		{ t = 1.5, p = {
			Waist = { x = d(-2), y = d(18) },
			Neck = { x = d(-4), y = d(26) },
			LeftShoulder = { z = d(-7), x = d(4) },
			LeftElbow = { x = d(-12) },
			RightShoulder = { z = d(7), x = d(3) },
			RightElbow = { x = d(-14) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-3) },
			RightHip = { z = d(-1) },
			RightKnee = { x = d(-2) },
		} },
		{ t = 2.6, p = {
			Waist = { x = d(-1.4), y = d(16) },
			Neck = { x = d(-3), y = d(24) },
			LeftShoulder = { z = d(-7), x = d(4) },
			LeftElbow = { x = d(-13) },
			RightShoulder = { z = d(7), x = d(3) },
			RightElbow = { x = d(-15) },
			LeftKnee = { x = d(-3) },
		} },
	},
}

Poses.Clips.LookBack = {
	looped = false,
	length = 3.2,
	holdLast = false,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 1.4, p = {
			Waist = { x = d(1), y = d(-32) },
			Neck = { x = d(-2), y = d(-30) },
			LeftShoulder = { z = d(-8), x = d(-6) },
			LeftElbow = { x = d(-18) },
			RightShoulder = { z = d(6), x = d(4) },
			RightElbow = { x = d(-10) },
			LeftHip = { x = d(8) },
			LeftKnee = { x = d(-10) },
			RightHip = { x = d(-6) },
		} },
		{ t = 2.2, p = {
			Waist = { x = d(1), y = d(-28) },
			Neck = { x = d(0), y = d(-26) },
			LeftShoulder = { z = d(-8), x = d(-4) },
			LeftElbow = { x = d(-16) },
			RightShoulder = { z = d(6), x = d(4) },
			RightElbow = { x = d(-10) },
			LeftHip = { x = d(6) },
			LeftKnee = { x = d(-8) },
			RightHip = { x = d(-4) },
		} },
		{ t = 3.2, p = STAND },
	},
}

-- ------------------------------------------------------------
-- SITTING
-- ------------------------------------------------------------
Poses.Clips.SitTogether = {
	looped = true,
	length = 10.0,
	keys = {
		{ t = 0.0, p = {
			Root = { py = -1.05 },
			Waist = { x = d(-6) },
			Neck = { x = d(4) },
			LeftHip = { x = d(84), z = d(4) },
			LeftKnee = { x = d(-86) },
			LeftAnkle = { x = d(6) },
			LeftShoulder = { z = d(-8), x = d(6) },
			LeftElbow = { x = d(-16) },
			LeftWrist = { x = d(-6) },
			RightHip = { x = d(84), z = d(-4) },
			RightKnee = { x = d(-86) },
			RightAnkle = { x = d(6) },
			RightShoulder = { z = d(8), x = d(6) },
			RightElbow = { x = d(-16) },
			RightWrist = { x = d(-6) },
		} },
		{ t = 3.4, p = {
			Root = { py = -1.05 },
			Waist = { x = d(-7.5), z = d(1.5) },
			Neck = { x = d(6), y = d(6) },
			LeftHip = { x = d(84), z = d(5) },
			LeftKnee = { x = d(-84) },
			LeftAnkle = { x = d(6) },
			LeftShoulder = { z = d(-9), x = d(8) },
			LeftElbow = { x = d(-19) },
			LeftWrist = { x = d(-8) },
			RightHip = { x = d(84), z = d(-5) },
			RightKnee = { x = d(-84) },
			RightAnkle = { x = d(6) },
			RightShoulder = { z = d(9), x = d(8) },
			RightElbow = { x = d(-19) },
			RightWrist = { x = d(-8) },
		} },
		{ t = 6.8, p = {
			Root = { py = -1.05 },
			Waist = { x = d(-5.5), z = d(-1.2) },
			Neck = { x = d(3), y = d(-8) },
			LeftHip = { x = d(84), z = d(4) },
			LeftKnee = { x = d(-88) },
			LeftAnkle = { x = d(6) },
			LeftShoulder = { z = d(-8), x = d(5) },
			LeftElbow = { x = d(-15) },
			LeftWrist = { x = d(-6) },
			RightHip = { x = d(84), z = d(-4) },
			RightKnee = { x = d(-88) },
			RightAnkle = { x = d(6) },
			RightShoulder = { z = d(8), x = d(5) },
			RightElbow = { x = d(-15) },
			RightWrist = { x = d(-6) },
		} },
		{ t = 10.0, p = {
			Root = { py = -1.05 },
			Waist = { x = d(-6) },
			Neck = { x = d(4) },
			LeftHip = { x = d(84), z = d(4) },
			LeftKnee = { x = d(-86) },
			LeftAnkle = { x = d(6) },
			LeftShoulder = { z = d(-8), x = d(6) },
			LeftElbow = { x = d(-16) },
			LeftWrist = { x = d(-6) },
			RightHip = { x = d(84), z = d(-4) },
			RightKnee = { x = d(-86) },
			RightAnkle = { x = d(6) },
			RightShoulder = { z = d(8), x = d(6) },
			RightElbow = { x = d(-16) },
			RightWrist = { x = d(-6) },
		} },
	},
}

-- ------------------------------------------------------------
-- CONTACT (hands, hugs, letters)
-- ------------------------------------------------------------
Poses.Clips.HoldHands = {
	looped = true,
	length = 8.0,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(-1), y = d(4) },
			Neck = { x = d(-2), y = d(8) },
			LeftShoulder = { z = d(-5), x = d(2) },
			LeftElbow = { x = d(-8) },
			RightShoulder = { z = d(26), x = d(14) },
			RightElbow = { x = d(-40), y = d(10) },
			RightWrist = { x = d(-10) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-2) },
		} },
		{ t = 4.0, p = {
			Waist = { x = d(-1.6), y = d(5) },
			Neck = { x = d(-1), y = d(10) },
			LeftShoulder = { z = d(-6), x = d(3) },
			LeftElbow = { x = d(-9) },
			RightShoulder = { z = d(26), x = d(16) },
			RightElbow = { x = d(-42), y = d(10) },
			RightWrist = { x = d(-12) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 8.0, p = {
			Waist = { x = d(-1), y = d(4) },
			Neck = { x = d(-2), y = d(8) },
			LeftShoulder = { z = d(-5), x = d(2) },
			LeftElbow = { x = d(-8) },
			RightShoulder = { z = d(26), x = d(14) },
			RightElbow = { x = d(-40), y = d(10) },
			RightWrist = { x = d(-10) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-2) },
		} },
	},
}

Poses.Clips.Hug = {
	looped = false,
	length = 3.2,
	holdLast = true,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 0.8, p = symmetric({
			Waist = { x = d(-4) },
			Neck = { x = d(-2) },
			LeftShoulder = { z = d(-14), x = d(20) },
			LeftElbow = { x = d(-40) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-4) },
		}) },
		{ t = 1.6, p = symmetric({
			Waist = { x = d(-7) },
			Neck = { x = d(-6) },
			LeftShoulder = { z = d(-22), x = d(46) },
			LeftElbow = { x = d(-72), y = d(-14) },
			LeftWrist = { x = d(-14) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-5) },
		}) },
		{ t = 3.2, p = symmetric({
			Waist = { x = d(-6.4) },
			Neck = { x = d(-5) },
			LeftShoulder = { z = d(-21), x = d(44) },
			LeftElbow = { x = d(-70), y = d(-14) },
			LeftWrist = { x = d(-13) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-5) },
		}) },
	},
}

Poses.Clips.HugReceive = {
	looped = false,
	length = 3.2,
	holdLast = true,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 0.8, p = symmetric({
			Waist = { x = d(-3) },
			Neck = { x = d(2) },
			LeftShoulder = { z = d(-12), x = d(16) },
			LeftElbow = { x = d(-34) },
		}) },
		{ t = 1.7, p = symmetric({
			Waist = { x = d(-5) },
			Neck = { x = d(6) },
			LeftShoulder = { z = d(-20), x = d(42) },
			LeftElbow = { x = d(-68), y = d(-12) },
			LeftWrist = { x = d(-8) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-4) },
		}) },
		{ t = 3.2, p = symmetric({
			Waist = { x = d(-4.6) },
			Neck = { x = d(5) },
			LeftShoulder = { z = d(-19), x = d(40) },
			LeftElbow = { x = d(-66), y = d(-12) },
			LeftWrist = { x = d(-7) },
			LeftHip = { z = d(1) },
			LeftKnee = { x = d(-4) },
		}) },
	},
}

Poses.Clips.GiveLetter = {
	looped = false,
	length = 3.0,
	holdLast = true,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 0.9, p = {
			Waist = { x = d(2), y = d(-4) },
			Neck = { x = d(3) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-12) },
			RightShoulder = { x = d(38), z = d(10) },
			RightElbow = { x = d(-30) },
			RightWrist = { x = d(-6) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 2.0, p = {
			Waist = { x = d(4), y = d(-5) },
			Neck = { x = d(6) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-14) },
			RightShoulder = { x = d(58), z = d(8) },
			RightElbow = { x = d(-14) },
			RightWrist = { x = d(-4) },
			LeftKnee = { x = d(-4) },
		} },
		{ t = 3.0, p = {
			Waist = { x = d(3.6), y = d(-4) },
			Neck = { x = d(5.4) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-13) },
			RightShoulder = { x = d(56), z = d(8) },
			RightElbow = { x = d(-15) },
			RightWrist = { x = d(-4) },
			LeftKnee = { x = d(-4) },
		} },
	},
}

Poses.Clips.ReceiveLetter = {
	looped = false,
	length = 3.4,
	holdLast = true,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 1.0, p = {
			Waist = { x = d(3) },
			Neck = { x = d(6) },
			RightShoulder = { z = d(-5) },
			RightElbow = { x = d(-10) },
			LeftShoulder = { x = d(34), z = d(-12) },
			LeftElbow = { x = d(-26) },
			LeftWrist = { x = d(-8) },
		} },
		{ t = 2.2, p = {
			Waist = { x = d(4) },
			Neck = { x = d(12) },
			RightShoulder = { z = d(-5) },
			RightElbow = { x = d(-12) },
			LeftShoulder = { x = d(52), z = d(-10) },
			LeftElbow = { x = d(-40) },
			LeftWrist = { x = d(-16) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 3.4, p = {
			Waist = { x = d(3.6) },
			Neck = { x = d(11) },
			RightShoulder = { z = d(-5) },
			RightElbow = { x = d(-12) },
			LeftShoulder = { x = d(50), z = d(-10) },
			LeftElbow = { x = d(-42) },
			LeftWrist = { x = d(-16) },
			LeftKnee = { x = d(-3) },
		} },
	},
}

Poses.Clips.ReadLetter = {
	looped = true,
	length = 9.0,
	keys = {
		{ t = 0.0, p = symmetric({
			Waist = { x = d(3) },
			Neck = { x = d(14) },
			LeftShoulder = { x = d(42), z = d(-12) },
			LeftElbow = { x = d(-56) },
			LeftWrist = { x = d(-14) },
			LeftKnee = { x = d(-2) },
		}) },
		{ t = 3.0, p = symmetric({
			Waist = { x = d(4) },
			Neck = { x = d(17), y = d(3) },
			LeftShoulder = { x = d(44), z = d(-12) },
			LeftElbow = { x = d(-58) },
			LeftWrist = { x = d(-16) },
			LeftKnee = { x = d(-3) },
		}) },
		{ t = 6.0, p = symmetric({
			Waist = { x = d(3.4) },
			Neck = { x = d(13), y = d(-3) },
			LeftShoulder = { x = d(41), z = d(-12) },
			LeftElbow = { x = d(-55) },
			LeftWrist = { x = d(-13) },
			LeftKnee = { x = d(-2) },
		}) },
		{ t = 9.0, p = symmetric({
			Waist = { x = d(3) },
			Neck = { x = d(14) },
			LeftShoulder = { x = d(42), z = d(-12) },
			LeftElbow = { x = d(-56) },
			LeftWrist = { x = d(-14) },
			LeftKnee = { x = d(-2) },
		}) },
	},
}

Poses.Clips.LookAtPhotos = {
	looped = true,
	length = 8.0,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(2) },
			Neck = { x = d(8), y = d(-14) },
			LeftShoulder = { x = d(24), z = d(-8) },
			LeftElbow = { x = d(-52) },
			LeftWrist = { x = d(-8) },
			RightShoulder = { z = d(4), x = d(-4) },
			RightElbow = { x = d(-12) },
			LeftKnee = { x = d(-2) },
		} },
		{ t = 4.0, p = {
			Waist = { x = d(3), y = d(-4) },
			Neck = { x = d(11), y = d(-6) },
			LeftShoulder = { x = d(30), z = d(-8) },
			LeftElbow = { x = d(-58) },
			LeftWrist = { x = d(-12) },
			RightShoulder = { z = d(4), x = d(-4) },
			RightElbow = { x = d(-12) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 8.0, p = {
			Waist = { x = d(2) },
			Neck = { x = d(8), y = d(-14) },
			LeftShoulder = { x = d(24), z = d(-8) },
			LeftElbow = { x = d(-52) },
			LeftWrist = { x = d(-8) },
			RightShoulder = { z = d(4), x = d(-4) },
			RightElbow = { x = d(-12) },
			LeftKnee = { x = d(-2) },
		} },
	},
}

Poses.Clips.UmbrellaHold = {
	looped = true,
	length = 7.0,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(1), y = d(-3) },
			Neck = { x = d(-4), y = d(6) },
			LeftShoulder = { x = d(96), z = d(-34) },
			LeftElbow = { x = d(-26) },
			LeftWrist = { x = d(-10) },
			RightShoulder = { z = d(10), x = d(10) },
			RightElbow = { x = d(-30) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 3.5, p = {
			Waist = { x = d(1.6), y = d(-3) },
			Neck = { x = d(-3), y = d(7) },
			LeftShoulder = { x = d(94), z = d(-33) },
			LeftElbow = { x = d(-28) },
			LeftWrist = { x = d(-12) },
			RightShoulder = { z = d(10), x = d(11) },
			RightElbow = { x = d(-31) },
			LeftKnee = { x = d(-3.5) },
		} },
		{ t = 7.0, p = {
			Waist = { x = d(1), y = d(-3) },
			Neck = { x = d(-4), y = d(6) },
			LeftShoulder = { x = d(96), z = d(-34) },
			LeftElbow = { x = d(-26) },
			LeftWrist = { x = d(-10) },
			RightShoulder = { z = d(10), x = d(10) },
			RightElbow = { x = d(-30) },
			LeftKnee = { x = d(-3) },
		} },
	},
}

Poses.Clips.SoakedStand = {
	looped = true,
	length = 5.0,
	keys = {
		{ t = 0.0, p = symmetric({
			Waist = { x = d(9) },
			Neck = { x = d(14) },
			LeftShoulder = { z = d(-3), x = d(-6) },
			LeftElbow = { x = d(-40) },
			LeftWrist = { x = d(-10) },
			LeftHip = { z = d(3) },
			LeftKnee = { x = d(-9) },
		}) },
		{ t = 1.0, p = symmetric({
			Waist = { x = d(9.5), z = d(0.8) },
			Neck = { x = d(14.5) },
			LeftShoulder = { z = d(-2), x = d(-7) },
			LeftElbow = { x = d(-42) },
			LeftWrist = { x = d(-11) },
			LeftHip = { z = d(3) },
			LeftKnee = { x = d(-10) },
		}) },
		{ t = 2.2, p = symmetric({
			Waist = { x = d(9), z = d(-0.8) },
			Neck = { x = d(13.5) },
			LeftShoulder = { z = d(-3), x = d(-6) },
			LeftElbow = { x = d(-39) },
			LeftWrist = { x = d(-9) },
			LeftHip = { z = d(3) },
			LeftKnee = { x = d(-9) },
		}) },
		{ t = 3.4, p = symmetric({
			Waist = { x = d(9.5), z = d(0.8) },
			Neck = { x = d(14.5) },
			LeftShoulder = { z = d(-2), x = d(-7) },
			LeftElbow = { x = d(-42) },
			LeftWrist = { x = d(-11) },
			LeftHip = { z = d(3) },
			LeftKnee = { x = d(-10) },
		}) },
		{ t = 5.0, p = symmetric({
			Waist = { x = d(9) },
			Neck = { x = d(14) },
			LeftShoulder = { z = d(-3), x = d(-6) },
			LeftElbow = { x = d(-40) },
			LeftWrist = { x = d(-10) },
			LeftHip = { z = d(3) },
			LeftKnee = { x = d(-9) },
		}) },
	},
}

Poses.Clips.ComfortTouch = {
	looped = false,
	length = 3.6,
	holdLast = true,
	keys = {
		{ t = 0.0, p = {
			Waist = { x = d(1), y = d(-6) },
			Neck = { x = d(2), y = d(-10) },
			LeftShoulder = { z = d(-5) },
			LeftElbow = { x = d(-10) },
			RightShoulder = { z = d(20), x = d(16) },
			RightElbow = { x = d(-40) },
			RightWrist = { x = d(-10) },
			LeftKnee = { x = d(-3) },
		} },
		{ t = 1.8, p = {
			Waist = { x = d(3), y = d(-10) },
			Neck = { x = d(6), y = d(-14) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-12) },
			RightShoulder = { z = d(12), x = d(46) },
			RightElbow = { x = d(-24) },
			RightWrist = { x = d(-12) },
			LeftKnee = { x = d(-4) },
		} },
		{ t = 3.6, p = {
			Waist = { x = d(2.6), y = d(-9) },
			Neck = { x = d(5), y = d(-13) },
			LeftShoulder = { z = d(-6) },
			LeftElbow = { x = d(-12) },
			RightShoulder = { z = d(12), x = d(44) },
			RightElbow = { x = d(-25) },
			RightWrist = { x = d(-11) },
			LeftKnee = { x = d(-4) },
		} },
	},
}

Poses.Clips.Wave = {
	looped = false,
	length = 2.4,
	holdLast = false,
	keys = {
		{ t = 0.0, p = STAND },
		{ t = 0.7, p = {
			Waist = { x = d(-1) },
			Neck = { x = d(-2), y = d(-4) },
			RightShoulder = { z = d(96), x = d(20) },
			RightElbow = { x = d(-34) },
			RightWrist = { z = d(12) },
			LeftShoulder = { z = d(-5) },
			LeftElbow = { x = d(-8) },
		} },
		{ t = 1.3, p = {
			Waist = { x = d(-1) },
			Neck = { x = d(-2), y = d(-4) },
			RightShoulder = { z = d(100), x = d(16) },
			RightElbow = { x = d(-24) },
			RightWrist = { z = d(-8) },
			LeftShoulder = { z = d(-5) },
			LeftElbow = { x = d(-8) },
		} },
		{ t = 1.9, p = {
			Waist = { x = d(-1) },
			Neck = { x = d(-2), y = d(-4) },
			RightShoulder = { z = d(96), x = d(20) },
			RightElbow = { x = d(-34) },
			RightWrist = { z = d(12) },
			LeftShoulder = { z = d(-5) },
			LeftElbow = { x = d(-8) },
		} },
		{ t = 2.4, p = STAND },
	},
}

-- Neutral fallback so a typo in a rig cue never freezes a character.
Poses.Clips.Idle = Poses.Clips.IdleGentle

function Poses.Get(clipName)
	local clip = Poses.Clips[clipName]
	if clip then
		return clip
	end
	warn("[ThreeYears] Unknown animation clip '" .. tostring(clipName) .. "', using IdleGentle")
	return Poses.Clips.IdleGentle
end

function Poses.Exists(clipName)
	return Poses.Clips[clipName] ~= nil
end

function Poses.Names()
	local names = {}
	for name in pairs(Poses.Clips) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return Poses
