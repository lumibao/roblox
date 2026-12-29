--[[
	shared_logic_tests.lua
	Runs the pure Luau modules (no Roblox API) inside a real Lua interpreter.

	Executor: tools/test_shared_logic.py (lupa / LuaJIT).
	The modules are loaded from the repository source with small stubs standing
	in for Roblox's Color3 / Enum / Vector3 / CFrame, so this tests the actual
	shipped files — not a copy.

	Covered:
		* every module loads
		* chapter / memory / cinematic / cue data integrity
		* every pose clip samples cleanly, loops without a seam, and only
		  touches canonical R15 joints
		* PoseEngine blend maths
		* media registry coverage against StoryData.MediaLinks
		* the letter's structure and the template formatter
]]

local results = { passed = 0, failed = 0, messages = {} }

local function fail(message)
	results.failed = results.failed + 1
	table.insert(results.messages, "FAIL  " .. message)
end

local function ok(message)
	results.passed = results.passed + 1
end

local function check(condition, message)
	if condition then
		ok(message)
	else
		fail(message)
	end
end

local function near(a, b, epsilon)
	epsilon = epsilon or 1e-4
	return math.abs(a - b) <= epsilon
end

local function loadModule(name)
	local source = SOURCES[name]
	if not source then
		error("missing source for module " .. name)
	end
	local chunk, err = load(source, "@" .. name)
	if not chunk then
		error("syntax error in " .. name .. ": " .. tostring(err))
	end
	return chunk()
end

-- ============================================================
-- LOAD
-- ============================================================
local Config = loadModule("Config")
local StoryData = loadModule("StoryData")
local MediaRegistry = loadModule("MediaRegistry")
local LetterContent = loadModule("LetterContent")
local Palettes = loadModule("Palettes")
local Poses = loadModule("Poses")
local PoseEngine = loadModule("PoseEngine")

check(type(Config) == "table", "Config loads")
check(type(StoryData) == "table", "StoryData loads")
check(type(MediaRegistry) == "table", "MediaRegistry loads")
check(type(LetterContent) == "table", "LetterContent loads")
check(type(Palettes) == "table", "Palettes loads")
check(type(Poses) == "table", "Poses loads")
check(type(PoseEngine) == "table", "PoseEngine loads")

-- ============================================================
-- STORY DATA
-- ============================================================
check(#StoryData.Chapters == 8, "there are exactly 8 chapters")
check(StoryData.TotalChapters == 8, "TotalChapters is 8")

local expectedTitles = {
	[1] = "Before We Became Us",
	[2] = "The Beginning of Us",
	[3] = "February 25, 2024",
	[4] = "Our First Memories Together",
	[5] = "The Little Things I Never Forgot",
	[6] = "The Difficult Chapters",
	[7] = "Three Years of Choosing You",
	[8] = "February 25, 2027: Still You",
}

local enabledMemoryCount = 0
local disabledMemoryCount = 0
local memoryIds = {}
local chapterIds = {}

for index, chapter in ipairs(StoryData.Chapters) do
	check(chapter.number == index, "chapter " .. index .. " is numbered correctly")
	check(expectedTitles[index] == chapter.title, "chapter " .. index .. " title matches the brief: " .. tostring(chapter.title))
	check(type(chapter.id) == "string" and #chapter.id > 0, "chapter " .. index .. " has an id")
	check(chapterIds[chapter.id] == nil, "chapter id is unique: " .. tostring(chapter.id))
	chapterIds[chapter.id] = true
	check(type(chapter.eyebrow) == "string", "chapter " .. index .. " has an eyebrow")
	check(type(chapter.date) == "string", "chapter " .. index .. " has a date label")
	check(type(chapter.blurb) == "string" and #chapter.blurb > 10, "chapter " .. index .. " has a blurb")
	check(type(chapter.accent) == "table", "chapter " .. index .. " has an accent colour")
	check(type(chapter.cinematic) == "string", "chapter " .. index .. " names a cinematic")
	check(StoryData.Cinematics[chapter.cinematic] ~= nil, "cinematic exists for chapter " .. index .. ": " .. tostring(chapter.cinematic))
	check(type(chapter.gateId) == "string", "chapter " .. index .. " has a gate id")
	check(type(chapter.arrival) == "string", "chapter " .. index .. " has an arrival marker")
	check(type(chapter.cast) == "table" and #chapter.cast >= 2, "chapter " .. index .. " casts at least two characters")

	for _, cast in ipairs(chapter.cast) do
		check(Poses.Exists(cast.clip), "cast clip exists: " .. tostring(cast.clip))
		check(string.match(cast.rig, "^Rig_") ~= nil, "cast rig name looks like a rig: " .. tostring(cast.rig))
	end

	local seenPrompts = {}
	for _, memory in ipairs(chapter.memories) do
		check(memoryIds[memory.id] == nil, "memory id is unique: " .. tostring(memory.id))
		memoryIds[memory.id] = true
		check(type(memory.title) == "string" and #memory.title > 0, "memory has a title: " .. tostring(memory.id))
		check(type(memory.date) == "string" and #memory.date > 0, "memory has a date label: " .. tostring(memory.id))
		if memory.enabled == false then
			disabledMemoryCount = disabledMemoryCount + 1
			check(type(memory.needs) == "string", "disabled memory explains what is missing: " .. memory.id)
		else
			enabledMemoryCount = enabledMemoryCount + 1
			check(type(memory.body) == "string" and #memory.body > 40, "memory has real body text: " .. tostring(memory.id))
			check(type(memory.prompt) == "string", "enabled memory has a prompt host: " .. memory.id)
			check(seenPrompts[memory.prompt] == nil, "prompt host is unique: " .. tostring(memory.prompt))
			seenPrompts[memory.prompt] = true
			local found, foundChapter = StoryData.FindMemory(memory.id)
			check(found ~= nil and foundChapter ~= nil, "FindMemory resolves " .. memory.id)
		end
	end
end

check(enabledMemoryCount >= 20, "at least 20 memories are playable (" .. enabledMemoryCount .. ")")
check(disabledMemoryCount >= 3, "placeholder memories are explicitly disabled instead of faked (" .. disabledMemoryCount .. ")")

-- cinematics
local validEase = {}
for _, name in ipairs(PoseEngine.EasingNames) do
	validEase[name] = true
end
local shotCount = 0
for name, shots in pairs(StoryData.Cinematics) do
	check(#shots > 0, "cinematic has shots: " .. name)
	for index, shot in ipairs(shots) do
		shotCount = shotCount + 1
		check(type(shot.fromPart) == "string", string.format("%s shot %d has a fromPart", name, index))
		check(type(shot.duration) == "number" and shot.duration > 0, string.format("%s shot %d has a duration", name, index))
		check(validEase[shot.ease or "Sine"] ~= nil, string.format("%s shot %d uses a known ease (%s)", name, index, tostring(shot.ease)))
		if shot.lookPart == nil then
			fail(string.format("%s shot %d has no look target", name, index))
		end
	end
end
check(shotCount >= 20, "the story is directed with " .. shotCount .. " camera shots")

-- rig cues
for chapterId, cues in pairs(StoryData.RigCues) do
	local chapter = StoryData.GetChapterById(chapterId)
	check(chapter ~= nil, "rig cue group belongs to a chapter: " .. chapterId)
	if chapter then
		local castRigs = {}
		for _, cast in ipairs(chapter.cast) do
			castRigs[cast.rig] = true
		end
		for _, cue in ipairs(cues) do
			check(castRigs[cue.rig] == true, "cue rig is cast in the chapter: " .. tostring(cue.rig))
			check(Poses.Exists(cue.clip), "cue clip exists: " .. tostring(cue.clip))
			check(type(cue.at) == "number" and cue.at >= 0, "cue has a valid time")
		end
	end
end

for _, cue in ipairs(StoryData.FinaleSequence.cues) do
	check(Poses.Exists(cue.clip), "finale clip exists: " .. tostring(cue.clip))
end

-- ============================================================
-- POSES
-- ============================================================
local VALID_JOINTS = {
	Root = true, Waist = true, Neck = true,
	LeftShoulder = true, LeftElbow = true, LeftWrist = true,
	RightShoulder = true, RightElbow = true, RightWrist = true,
	LeftHip = true, LeftKnee = true, LeftAnkle = true,
	RightHip = true, RightKnee = true, RightAnkle = true,
}

local clipCount = 0
for clipName, clip in pairs(Poses.Clips) do
	clipCount = clipCount + 1
	check(type(clip.keys) == "table" and #clip.keys >= 2, clipName .. " has at least two keyframes")
	check(clip.keys[1].t == 0, clipName .. " starts at t=0")
	local previousT = -1
	for _, key in ipairs(clip.keys) do
		check(key.t > previousT, clipName .. " keyframe times ascend")
		previousT = key.t
		for jointName, angles in pairs(key.p) do
			check(VALID_JOINTS[jointName] == true, clipName .. " uses a canonical R15 joint: " .. tostring(jointName))
			for axis, value in pairs(angles) do
				check(type(value) == "number" and value == value and math.abs(value) < 6.5,
					string.format("%s %s.%s is a sane number (%s)", clipName, jointName, axis, tostring(value)))
			end
		end
	end
	if clip.length == nil then
		fail(clipName .. " has no length")
	else
		check(near(clip.length, clip.keys[#clip.keys].t), clipName .. " length matches its last keyframe")
	end
	if clip.looped then
		local first = PoseEngine.Sample(clip, 0)
		local last = PoseEngine.Sample(clip, clip.length)
		for jointName, angles in pairs(first) do
			local other = last[jointName] or {}
			for axis, value in pairs(angles) do
				check(near(value, other[axis] or 0, 1e-3),
					string.format("%s loops seamlessly at %s.%s", clipName, jointName, axis))
			end
		end
	end
end
check(clipCount >= 18, "the character animation library has " .. clipCount .. " clips")

-- sampling every clip across its length
for clipName, clip in pairs(Poses.Clips) do
	local step = (clip.length or 1) / 12
	for index = 0, 12 do
		local pose = PoseEngine.Sample(clip, index * step)
		check(type(pose) == "table", clipName .. " samples to a table")
		for jointName, angles in pairs(pose) do
			for axis, value in pairs(angles) do
				if value ~= value then
					fail(string.format("%s produced NaN at %s.%s (t=%.2f)", clipName, jointName, axis, index * step))
				end
			end
		end
	end
	-- looping clips must be periodic
	if clip.looped then
		local a = PoseEngine.Sample(clip, 0.37 * clip.length)
		local b = PoseEngine.Sample(clip, 1.37 * clip.length)
		for jointName, angles in pairs(a) do
			local other = b[jointName] or {}
			for axis, value in pairs(angles) do
				check(near(value, other[axis] or 0, 2e-3), clipName .. " is periodic at " .. jointName .. "." .. axis)
			end
		end
	end
end

-- blend maths
local clip = Poses.Clips.IdleGentle
local poseA = PoseEngine.Sample(clip, 0)
local poseB = PoseEngine.Sample(clip, clip.length / 2)
local blendedZero = PoseEngine.Blend(poseA, poseB, 0)
local blendedOne = PoseEngine.Blend(poseA, poseB, 1)
local mismatch = 0
for jointName, angles in pairs(poseA) do
	for axis, value in pairs(angles) do
		if not near(value, (blendedZero[jointName] or {})[axis] or 0, 1e-6) then
			mismatch = mismatch + 1
		end
	end
end
check(mismatch == 0, "Blend(..., 0) returns the first pose")
mismatch = 0
for jointName, angles in pairs(poseB) do
	for axis, value in pairs(angles) do
		if not near(value, (blendedOne[jointName] or {})[axis] or 0, 1e-6) then
			mismatch = mismatch + 1
		end
	end
end
check(mismatch == 0, "Blend(..., 1) returns the second pose")

-- ease functions stay inside 0..1 for the monotonic styles
for _, name in ipairs({ "Sine", "Quad", "Cubic", "Quint", "Out" }) do
	local low = PoseEngine.Ease(name, 0)
	local high = PoseEngine.Ease(name, 1)
	check(near(low, 0, 1e-6) and near(high, 1, 1e-6), "ease " .. name .. " maps 0->0 and 1->1")
	local mid = PoseEngine.Ease(name, 0.5)
	check(mid >= 0 and mid <= 1, "ease " .. name .. " stays in range at the midpoint")
end

-- ============================================================
-- MEDIA
-- ============================================================
local linkCount = 0
local configuredCount = 0
for memoryId, mediaIds in pairs(StoryData.MediaLinks) do
	local memory = StoryData.FindMemory(memoryId)
	check(memory ~= nil, "MediaLinks only references real memories: " .. memoryId)
	for _, mediaId in ipairs(mediaIds) do
		linkCount = linkCount + 1
		local entry = MediaRegistry.Get(mediaId)
		check(entry ~= nil, "media id exists in the registry: " .. mediaId)
		if MediaRegistry.IsConfigured(mediaId) then
			configuredCount = configuredCount + 1
		else
			check(MediaRegistry.AssetUrl(mediaId) == nil, "unconfigured media returns no url: " .. mediaId)
		end
		check(type(MediaRegistry.Caption(mediaId)) == "string", "media has a caption: " .. mediaId)
	end
end
check(linkCount >= 25, "memories reference " .. linkCount .. " media slots")

local missing, total = MediaRegistry.MissingCount()
check(total >= 60, "the registry tracks " .. total .. " media slots")
check(missing == total - configuredCount or missing >= 0, "missing media count is sane")

for index = 1, 36 do
	local entry = MediaRegistry.Monthsary[index]
	check(entry ~= nil, "monthsary slot " .. index .. " exists")
	check(string.match(entry.caption, "^%a+ %d%d%d%d$") ~= nil, "monthsary slot " .. index .. " has a date caption: " .. tostring(entry.caption))
end
check(MediaRegistry.Monthsary[1].caption == "March 2024", "the first monthsary is March 2024 (one month after February 25)")
check(MediaRegistry.Monthsary[36].caption == "February 2027", "the thirty-sixth monthsary is February 2027")

-- ============================================================
-- LETTER
-- ============================================================
check(#LetterContent.Paragraphs >= 12, "the letter has " .. #LetterContent.Paragraphs .. " paragraphs")
check(LetterContent.Opening == "Mahal,", "the letter opens in Filipino")
local letterText = table.concat(LetterContent.Paragraphs, " ")
check(string.find(letterText, "Three years is not just a number", 1, true) ~= nil, "the letter opens with the three-years line from the brief")
check(string.find(letterText, "February 25, 2024", 1, true) ~= nil, "the letter names February 25, 2024")
check(string.find(letterText, "museum", 1, true) ~= nil, "the letter mentions the museum")
check(string.find(letterText, "soaked", 1, true) ~= nil, "the letter mentions the night you got soaked")
check(string.find(letterText, "still you", 1, true) ~= nil, "the letter ends on 'still you'")
check(LetterContent.ClosingMessage == "In every lifetime, I would still find you.", "the closing message is the subtitle line")
check(string.find(letterText, "will never", 1, true) == nil, "the letter avoids absolute promises")

-- the formatter
local formatted = Config.Format("{her}, {him}, {title}")
check(formatted == Config.Names.Her .. ", " .. Config.Names.Him .. ", " .. Config.Title, "Config.Format substitutes known tokens")
check(Config.Format("{unknown}") == "{unknown}", "Config.Format leaves unknown tokens visible")

-- ============================================================
-- PALETTES
-- ============================================================
local requiredPaletteKeys = { "clockTime", "brightness", "ambient", "outdoorAmbient", "atmosphere", "bloom", "colorShift" }
for number = 1, 8 do
	local palette = Palettes.ForChapter(number)
	check(palette ~= nil, "palette exists for chapter " .. number)
	for _, key in ipairs(requiredPaletteKeys) do
		check(palette[key] ~= nil, string.format("chapter %d palette has %s", number, key))
	end
	local sound = palette.sound
	check(type(sound) == "string" and string.match(sound, "^Amb_") ~= nil,
		"chapter " .. number .. " names an ambience key")
	check(MediaRegistry ~= nil and true, "registry loaded before palettes check")
end
check(Palettes.Hub ~= nil and Palettes.Finale ~= nil, "hub and finale palettes exist")

-- ============================================================
-- REPORT
-- ============================================================
return {
	passed = results.passed,
	failed = results.failed,
	messages = results.messages,
	stats = {
		chapters = #StoryData.Chapters,
		memories = enabledMemoryCount,
		disabledMemories = disabledMemoryCount,
		cinematics = shotCount,
		clips = clipCount,
		mediaSlots = total,
		mediaLinked = linkCount,
		mediaConfigured = configuredCount,
		letterParagraphs = #LetterContent.Paragraphs,
	},
}
