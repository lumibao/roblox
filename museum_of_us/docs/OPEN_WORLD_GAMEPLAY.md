# OPEN-WORLD GAMEPLAY

Everything outside the museum: the clock, the weather, the things you can find,
the people who talk to you, and the four optional jobs that are not on the way to
anywhere.

None of it is a chapter. You can walk to the garden in the first minute, or never
go north at all.

---

## 1. What is where, in code

| System | File | What it owns |
| --- | --- | --- |
| Clock + weather + progress | `ServerScriptService/Services/WorldService.lua` | the hour, the weather, discoveries, districts, secrets, quests, saves |
| World content | `ReplicatedStorage/Shared/World.lua` | 21 districts, 72 memories, 23 people, 12 secrets, 5 quests, 21 films |
| Sky maths | `ReplicatedStorage/Shared/DayNight.lua` | hour → ambient, brightness, exposure, tint, fog |
| Sky, rain, wind, clouds | `Controllers/SkyController.lua` | the only writer of Lighting outdoors; rain particles, 12 drifting clouds, foliage sway |
| Where you are | `Controllers/ZoneController.lua` | district detection by rectangle test, secret detection by distance |
| Memory card | `Controllers/DiscoveryController.lua` | the panel that opens on a memory object, with its plate and photograph slot |
| People | `Controllers/DialogueUI.lua` | one line at a time, handed out by the server |
| Journal | `Controllers/JournalUI.lua` | districts, objects, secrets, quests, the clock (J) |
| Companion | `Controllers/CompanionController.lua` | someone to walk with, hold hands with, hug, sit with |
| Animation | `Controllers/PoseController.lua` | the character's own procedural animation |
| Garden | `Controllers/GardenController.lua` | 28 lanterns tied to the 28 exhibits; the finale |

## 2. The day

One in-game day is 40 real minutes (`World.Clock.SecondsPerHour = 100`).

- `WorldService` advances the hour and replicates it on `WorldClock`.
- Indoors, the museum's `LightingController` keeps its own room moods — a gallery
  lit like a gallery does not care what time it is outside.
- Outdoors, `SkyController` hands `DayNight.Properties(hour, weather)` to
  `LightingController.SetWorld`, so there is exactly one writer of `Lighting`.
- Everything tagged `MoNightLight` (street lamps, porch lights, porch lamps,
  windows, neon, lanterns) is switched on by the client after dusk and off again
  at dawn. The parts carry the attribute; the lights were built at zero
  brightness so daytime never glows.

## 3. The weather

Six presets, chosen by the server every 3–5 minutes: `clear`, `cloudy`, `rain`,
`storm`, `fog`, `clear_night` (`World.Weather.Presets`).

Each preset carries fog start/end and colour, cloud amount, wind strength and a
rain rate. The client renders all of it: one particle emitter that follows the
player, twelve clouds that drift and wrap, and foliage that sways harder in a
storm. A weather line is toasted to the player when it changes ("It starts to
rain.").

The Rainy Park district has its own wet street, puddles with high reflectance,
and an `MoWeather = "rain"` attribute on its folder for future use; the park's
rain is the same global system, it just looks correct there.

## 4. Memory objects (72)

Each is a small brass stand with a framed, empty photograph, a prompt, and a soft
light — the outdoor equivalent of the museum's plates. Standing near one and
pressing **E**:

1. fires `Discover(key)` to the server, which records it permanently;
2. opens `DiscoveryController`, showing the numeral, the catalogue number, the
   title, the body, what would make it real (`needs`), and either the photograph
   (if `Media.World[key].photo` is filled) or `AWAITING PHOTOGRAPH`;
3. plays `Media.World[key].voice` if you have added a voice note.

Nothing is ever marked "found" twice, and nothing about the memory is invented:
the bodies describe a *kind* of moment and say what to replace them with.

## 5. The twenty-three people

`World.Npcs` holds twenty-three people, each with a title, a place, and 3–5 lines.
`WorldService` hands the lines out round-robin per player, so the second visit
says something new and the fifth loops politely.

They are static models with a name tag and a prompt — no pathfinding, no
replication cost beyond the parts themselves. The client gives the player a slow
idle sway, which is honestly documented in `docs/ANIMATION.md` as cosmetic.

What they never do: tell you a fact about your relationship. They point at the
map ("Bleachers at the far end are the best seat in the district"), which is the
whole job of an NPC in a place like this.

## 6. Twelve hidden places

`World.Secrets` lists twelve spots with a title, a line, and a radius. They are not
marked anywhere — no sign, no prompt, no journal hint beyond "somewhere in the
school district" until you stand in one. `ZoneController` checks the distance
four times a second; finding one toasts `A hidden place: …` and records it.

## 7. Five optional quests

| Quest | How it completes | What it means |
| --- | --- | --- |
| **The Long Way** | enter all twenty-one districts | the map stops being a list |
| **Every Frame** | read all 28 exhibits | the garden lanterns light |
| **The Twelve** | find all 12 brass stars | a line in the letter |
| **Every Object** | find all 72 memory objects | the pool reflects the whole sky |
| **The Hidden** | stand in all twelve hidden places | the journal admits they were always there |

`WorldService` evaluates progress against both its own profile and the museum's
(`DataService`), and fires `QuestDone` once. There is no fail state and no
time limit: the quests are a way of noticing how much you have walked, not
homework.

## 8. The journal (J)

One panel, read-only, drawn from three sources: the museum's `ClientState`, the
world's `WorldStateController`, and `SkyController`'s clock. It lists districts
walked, objects found per district, hidden places (named only once found),
quest progress in counts, and the controls.

## 9. The garden ending

Twenty-eight lanterns stand in a ring, numbered `MoLanternIndex` 1…28 in the same
order as `Story.Memories`. `GardenController` lights each one whose exhibit has
been read — the garden is a picture of your progress, in the dark, in front of
you.

The letter sits on a stone lectern in the middle. Reading it:

1. records `GardenRead` on the server;
2. plays the three-shot garden finale (`World.GardenFinale.Shots`) the first time
   only;
3. opens the real letter (`LetterUI`, the same fourteen paragraphs as the museum's
   final case).

You can leave. You can come back. The letter does not lock itself.

## 10. What is not simulated

- **No NPC pathfinding or schedules.** People stand where they stand.
- **No traffic or physics props.** Cars and trams are architectural.
- **No player housing, currency, or inventory.** The only inventory is the
  journal.
- **The companion is client-side only** — she exists for you, not for other
  players, because this is a single-player anniversary piece wearing a multiplayer
  engine.
- **Nothing here has been played.** No Studio exists in the build environment;
  see `docs/QA_AND_PLAYTEST.md` for the walk that still has to happen.
