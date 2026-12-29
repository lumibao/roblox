--[[
	logic_tests.lua
	Source-level tests for the museum's data and rules, run inside a real Lua VM
	by tools/test_logic.py.

	What this can prove: the content is complete, internally consistent, honest
	about what is missing, chronologically ordered, and that the state rules
	(visited / stars / completion) behave.

	What this cannot prove: that the building looks good, that the camera moves
	well, or that anything renders. That is what docs/QA_PLAYTEST.md is for.
]]

local checks, failures = 0, {}

local function check(condition, message)
	checks = checks + 1
	if not condition then
		table.insert(failures, message)
	end
end

local function checkEqual(actual, expected, message)
	checks = checks + 1
	if actual ~= expected then
		table.insert(failures, message .. " (expected " .. tostring(expected)
			.. ", got " .. tostring(actual) .. ")")
	end
end

local SHARED = SRC_ROOT .. "/ReplicatedStorage/Shared/"
local CONTROLLERS = SRC_ROOT .. "/StarterPlayer/StarterPlayerScripts/Controllers/"

local function loadModule(path)
	local chunk = assert(loadfile(path), "could not load " .. path)
	local result = chunk()
	assert(type(result) == "table", path .. " did not return a table")
	return result
end

local Config = loadModule(SHARED .. "Config.lua")
local Rooms = loadModule(SHARED .. "Rooms.lua")
local Story = loadModule(SHARED .. "Story.lua")
local Letter = loadModule(SHARED .. "Letter.lua")
local Keepsakes = loadModule(SHARED .. "Keepsakes.lua")
local Media = loadModule(SHARED .. "Media.lua")
local Audio = loadModule(SHARED .. "Audio.lua")
local ClientState = loadModule(CONTROLLERS .. "ClientState.lua")

local function wordCount(text)
	local count = 0
	for _ in string.gmatch(text, "%S+") do
		count = count + 1
	end
	return count
end

local function firstYear(text)
	local year = string.match(text or "", "(%d%d%d%d)")
	return tonumber(year)
end

------------------------------------------------------------------- config

check(Config.Title ~= nil and #Config.Title > 4, "config has no title")
check(Config.Subtitle ~= nil and #Config.Subtitle > 4, "config has no subtitle")
check(Config.Names.Her ~= "" and Config.Names.Him ~= "", "config names are empty")
checkEqual(Config.Anniversary.Year, 2027, "anniversary year")
checkEqual(Config.Anniversary.Month, 2, "anniversary month")
checkEqual(Config.Anniversary.Day, 25, "anniversary day")
check(Config.Interaction.PromptDistance > 0, "prompt distance must be positive")
check(type(Config.Colors.Paper) == "table" or type(Config.Colors.Paper) == "string",
	"palette is missing paper colour")

-------------------------------------------------------------------- rooms

local roomIds = { "vestibule", "rotunda", "year1", "year2", "year3", "archive" }
checkEqual(#Rooms.Order, 6, "six rooms are expected")
for _, id in ipairs(roomIds) do
	local definition = Rooms.Get(id)
	check(definition ~= nil, "room missing: " .. id)
	if definition then
		check(definition.Display ~= "", "room has no display name: " .. id)
		check(definition.Subtitle ~= "", "room has no subtitle: " .. id)
		check(definition.Folder ~= "", "room has no folder: " .. id)
		check(definition.Lighting ~= nil, "room has no lighting mood: " .. id)
		if definition.Bounds.Kind == "rect" then
			check(definition.Bounds.MinX < definition.Bounds.MaxX, "rect room has bad X bounds: " .. id)
			check(definition.Bounds.MinZ < definition.Bounds.MaxZ, "rect room has bad Z bounds: " .. id)
		else
			check(definition.Bounds.Radius > 0, "circle room has no radius: " .. id)
		end
	end
end

local function vec(x, z)
	return Vector2.new(x, z)
end

checkEqual(Rooms.WhichAt(vec(0, 0)), "rotunda", "rotunda centre lookup")
checkEqual(Rooms.WhichAt(vec(-90, 0)), "year1", "year one lookup")
checkEqual(Rooms.WhichAt(vec(0, -90)), "year2", "year two lookup")
checkEqual(Rooms.WhichAt(vec(90, 0)), "year3", "year three lookup")
checkEqual(Rooms.WhichAt(vec(0, -170)), "archive", "archive lookup")
checkEqual(Rooms.WhichAt(vec(0, 50)), "vestibule", "vestibule lookup")
checkEqual(Rooms.WhichAt(vec(20, -20)), "rotunda", "fallback lookup")

-------------------------------------------------------------------- story

checkEqual(Story.TotalExhibits, 28, "TotalExhibits")
checkEqual(#Story.Memories, Story.TotalExhibits, "memories match TotalExhibits")
checkEqual(Story.Finale.RequiresExhibits, Story.TotalExhibits,
	"the finale must require every exhibit")

local keys, seen = {}, {}
local counts = {}
local wingsOf = { year1 = 8, year2 = 8, year3 = 8, archive = 4 }
local lastYear = {}

for _, memory in ipairs(Story.Memories) do
	check(memory.key ~= nil, "memory without a key: " .. tostring(memory.title))
	if memory.key then
		check(keys[memory.key] == nil, "duplicate memory key: " .. memory.key)
		keys[memory.key] = true
	end
	check(wingsOf[memory.room] ~= nil, "memory in unknown room: " .. tostring(memory.room))
	counts[memory.room] = (counts[memory.room] or 0) + 1

	check(type(memory.index) == "number" and memory.index >= 1,
		"memory has a bad index: " .. tostring(memory.key))
	local slot = memory.room .. ":" .. tostring(memory.index)
	check(seen[slot] == nil, "two exhibits share a slot: " .. slot)
	seen[slot] = true

	check(memory.title ~= nil and #memory.title > 3, "memory has no title: " .. tostring(memory.key))
	check(#memory.title <= 46, "title is too long for its plaque: " .. memory.title)
	check(memory.date ~= nil and #memory.date > 3, "memory has no date label: " .. tostring(memory.key))
	check(memory.body ~= nil and wordCount(memory.body) >= 45,
		"body is too short to feel like an exhibit: " .. tostring(memory.key))
	check(memory.body ~= nil and wordCount(memory.body) <= 110,
		"body is long enough to crowd the frame: " .. tostring(memory.key))
	check(memory.needs ~= nil and #memory.needs > 8,
		"memory does not say what still needs replacing: " .. tostring(memory.key))

	local year = firstYear(memory.date)
	check(year ~= nil, "date label has no year: " .. tostring(memory.key))
	if year and lastYear[memory.room] then
		check(year >= lastYear[memory.room],
			"dates run backwards in " .. memory.room .. " at " .. tostring(memory.key))
	end
	if year then
		lastYear[memory.room] = year
	end
end

for room, expected in pairs(wingsOf) do
	checkEqual(counts[room] or 0, expected, "exhibit count for " .. room)
end

-- every wing in the museum has exactly 1..8 (or 1..4) with no gaps
for room, expected in pairs(wingsOf) do
	local indices = {}
	for _, memory in ipairs(Story.InRoom(room)) do
		indices[memory.index] = true
	end
	for index = 1, expected do
		check(indices[index] == true, "missing exhibit index " .. room .. ":" .. index)
	end
	checkEqual(#Story.InRoom(room), expected, "InRoom length for " .. room)
end

check(Story.Exhibit("year1", 1) ~= nil, "Exhibit lookup by room/index")
check(Story.Exhibit("year1", 99) == nil, "Exhibit lookup must miss unknown index")
check(Story.ByKey("y1_01") ~= nil, "ByKey lookup")
check(Story.Exhibit("year1", 1.0) ~= nil, "float index must still resolve")
checkEqual(#Story.EmptyFrames, 3, "three honest empty frames")
for _, frame in ipairs(Story.EmptyFrames) do
	check(wingsOf[frame.room] ~= nil, "empty frame in unknown room")
	checkEqual(frame.index, 1, "empty frames use index 1")
	check(#frame.body > 60, "empty frame needs a real explanation")
	check(#frame.needs > 5, "empty frame must say what it is waiting for")
	check(Story.EmptyFrame(frame.room, frame.index) ~= nil, "EmptyFrame lookup")
end

for room in pairs(wingsOf) do
	local wing = Story.Wings[room]
	check(wing ~= nil, "wing has no header: " .. room)
	if wing then
		check(wing.Label ~= "" and wing.Years ~= "" and wing.Opening ~= "",
			"wing header is incomplete: " .. room)
	end
end

-- the closing line the whole piece exists to deliver
check(string.find(Story.Finale.Line, "I would still choose you", 1, true) ~= nil,
	"the finale line is missing or has been altered")
checkEqual(Story.Finale.Subtitle, "February 25, 2027", "finale date label")
checkEqual(#Story.Finale.Stages, 5, "finale stages")

-------------------------------------------------------------------- films

local expectedFilms = { "intro", "year1", "year2", "year3", "archive", "finale" }
for _, name in ipairs(expectedFilms) do
	local film = Story.Cinematics[name]
	check(film ~= nil, "missing film: " .. name)
	if film then
		check(#film.shots >= 2, "film has fewer than two shots: " .. name)
		for _, shot in ipairs(film.shots) do
			check(type(shot.from) == "string" and string.sub(shot.from, 1, 4) == "CAM_",
				"shot has no CAM_ marker: " .. name)
			check(type(shot.look) == "string" and string.sub(shot.look, 1, 5) == "LOOK_",
				"shot has no LOOK_ marker: " .. name)
			check(shot.duration >= 3 and shot.duration <= 12,
				"shot duration is outside a watchable range: " .. name)
			check(shot.fov >= 30 and shot.fov <= 80, "shot fov is outside a sane range: " .. name)
			check(#shot.line > 10, "shot has no subtitle: " .. name)
		end
	end
end

-- every wing that has a film is one the room tracker can report
for _, id in ipairs(roomIds) do
	local definition = Rooms.Get(id)
	if definition.Cinematic then
		check(Story.Cinematics[definition.Cinematic] ~= nil,
			"room points at a missing film: " .. id)
	end
end

------------------------------------------------------------------- letter

checkEqual(#Letter.Paragraphs, 14, "letter paragraph count")
check(Letter.WordCount() >= 380, "the letter is shorter than a letter should be")
check(Letter.Title ~= "" and Letter.Signature ~= "", "letter title/signature")
checkEqual(Letter.DateLabel, "February 25, 2027", "letter date label")
for index, paragraph in ipairs(Letter.Paragraphs) do
	check(#paragraph > 40, "paragraph " .. index .. " is too short")
	check(wordCount(paragraph) <= 90, "paragraph " .. index .. " is too long")
end
checkEqual(Letter.Paragraphs[#Letter.Paragraphs], Story.Finale.Line,
	"the letter must end with the line the finale shows")

-- the letter must not promise anything the author cannot deliver
local forbidden = { "promise you a house", "guarantee", "forever and always",
	"my everything", "soulmate", "you complete me" }
for _, phrase in ipairs(forbidden) do
	local lower = string.lower(table.concat(Letter.Paragraphs, " "))
	check(string.find(lower, phrase, 1, true) == nil,
		"letter contains a cliché or a promise it cannot keep: " .. phrase)
end

---------------------------------------------------------------- keepsakes

checkEqual(Keepsakes.Count, 12, "keepsake count")
checkEqual(#Keepsakes.All, 12, "keepsake list length")
local starIndices = {}
for _, star in ipairs(Keepsakes.All) do
	check(starIndices[star.index] == nil, "duplicate keepsake index")
	starIndices[star.index] = true
	check(#star.name > 4, "keepsake has no name")
	check(#star.hint > 12, "keepsake has no useful hint")
	check(Keepsakes.Get(star.index) ~= nil, "keepsake lookup")
end
for index = 1, 12 do
	check(starIndices[index] == true, "keepsake index gap at " .. index)
end

-------------------------------------------------------------------- media

local summary = Media.Summary()
checkEqual(summary.total, #Story.Memories, "one media slot per exhibit")
checkEqual(summary.photos, 0, "no photographs should be claimed before upload")
checkEqual(summary.videos, 0, "no videos should be claimed before upload")
for _, memory in ipairs(Story.Memories) do
	check(Media.Slots[memory.key] ~= nil, "no media slot for " .. memory.key)
	check(Media.HasPhoto(memory.key) == false, "photo not actually supplied: " .. memory.key)
end
check(Media.For("nope") == nil, "unknown media key must return nil")

-------------------------------------------------------------------- audio

local audioSummary = Audio.Summary()
checkEqual(audioSummary.total, 13, "audio cue count")
checkEqual(audioSummary.filled, 0, "no audio ids should be claimed before upload")
for _, roomId in ipairs(roomIds) do
	local cue = Audio.RoomAmbience[roomId]
	check(cue ~= nil, "room has no ambience cue: " .. roomId)
	if cue then
		check(Audio.Get(cue) ~= nil, "ambience cue is missing: " .. cue)
	end
end
for _, key in ipairs({ "music_intro", "music_wing", "music_finale", "sfx_frame",
	"sfx_star", "sfx_lid", "sfx_letter" }) do
	check(Audio.Get(key) ~= nil, "missing cue: " .. key)
end

-------------------------------------------------------------- state rules

ClientState.Apply({
	visited = { "year1:1", "year1:2", "year2:5" },
	stars = { 1, 4 },
	visitedCount = 3,
	starCount = 2,
	guestbook = "test",
	sessionOnly = true,
	total = 28,
	complete = false,
})
checkEqual(ClientState.Count(), 3, "visited count from snapshot")
checkEqual(ClientState.StarCount(), 2, "star count from snapshot")
check(ClientState.IsVisited("year1", 1) == true, "visited lookup")
check(ClientState.IsVisited("year1", 1.0) == true, "visited lookup with float index")
check(ClientState.IsVisited("year1", 9) == false, "unvisited lookup")
check(ClientState.HasStar(4) == true, "star lookup")
check(ClientState.HasStar(2) == false, "missing star lookup")
check(ClientState.Complete() == false, "completion must not be claimed early")
checkEqual(ClientState.Snapshot().guestbook, "test", "guestbook round trip")

local notified = 0
local disconnect = ClientState.Changed(function()
	notified = notified + 1
end)
ClientState.Apply({ visited = {}, stars = {}, visitedCount = 0, starCount = 0, total = 28 })
checkEqual(notified, 1, "state listeners are notified")
checkEqual(ClientState.Count(), 0, "state resets cleanly")
disconnect()
ClientState.Apply({ visited = {}, stars = {}, visitedCount = 0, starCount = 0, total = 28 })
checkEqual(notified, 1, "disconnected listener is not called")

ClientState.MarkSessionSeen("film_year1")
check(ClientState.SessionSeen("film_year1") == true, "session flag set")
check(ClientState.SessionSeen("film_year2") == false, "session flag not set")

-- progress arithmetic used by the catalogue bar
local function fraction(count)
	return math.clamp(count / Story.TotalExhibits, 0, 1)
end
checkEqual(fraction(0), 0, "progress at zero")
checkEqual(fraction(14), 14 / 28, "progress at half")
checkEqual(fraction(28), 1, "progress at completion")
checkEqual(fraction(40), 1, "progress never exceeds 1")

-- cross-module rules the runtime depends on
for _, memory in ipairs(Story.Memories) do
	check(Media.Slots[memory.key] ~= nil,
		"exhibit has no photographs slot: " .. memory.key)
	check(Story.Cinematics[memory.room] ~= nil,
		"wing has no arrival film: " .. memory.room)
end

-------------------------------------------------------------------- report

print(string.format("%d checks run", checks))
if #failures > 0 then
	for _, message in ipairs(failures) do
		print("  FAIL  " .. message)
	end
	print(string.format("%d FAILED", #failures))
	error("logic tests failed", 0)
end
print(string.format("%d checks passed, 0 failed", checks))
