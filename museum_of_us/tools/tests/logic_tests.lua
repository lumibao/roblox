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
checkEqual(audioSummary.total, 45, "audio cue count (13 interior + 32 world)")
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


--------------------------------------------------------------------- world
-- The open world's data has to be as honest as the museum's: every memory
-- has something to replace, every district has bounds, every person has
-- something to say, every hidden place is inside its own district.

local World = loadModule(SHARED .. "World.lua")
local DayNight = loadModule(SHARED .. "DayNight.lua")

checkEqual(World.TotalDistricts, 21, "twenty-one districts")
checkEqual(World.TotalMemories, 72, "seventy-two discoverable memories")
checkEqual(#World.DistrictOrder, 21, "district order lists all twenty-one")
checkEqual(#World.Memories, 72, "memory table length matches the total")
checkEqual(#World.Secrets, 12, "twelve hidden places")
checkEqual(#World.Quests, 5, "five optional quests")

local foundDistricts = {}
for _, id in ipairs(World.DistrictOrder) do
	local district = World.Districts[id]
	check(district ~= nil, "district missing from table: " .. id)
	if district then
		foundDistricts[id] = true
		check(#district.Label > 0, "district has no label: " .. id)
		check(#district.Subtitle > 0, "district has no subtitle: " .. id)
		check(#district.Arrival > 0, "district has no arrival line: " .. id)
		check(district.Bounds.MinX < district.Bounds.MaxX,
			"district has an empty x rectangle: " .. id)
		check(district.Bounds.MinZ < district.Bounds.MaxZ,
			"district has an empty z rectangle: " .. id)
		check(district.Film ~= nil and district.Soundscape ~= nil,
			"district has no film or soundscape: " .. id)
		check(Audio.Get(district.Soundscape) ~= nil,
			"district soundscape has no cue: " .. id)
	end
end

local memoryKeys = {}
for _, memory in ipairs(World.Memories) do
	check(memoryKeys[memory.key] == nil, "duplicate memory key: " .. tostring(memory.key))
	memoryKeys[memory.key] = true
	check(foundDistricts[memory.district] == true,
		"memory in unknown district: " .. tostring(memory.key))
	check(#memory.title > 0, "memory has no title: " .. tostring(memory.key))
	check(#memory.body > 40, "memory body is too thin: " .. tostring(memory.key))
	check(#memory.needs > 10, "memory does not say what to replace: " .. tostring(memory.key))
	check(#memory.object > 3, "memory does not say what the object is: " .. tostring(memory.key))
	check(Media.World[memory.key] ~= nil,
		"memory has no photograph slot: " .. tostring(memory.key))
end
checkEqual(World.Memory("w_garden_1") ~= nil, true, "World.Memory finds a key")
checkEqual(World.Memory("nope"), nil, "World.Memory rejects an unknown key")

-- every district with objects has at least three of them
for _, id in ipairs(World.DistrictOrder) do
	check(#World.MemoriesIn(id) >= 3,
		"district has fewer than three memory objects: " .. id)
end

-- people
local npcCount = 0
for id, npc in pairs(World.Npcs) do
	npcCount = npcCount + 1
	check(#npc.Title > 0, "npc has no title: " .. id)
	check(#npc.Where > 0, "npc does not say where it stands: " .. id)
	check(#npc.Lines >= 3, "npc has fewer than three things to say: " .. id)
	for _, line in ipairs(npc.Lines) do
		check(#line > 10, "npc line is too short in " .. id)
	end
end
checkEqual(npcCount, 23, "twenty-three people in the world")

-- hidden places: inside their district, with a radius and something to say
for _, secret in ipairs(World.Secrets) do
	local district = World.Districts[secret.district]
	check(district ~= nil, "secret in unknown district: " .. secret.id)
	if district then
		local b = district.Bounds
		check(secret.X >= b.MinX and secret.X <= b.MaxX
			and secret.Z >= b.MinZ and secret.Z <= b.MaxZ,
			"secret is outside its district: " .. secret.id)
	end
	check(secret.Radius >= 10, "secret radius is too small: " .. secret.id)
	check(#secret.title > 0 and #secret.body > 0, "secret is empty: " .. secret.id)
end
checkEqual(World.Secret("secret_pier") ~= nil, true, "World.Secret finds an id")

-- quests
local questKinds = { districts = true, exhibits = true, stars = true, memories = true, secrets = true }
for _, quest in ipairs(World.Quests) do
	check(questKinds[quest.kind] == true, "quest has an unknown kind: " .. quest.id)
	check(#quest.desc > 10 and #quest.reward > 5, "quest is under-written: " .. quest.id)
end
checkEqual(World.Quest("the_long_way") ~= nil, true, "World.Quest finds an id")


-- ---------------------------------------------------------------- second ring --
-- The twelve districts added after the first build. Each one has to carry the
-- same furniture as the originals: words, a film, a bed of sound, memory slots.

local MEDIA = loadModule(SHARED .. "Media.lua")
local AUDIO = loadModule(SHARED .. "Audio.lua")
local secondRing = { "beginning", "conversations", "atelier", "sound", "monthsary",
	"theater", "festival", "distance", "citylights", "seasons",
	"observatory", "infinite" }

for _, id in ipairs(secondRing) do
	local district = World.Districts[id]
	check(district ~= nil, "second ring district is missing: " .. id)
	if district then
		check(#district.Label > 3, "district has no label: " .. id)
		check(#district.Subtitle > 20, "district has no subtitle: " .. id)
		check(#district.Arrival > 20, "district has no arrival line: " .. id)
		check(World.Cinematics[district.Film] ~= nil, "district film is missing: " .. id)
		local film = World.Cinematics[district.Film]
		check(film ~= nil and #film.shots >= 2, "district film is too short: " .. id)
		check(AUDIO.Cues[district.Soundscape] ~= nil, "no ambience cue for: " .. id)
		check(AUDIO.RoomAmbience[id] == district.Soundscape,
			"room ambience does not match the district: " .. id)
		local inDistrict = World.MemoriesIn(id)
		check(#inDistrict >= 3, "district has too few memory objects: " .. id)
		for _, memory in ipairs(inDistrict) do
			check(MEDIA.World[memory.key] ~= nil, "no media slot for " .. memory.key)
			check(#memory.needs > 10, "memory has no needs line: " .. memory.key)
			check(memory.district == id, "memory is filed under the wrong district: " .. memory.key)
		end
	end
end

local districtCount = 0
for _ in pairs(World.Districts) do
	districtCount = districtCount + 1
end
checkEqual(districtCount, #World.DistrictOrder, "every district is in the order list")
checkEqual(#World.MemoriesIn("seasons"), 4, "the valley of seasons has four objects")
check(AUDIO.Cues.music_theater ~= nil, "the theater has no theme cue")
check(AUDIO.Cues.music_festival ~= nil, "the festival has no theme cue")
check(World.Quest("the_hidden") ~= nil, "the hidden places quest is missing")

-- The gate list, the connector graph and the bounds all come from one build, so
-- the only thing worth re-checking here is that no two districts overlap.
for firstIndex, first in ipairs(World.DistrictOrder) do
	for secondIndex = firstIndex + 1, #World.DistrictOrder do
		local other = World.DistrictOrder[secondIndex]
		local a = World.Districts[first].Bounds
		local b = World.Districts[other].Bounds
		local apart = a.MaxX <= b.MinX or b.MaxX <= a.MinX
			or a.MaxZ <= b.MinZ or b.MaxZ <= a.MinZ
		check(apart, "two districts overlap: " .. first .. " and " .. other)
	end
end

-- district arithmetic
checkEqual(World.DistrictAt(-1500, 300), nil, "open country is not a district")
checkEqual(World.DistrictAt(0, 150), "plaza", "the forecourt is the plaza")
checkEqual(World.DistrictAt(-470, 300), "school", "the school is where the school is")
checkEqual(World.DistrictAt(0, -1200), "garden", "the garden is at the end")

-- films: every district has at least two shots, and the garden finale has three
for _, id in ipairs(World.DistrictOrder) do
	local film = World.Cinematics[id]
	check(film ~= nil, "district has no film: " .. id)
	if film then
		check(#film.shots >= 2, "district film has fewer than two shots: " .. id)
		for _, shot in ipairs(film.shots) do
			check(type(shot.from) == "string" and type(shot.look) == "string",
				"shot has no camera or look marker in " .. id)
			check(shot.duration ~= nil and shot.duration > 1.0,
				"shot duration is wrong in " .. id)
		end
	end
end
check(#World.GardenFinale.Shots >= 3, "the garden finale is at least three shots")
check(#World.GardenFinale.Letter.Body > 60, "the garden letter has no body")

-- weather and the clock
for _, key in ipairs(World.Weather.Order) do
	check(World.Weather.Presets[key] ~= nil, "weather preset missing: " .. key)
	check(World.WeatherLines[key] ~= nil, "weather has no line: " .. key)
end
check(World.Clock.SecondsPerHour > 0, "the clock has no speed")
check(World.Clock.NightFrom > World.Clock.NightTo, "the night window is inverted")

-- the sky has to be finite at every hour, or Lighting gets NaN
for hour = 0, 23 do
	for _, key in ipairs(World.Weather.Order) do
		local props = DayNight.Properties(hour + 0.5, World.Weather.Presets[key])
		check(props.ClockTime == hour + 0.5, "clock time drifted")
		check(props.Brightness == props.Brightness and props.Brightness >= 0,
			"brightness is not a number at " .. tostring(hour))
		check(props.FogStart < props.FogEnd, "fog is inverted at hour " .. tostring(hour))
		check(props.Ambient.R >= 0 and props.Ambient.R <= 1,
			"ambient colour out of range at hour " .. tostring(hour))
	end
end
checkEqual(DayNight.IsNight(22), true, "22:00 is night")
checkEqual(DayNight.IsNight(12), false, "noon is not night")
checkEqual(DayNight.Label(9.5), "09:30", "clock labels read 24-hour time")
check(DayNight.SunHeight(12) > 0.9, "the sun is highest at noon")
checkEqual(DayNight.SunHeight(2), 0, "no sun at two in the morning")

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
