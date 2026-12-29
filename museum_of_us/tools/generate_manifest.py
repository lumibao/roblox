#!/usr/bin/env python3
"""Writes assets/ASSET_MANIFEST.json from the Luau content modules.

    .venv/bin/python tools/generate_manifest.py

The manifest is generated, never hand-edited: it is the answer to "what does
this museum contain, and what is still missing". It is built by running the real
Story/Letter/Media/Audio/Keepsakes modules in a Lua VM, so it cannot drift out of
sync with the place.
"""

import json
import pathlib
import sys

SHARED_TOOLS = pathlib.Path(__file__).resolve().parents[2] / "shared"
if str(SHARED_TOOLS) not in sys.path:
    sys.path.insert(0, str(SHARED_TOOLS))

try:
    import lupa
except ImportError:
    print("lupa is required: .venv/bin/pip install lupa")
    sys.exit(2)

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
OUT = ROOT / "assets" / "ASSET_MANIFEST.json"

SHIM = r"""
math.clamp = function(v, lo, hi) if v < lo then return lo end if v > hi then return hi end return v end
Color3 = {}
function Color3.fromRGB(r, g, b) return { R = r / 255, G = g / 255, B = b / 255 } end
Vector2 = {}
function Vector2.new(x, z) return { X = x, Y = 0, Z = z, Magnitude = math.sqrt(x * x + z * z) } end
Enum = setmetatable({}, { __index = function(self, key)
	local group = setmetatable({}, { __index = function(_, member) return key .. "." .. member end })
	self[key] = group
	return group
end })
function warn() end

local Shared = SRC_ROOT .. "/ReplicatedStorage/Shared/"
local function load(name)
	local chunk = assert(loadfile(Shared .. name .. ".lua"))
	return chunk()
end

local Config = load("Config")
local Story = load("Story")
local Letter = load("Letter")
local Keepsakes = load("Keepsakes")
local Media = load("Media")
local Audio = load("Audio")
local Rooms = load("Rooms")
local World = load("World")
local DayNight = load("DayNight")

local function words(text)
	local count = 0
	for _ in string.gmatch(text, "%S+") do count = count + 1 end
	return count
end

local function escape(value)
	local text = tostring(value)
	text = string.gsub(text, "\\", "\\\\")
	text = string.gsub(text, "\"", "\\\"")
	text = string.gsub(text, "\n", "\\n")
	text = string.gsub(text, "\r", "")
	text = string.gsub(text, "\t", " ")
	return text
end

local out = {}
local function raw(text) table.insert(out, text) end
local function key(name) raw("\"" .. escape(name) .. "\":") end
local function str(value) raw("\"" .. escape(value) .. "\"") end

raw("{")
key("generated_by") str("tools/generate_manifest.py") raw(",")
key("title") str(Config.Title) raw(",")
key("subtitle") str(Config.Subtitle) raw(",")
key("anniversary") str(Config.Anniversary.Label) raw(",")

key("counts") raw("{")
key("exhibits") raw(tostring(#Story.Memories)) raw(",")
key("empty_frames") raw(tostring(#Story.EmptyFrames)) raw(",")
key("wings") raw(tostring(#Rooms.Order)) raw(",")
key("keepsakes") raw(tostring(Keepsakes.Count)) raw(",")
key("films") raw(tostring((function() local n = 0 for _ in pairs(Story.Cinematics) do n = n + 1 end return n end)())) raw(",")
key("camera_shots") raw(tostring((function() local n = 0 for _, f in pairs(Story.Cinematics) do n = n + #f.shots end return n end)())) raw(",")
key("media_slots") raw(tostring(Media.Summary().total)) raw(",")
key("audio_cues") raw(tostring(Audio.Summary().total)) raw(",")
key("exhibit_words") raw(tostring((function() local n = 0 for _, m in ipairs(Story.Memories) do n = n + words(m.body) end return n end)())) raw(",")
key("letter_paragraphs") raw(tostring(#Letter.Paragraphs)) raw(",")
key("letter_words") raw(tostring(Letter.WordCount())) raw(",")
key("districts") raw(tostring(World.TotalDistricts)) raw(",")
key("world_memories") raw(tostring(World.TotalMemories)) raw(",")
key("world_media_slots") raw(tostring((function() local n = 0 for _ in pairs(Media.World) do n = n + 1 end return n end)())) raw(",")
key("secrets") raw(tostring(#World.Secrets)) raw(",")
key("npcs") raw(tostring((function() local n = 0 for _ in pairs(World.Npcs) do n = n + 1 end return n end)())) raw(",")
key("quests") raw(tostring(#World.Quests)) raw(",")
key("district_shots") raw(tostring((function() local n = 0 for _, f in pairs(World.Cinematics) do n = n + #f.shots end return n end)()))
raw("},")

key("districts") raw("[")
for index, id in ipairs(World.DistrictOrder) do
	if index > 1 then raw(",") end
	local district = World.Districts[id]
	raw("{")
	key("id") str(id) raw(",")
	key("label") str(district.Label) raw(",")
	key("subtitle") str(district.Subtitle) raw(",")
	key("arrival") str(district.Arrival) raw(",")
	key("memories") raw(tostring(#World.MemoriesIn(id))) raw(",")
	key("bounds") raw("[" .. tostring(district.Bounds.MinX) .. "," .. tostring(district.Bounds.MaxX)
		.. "," .. tostring(district.Bounds.MinZ) .. "," .. tostring(district.Bounds.MaxZ) .. "]")
	raw("}")
end
raw("],")

key("world_memories") raw("[")
for index, memory in ipairs(World.Memories) do
	if index > 1 then raw(",") end
	local slot = Media.World[memory.key] or {}
	raw("{")
	key("key") str(memory.key) raw(",")
	key("district") str(memory.district) raw(",")
	key("title") str(memory.title) raw(",")
	key("object") str(memory.object) raw(",")
	key("words") raw(tostring(words(memory.body))) raw(",")
	key("photo") str(slot.photo or "") raw(",")
	key("voice") str(slot.voice or "") raw(",")
	key("needs") str(memory.needs) raw(",")
	key("has_photo") raw((slot.photo or "") ~= "" and "true" or "false")
	raw("}")
end
raw("],")

key("secrets") raw("[")
for index, secret in ipairs(World.Secrets) do
	if index > 1 then raw(",") end
	raw("{")
	key("id") str(secret.id) raw(",")
	key("district") str(secret.district) raw(",")
	key("title") str(secret.title) raw(",")
	key("body") str(secret.body)
	raw("}")
end
raw("],")

key("npcs") raw("[")
local npcIds = {}
for id in pairs(World.Npcs) do table.insert(npcIds, id) end
table.sort(npcIds)
for index, id in ipairs(npcIds) do
	if index > 1 then raw(",") end
	local npc = World.Npcs[id]
	raw("{")
	key("id") str(id) raw(",")
	key("title") str(npc.Title) raw(",")
	key("where") str(npc.Where) raw(",")
	key("lines") raw(tostring(#npc.Lines))
	raw("}")
end
raw("],")

key("quests") raw("[")
for index, quest in ipairs(World.Quests) do
	if index > 1 then raw(",") end
	raw("{")
	key("id") str(quest.id) raw(",")
	key("title") str(quest.title) raw(",")
	key("kind") str(quest.kind) raw(",")
	key("desc") str(quest.desc) raw(",")
	key("reward") str(quest.reward)
	raw("}")
end
raw("],")

key("missing") raw("{")
key("photographs") raw(tostring(Media.Summary().total - Media.Summary().photos)) raw(",")
key("videos") raw(tostring(Media.Summary().total - Media.Summary().videos)) raw(",")
key("audio") raw(tostring(Audio.Summary().total - Audio.Summary().filled)) raw(",")
key("world_photographs") raw(tostring((function()
	local n = 0
	for _, slot in pairs(Media.World) do
		if slot.photo == "" then n = n + 1 end
	end
	return n
end)()))
raw("},")

key("wings") raw("{")
local wingOrder = { "year1", "year2", "year3", "archive" }
for index, id in ipairs(wingOrder) do
	if index > 1 then raw(",") end
	key(id) raw("{")
	key("label") str(Story.Wings[id].Label) raw(",")
	key("years") str(Story.Wings[id].Years) raw(",")
	key("exhibits") raw(tostring(#Story.InRoom(id)))
	raw("}")
end
raw("},")

key("exhibits") raw("[")
for index, memory in ipairs(Story.Memories) do
	if index > 1 then raw(",") end
	raw("{")
	key("key") str(memory.key) raw(",")
	key("room") str(memory.room) raw(",")
	key("index") raw(tostring(memory.index)) raw(",")
	key("title") str(memory.title) raw(",")
	key("date") str(memory.date) raw(",")
	key("words") raw(tostring(words(memory.body))) raw(",")
	key("photo") str(Media.Photo(memory.key)) raw(",")
	key("video") str(Media.Video(memory.key)) raw(",")
	key("needs") str(memory.needs) raw(",")
	key("has_photo") raw(Media.HasPhoto(memory.key) and "true" or "false")
	raw("}")
end
raw("],")

key("empty_frames") raw("[")
for index, frame in ipairs(Story.EmptyFrames) do
	if index > 1 then raw(",") end
	raw("{")
	key("room") str(frame.room) raw(",")
	key("index") raw(tostring(frame.index)) raw(",")
	key("needs") str(frame.needs)
	raw("}")
end
raw("],")

key("audio") raw("[")
local cueNames = {}
for name in pairs(Audio.Cues) do table.insert(cueNames, name) end
table.sort(cueNames)
for index, name in ipairs(cueNames) do
	if index > 1 then raw(",") end
	local cue = Audio.Cues[name]
	raw("{")
	key("cue") str(name) raw(",")
	key("label") str(cue.label or name) raw(",")
	key("id") str(cue.id) raw(",")
	key("looped") raw(cue.looped and "true" or "false")
	raw("}")
end
raw("],")

key("keepsakes") raw("[")
for index, star in ipairs(Keepsakes.All) do
	if index > 1 then raw(",") end
	raw("{")
	key("index") raw(tostring(star.index)) raw(",")
	key("name") str(star.name) raw(",")
	key("hint") str(star.hint)
	raw("}")
end
raw("],")

key("gaps") raw("[")
local explained = {
	"no photograph is supplied for any of the 28 exhibits",
	"three frames are intentionally empty and say so in the building",
	"no audio id is supplied for any cue, so the museum is silent",
	"the place has not been opened in Roblox Studio, so nothing here is playtested",
	"the personalised letter is a template and must be replaced with your own words",
	"none of the 35 open-world memory objects has a photograph or a voice note yet",
	"the open world has never been walked: roads, bridges and districts are unplayed",
	"the companion is client-side only and is not visible to other players",
	"weather, wind, rain and wildlife are cosmetic client systems, not simulated physics",
}
for index, text in ipairs(explained) do
	if index > 1 then raw(",") end
	str(text)
end
raw("]")
raw("}")

MANIFEST_JSON = table.concat(out)
"""

def main():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(SHIM.replace("SRC_ROOT", repr(str(SRC))))
    # SRC_ROOT is already substituted, but the shim references it by name too:
    lua.globals().SRC_ROOT = str(SRC)
    text = lua.globals().MANIFEST_JSON
    data = json.loads(text)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    counts = data["counts"]
    print("wrote {}".format(OUT.relative_to(ROOT)))
    print("  exhibits        : {}".format(counts["exhibits"]))
    print("  empty frames    : {}".format(counts["empty_frames"]))
    print("  camera shots    : {}".format(counts["camera_shots"]))
    print("  media slots     : {} ({} missing)".format(counts["media_slots"], data["missing"]["photographs"]))
    print("  audio cues      : {} ({} missing)".format(counts["audio_cues"], data["missing"]["audio"]))
    print("  exhibit words   : {}".format(counts["exhibit_words"]))
    print("  letter          : {} paragraphs, {} words".format(counts["letter_paragraphs"], counts["letter_words"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
