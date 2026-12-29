--[[
	WorldRefs.lua
	Marker lookup for the whole experience.

	The place file contains Workspace.ThreeYears.World with a `Markers` folder
	holding every named anchor (CAM_*, LOOK_*, Arrive_*, Rig_*, Memory_* ...).
	Scripts never hardcode coordinates: they ask for a marker by name. Moving a
	marker in Studio re-frames the camera, moves an arrival point, or repositions
	a memory prompt without touching a line of code.
]]

local Workspace = game:GetService("Workspace")

local WorldRefs = {}

local cache = {}

local function worldRoot()
	local root = Workspace:FindFirstChild("ThreeYears")
	if root then
		local world = root:FindFirstChild("World")
		if world then
			return world
		end
	end
	return nil
end

function WorldRefs.Find(name)
	if cache[name] and cache[name].Parent ~= nil then
		return cache[name]
	end
	local world = worldRoot()
	if not world then
		return nil
	end
	local found = world:FindFirstChild(name, true)
	if found then
		cache[name] = found
	end
	return found
end

-- Returns the Vector3 position of a marker, or nil.
function WorldRefs.Position(name)
	local instance = WorldRefs.Find(name)
	if instance and instance:IsA("BasePart") then
		return instance.Position
	end
	return nil
end

function WorldRefs.CFrame(name)
	local instance = WorldRefs.Find(name)
	if instance and instance:IsA("BasePart") then
		return instance.CFrame
	end
	return nil
end

-- Picks up any object carrying a TYTarget attribute matching `targetId`.
-- Used when a prompt lives on a prop rather than on a marker part.
function WorldRefs.FindByTarget(targetId)
	local world = worldRoot()
	if not world then
		return nil
	end
	for _, descendant in ipairs(world:GetDescendants()) do
		if descendant:GetAttribute("TYTarget") == targetId then
			return descendant
		end
	end
	return nil
end

function WorldRefs.World()
	return worldRoot()
end

return WorldRefs
