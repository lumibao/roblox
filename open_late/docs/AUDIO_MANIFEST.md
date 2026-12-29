# AUDIO MANIFEST

## The honest summary first

`Config.Audio` defines **17 cues**: 2 ambience, 2 music, 13 SFX.
**Every cue has `soundId = 0`.** No audio file has been uploaded. All of the
*plumbing* exists: three volume groups, per-player volumes stored on the profile,
a settings screen that writes them, and call sites throughout the game that will
play the cue the moment an id is pasted in. A test asserts every id is 0.

## Cues

| id | group | loop | when it plays |
| --- | --- | --- | --- |
| `ambience_store` | ambience | ✓ | always inside: fridge hum, fluorescent buzz |
| `ambience_rain` | ambience | ✓ | always outside: rain on the lot |
| `music_night` | music | ✓ | from the start of a shift |
| `music_finale` | music | ✓ | final stage |
| `sfx_register` | sfx | | scan contact, drawer open |
| `sfx_door` | sfx | | automatic doors, fridge door |
| `sfx_phone` | sfx | | `phone_call` event, ringing beat |
| `sfx_powerdown` | sfx | | `power_outage` |
| `sfx_step` | sfx | | animation footstep markers |
| `sfx_reward` | sfx | | mission claim, shift report |
| `sfx_mystery` | sfx | | mystery beats (`Haunting.lua`) |
| `sfx_bag` | sfx | | bagging marker |
| `sfx_cook` | sfx | | food preparation |
| `sfx_coffee` | sfx | | coffee pour |
| `sfx_fridge` | sfx | | fridge door open |
| `sfx_mop` | sfx | | mop stroke |
| `sfx_cctv` | sfx | | CCTV anomaly static |

## Volume model

Server-stored, clamped, per player: `music` (default 0.5), `sfx` (0.7),
`ambience` (0.6). `Settings.lua` writes them, `RequestService` validates the
range and type, `Audio.lua` reads them when it starts a cue. Muting one group
never mutes another.

## Accessibility

Every audio-dependent interaction also has a visual equivalent: scanning flashes
the scanner, the phone event shows a ringing indicator, footstep cues are not
required to navigate, and the CCTV anomaly draws its own static frame. A deaf
player loses atmosphere, not information.

## Sync model

Animation markers name a cue (`Animation.lua` → `MARKER_SOUNDS`), so a sound is
scheduled at the marker's own offset instead of when the button was pressed. This
is why the register beeps at the contact frame rather than at 0 s.

## Upload procedure

1. Source or commission original audio. The brief requires it be original,
   licensed, or user-provided — do **not** upload ripped audio.
2. Studio → **Asset Manager → Audio** → upload. Roblox now requires an audio
   permission declaration per experience; confirm it for this experience.
3. Copy the numeric asset id, paste into the matching `soundId`.
4. Set `Looped` (already declared in config) and check the group routing.
5. Play the cue in Studio, confirm volume and length, then update `TESTING.md`.

**Status:** pipeline implemented and statically verified; **all audio is
pending external assets**. Nothing in this repository claims the game has sound.
