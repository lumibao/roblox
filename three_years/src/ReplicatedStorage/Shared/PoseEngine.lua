--[[
	PoseEngine.lua
	Pure math + rig application for the pose library in Shared/Poses.lua.

	Nothing in here touches gameplay state, so it is safe to require from both
	server (rigs are posed on the server and replicated) and client (Studio
	preview tool). No uploaded animation assets required.
]]

local PoseEngine = {}

local EASING = {
	Linear = function(a)
		return a
	end,
	Sine = function(a)
		return -(math.cos(math.pi * a) - 1) / 2
	end,
	Quad = function(a)
		return a * a
	end,
	Cubic = function(a)
		return a * a * a
	end,
	Quint = function(a)
		return a * a * a * a * a
	end,
	Out = function(a)
		return 1 - (1 - a) * (1 - a)
	end,
	Back = function(a)
		local c = 1.70158
		return a * a * ((c + 1) * a - c)
	end,
}

PoseEngine.EasingNames = { "Linear", "Sine", "Quad", "Cubic", "Quint", "Out", "Back" }

function PoseEngine.Ease(name, alpha)
	local fn = EASING[name or "Sine"] or EASING.Sine
	return fn(math.clamp(alpha, 0, 1))
end

local function jointOrZero(pose, name)
	local joint = pose and pose[name]
	if joint then
		return joint
	end
	return nil
end

local function lerpNumber(a, b, t)
	return a + (b - a) * t
end

-- Linear blend of two poses (union of joints; missing joints count as rest).
function PoseEngine.Blend(poseA, poseB, weight)
	local out = {}
	for name, joint in pairs(poseA or {}) do
		local other = jointOrZero(poseB, name)
		if other then
			out[name] = {
				x = lerpNumber(joint.x or 0, other.x or 0, weight),
				y = lerpNumber(joint.y or 0, other.y or 0, weight),
				z = lerpNumber(joint.z or 0, other.z or 0, weight),
				px = lerpNumber(joint.px or 0, other.px or 0, weight),
				py = lerpNumber(joint.py or 0, other.py or 0, weight),
				pz = lerpNumber(joint.pz or 0, other.pz or 0, weight),
			}
		else
			out[name] = {
				x = (joint.x or 0) * (1 - weight),
				y = (joint.y or 0) * (1 - weight),
				z = (joint.z or 0) * (1 - weight),
				px = (joint.px or 0) * (1 - weight),
				py = (joint.py or 0) * (1 - weight),
				pz = (joint.pz or 0) * (1 - weight),
			}
		end
	end
	for name, joint in pairs(poseB or {}) do
		if not out[name] then
			out[name] = {
				x = (joint.x or 0) * weight,
				y = (joint.y or 0) * weight,
				z = (joint.z or 0) * weight,
				px = (joint.px or 0) * weight,
				py = (joint.py or 0) * weight,
				pz = (joint.pz or 0) * weight,
			}
		end
	end
	return out
end

-- Adds two poses (used for layered breathing / micro-motion on top of a clip).
function PoseEngine.Add(poseA, poseB, scale)
	local out = {}
	scale = scale or 1
	for name, joint in pairs(poseA or {}) do
		out[name] = {
			x = joint.x or 0,
			y = joint.y or 0,
			z = joint.z or 0,
			px = joint.px or 0,
			py = joint.py or 0,
			pz = joint.pz or 0,
		}
	end
	for name, joint in pairs(poseB or {}) do
		local target = out[name]
		if not target then
			target = { x = 0, y = 0, z = 0, px = 0, py = 0, pz = 0 }
			out[name] = target
		end
		target.x = target.x + (joint.x or 0) * scale
		target.y = target.y + (joint.y or 0) * scale
		target.z = target.z + (joint.z or 0) * scale
		target.px = target.px + (joint.px or 0) * scale
		target.py = target.py + (joint.py or 0) * scale
		target.pz = target.pz + (joint.pz or 0) * scale
	end
	return out
end

-- Samples a clip at `time` seconds. Handles looping and `holdLast`.
function PoseEngine.Sample(clip, time)
	local keys = clip.keys
	local length = clip.length or keys[#keys].t

	if clip.looped then
		if length <= 0 then
			return keys[1].p
		end
		time = time % length
		if time < keys[1].t then
			time = time + length
		end
	elseif time >= length then
		return keys[#keys].p
	end

	local previous = keys[1]
	local following = keys[#keys]
	for index = 2, #keys do
		if keys[index].t >= time then
			following = keys[index]
			previous = keys[index - 1]
			break
		end
	end

	local span = following.t - previous.t
	if span <= 0 then
		return following.p
	end
	local alpha = (time - previous.t) / span
	local eased = PoseEngine.Ease(following.ease or clip.ease or "Sine", alpha)
	return PoseEngine.Blend(previous.p, following.p, eased)
end

-- Applies a pose table to a rig's Motor6D joints.
function PoseEngine.Apply(rig, pose, joints)
	joints = joints or PoseEngine.CollectJoints(rig)
	for name, motor in pairs(joints) do
		local joint = pose and pose[name]
		if joint then
			local position = Vector3.new(joint.px or 0, joint.py or 0, joint.pz or 0)
			motor.Transform = CFrame.new(position) * CFrame.Angles(joint.x or 0, joint.y or 0, joint.z or 0)
		else
			motor.Transform = CFrame.new()
		end
	end
end

-- Caches joint lookups per rig so we are not walking the model every frame.
local jointCache = setmetatable({}, { __mode = "k" })

function PoseEngine.CollectJoints(rig)
	if jointCache[rig] then
		return jointCache[rig]
	end
	local joints = {}
	for _, descendant in ipairs(rig:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			joints[descendant.Name] = descendant
		end
	end
	jointCache[rig] = joints
	return joints
end

function PoseEngine.InvalidateJoints(rig)
	jointCache[rig] = nil
end

-- True when the rig has the joints a humanoid R15 needs to be posed.
function PoseEngine.ValidateRig(rig)
	local joints = PoseEngine.CollectJoints(rig)
	local required = { "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip" }
	local missing = {}
	for _, name in ipairs(required) do
		if not joints[name] then
			table.insert(missing, name)
		end
	end
	return #missing == 0, missing
end

return PoseEngine
